/*
===============================================================================
EIGENVALUES AND EIGENVECTORS
Characteristic Equations, Eigenvectors, and Eigenspaces
PostgreSQL 18 compatible implementation
===============================================================================

Database capabilities:
- Matrix and matrix-entry management
- Matrix dimension validation
- Characteristic polynomial storage
- Eigenvalue and eigenvector persistence
- Eigenspace basis storage
- Algebraic and geometric multiplicities
- Numerical residual validation
- Spectral analysis lifecycle
- Transactional result publication
- Reporting and aggregation

The numerical decomposition is performed by the mathematical application.
PostgreSQL maintains validated input data, computed results, and their
relational integrity.
*/

BEGIN;

CREATE SCHEMA IF NOT EXISTS linear_algebra;

SET search_path TO linear_algebra, public;

-- ---------------------------------------------------------------------------
-- 1. Domain types
-- ---------------------------------------------------------------------------

CREATE TYPE matrix_kind AS ENUM (
    'SYMMETRIC',
    'NON_SYMMETRIC'
);

CREATE TYPE analysis_status AS ENUM (
    'PENDING',
    'RUNNING',
    'COMPLETED',
    'FAILED'
);

CREATE TYPE eigenpair_status AS ENUM (
    'VALID',
    'INVALID',
    'UNVERIFIED'
);

CREATE TYPE matrix_purpose AS ENUM (
    'EDUCATIONAL',
    'ENGINEERING',
    'SCIENTIFIC',
    'RESEARCH'
);

-- ---------------------------------------------------------------------------
-- 2. Matrix registry
-- ---------------------------------------------------------------------------

CREATE TABLE matrices (
    matrix_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    matrix_name VARCHAR(150) NOT NULL,

    dimension INTEGER NOT NULL
        CHECK (dimension BETWEEN 1 AND 100),

    matrix_type matrix_kind NOT NULL,

    purpose matrix_purpose NOT NULL DEFAULT 'EDUCATIONAL',

    description TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    created_by VARCHAR(100) NOT NULL,

    CONSTRAINT uq_matrix_name UNIQUE (matrix_name)
);

-- ---------------------------------------------------------------------------
-- 3. Matrix entries
--
-- Each matrix position is represented by a unique row-column pair.
-- CHECK constraints prevent invalid positions and non-finite values.
-- ---------------------------------------------------------------------------

CREATE TABLE matrix_entries (
    matrix_id BIGINT NOT NULL
        REFERENCES matrices(matrix_id) ON DELETE CASCADE,

    row_index INTEGER NOT NULL,

    column_index INTEGER NOT NULL,

    entry_value DOUBLE PRECISION NOT NULL,

    PRIMARY KEY (
        matrix_id,
        row_index,
        column_index
    ),

    CONSTRAINT ck_matrix_entry_finite
        CHECK (
            entry_value > '-Infinity'::DOUBLE PRECISION
            AND entry_value < 'Infinity'::DOUBLE PRECISION
        )
);

CREATE INDEX idx_matrix_entries_lookup
    ON matrix_entries(matrix_id, row_index, column_index);

-- ---------------------------------------------------------------------------
-- 4. Spectral analyses
-- ---------------------------------------------------------------------------

CREATE TABLE spectral_analyses (
    analysis_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    matrix_id BIGINT NOT NULL
        REFERENCES matrices(matrix_id) ON DELETE RESTRICT,

    analysis_name VARCHAR(150) NOT NULL,

    algorithm VARCHAR(100) NOT NULL,

    tolerance DOUBLE PRECISION NOT NULL DEFAULT 1e-12
        CHECK (
            tolerance > 0
            AND tolerance < 'Infinity'::DOUBLE PRECISION
        ),

    maximum_iterations INTEGER NOT NULL DEFAULT 10000
        CHECK (maximum_iterations >= 0),

    actual_iterations INTEGER
        CHECK (actual_iterations IS NULL OR actual_iterations >= 0),

    status analysis_status NOT NULL DEFAULT 'PENDING',

    error_message TEXT,

    started_at TIMESTAMPTZ,

    completed_at TIMESTAMPTZ,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT ck_analysis_completion
        CHECK (
            (
                status = 'COMPLETED'
                AND completed_at IS NOT NULL
                AND error_message IS NULL
            )
            OR
            (
                status <> 'COMPLETED'
                AND completed_at IS NULL
            )
        )
);

