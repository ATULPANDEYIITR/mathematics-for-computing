-- ============================================================
-- MATRIX PROPERTIES AND LINEAR ALGEBRA
-- PostgreSQL 15+
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS linear_algebra;

SET search_path TO linear_algebra, public;

-- ------------------------------------------------------------
-- 1. DOMAIN TYPES
-- ------------------------------------------------------------

CREATE TYPE matrix_storage AS ENUM (
    'DENSE',
    'SPARSE'
);

CREATE TYPE matrix_property AS ENUM (
    'IDENTITY',
    'INVERTIBLE',
    'DIAGONAL',
    'SYMMETRIC',
    'UPPER_TRIANGULAR',
    'LOWER_TRIANGULAR',
    'SPARSE'
);

CREATE TYPE analysis_status AS ENUM (
    'PENDING',
    'COMPLETED',
    'FAILED'
);

-- ------------------------------------------------------------
-- 2. CORE TABLES
-- ------------------------------------------------------------

CREATE TABLE matrix_catalog (
    matrix_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    matrix_name VARCHAR(150) NOT NULL UNIQUE,
    description TEXT NOT NULL DEFAULT '',
    row_count INTEGER NOT NULL CHECK (row_count > 0),
    column_count INTEGER NOT NULL CHECK (column_count > 0),
    storage_type matrix_storage NOT NULL DEFAULT 'DENSE',
    zero_tolerance DOUBLE PRECISION NOT NULL DEFAULT 1e-10
        CHECK (
            zero_tolerance >= 0
            AND zero_tolerance < 'Infinity'::DOUBLE PRECISION
        ),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (length(trim(matrix_name)) > 0)
);

CREATE TABLE matrix_cells (
    matrix_id BIGINT NOT NULL
        REFERENCES matrix_catalog(matrix_id) ON DELETE CASCADE,
    row_index INTEGER NOT NULL CHECK (row_index >= 0),
    column_index INTEGER NOT NULL CHECK (column_index >= 0),
    cell_value DOUBLE PRECISION NOT NULL
        CHECK (
            cell_value > '-Infinity'::DOUBLE PRECISION
            AND cell_value < 'Infinity'::DOUBLE PRECISION
        ),
    PRIMARY KEY (matrix_id, row_index, column_index)
);

CREATE TABLE matrix_analysis (
    analysis_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    matrix_id BIGINT NOT NULL
        REFERENCES matrix_catalog(matrix_id) ON DELETE CASCADE,
    status analysis_status NOT NULL DEFAULT 'PENDING',
    rank_value INTEGER CHECK (rank_value >= 0),
    determinant_value DOUBLE PRECISION,
    trace_value DOUBLE PRECISION,
    nonzero_count BIGINT CHECK (nonzero_count >= 0),
    sparsity DOUBLE PRECISION CHECK (sparsity BETWEEN 0 AND 1),
    analyzed_at TIMESTAMPTZ,
    error_message TEXT,
    UNIQUE (analysis_id, matrix_id),
    CHECK (
        (status = 'COMPLETED' AND analyzed_at IS NOT NULL)
        OR status <> 'COMPLETED'
    )
);

CREATE TABLE matrix_properties (
    analysis_id BIGINT NOT NULL
        REFERENCES matrix_analysis(analysis_id) ON DELETE CASCADE,
    property matrix_property NOT NULL,
    PRIMARY KEY (analysis_id, property)
);

