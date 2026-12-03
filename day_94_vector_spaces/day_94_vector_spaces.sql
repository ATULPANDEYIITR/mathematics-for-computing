-- ============================================================
-- VECTOR SPACES: BASIS, DIMENSION, SPAN AND INDEPENDENCE
-- PostgreSQL 15+
--
-- Relational model for vector spaces and their generators.
-- Numerical calculations use double precision and tolerance.
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS linear_algebra;

SET search_path TO linear_algebra, public;

-- ------------------------------------------------------------
-- 1. Domain tables
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS vector_spaces (
    space_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    space_name VARCHAR(150) NOT NULL UNIQUE,
    ambient_dimension INTEGER NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT positive_ambient_dimension
        CHECK (ambient_dimension > 0)
);

CREATE TABLE IF NOT EXISTS vectors (
    vector_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    space_id BIGINT NOT NULL
        REFERENCES vector_spaces(space_id) ON DELETE CASCADE,
    vector_name VARCHAR(150) NOT NULL,
    coordinates DOUBLE PRECISION[] NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT unique_vector_name
        UNIQUE (space_id, vector_name),
    CONSTRAINT nonempty_coordinates
        CHECK (cardinality(coordinates) > 0)
);

CREATE TABLE IF NOT EXISTS basis_members (
    space_id BIGINT NOT NULL
        REFERENCES vector_spaces(space_id) ON DELETE CASCADE,
    vector_id BIGINT NOT NULL
        REFERENCES vectors(vector_id) ON DELETE CASCADE,
    basis_position INTEGER NOT NULL CHECK (basis_position > 0),
    PRIMARY KEY (space_id, vector_id),
    UNIQUE (space_id, basis_position)
);

CREATE TABLE IF NOT EXISTS span_queries (
    query_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    space_id BIGINT NOT NULL
        REFERENCES vector_spaces(space_id) ON DELETE CASCADE,
    target_coordinates DOUBLE PRECISION[] NOT NULL,
    belongs_to_span BOOLEAN,
    evaluated_at TIMESTAMPTZ,
    CONSTRAINT nonempty_target
        CHECK (cardinality(target_coordinates) > 0)
);

CREATE INDEX IF NOT EXISTS idx_vectors_space
    ON vectors(space_id);

CREATE INDEX IF NOT EXISTS idx_basis_position
    ON basis_members(space_id, basis_position);

CREATE INDEX IF NOT EXISTS idx_span_queries_space
    ON span_queries(space_id, evaluated_at DESC);

-- ------------------------------------------------------------
-- 2. Coordinate validation
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_vector_coordinates()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    expected_dimension INTEGER;
    actual_dimension INTEGER;
    coordinate DOUBLE PRECISION;
BEGIN
    SELECT ambient_dimension
    INTO expected_dimension
    FROM vector_spaces
    WHERE space_id = NEW.space_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Vector space % does not exist', NEW.space_id;
    END IF;

    actual_dimension := cardinality(NEW.coordinates);

    IF actual_dimension <> expected_dimension THEN
        RAISE EXCEPTION
            'Expected % coordinates, received %',
            expected_dimension, actual_dimension;
    END IF;

    IF array_ndims(NEW.coordinates) <> 1 THEN
        RAISE EXCEPTION 'Coordinates must be a one-dimensional array';
    END IF;

    FOREACH coordinate IN ARRAY NEW.coordinates LOOP
        IF coordinate IS NULL
           OR coordinate = 'Infinity'::DOUBLE PRECISION
           OR coordinate = '-Infinity'::DOUBLE PRECISION
           OR coordinate = 'NaN'::DOUBLE PRECISION THEN
            RAISE EXCEPTION 'Coordinates must be finite non-null numbers';
        END IF;
    END LOOP;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_vector ON vectors;

CREATE TRIGGER trg_validate_vector
BEFORE INSERT OR UPDATE OF space_id, coordinates
ON vectors
FOR EACH ROW
EXECUTE FUNCTION validate_vector_coordinates();

