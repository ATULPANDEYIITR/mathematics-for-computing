/*
===============================================================================
DETERMINANTS: PROPERTIES, GEOMETRY AND INVERTIBILITY
PostgreSQL 14+

Implements:
1. Matrix storage and validation
2. Determinant calculation using Gaussian elimination
3. Matrix classification
4. Geometric scaling and orientation
5. Determinant property evaluation
6. Invertibility assessment
7. Analytical reporting
8. Transactional matrix registration

Numerical note:
DOUBLE PRECISION uses approximate floating-point arithmetic.
The configured tolerance is an analytical threshold, not an exact
mathematical definition of singularity.
===============================================================================
*/

BEGIN;

CREATE SCHEMA IF NOT EXISTS linear_algebra;

SET search_path TO linear_algebra, public;

-- ---------------------------------------------------------------------------
-- DOMAIN TABLES
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS matrices (
    matrix_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    matrix_name VARCHAR(150) NOT NULL UNIQUE,

    matrix_order INTEGER NOT NULL,

    matrix_data DOUBLE PRECISION[][] NOT NULL,

    tolerance DOUBLE PRECISION NOT NULL DEFAULT 1e-10,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT positive_matrix_order
        CHECK (matrix_order > 0),

    CONSTRAINT valid_tolerance
        CHECK (
            tolerance >= 0
            AND tolerance < 'Infinity'::DOUBLE PRECISION
            AND tolerance <> 'NaN'::DOUBLE PRECISION
        ),

    CONSTRAINT square_matrix_dimensions
        CHECK (
            array_ndims(matrix_data) = 2
            AND array_length(matrix_data, 1) = matrix_order
            AND array_length(matrix_data, 2) = matrix_order
        )
);

CREATE TABLE IF NOT EXISTS determinant_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    matrix_id BIGINT NOT NULL REFERENCES matrices(matrix_id)
        ON DELETE CASCADE,

    determinant_value DOUBLE PRECISION NOT NULL,

    classification VARCHAR(30) NOT NULL,

    algorithm VARCHAR(80) NOT NULL,

    evaluated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_classification
        CHECK (
            classification IN (
                'INVERTIBLE',
                'SINGULAR',
                'NUMERICALLY_SINGULAR'
            )
        )
);

