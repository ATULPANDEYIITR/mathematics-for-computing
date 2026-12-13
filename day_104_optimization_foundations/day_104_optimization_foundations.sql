/*
 * OPTIMIZATION FOUNDATIONS
 *
 * Objective:
 *     f(x) = x^4 - 4x^2 + x
 *
 * Constraints:
 *     x >= -2
 *     x <= 1.8
 *
 * PostgreSQL implementation:
 *     1. Define objective function.
 *     2. Define first derivative.
 *     3. Define second derivative.
 *     4. Find stationary points numerically.
 *     5. Classify local extrema.
 *     6. Calculate global minimum and maximum.
 *
 * Uses temporary tables and transaction-safe operations.
 */

BEGIN;

DROP TABLE IF EXISTS optimization_candidates;
DROP TABLE IF EXISTS optimization_results;

DROP FUNCTION IF EXISTS optimization_objective(DOUBLE PRECISION);
DROP FUNCTION IF EXISTS optimization_derivative(DOUBLE PRECISION);
DROP FUNCTION IF EXISTS optimization_second_derivative(DOUBLE PRECISION);
DROP FUNCTION IF EXISTS optimization_is_feasible(
    DOUBLE PRECISION,
    DOUBLE PRECISION,
    DOUBLE PRECISION
);

CREATE OR REPLACE FUNCTION optimization_objective(
    x DOUBLE PRECISION
)
RETURNS DOUBLE PRECISION
LANGUAGE SQL
IMMUTABLE
STRICT
AS $$
    SELECT x * x * x * x - 4.0 * x * x + x;
$$;

CREATE OR REPLACE FUNCTION optimization_derivative(
    x DOUBLE PRECISION
)
RETURNS DOUBLE PRECISION
LANGUAGE SQL
IMMUTABLE
STRICT
AS $$
    SELECT 4.0 * x * x * x - 8.0 * x + 1.0;
$$;

CREATE OR REPLACE FUNCTION optimization_second_derivative(
    x DOUBLE PRECISION
)
RETURNS DOUBLE PRECISION
LANGUAGE SQL
IMMUTABLE
STRICT
AS $$
    SELECT 12.0 * x * x - 8.0;
$$;

CREATE OR REPLACE FUNCTION optimization_is_feasible(
    x DOUBLE PRECISION,
    lower_bound DOUBLE PRECISION,
    upper_bound DOUBLE PRECISION
)
RETURNS BOOLEAN
LANGUAGE SQL
IMMUTABLE
STRICT
AS $$
    SELECT
        x >= lower_bound
        AND x <= upper_bound
        AND x NOT IN (
            'NaN'::DOUBLE PRECISION,
            'Infinity'::DOUBLE PRECISION,
            '-Infinity'::DOUBLE PRECISION
        );
$$;

CREATE TEMP TABLE optimization_candidates (
    candidate_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    x DOUBLE PRECISION NOT NULL,
    objective_value DOUBLE PRECISION NOT NULL,
    classification TEXT NOT NULL,
    CONSTRAINT valid_candidate_x
        CHECK (x NOT IN (
            'NaN'::DOUBLE PRECISION,
            'Infinity'::DOUBLE PRECISION,
            '-Infinity'::DOUBLE PRECISION
        ))
);

CREATE TEMP TABLE optimization_results (
    optimization_type TEXT PRIMARY KEY,
    optimal_x DOUBLE PRECISION NOT NULL,
    optimal_value DOUBLE PRECISION NOT NULL,
    classification TEXT NOT NULL
);

DO $$
DECLARE
    v_lower DOUBLE PRECISION := -2.0;
    v_upper DOUBLE PRECISION := 1.8;
    v_steps INTEGER := 2000;
    v_tolerance DOUBLE PRECISION := 1e-10;

    v_left DOUBLE PRECISION;
    v_right DOUBLE PRECISION;
    v_middle DOUBLE PRECISION;

    v_f_left DOUBLE PRECISION;
    v_f_right DOUBLE PRECISION;
    v_f_middle DOUBLE PRECISION;

    v_width DOUBLE PRECISION;
    v_root DOUBLE PRECISION;

    v_previous_root DOUBLE PRECISION := NULL;

    v_second DOUBLE PRECISION;
    v_classification TEXT;

    v_iteration INTEGER;
    v_index INTEGER;
