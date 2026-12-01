/*
 * SYSTEMS OF LINEAR EQUATIONS
 * Gaussian Elimination, Row Reduction, and Matrix Rank
 *
 * PostgreSQL 15+
 *
 * Relational workflow:
 * Mathematical systems
 *   -> Variables
 *   -> Equations
 *   -> Coefficients
 *   -> Matrix construction
 *   -> Gaussian elimination
 *   -> RREF
 *   -> Rank determination
 *   -> Solution classification
 *   -> Verification and reporting
 *
 * Numerical calculations use DOUBLE PRECISION.
 * Tolerance-based classification is therefore required.
 */

BEGIN;

CREATE SCHEMA IF NOT EXISTS linear_algebra;

SET search_path TO linear_algebra, public;

-- ============================================================
-- 1. DOMAIN TYPES
-- ============================================================

CREATE TYPE system_classification AS ENUM (
    'unique',
    'infinite',
    'inconsistent'
);

CREATE TYPE system_status AS ENUM (
    'draft',
    'ready',
    'solved',
    'failed'
);

-- ============================================================
-- 2. CORE RELATIONAL TABLES
-- ============================================================

CREATE TABLE IF NOT EXISTS linear_systems (
    system_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    system_name VARCHAR(150) NOT NULL,
    description TEXT,
    tolerance DOUBLE PRECISION NOT NULL DEFAULT 1e-10,
    status system_status NOT NULL DEFAULT 'draft',
    classification system_classification,
    coefficient_rank INTEGER,
    augmented_rank INTEGER,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    solved_at TIMESTAMPTZ,

    CONSTRAINT valid_system_name
        CHECK (length(trim(system_name)) > 0),

    CONSTRAINT valid_tolerance
        CHECK (
            tolerance > 0
            AND tolerance < 1
            AND tolerance <> 'Infinity'::DOUBLE PRECISION
            AND tolerance <> 'NaN'::DOUBLE PRECISION
        ),

    CONSTRAINT valid_ranks
        CHECK (
            (coefficient_rank IS NULL AND augmented_rank IS NULL)
            OR (
                coefficient_rank >= 0
                AND augmented_rank >= coefficient_rank
            )
        )
);

CREATE TABLE IF NOT EXISTS variables (
    variable_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    system_id BIGINT NOT NULL
        REFERENCES linear_systems(system_id) ON DELETE CASCADE,
    variable_position INTEGER NOT NULL,
    variable_name VARCHAR(50) NOT NULL,

    CONSTRAINT unique_variable_position
        UNIQUE (system_id, variable_position),

    CONSTRAINT unique_variable_name
        UNIQUE (system_id, variable_name),

    CONSTRAINT positive_variable_position
        CHECK (variable_position > 0),

    CONSTRAINT valid_variable_name
        CHECK (length(trim(variable_name)) > 0)
);

CREATE TABLE IF NOT EXISTS equations (
    equation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    system_id BIGINT NOT NULL
        REFERENCES linear_systems(system_id) ON DELETE CASCADE,
    equation_position INTEGER NOT NULL,
    right_hand_side DOUBLE PRECISION NOT NULL,

    CONSTRAINT unique_equation_position
        UNIQUE (system_id, equation_position),

    CONSTRAINT positive_equation_position
        CHECK (equation_position > 0),

    CONSTRAINT finite_right_hand_side
        CHECK (
            right_hand_side <> 'Infinity'::DOUBLE PRECISION
            AND right_hand_side <> '-Infinity'::DOUBLE PRECISION
            AND right_hand_side <> 'NaN'::DOUBLE PRECISION
        )
);

CREATE TABLE IF NOT EXISTS coefficients (
    coefficient_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    equation_id BIGINT NOT NULL
        REFERENCES equations(equation_id) ON DELETE CASCADE,
    variable_id BIGINT NOT NULL
        REFERENCES variables(variable_id) ON DELETE CASCADE,
    coefficient_value DOUBLE PRECISION NOT NULL,

    CONSTRAINT unique_equation_variable
        UNIQUE (equation_id, variable_id),

    CONSTRAINT finite_coefficient
        CHECK (
            coefficient_value <> 'Infinity'::DOUBLE PRECISION
            AND coefficient_value <> '-Infinity'::DOUBLE PRECISION
            AND coefficient_value <> 'NaN'::DOUBLE PRECISION
        )
);

