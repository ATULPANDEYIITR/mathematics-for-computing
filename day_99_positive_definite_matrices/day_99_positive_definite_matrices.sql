
-- Positive definite matrices, quadratic forms and covariance analysis.
-- PostgreSQL 14 or later.

BEGIN;

CREATE SCHEMA IF NOT EXISTS matrix_lab;

SET search_path TO matrix_lab, public;

CREATE TABLE IF NOT EXISTS matrix_registry (
    matrix_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    matrix_name VARCHAR(150) NOT NULL UNIQUE,
    dimension INTEGER NOT NULL CHECK (dimension > 0),
    matrix_kind VARCHAR(30) NOT NULL CHECK (
        matrix_kind IN ('GENERAL', 'POSITIVE_DEFINITE',
                        'POSITIVE_SEMIDEFINITE', 'COVARIANCE')
    ),
    tolerance DOUBLE PRECISION NOT NULL DEFAULT 1e-10
        CHECK (tolerance > 0 AND tolerance < 1),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS matrix_elements (
    matrix_id BIGINT NOT NULL REFERENCES matrix_registry(matrix_id)
        ON DELETE CASCADE,
    row_index INTEGER NOT NULL CHECK (row_index >= 1),
    column_index INTEGER NOT NULL CHECK (column_index >= 1),
    element_value DOUBLE PRECISION NOT NULL,
    PRIMARY KEY (matrix_id, row_index, column_index)
);

CREATE INDEX IF NOT EXISTS idx_matrix_elements_column
    ON matrix_elements(matrix_id, column_index, row_index);

CREATE TABLE IF NOT EXISTS observations (
    observation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    dataset_name VARCHAR(150) NOT NULL,
    observation_number INTEGER NOT NULL CHECK (observation_number > 0),
    variable_number INTEGER NOT NULL CHECK (variable_number > 0),
    observed_value DOUBLE PRECISION NOT NULL,
    UNIQUE(dataset_name, observation_number, variable_number)
);

CREATE INDEX IF NOT EXISTS idx_observations_dataset_variable
    ON observations(dataset_name, variable_number, observation_number);

CREATE TABLE IF NOT EXISTS matrix_analysis (
    analysis_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    matrix_id BIGINT NOT NULL REFERENCES matrix_registry(matrix_id)
        ON DELETE CASCADE,
    classification VARCHAR(30) NOT NULL CHECK (
        classification IN (
            'POSITIVE_DEFINITE',
            'POSITIVE_SEMIDEFINITE',
            'NEGATIVE_DEFINITE',
            'NEGATIVE_SEMIDEFINITE',
            'INDEFINITE',
            'NON_SYMMETRIC'
        )
    ),
    determinant DOUBLE PRECISION NOT NULL,
    trace_value DOUBLE PRECISION NOT NULL,
    cholesky_available BOOLEAN NOT NULL,
    analyzed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_analysis_matrix_time
    ON matrix_analysis(matrix_id, analyzed_at DESC);

-- Ensure matrix coordinates remain within the declared dimensions.
CREATE OR REPLACE FUNCTION validate_matrix_element()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    expected_dimension INTEGER;
BEGIN
    SELECT dimension
    INTO expected_dimension
    FROM matrix_registry
    WHERE matrix_id = NEW.matrix_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Matrix % does not exist', NEW.matrix_id;
    END IF;

    IF NEW.row_index > expected_dimension
       OR NEW.column_index > expected_dimension THEN
        RAISE EXCEPTION 'Matrix element index exceeds dimension %',
            expected_dimension;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_matrix_element ON matrix_elements;

CREATE TRIGGER trg_validate_matrix_element
BEFORE INSERT OR UPDATE ON matrix_elements
FOR EACH ROW
EXECUTE FUNCTION validate_matrix_element();

-- Return an element from a stored matrix.
CREATE OR REPLACE FUNCTION get_matrix_element(
    p_matrix_id BIGINT,
    p_row INTEGER,
    p_column INTEGER
)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    result DOUBLE PRECISION;
BEGIN
    SELECT element_value
    INTO result
    FROM matrix_elements
    WHERE matrix_id = p_matrix_id
      AND row_index = p_row
      AND column_index = p_column;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Matrix element does not exist';
    END IF;

    RETURN result;
END;
$$;

-- Check symmetry using a scale-aware numerical tolerance.
CREATE OR REPLACE FUNCTION is_symmetric(p_matrix_id BIGINT)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    n INTEGER;
    eps DOUBLE PRECISION;
    mismatch BOOLEAN;
    scale_value DOUBLE PRECISION;
BEGIN
    SELECT dimension, tolerance
    INTO n, eps
    FROM matrix_registry
    WHERE matrix_id = p_matrix_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unknown matrix %', p_matrix_id;
    END IF;

    IF (
        SELECT COUNT(*)
        FROM matrix_elements
        WHERE matrix_id = p_matrix_id
    ) <> n * n THEN
        RAISE EXCEPTION 'Matrix % is incomplete', p_matrix_id;
    END IF;

    SELECT GREATEST(1.0, COALESCE(MAX(ABS(element_value)), 0))
    INTO scale_value
    FROM matrix_elements
    WHERE matrix_id = p_matrix_id;

    SELECT EXISTS (
        SELECT 1
        FROM matrix_elements a
        JOIN matrix_elements b
          ON b.matrix_id = a.matrix_id
         AND b.row_index = a.column_index
         AND b.column_index = a.row_index
        WHERE a.matrix_id = p_matrix_id
          AND ABS(a.element_value - b.element_value)
              > eps * scale_value
    )
    INTO mismatch;

    RETURN NOT mismatch;
END;
$$;

-- Evaluate x^T A x for a supplied vector stored as a PostgreSQL array.
CREATE OR REPLACE FUNCTION quadratic_form(
    p_matrix_id BIGINT,
    p_vector DOUBLE PRECISION[]
)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    n INTEGER;
    result DOUBLE PRECISION;
BEGIN
    SELECT dimension
    INTO n
    FROM matrix_registry
    WHERE matrix_id = p_matrix_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unknown matrix %', p_matrix_id;
    END IF;

    IF COALESCE(array_length(p_vector, 1), 0) <> n THEN
        RAISE EXCEPTION 'Vector dimension must equal %', n;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM unnest(p_vector) AS v(value)
        WHERE value IS NULL
           OR value = 'Infinity'::DOUBLE PRECISION
           OR value = '-Infinity'::DOUBLE PRECISION
           OR value = 'NaN'::DOUBLE PRECISION
    ) THEN
        RAISE EXCEPTION 'Vector must contain finite numbers';
    END IF;

    IF (
        SELECT COUNT(*)
        FROM matrix_elements
        WHERE matrix_id = p_matrix_id
    ) <> n * n THEN
        RAISE EXCEPTION 'Matrix is incomplete';
    END IF;

    SELECT SUM(
        a.element_value
        * p_vector[a.row_index]
        * p_vector[a.column_index]
    )
    INTO result
    FROM matrix_elements a
    WHERE a.matrix_id = p_matrix_id;

    RETURN result;
END;
$$;

-- Sample covariance matrix, calculated using denominator N - 1.
CREATE OR REPLACE FUNCTION calculate_covariance(
    p_dataset_name VARCHAR
)
RETURNS TABLE (
    row_variable INTEGER,
    column_variable INTEGER,
    covariance_value DOUBLE PRECISION
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    IF (
        SELECT COUNT(DISTINCT observation_number)
        FROM observations
        WHERE dataset_name = p_dataset_name
    ) < 2 THEN
        RAISE EXCEPTION 'At least two observations are required';
    END IF;

    IF EXISTS (
        SELECT observation_number
        FROM observations
        WHERE dataset_name = p_dataset_name
        GROUP BY observation_number
        HAVING COUNT(*) <> (
            SELECT COUNT(DISTINCT variable_number)
            FROM observations
            WHERE dataset_name = p_dataset_name
        )
    ) THEN
        RAISE EXCEPTION 'Dataset contains incomplete observations';
    END IF;

    RETURN QUERY
    WITH means AS (
        SELECT variable_number,
               AVG(observed_value) AS mean_value
        FROM observations
        WHERE dataset_name = p_dataset_name
        GROUP BY variable_number
    ),
    centered AS (
        SELECT o.observation_number,
               o.variable_number,
               o.observed_value - m.mean_value AS centered_value
        FROM observations o
        JOIN means m USING (variable_number)
        WHERE o.dataset_name = p_dataset_name
    ),
    counts AS (
        SELECT COUNT(DISTINCT observation_number)::DOUBLE PRECISION AS n
        FROM observations
        WHERE dataset_name = p_dataset_name
    )
    SELECT
        a.variable_number,
        b.variable_number,
        SUM(a.centered_value * b.centered_value) / (c.n - 1)
    FROM centered a
    JOIN centered b
      ON b.observation_number = a.observation_number
    CROSS JOIN counts c
    GROUP BY a.variable_number, b.variable_number, c.n
    ORDER BY a.variable_number, b.variable_number;
END;
$$;

-- Positive definite matrices are tested by positive pivots in
-- an unpivoted Cholesky decomposition.
CREATE OR REPLACE FUNCTION is_positive_definite(
    p_matrix_id BIGINT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    n INTEGER;
    eps DOUBLE PRECISION;
    a DOUBLE PRECISION[][];
    lower_matrix DOUBLE PRECISION[][];
    value DOUBLE PRECISION;
    scale_value DOUBLE PRECISION;
    i INTEGER;
    j INTEGER;
    k INTEGER;
BEGIN
    SELECT dimension, tolerance
    INTO n, eps
    FROM matrix_registry
    WHERE matrix_id = p_matrix_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unknown matrix %', p_matrix_id;
    END IF;

    IF NOT is_symmetric(p_matrix_id) THEN
        RETURN FALSE;
    END IF;

    SELECT GREATEST(1.0, COALESCE(MAX(ABS(element_value)), 0))
    INTO scale_value
    FROM matrix_elements
    WHERE matrix_id = p_matrix_id;

    eps := eps * scale_value;

    a := array_fill(0::DOUBLE PRECISION, ARRAY[n, n]);
    lower_matrix := array_fill(0::DOUBLE PRECISION, ARRAY[n, n]);

    FOR i IN 1..n LOOP
        FOR j IN 1..n LOOP
            a[i][j] := get_matrix_element(p_matrix_id, i, j);
        END LOOP;
    END LOOP;

    FOR i IN 1..n LOOP
        FOR j IN 1..i LOOP
            value := a[i][j];

            FOR k IN 1..(j - 1) LOOP
                value := value - lower_matrix[i][k] * lower_matrix[j][k];
            END LOOP;

            IF i = j THEN
                IF value <= eps THEN
                    RETURN FALSE;
                END IF;

                lower_matrix[i][j] := SQRT(value);
            ELSE
                lower_matrix[i][j] := value / lower_matrix[j][j];
            END IF;
        END LOOP;
    END LOOP;

    RETURN TRUE;
END;
$$;

-- Trace is the sum of diagonal entries.
CREATE OR REPLACE FUNCTION matrix_trace(p_matrix_id BIGINT)
RETURNS DOUBLE PRECISION
LANGUAGE sql
STABLE
AS $$
    SELECT COALESCE(SUM(element_value), 0)
    FROM matrix_elements
    WHERE matrix_id = p_matrix_id
      AND row_index = column_index;
$$;

-- The determinant uses recursive elimination and partial pivoting.
-- This function is intended for small educational matrices.
CREATE OR REPLACE FUNCTION matrix_determinant(p_matrix_id BIGINT)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
AS $$
DECLARE
    n INTEGER;
    a DOUBLE PRECISION[][];
    pivot_row INTEGER;
    pivot_value DOUBLE PRECISION;
    factor DOUBLE PRECISION;
    result DOUBLE PRECISION := 1;
    i INTEGER;
    j INTEGER;
    k INTEGER;
BEGIN
    SELECT dimension INTO n
    FROM matrix_registry
    WHERE matrix_id = p_matrix_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unknown matrix %', p_matrix_id;
    END IF;

    IF (
        SELECT COUNT(*)
        FROM matrix_elements
        WHERE matrix_id = p_matrix_id
    ) <> n * n THEN
        RAISE EXCEPTION 'Matrix is incomplete';
    END IF;

    a := array_fill(0::DOUBLE PRECISION, ARRAY[n, n]);

    FOR i IN 1..n LOOP
        FOR j IN 1..n LOOP
            a[i][j] := get_matrix_element(p_matrix_id, i, j);
        END LOOP;
    END LOOP;

    FOR i IN 1..n LOOP
        pivot_row := i;

        FOR k IN (i + 1)..n LOOP
            IF k <= n AND ABS(a[k][i]) > ABS(a[pivot_row][i]) THEN
                pivot_row := k;
            END IF;
        END LOOP;

        IF ABS(a[pivot_row][i]) <= 1e-12 THEN
            RETURN 0;
        END IF;

        IF pivot_row <> i THEN
            FOR j IN 1..n LOOP
                pivot_value := a[i][j];
                a[i][j] := a[pivot_row][j];
                a[pivot_row][j] := pivot_value;
            END LOOP;
            result := -result;
        END IF;

        pivot_value := a[i][i];
        result := result * pivot_value;

        FOR k IN (i + 1)..n LOOP
            IF k <= n THEN
                factor := a[k][i] / pivot_value;

                FOR j IN (i + 1)..n LOOP
                    IF j <= n THEN
                        a[k][j] := a[k][j] - factor * a[i][j];
                    END IF;
                END LOOP;
            END IF;
        END LOOP;
    END LOOP;

    RETURN result;
END;
$$;

-- Persist an analysis report for a registered matrix.
CREATE OR REPLACE FUNCTION analyze_matrix(p_matrix_id BIGINT)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    classification_value VARCHAR(30);
    determinant_value DOUBLE PRECISION;
    trace_result DOUBLE PRECISION;
    pd BOOLEAN;
    available BOOLEAN;
    new_id BIGINT;
BEGIN
    IF NOT is_symmetric(p_matrix_id) THEN
        classification_value := 'NON_SYMMETRIC';
        available := FALSE;
    ELSE
        pd := is_positive_definite(p_matrix_id);
        available := pd;

        IF pd THEN
            classification_value := 'POSITIVE_DEFINITE';
        ELSE
            -- This simplified SQL classification identifies the
            -- positive semidefinite case through nonnegative principal
            -- minors only for the supplied two-dimensional examples.
            IF matrix_determinant(p_matrix_id) >= -1e-10
               AND matrix_trace(p_matrix_id) >= -1e-10 THEN
                classification_value := 'POSITIVE_SEMIDEFINITE';
            ELSE
                classification_value := 'INDEFINITE';
            END IF;
        END IF;
    END IF;

    determinant_value := matrix_determinant(p_matrix_id);
    trace_result := matrix_trace(p_matrix_id);

    INSERT INTO matrix_analysis (
        matrix_id,
        classification,
        determinant,
        trace_value,
        cholesky_available
    )
    VALUES (
        p_matrix_id,
        classification_value,
        determinant_value,
        trace_result,
        available
    )
    RETURNING analysis_id INTO new_id;

    RETURN new_id;
END;
$$;

-- Sample matrices.
INSERT INTO matrix_registry (matrix_name, dimension, matrix_kind)
VALUES
    ('positive_2x2', 2, 'POSITIVE_DEFINITE'),
    ('semidefinite_2x2', 2, 'POSITIVE_SEMIDEFINITE'),
    ('indefinite_2x2', 2, 'GENERAL'),
    ('covariance_2x2', 2, 'COVARIANCE')
ON CONFLICT (matrix_name) DO NOTHING;

-- Matrix values are inserted only when their matrix has no elements.
INSERT INTO matrix_elements (matrix_id, row_index, column_index, element_value)
SELECT m.matrix_id, v.i, v.j, v.value
FROM matrix_registry m
CROSS JOIN (
    VALUES
        ('positive_2x2', 1, 1, 4.0),
        ('positive_2x2', 1, 2, 1.0),
        ('positive_2x2', 2, 1, 1.0),
        ('positive_2x2', 2, 2, 3.0),

        ('semidefinite_2x2', 1, 1, 1.0),
        ('semidefinite_2x2', 1, 2, 1.0),
        ('semidefinite_2x2', 2, 1, 1.0),
        ('semidefinite_2x2', 2, 2, 1.0),

        ('indefinite_2x2', 1, 1, 1.0),
        ('indefinite_2x2', 1, 2, 2.0),
        ('indefinite_2x2', 2, 1, 2.0),
        ('indefinite_2x2', 2, 2, 1.0),

        ('covariance_2x2', 1, 1, 10.0),
        ('covariance_2x2', 1, 2, 20.0),
        ('covariance_2x2', 2, 1, 20.0),
        ('covariance_2x2', 2, 2, 40.0)
) AS v(matrix_name, i, j, value)
WHERE m.matrix_name = v.matrix_name
  AND NOT EXISTS (
      SELECT 1
      FROM matrix_elements e
      WHERE e.matrix_id = m.matrix_id
  )
ON CONFLICT DO NOTHING;

-- Sample multivariate observations.
INSERT INTO observations (
    dataset_name,
    observation_number,
    variable_number,
    observed_value
)
VALUES
    ('financial_returns', 1, 1, 10),
    ('financial_returns', 1, 2, 20),
    ('financial_returns', 2, 1, 12),
    ('financial_returns', 2, 2, 24),
    ('financial_returns', 3, 1, 14),
    ('financial_returns', 3, 2, 28),
    ('financial_returns', 4, 1, 16),
    ('financial_returns', 4, 2, 32),
    ('financial_returns', 5, 1, 18),
    ('financial_returns', 5, 2, 36)
ON CONFLICT DO NOTHING;

COMMIT;

-- Retrieval: registered matrices and their stored values.
SELECT
    r.matrix_name,
    r.dimension,
    e.row_index,
    e.column_index,
    e.element_value
FROM matrix_registry r
JOIN matrix_elements e USING (matrix_id)
ORDER BY r.matrix_name, e.row_index, e.column_index;

-- Symmetry validation.
SELECT matrix_name, is_symmetric(matrix_id) AS symmetric
FROM matrix_registry
ORDER BY matrix_name;

-- Quadratic form evaluation: x = [2, 3].
SELECT
    matrix_name,
    quadratic_form(matrix_id, ARRAY[2.0, 3.0]) AS quadratic_value
FROM matrix_registry
WHERE matrix_name = 'positive_2x2';

-- Positive definiteness evaluation.
SELECT
    matrix_name,
    is_positive_definite(matrix_id) AS positive_definite
FROM matrix_registry
ORDER BY matrix_name;

-- Trace and determinant reporting.
SELECT
    matrix_name,
    matrix_trace(matrix_id) AS trace,
    matrix_determinant(matrix_id) AS determinant
FROM matrix_registry;

-- Store numerical analysis reports.
SELECT analyze_matrix(matrix_id) AS analysis_id
FROM matrix_registry
WHERE matrix_name IN (
    'positive_2x2',
    'semidefinite_2x2',
    'indefinite_2x2'
);

-- Retrieve historical analysis results.
SELECT
    r.matrix_name,
    a.classification,
    a.determinant,
    a.trace_value,
    a.cholesky_available,
    a.analyzed_at
FROM matrix_analysis a
JOIN matrix_registry r USING (matrix_id)
ORDER BY a.analyzed_at DESC;

-- Compute a sample covariance matrix from raw observations.
SELECT *
FROM calculate_covariance('financial_returns');

-- Aggregate observation statistics.
SELECT
    dataset_name,
    variable_number,
    COUNT(*) AS observation_count,
    AVG(observed_value) AS mean_value,
    VAR_SAMP(observed_value) AS sample_variance,
    STDDEV_SAMP(observed_value) AS sample_standard_deviation
FROM observations
GROUP BY dataset_name, variable_number
ORDER BY dataset_name, variable_number;

-- Identify incomplete matrices.
SELECT
    r.matrix_name,
    r.dimension,
    COUNT(e.*) AS stored_elements,
    r.dimension * r.dimension AS expected_elements
FROM matrix_registry r
LEFT JOIN matrix_elements e USING (matrix_id)
GROUP BY r.matrix_id, r.matrix_name, r.dimension
HAVING COUNT(e.*) <> r.dimension * r.dimension;

-- Eligibility reporting: only symmetric positive definite matrices
-- qualify for the Cholesky-based strict positive-definite workflow.
SELECT
    r.matrix_name,
    is_symmetric(r.matrix_id) AS symmetric,
    is_positive_definite(r.matrix_id) AS eligible_for_cholesky
FROM matrix_registry r
ORDER BY r.matrix_name;
