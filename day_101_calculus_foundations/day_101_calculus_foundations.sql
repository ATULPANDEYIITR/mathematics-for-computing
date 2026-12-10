/*
===============================================================================
CALCULUS FOUNDATIONS
PostgreSQL 14+

Topics:
1. Limits
2. Continuity
3. Derivatives
4. Derivative rules

The database stores polynomial functions, evaluates their values,
calculates exact polynomial derivatives, records numerical experiments,
and classifies continuity and differentiability.

Polynomial coefficient convention:
[a0, a1, a2, ...] represents a0 + a1*x + a2*x^2 + ...

The implementation uses PL/pgSQL and PostgreSQL arrays.
===============================================================================
*/

BEGIN;

CREATE SCHEMA IF NOT EXISTS calculus;

SET search_path TO calculus, public;

-- ---------------------------------------------------------------------------
-- DOMAIN MODEL
-- ---------------------------------------------------------------------------

CREATE TYPE continuity_status AS ENUM (
    'continuous',
    'discontinuous',
    'undefined',
    'inconclusive'
);

CREATE TYPE experiment_type AS ENUM (
    'function_evaluation',
    'limit',
    'continuity',
    'derivative',
    'one_sided_derivative'
);

CREATE TABLE mathematical_functions (
    function_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    function_name VARCHAR(150) NOT NULL UNIQUE,

    description TEXT NOT NULL,

    coefficients DOUBLE PRECISION[] NOT NULL,

    is_active BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_function_name
        CHECK (length(trim(function_name)) > 0),

    CONSTRAINT valid_coefficients
        CHECK (
            cardinality(coefficients) BETWEEN 1 AND 100
            AND array_position(coefficients, NULL) IS NULL
            AND array_position(coefficients, 'Infinity'::DOUBLE PRECISION) IS NULL
            AND array_position(coefficients, '-Infinity'::DOUBLE PRECISION) IS NULL
            AND array_position(coefficients, 'NaN'::DOUBLE PRECISION) IS NULL
        )
);

CREATE TABLE calculus_experiments (
    experiment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    function_id BIGINT NOT NULL
        REFERENCES mathematical_functions(function_id)
        ON DELETE RESTRICT,

    experiment experiment_type NOT NULL,

    evaluation_point DOUBLE PRECISION NOT NULL,

    step_size DOUBLE PRECISION,

    tolerance DOUBLE PRECISION NOT NULL DEFAULT 0.00001,

    function_value DOUBLE PRECISION,

    left_value DOUBLE PRECISION,

    right_value DOUBLE PRECISION,

    calculated_value DOUBLE PRECISION,

    error_estimate DOUBLE PRECISION,

    continuity continuity_status,

    result_exists BOOLEAN,

    explanation TEXT NOT NULL DEFAULT '',

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_evaluation_point
        CHECK (
            evaluation_point <> 'Infinity'::DOUBLE PRECISION
            AND evaluation_point <> '-Infinity'::DOUBLE PRECISION
            AND evaluation_point <> 'NaN'::DOUBLE PRECISION
        ),

    CONSTRAINT valid_step_size
        CHECK (
            step_size IS NULL OR
            (
                step_size > 0
                AND step_size <> 'Infinity'::DOUBLE PRECISION
                AND step_size <> 'NaN'::DOUBLE PRECISION
            )
        ),

    CONSTRAINT valid_tolerance
        CHECK (
            tolerance > 0
            AND tolerance <> 'Infinity'::DOUBLE PRECISION
            AND tolerance <> 'NaN'::DOUBLE PRECISION
        ),

    CONSTRAINT valid_result_error
        CHECK (
            error_estimate IS NULL OR error_estimate >= 0
        )
);

CREATE INDEX idx_calculus_function_experiments
    ON calculus_experiments(function_id, created_at DESC);

CREATE INDEX idx_calculus_experiment_type
    ON calculus_experiments(experiment, created_at DESC);

CREATE INDEX idx_calculus_continuity
    ON calculus_experiments(continuity)
    WHERE continuity IS NOT NULL;

-- ---------------------------------------------------------------------------
-- FUNCTION EVALUATION
-- HORNER'S METHOD
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION evaluate_polynomial(
    p_coefficients DOUBLE PRECISION[],
    p_x DOUBLE PRECISION
)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    result_value DOUBLE PRECISION := 0;
    coefficient_index INTEGER;