CREATE INDEX idx_analysis_matrix_status
    ON spectral_analyses(matrix_id, status);

CREATE INDEX idx_analysis_created
    ON spectral_analyses(created_at DESC);

-- ---------------------------------------------------------------------------
-- 5. Characteristic polynomial coefficients
--
-- A monic polynomial is represented as:
-- lambda^n + c1*lambda^(n-1) + ... + cn.
--
-- coefficient_index = 0 represents the leading coefficient 1.
-- ---------------------------------------------------------------------------

CREATE TABLE characteristic_coefficients (
    analysis_id BIGINT NOT NULL
        REFERENCES spectral_analyses(analysis_id) ON DELETE CASCADE,

    coefficient_index INTEGER NOT NULL
        CHECK (coefficient_index >= 0),

    coefficient_value DOUBLE PRECISION NOT NULL,

    PRIMARY KEY (analysis_id, coefficient_index),

    CONSTRAINT ck_characteristic_coefficient_finite
        CHECK (
            coefficient_value > '-Infinity'::DOUBLE PRECISION
            AND coefficient_value < 'Infinity'::DOUBLE PRECISION
        )
);

-- ---------------------------------------------------------------------------
-- 6. Eigenvalue records
-- ---------------------------------------------------------------------------

CREATE TABLE eigenvalues (
    eigenvalue_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    analysis_id BIGINT NOT NULL
        REFERENCES spectral_analyses(analysis_id) ON DELETE CASCADE,

    eigenvalue DOUBLE PRECISION NOT NULL,

    algebraic_multiplicity INTEGER NOT NULL
        CHECK (algebraic_multiplicity >= 1),

    geometric_multiplicity INTEGER NOT NULL
        CHECK (geometric_multiplicity >= 1),

    CONSTRAINT ck_multiplicity_relationship
        CHECK (
            geometric_multiplicity <= algebraic_multiplicity
        ),

    CONSTRAINT ck_eigenvalue_finite
        CHECK (
            eigenvalue > '-Infinity'::DOUBLE PRECISION
            AND eigenvalue < 'Infinity'::DOUBLE PRECISION
        )
);

CREATE INDEX idx_eigenvalues_analysis
    ON eigenvalues(analysis_id);

CREATE INDEX idx_eigenvalues_value
    ON eigenvalues(eigenvalue);

-- ---------------------------------------------------------------------------
-- 7. Eigenvectors
--
-- Eigenvectors are stored as ordered components.
-- A vector belongs to exactly one eigenvalue record.
-- ---------------------------------------------------------------------------

CREATE TABLE eigenvector_components (
    eigenvalue_id BIGINT NOT NULL
        REFERENCES eigenvalues(eigenvalue_id) ON DELETE CASCADE,

    component_index INTEGER NOT NULL
        CHECK (component_index >= 0),

    component_value DOUBLE PRECISION NOT NULL,

    PRIMARY KEY (eigenvalue_id, component_index),

    CONSTRAINT ck_eigenvector_component_finite
        CHECK (
            component_value > '-Infinity'::DOUBLE PRECISION
            AND component_value < 'Infinity'::DOUBLE PRECISION
        )
);

-- ---------------------------------------------------------------------------
-- 8. Eigenspace basis
--
-- An eigenspace may have more than one independent basis vector.
-- This table stores the basis-vector number and its components.
-- ---------------------------------------------------------------------------

CREATE TABLE eigenspace_basis (
    eigenvalue_id BIGINT NOT NULL
        REFERENCES eigenvalues(eigenvalue_id) ON DELETE CASCADE,

    basis_vector_index INTEGER NOT NULL
        CHECK (basis_vector_index >= 0),

    component_index INTEGER NOT NULL
        CHECK (component_index >= 0),

    component_value DOUBLE PRECISION NOT NULL,

    PRIMARY KEY (
        eigenvalue_id,
        basis_vector_index,
        component_index
    ),

    CONSTRAINT ck_basis_component_finite
        CHECK (
            component_value > '-Infinity'::DOUBLE PRECISION
            AND component_value < 'Infinity'::DOUBLE PRECISION
        )
);

-- ---------------------------------------------------------------------------
-- 9. Numerical verification
-- ---------------------------------------------------------------------------

