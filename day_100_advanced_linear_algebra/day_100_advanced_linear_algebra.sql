-- ============================================================
-- ADVANCED LINEAR ALGEBRA
-- PostgreSQL 18 compatible
--
-- Topics:
--   Spectral theorem
--   Orthogonality
--   Orthonormal bases
--   Orthogonal projections
--   Spectral decomposition
--   Eigenvalue and eigenvector validation
--
-- Numerical model:
--   Matrices are stored as normalized relational entries.
--   Eigenvectors are stored as normalized relational components.
--   Matrix dimensions and vector dimensions are explicit.
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS advanced_linear_algebra;

SET search_path TO advanced_linear_algebra, public;

-- ------------------------------------------------------------
-- 1. DOMAIN MODEL
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS matrix_registry (
    matrix_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    matrix_name VARCHAR(150) NOT NULL UNIQUE,
    dimension INTEGER NOT NULL CHECK (dimension > 0),
    mathematical_type VARCHAR(30) NOT NULL DEFAULT 'GENERAL'
        CHECK (mathematical_type IN (
            'GENERAL',
            'SYMMETRIC',
            'ORTHOGONAL',
            'POSITIVE_DEFINITE',
            'POSITIVE_SEMIDEFINITE'
        )),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS matrix_entries (
    matrix_id BIGINT NOT NULL
        REFERENCES matrix_registry(matrix_id) ON DELETE CASCADE,
    row_index INTEGER NOT NULL CHECK (row_index > 0),
    column_index INTEGER NOT NULL CHECK (column_index > 0),
    entry_value DOUBLE PRECISION NOT NULL
        CHECK (
            entry_value > '-Infinity'::DOUBLE PRECISION
            AND entry_value < 'Infinity'::DOUBLE PRECISION
        ),
    PRIMARY KEY (matrix_id, row_index, column_index)
);

CREATE INDEX IF NOT EXISTS idx_matrix_entries_column
ON matrix_entries(matrix_id, column_index, row_index);

CREATE TABLE IF NOT EXISTS vector_registry (
    vector_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vector_name VARCHAR(150) NOT NULL UNIQUE,
    dimension INTEGER NOT NULL CHECK (dimension > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS vector_entries (
    vector_id BIGINT NOT NULL
        REFERENCES vector_registry(vector_id) ON DELETE CASCADE,
    component_index INTEGER NOT NULL CHECK (component_index > 0),
    component_value DOUBLE PRECISION NOT NULL
        CHECK (
            component_value > '-Infinity'::DOUBLE PRECISION
            AND component_value < 'Infinity'::DOUBLE PRECISION
        ),
    PRIMARY KEY (vector_id, component_index)
);

CREATE TABLE IF NOT EXISTS decomposition_runs (
    decomposition_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    matrix_id BIGINT NOT NULL
        REFERENCES matrix_registry(matrix_id) ON DELETE CASCADE,
    algorithm VARCHAR(40) NOT NULL,
    convergence_tolerance DOUBLE PRECISION NOT NULL
        CHECK (
            convergence_tolerance > 0
            AND convergence_tolerance < 'Infinity'::DOUBLE PRECISION
        ),
    iteration_count INTEGER NOT NULL CHECK (iteration_count >= 0),
    off_diagonal_residual DOUBLE PRECISION NOT NULL
        CHECK (
            off_diagonal_residual >= 0
            AND off_diagonal_residual < 'Infinity'::DOUBLE PRECISION
        ),
    validated BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS eigenpairs (
    decomposition_id BIGINT NOT NULL
        REFERENCES decomposition_runs(decomposition_id) ON DELETE CASCADE,
    eigenpair_index INTEGER NOT NULL CHECK (eigenpair_index > 0),
    eigenvalue DOUBLE PRECISION NOT NULL
        CHECK (
            eigenvalue > '-Infinity'::DOUBLE PRECISION
            AND eigenvalue < 'Infinity'::DOUBLE PRECISION
        ),
    PRIMARY KEY (decomposition_id, eigenpair_index)
);

CREATE TABLE IF NOT EXISTS eigenvector_components (
    decomposition_id BIGINT NOT NULL,
    eigenpair_index INTEGER NOT NULL,
    component_index INTEGER NOT NULL CHECK (component_index > 0),
    component_value DOUBLE PRECISION NOT NULL
        CHECK (
            component_value > '-Infinity'::DOUBLE PRECISION
            AND component_value < 'Infinity'::DOUBLE PRECISION
        ),
    PRIMARY KEY (
        decomposition_id,
        eigenpair_index,
        component_index
    ),
    FOREIGN KEY (decomposition_id, eigenpair_index)
        REFERENCES eigenpairs(decomposition_id, eigenpair_index)
        ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_eigenvalues_lookup
ON eigenpairs(decomposition_id, eigenvalue DESC);

-- ------------------------------------------------------------
-- 2. MATRIX INTEGRITY
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_matrix_dimensions()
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

    IF expected_dimension IS NULL THEN
        RAISE EXCEPTION 'Unknown matrix identifier: %', NEW.matrix_id;
    END IF;

    IF NEW.row_index > expected_dimension
       OR NEW.column_index > expected_dimension THEN
        RAISE EXCEPTION
            'Matrix entry exceeds declared dimensions: matrix %',
            NEW.matrix_id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_matrix_dimensions
ON matrix_entries;

CREATE TRIGGER trg_validate_matrix_dimensions
BEFORE INSERT OR UPDATE ON matrix_entries
FOR EACH ROW
EXECUTE FUNCTION validate_matrix_dimensions();

CREATE OR REPLACE FUNCTION validate_vector_dimensions()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    expected_dimension INTEGER;
BEGIN
    SELECT dimension
    INTO expected_dimension
    FROM vector_registry
    WHERE vector_id = NEW.vector_id;

    IF expected_dimension IS NULL THEN
        RAISE EXCEPTION 'Unknown vector identifier: %', NEW.vector_id;
    END IF;

    IF NEW.component_index > expected_dimension THEN
        RAISE EXCEPTION 'Vector component exceeds declared dimension.';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_vector_dimensions
ON vector_entries;

CREATE TRIGGER trg_validate_vector_dimensions
BEFORE INSERT OR UPDATE ON vector_entries
FOR EACH ROW
EXECUTE FUNCTION validate_vector_dimensions();

-- ------------------------------------------------------------
-- 3. MATRIX RETRIEVAL
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION get_matrix(p_matrix_id BIGINT)
RETURNS DOUBLE PRECISION[][]
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    n INTEGER;
    result DOUBLE PRECISION[][];
BEGIN
    SELECT dimension
    INTO n
    FROM matrix_registry
    WHERE matrix_id = p_matrix_id;

    IF n IS NULL THEN
        RAISE EXCEPTION 'Matrix does not exist: %', p_matrix_id;
    END IF;

    IF (
        SELECT COUNT(*)
        FROM matrix_entries
        WHERE matrix_id = p_matrix_id
    ) <> n * n THEN
        RAISE EXCEPTION
            'Matrix % has missing entries and is incomplete.',
            p_matrix_id;
    END IF;

    SELECT array_agg(
        row_values ORDER BY row_index
    )
    INTO result
    FROM (
        SELECT
            row_index,
            array_agg(
                entry_value ORDER BY column_index
            ) AS row_values
        FROM matrix_entries
        WHERE matrix_id = p_matrix_id
        GROUP BY row_index
    ) AS rows_data;

    RETURN result;
END;
$$;

-- ------------------------------------------------------------
-- 4. VECTOR RETRIEVAL AND DOT PRODUCT
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION get_vector(p_vector_id BIGINT)
RETURNS DOUBLE PRECISION[]
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    n INTEGER;
    result DOUBLE PRECISION[];
BEGIN
    SELECT dimension
    INTO n
    FROM vector_registry
    WHERE vector_id = p_vector_id;

    IF n IS NULL THEN
        RAISE EXCEPTION 'Vector does not exist: %', p_vector_id;
    END IF;

    IF (
        SELECT COUNT(*)
        FROM vector_entries
        WHERE vector_id = p_vector_id
    ) <> n THEN
        RAISE EXCEPTION 'Vector % is incomplete.', p_vector_id;
    END IF;

    SELECT array_agg(
        component_value ORDER BY component_index
    )
    INTO result
    FROM vector_entries
    WHERE vector_id = p_vector_id;

    RETURN result;
END;
$$;

CREATE OR REPLACE FUNCTION vector_dot(
    a DOUBLE PRECISION[],
    b DOUBLE PRECISION[]
)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    result DOUBLE PRECISION := 0;
    i INTEGER;
BEGIN
    IF array_length(a, 1) IS DISTINCT FROM array_length(b, 1) THEN
        RAISE EXCEPTION 'Vector dimensions differ.';
    END IF;

    IF array_lower(a, 1) <> array_lower(b, 1) THEN
        RAISE EXCEPTION 'Vector array bounds differ.';
    END IF;

    FOR i IN 1..COALESCE(array_length(a, 1), 0) LOOP
        result := result + a[i] * b[i];
    END LOOP;

    RETURN result;
END;
$$;

CREATE OR REPLACE FUNCTION vector_norm(a DOUBLE PRECISION[])
RETURNS DOUBLE PRECISION
LANGUAGE sql
IMMUTABLE
STRICT
AS $$
    SELECT sqrt(vector_dot(a, a));
$$;

-- ------------------------------------------------------------
-- 5. MATRIX PROPERTIES
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION matrix_is_symmetric(
    p_matrix_id BIGINT,
    p_tolerance DOUBLE PRECISION DEFAULT 1e-10
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    a DOUBLE PRECISION[][];
    n INTEGER;
    i INTEGER;
    j INTEGER;
BEGIN
    IF p_tolerance < 0 OR p_tolerance = 'Infinity'::DOUBLE PRECISION THEN
        RAISE EXCEPTION 'Invalid tolerance.';
    END IF;

    SELECT dimension
    INTO n
    FROM matrix_registry
    WHERE matrix_id = p_matrix_id;

    IF n IS NULL THEN
        RAISE EXCEPTION 'Matrix not found.';
    END IF;

    a := get_matrix(p_matrix_id);

    FOR i IN 1..n LOOP
        FOR j IN 1..n LOOP
            IF abs(a[i][j] - a[j][i]) > p_tolerance THEN
                RETURN FALSE;
            END IF;
        END LOOP;
    END LOOP;

    RETURN TRUE;
END;
$$;

CREATE OR REPLACE FUNCTION matrix_is_positive_definite(
    p_matrix_id BIGINT,
    p_tolerance DOUBLE PRECISION DEFAULT 1e-10
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    a DOUBLE PRECISION[][];
    n INTEGER;
    l DOUBLE PRECISION[][];
    i INTEGER;
    j INTEGER;
    k INTEGER;
    value_sum DOUBLE PRECISION;
BEGIN
    IF NOT matrix_is_symmetric(p_matrix_id, p_tolerance) THEN
        RETURN FALSE;
    END IF;

    SELECT dimension
    INTO n
    FROM matrix_registry
    WHERE matrix_id = p_matrix_id;

    a := get_matrix(p_matrix_id);
    l := array_fill(0::DOUBLE PRECISION, ARRAY[n, n]);

    -- Cholesky factorization: A = L L^T.
    FOR i IN 1..n LOOP
        FOR j IN 1..i LOOP
            value_sum := a[i][j];

            FOR k IN 1..j - 1 LOOP
                value_sum := value_sum - l[i][k] * l[j][k];
            END LOOP;

            IF i = j THEN
                IF value_sum <= p_tolerance THEN
                    RETURN FALSE;
                END IF;

                l[i][j] := sqrt(value_sum);
            ELSE
                l[i][j] := value_sum / l[j][j];
            END IF;
        END LOOP;
    END LOOP;

    RETURN TRUE;
END;
$$;

-- ------------------------------------------------------------
-- 6. MATRIX-VECTOR MULTIPLICATION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION matrix_vector_product(
    p_matrix_id BIGINT,
    p_vector_id BIGINT
)
RETURNS DOUBLE PRECISION[]
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    a DOUBLE PRECISION[][];
    x DOUBLE PRECISION[];
    result DOUBLE PRECISION[];
    n INTEGER;
    i INTEGER;
    j INTEGER;
    total DOUBLE PRECISION;
BEGIN
    SELECT dimension
    INTO n
    FROM matrix_registry
    WHERE matrix_id = p_matrix_id;

    IF n IS NULL THEN
        RAISE EXCEPTION 'Matrix not found.';
    END IF;

    a := get_matrix(p_matrix_id);
    x := get_vector(p_vector_id);

    IF array_length(x, 1) <> n THEN
        RAISE EXCEPTION 'Matrix-vector dimensions differ.';
    END IF;

    result := array_fill(0::DOUBLE PRECISION, ARRAY[n]);

    FOR i IN 1..n LOOP
        total := 0;

        FOR j IN 1..n LOOP
            total := total + a[i][j] * x[j];
        END LOOP;

        result[i] := total;
    END LOOP;

    RETURN result;
END;
$$;

-- ------------------------------------------------------------
-- 7. EIGENPAIR VALIDATION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_eigenpair(
    p_decomposition_id BIGINT,
    p_eigenpair_index INTEGER,
    p_tolerance DOUBLE PRECISION DEFAULT 1e-8
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    matrix_id_value BIGINT;
    n INTEGER;
    a DOUBLE PRECISION[][];
    v DOUBLE PRECISION[];
    lambda DOUBLE PRECISION;
    i INTEGER;
    j INTEGER;
    av DOUBLE PRECISION;
    norm_squared DOUBLE PRECISION := 0;
    residual_squared DOUBLE PRECISION := 0;
BEGIN
    SELECT dr.matrix_id, mr.dimension, ep.eigenvalue
    INTO matrix_id_value, n, lambda
    FROM decomposition_runs dr
    JOIN matrix_registry mr
      ON mr.matrix_id = dr.matrix_id
    JOIN eigenpairs ep
      ON ep.decomposition_id = dr.decomposition_id
    WHERE dr.decomposition_id = p_decomposition_id
      AND ep.eigenpair_index = p_eigenpair_index;

    IF matrix_id_value IS NULL THEN
        RAISE EXCEPTION 'Eigenpair does not exist.';
    END IF;

    a := get_matrix(matrix_id_value);

    SELECT array_agg(
        component_value ORDER BY component_index
    )
    INTO v
    FROM eigenvector_components
    WHERE decomposition_id = p_decomposition_id
      AND eigenpair_index = p_eigenpair_index;

    IF array_length(v, 1) <> n THEN
        RAISE EXCEPTION 'Eigenvector is incomplete.';
    END IF;

    FOR i IN 1..n LOOP
        norm_squared := norm_squared + v[i] * v[i];
        av := 0;

        FOR j IN 1..n LOOP
            av := av + a[i][j] * v[j];
        END LOOP;

        residual_squared := residual_squared
            + (av - lambda * v[i]) ^ 2;
    END LOOP;

    RETURN abs(norm_squared - 1.0) <= p_tolerance
       AND sqrt(residual_squared) <= p_tolerance;
END;
$$;

-- ------------------------------------------------------------
-- 8. ORTHONORMALITY VALIDATION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_orthonormal_eigenvectors(
    p_decomposition_id BIGINT,
    p_tolerance DOUBLE PRECISION DEFAULT 1e-8
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    n INTEGER;
    pair_count INTEGER;
    i INTEGER;
    j INTEGER;
    dot_value DOUBLE PRECISION;
    v1 DOUBLE PRECISION[];
    v2 DOUBLE PRECISION[];
BEGIN
    SELECT dimension
    INTO n
    FROM decomposition_runs dr
    JOIN matrix_registry mr
      ON mr.matrix_id = dr.matrix_id
    WHERE dr.decomposition_id = p_decomposition_id;

    IF n IS NULL THEN
        RAISE EXCEPTION 'Decomposition not found.';
    END IF;

    SELECT COUNT(*)
    INTO pair_count
    FROM eigenpairs
    WHERE decomposition_id = p_decomposition_id;

    IF pair_count <> n THEN
        RETURN FALSE;
    END IF;

    FOR i IN 1..n LOOP
        SELECT array_agg(
            component_value ORDER BY component_index
        )
        INTO v1
        FROM eigenvector_components
        WHERE decomposition_id = p_decomposition_id
          AND eigenpair_index = i;

        IF array_length(v1, 1) <> n THEN
            RETURN FALSE;
        END IF;

        FOR j IN 1..n LOOP
            SELECT array_agg(
                component_value ORDER BY component_index
            )
            INTO v2
            FROM eigenvector_components
            WHERE decomposition_id = p_decomposition_id
              AND eigenpair_index = j;

            dot_value := vector_dot(v1, v2);

            IF abs(dot_value - CASE WHEN i = j THEN 1.0 ELSE 0.0 END)
                > p_tolerance THEN
                RETURN FALSE;
            END IF;
        END LOOP;
    END LOOP;

    RETURN TRUE;
END;
$$;

-- ------------------------------------------------------------
-- 9. SPECTRAL RECONSTRUCTION
--
-- A = sum(lambda_i * v_i * v_i^T)
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION reconstruct_spectral_matrix(
    p_decomposition_id BIGINT
)
RETURNS DOUBLE PRECISION[][]
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    n INTEGER;
    result DOUBLE PRECISION[][];
    pair_record RECORD;
    v DOUBLE PRECISION[];
    i INTEGER;
    j INTEGER;
BEGIN
    SELECT mr.dimension
    INTO n
    FROM decomposition_runs dr
    JOIN matrix_registry mr
      ON mr.matrix_id = dr.matrix_id
    WHERE dr.decomposition_id = p_decomposition_id;

    IF n IS NULL THEN
        RAISE EXCEPTION 'Decomposition does not exist.';
    END IF;

    result := array_fill(0::DOUBLE PRECISION, ARRAY[n, n]);

    FOR pair_record IN
        SELECT eigenpair_index, eigenvalue
        FROM eigenpairs
        WHERE decomposition_id = p_decomposition_id
        ORDER BY eigenpair_index
    LOOP
        SELECT array_agg(
            component_value ORDER BY component_index
        )
        INTO v
        FROM eigenvector_components
        WHERE decomposition_id = p_decomposition_id
          AND eigenpair_index = pair_record.eigenpair_index;

        IF array_length(v, 1) <> n THEN
            RAISE EXCEPTION 'Incomplete eigenvector.';
        END IF;

        FOR i IN 1..n LOOP
            FOR j IN 1..n LOOP
                result[i][j] := result[i][j]
                    + pair_record.eigenvalue * v[i] * v[j];
            END LOOP;
        END LOOP;
    END LOOP;

    RETURN result;
END;
$$;

-- ------------------------------------------------------------
-- 10. SPECTRAL DECOMPOSITION VALIDATION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_decomposition(
    p_decomposition_id BIGINT,
    p_tolerance DOUBLE PRECISION DEFAULT 1e-8
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    matrix_id_value BIGINT;
    original_matrix DOUBLE PRECISION[][];
    rebuilt_matrix DOUBLE PRECISION[][];
    n INTEGER;
    i INTEGER;
    j INTEGER;
BEGIN
    SELECT dr.matrix_id, mr.dimension
    INTO matrix_id_value, n
    FROM decomposition_runs dr
    JOIN matrix_registry mr
      ON mr.matrix_id = dr.matrix_id
    WHERE dr.decomposition_id = p_decomposition_id;

    IF matrix_id_value IS NULL THEN
        RAISE EXCEPTION 'Decomposition not found.';
    END IF;

    IF NOT matrix_is_symmetric(matrix_id_value, p_tolerance) THEN
        RETURN FALSE;
    END IF;

    IF NOT validate_orthonormal_eigenvectors(
        p_decomposition_id,
        p_tolerance
    ) THEN
        RETURN FALSE;
    END IF;

    FOR i IN 1..n LOOP
        FOR j IN 1..n LOOP
            IF NOT validate_eigenpair(
                p_decomposition_id,
                i,
                p_tolerance
            ) THEN
                RETURN FALSE;
            END IF;
        END LOOP;
    END LOOP;

    original_matrix := get_matrix(matrix_id_value);
    rebuilt_matrix := reconstruct_spectral_matrix(p_decomposition_id);

    FOR i IN 1..n LOOP
        FOR j IN 1..n LOOP
            IF abs(original_matrix[i][j] - rebuilt_matrix[i][j])
                > p_tolerance THEN
                RETURN FALSE;
            END IF;
        END LOOP;
    END LOOP;

    RETURN TRUE;
END;
$$;

-- ------------------------------------------------------------
-- 11. ORTHOGONAL PROJECTION
--
-- P = Q Q^T
-- x_projected = Q Q^T x
--
-- The basis vectors must already be orthonormal.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION orthogonal_projection(
    p_vector_id BIGINT,
    p_basis_decomposition_id BIGINT,
    p_tolerance DOUBLE PRECISION DEFAULT 1e-8
)
RETURNS DOUBLE PRECISION[]
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    x DOUBLE PRECISION[];
    basis_vector DOUBLE PRECISION[];
    result DOUBLE PRECISION[];
    n INTEGER;
    rank_value INTEGER;
    i INTEGER;
    j INTEGER;
    coefficient DOUBLE PRECISION;
BEGIN
    x := get_vector(p_vector_id);

    SELECT mr.dimension
    INTO n
    FROM decomposition_runs dr
    JOIN matrix_registry mr
      ON mr.matrix_id = dr.matrix_id
    WHERE dr.decomposition_id = p_basis_decomposition_id;

    IF n IS NULL THEN
        RAISE EXCEPTION 'Basis decomposition not found.';
    END IF;

    IF array_length(x, 1) <> n THEN
        RAISE EXCEPTION 'Projection dimensions differ.';
    END IF;

    IF NOT validate_orthonormal_eigenvectors(
        p_basis_decomposition_id,
        p_tolerance
    ) THEN
        RAISE EXCEPTION 'Stored basis is not orthonormal.';
    END IF;

    SELECT COUNT(*)
    INTO rank_value
    FROM eigenpairs
    WHERE decomposition_id = p_basis_decomposition_id;

    result := array_fill(0::DOUBLE PRECISION, ARRAY[n]);

    FOR i IN 1..rank_value LOOP
        SELECT array_agg(
            component_value ORDER BY component_index
        )
        INTO basis_vector
        FROM eigenvector_components
        WHERE decomposition_id = p_basis_decomposition_id
          AND eigenpair_index = i;

        coefficient := vector_dot(x, basis_vector);

        FOR j IN 1..n LOOP
            result[j] := result[j]
                + coefficient * basis_vector[j];
        END LOOP;
    END LOOP;

    RETURN result;
END;
$$;

-- ------------------------------------------------------------
-- 12. DEMONSTRATION DATA
-- ------------------------------------------------------------

INSERT INTO matrix_registry (
    matrix_name,
    dimension,
    mathematical_type
)
VALUES
    ('symmetric_example', 3, 'SYMMETRIC'),
    ('identity_example', 3, 'ORTHOGONAL'),
    ('non_symmetric_example', 2, 'GENERAL')
ON CONFLICT (matrix_name) DO NOTHING;

-- Symmetric matrix:
-- [4 1 1]
-- [1 3 0]
-- [1 0 2]

INSERT INTO matrix_entries (
    matrix_id,
    row_index,
    column_index,
    entry_value
)
SELECT m.matrix_id, e.row_index, e.column_index, e.entry_value
FROM matrix_registry m
CROSS JOIN (
    VALUES
        (1, 1, 4.0), (1, 2, 1.0), (1, 3, 1.0),
        (2, 1, 1.0), (2, 2, 3.0), (2, 3, 0.0),
        (3, 1, 1.0), (3, 2, 0.0), (3, 3, 2.0)
) AS e(row_index, column_index, entry_value)
WHERE m.matrix_name = 'symmetric_example'
ON CONFLICT DO NOTHING;

-- Identity matrix.
INSERT INTO matrix_entries (
    matrix_id,
    row_index,
    column_index,
    entry_value
)
SELECT m.matrix_id, e.row_index, e.column_index, e.entry_value
FROM matrix_registry m
CROSS JOIN (
    VALUES
        (1, 1, 1.0), (1, 2, 0.0), (1, 3, 0.0),
        (2, 1, 0.0), (2, 2, 1.0), (2, 3, 0.0),
        (3, 1, 0.0), (3, 2, 0.0), (3, 3, 1.0)
) AS e(row_index, column_index, entry_value)
WHERE m.matrix_name = 'identity_example'
ON CONFLICT DO NOTHING;

-- Deliberately non-symmetric matrix.
INSERT INTO matrix_entries (
    matrix_id,
    row_index,
    column_index,
    entry_value
)
SELECT m.matrix_id, e.row_index, e.column_index, e.entry_value
FROM matrix_registry m
CROSS JOIN (
    VALUES
        (1, 1, 1.0), (1, 2, 2.0),
        (2, 1, 0.0), (2, 2, 1.0)
) AS e(row_index, column_index, entry_value)
WHERE m.matrix_name = 'non_symmetric_example'
ON CONFLICT DO NOTHING;

INSERT INTO vector_registry (vector_name, dimension)
VALUES
    ('input_vector', 3),
    ('unit_x', 3)
ON CONFLICT (vector_name) DO NOTHING;

INSERT INTO vector_entries (
    vector_id,
    component_index,
    component_value
)
SELECT v.vector_id, e.component_index, e.component_value
FROM vector_registry v
CROSS JOIN (
    VALUES
        (1, 3.0), (2, 4.0), (3, 5.0)
) AS e(component_index, component_value)
WHERE v.vector_name = 'input_vector'
ON CONFLICT DO NOTHING;

INSERT INTO vector_entries (
    vector_id,
    component_index,
    component_value
)
SELECT v.vector_id, e.component_index, e.component_value
FROM vector_registry v
CROSS JOIN (
    VALUES
        (1, 1.0), (2, 0.0), (3, 0.0)
) AS e(component_index, component_value)
WHERE v.vector_name = 'unit_x'
ON CONFLICT DO NOTHING;

-- ------------------------------------------------------------
-- 13. STORE A VERIFIED ORTHONORMAL BASIS
--
-- Basis vectors:
-- q1 = (1, 0, 0)
-- q2 = (0, 1, 0)
-- q3 = (0, 0, 1)
--
-- This is an eigenbasis of the identity matrix.
-- ------------------------------------------------------------

INSERT INTO decomposition_runs (
    matrix_id,
    algorithm,
    convergence_tolerance,
    iteration_count,
    off_diagonal_residual,
    validated
)
SELECT
    matrix_id,
    'EXACT_IDENTITY_BASIS',
    1e-12,
    0,
    0,
    TRUE
FROM matrix_registry
WHERE matrix_name = 'identity_example'
AND NOT EXISTS (
    SELECT 1
    FROM decomposition_runs dr
    WHERE dr.matrix_id = matrix_registry.matrix_id
      AND dr.algorithm = 'EXACT_IDENTITY_BASIS'
);

INSERT INTO eigenpairs (
    decomposition_id,
    eigenpair_index,
    eigenvalue
)
SELECT dr.decomposition_id, e.eigenpair_index, 1.0
FROM decomposition_runs dr
CROSS JOIN (
    VALUES (1), (2), (3)
) AS e(eigenpair_index)
WHERE dr.algorithm = 'EXACT_IDENTITY_BASIS'
ON CONFLICT DO NOTHING;

INSERT INTO eigenvector_components (
    decomposition_id,
    eigenpair_index,
    component_index,
    component_value
)
SELECT
    ep.decomposition_id,
    ep.eigenpair_index,
    c.component_index,
    CASE
        WHEN ep.eigenpair_index = c.component_index THEN 1.0
        ELSE 0.0
    END
FROM eigenpairs ep
CROSS JOIN (
    VALUES (1), (2), (3)
) AS c(component_index)
JOIN decomposition_runs dr
  ON dr.decomposition_id = ep.decomposition_id
WHERE dr.algorithm = 'EXACT_IDENTITY_BASIS'
ON CONFLICT DO NOTHING;

-- ------------------------------------------------------------
-- 14. RETRIEVAL AND REPORTING QUERIES
-- ------------------------------------------------------------

-- Retrieve a matrix.
SELECT
    matrix_name,
    get_matrix(matrix_id) AS matrix_values
FROM matrix_registry
ORDER BY matrix_name;

-- Check symmetry.
SELECT
    matrix_name,
    matrix_is_symmetric(matrix_id) AS is_symmetric
FROM matrix_registry
ORDER BY matrix_name;

-- Check positive definiteness.
SELECT
    matrix_name,
    matrix_is_positive_definite(matrix_id) AS is_positive_definite
FROM matrix_registry
WHERE mathematical_type IN ('SYMMETRIC', 'POSITIVE_DEFINITE');

-- Vector norms.
SELECT
    vector_name,
    vector_norm(get_vector(vector_id)) AS euclidean_norm
FROM vector_registry;

-- Matrix-vector multiplication.
SELECT
    m.matrix_name,
    v.vector_name,
    matrix_vector_product(m.matrix_id, v.vector_id) AS product
FROM matrix_registry m
CROSS JOIN vector_registry v
WHERE m.matrix_name = 'symmetric_example'
  AND v.vector_name = 'input_vector';

-- ------------------------------------------------------------
-- 15. SPECTRAL REPORTING
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW spectral_eigenvalue_report AS
SELECT
    dr.decomposition_id,
    mr.matrix_name,
    dr.algorithm,
    ep.eigenpair_index,
    ep.eigenvalue,
    dr.iteration_count,
    dr.off_diagonal_residual,
    dr.validated,
    dr.created_at
FROM decomposition_runs dr
JOIN matrix_registry mr
  ON mr.matrix_id = dr.matrix_id
JOIN eigenpairs ep
  ON ep.decomposition_id = dr.decomposition_id;

SELECT *
FROM spectral_eigenvalue_report
ORDER BY decomposition_id, eigenpair_index;

-- Aggregate eigenvalue information.
SELECT
    decomposition_id,
    COUNT(*) AS eigenvalue_count,
    MIN(eigenvalue) AS minimum_eigenvalue,
    MAX(eigenvalue) AS maximum_eigenvalue,
    SUM(eigenvalue) AS eigenvalue_sum,
    AVG(eigenvalue) AS mean_eigenvalue
FROM spectral_eigenvalue_report
GROUP BY decomposition_id;

-- ------------------------------------------------------------
-- 16. DECOMPOSITION VALIDATION
-- ------------------------------------------------------------

SELECT
    dr.decomposition_id,
    mr.matrix_name,
    validate_orthonormal_eigenvectors(
        dr.decomposition_id
    ) AS orthonormal_basis_valid
FROM decomposition_runs dr
JOIN matrix_registry mr
  ON mr.matrix_id = dr.matrix_id;

-- Validate each eigenpair.
SELECT
    ep.decomposition_id,
    ep.eigenpair_index,
    ep.eigenvalue,
    validate_eigenpair(
        ep.decomposition_id,
        ep.eigenpair_index
    ) AS eigenpair_valid
FROM eigenpairs ep;

-- Complete spectral reconstruction validation.
SELECT
    dr.decomposition_id,
    mr.matrix_name,
    validate_decomposition(
        dr.decomposition_id
    ) AS reconstruction_valid
FROM decomposition_runs dr
JOIN matrix_registry mr
  ON mr.matrix_id = dr.matrix_id;

-- ------------------------------------------------------------
-- 17. ORTHOGONAL PROJECTION
-- ------------------------------------------------------------

SELECT
    v.vector_name,
    get_vector(v.vector_id) AS original_vector,
    orthogonal_projection(
        v.vector_id,
        dr.decomposition_id
    ) AS projected_vector
FROM vector_registry v
CROSS JOIN decomposition_runs dr
JOIN matrix_registry m
  ON m.matrix_id = dr.matrix_id
WHERE v.vector_name = 'input_vector'
  AND dr.algorithm = 'EXACT_IDENTITY_BASIS';

-- The identity basis projects onto the entire R^3.
-- The following query demonstrates a projection onto the
-- x-y plane using its two orthonormal basis vectors.
--
-- Store a two-dimensional subspace in a separate basis table
-- in a production implementation when arbitrary subspace ranks
-- are required. The identity-basis demonstration above uses
-- a complete three-dimensional orthonormal basis.

-- ------------------------------------------------------------
-- 18. FAILURE CASE
--
-- The non-symmetric matrix must fail the symmetry test.
-- The assertion is expressed as a queryable boolean.
-- ------------------------------------------------------------

SELECT
    matrix_name,
    matrix_is_symmetric(matrix_id) AS symmetry_result,
    CASE
        WHEN matrix_is_symmetric(matrix_id)
            THEN 'VALID_FOR_REAL_SYMMETRIC_SPECTRAL_THEOREM'
        ELSE 'REJECTED_FOR_SYMMETRIC_SPECTRAL_DECOMPOSITION'
    END AS eligibility
FROM matrix_registry
WHERE matrix_name = 'non_symmetric_example';

-- ------------------------------------------------------------
-- 19. TRANSACTIONAL VALIDATION
-- ------------------------------------------------------------

SAVEPOINT before_integrity_check;

DO $$
DECLARE
    matrix_count INTEGER;
    incomplete_count INTEGER;
BEGIN
    SELECT COUNT(*)
    INTO matrix_count
    FROM matrix_registry;

    SELECT COUNT(*)
    INTO incomplete_count
    FROM matrix_registry m
    WHERE (
        SELECT COUNT(*)
        FROM matrix_entries e
        WHERE e.matrix_id = m.matrix_id
    ) <> m.dimension * m.dimension;

    IF matrix_count < 3 THEN
        RAISE EXCEPTION 'Expected demonstration matrices are missing.';
    END IF;

    IF incomplete_count > 0 THEN
        RAISE EXCEPTION 'One or more registered matrices are incomplete.';
    END IF;
END;
$$;

RELEASE SAVEPOINT before_integrity_check;

COMMIT;

-- ------------------------------------------------------------
-- 20. OPERATIONAL NOTES
--
-- 1. Numerical eigendecomposition is intentionally performed
--    by numerical programs rather than PL/pgSQL.
--
-- 2. PostgreSQL stores the matrix, eigenpairs, and validation
--    evidence in normalized relational structures.
--
-- 3. Matrix completeness is checked before retrieval.
--
-- 4. Database constraints enforce dimensions and finite values.
--
-- 5. The identity matrix demonstration stores an exact
--    orthonormal eigenbasis and supports projection validation.
--
-- 6. For arbitrary rank-k subspaces, store a separate basis
--    entity with k eigenvector-like columns rather than treating
--    every projection basis as a full square decomposition.
--
-- 7. Production writers should lock the matrix and decomposition
--    rows while inserting or validating dependent components.
--
-- 8. Database permissions should restrict direct writes to
--    decomposition records and use controlled procedures.
-- ------------------------------------------------------------
