-- ============================================================
-- SINGULAR VALUE DECOMPOSITION
-- Low-rank approximation and dimensionality reduction
-- PostgreSQL 14+
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS svd_lab;

SET search_path TO svd_lab, public;

-- ------------------------------------------------------------
-- 1. Domain types
-- ------------------------------------------------------------

CREATE TYPE dataset_status AS ENUM (
    'CREATED',
    'VALIDATED',
    'PROCESSING',
    'COMPLETED',
    'FAILED'
);

CREATE TYPE decomposition_method AS ENUM (
    'FULL_SVD',
    'TRUNCATED_SVD'
);

CREATE TYPE component_status AS ENUM (
    'ACTIVE',
    'DISCARDED'
);

-- ------------------------------------------------------------
-- 2. Dataset registry
-- ------------------------------------------------------------

CREATE TABLE datasets (
    dataset_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    dataset_name VARCHAR(150) NOT NULL UNIQUE,
    owner_name VARCHAR(120) NOT NULL,
    classification VARCHAR(30) NOT NULL
        CHECK (classification IN (
            'PUBLIC',
            'INTERNAL',
            'CONFIDENTIAL',
            'RESTRICTED'
        )),
    row_count INTEGER NOT NULL CHECK (row_count > 0),
    column_count INTEGER NOT NULL CHECK (column_count > 0),
    status dataset_status NOT NULL DEFAULT 'CREATED',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ------------------------------------------------------------
-- 3. Numeric matrix entries
-- Sparse storage avoids storing zero-valued cells.
-- Missing coordinates represent mathematical zero.
-- ------------------------------------------------------------

CREATE TABLE matrix_entries (
    dataset_id BIGINT NOT NULL
        REFERENCES datasets(dataset_id) ON DELETE CASCADE,
    row_index INTEGER NOT NULL CHECK (row_index >= 0),
    column_index INTEGER NOT NULL CHECK (column_index >= 0),
    matrix_value DOUBLE PRECISION NOT NULL
        CHECK (
            matrix_value <> 'NaN'::DOUBLE PRECISION
            AND matrix_value <> 'Infinity'::DOUBLE PRECISION
            AND matrix_value <> '-Infinity'::DOUBLE PRECISION
        ),
    PRIMARY KEY (dataset_id, row_index, column_index)
);

CREATE INDEX idx_matrix_entries_column
    ON matrix_entries(dataset_id, column_index, row_index);

-- ------------------------------------------------------------
-- 4. Decomposition execution records
-- ------------------------------------------------------------

CREATE TABLE decomposition_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    dataset_id BIGINT NOT NULL
        REFERENCES datasets(dataset_id),
    method decomposition_method NOT NULL,
    status dataset_status NOT NULL DEFAULT 'CREATED',
    relative_tolerance DOUBLE PRECISION NOT NULL
        CHECK (
            relative_tolerance > 0
            AND relative_tolerance < 1
            AND relative_tolerance <> 'Infinity'::DOUBLE PRECISION
        ),
    requested_rank INTEGER CHECK (requested_rank >= 0),
    numerical_rank INTEGER CHECK (numerical_rank >= 0),
    selected_rank INTEGER CHECK (selected_rank >= 0),
    explained_variance_target DOUBLE PRECISION NOT NULL
        CHECK (
            explained_variance_target > 0
            AND explained_variance_target <= 1
        ),
    reconstruction_error DOUBLE PRECISION
        CHECK (reconstruction_error >= 0),
    started_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ
);

CREATE INDEX idx_runs_dataset_status
    ON decomposition_runs(dataset_id, status);

-- ------------------------------------------------------------
-- 5. Singular values
-- ------------------------------------------------------------

CREATE TABLE singular_values (
    run_id BIGINT NOT NULL
        REFERENCES decomposition_runs(run_id) ON DELETE CASCADE,
    component_index INTEGER NOT NULL CHECK (component_index > 0),
    singular_value DOUBLE PRECISION NOT NULL
        CHECK (
            singular_value >= 0
            AND singular_value <> 'NaN'::DOUBLE PRECISION
            AND singular_value <> 'Infinity'::DOUBLE PRECISION
        ),
    explained_variance DOUBLE PRECISION NOT NULL
        CHECK (explained_variance >= 0 AND explained_variance <= 1),
    cumulative_variance DOUBLE PRECISION NOT NULL
        CHECK (cumulative_variance >= 0 AND cumulative_variance <= 1),
    status component_status NOT NULL DEFAULT 'ACTIVE',
    PRIMARY KEY (run_id, component_index)
);