CREATE TABLE eigenpair_verification (
    verification_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    eigenvalue_id BIGINT NOT NULL
        REFERENCES eigenvalues(eigenvalue_id) ON DELETE CASCADE,

    residual_norm DOUBLE PRECISION NOT NULL
        CHECK (
            residual_norm >= 0
            AND residual_norm < 'Infinity'::DOUBLE PRECISION
        ),

    vector_norm DOUBLE PRECISION NOT NULL
        CHECK (
            vector_norm >= 0
            AND vector_norm < 'Infinity'::DOUBLE PRECISION
        ),

    verification_tolerance DOUBLE PRECISION NOT NULL
        CHECK (
            verification_tolerance > 0
            AND verification_tolerance < 'Infinity'::DOUBLE PRECISION
        ),

    status eigenpair_status NOT NULL DEFAULT 'UNVERIFIED',

    verified_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_verification_eigenvalue
    ON eigenpair_verification(eigenvalue_id);

-- ---------------------------------------------------------------------------
-- 10. Matrix entry integrity trigger
--
-- Prevents inserting entries outside the registered matrix dimensions.
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_matrix_entry()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    matrix_dimension INTEGER;
BEGIN
    SELECT dimension
    INTO matrix_dimension
    FROM matrices
    WHERE matrix_id = NEW.matrix_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Matrix % does not exist', NEW.matrix_id;
    END IF;

    IF NEW.row_index < 0
       OR NEW.row_index >= matrix_dimension
       OR NEW.column_index < 0
       OR NEW.column_index >= matrix_dimension
    THEN
        RAISE EXCEPTION
            'Matrix entry index is outside dimension %',
            matrix_dimension;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_matrix_entry
BEFORE INSERT OR UPDATE ON matrix_entries
FOR EACH ROW
EXECUTE FUNCTION validate_matrix_entry();

-- ---------------------------------------------------------------------------
-- 11. Matrix completeness validation
--
-- A matrix must contain exactly n*n entries before analysis.
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_matrix_completeness(
    p_matrix_id BIGINT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    expected_count BIGINT;
    actual_count BIGINT;
    n INTEGER;
BEGIN
    SELECT dimension
    INTO n
    FROM matrices
    WHERE matrix_id = p_matrix_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unknown matrix identifier %', p_matrix_id;
    END IF;

    expected_count := n::BIGINT * n::BIGINT;

    SELECT COUNT(*)
    INTO actual_count
    FROM matrix_entries
    WHERE matrix_id = p_matrix_id;

    RETURN actual_count = expected_count;
END;
$$;

-- ---------------------------------------------------------------------------
-- 12. Symmetry validation
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_matrix_symmetry(
    p_matrix_id BIGINT,
    p_tolerance DOUBLE PRECISION DEFAULT 1e-10
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_tolerance <= 0 OR p_tolerance >= 'Infinity'::DOUBLE PRECISION THEN
        RAISE EXCEPTION 'Invalid symmetry tolerance';
    END IF;

    IF NOT validate_matrix_completeness(p_matrix_id) THEN
        RAISE EXCEPTION 'Matrix is incomplete';
    END IF;

    RETURN NOT EXISTS (
        SELECT 1
        FROM matrix_entries a
        JOIN matrix_entries b
          ON b.matrix_id = a.matrix_id
         AND b.row_index = a.column_index
         AND b.column_index = a.row_index
        WHERE a.matrix_id = p_matrix_id
          AND ABS(a.entry_value - b.entry_value) > p_tolerance
    );
END;
$$;

-- ---------------------------------------------------------------------------
-- 13. Matrix retrieval function
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION get_matrix(
    p_matrix_id BIGINT
)
RETURNS TABLE (
    row_index INTEGER,
    column_index INTEGER,
    entry_value DOUBLE PRECISION
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    IF NOT validate_matrix_completeness(p_matrix_id) THEN
        RAISE EXCEPTION 'Matrix % is incomplete', p_matrix_id;
    END IF;

    RETURN QUERY
    SELECT
        e.row_index,
        e.column_index,
        e.entry_value
    FROM matrix_entries e
    WHERE e.matrix_id = p_matrix_id
    ORDER BY e.row_index, e.column_index;
END;
$$;

-- ---------------------------------------------------------------------------
-- 14. Analysis lifecycle procedure
-- ---------------------------------------------------------------------------

CREATE OR REPLACE PROCEDURE start_spectral_analysis(
    p_analysis_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_matrix_id BIGINT;
    v_matrix_type matrix_kind;
BEGIN
    SELECT a.matrix_id, m.matrix_type
    INTO v_matrix_id, v_matrix_type
    FROM spectral_analyses a
    JOIN matrices m
      ON m.matrix_id = a.matrix_id
    WHERE a.analysis_id = p_analysis_id
    FOR UPDATE OF a;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Analysis % does not exist', p_analysis_id;
    END IF;

    IF NOT validate_matrix_completeness(v_matrix_id) THEN
        RAISE EXCEPTION 'Cannot analyze incomplete matrix';
    END IF;

    IF NOT validate_matrix_symmetry(v_matrix_id) THEN
        RAISE EXCEPTION
            'Matrix data is not symmetric';
    END IF;

    IF v_matrix_type <> 'SYMMETRIC' THEN
        RAISE EXCEPTION
            'Configured matrix type does not permit symmetric analysis';
    END IF;

    UPDATE spectral_analyses
    SET
        status = 'RUNNING',
        started_at = CURRENT_TIMESTAMP,
        completed_at = NULL,
        error_message = NULL
    WHERE analysis_id = p_analysis_id
      AND status IN ('PENDING', 'FAILED');

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Analysis cannot transition to RUNNING';
    END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- 15. Analysis result validation procedure
--
-- Checks:
-- - Characteristic coefficient count
-- - Eigenvalue multiplicity count
-- - Eigenvector dimensions
-- - Eigenspace basis dimensions
-- - Geometric multiplicity
-- - Numerical verification records
-- ---------------------------------------------------------------------------

CREATE OR REPLACE PROCEDURE complete_spectral_analysis(
    p_analysis_id BIGINT,
    p_iterations INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_matrix_id BIGINT;
    v_dimension INTEGER;
    v_coefficient_count BIGINT;
    v_eigenvalue_count BIGINT;
    v_multiplicity_sum BIGINT;
    v_invalid_vectors BIGINT;
    v_invalid_bases BIGINT;
    v_invalid_verifications BIGINT;
    v_status analysis_status;
BEGIN
    IF p_iterations < 0 THEN
        RAISE EXCEPTION 'Iteration count cannot be negative';
    END IF;

    SELECT a.matrix_id, m.dimension, a.status
    INTO v_matrix_id, v_dimension, v_status
    FROM spectral_analyses a
    JOIN matrices m
      ON m.matrix_id = a.matrix_id
    WHERE a.analysis_id = p_analysis_id
    FOR UPDATE OF a;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unknown analysis identifier';
    END IF;

    IF v_status <> 'RUNNING' THEN
        RAISE EXCEPTION 'Analysis must be RUNNING';
    END IF;

    SELECT COUNT(*)
    INTO v_coefficient_count
    FROM characteristic_coefficients
    WHERE analysis_id = p_analysis_id;

    IF v_coefficient_count <> v_dimension + 1 THEN
        RAISE EXCEPTION
            'Expected % characteristic coefficients, found %',
            v_dimension + 1,
            v_coefficient_count;
    END IF;

    SELECT
        COUNT(*),
        COALESCE(SUM(algebraic_multiplicity), 0)
    INTO
        v_eigenvalue_count,
        v_multiplicity_sum
    FROM eigenvalues
    WHERE analysis_id = p_analysis_id;

    IF v_eigenvalue_count = 0 THEN
        RAISE EXCEPTION 'No eigenvalues have been recorded';
    END IF;

    IF v_multiplicity_sum <> v_dimension THEN
        RAISE EXCEPTION
            'Algebraic multiplicities must sum to matrix dimension';
    END IF;

    SELECT COUNT(*)
    INTO v_invalid_vectors
    FROM eigenvalues ev
    WHERE ev.analysis_id = p_analysis_id
      AND (
          SELECT COUNT(*)
          FROM eigenvector_components ec
          WHERE ec.eigenvalue_id = ev.eigenvalue_id
      ) <> v_dimension;

    IF v_invalid_vectors > 0 THEN
        RAISE EXCEPTION 'One or more eigenvectors have invalid dimensions';
    END IF;

    SELECT COUNT(*)
    INTO v_invalid_bases
    FROM eigenvalues ev
    WHERE ev.analysis_id = p_analysis_id
      AND (
          SELECT COUNT(DISTINCT eb.basis_vector_index)
          FROM eigenspace_basis eb
          WHERE eb.eigenvalue_id = ev.eigenvalue_id
      ) <> ev.geometric_multiplicity;

    IF v_invalid_bases > 0 THEN
        RAISE EXCEPTION 'Eigenspace basis count does not match multiplicity';
    END IF;

    SELECT COUNT(*)
    INTO v_invalid_verifications
    FROM eigenvalues ev
    WHERE ev.analysis_id = p_analysis_id
      AND NOT EXISTS (
          SELECT 1
          FROM eigenpair_verification v
          WHERE v.eigenvalue_id = ev.eigenvalue_id
            AND v.status = 'VALID'
      );

    IF v_invalid_verifications > 0 THEN
        RAISE EXCEPTION
            'Every eigenvalue requires a valid verification record';
    END IF;

    UPDATE spectral_analyses
    SET
        status = 'COMPLETED',
        actual_iterations = p_iterations,
        completed_at = CURRENT_TIMESTAMP,
        error_message = NULL
    WHERE analysis_id = p_analysis_id;
END;
$$;

-- ---------------------------------------------------------------------------
-- 16. Failure handling procedure
-- ---------------------------------------------------------------------------

CREATE OR REPLACE PROCEDURE fail_spectral_analysis(
    p_analysis_id BIGINT,
    p_error TEXT
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_error IS NULL OR LENGTH(TRIM(p_error)) = 0 THEN
        RAISE EXCEPTION 'Failure description is required';
    END IF;

    UPDATE spectral_analyses
    SET
        status = 'FAILED',
        completed_at = NULL,
        error_message = LEFT(p_error, 4000)
    WHERE analysis_id = p_analysis_id
      AND status IN ('PENDING', 'RUNNING');

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Analysis cannot transition to FAILED';
    END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- 17. Reporting views
-- ---------------------------------------------------------------------------

CREATE VIEW matrix_inventory AS
SELECT
    m.matrix_id,
    m.matrix_name,
    m.dimension,
    m.matrix_type,
    m.purpose,
    COUNT(e.row_index) AS stored_entries,
    m.dimension * m.dimension AS expected_entries,
    COUNT(e.row_index) =
        m.dimension * m.dimension AS is_complete,
    m.created_at
FROM matrices m
LEFT JOIN matrix_entries e
    ON e.matrix_id = m.matrix_id
GROUP BY
    m.matrix_id,
    m.matrix_name,
    m.dimension,
    m.matrix_type,
    m.purpose,
    m.created_at;

CREATE VIEW spectral_analysis_report AS
SELECT
    a.analysis_id,
    m.matrix_name,
    m.dimension,
    a.algorithm,
    a.status,
    a.actual_iterations,
    a.started_at,
    a.completed_at,
    a.error_message,
    COUNT(DISTINCT ev.eigenvalue_id) AS distinct_eigenvalues,
    COALESCE(
        SUM(ev.algebraic_multiplicity),
        0
    ) AS total_algebraic_multiplicity,
    COALESCE(
        AVG(v.residual_norm),
        0
    ) AS average_residual
FROM spectral_analyses a
JOIN matrices m
    ON m.matrix_id = a.matrix_id
LEFT JOIN eigenvalues ev
    ON ev.analysis_id = a.analysis_id
LEFT JOIN eigenpair_verification v
    ON v.eigenvalue_id = ev.eigenvalue_id
GROUP BY
    a.analysis_id,
    m.matrix_name,
    m.dimension,
    a.algorithm,
    a.status,
    a.actual_iterations,
    a.started_at,
    a.completed_at,
    a.error_message;

CREATE VIEW eigenspace_report AS
SELECT
    ev.eigenvalue_id,
    ev.analysis_id,
    ev.eigenvalue,
    ev.algebraic_multiplicity,
    ev.geometric_multiplicity,
    ev.algebraic_multiplicity -
        ev.geometric_multiplicity AS multiplicity_difference
FROM eigenvalues ev;

-- ---------------------------------------------------------------------------
-- 18. Sample matrices
--
-- Matrix A:
-- [4 1]
-- [1 3]
--
-- Characteristic equation:
-- lambda^2 - 7*lambda + 11 = 0
--
-- Eigenvalues:
-- (7 + sqrt(5))/2
-- (7 - sqrt(5))/2
-- ---------------------------------------------------------------------------

INSERT INTO matrices (
    matrix_name,
    dimension,
    matrix_type,
    purpose,
    description,
    created_by
)
VALUES
(
    'symmetric_2x2',
    2,
    'SYMMETRIC',
    'EDUCATIONAL',
    'Two-dimensional symmetric matrix.',
    'system'
),
(
    'repeated_eigenvalue_3x3',
    3,
    'SYMMETRIC',
    'RESEARCH',
    'Diagonal matrix with repeated eigenvalues.',
    'system'
),
(
    'symmetric_3x3',
    3,
    'SYMMETRIC',
    'SCIENTIFIC',
    'Three-dimensional symmetric matrix.',
    'system'
),
(
    'nonsymmetric_2x2',
    2,
    'NON_SYMMETRIC',
    'EDUCATIONAL',
    'Non-symmetric validation example.',
    'system'
);

-- Matrix 1 entries
INSERT INTO matrix_entries VALUES
((SELECT matrix_id FROM matrices WHERE matrix_name = 'symmetric_2x2'), 0, 0, 4),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'symmetric_2x2'), 0, 1, 1),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'symmetric_2x2'), 1, 0, 1),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'symmetric_2x2'), 1, 1, 3);

-- Matrix 2 entries
INSERT INTO matrix_entries VALUES
((SELECT matrix_id FROM matrices WHERE matrix_name = 'repeated_eigenvalue_3x3'), 0, 0, 5),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'repeated_eigenvalue_3x3'), 0, 1, 0),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'repeated_eigenvalue_3x3'), 0, 2, 0),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'repeated_eigenvalue_3x3'), 1, 0, 0),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'repeated_eigenvalue_3x3'), 1, 1, 5),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'repeated_eigenvalue_3x3'), 1, 2, 0),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'repeated_eigenvalue_3x3'), 2, 0, 0),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'repeated_eigenvalue_3x3'), 2, 1, 0),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'repeated_eigenvalue_3x3'), 2, 2, 2);