BEGIN
    IF v_lower >= v_upper THEN
        RAISE EXCEPTION
            'Lower bound must be smaller than upper bound.';
    END IF;

    IF v_steps < 100 THEN
        RAISE EXCEPTION
            'At least 100 search steps are required.';
    END IF;

    IF v_tolerance <= 0 THEN
        RAISE EXCEPTION
            'Tolerance must be positive.';
    END IF;

    v_width := (v_upper - v_lower) / v_steps;

    -- Add both feasible boundaries.
    INSERT INTO optimization_candidates (
        x,
        objective_value,
        classification
    )
    VALUES
    (
        v_lower,
        optimization_objective(v_lower),
        'Feasible Boundary'
    ),
    (
        v_upper,
        optimization_objective(v_upper),
        'Feasible Boundary'
    );

    /*
     * Locate derivative roots using a uniform grid.
     * A sign change identifies a bracket for bisection.
     */

    FOR v_index IN 1..v_steps LOOP

        v_left := v_lower + (v_index - 1) * v_width;
        v_right := v_lower + v_index * v_width;

        v_f_left := optimization_derivative(v_left);
        v_f_right := optimization_derivative(v_right);

        IF ABS(v_f_left) <= v_tolerance THEN
            v_root := v_left;

        ELSIF v_f_left * v_f_right < 0 THEN

            -- Bisection method.
            FOR v_iteration IN 1..100 LOOP

                v_middle := (v_left + v_right) / 2.0;

                v_f_middle :=
                    optimization_derivative(v_middle);

                IF ABS(v_f_middle) <= v_tolerance
                   OR ABS(v_right - v_left) <= v_tolerance THEN
                    EXIT;
                END IF;

                IF v_f_left * v_f_middle < 0 THEN
                    v_right := v_middle;
                    v_f_right := v_f_middle;
                ELSE
                    v_left := v_middle;
                    v_f_left := v_f_middle;
                END IF;

            END LOOP;

            v_root := (v_left + v_right) / 2.0;

        ELSE
            CONTINUE;
        END IF;

        -- Prevent duplicate stationary points.
        IF v_previous_root IS NOT NULL
           AND ABS(v_root - v_previous_root) <= 1e-7 THEN
            CONTINUE;
        END IF;

        IF NOT optimization_is_feasible(
            v_root,
            v_lower,
            v_upper
        ) THEN
            CONTINUE;
        END IF;

        v_second := optimization_second_derivative(v_root);

        IF v_second > v_tolerance THEN
            v_classification := 'Local Minimum';

        ELSIF v_second < -v_tolerance THEN
            v_classification := 'Local Maximum';

        ELSE
            v_classification :=
                'Inconclusive: Higher-order analysis required';
        END IF;

        INSERT INTO optimization_candidates (
            x,
            objective_value,
            classification
        )
        VALUES (
            v_root,
            optimization_objective(v_root),
            v_classification
        );

        v_previous_root := v_root;

    END LOOP;

    -- Check the upper endpoint for a stationary point.
    IF ABS(optimization_derivative(v_upper)) <= v_tolerance
       AND (
           v_previous_root IS NULL
           OR ABS(v_upper - v_previous_root) > 1e-7
       ) THEN

        v_second := optimization_second_derivative(v_upper);

        IF v_second > v_tolerance THEN
            v_classification := 'Local Minimum';
        ELSIF v_second < -v_tolerance THEN
            v_classification := 'Local Maximum';
        ELSE
            v_classification :=
                'Inconclusive: Higher-order analysis required';
        END IF;

        INSERT INTO optimization_candidates (
            x,
            objective_value,
            classification
        )
        VALUES (
            v_upper,
            optimization_objective(v_upper),
            v_classification
        );
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM optimization_candidates
    ) THEN
        RAISE EXCEPTION 'No feasible candidates found.';
    END IF;

    -- Determine global minimum.
    INSERT INTO optimization_results
    SELECT
        'GLOBAL MINIMUM',
        x,
        objective_value,
        classification
    FROM optimization_candidates
    ORDER BY objective_value ASC, x ASC
    LIMIT 1;

    -- Determine global maximum.
    INSERT INTO optimization_results
    SELECT
        'GLOBAL MAXIMUM',
        x,
        objective_value,
        classification
    FROM optimization_candidates
    ORDER BY objective_value DESC, x ASC
    LIMIT 1;

END;
$$;

-- Display all candidate solutions.
SELECT
    candidate_id,
    ROUND(x::NUMERIC, 8) AS x,
    ROUND(objective_value::NUMERIC, 8) AS objective_value,
    classification
FROM optimization_candidates
ORDER BY x;

-- Display global optimization results.
SELECT
    optimization_type,
    ROUND(optimal_x::NUMERIC, 10) AS optimal_x,
    ROUND(optimal_value::NUMERIC, 10) AS optimal_value,
    classification
FROM optimization_results
ORDER BY
    CASE optimization_type
        WHEN 'GLOBAL MINIMUM' THEN 1
        ELSE 2
    END;

-- Verify feasibility of global solutions.
SELECT
    r.optimization_type,
    r.optimal_x,
    optimization_is_feasible(
        r.optimal_x,
        -2.0,
        1.8
    ) AS is_feasible
FROM optimization_results AS r;

COMMIT;