CREATE TABLE matrix_operation_log (
    operation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    source_matrix_id BIGINT NOT NULL
        REFERENCES matrix_catalog(matrix_id),
    target_matrix_id BIGINT
        REFERENCES matrix_catalog(matrix_id),
    operation_name VARCHAR(50) NOT NULL,
    successful BOOLEAN NOT NULL,
    details TEXT NOT NULL DEFAULT '',
    executed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ------------------------------------------------------------
-- 3. INDEXES
-- ------------------------------------------------------------

CREATE INDEX idx_matrix_cells_by_column
    ON matrix_cells(matrix_id, column_index, row_index);

CREATE INDEX idx_matrix_analysis_status
    ON matrix_analysis(status, analyzed_at DESC);

CREATE INDEX idx_matrix_properties_type
    ON matrix_properties(property, analysis_id);

CREATE INDEX idx_matrix_catalog_storage
    ON matrix_catalog(storage_type, matrix_id);

-- ------------------------------------------------------------
-- 4. MATRIX INTEGRITY VALIDATION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_matrix_cell()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    matrix_rows INTEGER;
    matrix_columns INTEGER;
BEGIN
    SELECT row_count, column_count
    INTO matrix_rows, matrix_columns
    FROM matrix_catalog
    WHERE matrix_id = NEW.matrix_id
    FOR KEY SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Matrix % does not exist', NEW.matrix_id;
    END IF;

    IF NEW.row_index >= matrix_rows
       OR NEW.column_index >= matrix_columns THEN
        RAISE EXCEPTION
            'Cell index (%, %) exceeds matrix dimensions (% x %)',
            NEW.row_index,
            NEW.column_index,
            matrix_rows,
            matrix_columns;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_matrix_cell
BEFORE INSERT OR UPDATE ON matrix_cells
FOR EACH ROW
EXECUTE FUNCTION validate_matrix_cell();

-- Sparse matrices must not store explicit zero values.
CREATE OR REPLACE FUNCTION enforce_sparse_storage()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    storage matrix_storage;
    tolerance DOUBLE PRECISION;
BEGIN
    SELECT storage_type, zero_tolerance
    INTO storage, tolerance
    FROM matrix_catalog
    WHERE matrix_id = NEW.matrix_id;

    IF storage = 'SPARSE' AND abs(NEW.cell_value) <= tolerance THEN
        RAISE EXCEPTION
            'Explicit zero values are not permitted in sparse matrices';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_enforce_sparse_storage
BEFORE INSERT OR UPDATE ON matrix_cells
FOR EACH ROW
EXECUTE FUNCTION enforce_sparse_storage();

-- Prevent dimensions and storage mode from changing after cells exist.
CREATE OR REPLACE FUNCTION protect_matrix_structure()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF (
        NEW.row_count <> OLD.row_count
        OR NEW.column_count <> OLD.column_count
        OR NEW.storage_type <> OLD.storage_type
    ) AND EXISTS (
        SELECT 1
        FROM matrix_cells
        WHERE matrix_id = OLD.matrix_id
    ) THEN
        RAISE EXCEPTION
            'Cannot change matrix dimensions or storage type while cells exist';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_protect_matrix_structure
BEFORE UPDATE ON matrix_catalog
FOR EACH ROW
EXECUTE FUNCTION protect_matrix_structure();

-- ------------------------------------------------------------
-- 5. MATRIX RETRIEVAL
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION matrix_value(
    p_matrix_id BIGINT,
    p_row INTEGER,
    p_column INTEGER
)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    matrix_rows INTEGER;
    matrix_columns INTEGER;
    result DOUBLE PRECISION;
BEGIN
    SELECT row_count, column_count
    INTO matrix_rows, matrix_columns
    FROM matrix_catalog
    WHERE matrix_id = p_matrix_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Matrix not found: %', p_matrix_id;
    END IF;

    IF p_row < 0 OR p_column < 0
       OR p_row >= matrix_rows
       OR p_column >= matrix_columns THEN
        RAISE EXCEPTION 'Matrix index out of bounds';
    END IF;

    SELECT cell_value
    INTO result
    FROM matrix_cells
    WHERE matrix_id = p_matrix_id
      AND row_index = p_row
      AND column_index = p_column;

    RETURN COALESCE(result, 0.0);
END;
$$;

-- ------------------------------------------------------------
-- 6. PROPERTY EVALUATION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION analyze_matrix(p_matrix_id BIGINT)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    m matrix_catalog%ROWTYPE;
    total_cells BIGINT;
    nonzero_cells BIGINT;
    matrix_rank INTEGER;
    matrix_det DOUBLE PRECISION;
    matrix_trace DOUBLE PRECISION;
    matrix_sparsity DOUBLE PRECISION;
    analysis_key BIGINT;
    identity_flag BOOLEAN := TRUE;
    diagonal_flag BOOLEAN := TRUE;
    symmetric_flag BOOLEAN := TRUE;
    upper_flag BOOLEAN := TRUE;
    lower_flag BOOLEAN := TRUE;
    invertible_flag BOOLEAN := FALSE;
    i INTEGER;
    j INTEGER;
    a DOUBLE PRECISION;
    b DOUBLE PRECISION;
    epsilon DOUBLE PRECISION;
BEGIN
    SELECT *
    INTO m
    FROM matrix_catalog
    WHERE matrix_id = p_matrix_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Matrix not found: %', p_matrix_id;
    END IF;

    epsilon := m.zero_tolerance;
    total_cells := m.row_count::BIGINT * m.column_count::BIGINT;

    SELECT COUNT(*)
    INTO nonzero_cells
    FROM matrix_cells
    WHERE matrix_id = p_matrix_id
      AND abs(cell_value) > epsilon;

    matrix_sparsity := 1.0 - nonzero_cells::DOUBLE PRECISION /
        total_cells::DOUBLE PRECISION;

    matrix_rank := 0;
    matrix_det := NULL;
    matrix_trace := NULL;

    IF m.row_count = m.column_count THEN
        matrix_det := 1.0;
        matrix_trace := 0.0;

        -- Evaluate structure without constructing a dense matrix.
        FOR i IN 0..m.row_count - 1 LOOP
            matrix_trace := matrix_trace +
                matrix_value(p_matrix_id, i, i);

            FOR j IN 0..m.column_count - 1 LOOP
                a := matrix_value(p_matrix_id, i, j);

                IF i <> j AND abs(a) > epsilon THEN
                    diagonal_flag := FALSE;
                END IF;

                IF i = j THEN
                    IF abs(a - 1.0) > epsilon THEN
                        identity_flag := FALSE;
                    END IF;
                ELSE
                    IF abs(a) > epsilon THEN
                        identity_flag := FALSE;
                    END IF;
                END IF;

                IF i > j AND abs(a) > epsilon THEN
                    upper_flag := FALSE;
                END IF;

                IF i < j AND abs(a) > epsilon THEN
                    lower_flag := FALSE;
                END IF;

                IF j > i THEN
                    b := matrix_value(p_matrix_id, j, i);

                    IF abs(a - b) > epsilon THEN
                        symmetric_flag := FALSE;
                    END IF;
                END IF;
            END LOOP;
        END LOOP;

        -- Build a temporary dense representation for elimination.
        CREATE TEMP TABLE IF NOT EXISTS pg_temp.matrix_work (
            r INTEGER NOT NULL,
            c INTEGER NOT NULL,
            v DOUBLE PRECISION NOT NULL,
            PRIMARY KEY (r, c)
        ) ON COMMIT DROP;

        TRUNCATE pg_temp.matrix_work;

        INSERT INTO pg_temp.matrix_work(r, c, v)
        SELECT r, c, matrix_value(p_matrix_id, r, c)
        FROM generate_series(0, m.row_count - 1) AS r
        CROSS JOIN generate_series(0, m.column_count - 1) AS c;

        -- Gaussian elimination with partial pivoting.
        FOR j IN 0..m.column_count - 1 LOOP
            SELECT r INTO i
            FROM pg_temp.matrix_work
            WHERE r >= j AND c = j
            ORDER BY abs(v) DESC, r
            LIMIT 1;

            IF i IS NULL THEN
                matrix_det := 0.0;
                CONTINUE;
            END IF;

            IF abs((
                SELECT v FROM pg_temp.matrix_work
                WHERE r = i AND c = j
            )) <= epsilon THEN
                matrix_det := 0.0;
                CONTINUE;
            END IF;

            IF i <> j THEN
                UPDATE pg_temp.matrix_work
                SET v = -v
                WHERE r = j OR r = i;

                -- Swap rows while preserving column positions.
                UPDATE pg_temp.matrix_work a
                SET v = b.v
                FROM (
                    SELECT c,
                        MAX(v) FILTER (WHERE r = i) AS iv,
                        MAX(v) FILTER (WHERE r = j) AS jv
                    FROM pg_temp.matrix_work
                    WHERE r IN (i, j)
                    GROUP BY c
                ) b
                WHERE a.c = b.c AND a.r = j;

                UPDATE pg_temp.matrix_work a
                SET v = b.jv
                FROM (
                    SELECT c,
                        MAX(v) FILTER (WHERE r = i) AS iv,
                        MAX(v) FILTER (WHERE r = j) AS jv
                    FROM pg_temp.matrix_work
                    WHERE r IN (i, j)
                    GROUP BY c
                ) b
                WHERE a.c = b.c AND a.r = i;

                matrix_det := -matrix_det;
            END IF;

            a := (
                SELECT v FROM pg_temp.matrix_work
                WHERE r = j AND c = j
            );

            matrix_det := matrix_det * a;

            IF abs(a) > epsilon THEN
                UPDATE pg_temp.matrix_work target
                SET v = target.v -
                    (source.v / a) * pivot.v
                FROM pg_temp.matrix_work source,
                     pg_temp.matrix_work pivot
                WHERE source.c = j
                  AND source.r > j
                  AND pivot.r = j
                  AND pivot.c = target.c
                  AND target.r = source.r
                  AND target.c > j;
            END IF;
        END LOOP;

        -- The determinant-based classification uses tolerance.
        invertible_flag := abs(matrix_det) > epsilon;
    ELSE
        identity_flag := FALSE;
        diagonal_flag := FALSE;
        symmetric_flag := FALSE;
        upper_flag := FALSE;
        lower_flag := FALSE;
    END IF;

    -- Rank calculation by row reduction.
    CREATE TEMP TABLE IF NOT EXISTS pg_temp.rank_work (
        r INTEGER NOT NULL,
        c INTEGER NOT NULL,
        v DOUBLE PRECISION NOT NULL,
        PRIMARY KEY (r, c)
    ) ON COMMIT DROP;

    TRUNCATE pg_temp.rank_work;

    INSERT INTO pg_temp.rank_work(r, c, v)
    SELECT r, c, matrix_value(p_matrix_id, r, c)
    FROM generate_series(0, m.row_count - 1) AS r
    CROSS JOIN generate_series(0, m.column_count - 1) AS c;

    matrix_rank := 0;

    FOR j IN 0..m.column_count - 1 LOOP
        EXIT WHEN matrix_rank >= m.row_count;

        SELECT r INTO i
        FROM pg_temp.rank_work
        WHERE r >= matrix_rank
          AND c = j
        ORDER BY abs(v) DESC, r
        LIMIT 1;

        IF i IS NULL THEN
            CONTINUE;
        END IF;

        a := (
            SELECT v FROM pg_temp.rank_work
            WHERE r = i AND c = j
        );

        IF abs(a) <= epsilon THEN
            CONTINUE;
        END IF;

        IF i <> matrix_rank THEN
            UPDATE pg_temp.rank_work target
            SET v = CASE
                WHEN target.r = i THEN pivot.v
                WHEN target.r = matrix_rank THEN selected.v
                ELSE target.v
            END
            FROM pg_temp.rank_work pivot,
                 pg_temp.rank_work selected
            WHERE target.c = pivot.c
              AND pivot.r = matrix_rank
              AND selected.r = i
              AND selected.c = target.c
              AND target.r IN (i, matrix_rank);
        END IF;

        a := (
            SELECT v FROM pg_temp.rank_work
            WHERE r = matrix_rank AND c = j
        );

        UPDATE pg_temp.rank_work target
        SET v = target.v -
            (source.v / a) * pivot.v
        FROM pg_temp.rank_work source,
             pg_temp.rank_work pivot
        WHERE source.r > matrix_rank
          AND source.c = j
          AND pivot.r = matrix_rank
          AND pivot.c = target.c
          AND target.r = source.r
          AND target.c >= j;

        matrix_rank := matrix_rank + 1;
    END LOOP;

    INSERT INTO matrix_analysis (
        matrix_id,
        status,
        rank_value,
        determinant_value,
        trace_value,
        nonzero_count,
        sparsity,
        analyzed_at
    )
    VALUES (
        p_matrix_id,
        'COMPLETED',
        matrix_rank,
        matrix_det,
        matrix_trace,
        nonzero_cells,
        matrix_sparsity,
        CURRENT_TIMESTAMP
    )
    RETURNING analysis_id INTO analysis_key;

    IF identity_flag THEN
        INSERT INTO matrix_properties VALUES
            (analysis_key, 'IDENTITY');
    END IF;

    IF diagonal_flag THEN
        INSERT INTO matrix_properties VALUES
            (analysis_key, 'DIAGONAL');
    END IF;

    IF symmetric_flag THEN
        INSERT INTO matrix_properties VALUES
            (analysis_key, 'SYMMETRIC');
    END IF;

    IF upper_flag THEN
        INSERT INTO matrix_properties VALUES
            (analysis_key, 'UPPER_TRIANGULAR');
    END IF;

    IF lower_flag THEN
        INSERT INTO matrix_properties VALUES
            (analysis_key, 'LOWER_TRIANGULAR');
    END IF;

    IF invertible_flag THEN
        INSERT INTO matrix_properties VALUES
            (analysis_key, 'INVERTIBLE');
    END IF;

    IF matrix_sparsity >= 0.5 THEN
        INSERT INTO matrix_properties VALUES
            (analysis_key, 'SPARSE');
    END IF;

    RETURN analysis_key;
END;
$$;

-- ------------------------------------------------------------
-- 7. SPARSE MATRIX-VECTOR MULTIPLICATION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION sparse_matrix_vector(
    p_matrix_id BIGINT,
    p_vector DOUBLE PRECISION[]
)
RETURNS DOUBLE PRECISION[]
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    m matrix_catalog%ROWTYPE;
    result DOUBLE PRECISION[];
    item RECORD;
BEGIN
    SELECT *
    INTO m
    FROM matrix_catalog
    WHERE matrix_id = p_matrix_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Matrix not found';
    END IF;

    IF cardinality(p_vector) <> m.column_count THEN
        RAISE EXCEPTION 'Vector dimension mismatch';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM unnest(p_vector) AS x
        WHERE x IS NULL
           OR x <= '-Infinity'::DOUBLE PRECISION
           OR x >= 'Infinity'::DOUBLE PRECISION
    ) THEN
        RAISE EXCEPTION 'Vector must contain finite values';
    END IF;

    result := array_fill(0.0::DOUBLE PRECISION, ARRAY[m.row_count]);

    FOR item IN
        SELECT row_index, column_index, cell_value
        FROM matrix_cells
        WHERE matrix_id = p_matrix_id
    LOOP
        result[item.row_index + 1] :=
            result[item.row_index + 1] +
            item.cell_value * p_vector[item.column_index + 1];
    END LOOP;

    RETURN result;