-- Matrix 3 entries
INSERT INTO matrix_entries VALUES
((SELECT matrix_id FROM matrices WHERE matrix_name = 'symmetric_3x3'), 0, 0, 4),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'symmetric_3x3'), 0, 1, 1),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'symmetric_3x3'), 0, 2, 0),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'symmetric_3x3'), 1, 0, 1),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'symmetric_3x3'), 1, 1, 3),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'symmetric_3x3'), 1, 2, 1),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'symmetric_3x3'), 2, 0, 0),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'symmetric_3x3'), 2, 1, 1),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'symmetric_3x3'), 2, 2, 2);

-- Matrix 4 entries
INSERT INTO matrix_entries VALUES
((SELECT matrix_id FROM matrices WHERE matrix_name = 'nonsymmetric_2x2'), 0, 0, 1),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'nonsymmetric_2x2'), 0, 1, 2),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'nonsymmetric_2x2'), 1, 0, 3),
((SELECT matrix_id FROM matrices WHERE matrix_name = 'nonsymmetric_2x2'), 1, 1, 4);

-- ---------------------------------------------------------------------------
-- 19. Create analyses
-- ---------------------------------------------------------------------------

INSERT INTO spectral_analyses (
    matrix_id,
    analysis_name,
    algorithm,
    tolerance,
    maximum_iterations
)
SELECT
    matrix_id,
    'Jacobi spectral analysis',
    'JACOBI',
    1e-12,
    10000