CREATE OR REPLACE FUNCTION validate_basis_member()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    vector_space_id BIGINT;
BEGIN
    SELECT space_id
    INTO vector_space_id
    FROM vectors
    WHERE vector_id = NEW.vector_id;

    IF NOT FOUND OR vector_space_id <> NEW.space_id THEN
        RAISE EXCEPTION
            'Basis vector must belong to the same vector space';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_basis_member ON basis_members;

CREATE TRIGGER trg_validate_basis_member
BEFORE INSERT OR UPDATE
ON basis_members
FOR EACH ROW
EXECUTE FUNCTION validate_basis_member();

-- ------------------------------------------------------------
-- 3. Matrix construction
-- Vectors are represented as columns.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION vector_matrix(
    p_space_id BIGINT,
    p_vector_ids BIGINT[] DEFAULT NULL
)
RETURNS DOUBLE PRECISION[][]
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    dimension INTEGER;
    selected_count INTEGER;
    matrix DOUBLE PRECISION[][];
    r INTEGER;
    c INTEGER;
    coordinate_values DOUBLE PRECISION[];
    vector_record RECORD;
    vector_index INTEGER := 0;
BEGIN
    SELECT ambient_dimension
    INTO dimension
    FROM vector_spaces
    WHERE space_id = p_space_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unknown vector space %', p_space_id;
    END IF;

    IF p_vector_ids IS NULL THEN
        SELECT count(*)::INTEGER
        INTO selected_count
        FROM vectors
        WHERE space_id = p_space_id;
    ELSE
        SELECT count(*)::INTEGER
        INTO selected_count
        FROM vectors
        WHERE space_id = p_space_id
          AND vector_id = ANY(p_vector_ids);

        IF selected_count <> cardinality(p_vector_ids) THEN
            RAISE EXCEPTION
                'One or more vector IDs are invalid or duplicated';
        END IF;
    END IF;

    IF selected_count = 0 THEN
        RETURN ARRAY[]::DOUBLE PRECISION[][];
    END IF;

    matrix := array_fill(
        0.0::DOUBLE PRECISION,
        ARRAY[dimension, selected_count]
    );

    FOR vector_record IN
        SELECT vector_id, coordinates
        FROM vectors
        WHERE space_id = p_space_id
          AND (
              p_vector_ids IS NULL
              OR vector_id = ANY(p_vector_ids)
          )
        ORDER BY vector_id
    LOOP
        vector_index := vector_index + 1;

        FOR r IN 1..dimension LOOP
            matrix[r][vector_index] :=
                vector_record.coordinates[r];
        END LOOP;
    END LOOP;

    RETURN matrix;
END;
$$;

-- ------------------------------------------------------------
-- 4. Gaussian elimination and matrix rank
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION matrix_rank(
    p_matrix DOUBLE PRECISION[][],
    p_tolerance DOUBLE PRECISION DEFAULT 1e-10
)
RETURNS INTEGER
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    row_count INTEGER;
    column_count INTEGER;
    pivot_row INTEGER := 1;
    pivot_column INTEGER;
    selected_row INTEGER;
    r INTEGER;
    c INTEGER;
    factor DOUBLE PRECISION;
    pivot_value DOUBLE PRECISION;
    temporary DOUBLE PRECISION;
    result_rank INTEGER := 0;
