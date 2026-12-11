/*
 * MULTIVARIABLE CALCULUS DATABASE
 *
 * PostgreSQL 14+
 *
 * Models:
 * - Scalar fields and their mathematical definitions
 * - Points in multidimensional coordinate spaces
 * - Partial derivative calculations
 * - Gradient vectors
 * - Directional derivatives
 * - Numerical differentiation configurations
 * - Optimization experiments
 * - Iteration histories
 * - Numerical validation and reporting
 *
 * Numerical differentiation uses central differences.
 *
 * No external extensions are required.
 */

BEGIN;

CREATE SCHEMA IF NOT EXISTS multivariable_calculus;

SET search_path TO multivariable_calculus, public;

-- ---------------------------------------------------------
-- ENUMERATED DOMAIN TYPES
-- ---------------------------------------------------------

CREATE TYPE experiment_status AS ENUM (
    'created',
    'running',
    'converged',
    'maximum_iterations',
    'diverged',
    'failed'
);

CREATE TYPE derivative_method AS ENUM (
    'central_difference',
    'forward_difference',
    'backward_difference'
);

CREATE TYPE optimization_mode AS ENUM (
    'minimize',
    'maximize'
);

-- ---------------------------------------------------------
-- SCALAR FIELD REGISTRY
-- ---------------------------------------------------------