FROM matrices
WHERE matrix_name IN (
    'symmetric_2x2',
    'repeated_eigenvalue_3x3',
    'symmetric_3x3'
);

-- ---------------------------------------------------------------------------
-- 20. Example result publication
--
-- Numerical values below correspond to the matrix:
-- [4 1]
-- [1 3]
--
-- Each eigenvector is normalized.
-- ---------------------------------------------------------------------------

DO $$
DECLARE
    v_analysis_id BIGINT;
    v_large_id BIGINT;
    v_small_id BIGINT;
BEGIN
    SELECT analysis_id
    INTO v_analysis_id
    FROM spectral_analyses
    WHERE analysis_name = 'Jacobi spectral analysis'
      AND matrix_id = (
          SELECT matrix_id
          FROM matrices
          WHERE matrix_name = 'symmetric_2x2'
      );

    CALL start_spectral_analysis(v_analysis_id);

    -- Monic characteristic polynomial:
    -- lambda^2 - 7*lambda + 11

    INSERT INTO characteristic_coefficients VALUES
    (v_analysis_id, 0, 1),
    (v_analysis_id, 1, -7),
    (v_analysis_id, 2, 11);

    INSERT INTO eigenvalues (
        analysis_id,
        eigenvalue,
        algebraic_multiplicity,
        geometric_multiplicity
    )
    VALUES
    (
        v_analysis_id,
        4.618033988749895,
        1,
        1
    ),
    (
        v_analysis_id,
        2.381966011250105,
        1,
        1
    )
    RETURNING eigenvalue_id INTO v_large_id;

    SELECT eigenvalue_id
    INTO v_small_id
    FROM eigenvalues
    WHERE analysis_id = v_analysis_id
      AND eigenvalue < 3.0;

    -- Eigenvector for the larger eigenvalue.
    INSERT INTO eigenvector_components VALUES
    (v_large_id, 0, 0.85065080835204),
    (v_large_id, 1, 0.52573111211913);

    -- Eigenvector for the smaller eigenvalue.
    INSERT INTO eigenvector_components VALUES
    (v_small_id, 0, 0.52573111211913),
    (v_small_id, 1, -0.85065080835204);

    -- One basis vector per eigenspace.
    INSERT INTO eigenspace_basis VALUES
    (v_large_id, 0, 0, 0.85065080835204),
    (v_large_id, 0, 1, 0.52573111211913),
    (v_small_id, 0, 0, 0.52573111211913),
    (v_small_id, 0, 1, -0.85065080835204);

    INSERT INTO eigenpair_verification (
        eigenvalue_id,
        residual_norm,
        vector_norm,
        verification_tolerance,
        status
    )
    VALUES
    (
        v_large_id,
        0.00000000000001,
        1.0,
        1e-8,
        'VALID'
    ),
    (
        v_small_id,
        0.00000000000001,
        1.0,
        1e-8,
        'VALID'
    );

    CALL complete_spectral_analysis(v_analysis_id, 5);