BEGIN
    IF p_tolerance <= 0 OR p_tolerance >= 1 THEN
        RAISE EXCEPTION 'Tolerance must be between 0 and 1';
    END IF;

    IF p_matrix IS NULL OR cardinality(p_matrix) = 0 THEN
        RETURN 0;
    END IF;

    row_count := array_length(p_matrix, 1);
    column_count := array_length(p_matrix, 2);

    IF row_count IS NULL OR column_count IS NULL THEN
        RETURN 0;
    END IF;

    IF array_ndims(p_matrix) <> 2 THEN
        RAISE EXCEPTION 'Matrix must be two-dimensional';
    END IF;

    FOR r IN 1..row_count LOOP
        FOR c IN 1..column_count LOOP
            IF p_matrix[r][c] IS NULL
               OR p_matrix[r][c] = 'Infinity'::DOUBLE PRECISION
               OR p_matrix[r][c] = '-Infinity'::DOUBLE PRECISION
               OR p_matrix[r][c] = 'NaN'::DOUBLE PRECISION THEN
                RAISE EXCEPTION 'Matrix contains invalid values';
            END IF;
        END LOOP;
    END LOOP;

    FOR pivot_column IN 1..column_count LOOP
        EXIT WHEN pivot_row > row_count;

        selected_row := pivot_row;

        FOR r IN pivot_row..row_count LOOP
            IF abs(p_matrix[r][pivot_column]) >
               abs(p_matrix[selected_row][pivot_column]) THEN
                selected_row := r;
            END IF;
        END LOOP;

        IF abs(p_matrix[selected_row][pivot_column]) <= p_tolerance THEN
            CONTINUE;
        END IF;

        -- Partial pivoting improves numerical stability.
        IF selected_row <> pivot_row THEN
            FOR c IN 1..column_count LOOP
                temporary := p_matrix[pivot_row][c];
                p_matrix[pivot_row][c] := p_matrix[selected_row][c];
                p_matrix[selected_row][c] := temporary;
            END LOOP;
        END IF;

        pivot_value := p_matrix[pivot_row][pivot_column];

        FOR r IN pivot_row + 1..row_count LOOP
            factor := p_matrix[r][pivot_column] / pivot_value;

            FOR c IN pivot_column..column_count LOOP
                p_matrix[r][c] :=
                    p_matrix[r][c] - factor * p_matrix[pivot_row][c];
            END LOOP;
        END LOOP;

        result_rank := result_rank + 1;
        pivot_row := pivot_row + 1;
    END LOOP;

    RETURN result_rank;
END;
$$;

CREATE OR REPLACE FUNCTION vector_space_dimension(
    p_space_id BIGINT,
    p_vector_ids BIGINT[] DEFAULT NULL
)
RETURNS INTEGER
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    RETURN matrix_rank(vector_matrix(p_space_id, p_vector_ids));
END;
$$;