-- ------------------------------------------------------------
-- 6. Left and right singular vectors
-- ------------------------------------------------------------

CREATE TABLE left_singular_vectors (
    run_id BIGINT NOT NULL,
    component_index INTEGER NOT NULL,
    row_index INTEGER NOT NULL CHECK (row_index >= 0),
    vector_value DOUBLE PRECISION NOT NULL,
    PRIMARY KEY (run_id, component_index, row_index),
    FOREIGN KEY (run_id, component_index)
        REFERENCES singular_values(run_id, component_index)
        ON DELETE CASCADE
);

CREATE TABLE right_singular_vectors (
    run_id BIGINT NOT NULL,
    component_index INTEGER NOT NULL,
    column_index INTEGER NOT NULL CHECK (column_index >= 0),
    vector_value DOUBLE PRECISION NOT NULL,
    PRIMARY KEY (run_id, component_index, column_index),
    FOREIGN KEY (run_id, component_index)
        REFERENCES singular_values(run_id, component_index)
        ON DELETE CASCADE
);

-- ------------------------------------------------------------
-- 7. Reconstructed matrix
-- ------------------------------------------------------------

CREATE TABLE reconstructed_entries (
    run_id BIGINT NOT NULL
        REFERENCES decomposition_runs(run_id) ON DELETE CASCADE,
    row_index INTEGER NOT NULL CHECK (row_index >= 0),
    column_index INTEGER NOT NULL CHECK (column_index >= 0),
    reconstructed_value DOUBLE PRECISION NOT NULL,
    PRIMARY KEY (run_id, row_index, column_index)
);

-- ------------------------------------------------------------
-- 8. Processing policies
-- ------------------------------------------------------------