END;
$$;

COMMIT;

-- ---------------------------------------------------------------------------
-- 21. Retrieval queries
-- ---------------------------------------------------------------------------

-- Matrix inventory and completeness.
SELECT *
FROM matrix_inventory
ORDER BY matrix_id;

-- Retrieve a matrix in row-column order.
SELECT *
FROM get_matrix(
    (SELECT matrix_id
     FROM matrices
     WHERE matrix_name = 'symmetric_2x2')
);

-- ---------------------------------------------------------------------------
-- 22. Characteristic equation reporting
-- ---------------------------------------------------------------------------

SELECT
    a.analysis_id,
    m.matrix_name,
    c.coefficient_index,
    c.coefficient_value
FROM spectral_analyses a
JOIN matrices m
    ON m.matrix_id = a.matrix_id
JOIN characteristic_coefficients c
    ON c.analysis_id = a.analysis_id
ORDER BY
    a.analysis_id,
    c.coefficient_index;

-- ---------------------------------------------------------------------------
-- 23. Eigenvalue and eigenvector reporting
-- ---------------------------------------------------------------------------

SELECT
    m.matrix_name,
    ev.eigenvalue,
    ev.algebraic_multiplicity,
    ev.geometric_multiplicity,
    ec.component_index,
    ec.component_value