-- ------------------------------------------------------------
-- 5. Linear independence
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION vectors_are_independent(
    p_space_id BIGINT,
    p_vector_ids BIGINT[],
    p_tolerance DOUBLE PRECISION DEFAULT 1e-10
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    vector_count INTEGER;
    calculated_rank INTEGER;
BEGIN
    IF p_vector_ids IS NULL THEN
        RAISE EXCEPTION 'Vector ID array cannot be null';
    END IF;

    vector_count := cardinality(p_vector_ids);

    IF vector_count = 0 THEN
        RETURN TRUE;
    END IF;

    calculated_rank := matrix_rank(
        vector_matrix(p_space_id, p_vector_ids),
        p_tolerance
    );

    RETURN calculated_rank = vector_count;
END;
$$;

-- ------------------------------------------------------------
-- 6. Span membership
-- rank(A) = rank([A | target]) means target is in the span.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION vector_belongs_to_span(
    p_space_id BIGINT,
    p_vector_ids BIGINT[],
    p_target DOUBLE PRECISION[],
    p_tolerance DOUBLE PRECISION DEFAULT 1e-10
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    dimension INTEGER;
    original_matrix DOUBLE PRECISION[][];
    augmented_matrix DOUBLE PRECISION[][];
    original_count INTEGER;
    original_rank INTEGER;
    augmented_rank INTEGER;
    r INTEGER;
    c INTEGER;
BEGIN
    SELECT ambient_dimension
    INTO dimension
    FROM vector_spaces
    WHERE space_id = p_space_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unknown vector space';
    END IF;

    IF cardinality(p_target) <> dimension
       OR array_ndims(p_target) <> 1 THEN
        RAISE EXCEPTION 'Target coordinate dimension mismatch';
    END IF;

    FOR r IN 1..dimension LOOP
        IF p_target[r] IS NULL
           OR p_target[r] = 'Infinity'::DOUBLE PRECISION
           OR p_target[r] = '-Infinity'::DOUBLE PRECISION
           OR p_target[r] = 'NaN'::DOUBLE PRECISION THEN
            RAISE EXCEPTION 'Target coordinates must be finite';
        END IF;
    END LOOP;

    original_matrix := vector_matrix(p_space_id, p_vector_ids);

    original_count := CASE
        WHEN p_vector_ids IS NULL THEN 0
        ELSE cardinality(p_vector_ids)
    END;

    original_rank := matrix_rank(original_matrix, p_tolerance);

    augmented_matrix := array_fill(
        0.0::DOUBLE PRECISION,
        ARRAY[dimension, original_count + 1]
    );

    IF original_count > 0 THEN
        FOR r IN 1..dimension LOOP
            FOR c IN 1..original_count LOOP
                augmented_matrix[r][c] := original_matrix[r][c];
            END LOOP;
        END LOOP;
    END IF;

    FOR r IN 1..dimension LOOP
        augmented_matrix[r][original_count + 1] := p_target[r];
    END LOOP;

    augmented_rank := matrix_rank(augmented_matrix, p_tolerance);

    RETURN original_rank = augmented_rank;
END;
$$;

-- ------------------------------------------------------------
-- 7. Basis extraction
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION extract_basis(
    p_space_id BIGINT,
    p_vector_ids BIGINT[] DEFAULT NULL
)
RETURNS TABLE (
    vector_id BIGINT,
    basis_position INTEGER
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    candidate RECORD;
    selected BIGINT[] := ARRAY[]::BIGINT[];
    old_rank INTEGER := 0;
    new_rank INTEGER;
BEGIN
    FOR candidate IN
        SELECT v.vector_id
        FROM vectors v
        WHERE v.space_id = p_space_id
          AND (
              p_vector_ids IS NULL
              OR v.vector_id = ANY(p_vector_ids)
          )
        ORDER BY v.vector_id
    LOOP
        new_rank := vector_space_dimension(
            p_space_id,
            selected || candidate.vector_id
        );

        IF new_rank > old_rank THEN
            selected := selected || candidate.vector_id;
            old_rank := new_rank;

            vector_id := candidate.vector_id;
            basis_position := old_rank;

            RETURN NEXT;
        END IF;
    END LOOP;
END;
$$;

-- ------------------------------------------------------------
-- 8. Sample vector spaces
-- ------------------------------------------------------------

INSERT INTO vector_spaces (
    space_name,
    ambient_dimension,
    description
)
VALUES
(
    'R3',
    3,
    'Three-dimensional real coordinate space'
),
(
    'Plane_R3',
    3,
    'Plane spanned by (1,0,1) and (0,1,1)'
),
(
    'R2',
    2,
    'Two-dimensional real coordinate space'
)
ON CONFLICT (space_name) DO NOTHING;

-- Sample vectors are inserted only once.
INSERT INTO vectors (space_id, vector_name, coordinates)
SELECT s.space_id, sample.vector_name, sample.coordinates
FROM (
    VALUES
        ('R3', 'e1', ARRAY[1.0, 0.0, 0.0]::DOUBLE PRECISION[]),
        ('R3', 'e2', ARRAY[0.0, 1.0, 0.0]::DOUBLE PRECISION[]),
        ('R3', 'e3', ARRAY[0.0, 0.0, 1.0]::DOUBLE PRECISION[]),
        ('R3', 'double_e1', ARRAY[2.0, 0.0, 0.0]::DOUBLE PRECISION[]),
        ('Plane_R3', 'u', ARRAY[1.0, 0.0, 1.0]::DOUBLE PRECISION[]),
        ('Plane_R3', 'v', ARRAY[0.0, 1.0, 1.0]::DOUBLE PRECISION[]),
        ('Plane_R3', 'u_plus_v', ARRAY[1.0, 1.0, 2.0]::DOUBLE PRECISION[]),
        ('R2', 'a', ARRAY[1.0, 0.0]::DOUBLE PRECISION[]),
        ('R2', 'b', ARRAY[0.0, 1.0]::DOUBLE PRECISION[])
) AS sample(space_name, vector_name, coordinates)
JOIN vector_spaces s ON s.space_name = sample.space_name
ON CONFLICT (space_id, vector_name) DO NOTHING;

-- ------------------------------------------------------------
-- 9. Views
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW vector_space_statistics AS
SELECT
    s.space_id,
    s.space_name,
    s.ambient_dimension,
    COUNT(v.vector_id)::INTEGER AS generator_count,
    COALESCE(
        matrix_rank(vector_matrix(s.space_id)),
        0
    ) AS dimension,
    (
        COALESCE(matrix_rank(vector_matrix(s.space_id)), 0)
        = s.ambient_dimension
    ) AS spans_ambient_space
FROM vector_spaces s
LEFT JOIN vectors v ON v.space_id = s.space_id
GROUP BY s.space_id, s.space_name, s.ambient_dimension;

CREATE OR REPLACE VIEW basis_report AS
SELECT
    s.space_name,
    b.basis_position,
    v.vector_name,
    v.coordinates
FROM basis_members b
JOIN vectors v ON v.vector_id = b.vector_id
JOIN vector_spaces s ON s.space_id = b.space_id;

-- ------------------------------------------------------------
-- 10. Sample basis assignment
-- ------------------------------------------------------------

INSERT INTO basis_members (space_id, vector_id, basis_position)
SELECT s.space_id, v.vector_id, sample.position
FROM (
    VALUES
        ('R3', 'e1', 1),
        ('R3', 'e2', 2),
        ('R3', 'e3', 3),
        ('Plane_R3', 'u', 1),
        ('Plane_R3', 'v', 2),
        ('R2', 'a', 1),
        ('R2', 'b', 2)
) AS sample(space_name, vector_name, position)
JOIN vector_spaces s ON s.space_name = sample.space_name
JOIN vectors v
    ON v.space_id = s.space_id
   AND v.vector_name = sample.vector_name
ON CONFLICT DO NOTHING;

-- ------------------------------------------------------------
-- 11. Span evaluation procedure
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE evaluate_span_query(
    p_query_id BIGINT,
    p_vector_ids BIGINT[]
)
LANGUAGE plpgsql
AS $$
DECLARE
    query_record RECORD;
    evaluation BOOLEAN;
BEGIN
    SELECT space_id, target_coordinates
    INTO query_record
    FROM span_queries
    WHERE query_id = p_query_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Span query % does not exist', p_query_id;
    END IF;

    evaluation := vector_belongs_to_span(
        query_record.space_id,
        p_vector_ids,
        query_record.target_coordinates
    );

    UPDATE span_queries
    SET belongs_to_span = evaluation,
        evaluated_at = CURRENT_TIMESTAMP
    WHERE query_id = p_query_id;
END;
$$;

-- ------------------------------------------------------------
-- 12. Retrieval and mathematical evaluation
-- ------------------------------------------------------------

-- List all vectors and their coordinates.
SELECT
    s.space_name,
    v.vector_id,
    v.vector_name,
    v.coordinates
FROM vector_spaces s
JOIN vectors v ON v.space_id = s.space_id
ORDER BY s.space_name, v.vector_id;

-- Calculate the dimension of each generated span.
SELECT *
FROM vector_space_statistics
ORDER BY space_name;

-- Check whether R3 standard basis is independent.
SELECT vectors_are_independent(
    s.space_id,
    ARRAY[
        e1.vector_id,
        e2.vector_id,
        e3.vector_id
    ]::BIGINT[]
) AS standard_basis_independent
FROM vector_spaces s
JOIN vectors e1 ON e1.space_id = s.space_id
    AND e1.vector_name = 'e1'
JOIN vectors e2 ON e2.space_id = s.space_id
    AND e2.vector_name = 'e2'
JOIN vectors e3 ON e3.space_id = s.space_id
    AND e3.vector_name = 'e3'
WHERE s.space_name = 'R3';

-- Verify that u, v and u+v are dependent.
SELECT vectors_are_independent(
    s.space_id,
    ARRAY[u.vector_id, v.vector_id, uv.vector_id]::BIGINT[]
) AS plane_generators_independent
FROM vector_spaces s
JOIN vectors u ON u.space_id = s.space_id AND u.vector_name = 'u'
JOIN vectors v ON v.space_id = s.space_id AND v.vector_name = 'v'
JOIN vectors uv ON uv.space_id = s.space_id
    AND uv.vector_name = 'u_plus_v'
WHERE s.space_name = 'Plane_R3';

-- Determine whether (3,4,7) belongs to the plane.
SELECT vector_belongs_to_span(
    s.space_id,
    ARRAY[u.vector_id, v.vector_id]::BIGINT[],
    ARRAY[3.0, 4.0, 7.0]::DOUBLE PRECISION[]
) AS target_in_plane
FROM vector_spaces s
JOIN vectors u ON u.space_id = s.space_id AND u.vector_name = 'u'
JOIN vectors v ON v.space_id = s.space_id AND v.vector_name = 'v'
WHERE s.space_name = 'Plane_R3';

-- A basis is extracted from a redundant generator collection.
SELECT
    s.space_name,
    v.vector_name,
    v.coordinates,
    b.basis_position
FROM vector_spaces s
CROSS JOIN LATERAL extract_basis(s.space_id) b
JOIN vectors v ON v.vector_id = b.vector_id
WHERE s.space_name = 'Plane_R3'
ORDER BY b.basis_position;

-- Aggregate generator counts and dimensions.
SELECT
    space_name,
    SUM(generator_count) AS generators,
    MAX(dimension) AS dimension,
    BOOL_AND(spans_ambient_space) AS full_space
FROM vector_space_statistics
GROUP BY space_name;

-- ------------------------------------------------------------
-- 13. Span query workflow with transaction handling
-- ------------------------------------------------------------

INSERT INTO span_queries (
    space_id,
    target_coordinates
)
SELECT
    space_id,
    ARRAY[3.0, 4.0, 7.0]::DOUBLE PRECISION[]
FROM vector_spaces
WHERE space_name = 'Plane_R3';

-- Process the latest query using its two plane generators.
DO $$
DECLARE
    qid BIGINT;
    uid BIGINT;
    vid BIGINT;
BEGIN
    SELECT query_id INTO qid
    FROM span_queries
    ORDER BY query_id DESC
    LIMIT 1;

    SELECT v.vector_id INTO uid
    FROM vectors v
    JOIN vector_spaces s ON s.space_id = v.space_id
    WHERE s.space_name = 'Plane_R3'
      AND v.vector_name = 'u';

    SELECT v.vector_id INTO vid
    FROM vectors v
    JOIN vector_spaces s ON s.space_id = v.space_id
    WHERE s.space_name = 'Plane_R3'
      AND v.vector_name = 'v';

    CALL evaluate_span_query(qid, ARRAY[uid, vid]);
END;
$$;

SELECT
    query_id,
    target_coordinates,
    belongs_to_span,
    evaluated_at
FROM span_queries
ORDER BY query_id;

-- ------------------------------------------------------------
-- 14. Eligibility determination
-- A proposed basis must contain exactly n independent vectors
-- and span the ambient space of dimension n.
-- ------------------------------------------------------------

SELECT
    s.space_name,
    s.ambient_dimension,
    COUNT(b.vector_id)::INTEGER AS proposed_basis_size,
    COALESCE(
        vectors_are_independent(
            s.space_id,
            ARRAY_AGG(b.vector_id ORDER BY b.basis_position)
                FILTER (WHERE b.vector_id IS NOT NULL)
        ),
        TRUE
    ) AS independent,
    COUNT(b.vector_id) = s.ambient_dimension
    AND COALESCE(
        vectors_are_independent(
            s.space_id,
            ARRAY_AGG(b.vector_id ORDER BY b.basis_position)
                FILTER (WHERE b.vector_id IS NOT NULL)
        ),
        TRUE
    ) AS eligible_basis
FROM vector_spaces s
LEFT JOIN basis_members b ON b.space_id = s.space_id
GROUP BY s.space_id, s.space_name, s.ambient_dimension
ORDER BY s.space_name;

-- ------------------------------------------------------------
-- 15. Common-table expression for redundant generators
-- ------------------------------------------------------------

WITH ranked_spaces AS (
    SELECT
        space_id,
        space_name,
        ambient_dimension,
        generator_count,
        dimension,
        generator_count - dimension AS redundancy
    FROM vector_space_statistics
)
SELECT
    space_name,
    ambient_dimension,
    generator_count,
    dimension,
    redundancy,
    CASE
        WHEN redundancy = 0 THEN 'Independent generators'
        WHEN redundancy > 0 THEN 'Redundant generators'
        ELSE 'Invalid rank'
    END AS classification
FROM ranked_spaces
ORDER BY space_name;

COMMIT;