END;
$$;

-- ------------------------------------------------------------
-- 8. ANALYSIS REPORT VIEW
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW matrix_property_report AS
SELECT
    c.matrix_id,
    c.matrix_name,
    c.row_count,
    c.column_count,
    c.storage_type,
    a.analysis_id,
    a.status,
    a.rank_value,
    a.determinant_value,
    a.trace_value,
    a.nonzero_count,
    a.sparsity,
    COALESCE(
        array_agg(p.property ORDER BY p.property)
            FILTER (WHERE p.property IS NOT NULL),
        ARRAY[]::matrix_property[]
    ) AS detected_properties,
    a.analyzed_at
FROM matrix_catalog c
LEFT JOIN matrix_analysis a
    ON a.matrix_id = c.matrix_id
LEFT JOIN matrix_properties p
    ON p.analysis_id = a.analysis_id
GROUP BY
    c.matrix_id,
    c.matrix_name,
    c.row_count,
    c.column_count,
    c.storage_type,
    a.analysis_id,
    a.status,
    a.rank_value,
    a.determinant_value,
    a.trace_value,
    a.nonzero_count,
    a.sparsity,
    a.analyzed_at;

-- ------------------------------------------------------------
-- 9. SAMPLE MATRICES
-- ------------------------------------------------------------