CREATE TABLE IF NOT EXISTS property_evaluations (
    evaluation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    matrix_id BIGINT NOT NULL REFERENCES matrices(matrix_id)
        ON DELETE CASCADE,

    property_name VARCHAR(80) NOT NULL,

    expected_value DOUBLE PRECISION NOT NULL,

    actual_value DOUBLE PRECISION NOT NULL,

    passed BOOLEAN NOT NULL,

    evaluated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_matrices_order
    ON matrices(matrix_order);

CREATE INDEX IF NOT EXISTS idx_determinant_classification
    ON determinant_audit(classification);

CREATE INDEX IF NOT EXISTS idx_determinant_matrix_time
    ON determinant_audit(matrix_id, evaluated_at DESC);

CREATE INDEX IF NOT EXISTS idx_property_results
    ON property_evaluations(matrix_id, passed);

-- ---------------------------------------------------------------------------
-- DETERMINANT FUNCTION
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_determinant(
    p_matrix DOUBLE PRECISION[][]
)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    n INTEGER;
    a DOUBLE PRECISION[][];
    pivot_row INTEGER;
    pivot_value DOUBLE PRECISION;
    factor DOUBLE PRECISION;
    result_value DOUBLE PRECISION := 1.0;
    sign_value INTEGER := 1;
    temp_value DOUBLE PRECISION;
    i INTEGER;
    j INTEGER;
BEGIN
    IF array_ndims(p_matrix) <> 2 THEN
        RAISE EXCEPTION 'Input must be a two-dimensional matrix.';
    END IF;

    n := array_length(p_matrix, 1);

    IF n IS NULL OR n = 0
       OR array_length(p_matrix, 2) <> n THEN
        RAISE EXCEPTION 'Determinant requires a nonempty square matrix.';
    END IF;

    IF array_lower(p_matrix, 1) <> 1
       OR array_lower(p_matrix, 2) <> 1 THEN
        RAISE EXCEPTION 'Matrix arrays must use one-based indexing.';
    END IF;

    -- Copy input so the original matrix remains unchanged.
    a := p_matrix;

    FOR i IN 1..n LOOP
        FOR j IN 1..n LOOP
            IF a[i][j] IS NULL
               OR a[i][j] = 'NaN'::DOUBLE PRECISION
               OR a[i][j] = 'Infinity'::DOUBLE PRECISION
               OR a[i][j] = '-Infinity'::DOUBLE PRECISION THEN

                RAISE EXCEPTION
                    'Matrix entries must be finite and non-null.';
            END IF;
        END LOOP;
    END LOOP;

    FOR j IN 1..n LOOP

        pivot_row := j;

        -- Partial pivoting reduces numerical instability.
        IF j < n THEN
            FOR i IN j + 1..n LOOP
                IF ABS(a[i][j]) > ABS(a[pivot_row][j]) THEN
                    pivot_row := i;
                END IF;
            END LOOP;
        END IF;

        pivot_value := a[pivot_row][j];

        IF pivot_value = 0.0 THEN
            RETURN 0.0;
        END IF;

        -- Row exchange changes determinant sign.
        IF pivot_row <> j THEN
            sign_value := -sign_value;

            FOR i IN 1..n LOOP
                temp_value := a[j][i];
                a[j][i] := a[pivot_row][i];
                a[pivot_row][i] := temp_value;
            END LOOP;
        END IF;

        pivot_value := a[j][j];
        result_value := result_value * pivot_value;

        IF j < n THEN
            FOR i IN j + 1..n LOOP
                factor := a[i][j] / pivot_value;
                a[i][j] := 0.0;

                FOR pivot_row IN j + 1..n LOOP
                    a[i][pivot_row] :=
                        a[i][pivot_row]
                        - factor * a[j][pivot_row];
                END LOOP;
            END LOOP;
        END IF;
    END LOOP;

    result_value := result_value * sign_value;

    IF result_value = 'Infinity'::DOUBLE PRECISION
       OR result_value = '-Infinity'::DOUBLE PRECISION
       OR result_value = 'NaN'::DOUBLE PRECISION THEN

        RAISE EXCEPTION 'Determinant overflow or invalid arithmetic.';
    END IF;

    RETURN result_value;
END;
$$;

-- ---------------------------------------------------------------------------
-- MATRIX CLASSIFICATION
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION classify_matrix(
    p_matrix DOUBLE PRECISION[][],
    p_tolerance DOUBLE PRECISION DEFAULT 1e-10
)
RETURNS TABLE (
    determinant_value DOUBLE PRECISION,
    matrix_status VARCHAR(30)
)
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    calculated DOUBLE PRECISION;
BEGIN
    IF p_tolerance < 0
       OR p_tolerance = 'NaN'::DOUBLE PRECISION
       OR p_tolerance = 'Infinity'::DOUBLE PRECISION THEN

        RAISE EXCEPTION 'Invalid numerical tolerance.';
    END IF;

    calculated := calculate_determinant(p_matrix);

    determinant_value := calculated;

    IF calculated = 0.0 THEN
        matrix_status := 'SINGULAR';

    ELSIF ABS(calculated) <= p_tolerance THEN
        matrix_status := 'NUMERICALLY_SINGULAR';

    ELSE
        matrix_status := 'INVERTIBLE';
    END IF;

    RETURN NEXT;
END;
$$;

-- ---------------------------------------------------------------------------
-- GEOMETRIC INTERPRETATION
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION geometric_interpretation(
    p_matrix DOUBLE PRECISION[][]
)
RETURNS TABLE (
    determinant_value DOUBLE PRECISION,
    absolute_scale DOUBLE PRECISION,
    orientation VARCHAR(30)
)
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    n INTEGER;
    d DOUBLE PRECISION;
BEGIN
    n := array_length(p_matrix, 1);

    IF array_ndims(p_matrix) <> 2
       OR n <> array_length(p_matrix, 2) THEN

        RAISE EXCEPTION 'A square matrix is required.';
    END IF;

    IF n NOT IN (2, 3) THEN
        RAISE EXCEPTION
            'Geometric interpretation supports 2D and 3D matrices.';
    END IF;

    d := calculate_determinant(p_matrix);

    determinant_value := d;
    absolute_scale := ABS(d);

    IF d > 0 THEN
        orientation := 'PRESERVED';

    ELSIF d < 0 THEN
        orientation := 'REVERSED';

    ELSE
        orientation := 'DEGENERATE';
    END IF;

    RETURN NEXT;
END;
$$;

-- ---------------------------------------------------------------------------
-- MATRIX REGISTRATION PROCEDURE
-- ---------------------------------------------------------------------------

CREATE OR REPLACE PROCEDURE register_matrix(
    p_name VARCHAR(150),
    p_matrix_order INTEGER,
    p_matrix DOUBLE PRECISION[][],
    p_tolerance DOUBLE PRECISION DEFAULT 1e-10
)
LANGUAGE plpgsql
AS $$
DECLARE
    new_id BIGINT;
    evaluation RECORD;
BEGIN
    IF p_name IS NULL OR LENGTH(TRIM(p_name)) = 0 THEN
        RAISE EXCEPTION 'Matrix name cannot be empty.';
    END IF;

    IF p_matrix_order <= 0
       OR array_length(p_matrix, 1) <> p_matrix_order
       OR array_length(p_matrix, 2) <> p_matrix_order THEN

        RAISE EXCEPTION 'Matrix dimensions do not match declared order.';
    END IF;

    -- Validate the complete matrix before inserting.
    SELECT *
    INTO evaluation
    FROM classify_matrix(p_matrix, p_tolerance);

    INSERT INTO matrices (
        matrix_name,
        matrix_order,
        matrix_data,
        tolerance
    )
    VALUES (
        p_name,
        p_matrix_order,
        p_matrix,
        p_tolerance
    )
    RETURNING matrix_id INTO new_id;

    INSERT INTO determinant_audit (
        matrix_id,
        determinant_value,
        classification,
        algorithm
    )
    VALUES (
        new_id,
        evaluation.determinant_value,
        evaluation.matrix_status,
        'Gaussian elimination with partial pivoting'
    );
END;
$$;

-- ---------------------------------------------------------------------------
-- SAMPLE MATRICES
-- ---------------------------------------------------------------------------

CALL register_matrix(
    'two_dimensional_transformation',
    2,
    ARRAY[
        [2.0, 1.0],
        [1.0, 3.0]
    ]::DOUBLE PRECISION[][]
);

CALL register_matrix(
    'singular_matrix',
    2,
    ARRAY[
        [1.0, 2.0],
        [2.0, 4.0]
    ]::DOUBLE PRECISION[][]
);

CALL register_matrix(
    'three_dimensional_transformation',
    3,
    ARRAY[
        [2.0, 1.0, 3.0],
        [1.0, 0.0, 2.0],
        [4.0, 1.0, 8.0]
    ]::DOUBLE PRECISION[][]
);

CALL register_matrix(
    'orientation_reversing_reflection',
    2,
    ARRAY[
        [-1.0, 0.0],
        [0.0, 1.0]
    ]::DOUBLE PRECISION[][]
);

CALL register_matrix(
    'identity_matrix',
    3,
    ARRAY[
        [1.0, 0.0, 0.0],
        [0.0, 1.0, 0.0],
        [0.0, 0.0, 1.0]
    ]::DOUBLE PRECISION[][]
);

-- ---------------------------------------------------------------------------
-- DETERMINANT REPORTING VIEW
-- ---------------------------------------------------------------------------

CREATE OR REPLACE VIEW matrix_analysis_report AS
SELECT
    m.matrix_id,
    m.matrix_name,
    m.matrix_order,
    a.determinant_value,
    a.classification,
    CASE
        WHEN m.matrix_order = 2
            THEN 'AREA SCALING'
        WHEN m.matrix_order = 3
            THEN 'VOLUME SCALING'
        ELSE 'GENERAL LINEAR TRANSFORMATION'
    END AS geometric_dimension,
    ABS(a.determinant_value) AS absolute_scale,
    CASE
        WHEN a.determinant_value > 0 THEN 'PRESERVED'
        WHEN a.determinant_value < 0 THEN 'REVERSED'
        ELSE 'DEGENERATE'
    END AS orientation,
    a.evaluated_at
FROM matrices m
JOIN LATERAL (
    SELECT
        determinant_value,
        classification,
        evaluated_at
    FROM determinant_audit da
    WHERE da.matrix_id = m.matrix_id
    ORDER BY evaluated_at DESC, audit_id DESC
    LIMIT 1
) a ON TRUE;

-- ---------------------------------------------------------------------------
-- PROPERTY EVALUATION
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION evaluate_determinant_properties(
    p_matrix_id BIGINT
)
RETURNS TABLE (
    property_name VARCHAR(80),
    expected_value DOUBLE PRECISION,
    actual_value DOUBLE PRECISION,
    passed BOOLEAN
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    a DOUBLE PRECISION[][];
    d DOUBLE PRECISION;
    transpose_matrix DOUBLE PRECISION[][];
    n INTEGER;
BEGIN
    SELECT matrix_data, matrix_order
    INTO a, n
    FROM matrices
    WHERE matrix_id = p_matrix_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Matrix ID % does not exist.', p_matrix_id;
    END IF;

    d := calculate_determinant(a);

    transpose_matrix := ARRAY(
        SELECT ARRAY(
            SELECT a[i][j]
            FROM generate_series(1, n) AS j
            ORDER BY j
        )
        FROM generate_series(1, n) AS i
    );

    property_name := 'TRANSPOSE_INVARIANCE';
    expected_value := d;
    actual_value := calculate_determinant(transpose_matrix);
    passed := ABS(expected_value - actual_value) <= 1e-8;
    RETURN NEXT;

    property_name := 'IDENTITY_SCALING';
    expected_value := 1.0;
    actual_value := calculate_determinant(
        ARRAY(
            SELECT ARRAY(
                SELECT CASE
                    WHEN i = j THEN 1.0
                    ELSE 0.0
                END
                FROM generate_series(1, n) AS j
                ORDER BY j
            )
            FROM generate_series(1, n) AS i
        )
    );
    passed := ABS(expected_value - actual_value) <= 1e-8;
    RETURN NEXT;
END;
$$;

-- ---------------------------------------------------------------------------
-- RETRIEVAL AND REPORTING
-- ---------------------------------------------------------------------------

-- 1. Retrieve all registered matrices.
SELECT
    matrix_id,
    matrix_name,
    matrix_order,
    matrix_data
FROM matrices
ORDER BY matrix_id;

-- 2. Retrieve determinant and invertibility classification.
SELECT *
FROM matrix_analysis_report
ORDER BY matrix_id;

-- 3. Identify invertible matrices.
SELECT
    matrix_name,
    determinant_value
FROM matrix_analysis_report
WHERE classification = 'INVERTIBLE';

-- 4. Identify singular transformations.
SELECT
    matrix_name,
    determinant_value
FROM matrix_analysis_report
WHERE classification <> 'INVERTIBLE';

-- 5. Geometric scale and orientation.
SELECT
    matrix_name,
    matrix_order,
    determinant_value,
    absolute_scale,
    orientation
FROM matrix_analysis_report
WHERE matrix_order IN (2, 3);

-- 6. Aggregate classification statistics.
SELECT
    classification,
    COUNT(*) AS matrix_count,
    AVG(ABS(determinant_value)) AS average_absolute_determinant,
    MAX(ABS(determinant_value)) AS maximum_absolute_determinant
FROM matrix_analysis_report
GROUP BY classification
ORDER BY classification;

-- 7. Evaluate determinant properties.
SELECT *
FROM evaluate_determinant_properties(1);

-- 8. Validate matrix dimensions.
SELECT
    matrix_id,
    matrix_name,
    array_length(matrix_data, 1) = matrix_order
    AND array_length(matrix_data, 2) = matrix_order
        AS dimensions_valid
FROM matrices;

-- ---------------------------------------------------------------------------
-- TRANSACTIONAL FAILURE DEMONSTRATION
-- ---------------------------------------------------------------------------

-- This transaction demonstrates rollback when registration fails.
-- The exception is handled inside the DO block.

DO $$
BEGIN
    BEGIN
        CALL register_matrix(
            'invalid_rectangular_matrix',
            2,
            ARRAY[
                [1.0, 2.0, 3.0],
                [4.0, 5.0, 6.0]
            ]::DOUBLE PRECISION[][]
        );

    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Expected validation failure: %', SQLERRM;
    END;
END;
$$;

-- ---------------------------------------------------------------------------
-- FINAL ANALYTICAL SUMMARY
-- ---------------------------------------------------------------------------

SELECT
    COUNT(*) AS total_matrices,
    COUNT(*) FILTER (
        WHERE classification = 'INVERTIBLE'
    ) AS invertible_matrices,
    COUNT(*) FILTER (
        WHERE classification = 'SINGULAR'
    ) AS singular_matrices,
    COUNT(*) FILTER (
        WHERE classification = 'NUMERICALLY_SINGULAR'
    ) AS numerically_singular_matrices
FROM matrix_analysis_report;

COMMIT;