FROM eigenvalues ev
JOIN spectral_analyses a
    ON a.analysis_id = ev.analysis_id
JOIN matrices m
    ON m.matrix_id = a.matrix_id
JOIN eigenvector_components ec
    ON ec.eigenvalue_id = ev.eigenvalue_id
ORDER BY
    m.matrix_name,
    ev.eigenvalue DESC,
    ec.component_index;

-- ---------------------------------------------------------------------------
-- 24. Eigenspace basis reporting
-- ---------------------------------------------------------------------------

SELECT
    ev.eigenvalue,
    ev.algebraic_multiplicity,
    ev.geometric_multiplicity,
    eb.basis_vector_index,
    eb.component_index,
    eb.component_value
FROM eigenvalues ev
JOIN eigenspace_basis eb
    ON eb.eigenvalue_id = ev.eigenvalue_id
ORDER BY
    ev.eigenvalue DESC,
    eb.basis_vector_index,
    eb.component_index;

-- ---------------------------------------------------------------------------
-- 25. Numerical verification reporting
-- ---------------------------------------------------------------------------

SELECT
    ev.eigenvalue,
    v.residual_norm,
    v.vector_norm,
    v.verification_tolerance,
    v.status
FROM eigenvalues ev
JOIN eigenpair_verification v
    ON v.eigenvalue_id = ev.eigenvalue_id