INSERT INTO matrix_catalog (
    matrix_name,
    description,
    row_count,
    column_count,
    storage_type
)
VALUES
(
    'identity_3',
    'Three-dimensional identity matrix',
    3, 3, 'DENSE'
),
(
    'diagonal_3',
    'Diagonal matrix with distinct diagonal entries',
    3, 3, 'DENSE'
),
(
    'symmetric_3',
    'Symmetric matrix for property testing',
    3, 3, 'DENSE'
),
(
    'upper_3',
    'Upper triangular matrix',
    3, 3, 'DENSE'
),
(
    'lower_3',
    'Lower triangular matrix',
    3, 3, 'DENSE'
),
(
    'singular_2',
    'Singular matrix with linearly dependent rows',
    2, 2, 'DENSE'
),
(
    'rectangular_2x3',
    'Rectangular matrix for rank analysis',
    2, 3, 'DENSE'
),
(
    'sparse_1000',
    'Large sparse matrix with three stored entries',
    1000, 1000, 'SPARSE'
);

-- Identity matrix
INSERT INTO matrix_cells
SELECT
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'identity_3'),
    r, c,
    CASE WHEN r = c THEN 1.0 ELSE 0.0 END
FROM generate_series(0, 2) AS r
CROSS JOIN generate_series(0, 2) AS c;