CREATE TABLE IF NOT EXISTS solve_results (
    result_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    system_id BIGINT NOT NULL
        REFERENCES linear_systems(system_id) ON DELETE CASCADE,
    coefficient_rank INTEGER NOT NULL,
    augmented_rank INTEGER NOT NULL,
    classification system_classification NOT NULL,
    rref JSONB NOT NULL,
    solution JSONB,
    pivot_columns INTEGER[] NOT NULL DEFAULT '{}',
    free_variables INTEGER[] NOT NULL DEFAULT '{}',
    operation_count INTEGER NOT NULL DEFAULT 0,
    solved_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_result_ranks
        CHECK (
            coefficient_rank >= 0
            AND augmented_rank >= coefficient_rank
        ),

    CONSTRAINT valid_operation_count
        CHECK (operation_count >= 0),

    CONSTRAINT valid_solution_classification
        CHECK (
            (classification = 'unique' AND solution IS NOT NULL)
            OR
            (classification <> 'unique' AND solution IS NULL)
        )
);

CREATE TABLE IF NOT EXISTS row_operations (
    operation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    result_id BIGINT NOT NULL
        REFERENCES solve_results(result_id) ON DELETE CASCADE,
    operation_sequence INTEGER NOT NULL,
    operation_type VARCHAR(30) NOT NULL,
    target_row INTEGER NOT NULL,
    source_row INTEGER,
    operation_factor DOUBLE PRECISION,

    CONSTRAINT unique_operation_sequence
        UNIQUE (result_id, operation_sequence),

    CONSTRAINT valid_operation_type
        CHECK (
            operation_type IN ('swap', 'scale', 'eliminate')
        ),

    CONSTRAINT valid_operation_rows
        CHECK (
            target_row >= 1
            AND (source_row IS NULL OR source_row >= 1)
        )
);

-- ============================================================
-- 3. INDEXES
-- ============================================================