BEGIN
    IF cardinality(p_coefficients) = 0 THEN
        RAISE EXCEPTION 'Polynomial coefficients cannot be empty.';
    END IF;

    IF p_x IN (
        'Infinity'::DOUBLE PRECISION,
        '-Infinity'::DOUBLE PRECISION,
        'NaN'::DOUBLE PRECISION
    ) THEN
        RAISE EXCEPTION 'Input must be finite.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM unnest(p_coefficients) AS c(value)
        WHERE value IS NULL
           OR value IN (
               'Infinity'::DOUBLE PRECISION,
               '-Infinity'::DOUBLE PRECISION,
               'NaN'::DOUBLE PRECISION
           )
    ) THEN
        RAISE EXCEPTION 'Polynomial coefficients must be finite.';
    END IF;

    FOR coefficient_index IN
        REVERSE cardinality(p_coefficients)..1
    LOOP
        result_value :=
            result_value * p_x +
            p_coefficients[coefficient_index];

        IF result_value IN (
            'Infinity'::DOUBLE PRECISION,
            '-Infinity'::DOUBLE PRECISION,
            'NaN'::DOUBLE PRECISION
        ) THEN
            RAISE EXCEPTION 'Polynomial evaluation overflow.';
        END IF;
    END LOOP;

    RETURN result_value;
END;
$$;

-- ---------------------------------------------------------------------------
-- SYMBOLIC POLYNOMIAL DIFFERENTIATION
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION differentiate_polynomial(
    p_coefficients DOUBLE PRECISION[]
)
RETURNS DOUBLE PRECISION[]
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    result_coefficients DOUBLE PRECISION[];
    coefficient_index INTEGER;
BEGIN
    IF cardinality(p_coefficients) = 0 THEN
        RAISE EXCEPTION 'Cannot differentiate an empty polynomial.';
    END IF;

    IF cardinality(p_coefficients) = 1 THEN
        RETURN ARRAY[0.0]::DOUBLE PRECISION[];
    END IF;

    result_coefficients := ARRAY[]::DOUBLE PRECISION[];

    FOR coefficient_index IN
        2..cardinality(p_coefficients)
    LOOP
        result_coefficients := array_append(
            result_coefficients,
            p_coefficients[coefficient_index] *
            (coefficient_index - 1)
        );
    END LOOP;

    RETURN result_coefficients;
END;
$$;