-- Diagonal matrix
INSERT INTO matrix_cells
SELECT
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'diagonal_3'),
    r, c,
    CASE
        WHEN r = c AND r = 0 THEN 2.0
        WHEN r = c AND r = 1 THEN 4.0
        WHEN r = c AND r = 2 THEN 8.0
        ELSE 0.0
    END
FROM generate_series(0, 2) AS r
CROSS JOIN generate_series(0, 2) AS c;

-- Symmetric matrix
INSERT INTO matrix_cells VALUES
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'symmetric_3'),
    0, 0, 4
),
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'symmetric_3'),
    0, 1, 2
),
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'symmetric_3'),
    0, 2, 1
),
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'symmetric_3'),
    1, 0, 2
),
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'symmetric_3'),
    1, 1, 5
),
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'symmetric_3'),
    1, 2, 3
),
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'symmetric_3'),
    2, 0, 1
),
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'symmetric_3'),
    2, 1, 3
),
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'symmetric_3'),
    2, 2, 6
);

-- Upper triangular matrix
INSERT INTO matrix_cells VALUES
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'upper_3'),
    0, 0, 2
),
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'upper_3'),
    0, 1, 3
),
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'upper_3'),
    0, 2, 4
),
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'upper_3'),
    1, 1, 5
),
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'upper_3'),
    1, 2, 6
),
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'upper_3'),
    2, 2, 7
);

