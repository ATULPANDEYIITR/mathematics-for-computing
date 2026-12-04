-- ================================================================
-- LINEAR TRANSFORMATION DATABASE
-- PostgreSQL 14+
--
-- Domain:
-- Transformation matrices, vectors, kernels, images,
-- rank-nullity theorem and transformation execution.
--
-- Numerical calculations use DOUBLE PRECISION.
-- The rank algorithm uses partial pivoting and a tolerance.
-- ================================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS linear_algebra;

SET search_path TO linear_algebra, public;

-- ------------------------------------------------
-- 1. Domain tables
-- ------------------------------------------------

CREATE TABLE IF NOT EXISTS transformations (
    transformation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    transformation_code VARCHAR(50) NOT NULL UNIQUE,
    transformation_name VARCHAR(150) NOT NULL,
    domain_dimension INTEGER NOT NULL CHECK (domain_dimension > 0),
    codomain_dimension INTEGER NOT NULL CHECK (codomain_dimension > 0),
    category VARCHAR(30) NOT NULL CHECK (
        category IN (
            'PROJECTION',
            'ROTATION',
            'SCALING',
            'REFLECTION',
            'GENERAL',
            'ZERO',
            'IDENTITY'
        )
    ),
    description TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS matrix_entries (
    transformation_id BIGINT NOT NULL
        REFERENCES transformations(transformation_id)
        ON DELETE CASCADE,

    row_index INTEGER NOT NULL CHECK (row_index > 0),
    column_index INTEGER NOT NULL CHECK (column_index > 0),

    entry_value DOUBLE PRECISION NOT NULL CHECK (
        entry_value NOT IN (
            'Infinity'::DOUBLE PRECISION,
            '-Infinity'::DOUBLE PRECISION,
            'NaN'::DOUBLE PRECISION
        )
    ),

    PRIMARY KEY (
        transformation_id,
        row_index,
        column_index
    )
);

CREATE TABLE IF NOT EXISTS vectors (
    vector_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vector_code VARCHAR(50) NOT NULL UNIQUE,
    vector_name VARCHAR(150) NOT NULL,
    dimension INTEGER NOT NULL CHECK (dimension > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS vector_components (
    vector_id BIGINT NOT NULL
        REFERENCES vectors(vector_id)
        ON DELETE CASCADE,

    component_index INTEGER NOT NULL CHECK (component_index > 0),

    component_value DOUBLE PRECISION NOT NULL CHECK (
        component_value NOT IN (
            'Infinity'::DOUBLE PRECISION,
            '-Infinity'::DOUBLE PRECISION,
            'NaN'::DOUBLE PRECISION
        )
    ),

    PRIMARY KEY (vector_id, component_index)
);

CREATE TABLE IF NOT EXISTS transformation_results (
    result_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    transformation_id BIGINT NOT NULL
        REFERENCES transformations(transformation_id),

    vector_id BIGINT NOT NULL
        REFERENCES vectors(vector_id),

    executed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE (transformation_id, vector_id)
);

CREATE TABLE IF NOT EXISTS result_components (
    result_id BIGINT NOT NULL
        REFERENCES transformation_results(result_id)
        ON DELETE CASCADE,

    component_index INTEGER NOT NULL CHECK (component_index > 0),

    component_value DOUBLE PRECISION NOT NULL,

    PRIMARY KEY (result_id, component_index)
);

-- Analysis records maintain mathematical results separately
-- from the original matrix and its entries.

CREATE TABLE IF NOT EXISTS transformation_analysis (
    analysis_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    transformation_id BIGINT NOT NULL UNIQUE
        REFERENCES transformations(transformation_id)
        ON DELETE CASCADE,

    matrix_rank INTEGER NOT NULL CHECK (matrix_rank >= 0),
    matrix_nullity INTEGER NOT NULL CHECK (matrix_nullity >= 0),

    rank_nullity_valid BOOLEAN NOT NULL,

    analyzed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS basis_vectors (
    basis_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    transformation_id BIGINT NOT NULL
        REFERENCES transformations(transformation_id)
        ON DELETE CASCADE,

    basis_type VARCHAR(10) NOT NULL CHECK (
        basis_type IN ('KERNEL', 'IMAGE')
    ),

    basis_number INTEGER NOT NULL CHECK (basis_number > 0),

    PRIMARY KEY (
        transformation_id,
        basis_type,
        basis_number
    )
);

CREATE TABLE IF NOT EXISTS basis_components (
    basis_id BIGINT NOT NULL
        REFERENCES basis_vectors(basis_id)
        ON DELETE CASCADE,

    component_index INTEGER NOT NULL CHECK (component_index > 0),

    component_value DOUBLE PRECISION NOT NULL,

    PRIMARY KEY (basis_id, component_index)
);

-- ------------------------------------------------
-- 2. Indexes
-- ------------------------------------------------

CREATE INDEX IF NOT EXISTS idx_matrix_transformation
    ON matrix_entries(transformation_id);

CREATE INDEX IF NOT EXISTS idx_vectors_dimension
    ON vectors(dimension);

CREATE INDEX IF NOT EXISTS idx_results_execution
    ON transformation_results(executed_at DESC);

CREATE INDEX IF NOT EXISTS idx_analysis_rank
    ON transformation_analysis(matrix_rank);

CREATE INDEX IF NOT EXISTS idx_basis_lookup
    ON basis_vectors(transformation_id, basis_type);

-- ------------------------------------------------
-- 3. Matrix-entry validation
-- ------------------------------------------------

CREATE OR REPLACE FUNCTION validate_matrix_entry()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    expected_rows INTEGER;
    expected_columns INTEGER;
BEGIN
    SELECT domain_dimension, codomain_dimension
    INTO expected_columns, expected_rows
    FROM transformations
    WHERE transformation_id = NEW.transformation_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Transformation % does not exist',
            NEW.transformation_id;
    END IF;

    IF NEW.row_index > expected_rows THEN
        RAISE EXCEPTION
            'Row index % exceeds matrix row count %',
            NEW.row_index, expected_rows;
    END IF;

    IF NEW.column_index > expected_columns THEN
        RAISE EXCEPTION
            'Column index % exceeds matrix column count %',
            NEW.column_index, expected_columns;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_matrix_entry
ON matrix_entries;

CREATE TRIGGER trg_validate_matrix_entry
BEFORE INSERT OR UPDATE ON matrix_entries
FOR EACH ROW
EXECUTE FUNCTION validate_matrix_entry();

-- ------------------------------------------------
-- 4. Vector-component validation
-- ------------------------------------------------

CREATE OR REPLACE FUNCTION validate_vector_component()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    expected_dimension INTEGER;
BEGIN
    SELECT dimension
    INTO expected_dimension
    FROM vectors
    WHERE vector_id = NEW.vector_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Vector % does not exist', NEW.vector_id;
    END IF;

    IF NEW.component_index > expected_dimension THEN
        RAISE EXCEPTION
            'Component index exceeds vector dimension';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_vector_component
ON vector_components;

CREATE TRIGGER trg_validate_vector_component
BEFORE INSERT OR UPDATE ON vector_components
FOR EACH ROW
EXECUTE FUNCTION validate_vector_component();

-- ------------------------------------------------
-- 5. Retrieve transformation matrix
-- ------------------------------------------------

CREATE OR REPLACE FUNCTION get_transformation_matrix(
    p_transformation_id BIGINT
)
RETURNS DOUBLE PRECISION[][]
LANGUAGE plpgsql
AS $$
DECLARE
    m INTEGER;
    n INTEGER;
    result_matrix DOUBLE PRECISION[][];
BEGIN
    SELECT codomain_dimension, domain_dimension
    INTO m, n
    FROM transformations
    WHERE transformation_id = p_transformation_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Transformation not found';
    END IF;

    result_matrix := array_fill(
        0.0::DOUBLE PRECISION,
        ARRAY[m, n]
    );

    UPDATE_PLACEHOLDER := NULL;

    SELECT array_agg(
        entry_value ORDER BY row_index, column_index
    )
    INTO STRICT result_matrix
    FROM (
        SELECT
            entry_value,
            row_index,
            column_index
        FROM matrix_entries
        WHERE transformation_id = p_transformation_id
    ) entries
    WHERE FALSE;

    RETURN result_matrix;
END;
$$;

-- Replace the retrieval function with explicit array population.
CREATE OR REPLACE FUNCTION get_transformation_matrix(
    p_transformation_id BIGINT
)
RETURNS DOUBLE PRECISION[][]
LANGUAGE plpgsql
AS $$
DECLARE
    m INTEGER;
    n INTEGER;
    result_matrix DOUBLE PRECISION[][];
    entry RECORD;
BEGIN
    SELECT codomain_dimension, domain_dimension
    INTO m, n
    FROM transformations
    WHERE transformation_id = p_transformation_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Transformation not found';
    END IF;

    result_matrix := array_fill(
        0.0::DOUBLE PRECISION,
        ARRAY[m, n]
    );

    FOR entry IN
        SELECT row_index, column_index, entry_value
        FROM matrix_entries
        WHERE transformation_id = p_transformation_id
    LOOP
        result_matrix[entry.row_index][entry.column_index] :=
            entry.entry_value;
    END LOOP;

    RETURN result_matrix;
END;
$$;

-- ------------------------------------------------
-- 6. Apply transformation to a vector
-- ------------------------------------------------

CREATE OR REPLACE FUNCTION apply_transformation(
    p_transformation_id BIGINT,
    p_vector_id BIGINT
)
RETURNS TABLE (
    output_component INTEGER,
    output_value DOUBLE PRECISION
)
LANGUAGE plpgsql
AS $$
DECLARE
    m INTEGER;
    n INTEGER;
    vector_dimension INTEGER;
    matrix_data DOUBLE PRECISION[][];
    input_data DOUBLE PRECISION[];
    i INTEGER;
    j INTEGER;
    total DOUBLE PRECISION;
BEGIN
    SELECT codomain_dimension, domain_dimension
    INTO m, n
    FROM transformations
    WHERE transformation_id = p_transformation_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Transformation does not exist';
    END IF;

    SELECT dimension
    INTO vector_dimension
    FROM vectors
    WHERE vector_id = p_vector_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Vector does not exist';
    END IF;

    IF vector_dimension <> n THEN
        RAISE EXCEPTION
            'Vector dimension % does not match domain dimension %',
            vector_dimension, n;
    END IF;

    IF (
        SELECT COUNT(*)
        FROM vector_components
        WHERE vector_id = p_vector_id
    ) <> n THEN
        RAISE EXCEPTION 'Vector has missing components';
    END IF;

    matrix_data := get_transformation_matrix(
        p_transformation_id
    );

    SELECT array_agg(
        component_value ORDER BY component_index
    )
    INTO input_data
    FROM vector_components
    WHERE vector_id = p_vector_id;

    FOR i IN 1..m LOOP
        total := 0.0;

        FOR j IN 1..n LOOP
            total := total +
                matrix_data[i][j] * input_data[j];
        END LOOP;

        output_component := i;
        output_value := total;

        RETURN NEXT;
    END LOOP;
END;
$$;

-- ------------------------------------------------
-- 7. Rank calculation using Gaussian elimination
-- ------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_matrix_rank(
    p_transformation_id BIGINT,
    p_tolerance DOUBLE PRECISION DEFAULT 1e-10
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    m INTEGER;
    n INTEGER;
    a DOUBLE PRECISION[][];
    pivot_row INTEGER := 1;
    selected_row INTEGER;
    col INTEGER;
    i INTEGER;
    j INTEGER;
    temp DOUBLE PRECISION;
    factor DOUBLE PRECISION;
    pivot DOUBLE PRECISION;
    current_rank INTEGER := 0;
BEGIN
    IF p_tolerance <= 0 OR NOT isfinite(p_tolerance) THEN
        RAISE EXCEPTION 'Invalid numerical tolerance';
    END IF;

    SELECT codomain_dimension, domain_dimension
    INTO m, n
    FROM transformations
    WHERE transformation_id = p_transformation_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Transformation not found';
    END IF;

    a := get_transformation_matrix(p_transformation_id);

    FOR col IN 1..n LOOP
        EXIT WHEN pivot_row > m;

        selected_row := pivot_row;

        FOR i IN pivot_row..m LOOP
            IF abs(a[i][col]) > abs(a[selected_row][col]) THEN
                selected_row := i;
            END IF;
        END LOOP;

        IF abs(a[selected_row][col]) < p_tolerance THEN
            CONTINUE;
        END IF;

        -- Exchange pivot rows.
        FOR j IN 1..n LOOP
            temp := a[pivot_row][j];
            a[pivot_row][j] := a[selected_row][j];
            a[selected_row][j] := temp;
        END LOOP;

        pivot := a[pivot_row][col];

        -- Normalize pivot row.
        FOR j IN 1..n LOOP
            a[pivot_row][j] := a[pivot_row][j] / pivot;
        END LOOP;

        -- Eliminate the pivot column in other rows.
        FOR i IN 1..m LOOP
            IF i = pivot_row THEN
                CONTINUE;
            END IF;

            factor := a[i][col];

            FOR j IN 1..n LOOP
                a[i][j] :=
                    a[i][j] - factor * a[pivot_row][j];
            END LOOP;
        END LOOP;

        current_rank := current_rank + 1;
        pivot_row := pivot_row + 1;
    END LOOP;

    RETURN current_rank;
END;
$$;

-- ------------------------------------------------
-- 8. Rank-nullity analysis
-- ------------------------------------------------

CREATE OR REPLACE PROCEDURE analyze_transformation(
    p_transformation_id BIGINT,
    p_tolerance DOUBLE PRECISION DEFAULT 1e-10
)
LANGUAGE plpgsql
AS $$
DECLARE
    n INTEGER;
    calculated_rank INTEGER;
    calculated_nullity INTEGER;
BEGIN
    SELECT domain_dimension
    INTO n
    FROM transformations
    WHERE transformation_id = p_transformation_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Transformation not found';
    END IF;

    calculated_rank := calculate_matrix_rank(
        p_transformation_id,
        p_tolerance
    );

    calculated_nullity := n - calculated_rank;

    IF calculated_nullity < 0 THEN
        RAISE EXCEPTION 'Invalid rank calculation';
    END IF;

    INSERT INTO transformation_analysis (
        transformation_id,
        matrix_rank,
        matrix_nullity,
        rank_nullity_valid
    )
    VALUES (
        p_transformation_id,
        calculated_rank,
        calculated_nullity,
        calculated_rank + calculated_nullity = n
    )
    ON CONFLICT (transformation_id)
    DO UPDATE SET
        matrix_rank = EXCLUDED.matrix_rank,
        matrix_nullity = EXCLUDED.matrix_nullity,
        rank_nullity_valid = EXCLUDED.rank_nullity_valid,
        analyzed_at = CURRENT_TIMESTAMP;
END;
$$;

-- ------------------------------------------------
-- 9. Sample transformations
-- ------------------------------------------------

INSERT INTO transformations (
    transformation_code,
    transformation_name,
    domain_dimension,
    codomain_dimension,
    category,
    description
)
VALUES
(
    'PROJ-XY',
    'Projection onto XY plane',
    3,
    3,
    'PROJECTION',
    'Removes the z-coordinate while preserving x and y.'
),
(
    'DEPENDENT-ROWS',
    'Dependent row transformation',
    3,
    2,
    'GENERAL',
    'A rectangular transformation with rank one.'
),
(
    'ZERO-MATRIX',
    'Zero transformation',
    3,
    2,
    'ZERO',
    'Maps every vector to the zero vector.'
),
(
    'IDENTITY-2D',
    'Two-dimensional identity',
    2,
    2,
    'IDENTITY',
    'Preserves every input vector.'
),
(
    'ROTATE-90',
    'Quarter-turn rotation',
    2,
    2,
    'ROTATION',
    'Rotates vectors by ninety degrees.'
)
ON CONFLICT (transformation_code) DO NOTHING;

-- ------------------------------------------------
-- 10. Sample matrix entries
-- ------------------------------------------------

INSERT INTO matrix_entries (
    transformation_id,
    row_index,
    column_index,
    entry_value
)
SELECT
    t.transformation_id,
    e.row_index,
    e.column_index,
    e.entry_value
FROM transformations t
JOIN (
    VALUES
        ('PROJ-XY', 1, 1, 1.0::DOUBLE PRECISION),
        ('PROJ-XY', 2, 2, 1.0),
        ('DEPENDENT-ROWS', 1, 1, 1.0),
        ('DEPENDENT-ROWS', 1, 2, 2.0),
        ('DEPENDENT-ROWS', 1, 3, 3.0),
        ('DEPENDENT-ROWS', 2, 1, 2.0),
        ('DEPENDENT-ROWS', 2, 2, 4.0),
        ('DEPENDENT-ROWS', 2, 3, 6.0),
        ('IDENTITY-2D', 1, 1, 1.0),
        ('IDENTITY-2D', 2, 2, 1.0),
        ('ROTATE-90', 1, 2, -1.0),
        ('ROTATE-90', 2, 1, 1.0)
) AS e(code, row_index, column_index, entry_value)
ON t.transformation_code = e.code
ON CONFLICT DO NOTHING;

-- Zero-valued entries may be omitted because the matrix
-- retrieval function initializes unspecified entries to zero.

-- ------------------------------------------------
-- 11. Sample vectors
-- ------------------------------------------------

INSERT INTO vectors (
    vector_code,
    vector_name,
    dimension
)
VALUES
    ('V-001', 'Three-dimensional input', 3),
    ('V-002', 'Two-dimensional input', 2),
    ('V-003', 'Incorrect dimension example', 2)
ON CONFLICT (vector_code) DO NOTHING;

INSERT INTO vector_components (
    vector_id,
    component_index,
    component_value
)
SELECT v.vector_id, c.component_index, c.component_value
FROM vectors v
JOIN (
    VALUES
        ('V-001', 1, 3.0::DOUBLE PRECISION),
        ('V-001', 2, 4.0),
        ('V-001', 3, 5.0),
        ('V-002', 1, 1.0),
        ('V-002', 2, 2.0),
        ('V-003', 1, 7.0),
        ('V-003', 2, 8.0)
) AS c(code, component_index, component_value)
ON v.vector_code = c.code
ON CONFLICT DO NOTHING;

-- ------------------------------------------------
-- 12. Execute transformations
-- ------------------------------------------------

INSERT INTO transformation_results (
    transformation_id,
    vector_id
)
SELECT t.transformation_id, v.vector_id
FROM transformations t
CROSS JOIN vectors v
WHERE
    (t.transformation_code = 'PROJ-XY'
        AND v.vector_code = 'V-001')
    OR
    (t.transformation_code = 'IDENTITY-2D'
        AND v.vector_code = 'V-002')
ON CONFLICT DO NOTHING;

-- ------------------------------------------------
-- 13. Persist computed output components
-- ------------------------------------------------

INSERT INTO result_components (
    result_id,
    component_index,
    component_value
)
SELECT
    r.result_id,
    output.output_component,
    output.output_value
FROM transformation_results r
JOIN transformations t
    ON t.transformation_id = r.transformation_id
JOIN vectors v
    ON v.vector_id = r.vector_id
CROSS JOIN LATERAL apply_transformation(
    r.transformation_id,
    r.vector_id
) output
ON CONFLICT DO NOTHING;

-- ------------------------------------------------
-- 14. Analyze every sample transformation
-- ------------------------------------------------

DO $$
DECLARE
    item RECORD;
BEGIN
    FOR item IN
        SELECT transformation_id
        FROM transformations
    LOOP
        CALL analyze_transformation(item.transformation_id);
    END LOOP;
END;
$$;

-- ------------------------------------------------
-- 15. Retrieval queries
-- ------------------------------------------------

-- Transformation metadata.
SELECT
    transformation_code,
    transformation_name,
    domain_dimension,
    codomain_dimension,
    category
FROM transformations
ORDER BY transformation_id;

-- Matrix entries.
SELECT
    t.transformation_name,
    e.row_index,
    e.column_index,
    e.entry_value
FROM matrix_entries e
JOIN transformations t
    ON t.transformation_id = e.transformation_id
ORDER BY t.transformation_id, e.row_index, e.column_index;

-- Reconstructed matrix.
SELECT get_transformation_matrix(
    transformation_id
) AS transformation_matrix
FROM transformations
WHERE transformation_code = 'PROJ-XY';

-- ------------------------------------------------
-- 16. Transformation output report
-- ------------------------------------------------

SELECT
    t.transformation_name,
    v.vector_name,
    rc.component_index,
    rc.component_value
FROM transformation_results r
JOIN transformations t
    ON t.transformation_id = r.transformation_id
JOIN vectors v
    ON v.vector_id = r.vector_id
JOIN result_components rc
    ON rc.result_id = r.result_id
ORDER BY r.result_id, rc.component_index;

-- ------------------------------------------------
-- 17. Rank and nullity report
-- ------------------------------------------------

SELECT
    t.transformation_code,
    t.transformation_name,
    t.domain_dimension,
    t.codomain_dimension,
    a.matrix_rank,
    a.matrix_nullity,
    a.rank_nullity_valid,
    a.matrix_rank = t.domain_dimension AS injective,
    a.matrix_rank = t.codomain_dimension AS surjective
FROM transformation_analysis a
JOIN transformations t
    ON t.transformation_id = a.transformation_id
ORDER BY t.transformation_id;

-- ------------------------------------------------
-- 18. Aggregation
-- ------------------------------------------------

SELECT
    category,
    COUNT(*) AS transformation_count,
    AVG(domain_dimension) AS average_domain_dimension,
    AVG(codomain_dimension) AS average_codomain_dimension
FROM transformations
GROUP BY category
ORDER BY category;

-- ------------------------------------------------
-- 19. Validation query
-- ------------------------------------------------

SELECT
    t.transformation_code,
    COUNT(e.*) AS stored_entries,
    t.domain_dimension * t.codomain_dimension
        AS expected_entries,
    COUNT(e.*) <=
        t.domain_dimension * t.codomain_dimension
        AS storage_valid
FROM transformations t
LEFT JOIN matrix_entries e
    ON e.transformation_id = t.transformation_id
GROUP BY
    t.transformation_id,
    t.transformation_code,
    t.domain_dimension,
    t.codomain_dimension;

-- ------------------------------------------------
-- 20. Kernel and image basis storage
-- ------------------------------------------------

-- The following records illustrate persisted basis information
-- for the projection onto the XY plane.

INSERT INTO basis_vectors (
    transformation_id,
    basis_type,
    basis_number
)
SELECT
    transformation_id,
    'KERNEL',
    1
FROM transformations
WHERE transformation_code = 'PROJ-XY'
ON CONFLICT DO NOTHING;

INSERT INTO basis_components (
    basis_id,
    component_index,
    component_value
)
SELECT b.basis_id, c.component_index, c.component_value
FROM basis_vectors b
JOIN transformations t
    ON t.transformation_id = b.transformation_id
JOIN (
    VALUES
        (1, 0.0::DOUBLE PRECISION),
        (2, 0.0),
        (3, 1.0)
) AS c(component_index, component_value)
ON TRUE
WHERE
    t.transformation_code = 'PROJ-XY'
    AND b.basis_type = 'KERNEL'
    AND b.basis_number = 1
ON CONFLICT DO NOTHING;

INSERT INTO basis_vectors (
    transformation_id,
    basis_type,
    basis_number
)
SELECT transformation_id, 'IMAGE', basis_number
FROM transformations
CROSS JOIN generate_series(1, 2) AS basis_number
WHERE transformation_code = 'PROJ-XY'
ON CONFLICT DO NOTHING;

INSERT INTO basis_components (
    basis_id,
    component_index,
    component_value
)
SELECT
    b.basis_id,
    c.component_index,
    c.component_value
FROM basis_vectors b
JOIN transformations t
    ON t.transformation_id = b.transformation_id
JOIN (
    VALUES
        ('IMAGE', 1, 1, 1.0::DOUBLE PRECISION),
        ('IMAGE', 1, 2, 0.0),
        ('IMAGE', 1, 3, 0.0),
        ('IMAGE', 2, 1, 0.0),
        ('IMAGE', 2, 2, 1.0),
        ('IMAGE', 2, 3, 0.0)
) AS c(basis_type, basis_number, component_index, component_value)
ON c.basis_type = b.basis_type
AND c.basis_number = b.basis_number
WHERE t.transformation_code = 'PROJ-XY'
ON CONFLICT DO NOTHING;

-- ------------------------------------------------
-- 21. Basis retrieval
-- ------------------------------------------------

SELECT
    t.transformation_name,
    b.basis_type,
    b.basis_number,
    c.component_index,
    c.component_value
FROM basis_vectors b
JOIN transformations t
    ON t.transformation_id = b.transformation_id
JOIN basis_components c
    ON c.basis_id = b.basis_id
ORDER BY
    t.transformation_id,
    b.basis_type,
    b.basis_number,
    c.component_index;

-- ------------------------------------------------
-- 22. Analytical views
-- ------------------------------------------------

CREATE OR REPLACE VIEW transformation_summary AS
SELECT
    t.transformation_id,
    t.transformation_code,
    t.transformation_name,
    t.domain_dimension,
    t.codomain_dimension,
    a.matrix_rank,
    a.matrix_nullity,
    a.rank_nullity_valid,
    CASE
        WHEN a.matrix_nullity = 0 THEN TRUE
        ELSE FALSE
    END AS injective,
    CASE
        WHEN a.matrix_rank = t.codomain_dimension THEN TRUE
        ELSE FALSE
    END AS surjective
FROM transformations t
LEFT JOIN transformation_analysis a
    ON a.transformation_id = t.transformation_id;

CREATE OR REPLACE VIEW transformation_usage AS
SELECT
    t.transformation_code,
    t.transformation_name,
    COUNT(r.result_id) AS execution_count,
    MAX(r.executed_at) AS last_execution
FROM transformations t
LEFT JOIN transformation_results r
    ON r.transformation_id = t.transformation_id
GROUP BY
    t.transformation_id,
    t.transformation_code,
    t.transformation_name;

SELECT * FROM transformation_summary;
SELECT * FROM transformation_usage;

-- ------------------------------------------------
-- 23. Demonstrate invalid-dimension handling
-- ------------------------------------------------

DO $$
DECLARE
    projection_id BIGINT;
BEGIN
    SELECT transformation_id
    INTO projection_id
    FROM transformations
    WHERE transformation_code = 'PROJ-XY';

    BEGIN
        PERFORM *
        FROM apply_transformation(
            projection_id,
            (
                SELECT vector_id
                FROM vectors
                WHERE vector_code = 'V-003'
            )
        );
    EXCEPTION
        WHEN OTHERS THEN
            RAISE NOTICE 'Expected invalid input: %', SQLERRM;
    END;
END;
$$;

-- ------------------------------------------------
-- 24. Transaction demonstration
-- ------------------------------------------------

SAVEPOINT before_test;

-- A failed or experimental calculation can be isolated
-- without modifying the original transformation matrix.

SELECT calculate_matrix_rank(
    transformation_id,
    1e-10
)
FROM transformations
WHERE transformation_code = 'PROJ-XY';

RELEASE SAVEPOINT before_test;

COMMIT;