-- ---------------------------------------------------------------------------
-- CENTRAL DIFFERENCE DERIVATIVE
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION numerical_derivative(
    p_function_id BIGINT,
    p_x DOUBLE PRECISION,
    p_h DOUBLE PRECISION DEFAULT 0.0001
)
RETURNS TABLE (
    derivative_value DOUBLE PRECISION,
    error_estimate DOUBLE PRECISION
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    coefficients DOUBLE PRECISION[];
    coarse_value DOUBLE PRECISION;
    fine_value DOUBLE PRECISION;
    improved_value DOUBLE PRECISION;
BEGIN
    IF p_x IN (
        'Infinity'::DOUBLE PRECISION,
        '-Infinity'::DOUBLE PRECISION,
        'NaN'::DOUBLE PRECISION
    ) THEN
        RAISE EXCEPTION 'Differentiation point must be finite.';
    END IF;

    IF p_h <= 0 OR p_h IN (
        'Infinity'::DOUBLE PRECISION,
        'NaN'::DOUBLE PRECISION
    ) THEN
        RAISE EXCEPTION 'Step size must be positive and finite.';
    END IF;

    SELECT f.coefficients
    INTO coefficients
    FROM mathematical_functions f
    WHERE f.function_id = p_function_id
      AND f.is_active = TRUE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active mathematical function not found.';
    END IF;

    coarse_value := (
        evaluate_polynomial(coefficients, p_x + p_h) -
        evaluate_polynomial(coefficients, p_x - p_h)
    ) / (2 * p_h);

    fine_value := (
        evaluate_polynomial(coefficients, p_x + p_h / 2) -
        evaluate_polynomial(coefficients, p_x - p_h / 2)
    ) / p_h;

    -- Central differences have second-order truncation error.
    -- Richardson extrapolation removes the leading error term.
    improved_value :=
        fine_value + (fine_value - coarse_value) / 3;

    derivative_value := improved_value;

    error_estimate := abs(improved_value - fine_value);

    RETURN NEXT;
END;
$$;

-- ---------------------------------------------------------------------------
-- LIMIT ESTIMATION
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION estimate_limit(
    p_function_id BIGINT,
    p_point DOUBLE PRECISION,
    p_tolerance DOUBLE PRECISION DEFAULT 0.00001,
    p_iterations INTEGER DEFAULT 20
)
RETURNS TABLE (
    left_limit DOUBLE PRECISION,
    right_limit DOUBLE PRECISION,
    limit_value DOUBLE PRECISION,
    exists_limit BOOLEAN
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    coefficients DOUBLE PRECISION[];

    iteration_number INTEGER;

    distance_value DOUBLE PRECISION;

    left_samples DOUBLE PRECISION[] := ARRAY[]::DOUBLE PRECISION[];
    right_samples DOUBLE PRECISION[] := ARRAY[]::DOUBLE PRECISION[];

    left_count INTEGER := 0;
    right_count INTEGER := 0;

    left_average DOUBLE PRECISION;
    right_average DOUBLE PRECISION;

    left_spread DOUBLE PRECISION;
    right_spread DOUBLE PRECISION;

BEGIN
    IF p_point IN (
        'Infinity'::DOUBLE PRECISION,
        '-Infinity'::DOUBLE PRECISION,
        'NaN'::DOUBLE PRECISION
    ) THEN
        RAISE EXCEPTION 'Limit point must be finite.';
    END IF;

    IF p_tolerance <= 0 OR p_tolerance IN (
        'Infinity'::DOUBLE PRECISION,
        'NaN'::DOUBLE PRECISION
    ) THEN
        RAISE EXCEPTION 'Invalid tolerance.';
    END IF;

    IF p_iterations < 3 OR p_iterations > 100 THEN
        RAISE EXCEPTION 'Iterations must be between 3 and 100.';
    END IF;

    SELECT f.coefficients
    INTO coefficients
    FROM mathematical_functions f
    WHERE f.function_id = p_function_id
      AND f.is_active = TRUE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active mathematical function not found.';
    END IF;

    FOR iteration_number IN 0..p_iterations - 1
    LOOP
        distance_value := 0.1 / power(2.0, iteration_number);

        IF distance_value < 1e-12 THEN
            EXIT;
        END IF;

        BEGIN
            left_samples := array_append(
                left_samples,
                evaluate_polynomial(
                    coefficients,
                    p_point - distance_value
                )
            );

            left_count := left_count + 1;

        EXCEPTION WHEN numeric_value_out_of_range THEN
            NULL;
        END;

        BEGIN
            right_samples := array_append(
                right_samples,
                evaluate_polynomial(
                    coefficients,
                    p_point + distance_value
                )
            );

            right_count := right_count + 1;

        EXCEPTION WHEN numeric_value_out_of_range THEN
            NULL;
        END;
    END LOOP;

    IF left_count < 3 OR right_count < 3 THEN
        left_limit := NULL;
        right_limit := NULL;
        limit_value := NULL;
        exists_limit := FALSE;

        RETURN NEXT;
        RETURN;
    END IF;

    left_average := (
        left_samples[left_count - 2] +
        left_samples[left_count - 1] +
        left_samples[left_count]
    ) / 3;

    right_average := (
        right_samples[right_count - 2] +
        right_samples[right_count - 1] +
        right_samples[right_count]
    ) / 3;

    left_spread := greatest(
        left_samples[left_count - 2],
        left_samples[left_count - 1],
        left_samples[left_count]
    ) - least(
        left_samples[left_count - 2],
        left_samples[left_count - 1],
        left_samples[left_count]
    );

    right_spread := greatest(
        right_samples[right_count - 2],
        right_samples[right_count - 1],
        right_samples[right_count]
    ) - least(
        right_samples[right_count - 2],
        right_samples[right_count - 1],
        right_samples[right_count]
    );

    left_limit := left_average;
    right_limit := right_average;

    exists_limit :=
        left_spread <= p_tolerance
        AND right_spread <= p_tolerance
        AND abs(left_average - right_average) <= p_tolerance;

    IF exists_limit THEN
        limit_value := (left_average + right_average) / 2;
    ELSE
        limit_value := NULL;
    END IF;

    RETURN NEXT;
END;
$$;

-- ---------------------------------------------------------------------------
-- CONTINUITY EVALUATION
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION check_continuity(
    p_function_id BIGINT,
    p_point DOUBLE PRECISION,
    p_tolerance DOUBLE PRECISION DEFAULT 0.00001
)
RETURNS TABLE (
    status continuity_status,
    function_value DOUBLE PRECISION,
    limit_value DOUBLE PRECISION,
    explanation TEXT
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    coefficients DOUBLE PRECISION[];
    limit_result RECORD;
BEGIN
    SELECT f.coefficients
    INTO coefficients
    FROM mathematical_functions f
    WHERE f.function_id = p_function_id
      AND f.is_active = TRUE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active mathematical function not found.';
    END IF;

    BEGIN
        function_value :=
            evaluate_polynomial(coefficients, p_point);

    EXCEPTION WHEN numeric_value_out_of_range THEN
        status := 'undefined';
        limit_value := NULL;
        explanation := 'Function evaluation is outside its numerical domain.';

        RETURN NEXT;
        RETURN;
    END;

    SELECT *
    INTO limit_result
    FROM estimate_limit(
        p_function_id,
        p_point,
        p_tolerance,
        20
    );

    IF NOT limit_result.exists_limit THEN
        status := 'discontinuous';
        limit_value := NULL;
        explanation := 'A common finite two-sided limit was not established.';

        RETURN NEXT;
        RETURN;
    END IF;

    limit_value := limit_result.limit_value;

    IF abs(function_value - limit_value) <= p_tolerance THEN
        status := 'continuous';
        explanation := 'Function value equals the two-sided limit.';
    ELSE
        status := 'discontinuous';
        explanation := 'Function value differs from the two-sided limit.';
    END IF;

    RETURN NEXT;
END;
$$;

-- ---------------------------------------------------------------------------
-- EXPERIMENT PROCESSING PROCEDURE
-- ---------------------------------------------------------------------------

CREATE OR REPLACE PROCEDURE process_experiment(
    p_function_id BIGINT,
    p_experiment experiment_type,
    p_point DOUBLE PRECISION,
    p_step DOUBLE PRECISION DEFAULT 0.0001,
    p_tolerance DOUBLE PRECISION DEFAULT 0.00001
)
LANGUAGE plpgsql
AS $$
DECLARE
    calculated_derivative RECORD;
    calculated_limit RECORD;
    calculated_continuity RECORD;
    function_value DOUBLE PRECISION;
BEGIN
    IF p_experiment = 'function_evaluation' THEN

        SELECT evaluate_polynomial(
            f.coefficients,
            p_point
        )
        INTO function_value
        FROM mathematical_functions f
        WHERE f.function_id = p_function_id
          AND f.is_active = TRUE;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Function not found or inactive.';
        END IF;

        INSERT INTO calculus_experiments (
            function_id,
            experiment,
            evaluation_point,
            step_size,
            tolerance,
            function_value,
            calculated_value,
            explanation
        )
        VALUES (
            p_function_id,
            p_experiment,
            p_point,
            p_step,
            p_tolerance,
            function_value,
            function_value,
            'Polynomial evaluation using Horner method.'
        );

    ELSIF p_experiment = 'derivative' THEN

        SELECT *
        INTO calculated_derivative
        FROM numerical_derivative(
            p_function_id,
            p_point,
            p_step
        );

        INSERT INTO calculus_experiments (
            function_id,
            experiment,
            evaluation_point,
            step_size,
            tolerance,
            calculated_value,
            error_estimate,
            explanation
        )
        VALUES (
            p_function_id,
            p_experiment,
            p_point,
            p_step,
            p_tolerance,
            calculated_derivative.derivative_value,
            calculated_derivative.error_estimate,
            'Central difference with Richardson extrapolation.'
        );

    ELSIF p_experiment = 'limit' THEN

        SELECT *
        INTO calculated_limit
        FROM estimate_limit(
            p_function_id,
            p_point,
            p_tolerance,
            20
        );

        INSERT INTO calculus_experiments (
            function_id,
            experiment,
            evaluation_point,
            step_size,
            tolerance,
            left_value,
            right_value,
            calculated_value,
            result_exists,
            explanation
        )
        VALUES (
            p_function_id,
            p_experiment,
            p_point,
            p_step,
            p_tolerance,
            calculated_limit.left_limit,
            calculated_limit.right_limit,
            calculated_limit.limit_value,
            calculated_limit.exists_limit,
            'Comparison of left-hand and right-hand limit estimates.'
        );

    ELSIF p_experiment = 'continuity' THEN

        SELECT *
        INTO calculated_continuity
        FROM check_continuity(
            p_function_id,
            p_point,
            p_tolerance
        );

        INSERT INTO calculus_experiments (
            function_id,
            experiment,
            evaluation_point,
            step_size,
            tolerance,
            function_value,
            calculated_value,
            continuity,
            explanation
        )
        VALUES (
            p_function_id,
            p_experiment,
            p_point,
            p_step,
            p_tolerance,
            calculated_continuity.function_value,
            calculated_continuity.limit_value,
            calculated_continuity.status,
            calculated_continuity.explanation
        );

    ELSE
        RAISE EXCEPTION 'Unsupported experiment type: %', p_experiment;
    END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- DATABASE INTEGRITY TRIGGER
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_experiment_reference()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM mathematical_functions
        WHERE function_id = NEW.function_id
    ) THEN
        RAISE EXCEPTION 'Referenced mathematical function does not exist.';
    END IF;

    IF NEW.experiment = 'derivative'
       AND NEW.step_size IS NULL THEN
        RAISE EXCEPTION 'Derivative experiment requires a step size.';
    END IF;

    IF NEW.experiment = 'limit'
       AND NEW.result_exists IS NULL THEN
        RAISE EXCEPTION 'Limit experiment requires an existence result.';
    END IF;

    IF NEW.experiment = 'continuity'
       AND NEW.continuity IS NULL THEN
        RAISE EXCEPTION 'Continuity experiment requires a classification.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_experiment
BEFORE INSERT OR UPDATE
ON calculus_experiments
FOR EACH ROW
EXECUTE FUNCTION validate_experiment_reference();

-- ---------------------------------------------------------------------------
-- REPORTING VIEW
-- ---------------------------------------------------------------------------

CREATE OR REPLACE VIEW calculus_experiment_report AS
SELECT
    e.experiment_id,
    f.function_name,
    e.experiment,
    e.evaluation_point,
    e.function_value,
    e.left_value,
    e.right_value,
    e.calculated_value,
    e.error_estimate,
    e.continuity,
    e.result_exists,
    e.explanation,
    e.created_at
FROM calculus_experiments e
JOIN mathematical_functions f
    ON f.function_id = e.function_id;

-- ---------------------------------------------------------------------------
-- SAMPLE FUNCTIONS
-- ---------------------------------------------------------------------------

INSERT INTO mathematical_functions (
    function_name,
    description,
    coefficients
)
VALUES
(
    'quadratic',
    'f(x) = x^2',
    ARRAY[0.0, 0.0, 1.0]
),
(
    'cubic',
    'f(x) = x^3',
    ARRAY[0.0, 0.0, 0.0, 1.0]
),
(
    'polynomial',
    'f(x) = x^3 + x^2 + 2x + 1',
    ARRAY[1.0, 2.0, 1.0, 1.0]
),
(
    'constant',
    'f(x) = 7',
    ARRAY[7.0]
),
(
    'removable_example',
    'Polynomial extension of (x^2-1)/(x-1)',
    ARRAY[1.0, 1.0]
);

-- ---------------------------------------------------------------------------
-- FUNCTION RETRIEVAL
-- ---------------------------------------------------------------------------

SELECT
    function_id,
    function_name,
    description,
    coefficients
FROM mathematical_functions
WHERE is_active = TRUE
ORDER BY function_id;

-- ---------------------------------------------------------------------------
-- POLYNOMIAL EVALUATION
-- ---------------------------------------------------------------------------

SELECT
    function_name,
    evaluate_polynomial(coefficients, 2.0) AS value_at_2
FROM mathematical_functions
WHERE is_active = TRUE
ORDER BY function_name;

-- ---------------------------------------------------------------------------
-- SYMBOLIC DERIVATIVE RETRIEVAL
-- ---------------------------------------------------------------------------

SELECT
    function_name,
    coefficients AS original_coefficients,
    differentiate_polynomial(coefficients) AS derivative_coefficients
FROM mathematical_functions
WHERE is_active = TRUE
ORDER BY function_id;

-- ---------------------------------------------------------------------------
-- NUMERICAL DERIVATIVE EVALUATION
-- ---------------------------------------------------------------------------

SELECT
    f.function_name,
    d.derivative_value,
    d.error_estimate
FROM mathematical_functions f
CROSS JOIN LATERAL numerical_derivative(
    f.function_id,
    3.0,
    0.0001
) d
WHERE f.function_name = 'quadratic';

-- ---------------------------------------------------------------------------
-- LIMIT EVALUATION
-- ---------------------------------------------------------------------------

SELECT
    f.function_name,
    l.left_limit,
    l.right_limit,
    l.limit_value,
    l.exists_limit
FROM mathematical_functions f
CROSS JOIN LATERAL estimate_limit(
    f.function_id,
    2.0,
    0.00001,
    20
) l
WHERE f.function_name = 'quadratic';

-- ---------------------------------------------------------------------------
-- CONTINUITY EVALUATION
-- ---------------------------------------------------------------------------

SELECT
    f.function_name,
    c.status,
    c.function_value,
    c.limit_value,
    c.explanation
FROM mathematical_functions f
CROSS JOIN LATERAL check_continuity(
    f.function_id,
    2.0,
    0.00001
) c
WHERE f.function_name = 'quadratic';

-- ---------------------------------------------------------------------------
-- WORKFLOW PROCESSING
-- ---------------------------------------------------------------------------

DO $$
DECLARE
    quadratic_id BIGINT;
    cubic_id BIGINT;
BEGIN
    SELECT function_id INTO quadratic_id
    FROM calculus.mathematical_functions
    WHERE function_name = 'quadratic';

    SELECT function_id INTO cubic_id
    FROM calculus.mathematical_functions
    WHERE function_name = 'cubic';

    CALL calculus.process_experiment(
        quadratic_id,
        'function_evaluation',
        3.0
    );

    CALL calculus.process_experiment(
        quadratic_id,
        'limit',
        2.0
    );

    CALL calculus.process_experiment(
        quadratic_id,
        'derivative',
        3.0,
        0.0001
    );

    CALL calculus.process_experiment(
        quadratic_id,
        'continuity',
        2.0
    );

    CALL calculus.process_experiment(
        cubic_id,
        'derivative',
        2.0,
        0.0001
    );
END;
$$;

-- ---------------------------------------------------------------------------
-- EXPERIMENT RETRIEVAL
-- ---------------------------------------------------------------------------

SELECT *
FROM calculus_experiment_report
ORDER BY created_at DESC, experiment_id DESC;

-- ---------------------------------------------------------------------------
-- AGGREGATION
-- ---------------------------------------------------------------------------

SELECT
    function_name,
    experiment,
    COUNT(*) AS experiment_count,
    AVG(error_estimate) AS average_error,
    MAX(error_estimate) AS maximum_error
FROM calculus_experiment_report
GROUP BY function_name, experiment
ORDER BY function_name, experiment;

-- ---------------------------------------------------------------------------
-- CONTINUITY REPORT
-- ---------------------------------------------------------------------------

SELECT
    function_name,
    continuity,
    COUNT(*) AS classification_count
FROM calculus_experiment_report
WHERE continuity IS NOT NULL
GROUP BY function_name, continuity
ORDER BY function_name, continuity;

-- ---------------------------------------------------------------------------
-- VALIDATION QUERIES
-- ---------------------------------------------------------------------------

SELECT
    function_name,
    coefficients,
    differentiate_polynomial(coefficients) AS derivative,
    evaluate_polynomial(coefficients, 0.0) AS value_at_zero
FROM mathematical_functions
WHERE is_active = TRUE;

-- ---------------------------------------------------------------------------
-- TRANSACTION DEMONSTRATION
-- ---------------------------------------------------------------------------

SAVEPOINT calculus_validation_checkpoint;

-- A valid experiment is inserted within the transaction.
INSERT INTO calculus_experiments (
    function_id,
    experiment,
    evaluation_point,
    tolerance,
    calculated_value,
    explanation
)
SELECT
    function_id,
    'function_evaluation',
    5.0,
    0.00001,
    evaluate_polynomial(coefficients, 5.0),
    'Transactional evaluation demonstration.'
FROM mathematical_functions
WHERE function_name = 'quadratic';

-- The transaction can be reversed without affecting earlier records.
ROLLBACK TO SAVEPOINT calculus_validation_checkpoint;

-- ---------------------------------------------------------------------------
-- FINAL DATABASE STATE
-- ---------------------------------------------------------------------------

SELECT
    COUNT(*) AS registered_functions
FROM mathematical_functions;

SELECT
    COUNT(*) AS recorded_experiments
FROM calculus_experiments;

COMMIT;