-- Lower triangular matrix
INSERT INTO matrix_cells VALUES
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'lower_3'),
    0, 0, 2
),
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'lower_3'),
    1, 0, 3
),
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'lower_3'),
    1, 1, 5
),
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'lower_3'),
    2, 0, 4
),
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'lower_3'),
    2, 1, 6
),
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'lower_3'),
    2, 2, 7
);

-- Singular matrix
INSERT INTO matrix_cells VALUES
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'singular_2'),
    0, 0, 1
),
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'singular_2'),
    0, 1, 2
),
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'singular_2'),
    1, 0, 2
),
(
    (SELECT matrix_id FROM matrix_catalog WHERE matrix_name = 'singular_2'),
    1, 1, 4
);

-- Rectangular matrix
INSERT INTO matrix_cells VALUES
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'rectangular_2x3'),
    0, 0, 1
),
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'rectangular_2x3'),
    0, 1, 2
),
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'rectangular_2x3'),
    0, 2, 3
),
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'rectangular_2x3'),
    1, 0, 4
),
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'rectangular_2x3'),
    1, 1, 5
),
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'rectangular_2x3'),
    1, 2, 6
);

-- Sparse matrix stores only nonzero entries.
INSERT INTO matrix_cells VALUES
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'sparse_1000'),
    0, 0, 5
),
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'sparse_1000'),
    500, 700, 9
),
(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'sparse_1000'),
    999, 999, 3
);

