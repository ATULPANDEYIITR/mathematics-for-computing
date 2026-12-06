-- ================================================================
-- MATRIX DECOMPOSITION MANAGEMENT SYSTEM
-- PostgreSQL 15+
--
-- Algorithms:
--   LU decomposition
--   Householder QR decomposition
--   Symmetric eigendecomposition
--
-- Database responsibilities:
--   Input validation
--   Experiment management
--   Execution tracking
--   Numerical result persistence
--   Residual validation
--   Performance reporting
-- ================================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS matrix_lab;

SET search_path TO matrix_lab, public;

-- ================================================================
-- 1. ENUMERATIONS
-- ================================================================

CREATE TYPE decomposition_algorithm AS ENUM (
    'LU',
    'QR',
    'EIGEN'
);

CREATE TYPE execution_status AS ENUM (
    'CREATED',
    'VALIDATING',
    'RUNNING',
    'COMPLETED',
    'FAILED'
);

CREATE TYPE matrix_role AS ENUM (
    'SQUARE',
    'RECTANGULAR',
    'SYMMETRIC'
);

-- ================================================================
-- 2. REPOSITORY-STYLE EXPERIMENT OWNERSHIP
-- ================================================================

CREATE TABLE research_users (
    user_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    username VARCHAR(80) NOT NULL UNIQUE,
    email VARCHAR(255) NOT NULL UNIQUE,
    role VARCHAR(30) NOT NULL CHECK (
        role IN ('ADMIN', 'RESEARCHER', 'ANALYST', 'VIEWER')
    ),
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE experiments (
    experiment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    experiment_name VARCHAR(150) NOT NULL,
    description TEXT,
    owner_id BIGINT NOT NULL REFERENCES research_users(user_id),
    purpose VARCHAR(50) NOT NULL CHECK (
        purpose IN (
            'LINEAR_SYSTEM',
            'LEAST_SQUARES',
            'SPECTRAL_ANALYSIS',
            'NUMERICAL_STUDY'
        )
    ),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (owner_id, experiment_name)
);

-- ================================================================
-- 3. MATRIX INPUTS
-- ================================================================

CREATE TABLE matrices (
    matrix_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    experiment_id BIGINT NOT NULL
        REFERENCES experiments(experiment_id) ON DELETE CASCADE,

    matrix_name VARCHAR(120) NOT NULL,
    matrix_role matrix_role NOT NULL,

    matrix_data JSONB NOT NULL,

    row_count INTEGER NOT NULL CHECK (row_count > 0),
    column_count INTEGER NOT NULL CHECK (column_count > 0),

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE (experiment_id, matrix_name),

    CHECK (jsonb_typeof(matrix_data) = 'array')
);

-- ================================================================
-- 4. MATRIX VALIDATION FUNCTION
-- ================================================================

CREATE OR REPLACE FUNCTION validate_matrix_json(
    p_matrix JSONB,
    p_rows INTEGER,
    p_columns INTEGER
)
RETURNS BOOLEAN
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    v_row JSONB;
    v_value JSONB;
    v_row_count INTEGER := 0;
    v_column_count INTEGER;
BEGIN
    IF jsonb_typeof(p_matrix) <> 'array' THEN
        RETURN FALSE;
    END IF;

    IF p_rows <= 0 OR p_columns <= 0 THEN
        RETURN FALSE;
    END IF;

    IF jsonb_array_length(p_matrix) <> p_rows THEN
        RETURN FALSE;
    END IF;

    FOR v_row IN
        SELECT value
        FROM jsonb_array_elements(p_matrix)
    LOOP
        IF jsonb_typeof(v_row) <> 'array' THEN
            RETURN FALSE;
        END IF;

        v_column_count := jsonb_array_length(v_row);

        IF v_column_count <> p_columns THEN
            RETURN FALSE;
        END IF;

        FOR v_value IN
            SELECT value
            FROM jsonb_array_elements(v_row)
        LOOP
            IF jsonb_typeof(v_value) <> 'number' THEN
                RETURN FALSE;
            END IF;

            -- Reject non-finite numeric representations.
            IF v_value::TEXT IN ('NaN', 'Infinity', '-Infinity') THEN
                RETURN FALSE;
            END IF;

            BEGIN
                PERFORM (v_value #>> '{}')::NUMERIC;
            EXCEPTION WHEN OTHERS THEN
                RETURN FALSE;
            END;
        END LOOP;

        v_row_count := v_row_count + 1;
    END LOOP;

    RETURN v_row_count = p_rows;
END;
$$;

-- ================================================================
-- 5. MATRIX INPUT INTEGRITY TRIGGER
-- ================================================================

CREATE OR REPLACE FUNCTION enforce_matrix_integrity()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_symmetric BOOLEAN;
BEGIN
    IF NOT validate_matrix_json(
        NEW.matrix_data,
        NEW.row_count,
        NEW.column_count
    ) THEN
        RAISE EXCEPTION 'Invalid matrix dimensions or numeric values.';
    END IF;

    IF NEW.matrix_role = 'SQUARE'
       AND NEW.row_count <> NEW.column_count THEN
        RAISE EXCEPTION 'Square matrix dimensions must match.';
    END IF;

    IF NEW.matrix_role = 'SYMMETRIC' THEN
        IF NEW.row_count <> NEW.column_count THEN
            RAISE EXCEPTION 'Symmetric matrices must be square.';
        END IF;

        SELECT bool_and(
            abs(
                (NEW.matrix_data -> i ->> j)::NUMERIC -
                (NEW.matrix_data -> j ->> i)::NUMERIC
            ) <= 0.0000000001
        )
        INTO v_symmetric
        FROM generate_series(0, NEW.row_count - 1) AS i
        CROSS JOIN generate_series(0, NEW.column_count - 1) AS j;

        IF NOT COALESCE(v_symmetric, FALSE) THEN
            RAISE EXCEPTION 'Matrix symmetry validation failed.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER matrix_integrity_trigger
BEFORE INSERT OR UPDATE ON matrices
FOR EACH ROW
EXECUTE FUNCTION enforce_matrix_integrity();

-- ================================================================
-- 6. DECOMPOSITION EXECUTION RECORDS
-- ================================================================

CREATE TABLE decomposition_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    experiment_id BIGINT NOT NULL
        REFERENCES experiments(experiment_id) ON DELETE CASCADE,

    matrix_id BIGINT NOT NULL
        REFERENCES matrices(matrix_id),

    algorithm decomposition_algorithm NOT NULL,
    status execution_status NOT NULL DEFAULT 'CREATED',

    tolerance DOUBLE PRECISION NOT NULL DEFAULT 1e-10
        CHECK (
            tolerance > 0 AND
            tolerance < 1
        ),

    max_iterations INTEGER NOT NULL DEFAULT 10000
        CHECK (max_iterations > 0),

    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,

    error_message TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CHECK (
        completed_at IS NULL OR
        started_at IS NOT NULL
    ),

    CHECK (
        status <> 'FAILED' OR
        error_message IS NOT NULL
    ),

    UNIQUE (run_id, matrix_id)
);

CREATE INDEX idx_runs_experiment
ON decomposition_runs(experiment_id, created_at DESC);

CREATE INDEX idx_runs_status
ON decomposition_runs(status, algorithm);

CREATE INDEX idx_runs_matrix
ON decomposition_runs(matrix_id);

-- ================================================================
-- 7. DECOMPOSITION RESULTS
-- ================================================================

CREATE TABLE decomposition_results (
    result_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    run_id BIGINT NOT NULL UNIQUE
        REFERENCES decomposition_runs(run_id) ON DELETE CASCADE,

    lower_matrix JSONB,
    upper_matrix JSONB,
    orthogonal_matrix JSONB,
    permutation_matrix JSONB,

    eigenvalues JSONB,
    eigenvectors JSONB,

    determinant DOUBLE PRECISION,

    reconstruction_error DOUBLE PRECISION
        CHECK (
            reconstruction_error IS NULL OR
            reconstruction_error >= 0
        ),

    orthogonality_error DOUBLE PRECISION
        CHECK (
            orthogonality_error IS NULL OR
            orthogonality_error >= 0
        ),

    iteration_count INTEGER
        CHECK (iteration_count IS NULL OR iteration_count >= 0),

    execution_time_ms NUMERIC(16, 6)
        CHECK (
            execution_time_ms IS NULL OR
            execution_time_ms >= 0
        ),

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_results_error
ON decomposition_results(reconstruction_error);

-- ================================================================
-- 8. NUMERICAL VALIDATION RECORDS
-- ================================================================

CREATE TABLE validation_records (
    validation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    run_id BIGINT NOT NULL
        REFERENCES decomposition_runs(run_id) ON DELETE CASCADE,

    validation_name VARCHAR(100) NOT NULL,

    passed BOOLEAN NOT NULL,

    measured_value DOUBLE PRECISION,

    permitted_value DOUBLE PRECISION,

    details TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE (run_id, validation_name)
);

-- ================================================================
-- 9. EXECUTION STATE TRANSITION ENFORCEMENT
-- ================================================================

CREATE OR REPLACE FUNCTION enforce_run_state_transition()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF OLD.status IN ('COMPLETED', 'FAILED')
           AND NEW.status <> OLD.status THEN
            RAISE EXCEPTION
                'Terminal execution states cannot be reopened.';
        END IF;

        IF NEW.status = 'RUNNING'
           AND OLD.status NOT IN ('CREATED', 'VALIDATING') THEN
            RAISE EXCEPTION 'Invalid transition to RUNNING.';
        END IF;

        IF NEW.status = 'COMPLETED'
           AND OLD.status <> 'RUNNING' THEN
            RAISE EXCEPTION 'Only running executions can complete.';
        END IF;

        IF NEW.status = 'FAILED'
           AND OLD.status NOT IN (
               'CREATED', 'VALIDATING', 'RUNNING'
           ) THEN
            RAISE EXCEPTION 'Invalid transition to FAILED.';
        END IF;
    END IF;

    IF NEW.status = 'RUNNING' AND NEW.started_at IS NULL THEN
        NEW.started_at := CURRENT_TIMESTAMP;
    END IF;

    IF NEW.status IN ('COMPLETED', 'FAILED')
       AND NEW.completed_at IS NULL THEN
        NEW.completed_at := CURRENT_TIMESTAMP;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER execution_state_trigger
BEFORE UPDATE ON decomposition_runs
FOR EACH ROW
EXECUTE FUNCTION enforce_run_state_transition();

-- ================================================================
-- 10. RESULT INSERTION VALIDATION
-- ================================================================

CREATE OR REPLACE FUNCTION enforce_result_consistency()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_algorithm decomposition_algorithm;
    v_status execution_status;
BEGIN
    SELECT algorithm, status
    INTO v_algorithm, v_status
    FROM decomposition_runs
    WHERE run_id = NEW.run_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Execution does not exist.';
    END IF;

    IF v_status <> 'RUNNING' THEN
        RAISE EXCEPTION 'Results can only be recorded for running jobs.';
    END IF;

    IF v_algorithm = 'LU' AND (
        NEW.lower_matrix IS NULL OR
        NEW.upper_matrix IS NULL OR
        NEW.permutation_matrix IS NULL
    ) THEN
        RAISE EXCEPTION 'LU requires L, U and P matrices.';
    END IF;

    IF v_algorithm = 'QR' AND (
        NEW.orthogonal_matrix IS NULL OR
        NEW.upper_matrix IS NULL
    ) THEN
        RAISE EXCEPTION 'QR requires Q and R matrices.';
    END IF;

    IF v_algorithm = 'EIGEN' AND (
        NEW.eigenvalues IS NULL OR
        NEW.eigenvectors IS NULL
    ) THEN
        RAISE EXCEPTION 'Eigen decomposition requires values and vectors.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER result_consistency_trigger
BEFORE INSERT OR UPDATE ON decomposition_results
FOR EACH ROW
EXECUTE FUNCTION enforce_result_consistency();

-- ================================================================
-- 11. NUMERICAL VALIDATION FUNCTION
-- ================================================================

CREATE OR REPLACE FUNCTION validate_run(
    p_run_id BIGINT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    v_run decomposition_runs%ROWTYPE;
    v_result decomposition_results%ROWTYPE;
    v_passed BOOLEAN;
BEGIN
    SELECT *
    INTO v_run
    FROM decomposition_runs
    WHERE run_id = p_run_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unknown execution ID: %', p_run_id;
    END IF;

    IF v_run.status <> 'RUNNING' THEN
        RAISE EXCEPTION 'Execution must be RUNNING for validation.';
    END IF;

    SELECT *
    INTO v_result
    FROM decomposition_results
    WHERE run_id = p_run_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Execution result is missing.';
    END IF;

    v_passed :=
        v_result.reconstruction_error IS NOT NULL
        AND v_result.reconstruction_error <= v_run.tolerance;

    INSERT INTO validation_records (
        run_id,
        validation_name,
        passed,
        measured_value,
        permitted_value,
        details
    )
    VALUES (
        p_run_id,
        'RECONSTRUCTION',
        v_passed,
        v_result.reconstruction_error,
        v_run.tolerance,
        'Numerical reconstruction residual validation.'
    )
    ON CONFLICT (run_id, validation_name)
    DO UPDATE SET
        passed = EXCLUDED.passed,
        measured_value = EXCLUDED.measured_value,
        permitted_value = EXCLUDED.permitted_value,
        details = EXCLUDED.details,
        created_at = CURRENT_TIMESTAMP;

    IF v_run.algorithm = 'QR' THEN
        INSERT INTO validation_records (
            run_id,
            validation_name,
            passed,
            measured_value,
            permitted_value,
            details
        )
        VALUES (
            p_run_id,
            'ORTHOGONALITY',
            COALESCE(
                v_result.orthogonality_error <= v_run.tolerance,
                FALSE
            ),
            v_result.orthogonality_error,
            v_run.tolerance,
            'Q transpose multiplied by Q should approximate identity.'
        )
        ON CONFLICT (run_id, validation_name)
        DO UPDATE SET
            passed = EXCLUDED.passed,
            measured_value = EXCLUDED.measured_value,
            permitted_value = EXCLUDED.permitted_value,
            details = EXCLUDED.details,
            created_at = CURRENT_TIMESTAMP;
    END IF;

    RETURN v_passed;
END;
$$;

-- ================================================================
-- 12. EXECUTION PROCEDURE
-- ================================================================

CREATE OR REPLACE PROCEDURE start_decomposition(
    p_experiment_id BIGINT,
    p_matrix_id BIGINT,
    p_algorithm decomposition_algorithm,
    p_tolerance DOUBLE PRECISION DEFAULT 1e-10
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_matrix matrices%ROWTYPE;
    v_run_id BIGINT;
BEGIN
    SELECT *
    INTO v_matrix
    FROM matrices
    WHERE matrix_id = p_matrix_id
      AND experiment_id = p_experiment_id
    FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Matrix does not belong to experiment.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM experiments e
        JOIN research_users u ON u.user_id = e.owner_id
        WHERE e.experiment_id = p_experiment_id
          AND u.active = TRUE
    ) THEN
        RAISE EXCEPTION 'Experiment owner is inactive or invalid.';
    END IF;

    IF p_tolerance <= 0 OR p_tolerance >= 1 THEN
        RAISE EXCEPTION 'Tolerance must be between zero and one.';
    END IF;

    IF p_algorithm IN ('LU', 'EIGEN')
       AND v_matrix.row_count <> v_matrix.column_count THEN
        RAISE EXCEPTION 'Selected algorithm requires square input.';
    END IF;

    IF p_algorithm = 'EIGEN'
       AND v_matrix.matrix_role <> 'SYMMETRIC' THEN
        RAISE EXCEPTION 'Eigendecomposition requires symmetric input.';
    END IF;

    IF p_algorithm = 'QR'
       AND v_matrix.row_count < v_matrix.column_count THEN
        RAISE EXCEPTION 'QR requires rows >= columns.';
    END IF;

    INSERT INTO decomposition_runs (
        experiment_id,
        matrix_id,
        algorithm,
        tolerance
    )
    VALUES (
        p_experiment_id,
        p_matrix_id,
        p_algorithm,
        p_tolerance
    )
    RETURNING run_id INTO v_run_id;

    UPDATE decomposition_runs
    SET status = 'VALIDATING'
    WHERE run_id = v_run_id;

    UPDATE decomposition_runs
    SET status = 'RUNNING'
    WHERE run_id = v_run_id;

    RAISE NOTICE 'Execution % is ready for numerical processing.',
        v_run_id;
END;
$$;

-- ================================================================
-- 13. COMPLETE EXECUTION PROCEDURE
-- ================================================================

CREATE OR REPLACE PROCEDURE complete_decomposition(
    p_run_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_run decomposition_runs%ROWTYPE;
    v_valid BOOLEAN;
BEGIN
    SELECT *
    INTO v_run
    FROM decomposition_runs
    WHERE run_id = p_run_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unknown execution.';
    END IF;

    IF v_run.status <> 'RUNNING' THEN
        RAISE EXCEPTION 'Execution is not running.';
    END IF;

    v_valid := validate_run(p_run_id);

    IF NOT v_valid THEN
        UPDATE decomposition_runs
        SET
            status = 'FAILED',
            error_message = 'Numerical reconstruction validation failed.'
        WHERE run_id = p_run_id;

        RETURN;
    END IF;

    UPDATE decomposition_runs
    SET status = 'COMPLETED'
    WHERE run_id = p_run_id;
END;
$$;

-- ================================================================
-- 14. FAIL EXECUTION PROCEDURE
-- ================================================================

CREATE OR REPLACE PROCEDURE fail_decomposition(
    p_run_id BIGINT,
    p_reason TEXT
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_reason IS NULL OR length(trim(p_reason)) = 0 THEN
        RAISE EXCEPTION 'Failure reason is required.';
    END IF;

    UPDATE decomposition_runs
    SET
        status = 'FAILED',
        error_message = left(p_reason, 2000)
    WHERE run_id = p_run_id
      AND status IN ('CREATED', 'VALIDATING', 'RUNNING');

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Execution cannot transition to FAILED.';
    END IF;
END;
$$;

-- ================================================================
-- 15. SAMPLE USERS AND EXPERIMENTS
-- ================================================================

INSERT INTO research_users (
    username, email, role
)
VALUES
    ('matrix_admin', 'admin@example.org', 'ADMIN'),
    ('researcher_one', 'researcher@example.org', 'RESEARCHER'),
    ('analyst_one', 'analyst@example.org', 'ANALYST'),
    ('viewer_one', 'viewer@example.org', 'VIEWER');

INSERT INTO experiments (
    experiment_name,
    description,
    owner_id,
    purpose
)
VALUES
    (
        'LU Linear System Study',
        'Pivoting and determinant analysis.',
        2,
        'LINEAR_SYSTEM'
    ),
    (
        'QR Regression Study',
        'Least-squares estimation using orthogonal transformations.',
        2,
        'LEAST_SQUARES'
    ),
    (
        'Symmetric Spectral Study',
        'Eigenvalues and eigenvectors of symmetric matrices.',
        3,
        'SPECTRAL_ANALYSIS'
    );

-- ================================================================
-- 16. SAMPLE MATRICES
-- ================================================================

INSERT INTO matrices (
    experiment_id,
    matrix_name,
    matrix_role,
    matrix_data,
    row_count,
    column_count
)
VALUES
    (
        1,
        'LU_SAMPLE',
        'SQUARE',
        '[[4,3],[6,3]]',
        2,
        2
    ),
    (
        2,
        'REGRESSION_DESIGN',
        'RECTANGULAR',
        '[[1,1],[1,2],[1,3]]',
        3,
        2
    ),
    (
        3,
        'SYMMETRIC_SAMPLE',
        'SYMMETRIC',
        '[[4,1],[1,3]]',
        2,
        2
    );

-- ================================================================
-- 17. START SAMPLE EXECUTIONS
-- ================================================================

CALL start_decomposition(1, 1, 'LU', 1e-10);
CALL start_decomposition(2, 2, 'QR', 1e-10);
CALL start_decomposition(3, 3, 'EIGEN', 1e-10);

-- ================================================================
-- 18. STORE NUMERICAL RESULTS
--
-- These values are produced by an external numerical execution
-- service. PostgreSQL manages persistence and validation metadata.
-- ================================================================

INSERT INTO decomposition_results (
    run_id,
    lower_matrix,
    upper_matrix,
    permutation_matrix,
    determinant,
    reconstruction_error,
    execution_time_ms
)
VALUES (
    1,
    '[[1,0],[0.6666666666666666,1]]',
    '[[6,3],[0,1]]',
    '[[0,1],[1,0]]',
    -6,
    0.000000000001,
    0.125
);

INSERT INTO decomposition_results (
    run_id,
    upper_matrix,
    orthogonal_matrix,
    reconstruction_error,
    orthogonality_error,
    execution_time_ms
)
VALUES (
    2,
    '[[-1.7320508075688772,-3.4641016151377544],[0,1.414213562373095]]',
    '[[-0.5773502691896258,-0.7071067811865475],[-0.5773502691896258,0],[ -0.5773502691896258,0.7071067811865475]]',
    0.000000000001,
    0.000000000001,
    0.165
);

INSERT INTO decomposition_results (
    run_id,
    eigenvalues,
    eigenvectors,
    reconstruction_error,
    iteration_count,
    execution_time_ms
)
VALUES (
    3,
    '[4.618033988749895,2.381966011250105]',
    '[[0.85065080835204,0.525731112119134],[0.525731112119134,-0.85065080835204]]',
    0.000000000001,
    1,
    0.105
);

-- ================================================================
-- 19. COMPLETE EXECUTIONS
-- ================================================================

CALL complete_decomposition(1);
CALL complete_decomposition(2);
CALL complete_decomposition(3);

COMMIT;

-- ================================================================
-- 20. RETRIEVAL
-- ================================================================

SELECT
    r.run_id,
    e.experiment_name,
    m.matrix_name,
    r.algorithm,
    r.status,
    r.started_at,
    r.completed_at,
    r.error_message
FROM decomposition_runs r
JOIN experiments e
    ON e.experiment_id = r.experiment_id
JOIN matrices m
    ON m.matrix_id = r.matrix_id
ORDER BY r.run_id;

-- ================================================================
-- 21. DECOMPOSITION RESULT RETRIEVAL
-- ================================================================

SELECT
    r.run_id,
    r.algorithm,
    d.lower_matrix,
    d.upper_matrix,
    d.permutation_matrix,
    d.orthogonal_matrix,
    d.eigenvalues,
    d.eigenvectors,
    d.determinant
FROM decomposition_runs r
JOIN decomposition_results d
    ON d.run_id = r.run_id
ORDER BY r.run_id;

-- ================================================================
-- 22. VALIDATION REPORT
-- ================================================================

SELECT
    run_id,
    validation_name,
    passed,
    measured_value,
    permitted_value,
    details
FROM validation_records
ORDER BY run_id, validation_name;

-- ================================================================
-- 23. AGGREGATION REPORT
-- ================================================================

SELECT
    algorithm,
    COUNT(*) AS total_executions,
    COUNT(*) FILTER (
        WHERE status = 'COMPLETED'
    ) AS successful_executions,
    COUNT(*) FILTER (
        WHERE status = 'FAILED'
    ) AS failed_executions,
    ROUND(
        AVG(d.execution_time_ms),
        6
    ) AS average_execution_ms,
    ROUND(
        AVG(d.reconstruction_error),
        12
    ) AS average_reconstruction_error
FROM decomposition_runs r
LEFT JOIN decomposition_results d
    ON d.run_id = r.run_id
GROUP BY algorithm
ORDER BY algorithm;

-- ================================================================
-- 24. EXECUTION ELIGIBILITY VIEW
-- ================================================================

CREATE OR REPLACE VIEW execution_quality_view AS
SELECT
    r.run_id,
    r.algorithm,
    r.status,
    COUNT(v.validation_id) AS validation_count,
    COUNT(v.validation_id) FILTER (
        WHERE v.passed
    ) AS passed_validations,
    COUNT(v.validation_id) FILTER (
        WHERE NOT v.passed
    ) AS failed_validations,
    (
        r.status = 'COMPLETED'
        AND COUNT(v.validation_id) FILTER (
            WHERE NOT v.passed
        ) = 0
        AND COUNT(v.validation_id) > 0
    ) AS quality_eligible
FROM decomposition_runs r
LEFT JOIN validation_records v
    ON v.run_id = r.run_id
GROUP BY r.run_id, r.algorithm, r.status;

SELECT *
FROM execution_quality_view
ORDER BY run_id;

-- ================================================================
-- 25. CTE-BASED PERFORMANCE ANALYSIS
-- ================================================================

WITH algorithm_metrics AS (
    SELECT
        r.algorithm,
        COUNT(*) AS total_runs,
        AVG(d.execution_time_ms) AS average_runtime,
        AVG(d.reconstruction_error) AS average_error
    FROM decomposition_runs r
    JOIN decomposition_results d
        ON d.run_id = r.run_id
    WHERE r.status = 'COMPLETED'
    GROUP BY r.algorithm
),
ranked_metrics AS (
    SELECT
        *,
        RANK() OVER (
            ORDER BY average_runtime ASC
        ) AS runtime_rank
    FROM algorithm_metrics
)
SELECT *
FROM ranked_metrics
ORDER BY runtime_rank;

-- ================================================================
-- 26. FAILURE SCENARIO
--
-- The following statement is intentionally isolated.
-- It demonstrates rejection of invalid matrix dimensions.
-- ================================================================

DO $$
BEGIN
    BEGIN
        INSERT INTO matrices (
            experiment_id,
            matrix_name,
            matrix_role,
            matrix_data,
            row_count,
            column_count
        )
        VALUES (
            1,
            'INVALID_RAGGED_MATRIX',
            'SQUARE',
            '[[1,2],[3]]',
            2,
            2
        );

        RAISE EXCEPTION 'Expected invalid matrix rejection.';
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLERRM = 'Expected invalid matrix rejection.' THEN
                RAISE;
            END IF;

            RAISE NOTICE 'Invalid matrix correctly rejected: %', SQLERRM;
    END;
END;
$$;

-- ================================================================
-- 27. SECURITY AND OPERATIONAL NOTES
--
-- Application accounts should receive only required privileges.
-- Never expose database credentials in experiment records.
-- Execute numerical algorithms in a trusted computation service.
-- Use parameterized statements in application integrations.
-- Restrict direct writes to execution and result tables.
-- Enable database backups and transaction monitoring.
-- ================================================================

-- Example privilege separation:
-- REVOKE ALL ON SCHEMA matrix_lab FROM PUBLIC;
-- GRANT USAGE ON SCHEMA matrix_lab TO matrix_reader;
-- GRANT SELECT ON ALL TABLES IN SCHEMA matrix_lab TO matrix_reader;
-- GRANT EXECUTE ON PROCEDURE matrix_lab.start_decomposition(
--     BIGINT, BIGINT, matrix_lab.decomposition_algorithm, DOUBLE PRECISION
-- ) TO matrix_operator;