CREATE TABLE scalar_fields (
    field_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    field_name VARCHAR(150) NOT NULL UNIQUE,

    mathematical_expression TEXT NOT NULL,

    dimension INTEGER NOT NULL
        CHECK (dimension > 0 AND dimension <= 100),

    description TEXT NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ---------------------------------------------------------
-- NUMERICAL CONFIGURATION
-- ---------------------------------------------------------

CREATE TABLE numerical_configurations (
    configuration_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    configuration_name VARCHAR(100) NOT NULL UNIQUE,

    step_size DOUBLE PRECISION NOT NULL
        CHECK (
            step_size > 0
            AND step_size < 1
            AND step_size NOT IN (
                'Infinity'::DOUBLE PRECISION,
                '-Infinity'::DOUBLE PRECISION,
                'NaN'::DOUBLE PRECISION
            )
        ),

    tolerance DOUBLE PRECISION NOT NULL
        CHECK (
            tolerance > 0
            AND tolerance < 1
        ),

    max_iterations INTEGER NOT NULL
        CHECK (max_iterations BETWEEN 1 AND 1000000),

    differentiation_method derivative_method NOT NULL
        DEFAULT 'central_difference',

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ---------------------------------------------------------
-- POINTS IN R^N
-- ---------------------------------------------------------

CREATE TABLE calculus_points (
    point_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    field_id BIGINT NOT NULL
        REFERENCES scalar_fields(field_id),

    coordinates DOUBLE PRECISION[] NOT NULL,

    label VARCHAR(150) NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE (point_id, field_id),

    CHECK (cardinality(coordinates) > 0),

    CHECK (
        array_position(coordinates, NULL) IS NULL
    ),

    CHECK (
        array_position(
            coordinates,
            'Infinity'::DOUBLE PRECISION
        ) IS NULL
    ),

    CHECK (
        array_position(
            coordinates,
            '-Infinity'::DOUBLE PRECISION
        ) IS NULL
    ),

    CHECK (
        array_position(
            coordinates,
            'NaN'::DOUBLE PRECISION
        ) IS NULL
    )
);

-- ---------------------------------------------------------
-- PARTIAL DERIVATIVES
-- ---------------------------------------------------------

CREATE TABLE partial_derivatives (
    derivative_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    field_id BIGINT NOT NULL,

    point_id BIGINT NOT NULL,

    variable_index INTEGER NOT NULL
        CHECK (variable_index >= 1),

    derivative_value DOUBLE PRECISION NOT NULL,

    method derivative_method NOT NULL,

    step_size DOUBLE PRECISION NOT NULL
        CHECK (step_size > 0),

    calculated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (point_id, field_id)
        REFERENCES calculus_points(point_id, field_id),

    UNIQUE (
        field_id,
        point_id,
        variable_index,
        method,
        step_size
    ),

    CHECK (
        derivative_value NOT IN (
            'Infinity'::DOUBLE PRECISION,
            '-Infinity'::DOUBLE PRECISION,
            'NaN'::DOUBLE PRECISION
        )
    )
);

-- ---------------------------------------------------------
-- GRADIENT RESULTS
-- ---------------------------------------------------------

CREATE TABLE gradient_results (
    gradient_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    field_id BIGINT NOT NULL,

    point_id BIGINT NOT NULL,

    components DOUBLE PRECISION[] NOT NULL,

    magnitude DOUBLE PRECISION NOT NULL
        CHECK (
            magnitude >= 0
            AND magnitude NOT IN (
                'Infinity'::DOUBLE PRECISION,
                '-Infinity'::DOUBLE PRECISION,
                'NaN'::DOUBLE PRECISION
            )
        ),

    calculated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (point_id, field_id)
        REFERENCES calculus_points(point_id, field_id),

    CHECK (cardinality(components) > 0),

    UNIQUE (gradient_id, field_id)
);

-- ---------------------------------------------------------
-- DIRECTIONAL DERIVATIVES
-- ---------------------------------------------------------

CREATE TABLE directional_derivatives (
    directional_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    field_id BIGINT NOT NULL,

    point_id BIGINT NOT NULL,

    direction DOUBLE PRECISION[] NOT NULL,

    unit_direction DOUBLE PRECISION[] NOT NULL,

    derivative_value DOUBLE PRECISION NOT NULL,

    gradient_id BIGINT,

    calculated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (point_id, field_id)
        REFERENCES calculus_points(point_id, field_id),

    FOREIGN KEY (gradient_id, field_id)
        REFERENCES gradient_results(gradient_id, field_id),

    CHECK (cardinality(direction) > 0),

    CHECK (
        derivative_value NOT IN (
            'Infinity'::DOUBLE PRECISION,
            '-Infinity'::DOUBLE PRECISION,
            'NaN'::DOUBLE PRECISION
        )
    )
);

-- ---------------------------------------------------------
-- OPTIMIZATION EXPERIMENTS
-- ---------------------------------------------------------

CREATE TABLE optimization_experiments (
    experiment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    field_id BIGINT NOT NULL
        REFERENCES scalar_fields(field_id),

    initial_point_id BIGINT NOT NULL,

    configuration_id BIGINT NOT NULL
        REFERENCES numerical_configurations(configuration_id),

    mode optimization_mode NOT NULL,

    learning_rate DOUBLE PRECISION NOT NULL
        CHECK (learning_rate > 0 AND learning_rate <= 10),

    current_point DOUBLE PRECISION[] NOT NULL,

    current_value DOUBLE PRECISION,

    gradient_norm DOUBLE PRECISION,

    iteration_count INTEGER NOT NULL DEFAULT 0
        CHECK (iteration_count >= 0),

    status experiment_status NOT NULL DEFAULT 'created',

    started_at TIMESTAMPTZ,

    completed_at TIMESTAMPTZ,

    FOREIGN KEY (initial_point_id, field_id)
        REFERENCES calculus_points(point_id, field_id),

    CHECK (
        cardinality(current_point) > 0
    ),

    CHECK (
        current_value IS NULL OR current_value NOT IN (
            'Infinity'::DOUBLE PRECISION,
            '-Infinity'::DOUBLE PRECISION,
            'NaN'::DOUBLE PRECISION
        )
    ),

    CHECK (
        gradient_norm IS NULL OR (
            gradient_norm >= 0
            AND gradient_norm NOT IN (
                'Infinity'::DOUBLE PRECISION,
                '-Infinity'::DOUBLE PRECISION,
                'NaN'::DOUBLE PRECISION
            )
        )
    ),

    CHECK (
        completed_at IS NULL OR started_at IS NULL
        OR completed_at >= started_at
    )
);

-- ---------------------------------------------------------
-- OPTIMIZATION ITERATION HISTORY
-- ---------------------------------------------------------

CREATE TABLE optimization_iterations (
    experiment_id BIGINT NOT NULL
        REFERENCES optimization_experiments(experiment_id)
        ON DELETE CASCADE,

    iteration_number INTEGER NOT NULL
        CHECK (iteration_number >= 0),

    coordinates DOUBLE PRECISION[] NOT NULL,

    function_value DOUBLE PRECISION NOT NULL,

    gradient_norm DOUBLE PRECISION NOT NULL
        CHECK (gradient_norm >= 0),

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (experiment_id, iteration_number)
);

-- ---------------------------------------------------------
-- PERFORMANCE INDEXES
-- ---------------------------------------------------------

CREATE INDEX idx_points_field
    ON calculus_points(field_id);

CREATE INDEX idx_partials_point
    ON partial_derivatives(point_id, variable_index);

CREATE INDEX idx_gradients_field_point
    ON gradient_results(field_id, point_id);

CREATE INDEX idx_directional_field
    ON directional_derivatives(field_id, point_id);

CREATE INDEX idx_experiments_status
    ON optimization_experiments(status, started_at DESC);

CREATE INDEX idx_iterations_experiment
    ON optimization_iterations(experiment_id, iteration_number DESC);

-- ---------------------------------------------------------
-- VALIDATION FUNCTION
-- ---------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_coordinates(
    p_field_id BIGINT,
    p_coordinates DOUBLE PRECISION[]
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    expected_dimension INTEGER;
BEGIN
    SELECT dimension
    INTO expected_dimension
    FROM scalar_fields
    WHERE field_id = p_field_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Scalar field % does not exist', p_field_id;
    END IF;

    IF p_coordinates IS NULL THEN
        RAISE EXCEPTION 'Coordinates cannot be NULL';
    END IF;

    IF cardinality(p_coordinates) <> expected_dimension THEN
        RAISE EXCEPTION
            'Expected % coordinates, received %',
            expected_dimension,
            cardinality(p_coordinates);
    END IF;

    IF array_position(p_coordinates, NULL) IS NOT NULL THEN
        RAISE EXCEPTION 'Coordinates cannot contain NULL';
    END IF;

    IF array_position(
        p_coordinates,
        'Infinity'::DOUBLE PRECISION
    ) IS NOT NULL
    OR array_position(
        p_coordinates,
        '-Infinity'::DOUBLE PRECISION
    ) IS NOT NULL
    OR array_position(
        p_coordinates,
        'NaN'::DOUBLE PRECISION
    ) IS NOT NULL THEN
        RAISE EXCEPTION 'Coordinates must be finite';
    END IF;

    RETURN TRUE;
END;
$$;

-- ---------------------------------------------------------
-- NUMERICAL SCALAR FIELD EVALUATOR
--
-- Supports:
-- f(x,y,z) = x²y + y²z + z²x
-- f(x,y) = (x-2)² + 2(y+1)²
-- ---------------------------------------------------------

CREATE OR REPLACE FUNCTION evaluate_field(
    p_field_id BIGINT,
    p_coordinates DOUBLE PRECISION[]
)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    result DOUBLE PRECISION;
BEGIN
    PERFORM validate_coordinates(p_field_id, p_coordinates);

    CASE p_field_id
        WHEN 1 THEN
            result :=
                p_coordinates[1] ^ 2 * p_coordinates[2]
                + p_coordinates[2] ^ 2 * p_coordinates[3]
                + p_coordinates[3] ^ 2 * p_coordinates[1];

        WHEN 2 THEN
            result :=
                (p_coordinates[1] - 2) ^ 2
                + 2 * (p_coordinates[2] + 1) ^ 2;

        ELSE
            RAISE EXCEPTION
                'No evaluator registered for field %',
                p_field_id;
    END CASE;

    IF result IS NULL OR result = 'Infinity'::DOUBLE PRECISION
       OR result = '-Infinity'::DOUBLE PRECISION
       OR result = 'NaN'::DOUBLE PRECISION THEN
        RAISE EXCEPTION 'Function evaluation produced invalid result';
    END IF;

    RETURN result;
END;
$$;

-- ---------------------------------------------------------
-- PARTIAL DERIVATIVE FUNCTION
--
-- Central difference:
-- [f(x + h e_i) - f(x - h e_i)] / 2h
-- ---------------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_partial_derivative(
    p_field_id BIGINT,
    p_coordinates DOUBLE PRECISION[],
    p_variable_index INTEGER,
    p_step DOUBLE PRECISION DEFAULT 0.00001
)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    positive_point DOUBLE PRECISION[];
    negative_point DOUBLE PRECISION[];
    dimension_count INTEGER;
    result DOUBLE PRECISION;
BEGIN
    PERFORM validate_coordinates(p_field_id, p_coordinates);

    dimension_count := cardinality(p_coordinates);

    IF p_variable_index < 1
       OR p_variable_index > dimension_count THEN
        RAISE EXCEPTION 'Invalid variable index %', p_variable_index;
    END IF;

    IF p_step IS NULL OR p_step <= 0
       OR p_step = 'Infinity'::DOUBLE PRECISION
       OR p_step = 'NaN'::DOUBLE PRECISION THEN
        RAISE EXCEPTION 'Invalid differentiation step';
    END IF;

    positive_point := p_coordinates;
    negative_point := p_coordinates;

    positive_point[p_variable_index] :=
        positive_point[p_variable_index] + p_step;

    negative_point[p_variable_index] :=
        negative_point[p_variable_index] - p_step;

    result := (
        evaluate_field(p_field_id, positive_point)
        - evaluate_field(p_field_id, negative_point)
    ) / (2 * p_step);

    IF result = 'Infinity'::DOUBLE PRECISION
       OR result = '-Infinity'::DOUBLE PRECISION
       OR result = 'NaN'::DOUBLE PRECISION THEN
        RAISE EXCEPTION 'Partial derivative is non-finite';
    END IF;

    RETURN result;
END;
$$;

-- ---------------------------------------------------------
-- GRADIENT FUNCTION
--
-- Returns an array containing all first-order partials.
-- ---------------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_gradient(
    p_field_id BIGINT,
    p_coordinates DOUBLE PRECISION[],
    p_step DOUBLE PRECISION DEFAULT 0.00001
)
RETURNS DOUBLE PRECISION[]
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    result DOUBLE PRECISION[] := ARRAY[]::DOUBLE PRECISION[];
    i INTEGER;
BEGIN
    PERFORM validate_coordinates(p_field_id, p_coordinates);

    FOR i IN 1..cardinality(p_coordinates) LOOP
        result := array_append(
            result,
            calculate_partial_derivative(
                p_field_id,
                p_coordinates,
                i,
                p_step
            )
        );
    END LOOP;

    RETURN result;
END;
$$;

-- ---------------------------------------------------------
-- VECTOR MAGNITUDE
-- ---------------------------------------------------------

CREATE OR REPLACE FUNCTION vector_magnitude(
    p_vector DOUBLE PRECISION[]
)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    result DOUBLE PRECISION;
BEGIN
    IF p_vector IS NULL OR cardinality(p_vector) = 0 THEN
        RAISE EXCEPTION 'Vector cannot be empty';
    END IF;

    IF array_position(p_vector, NULL) IS NOT NULL
       OR array_position(
            p_vector,
            'Infinity'::DOUBLE PRECISION
       ) IS NOT NULL
       OR array_position(
            p_vector,
            '-Infinity'::DOUBLE PRECISION
       ) IS NOT NULL
       OR array_position(
            p_vector,
            'NaN'::DOUBLE PRECISION
       ) IS NOT NULL THEN
        RAISE EXCEPTION 'Vector contains invalid values';
    END IF;

    SELECT sqrt(sum(value * value))
    INTO result
    FROM unnest(p_vector) AS coordinates(value);

    IF result = 'Infinity'::DOUBLE PRECISION
       OR result = 'NaN'::DOUBLE PRECISION THEN
        RAISE EXCEPTION 'Vector magnitude overflow';
    END IF;

    RETURN result;
END;
$$;

-- ---------------------------------------------------------
-- DIRECTIONAL DERIVATIVE
--
-- D_u f = grad(f) dot u
-- The supplied direction is normalized.
-- ---------------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_directional_derivative(
    p_field_id BIGINT,
    p_coordinates DOUBLE PRECISION[],
    p_direction DOUBLE PRECISION[]
)
RETURNS TABLE (
    gradient_vector DOUBLE PRECISION[],
    unit_direction DOUBLE PRECISION[],
    directional_value DOUBLE PRECISION
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    magnitude DOUBLE PRECISION;
    i INTEGER;
BEGIN
    PERFORM validate_coordinates(p_field_id, p_coordinates);

    PERFORM validate_coordinates(p_field_id, p_direction);

    magnitude := vector_magnitude(p_direction);

    IF magnitude <= 1e-14 THEN
        RAISE EXCEPTION 'Direction cannot be zero';
    END IF;

    gradient_vector := calculate_gradient(
        p_field_id,
        p_coordinates
    );

    unit_direction := ARRAY[]::DOUBLE PRECISION[];

    FOR i IN 1..cardinality(p_direction) LOOP
        unit_direction := array_append(
            unit_direction,
            p_direction[i] / magnitude
        );
    END LOOP;

    SELECT sum(g * u)
    INTO directional_value
    FROM unnest(gradient_vector, unit_direction)
         AS components(g, u);

    RETURN NEXT;
END;
$$;

-- ---------------------------------------------------------
-- STORE A COMPLETE CALCULUS ANALYSIS
-- ---------------------------------------------------------

CREATE OR REPLACE PROCEDURE record_calculus_analysis(
    p_field_id BIGINT,
    p_point_id BIGINT,
    p_step DOUBLE PRECISION DEFAULT 0.00001
)
LANGUAGE plpgsql
AS $$
DECLARE
    coordinates DOUBLE PRECISION[];
    gradient_values DOUBLE PRECISION[];
    gradient_id_value BIGINT;
    derivative_value DOUBLE PRECISION;
    i INTEGER;
BEGIN
    SELECT cp.coordinates
    INTO coordinates
    FROM calculus_points cp
    WHERE cp.point_id = p_point_id
      AND cp.field_id = p_field_id
    FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Point does not exist for this field';
    END IF;

    gradient_values := calculate_gradient(
        p_field_id,
        coordinates,
        p_step
    );

    FOR i IN 1..cardinality(coordinates) LOOP
        derivative_value := calculate_partial_derivative(
            p_field_id,
            coordinates,
            i,
            p_step
        );

        INSERT INTO partial_derivatives (
            field_id,
            point_id,
            variable_index,
            derivative_value,
            method,
            step_size
        )
        VALUES (
            p_field_id,
            p_point_id,
            i,
            derivative_value,
            'central_difference',
            p_step
        )
        ON CONFLICT (
            field_id,
            point_id,
            variable_index,
            method,
            step_size
        )
        DO UPDATE SET
            derivative_value = EXCLUDED.derivative_value,
            calculated_at = CURRENT_TIMESTAMP;
    END LOOP;

    INSERT INTO gradient_results (
        field_id,
        point_id,
        components,
        magnitude
    )
    VALUES (
        p_field_id,
        p_point_id,
        gradient_values,
        vector_magnitude(gradient_values)
    )
    RETURNING gradient_id INTO gradient_id_value;

END;
$$;

-- ---------------------------------------------------------
-- BRANCH-FREE OPTIMIZATION UPDATE PROCEDURE
--
-- One iteration is atomic. The experiment row is locked
-- to prevent concurrent workers updating the same experiment.
-- ---------------------------------------------------------

CREATE OR REPLACE PROCEDURE execute_optimization_iteration(
    p_experiment_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    experiment_row optimization_experiments%ROWTYPE;
    gradient_values DOUBLE PRECISION[];
    candidate DOUBLE PRECISION[];
    candidate_value DOUBLE PRECISION;
    current_norm DOUBLE PRECISION;
    step DOUBLE PRECISION;
    maximum_iterations INTEGER;
    direction_sign DOUBLE PRECISION;
    i INTEGER;
    improved BOOLEAN;
BEGIN
    SELECT *
    INTO experiment_row
    FROM optimization_experiments
    WHERE experiment_id = p_experiment_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Experiment % does not exist', p_experiment_id;
    END IF;

    IF experiment_row.status NOT IN ('created', 'running') THEN
        RAISE EXCEPTION 'Experiment is not active';
    END IF;

    SELECT step_size, max_iterations
    INTO step, maximum_iterations
    FROM numerical_configurations
    WHERE configuration_id = experiment_row.configuration_id;

    IF experiment_row.iteration_count >= maximum_iterations THEN
        UPDATE optimization_experiments
        SET status = 'maximum_iterations',
            completed_at = CURRENT_TIMESTAMP
        WHERE experiment_id = p_experiment_id;

        RETURN;
    END IF;

    gradient_values := calculate_gradient(
        experiment_row.field_id,
        experiment_row.current_point,
        step
    );

    current_norm := vector_magnitude(gradient_values);

    IF current_norm <= (
        SELECT tolerance
        FROM numerical_configurations
        WHERE configuration_id = experiment_row.configuration_id
    ) THEN
        UPDATE optimization_experiments
        SET status = 'converged',
            gradient_norm = current_norm,
            completed_at = CURRENT_TIMESTAMP
        WHERE experiment_id = p_experiment_id;

        RETURN;
    END IF;

    direction_sign := CASE experiment_row.mode
        WHEN 'minimize' THEN -1.0
        WHEN 'maximize' THEN 1.0
    END;

    candidate := experiment_row.current_point;

    FOR i IN 1..cardinality(candidate) LOOP
        candidate[i] := candidate[i]
            + direction_sign
            * experiment_row.learning_rate
            * gradient_values[i];
    END LOOP;

    candidate_value := evaluate_field(
        experiment_row.field_id,
        candidate
    );

    improved := CASE experiment_row.mode
        WHEN 'minimize' THEN
            candidate_value <= experiment_row.current_value
        WHEN 'maximize' THEN
            candidate_value >= experiment_row.current_value
    END;

    IF NOT improved THEN
        UPDATE optimization_experiments
        SET status = 'diverged',
            gradient_norm = current_norm,
            completed_at = CURRENT_TIMESTAMP
        WHERE experiment_id = p_experiment_id;

        RETURN;
    END IF;

    UPDATE optimization_experiments
    SET current_point = candidate,
        current_value = candidate_value,
        gradient_norm = current_norm,
        iteration_count = iteration_count + 1,
        status = 'running',
        started_at = COALESCE(started_at, CURRENT_TIMESTAMP)
    WHERE experiment_id = p_experiment_id;

    INSERT INTO optimization_iterations (
        experiment_id,
        iteration_number,
        coordinates,
        function_value,
        gradient_norm
    )
    VALUES (
        p_experiment_id,
        experiment_row.iteration_count + 1,
        candidate,
        candidate_value,
        current_norm
    );

END;
$$;

-- ---------------------------------------------------------
-- REPORTING VIEW
-- ---------------------------------------------------------

CREATE OR REPLACE VIEW calculus_analysis_report AS
SELECT
    sf.field_name,
    cp.label AS point_label,
    cp.coordinates,
    pr.variable_index,
    pr.derivative_value,
    pr.method,
    gr.components AS gradient,
    gr.magnitude AS gradient_magnitude,
    pr.calculated_at
FROM scalar_fields sf
JOIN calculus_points cp
    ON cp.field_id = sf.field_id
LEFT JOIN partial_derivatives pr
    ON pr.point_id = cp.point_id
LEFT JOIN gradient_results gr
    ON gr.point_id = cp.point_id
   AND gr.field_id = sf.field_id;

-- ---------------------------------------------------------
-- OPTIMIZATION REPORT
-- ---------------------------------------------------------

CREATE OR REPLACE VIEW optimization_report AS
SELECT
    oe.experiment_id,
    sf.field_name,
    oe.mode,
    oe.initial_point_id,
    oe.current_point,
    oe.current_value,
    oe.gradient_norm,
    oe.iteration_count,
    oe.status,
    oe.started_at,
    oe.completed_at
FROM optimization_experiments oe
JOIN scalar_fields sf
    ON sf.field_id = oe.field_id;

-- ---------------------------------------------------------
-- SAMPLE MATHEMATICAL FUNCTIONS
-- ---------------------------------------------------------

INSERT INTO scalar_fields (
    field_name,
    mathematical_expression,
    dimension,
    description
)
VALUES
(
    'cubic_polynomial',
    'x^2*y + y^2*z + z^2*x',
    3,
    'Three-variable polynomial for partial and directional derivatives.'
),
(
    'convex_quadratic',
    '(x-2)^2 + 2*(y+1)^2',
    2,
    'Convex quadratic objective with global minimum at (2,-1).'
);

INSERT INTO numerical_configurations (
    configuration_name,
    step_size,
    tolerance,
    max_iterations
)
VALUES
(
    'standard_precision',
    0.00001,
    0.0000001,
    2000
),
(
    'high_precision',
    0.000001,
    0.00000001,
    5000
);

INSERT INTO calculus_points (
    field_id,
    coordinates,
    label
)
VALUES
(1, ARRAY[1.0, 2.0, 3.0], 'Polynomial evaluation point'),
(1, ARRAY[2.0, 1.0, 1.0], 'Second polynomial point'),
(2, ARRAY[8.0, 5.0], 'Quadratic initial point'),
(2, ARRAY[2.0, -1.0], 'Known quadratic minimum');

-- ---------------------------------------------------------
-- RECORD CALCULUS ANALYSIS
-- ---------------------------------------------------------

CALL record_calculus_analysis(1, 1, 0.00001);

CALL record_calculus_analysis(1, 2, 0.00001);

CALL record_calculus_analysis(2, 3, 0.00001);

CALL record_calculus_analysis(2, 4, 0.00001);

-- ---------------------------------------------------------
-- DIRECTIONAL DERIVATIVE EXAMPLE
-- ---------------------------------------------------------

INSERT INTO directional_derivatives (
    field_id,
    point_id,
    direction,
    unit_direction,
    derivative_value,
    gradient_id
)
SELECT
    1,
    1,
    ARRAY[1.0, 1.0, 0.0],
    result.unit_direction,
    result.directional_value,
    (
        SELECT gradient_id
        FROM gradient_results
        WHERE field_id = 1
          AND point_id = 1
        ORDER BY calculated_at DESC
        LIMIT 1
    )
FROM calculate_directional_derivative(
    1,
    ARRAY[1.0, 2.0, 3.0],
    ARRAY[1.0, 1.0, 0.0]
) AS result;

-- ---------------------------------------------------------
-- OPTIMIZATION EXPERIMENT
-- ---------------------------------------------------------

INSERT INTO optimization_experiments (
    field_id,
    initial_point_id,
    configuration_id,
    mode,
    learning_rate,
    current_point,
    current_value,
    status
)
VALUES (
    2,
    3,
    1,
    'minimize',
    0.1,
    ARRAY[8.0, 5.0],
    evaluate_field(2, ARRAY[8.0, 5.0]),
    'created'
);

-- Execute a controlled batch of optimization iterations.
DO $$
DECLARE
    experiment_key BIGINT;
    iteration INTEGER;
    current_status experiment_status;
BEGIN
    SELECT experiment_id
    INTO experiment_key
    FROM optimization_experiments
    WHERE field_id = 2
    ORDER BY experiment_id DESC
    LIMIT 1;

    FOR iteration IN 1..2000 LOOP
        SELECT status
        INTO current_status
        FROM optimization_experiments
        WHERE experiment_id = experiment_key;

        EXIT WHEN current_status NOT IN ('created', 'running');

        CALL execute_optimization_iteration(experiment_key);
    END LOOP;
END;
$$;

COMMIT;

-- ---------------------------------------------------------
-- RETRIEVAL QUERIES
-- ---------------------------------------------------------

SELECT *
FROM calculus_analysis_report
ORDER BY field_name, point_label, variable_index;

SELECT
    field_name,
    coordinates,
    gradient,
    gradient_magnitude
FROM calculus_analysis_report
WHERE gradient IS NOT NULL
GROUP BY field_name, coordinates, gradient, gradient_magnitude;

-- ---------------------------------------------------------
-- DIRECT PARTIAL DERIVATIVE EVALUATION
-- ---------------------------------------------------------

SELECT
    calculate_partial_derivative(
        1,
        ARRAY[1.0, 2.0, 3.0],
        1,
        0.00001
    ) AS df_dx,

    calculate_partial_derivative(
        1,
        ARRAY[1.0, 2.0, 3.0],
        2,
        0.00001
    ) AS df_dy,

    calculate_partial_derivative(
        1,
        ARRAY[1.0, 2.0, 3.0],
        3,
        0.00001
    ) AS df_dz;

-- ---------------------------------------------------------
-- GRADIENT EVALUATION
-- ---------------------------------------------------------

SELECT calculate_gradient(
    1,
    ARRAY[1.0, 2.0, 3.0]
) AS gradient_vector;

-- ---------------------------------------------------------
-- DIRECTIONAL DERIVATIVE EVALUATION
-- ---------------------------------------------------------

SELECT *
FROM calculate_directional_derivative(
    1,
    ARRAY[1.0, 2.0, 3.0],
    ARRAY[1.0, 1.0, 0.0]
);

-- ---------------------------------------------------------
-- AGGREGATION AND REPORTING
-- ---------------------------------------------------------

SELECT
    sf.field_name,
    COUNT(DISTINCT cp.point_id) AS analyzed_points,
    COUNT(pr.derivative_id) AS derivative_calculations,
    ROUND(AVG(pr.derivative_value)::NUMERIC, 6)
        AS average_partial_derivative,
    ROUND(MAX(gr.magnitude)::NUMERIC, 6)
        AS maximum_gradient_magnitude
FROM scalar_fields sf
LEFT JOIN calculus_points cp
    ON cp.field_id = sf.field_id
LEFT JOIN partial_derivatives pr
    ON pr.point_id = cp.point_id
LEFT JOIN gradient_results gr
    ON gr.point_id = cp.point_id
   AND gr.field_id = sf.field_id
GROUP BY sf.field_id, sf.field_name
ORDER BY sf.field_name;

-- ---------------------------------------------------------
-- OPTIMIZATION STATUS REPORT
-- ---------------------------------------------------------

SELECT *
FROM optimization_report
ORDER BY experiment_id;

-- ---------------------------------------------------------
-- ITERATION HISTORY
-- ---------------------------------------------------------

SELECT
    experiment_id,
    iteration_number,
    coordinates,
    function_value,
    gradient_norm
FROM optimization_iterations
ORDER BY experiment_id, iteration_number;

-- ---------------------------------------------------------
-- VALIDATION QUERIES
-- ---------------------------------------------------------

SELECT
    field_id,
    field_name,
    dimension,
    cardinality(
        calculate_gradient(
            field_id,
            CASE field_id
                WHEN 1 THEN ARRAY[1.0, 2.0, 3.0]
                WHEN 2 THEN ARRAY[2.0, -1.0]
            END
        )
    ) = dimension AS dimension_valid
FROM scalar_fields;

-- ---------------------------------------------------------
-- FAILURE CASES
--
-- Run separately to observe expected validation errors.
-- Each statement should fail without corrupting stored data.
-- ---------------------------------------------------------

-- Invalid point dimension:
-- SELECT evaluate_field(1, ARRAY[1.0, 2.0]);

-- Invalid variable index:
-- SELECT calculate_partial_derivative(
--     1, ARRAY[1.0, 2.0, 3.0], 4
-- );

-- Zero direction:
-- SELECT * FROM calculate_directional_derivative(
--     1, ARRAY[1.0, 2.0, 3.0], ARRAY[0.0, 0.0, 0.0]
-- );

-- Invalid step:
-- SELECT calculate_partial_derivative(
--     1, ARRAY[1.0, 2.0, 3.0], 1, -0.01
-- );
