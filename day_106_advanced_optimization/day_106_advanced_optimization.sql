/*
 * Newton's Method: Hessian-Based Second-Order Optimization
 * PostgreSQL 15+
 *
 * Demonstrates:
 * - Gradient-based convergence
 * - Hessian-based Newton direction
 * - Linear system solution using Cholesky decomposition
 * - Hessian regularization
 * - Armijo backtracking line search
 * - Input validation and numerical safeguards
 *
 * Objective:
 * f(x,y) = (x-3)^2 + 2(y+2)^2 + xy
 *
 * Expected optimum:
 * x = 8/7
 * y = -9/7
 * f(x,y) = -19/7
 */

CREATE SCHEMA IF NOT EXISTS optimization;

CREATE OR REPLACE FUNCTION optimization.objective(
    p_x DOUBLE PRECISION,
    p_y DOUBLE PRECISION
)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
BEGIN
    IF NOT isfinite(p_x) OR NOT isfinite(p_y) THEN
        RAISE EXCEPTION 'Variables must be finite.';
    END IF;

    RETURN power(p_x - 3.0, 2)
         + 2.0 * power(p_y + 2.0, 2)
         + p_x * p_y;
END;
$$;


CREATE OR REPLACE FUNCTION optimization.gradient(
    p_x DOUBLE PRECISION,
    p_y DOUBLE PRECISION
)
RETURNS DOUBLE PRECISION[]
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
BEGIN
    RETURN ARRAY[
        2.0 * (p_x - 3.0) + p_y,
        4.0 * (p_y + 2.0) + p_x
    ]::DOUBLE PRECISION[];
END;
$$;


CREATE OR REPLACE FUNCTION optimization.hessian()
RETURNS DOUBLE PRECISION[][]
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT ARRAY[
        ARRAY[2.0, 1.0],
        ARRAY[1.0, 4.0]
    ]::DOUBLE PRECISION[][];
$$;


CREATE OR REPLACE FUNCTION optimization.solve_2x2(
    p_a DOUBLE PRECISION,
    p_b DOUBLE PRECISION,
    p_c DOUBLE PRECISION,
    p_d DOUBLE PRECISION,
    p_r1 DOUBLE PRECISION,
    p_r2 DOUBLE PRECISION
)
RETURNS DOUBLE PRECISION[]
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    v_l11 DOUBLE PRECISION;
    v_l21 DOUBLE PRECISION;
    v_l22 DOUBLE PRECISION;
    v_y1 DOUBLE PRECISION;
    v_y2 DOUBLE PRECISION;
    v_x2 DOUBLE PRECISION;
    v_x1 DOUBLE PRECISION;
    v_value DOUBLE PRECISION;
BEGIN
    IF ABS(p_b - p_c) > 1e-9 THEN
        RAISE EXCEPTION 'Matrix is not symmetric.';
    END IF;

    IF p_a <= 1e-14 THEN
        RAISE EXCEPTION 'Matrix is not positive definite.';
    END IF;

    v_l11 := sqrt(p_a);
    v_l21 := p_c / v_l11;

    v_value := p_d - v_l21 * v_l21;

    IF v_value <= 1e-14 THEN
        RAISE EXCEPTION 'Matrix is not positive definite.';
    END IF;

    v_l22 := sqrt(v_value);

    -- Forward substitution.
    v_y1 := p_r1 / v_l11;
    v_y2 := (p_r2 - v_l21 * v_y1) / v_l22;

    -- Backward substitution.
    v_x2 := v_y2 / v_l22;
    v_x1 := (v_y1 - v_l21 * v_x2) / v_l11;

    RETURN ARRAY[v_x1, v_x2]::DOUBLE PRECISION[];
END;
$$;