CREATE TABLE decomposition_policies (
    policy_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    policy_name VARCHAR(120) NOT NULL UNIQUE,
    minimum_explained_variance DOUBLE PRECISION NOT NULL
        CHECK (
            minimum_explained_variance > 0
            AND minimum_explained_variance <= 1
        ),
    maximum_components INTEGER NOT NULL
        CHECK (maximum_components > 0),
    maximum_reconstruction_error DOUBLE PRECISION
        CHECK (maximum_reconstruction_error >= 0),
    require_complete_reconstruction BOOLEAN NOT NULL DEFAULT FALSE,
    active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE policy_assignments (
    dataset_id BIGINT NOT NULL
        REFERENCES datasets(dataset_id) ON DELETE CASCADE,
    policy_id BIGINT NOT NULL
        REFERENCES decomposition_policies(policy_id),
    assigned_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (dataset_id, policy_id)
);

-- ------------------------------------------------------------
-- 9. Processing audit log
-- ------------------------------------------------------------

CREATE TABLE processing_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id BIGINT REFERENCES decomposition_runs(run_id),
    event_name VARCHAR(100) NOT NULL,
    event_details JSONB NOT NULL DEFAULT '{}'::JSONB,
    event_time TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_audit_run_time
    ON processing_audit(run_id, event_time DESC);

-- ------------------------------------------------------------
-- 10. Matrix integrity trigger
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_matrix_entry()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    expected_rows INTEGER;
    expected_columns INTEGER;
BEGIN
    SELECT row_count, column_count
    INTO expected_rows, expected_columns
    FROM datasets
    WHERE dataset_id = NEW.dataset_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Dataset does not exist.';
    END IF;

    IF NEW.row_index >= expected_rows
       OR NEW.column_index >= expected_columns THEN
        RAISE EXCEPTION
            'Matrix coordinate (%) is outside dimensions (% x %).',
            ROW(NEW.row_index, NEW.column_index),
            expected_rows,
            expected_columns;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_matrix_entry
BEFORE INSERT OR UPDATE ON matrix_entries
FOR EACH ROW
EXECUTE FUNCTION validate_matrix_entry();

-- ------------------------------------------------------------
-- 11. Dataset validation function
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_dataset(
    p_dataset_id BIGINT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    expected_rows INTEGER;
    expected_columns INTEGER;
    actual_entries BIGINT;
BEGIN
    SELECT row_count, column_count
    INTO expected_rows, expected_columns
    FROM datasets
    WHERE dataset_id = p_dataset_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Dataset % does not exist.', p_dataset_id;
    END IF;

    SELECT COUNT(*)
    INTO actual_entries
    FROM matrix_entries
    WHERE dataset_id = p_dataset_id;

    -- Sparse matrices may omit zero cells.
    -- Validate coordinates separately and permit omitted zeros.
    IF EXISTS (
        SELECT 1
        FROM matrix_entries
        WHERE dataset_id = p_dataset_id
          AND (
              row_index >= expected_rows
              OR column_index >= expected_columns
          )
    ) THEN
        RAISE EXCEPTION 'Invalid matrix coordinates.';
    END IF;

    IF actual_entries = 0 THEN
        RAISE EXCEPTION 'Dataset contains no stored numeric entries.';
    END IF;

    UPDATE datasets
    SET status = 'VALIDATED'
    WHERE dataset_id = p_dataset_id;

    RETURN TRUE;
END;
$$;

-- ------------------------------------------------------------
-- 12. Matrix retrieval function
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION get_matrix(
    p_dataset_id BIGINT
)
RETURNS TABLE (
    row_index INTEGER,
    column_index INTEGER,
    matrix_value DOUBLE PRECISION
)
LANGUAGE sql
STABLE
AS $$
    SELECT e.row_index, e.column_index, e.matrix_value
    FROM matrix_entries e
    WHERE e.dataset_id = p_dataset_id
    ORDER BY e.row_index, e.column_index;
$$;

-- ------------------------------------------------------------
-- 13. Reconstruction evaluation
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION evaluate_reconstruction(
    p_run_id BIGINT
)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
AS $$
DECLARE
    source_dataset BIGINT;
    error_value DOUBLE PRECISION;
    rows_count INTEGER;
    columns_count INTEGER;
BEGIN
    SELECT dataset_id INTO source_dataset
    FROM decomposition_runs
    WHERE run_id = p_run_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unknown decomposition run.';
    END IF;

    SELECT row_count, column_count
    INTO rows_count, columns_count
    FROM datasets
    WHERE dataset_id = source_dataset;

    SELECT SQRT(
        COALESCE(
            SUM(
                POWER(
                    COALESCE(original.matrix_value, 0)
                    - COALESCE(reconstructed.reconstructed_value, 0),
                    2
                )
            ),
            0
        )
    )
    INTO error_value
    FROM generate_series(0, rows_count - 1) AS r(i)
    CROSS JOIN generate_series(0, columns_count - 1) AS c(j)
    LEFT JOIN matrix_entries original
        ON original.dataset_id = source_dataset
       AND original.row_index = r.i
       AND original.column_index = c.j
    LEFT JOIN reconstructed_entries reconstructed
        ON reconstructed.run_id = p_run_id
       AND reconstructed.row_index = r.i
       AND reconstructed.column_index = c.j;

    RETURN error_value;
END;
$$;

-- ------------------------------------------------------------
-- 14. Explained variance reporting
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW component_variance_report AS
SELECT
    sv.run_id,
    sv.component_index,
    sv.singular_value,
    sv.explained_variance,
    sv.cumulative_variance,
    sv.status
FROM singular_values sv;

-- ------------------------------------------------------------
-- 15. Run eligibility view
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW run_eligibility AS
SELECT
    r.run_id,
    r.dataset_id,
    r.status,
    r.numerical_rank,
    r.selected_rank,
    r.reconstruction_error,
    p.policy_name,
    CASE
        WHEN r.status <> 'COMPLETED'
            THEN FALSE
        WHEN r.selected_rank IS NULL
            THEN FALSE
        WHEN r.selected_rank > p.maximum_components
            THEN FALSE
        WHEN p.require_complete_reconstruction
             AND r.selected_rank <> r.numerical_rank
            THEN FALSE
        WHEN p.maximum_reconstruction_error IS NOT NULL
             AND (
                 r.reconstruction_error IS NULL
                 OR r.reconstruction_error >
                    p.maximum_reconstruction_error
             )
            THEN FALSE
        ELSE TRUE
    END AS eligible
FROM decomposition_runs r
JOIN policy_assignments pa
    ON pa.dataset_id = r.dataset_id
JOIN decomposition_policies p
    ON p.policy_id = pa.policy_id
WHERE p.active = TRUE;

-- ------------------------------------------------------------
-- 16. Processing procedure
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE register_decomposition(
    p_dataset_id BIGINT,
    p_method decomposition_method,
    p_tolerance DOUBLE PRECISION,
    p_requested_rank INTEGER,
    p_variance_target DOUBLE PRECISION
)
LANGUAGE plpgsql
AS $$
DECLARE
    new_run_id BIGINT;
BEGIN
    IF p_tolerance <= 0 OR p_tolerance >= 1
       OR p_tolerance = 'Infinity'::DOUBLE PRECISION THEN
        RAISE EXCEPTION 'Invalid numerical tolerance.';
    END IF;

    IF p_requested_rank < 0 THEN
        RAISE EXCEPTION 'Requested rank cannot be negative.';
    END IF;

    IF p_variance_target <= 0 OR p_variance_target > 1 THEN
        RAISE EXCEPTION 'Invalid explained variance target.';
    END IF;

    PERFORM validate_dataset(p_dataset_id);

    INSERT INTO decomposition_runs (
        dataset_id,
        method,
        status,
        relative_tolerance,
        requested_rank,
        explained_variance_target
    )
    VALUES (
        p_dataset_id,
        p_method,
        'PROCESSING',
        p_tolerance,
        p_requested_rank,
        p_variance_target
    )
    RETURNING run_id INTO new_run_id;

    INSERT INTO processing_audit (
        run_id,
        event_name,
        event_details
    )
    VALUES (
        new_run_id,
        'DECOMPOSITION_REGISTERED',
        jsonb_build_object(
            'method', p_method,
            'tolerance', p_tolerance,
            'requested_rank', p_requested_rank,
            'variance_target', p_variance_target
        )
    );

    -- Numerical factorization is performed by an external
    -- numerical engine. PostgreSQL stores and evaluates its results.
    RAISE NOTICE 'Decomposition run % registered.', new_run_id;
END;
$$;

-- ------------------------------------------------------------
-- 17. Sample dataset
-- ------------------------------------------------------------

INSERT INTO datasets (
    dataset_name,
    owner_name,
    classification,
    row_count,
    column_count
)
VALUES
(
    'Operational Measurements',
    'Research Department',
    'INTERNAL',
    4,
    3
),
(
    'Rank Deficient Example',
    'Research Department',
    'PUBLIC',
    2,
    2
),
(
    'Zero Matrix Example',
    'Research Department',
    'INTERNAL',
    2,
    2
);

-- Operational matrix:
--
-- 4 0 0
-- 0 3 0
-- 0 0 1
-- 4 0 0

INSERT INTO matrix_entries (
    dataset_id,
    row_index,
    column_index,
    matrix_value
)
SELECT
    d.dataset_id,
    v.row_index,
    v.column_index,
    v.matrix_value
FROM datasets d
CROSS JOIN (
    VALUES
        (0, 0, 4.0),
        (1, 1, 3.0),
        (2, 2, 1.0),
        (3, 0, 4.0)
) AS v(row_index, column_index, matrix_value)
WHERE d.dataset_name = 'Operational Measurements';

-- Rank-one matrix:
--
-- 1 2
-- 2 4

INSERT INTO matrix_entries (
    dataset_id,
    row_index,
    column_index,
    matrix_value
)
SELECT
    d.dataset_id,
    v.row_index,
    v.column_index,
    v.matrix_value
FROM datasets d
CROSS JOIN (
    VALUES
        (0, 0, 1.0),
        (0, 1, 2.0),
        (1, 0, 2.0),
        (1, 1, 4.0)
) AS v(row_index, column_index, matrix_value)
WHERE d.dataset_name = 'Rank Deficient Example';

-- ------------------------------------------------------------
-- 18. Policies and assignments
-- ------------------------------------------------------------

INSERT INTO decomposition_policies (
    policy_name,
    minimum_explained_variance,
    maximum_components,
    maximum_reconstruction_error,
    require_complete_reconstruction
)
VALUES
(
    'Research 95 Percent Policy',
    0.95,
    3,
    2.0,
    FALSE
),
(
    'Strict Reconstruction Policy',
    0.99,
    2,
    0.01,
    TRUE
);

INSERT INTO policy_assignments (dataset_id, policy_id)
SELECT d.dataset_id, p.policy_id
FROM datasets d
CROSS JOIN decomposition_policies p
WHERE d.dataset_name = 'Operational Measurements'
  AND p.policy_name = 'Research 95 Percent Policy';

-- ------------------------------------------------------------
-- 19. Sample decomposition runs
-- ------------------------------------------------------------

INSERT INTO decomposition_runs (
    dataset_id,
    method,
    status,
    relative_tolerance,
    requested_rank,
    numerical_rank,
    selected_rank,
    explained_variance_target,
    reconstruction_error,
    completed_at
)
SELECT
    dataset_id,
    'TRUNCATED_SVD',
    'COMPLETED',
    1e-10,
    2,
    3,
    2,
    0.95,
    1.0,
    CURRENT_TIMESTAMP
FROM datasets
WHERE dataset_name = 'Operational Measurements';

INSERT INTO decomposition_runs (
    dataset_id,
    method,
    status,
    relative_tolerance,
    requested_rank,
    numerical_rank,
    selected_rank,
    explained_variance_target
)
SELECT
    dataset_id,
    'FULL_SVD',
    'FAILED',
    1e-10,
    2,
    NULL,
    NULL,
    0.95
FROM datasets
WHERE dataset_name = 'Rank Deficient Example';

-- ------------------------------------------------------------
-- 20. Sample singular values for the first run
-- ------------------------------------------------------------

INSERT INTO singular_values (
    run_id,
    component_index,
    singular_value,
    explained_variance,
    cumulative_variance
)
SELECT
    r.run_id,
    v.component_index,
    v.singular_value,
    v.explained_variance,
    v.cumulative_variance
FROM decomposition_runs r
CROSS JOIN (
    VALUES
        (1, 5.6568542495, 0.7619047619, 0.7619047619),
        (2, 3.0, 0.2142857143, 0.9761904762),
        (3, 1.0, 0.0238095238, 1.0)
) AS v(
    component_index,
    singular_value,
    explained_variance,
    cumulative_variance
)
JOIN datasets d ON d.dataset_id = r.dataset_id
WHERE d.dataset_name = 'Operational Measurements'
  AND r.status = 'COMPLETED';

-- ------------------------------------------------------------
-- 21. Sample left singular vectors
-- ------------------------------------------------------------

INSERT INTO left_singular_vectors (
    run_id,
    component_index,
    row_index,
    vector_value
)
SELECT
    sv.run_id,
    sv.component_index,
    v.row_index,
    v.vector_value
FROM singular_values sv
CROSS JOIN (
    VALUES
        (1, 0, 0.7071067812),
        (1, 1, 0.0),
        (1, 2, 0.0),
        (1, 3, 0.7071067812),
        (2, 0, 0.0),
        (2, 1, 1.0),
        (2, 2, 0.0),
        (2, 3, 0.0),
        (3, 0, 0.0),
        (3, 1, 0.0),
        (3, 2, 1.0),
        (3, 3, 0.0)
) AS v(component_index, row_index, vector_value)
WHERE sv.component_index = v.component_index
  AND sv.run_id IN (
      SELECT run_id
      FROM decomposition_runs
      WHERE status = 'COMPLETED'
  );

-- ------------------------------------------------------------
-- 22. Sample right singular vectors
-- ------------------------------------------------------------

INSERT INTO right_singular_vectors (
    run_id,
    component_index,
    column_index,
    vector_value
)
SELECT
    sv.run_id,
    sv.component_index,
    v.column_index,
    v.vector_value
FROM singular_values sv
CROSS JOIN (
    VALUES
        (1, 0, 0.7071067812),
        (1, 1, 0.0),
        (1, 2, 0.0),
        (2, 0, 0.0),
        (2, 1, 1.0),
        (2, 2, 0.0),
        (3, 0, 0.0),
        (3, 1, 0.0),
        (3, 2, 1.0)
) AS v(component_index, column_index, vector_value)
WHERE sv.component_index = v.component_index
  AND sv.run_id IN (
      SELECT run_id
      FROM decomposition_runs
      WHERE status = 'COMPLETED'
  );

-- ------------------------------------------------------------
-- 23. Sample reconstructed matrix
-- ------------------------------------------------------------

INSERT INTO reconstructed_entries (
    run_id,
    row_index,
    column_index,
    reconstructed_value
)
SELECT
    r.run_id,
    v.row_index,
    v.column_index,
    v.reconstructed_value
FROM decomposition_runs r
CROSS JOIN (
    VALUES
        (0, 0, 4.0),
        (0, 1, 0.0),
        (0, 2, 0.0),
        (1, 0, 0.0),
        (1, 1, 3.0),
        (1, 2, 0.0),
        (2, 0, 0.0),
        (2, 1, 0.0),
        (2, 2, 0.0),
        (3, 0, 4.0),
        (3, 1, 0.0),
        (3, 2, 0.0)
) AS v(row_index, column_index, reconstructed_value)
WHERE r.status = 'COMPLETED';

INSERT INTO processing_audit (
    run_id,
    event_name,
    event_details
)
SELECT
    run_id,
    'SAMPLE_RUN_COMPLETED',
    jsonb_build_object(
        'numerical_rank', numerical_rank,
        'selected_rank', selected_rank
    )
FROM decomposition_runs
WHERE status = 'COMPLETED';

COMMIT;

-- ============================================================
-- 24. RETRIEVAL QUERIES
-- ============================================================

-- Dataset inventory.
SELECT
    dataset_id,
    dataset_name,
    row_count,
    column_count,
    status
FROM datasets
ORDER BY dataset_id;

-- Retrieve nonzero matrix entries.
SELECT *
FROM get_matrix(1);

-- Retrieve singular values.
SELECT
    run_id,
    component_index,
    singular_value,
    explained_variance,
    cumulative_variance
FROM component_variance_report
ORDER BY run_id, component_index;

-- ============================================================
-- 25. VALIDATION QUERIES
-- ============================================================

-- Validate stored matrix coordinates.
SELECT
    d.dataset_name,
    COUNT(e.*) AS stored_entries,
    COUNT(*) FILTER (
        WHERE e.matrix_value IS NULL
    ) AS invalid_entries
FROM datasets d
LEFT JOIN matrix_entries e
    ON e.dataset_id = d.dataset_id
GROUP BY d.dataset_id, d.dataset_name;

-- Check vector dimensions.
SELECT
    s.run_id,
    s.component_index,
    COUNT(DISTINCT l.row_index) AS left_vector_entries,
    COUNT(DISTINCT v.column_index) AS right_vector_entries
FROM singular_values s
LEFT JOIN left_singular_vectors l
    ON l.run_id = s.run_id
   AND l.component_index = s.component_index
LEFT JOIN right_singular_vectors v
    ON v.run_id = s.run_id
   AND v.component_index = s.component_index
GROUP BY s.run_id, s.component_index;

-- ============================================================
-- 26. AGGREGATION AND DIMENSIONALITY REPORTING
-- ============================================================

SELECT
    run_id,
    MAX(cumulative_variance) AS total_explained_variance,
    COUNT(*) AS retained_components,
    MAX(component_index) AS final_component
FROM singular_values
GROUP BY run_id;

-- ============================================================
-- 27. CTE-BASED COMPONENT SELECTION
-- ============================================================

WITH ranked_components AS (
    SELECT
        run_id,
        component_index,
        singular_value,
        cumulative_variance,
        ROW_NUMBER() OVER (
            PARTITION BY run_id
            ORDER BY component_index
        ) AS component_order
    FROM singular_values
),
selection AS (
    SELECT
        run_id,
        MIN(component_order) AS required_components
    FROM ranked_components
    WHERE cumulative_variance >= 0.95
    GROUP BY run_id
)
SELECT
    r.run_id,
    r.dataset_id,
    s.required_components
FROM decomposition_runs r
LEFT JOIN selection s
    ON s.run_id = r.run_id;

-- ============================================================
-- 28. RECONSTRUCTION ERROR EVALUATION
-- ============================================================

SELECT
    r.run_id,
    d.dataset_name,
    evaluate_reconstruction(r.run_id) AS calculated_error
FROM decomposition_runs r
JOIN datasets d
    ON d.dataset_id = r.dataset_id
WHERE r.status = 'COMPLETED';

-- ============================================================
-- 29. GOVERNANCE AND POLICY EVALUATION
-- ============================================================

SELECT
    dataset_id,
    run_id,
    numerical_rank,
    selected_rank,
    reconstruction_error,
    policy_name,
    eligible
FROM run_eligibility
ORDER BY run_id;

-- ============================================================
-- 30. AUDIT REPORT
-- ============================================================

SELECT
    audit_id,
    run_id,
    event_name,
    event_details,
    event_time
FROM processing_audit
ORDER BY event_time DESC;

-- ============================================================
-- IMPLEMENTATION BOUNDARY
--
-- PostgreSQL manages matrix metadata, sparse entries,
-- decomposition results, policies, audit records and reports.
--
-- The Jacobi or other numerical factorization must be performed
-- by an application-level numerical engine.
--
-- SQL does not claim to calculate a full SVD automatically.
-- ============================================================