-- ------------------------------------------------------------
-- 10. ANALYSIS WORKFLOW
-- ------------------------------------------------------------

DO $$
DECLARE
    item RECORD;
BEGIN
    FOR item IN
        SELECT matrix_id, matrix_name
        FROM matrix_catalog
        ORDER BY matrix_id
    LOOP
        PERFORM analyze_matrix(item.matrix_id);
    END LOOP;
END;
$$;

-- ------------------------------------------------------------
-- 11. RETRIEVAL QUERIES
-- ------------------------------------------------------------

-- Retrieve all matrix metadata and detected properties.
SELECT *
FROM matrix_property_report
ORDER BY matrix_id, analysis_id;

-- Retrieve individual matrix entries.
SELECT
    matrix_id,
    row_index,
    column_index,
    cell_value
FROM matrix_cells
WHERE matrix_id = (
    SELECT matrix_id
    FROM matrix_catalog
    WHERE matrix_name = 'symmetric_3'
)
ORDER BY row_index, column_index;

-- Read a value, including implicit zeros.
SELECT matrix_value(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'sparse_1000'),
    100,
    100
) AS implicit_zero;

-- ------------------------------------------------------------
-- 12. PROPERTY AGGREGATION
-- ------------------------------------------------------------

SELECT
    property,
    COUNT(*) AS matrix_count
FROM matrix_properties
GROUP BY property
ORDER BY matrix_count DESC, property;

-- Matrix sparsity ranking.
SELECT
    matrix_name,
    nonzero_count,
    sparsity,
    RANK() OVER (ORDER BY sparsity DESC) AS sparsity_rank
FROM matrix_property_report
WHERE analysis_id IS NOT NULL
ORDER BY sparsity DESC;

-- ------------------------------------------------------------
-- 13. ELIGIBILITY AND VALIDATION
-- ------------------------------------------------------------

-- Invertibility requires a square matrix and a nonzero determinant.
SELECT
    matrix_name,
    row_count,
    column_count,
    determinant_value,
    CASE
        WHEN row_count <> column_count THEN 'NOT SQUARE'
        WHEN determinant_value IS NULL THEN 'NOT ANALYZED'
        WHEN abs(determinant_value) <= zero_tolerance
            THEN 'SINGULAR'
        ELSE 'INVERTIBLE'
    END AS invertibility_status
FROM matrix_catalog c
LEFT JOIN matrix_analysis a USING (matrix_id)
WHERE a.analysis_id = (
    SELECT MAX(a2.analysis_id)
    FROM matrix_analysis a2
    WHERE a2.matrix_id = c.matrix_id
)
ORDER BY matrix_name;

-- Compare the matrix with its transpose at the property level.
SELECT
    c.matrix_name,
    EXISTS (
        SELECT 1
        FROM matrix_properties p
        JOIN matrix_analysis a USING (analysis_id)
        WHERE a.matrix_id = c.matrix_id
          AND p.property = 'SYMMETRIC'
    ) AS symmetric