CREATE OR REPLACE FUNCTION optimization.newton_method(
    p_initial_x DOUBLE PRECISION DEFAULT 0.0,
    p_initial_y DOUBLE PRECISION DEFAULT 0.0,
    p_tolerance DOUBLE PRECISION DEFAULT 1e-9,
    p_max_iterations INTEGER DEFAULT 100
)
RETURNS TABLE (
    optimal_x DOUBLE PRECISION,
    optimal_y DOUBLE PRECISION,
    minimum_value DOUBLE PRECISION,
    iterations INTEGER,
    converged BOOLEAN,
    gradient_norm DOUBLE PRECISION,
    status TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_x DOUBLE PRECISION := p_initial_x;
    v_y DOUBLE PRECISION := p_initial_y;

    v_g DOUBLE PRECISION[];
    v_direction DOUBLE PRECISION[];
    v_regularization DOUBLE PRECISION;

    v_value DOUBLE PRECISION;
    v_candidate_value DOUBLE PRECISION;
    v_norm DOUBLE PRECISION;
    v_slope DOUBLE PRECISION;

    v_step DOUBLE PRECISION;
    v_candidate_x DOUBLE PRECISION;
    v_candidate_y DOUBLE PRECISION;

    v_iteration INTEGER := 0;
    v_attempt INTEGER;
    v_accepted BOOLEAN;
    v_solved BOOLEAN;
BEGIN
    IF NOT isfinite(p_initial_x) OR NOT isfinite(p_initial_y) THEN
        RAISE EXCEPTION 'Initial coordinates must be finite.';
    END IF;

    IF p_tolerance <= 0 OR NOT isfinite(p_tolerance) THEN
        RAISE EXCEPTION 'Tolerance must be positive and finite.';
    END IF;

    IF p_max_iterations <= 0 OR p_max_iterations > 100000 THEN
        RAISE EXCEPTION 'Iteration limit must be between 1 and 100000.';
    END IF;

    LOOP
        v_value := optimization.objective(v_x, v_y);
        v_g := optimization.gradient(v_x, v_y);

        v_norm := sqrt(
            v_g[1] * v_g[1] +
            v_g[2] * v_g[2]
        );

        IF v_norm <= p_tolerance THEN
            optimal_x := v_x;
            optimal_y := v_y;
            minimum_value := v_value;
            iterations := v_iteration;
            converged := TRUE;
            gradient_norm := v_norm;
            status := 'Gradient tolerance satisfied.';

            RETURN NEXT;
            RETURN;
        END IF;

        IF v_iteration >= p_max_iterations THEN
            optimal_x := v_x;
            optimal_y := v_y;
            minimum_value := v_value;
            iterations := v_iteration;
            converged := FALSE;
            gradient_norm := v_norm;
            status := 'Maximum iterations reached.';

            RETURN NEXT;
            RETURN;
        END IF;

        v_solved := FALSE;
        v_direction := NULL;

        /*
         * H = [[2,1],[1,4]]
         * Regularize the diagonal if required.
         */
        FOR v_attempt IN 0..5 LOOP
            v_regularization := CASE v_attempt
                WHEN 0 THEN 0.0
                WHEN 1 THEN 1e-8
                WHEN 2 THEN 1e-6
                WHEN 3 THEN 1e-4
                WHEN 4 THEN 1e-2
                ELSE 1.0
            END;

            BEGIN
                v_direction := optimization.solve_2x2(
                    2.0 + v_regularization,
                    1.0,
                    1.0,
                    4.0 + v_regularization,
                    -v_g[1],
                    -v_g[2]
                );

                v_solved := TRUE;
                EXIT;

            EXCEPTION WHEN raise_exception THEN
                v_solved := FALSE;
            END;
        END LOOP;

        IF NOT v_solved THEN
            RAISE EXCEPTION 'Unable to calculate Newton direction.';
        END IF;

        v_slope :=
            v_g[1] * v_direction[1] +
            v_g[2] * v_direction[2];

        IF v_slope >= 0 THEN
            RAISE EXCEPTION 'Newton direction is not a descent direction.';
        END IF;

        -- Armijo backtracking line search.
        v_step := 1.0;
        v_accepted := FALSE;

        WHILE v_step >= 1e-12 LOOP
            v_candidate_x := v_x + v_step * v_direction[1];
            v_candidate_y := v_y + v_step * v_direction[2];

            v_candidate_value := optimization.objective(
                v_candidate_x,
                v_candidate_y
            );

            IF v_candidate_value <=
                v_value + 1e-4 * v_step * v_slope THEN

                v_x := v_candidate_x;
                v_y := v_candidate_y;
                v_accepted := TRUE;
                EXIT;
            END IF;

            v_step := v_step * 0.5;
        END LOOP;

        IF NOT v_accepted THEN
            optimal_x := v_x;
            optimal_y := v_y;
            minimum_value := v_value;
            iterations := v_iteration;
            converged := FALSE;
            gradient_norm := v_norm;
            status := 'Armijo line search failed.';

            RETURN NEXT;
            RETURN;
        END IF;

        v_iteration := v_iteration + 1;
    END LOOP;
END;
$$;


-- Execute the optimization.
SELECT *
FROM optimization.newton_method(
    0.0,
    0.0,
    1e-9,
    100
);


-- Verify the mathematical optimum.
DO $$
DECLARE
    v_x DOUBLE PRECISION := 8.0 / 7.0;
    v_y DOUBLE PRECISION := -9.0 / 7.0;
    v_value DOUBLE PRECISION;
BEGIN
    v_value := optimization.objective(v_x, v_y);

    IF ABS(v_value + 19.0 / 7.0) > 1e-10 THEN
        RAISE EXCEPTION 'Analytical optimum verification failed.';
    END IF;

    RAISE NOTICE 'Analytical optimum verified: x=%, y=%, f=%',
        v_x, v_y, v_value;
END;
$$;