CREATE INDEX IF NOT EXISTS idx_system_status
    ON linear_systems(status, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_variables_system_position
    ON variables(system_id, variable_position);

CREATE INDEX IF NOT EXISTS idx_equations_system_position
    ON equations(system_id, equation_position);

CREATE INDEX IF NOT EXISTS idx_coefficients_variable
    ON coefficients(variable_id);

CREATE INDEX IF NOT EXISTS idx_results_system_date
    ON solve_results(system_id, solved_at DESC);

CREATE INDEX IF NOT EXISTS idx_operations_result_sequence
    ON row_operations(result_id, operation_sequence);

-- ============================================================
-- 4. SYSTEM INTEGRITY TRIGGER
-- Prevent coefficients from linking different systems.
-- ============================================================

CREATE OR REPLACE FUNCTION validate_coefficient_relationship()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    equation_system BIGINT;
    variable_system BIGINT;
BEGIN
    SELECT system_id
    INTO equation_system
    FROM equations
    WHERE equation_id = NEW.equation_id;

    SELECT system_id
    INTO variable_system
    FROM variables
    WHERE variable_id = NEW.variable_id;

    IF equation_system IS NULL OR variable_system IS NULL THEN
        RAISE EXCEPTION 'Equation or variable does not exist.';
    END IF;

    IF equation_system <> variable_system THEN
        RAISE EXCEPTION
            'Equation and variable must belong to the same system.';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_coefficient
ON coefficients;

CREATE TRIGGER trg_validate_coefficient
BEFORE INSERT OR UPDATE ON coefficients
FOR EACH ROW
EXECUTE FUNCTION validate_coefficient_relationship();

-- ============================================================
-- 5. MATRIX RANK FUNCTION
-- Partial-pivoting Gaussian elimination.
-- ============================================================

CREATE OR REPLACE FUNCTION calculate_matrix_rank(
    input_matrix DOUBLE PRECISION[][],
    eps DOUBLE PRECISION DEFAULT 1e-10
)
RETURNS INTEGER
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    a DOUBLE PRECISION[][];
    m INTEGER;
    n INTEGER;
    pivot_row INTEGER := 1;
    selected_row INTEGER;
    col INTEGER;
    i INTEGER;
    j INTEGER;
    pivot_value DOUBLE PRECISION;
    factor DOUBLE PRECISION;
    temporary_value DOUBLE PRECISION;
    current_rank INTEGER := 0;
BEGIN
    IF eps IS NULL OR eps <= 0 OR eps >= 1
       OR eps IN (
           'Infinity'::DOUBLE PRECISION,
           'NaN'::DOUBLE PRECISION
       ) THEN
        RAISE EXCEPTION 'Invalid numerical tolerance.';
    END IF;

    IF input_matrix IS NULL THEN
        RAISE EXCEPTION 'Matrix cannot be NULL.';
    END IF;

    m := array_length(input_matrix, 1);
    n := array_length(input_matrix, 2);

    IF m IS NULL OR n IS NULL THEN
        RAISE EXCEPTION 'Matrix must have two dimensions.';
    END IF;

    IF m = 0 OR n = 0 THEN
        RETURN 0;
    END IF;

    a := input_matrix;

    FOR i IN 1..m LOOP
        FOR j IN 1..n LOOP
            IF a[i][j] IS NULL OR
               a[i][j] IN (
                   'Infinity'::DOUBLE PRECISION,
                   '-Infinity'::DOUBLE PRECISION,
                   'NaN'::DOUBLE PRECISION
               ) THEN
                RAISE EXCEPTION 'Matrix contains invalid values.';
            END IF;
        END LOOP;
    END LOOP;

    FOR col IN 1..n LOOP

        EXIT WHEN pivot_row > m;

        selected_row := pivot_row;

        FOR i IN pivot_row..m LOOP
            IF abs(a[i][col]) > abs(a[selected_row][col]) THEN
                selected_row := i;
            END IF;
        END LOOP;

        IF abs(a[selected_row][col]) <= eps THEN
            CONTINUE;
        END IF;

        -- Exchange rows when necessary.
        IF selected_row <> pivot_row THEN
            FOR j IN 1..n LOOP
                temporary_value := a[pivot_row][j];
                a[pivot_row][j] := a[selected_row][j];
                a[selected_row][j] := temporary_value;
            END LOOP;
        END IF;

        pivot_value := a[pivot_row][col];

        -- Normalize pivot row.
        FOR j IN col..n LOOP
            a[pivot_row][j] := a[pivot_row][j] / pivot_value;
        END LOOP;

        -- Eliminate below the pivot.
        IF pivot_row < m THEN
            FOR i IN pivot_row + 1..m LOOP
                factor := a[i][col];

                FOR j IN col..n LOOP
                    a[i][j] :=
                        a[i][j] - factor * a[pivot_row][j];
                END LOOP;
            END LOOP;
        END IF;

        current_rank := current_rank + 1;
        pivot_row := pivot_row + 1;
    END LOOP;

    RETURN current_rank;
END;
$$;

-- ============================================================
-- 6. SYSTEM SOLVER FUNCTION
-- Constructs A and [A|b], computes both ranks, and calculates
-- the RREF using Gauss-Jordan elimination.
-- ============================================================

CREATE OR REPLACE FUNCTION solve_linear_system(
    requested_system_id BIGINT
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    m INTEGER;
    n INTEGER;
    i INTEGER;
    j INTEGER;
    col INTEGER;
    pivot_row INTEGER := 1;
    selected_row INTEGER;

    a DOUBLE PRECISION[][];
    augmented DOUBLE PRECISION[][];
    pivot_value DOUBLE PRECISION;
    factor DOUBLE PRECISION;
    temporary_value DOUBLE PRECISION;

    rank_a INTEGER;
    rank_augmented INTEGER;

    eps DOUBLE PRECISION;
    classification_value system_classification;

    pivots INTEGER[] := '{}';
    free_vars INTEGER[] := '{}';

    solution_json JSONB := NULL;
    rref_json JSONB;
    result_id_value BIGINT;

    inconsistent BOOLEAN := FALSE;
    solution_array DOUBLE PRECISION[];
    row_json JSONB;
BEGIN
    SELECT tolerance
    INTO eps
    FROM linear_systems
    WHERE system_id = requested_system_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Linear system % does not exist.',
            requested_system_id;
    END IF;

    SELECT count(*)::INTEGER
    INTO m
    FROM equations
    WHERE system_id = requested_system_id;

    SELECT count(*)::INTEGER
    INTO n
    FROM variables
    WHERE system_id = requested_system_id;

    IF m = 0 OR n = 0 THEN
        RAISE EXCEPTION
            'A system requires at least one equation and variable.';
    END IF;

    -- Positions must be contiguous.
    IF EXISTS (
        SELECT 1
        FROM equations
        WHERE system_id = requested_system_id
        HAVING min(equation_position) <> 1
            OR max(equation_position) <> count(*)
    ) THEN
        RAISE EXCEPTION 'Equation positions must be contiguous.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM variables
        WHERE system_id = requested_system_id
        HAVING min(variable_position) <> 1
            OR max(variable_position) <> count(*)
    ) THEN
        RAISE EXCEPTION 'Variable positions must be contiguous.';
    END IF;

    -- Every equation must have exactly one coefficient per variable.
    IF EXISTS (
        SELECT e.equation_id
        FROM equations e
        LEFT JOIN coefficients c
            ON c.equation_id = e.equation_id
        WHERE e.system_id = requested_system_id
        GROUP BY e.equation_id
        HAVING count(c.coefficient_id) <> n
    ) THEN
        RAISE EXCEPTION
            'Every equation must define every variable coefficient.';
    END IF;

    a := array_fill(
        0.0::DOUBLE PRECISION,
        ARRAY[m, n]
    );

    augmented := array_fill(
        0.0::DOUBLE PRECISION,
        ARRAY[m, n + 1]
    );

    -- Build matrix by declared positions.
    FOR i IN 1..m LOOP
        FOR j IN 1..n LOOP
            SELECT c.coefficient_value
            INTO a[i][j]
            FROM equations e
            JOIN coefficients c
                ON c.equation_id = e.equation_id
            JOIN variables v
                ON v.variable_id = c.variable_id
            WHERE e.system_id = requested_system_id
              AND e.equation_position = i
              AND v.variable_position = j;
        END LOOP;

        SELECT right_hand_side
        INTO augmented[i][n + 1]
        FROM equations
        WHERE system_id = requested_system_id
          AND equation_position = i;

        FOR j IN 1..n LOOP
            augmented[i][j] := a[i][j];
        END LOOP;
    END LOOP;

    rank_a := calculate_matrix_rank(a, eps);

    -- Gauss-Jordan elimination on the augmented matrix.
    FOR col IN 1..n LOOP
        EXIT WHEN pivot_row > m;

        selected_row := pivot_row;

        FOR i IN pivot_row..m LOOP
            IF abs(augmented[i][col]) >
               abs(augmented[selected_row][col]) THEN
                selected_row := i;
            END IF;
        END LOOP;

        IF abs(augmented[selected_row][col]) <= eps THEN
            CONTINUE;
        END IF;

        IF selected_row <> pivot_row THEN
            FOR j IN 1..n + 1 LOOP
                temporary_value := augmented[pivot_row][j];
                augmented[pivot_row][j] := augmented[selected_row][j];
                augmented[selected_row][j] := temporary_value;
            END LOOP;
        END IF;

        pivot_value := augmented[pivot_row][col];

        FOR j IN 1..n + 1 LOOP
            augmented[pivot_row][j] :=
                augmented[pivot_row][j] / pivot_value;
        END LOOP;

        FOR i IN 1..m LOOP
            IF i = pivot_row THEN
                CONTINUE;
            END IF;

            factor := augmented[i][col];

            IF abs(factor) <= eps THEN
                augmented[i][col] := 0;
                CONTINUE;
            END IF;

            FOR j IN 1..n + 1 LOOP
                augmented[i][j] :=
                    augmented[i][j] -
                    factor * augmented[pivot_row][j];
            END LOOP;
        END LOOP;

        pivots := array_append(pivots, col);
        pivot_row := pivot_row + 1;
    END LOOP;

    -- Remove floating-point residues.
    FOR i IN 1..m LOOP
        FOR j IN 1..n + 1 LOOP
            IF abs(augmented[i][j]) <= eps THEN
                augmented[i][j] := 0;
            END IF;
        END LOOP;
    END LOOP;

    -- Check for 0 = nonzero rows.
    FOR i IN 1..m LOOP
        inconsistent := TRUE;

        FOR j IN 1..n LOOP
            IF abs(augmented[i][j]) > eps THEN
                inconsistent := FALSE;
                EXIT;
            END IF;
        END LOOP;

        IF inconsistent AND abs(augmented[i][n + 1]) > eps THEN
            EXIT;
        END IF;

        inconsistent := FALSE;
    END LOOP;

    rank_augmented := rank_a +
        CASE WHEN inconsistent THEN 1 ELSE 0 END;

    IF inconsistent THEN
        classification_value := 'inconsistent';
        solution_json := NULL;

    ELSIF rank_a = n THEN
        classification_value := 'unique';

        solution_array := array_fill(
            0.0::DOUBLE PRECISION,
            ARRAY[n]
        );

        FOR i IN 1..array_length(pivots, 1) LOOP
            solution_array[pivots[i]] := augmented[i][n + 1];
        END LOOP;

        solution_json := to_jsonb(solution_array);

    ELSE
        classification_value := 'infinite';
        solution_json := NULL;
    END IF;

    -- Identify non-pivot variables.
    FOR j IN 1..n LOOP
        IF NOT (j = ANY(pivots)) THEN
            free_vars := array_append(free_vars, j);
        END IF;
    END LOOP;

    -- Store RREF as a JSON array of arrays.
    rref_json := '[]'::JSONB;

    FOR i IN 1..m LOOP
        row_json := '[]'::JSONB;

        FOR j IN 1..n + 1 LOOP
            row_json := row_json || to_jsonb(augmented[i][j]);
        END LOOP;

        rref_json := rref_json || jsonb_build_array(row_json);
    END LOOP;

    -- Persist the result and update system state atomically.
    INSERT INTO solve_results (
        system_id,
        coefficient_rank,
        augmented_rank,
        classification,
        rref,
        solution,
        pivot_columns,
        free_variables
    )
    VALUES (
        requested_system_id,
        rank_a,
        rank_augmented,
        classification_value,
        rref_json,
        solution_json,
        pivots,
        free_vars
    )
    RETURNING result_id INTO result_id_value;

    UPDATE linear_systems
    SET status = 'solved',
        classification = classification_value,
        coefficient_rank = rank_a,
        augmented_rank = rank_augmented,
        solved_at = CURRENT_TIMESTAMP
    WHERE system_id = requested_system_id;

    RETURN result_id_value;
END;
$$;

-- ============================================================
-- 7. ELIGIBILITY VIEW
-- ============================================================

CREATE OR REPLACE VIEW system_analysis_report AS
SELECT
    s.system_id,
    s.system_name,
    s.status,
    s.classification,
    s.coefficient_rank,
    s.augmented_rank,
    (
        SELECT count(*)
        FROM equations e
        WHERE e.system_id = s.system_id
    ) AS equation_count,
    (
        SELECT count(*)
        FROM variables v
        WHERE v.system_id = s.system_id
    ) AS variable_count,
    CASE
        WHEN s.classification = 'unique'
            THEN 'Exactly one solution'
        WHEN s.classification = 'infinite'
            THEN 'Free variables exist'
        WHEN s.classification = 'inconsistent'
            THEN 'Contradictory equations'
        ELSE 'Not yet solved'
    END AS interpretation,
    s.created_at,
    s.solved_at
FROM linear_systems s;

-- ============================================================
-- 8. SAMPLE SYSTEMS
-- ============================================================

INSERT INTO linear_systems (
    system_name,
    description
)
VALUES
(
    'Unique solution',
    'Two independent equations with a unique solution.'
),
(
    'Infinite solutions',
    'Dependent equations with one free variable.'
),
(
    'Inconsistent system',
    'Contradictory equations with identical left sides.'
),
(
    'Overdetermined system',
    'Three equations with two variables and a consistent solution.'
),
(
    'Zero system',
    'All coefficients and constants are zero.'
);

-- Variables for each system.
INSERT INTO variables (system_id, variable_position, variable_name)
SELECT s.system_id, v.position, v.name
FROM linear_systems s
CROSS JOIN (
    VALUES (1, 'x'), (2, 'y')
) AS v(position, name);

-- Equation constants.
INSERT INTO equations (
    system_id,
    equation_position,
    right_hand_side
)
SELECT s.system_id, e.position, e.rhs
FROM linear_systems s
JOIN (
    VALUES
        ('Unique solution', 1, 5.0::DOUBLE PRECISION),
        ('Unique solution', 2, 1.0::DOUBLE PRECISION),

        ('Infinite solutions', 1, 3.0::DOUBLE PRECISION),
        ('Infinite solutions', 2, 6.0::DOUBLE PRECISION),

        ('Inconsistent system', 1, 3.0::DOUBLE PRECISION),
        ('Inconsistent system', 2, 7.0::DOUBLE PRECISION),

        ('Overdetermined system', 1, 3.0::DOUBLE PRECISION),
        ('Overdetermined system', 2, 4.0::DOUBLE PRECISION),
        ('Overdetermined system', 3, 7.0::DOUBLE PRECISION),

        ('Zero system', 1, 0.0::DOUBLE PRECISION),
        ('Zero system', 2, 0.0::DOUBLE PRECISION)
) AS e(system_name, position, rhs)
    ON e.system_name = s.system_name;

-- Coefficient records.
INSERT INTO coefficients (
    equation_id,
    variable_id,
    coefficient_value
)
SELECT
    e.equation_id,
    v.variable_id,
    c.value
FROM (
    VALUES
        ('Unique solution', 1, 1, 2.0::DOUBLE PRECISION),
        ('Unique solution', 1, 2, 1.0::DOUBLE PRECISION),
        ('Unique solution', 2, 1, 1.0::DOUBLE PRECISION),
        ('Unique solution', 2, 2, -1.0::DOUBLE PRECISION),

        ('Infinite solutions', 1, 1, 1.0::DOUBLE PRECISION),
        ('Infinite solutions', 1, 2, 2.0::DOUBLE PRECISION),
        ('Infinite solutions', 2, 1, 2.0::DOUBLE PRECISION),
        ('Infinite solutions', 2, 2, 4.0::DOUBLE PRECISION),

        ('Inconsistent system', 1, 1, 1.0::DOUBLE PRECISION),
        ('Inconsistent system', 1, 2, 2.0::DOUBLE PRECISION),
        ('Inconsistent system', 2, 1, 2.0::DOUBLE PRECISION),
        ('Inconsistent system', 2, 2, 4.0::DOUBLE PRECISION),

        ('Overdetermined system', 1, 1, 1.0::DOUBLE PRECISION),
        ('Overdetermined system', 1, 2, 1.0::DOUBLE PRECISION),
        ('Overdetermined system', 2, 1, 2.0::DOUBLE PRECISION),
        ('Overdetermined system', 2, 2, 1.0::DOUBLE PRECISION),
        ('Overdetermined system', 3, 1, 3.0::DOUBLE PRECISION),
        ('Overdetermined system', 3, 2, 2.0::DOUBLE PRECISION),

        ('Zero system', 1, 1, 0.0::DOUBLE PRECISION),
        ('Zero system', 1, 2, 0.0::DOUBLE PRECISION),
        ('Zero system', 2, 1, 0.0::DOUBLE PRECISION),
        ('Zero system', 2, 2, 0.0::DOUBLE PRECISION)
) AS c(system_name, equation_position, variable_position, value)
JOIN linear_systems s
    ON s.system_name = c.system_name
JOIN equations e
    ON e.system_id = s.system_id
   AND e.equation_position = c.equation_position
JOIN variables v
    ON v.system_id = s.system_id
   AND v.variable_position = c.variable_position;

-- ============================================================
-- 9. EXECUTE SOLVING WORKFLOW
-- ============================================================

DO $$
DECLARE
    current_id BIGINT;
BEGIN
    FOR current_id IN
        SELECT system_id
        FROM linear_systems
        ORDER BY system_id
    LOOP
        PERFORM solve_linear_system(current_id);
    END LOOP;
END;
$$;

COMMIT;

-- ============================================================
-- 10. RETRIEVAL
-- ============================================================

SELECT *
FROM system_analysis_report
ORDER BY system_id;

-- ============================================================
-- 11. RESULT DETAILS
-- ============================================================

SELECT
    s.system_name,
    r.coefficient_rank,
    r.augmented_rank,
    r.classification,
    r.rref,
    r.solution,
    r.pivot_columns,
    r.free_variables
FROM solve_results r
JOIN linear_systems s
    ON s.system_id = r.system_id
ORDER BY r.result_id;

-- ============================================================
-- 12. RANK AND CLASSIFICATION VALIDATION
-- ============================================================

SELECT
    system_name,
    coefficient_rank,
    augmented_rank,
    CASE
        WHEN classification = 'unique'
             AND coefficient_rank = augmented_rank
             AND coefficient_rank = variable_count
            THEN 'VALID UNIQUE CLASSIFICATION'

        WHEN classification = 'infinite'
             AND coefficient_rank = augmented_rank
             AND coefficient_rank < variable_count
            THEN 'VALID INFINITE CLASSIFICATION'

        WHEN classification = 'inconsistent'
             AND coefficient_rank < augmented_rank
            THEN 'VALID INCONSISTENT CLASSIFICATION'

        ELSE 'INVALID CLASSIFICATION'
    END AS validation_result
FROM system_analysis_report
WHERE classification IS NOT NULL;

-- ============================================================
-- 13. AGGREGATION
-- ============================================================

SELECT
    classification,
    count(*) AS number_of_systems,
    round(
        100.0 * count(*) /
        NULLIF((SELECT count(*) FROM linear_systems), 0),
        2
    ) AS percentage
FROM linear_systems
WHERE classification IS NOT NULL
GROUP BY classification
ORDER BY classification;

-- ============================================================
-- 14. EQUATION AND COEFFICIENT RETRIEVAL
-- ============================================================

SELECT
    s.system_name,
    e.equation_position,
    v.variable_name,
    c.coefficient_value,
    e.right_hand_side
FROM linear_systems s
JOIN equations e
    ON e.system_id = s.system_id
JOIN coefficients c
    ON c.equation_id = e.equation_id
JOIN variables v
    ON v.variable_id = c.variable_id
WHERE s.system_name = 'Unique solution'
ORDER BY e.equation_position, v.variable_position;

-- ============================================================
-- 15. DIRECT RANK CALCULATION
-- ============================================================

SELECT calculate_matrix_rank(
    ARRAY[
        ARRAY[1.0, 2.0],
        ARRAY[2.0, 4.0]
    ]::DOUBLE PRECISION[][],
    1e-10
) AS dependent_matrix_rank;

SELECT calculate_matrix_rank(
    ARRAY[
        ARRAY[1.0, 0.0],
        ARRAY[0.0, 1.0]
    ]::DOUBLE PRECISION[][],
    1e-10
) AS identity_matrix_rank;

-- ============================================================
-- 16. WORKFLOW FAILURE CASE
-- Demonstrates validation of incomplete coefficient data.
-- The exception is caught so the script remains executable.
-- ============================================================

DO $$
DECLARE
    test_id BIGINT;
    variable_id_value BIGINT;
    equation_id_value BIGINT;
BEGIN
    INSERT INTO linear_systems (
        system_name,
        description
    )
    VALUES (
        'Incomplete system validation',
        'Intentional missing coefficient test.'
    )
    RETURNING system_id INTO test_id;

    INSERT INTO variables (
        system_id,
        variable_position,
        variable_name
    )
    VALUES
        (test_id, 1, 'x'),
        (test_id, 2, 'y');

    INSERT INTO equations (
        system_id,
        equation_position,
        right_hand_side
    )
    VALUES (test_id, 1, 5)
    RETURNING equation_id INTO equation_id_value;

    SELECT variable_id
    INTO variable_id_value
    FROM variables
    WHERE system_id = test_id
      AND variable_position = 1;

    INSERT INTO coefficients (
        equation_id,
        variable_id,
        coefficient_value
    )
    VALUES (
        equation_id_value,
        variable_id_value,
        2
    );

    BEGIN
        PERFORM solve_linear_system(test_id);
        RAISE EXCEPTION 'Incomplete system was incorrectly accepted.';
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM =
                'Incomplete system was incorrectly accepted.' THEN
                RAISE;
            END IF;

            RAISE NOTICE 'Expected validation failure: %', SQLERRM;
    END;

    UPDATE linear_systems
    SET status = 'failed'
    WHERE system_id = test_id;
END;
$$;

-- ============================================================
-- 17. FINAL REPORT
-- ============================================================

SELECT
    system_name,
    status,
    classification,
    coefficient_rank,
    augmented_rank,
    created_at,
    solved_at
FROM linear_systems
ORDER BY system_id;
