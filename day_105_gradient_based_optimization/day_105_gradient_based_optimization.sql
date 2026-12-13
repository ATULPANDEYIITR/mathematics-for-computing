/*
 * GRADIENT-BASED OPTIMIZATION
 * PostgreSQL implementation.
 *
 * Demonstrates:
 * 1. Gradient descent
 * 2. Learning-rate comparison
 * 3. Convergence detection
 * 4. Gradient clipping
 * 5. Optimization history
 * 6. Input validation
 *
 * Objective:
 * f(x,y) = (x-3)^2 + 2(y+2)^2
 *
 * Global minimum: (3,-2)
 *
 * Compatible with PostgreSQL 14+.
 */

DROP SCHEMA IF EXISTS gradient_optimization CASCADE;

CREATE SCHEMA gradient_optimization;

SET search_path TO gradient_optimization, public;


-- Configuration table.

CREATE TABLE optimization_config (
    config_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    learning_rate DOUBLE PRECISION NOT NULL,
    tolerance DOUBLE PRECISION NOT NULL DEFAULT 1e-8,
    max_iterations INTEGER NOT NULL DEFAULT 10000,
    gradient_clip DOUBLE PRECISION NOT NULL DEFAULT 100,
    patience INTEGER NOT NULL DEFAULT 5,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT positive_learning_rate
        CHECK (
            learning_rate > 0
            AND learning_rate < 'Infinity'::DOUBLE PRECISION
        ),

    CONSTRAINT positive_tolerance
        CHECK (
            tolerance > 0
            AND tolerance < 'Infinity'::DOUBLE PRECISION
        ),

    CONSTRAINT valid_max_iterations
        CHECK (max_iterations BETWEEN 1 AND 1000000),

    CONSTRAINT positive_gradient_clip
        CHECK (
            gradient_clip > 0
            AND gradient_clip < 'Infinity'::DOUBLE PRECISION
        ),

    CONSTRAINT valid_patience
        CHECK (patience BETWEEN 1 AND 1000000)
);


-- Optimization experiment table.

CREATE TABLE optimization_run (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    config_id BIGINT NOT NULL
        REFERENCES optimization_config(config_id),

    initial_x DOUBLE PRECISION NOT NULL,
    initial_y DOUBLE PRECISION NOT NULL,

    final_x DOUBLE PRECISION,
    final_y DOUBLE PRECISION,

    final_objective DOUBLE PRECISION,
    iterations INTEGER NOT NULL DEFAULT 0,

    converged BOOLEAN NOT NULL DEFAULT FALSE,
    termination_reason TEXT NOT NULL DEFAULT 'Running',

    started_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ,

    CONSTRAINT finite_initial_x
        CHECK (
            initial_x > '-Infinity'::DOUBLE PRECISION
            AND initial_x < 'Infinity'::DOUBLE PRECISION
        ),

    CONSTRAINT finite_initial_y
        CHECK (
            initial_y > '-Infinity'::DOUBLE PRECISION
            AND initial_y < 'Infinity'::DOUBLE PRECISION
        )
);


-- Iteration history table.

CREATE TABLE optimization_history (
    history_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id BIGINT NOT NULL
        REFERENCES optimization_run(run_id) ON DELETE CASCADE,

    iteration INTEGER NOT NULL,
    x DOUBLE PRECISION NOT NULL,
    y DOUBLE PRECISION NOT NULL,
    objective DOUBLE PRECISION NOT NULL,
    gradient_norm DOUBLE PRECISION NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT unique_run_iteration
        UNIQUE (run_id, iteration),

    CONSTRAINT nonnegative_iteration
        CHECK (iteration >= 0)
);


CREATE INDEX idx_history_run_iteration
ON optimization_history(run_id, iteration);


-- Objective function.

CREATE OR REPLACE FUNCTION objective_function(
    p_x DOUBLE PRECISION,
    p_y DOUBLE PRECISION
)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
BEGIN
    IF p_x IN (
        'Infinity'::DOUBLE PRECISION,
        '-Infinity'::DOUBLE PRECISION
    ) OR p_y IN (
        'Infinity'::DOUBLE PRECISION,
        '-Infinity'::DOUBLE PRECISION
    ) THEN
        RAISE EXCEPTION 'Coordinates must be finite.';
    END IF;

    RETURN POWER(p_x - 3.0, 2)
         + 2.0 * POWER(p_y + 2.0, 2);
END;
$$;


-- Gradient calculation.