FROM matrix_catalog c
ORDER BY matrix_name;

-- ------------------------------------------------------------
-- 14. CTE-BASED REPORTING
-- ------------------------------------------------------------

WITH latest_analysis AS (
    SELECT DISTINCT ON (matrix_id)
        matrix_id,
        analysis_id,
        rank_value,
        determinant_value,
        sparsity
    FROM matrix_analysis
    WHERE status = 'COMPLETED'
    ORDER BY matrix_id, analyzed_at DESC, analysis_id DESC
),
property_counts AS (
    SELECT
        a.matrix_id,
        COUNT(p.property) AS property_count
    FROM latest_analysis a
    LEFT JOIN matrix_properties p
        ON p.analysis_id = a.analysis_id
    GROUP BY a.matrix_id
)
SELECT
    c.matrix_name,
    a.rank_value,
    a.determinant_value,
    a.sparsity,
    p.property_count
FROM latest_analysis a
JOIN matrix_catalog c USING (matrix_id)
JOIN property_counts p USING (matrix_id)
ORDER BY c.matrix_name;

-- ------------------------------------------------------------
-- 15. FAILURE CASE DEMONSTRATIONS
-- ------------------------------------------------------------

-- The following statements are intentionally isolated so that
-- expected validation errors do not abort the main transaction.

DO $$
DECLARE
    sparse_id BIGINT;
BEGIN
    SELECT matrix_id
    INTO sparse_id
    FROM matrix_catalog
    WHERE matrix_name = 'sparse_1000';

    BEGIN
        INSERT INTO matrix_cells (
            matrix_id, row_index, column_index, cell_value
        )
        VALUES (sparse_id, 10, 10, 0);
    EXCEPTION
        WHEN OTHERS THEN
            RAISE NOTICE 'Expected sparse-zero rejection: %', SQLERRM;
    END;

    BEGIN
        INSERT INTO matrix_cells (
            matrix_id, row_index, column_index, cell_value
        )
        VALUES (sparse_id, 1000, 0, 5);
    EXCEPTION
        WHEN OTHERS THEN
            RAISE NOTICE 'Expected index rejection: %', SQLERRM;
    END;
END;
$$;

-- ------------------------------------------------------------
-- 16. SPARSE MATRIX-VECTOR OPERATION
-- ------------------------------------------------------------

SELECT sparse_matrix_vector(
    (SELECT matrix_id FROM matrix_catalog
     WHERE matrix_name = 'sparse_1000'),
    array_fill(1.0::DOUBLE PRECISION, ARRAY[1000])
) AS vector_result;

-- ------------------------------------------------------------
-- 17. TRANSACTIONAL OPERATION LOG
-- ------------------------------------------------------------

INSERT INTO matrix_operation_log (
    source_matrix_id,
    operation_name,
    successful,
    details
)
SELECT
    matrix_id,
    'PROPERTY_ANALYSIS',
    TRUE,
    'Matrix property analysis completed'
FROM matrix_catalog;

-- ------------------------------------------------------------
-- 18. FINAL REPORT
-- ------------------------------------------------------------

SELECT
    c.matrix_name,
    c.row_count,
    c.column_count,
    c.storage_type,
    a.rank_value,
    a.determinant_value,
    a.trace_value,
    a.nonzero_count,
    ROUND((a.sparsity * 100)::NUMERIC, 2) AS sparsity_percentage,
    STRING_AGG(p.property::TEXT, ', ' ORDER BY p.property)
        AS properties
FROM matrix_catalog c
JOIN matrix_analysis a USING (matrix_id)
LEFT JOIN matrix_properties p USING (analysis_id)
GROUP BY
    c.matrix_id,
    c.matrix_name,
    c.row_count,
    c.column_count,
    c.storage_type,
    a.rank_value,
    a.determinant_value,
    a.trace_value,
    a.nonzero_count,
    a.sparsity
ORDER BY c.matrix_name;

COMMIT;