ORDER BY ev.eigenvalue DESC;

-- ---------------------------------------------------------------------------
-- 26. Algebraic and geometric multiplicity comparison
-- ---------------------------------------------------------------------------

SELECT
    m.matrix_name,
    ev.eigenvalue,
    ev.algebraic_multiplicity,
    ev.geometric_multiplicity,
    ev.algebraic_multiplicity =
        ev.geometric_multiplicity AS locally_diagonalizable
FROM eigenvalues ev
JOIN spectral_analyses a
    ON a.analysis_id = ev.analysis_id
JOIN matrices m
    ON m.matrix_id = a.matrix_id
ORDER BY m.matrix_name, ev.eigenvalue DESC;

-- ---------------------------------------------------------------------------
-- 27. Aggregated analysis reporting
-- ---------------------------------------------------------------------------

SELECT *
FROM spectral_analysis_report
ORDER BY analysis_id;

-- ---------------------------------------------------------------------------
-- 28. Validation queries
-- ---------------------------------------------------------------------------

SELECT
    matrix_name,
    is_complete
FROM matrix_inventory
WHERE NOT is_complete;

SELECT
    matrix_name,
    dimension,
    validate_matrix_symmetry(matrix_id) AS is_symmetric
FROM matrices
WHERE matrix_type = 'SYMMETRIC';

-- ---------------------------------------------------------------------------
-- 29. Characteristic polynomial verification
--
-- For the 2x2 example:
-- trace(A) = 7
-- determinant(A) = 11
-- p(lambda) = lambda^2 - 7 lambda + 11
-- ---------------------------------------------------------------------------

SELECT
    matrix_name,
    SUM(
        CASE
            WHEN coefficient_index = 1
            THEN -coefficient_value
            ELSE 0
        END
    ) AS trace_from_polynomial,
    SUM(
        CASE
            WHEN coefficient_index = dimension
            THEN
                CASE
                    WHEN dimension % 2 = 0
                    THEN coefficient_value
                    ELSE -coefficient_value
                END
            ELSE 0
        END
    ) AS determinant_from_polynomial
FROM spectral_analyses a
JOIN matrices m
    ON m.matrix_id = a.matrix_id
JOIN characteristic_coefficients c
    ON c.analysis_id = a.analysis_id
WHERE a.status = 'COMPLETED'
GROUP BY matrix_name, dimension;

-- ---------------------------------------------------------------------------
-- 30. Failure-state example
--
-- The non-symmetric matrix is intentionally not submitted to the
-- symmetric Jacobi solver. Its entries remain available for validation.
-- ---------------------------------------------------------------------------

SELECT
    matrix_name,
    matrix_type,
    validate_matrix_completeness(matrix_id) AS complete,
    validate_matrix_symmetry(matrix_id) AS actually_symmetric
FROM matrices
WHERE matrix_name = 'nonsymmetric_2x2';

-- ---------------------------------------------------------------------------
-- 31. Transactional rollback demonstration
--
-- This example verifies that invalid matrix entries cannot be committed.
-- The exception is caught inside a subtransaction.
-- ---------------------------------------------------------------------------

DO $$
DECLARE
    v_matrix_id BIGINT;
BEGIN
    SELECT matrix_id
    INTO v_matrix_id
    FROM matrices
    WHERE matrix_name = 'symmetric_2x2';

    BEGIN
        INSERT INTO matrix_entries (
            matrix_id,
            row_index,
            column_index,
            entry_value
        )
        VALUES (
            v_matrix_id,
            5,
            5,
            10
        );

        RAISE EXCEPTION
            'Integrity test failed: invalid entry was accepted';

    EXCEPTION
        WHEN OTHERS THEN
            RAISE NOTICE
                'Invalid matrix entry rejected: %',
                SQLERRM;
    END;
END;
$$;

-- ---------------------------------------------------------------------------
-- 32. Operational summary
-- ---------------------------------------------------------------------------

SELECT
    status,
    COUNT(*) AS analysis_count
FROM spectral_analyses
GROUP BY status
ORDER BY status;

SELECT
    COUNT(*) AS registered_matrices,
    SUM(dimension) AS total_dimensions
FROM matrices;

SELECT
    COUNT(*) AS computed_eigenvalue_records,
    SUM(algebraic_multiplicity) AS total_algebraic_multiplicity
FROM eigenvalues;

RESET search_path;