CREATE OR REPLACE FUNCTION calculate_gradient(
    p_x DOUBLE PRECISION,
    p_y DOUBLE PRECISION
)
RETURNS TABLE (
    gradient_x DOUBLE PRECISION,
    gradient_y DOUBLE PRECISION,
    gradient_norm DOUBLE PRECISION
)
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
BEGIN
    IF p_x IN (
        'Infinity'::DOUBLE PRECISION,
        '-Infinity'::DOUBLE PRECISION
    ) OR p_y IN (
        'Infinity'::DOUBLE PRECISION,
        '-Infinity'::DOUBLE PRECISION
    ) THEN
        RAISE EXCEPTION 'Coordinates must be finite.';
    END IF;

    gradient_x := 2.0 * (p_x - 3.0);
    gradient_y := 4.0 * (p_y + 2.0);

    gradient_norm := SQRT(
        gradient_x * gradient_x
        + gradient_y * gradient_y
    );

    RETURN NEXT;
END;
$$;


-- Main gradient descent procedure.

CREATE OR REPLACE PROCEDURE run_gradient_descent(
    p_learning_rate DOUBLE PRECISION,
    p_initial_x DOUBLE PRECISION,
    p_initial_y DOUBLE PRECISION,
    p_tolerance DOUBLE PRECISION DEFAULT 1e-8,
    p_max_iterations INTEGER DEFAULT 10000,
    p_gradient_clip DOUBLE PRECISION DEFAULT 100,
    p_patience INTEGER DEFAULT 5
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_config_id BIGINT;
    v_run_id BIGINT;

    v_x DOUBLE PRECISION := p_initial_x;
    v_y DOUBLE PRECISION := p_initial_y;

    v_next_x DOUBLE PRECISION;
    v_next_y DOUBLE PRECISION;

    v_value DOUBLE PRECISION;
    v_previous_value DOUBLE PRECISION;

    v_gx DOUBLE PRECISION;
    v_gy DOUBLE PRECISION;
    v_gradient_norm DOUBLE PRECISION;

    v_scale DOUBLE PRECISION;

    v_iteration INTEGER := 0;
    v_stable_iterations INTEGER := 0;

    v_converged BOOLEAN := FALSE;
    v_reason TEXT := 'Maximum iterations reached';

BEGIN
    -- Validate inputs.

    IF p_learning_rate IS NULL
       OR p_learning_rate <= 0
       OR p_learning_rate IN (
           'Infinity'::DOUBLE PRECISION,
           '-Infinity'::DOUBLE PRECISION,
           'NaN'::DOUBLE PRECISION
       ) THEN
        RAISE EXCEPTION 'Invalid learning rate.';
    END IF;

    IF p_initial_x IS NULL OR p_initial_y IS NULL
       OR p_initial_x IN (
           'Infinity'::DOUBLE PRECISION,
           '-Infinity'::DOUBLE PRECISION,
           'NaN'::DOUBLE PRECISION
       )
       OR p_initial_y IN (
           'Infinity'::DOUBLE PRECISION,
           '-Infinity'::DOUBLE PRECISION,
           'NaN'::DOUBLE PRECISION
       ) THEN
        RAISE EXCEPTION 'Initial coordinates must be finite.';
    END IF;

    IF p_tolerance IS NULL
       OR p_tolerance <= 0
       OR p_tolerance IN (
           'Infinity'::DOUBLE PRECISION,
           '-Infinity'::DOUBLE PRECISION,
           'NaN'::DOUBLE PRECISION
       ) THEN
        RAISE EXCEPTION 'Invalid convergence tolerance.';
    END IF;

    IF p_max_iterations NOT BETWEEN 1 AND 1000000 THEN
        RAISE EXCEPTION 'Invalid maximum iteration count.';
    END IF;

    IF p_gradient_clip IS NULL
       OR p_gradient_clip <= 0
       OR p_gradient_clip IN (
           'Infinity'::DOUBLE PRECISION,
           '-Infinity'::DOUBLE PRECISION,
           'NaN'::DOUBLE PRECISION
       ) THEN
        RAISE EXCEPTION 'Invalid gradient clipping threshold.';
    END IF;

    IF p_patience NOT BETWEEN 1 AND 1000000 THEN
        RAISE EXCEPTION 'Invalid patience value.';
    END IF;

    -- Store configuration.

    INSERT INTO optimization_config (
        learning_rate,
        tolerance,
        max_iterations,
        gradient_clip,
        patience
    )
    VALUES (
        p_learning_rate,
        p_tolerance,
        p_max_iterations,
        p_gradient_clip,
        p_patience
    )
    RETURNING config_id INTO v_config_id;

    -- Create optimization run.

    INSERT INTO optimization_run (
        config_id,
        initial_x,
        initial_y
    )
    VALUES (
        v_config_id,
        v_x,
        v_y
    )
    RETURNING run_id INTO v_run_id;

    v_previous_value := objective_function(v_x, v_y);

    LOOP
        v_value := objective_function(v_x, v_y);

        SELECT
            gradient_x,
            gradient_y,
            gradient_norm
        INTO
            v_gx,
            v_gy,
            v_gradient_norm
        FROM calculate_gradient(v_x, v_y);

        -- Record current iteration.

        INSERT INTO optimization_history (
            run_id,
            iteration,
            x,
            y,
            objective,
            gradient_norm
        )
        VALUES (
            v_run_id,
            v_iteration,
            v_x,
            v_y,
            v_value,
            v_gradient_norm
        );

        -- Gradient convergence criterion.

        IF v_gradient_norm <= p_tolerance THEN
            v_converged := TRUE;
            v_reason := 'Gradient norm reached tolerance';
            EXIT;
        END IF;

        IF v_iteration >= p_max_iterations THEN
            EXIT;
        END IF;

        -- Gradient clipping.

        IF v_gradient_norm > p_gradient_clip THEN
            v_scale := p_gradient_clip / v_gradient_norm;

            v_gx := v_gx * v_scale;
            v_gy := v_gy * v_scale;
        END IF;

        -- Gradient descent update.

        v_next_x := v_x - p_learning_rate * v_gx;
        v_next_y := v_y - p_learning_rate * v_gy;

        IF v_next_x IN (
            'Infinity'::DOUBLE PRECISION,
            '-Infinity'::DOUBLE PRECISION,
            'NaN'::DOUBLE PRECISION
        ) OR v_next_y IN (
            'Infinity'::DOUBLE PRECISION,
            '-Infinity'::DOUBLE PRECISION,
            'NaN'::DOUBLE PRECISION
        ) THEN
            v_reason := 'Numerical overflow detected';
            EXIT;
        END IF;

        DECLARE
            v_next_value DOUBLE PRECISION;
        BEGIN
            v_next_value := objective_function(v_next_x, v_next_y);

            IF ABS(v_previous_value - v_next_value) <= p_tolerance THEN
                v_stable_iterations := v_stable_iterations + 1;
            ELSE
                v_stable_iterations := 0;
            END IF;

            v_x := v_next_x;
            v_y := v_next_y;
            v_previous_value := v_next_value;
        END;

        v_iteration := v_iteration + 1;

        IF v_stable_iterations >= p_patience THEN
            v_converged := TRUE;
            v_reason := 'Objective improvement stabilized';
            EXIT;
        END IF;
    END LOOP;

    -- Finalize run.

    UPDATE optimization_run
    SET
        final_x = v_x,
        final_y = v_y,
        final_objective = objective_function(v_x, v_y),
        iterations = v_iteration,
        converged = v_converged,
        termination_reason = v_reason,
        completed_at = CURRENT_TIMESTAMP
    WHERE run_id = v_run_id;

    RAISE NOTICE
        'Run %, minimum (%, %), objective %, iterations %, converged %, reason %',
        v_run_id,
        v_x,
        v_y,
        objective_function(v_x, v_y),
        v_iteration,
        v_converged,
        v_reason;
END;
$$;


-- Execute learning-rate experiments.

CALL run_gradient_descent(0.01, 10, 8);
CALL run_gradient_descent(0.05, 10, 8);
CALL run_gradient_descent(0.10, 10, 8);
CALL run_gradient_descent(0.20, 10, 8);
CALL run_gradient_descent(0.30, 10, 8);


-- Display optimization results.

SELECT
    r.run_id,
    c.learning_rate,
    r.initial_x,
    r.initial_y,
    r.final_x,
    r.final_y,
    r.final_objective,
    r.iterations,
    r.converged,
    r.termination_reason,
    r.started_at,
    r.completed_at
FROM optimization_run r
JOIN optimization_config c
    ON c.config_id = r.config_id
ORDER BY r.run_id;


-- Display iteration history for all experiments.

SELECT
    h.run_id,
    h.iteration,
    ROUND(h.x::NUMERIC, 8) AS x,
    ROUND(h.y::NUMERIC, 8) AS y,
    ROUND(h.objective::NUMERIC, 12) AS objective,
    ROUND(h.gradient_norm::NUMERIC, 10) AS gradient_norm
FROM optimization_history h
ORDER BY h.run_id, h.iteration;


-- Compare the number of iterations for each learning rate.

SELECT
    c.learning_rate,
    r.iterations,
    r.final_objective,
    r.converged,
    r.termination_reason
FROM optimization_run r
JOIN optimization_config c
    ON c.config_id = r.config_id
ORDER BY c.learning_rate;


-- View the best completed experiment.

SELECT
    r.run_id,
    c.learning_rate,
    r.final_x,
    r.final_y,
    r.final_objective,
    r.iterations
FROM optimization_run r
JOIN optimization_config c
    ON c.config_id = r.config_id
WHERE r.converged = TRUE
ORDER BY r.final_objective ASC, r.iterations ASC
LIMIT 1;
