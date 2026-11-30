/*
MATRICES
Matrix notation, addition, multiplication, and transpose.

PostgreSQL implementation using normalized matrix storage.
*/

DROP TABLE IF EXISTS matrix_elements CASCADE;
DROP TABLE IF EXISTS matrices CASCADE;

CREATE TABLE matrices (
    matrix_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    matrix_name VARCHAR(100) NOT NULL UNIQUE,
    matrix_rows INTEGER NOT NULL CHECK (matrix_rows > 0),
    matrix_columns INTEGER NOT NULL CHECK (matrix_columns > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE matrix_elements (
    matrix_id BIGINT NOT NULL REFERENCES matrices(matrix_id)
        ON DELETE CASCADE,

    row_index INTEGER NOT NULL CHECK (row_index >= 1),

    column_index INTEGER NOT NULL CHECK (column_index >= 1),

    element_value DOUBLE PRECISION NOT NULL,

    PRIMARY KEY (matrix_id, row_index, column_index)
);

CREATE INDEX idx_matrix_elements_lookup
ON matrix_elements(matrix_id, row_index, column_index);


-- MATRIX CREATION

CREATE OR REPLACE PROCEDURE create_matrix(
    p_name VARCHAR,
    p_rows INTEGER,
    p_columns INTEGER
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_rows <= 0 OR p_columns <= 0 THEN
        RAISE EXCEPTION 'Matrix dimensions must be positive.';
    END IF;

    INSERT INTO matrices (
        matrix_name,
        matrix_rows,
        matrix_columns
    )
    VALUES (
        p_name,
        p_rows,
        p_columns
    );
END;
$$;


-- INSERT MATRIX ELEMENT

CREATE OR REPLACE PROCEDURE set_matrix_element(
    p_name VARCHAR,
    p_row INTEGER,
    p_column INTEGER,
    p_value DOUBLE PRECISION
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_id BIGINT;
    v_rows INTEGER;
    v_columns INTEGER;
BEGIN
    SELECT matrix_id, matrix_rows, matrix_columns
    INTO v_id, v_rows, v_columns
    FROM matrices
    WHERE matrix_name = p_name;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Matrix % does not exist.', p_name;
    END IF;

    IF p_row < 1 OR p_row > v_rows
       OR p_column < 1 OR p_column > v_columns THEN
        RAISE EXCEPTION 'Matrix index is out of bounds.';
    END IF;

    INSERT INTO matrix_elements (
        matrix_id,
        row_index,
        column_index,
        element_value
    )
    VALUES (
        v_id,
        p_row,
        p_column,
        p_value
    )
    ON CONFLICT (matrix_id, row_index, column_index)
    DO UPDATE SET element_value = EXCLUDED.element_value;
END;
$$;


-- MATRIX DISPLAY

CREATE OR REPLACE FUNCTION display_matrix(
    p_name VARCHAR
)
RETURNS TABLE (
    row_index INTEGER,
    column_index INTEGER,
    element_value DOUBLE PRECISION
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_id BIGINT;
BEGIN
    SELECT matrix_id
    INTO v_id
    FROM matrices
    WHERE matrix_name = p_name;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Matrix % does not exist.', p_name;
    END IF;

    RETURN QUERY
    SELECT
        e.row_index,
        e.column_index,
        e.element_value
    FROM matrix_elements e
    WHERE e.matrix_id = v_id
    ORDER BY e.row_index, e.column_index;
END;
$$;


-- MATRIX ADDITION

CREATE OR REPLACE PROCEDURE matrix_addition(
    p_matrix_a VARCHAR,
    p_matrix_b VARCHAR,
    p_result VARCHAR
)
LANGUAGE plpgsql
AS $$
DECLARE
    a RECORD;
    b RECORD;
    v_result_id BIGINT;
BEGIN
    SELECT * INTO a FROM matrices
    WHERE matrix_name = p_matrix_a;

    SELECT * INTO b FROM matrices
    WHERE matrix_name = p_matrix_b;

    IF a.matrix_id IS NULL OR b.matrix_id IS NULL THEN
        RAISE EXCEPTION 'Input matrix does not exist.';
    END IF;

    IF a.matrix_rows <> b.matrix_rows
       OR a.matrix_columns <> b.matrix_columns THEN
        RAISE EXCEPTION
            'Matrix addition requires identical dimensions.';
    END IF;

    INSERT INTO matrices (
        matrix_name,
        matrix_rows,
        matrix_columns
    )
    VALUES (
        p_result,
        a.matrix_rows,
        a.matrix_columns
    )
    RETURNING matrix_id INTO v_result_id;

    INSERT INTO matrix_elements (
        matrix_id,
        row_index,
        column_index,
        element_value
    )
    SELECT
        v_result_id,
        x.row_index,
        x.column_index,
        x.element_value + y.element_value
    FROM matrix_elements x
    JOIN matrix_elements y
      ON x.row_index = y.row_index
     AND x.column_index = y.column_index
    WHERE x.matrix_id = a.matrix_id
      AND y.matrix_id = b.matrix_id;
END;
$$;


-- MATRIX MULTIPLICATION

CREATE OR REPLACE PROCEDURE matrix_multiplication(
    p_matrix_a VARCHAR,
    p_matrix_b VARCHAR,
    p_result VARCHAR
)
LANGUAGE plpgsql
AS $$
DECLARE
    a RECORD;
    b RECORD;
    v_result_id BIGINT;
BEGIN
    SELECT * INTO a FROM matrices
    WHERE matrix_name = p_matrix_a;

    SELECT * INTO b FROM matrices
    WHERE matrix_name = p_matrix_b;

    IF a.matrix_id IS NULL OR b.matrix_id IS NULL THEN
        RAISE EXCEPTION 'Input matrix does not exist.';
    END IF;

    IF a.matrix_columns <> b.matrix_rows THEN
        RAISE EXCEPTION
            'Columns of first matrix must equal rows of second.';
    END IF;

    INSERT INTO matrices (
        matrix_name,
        matrix_rows,
        matrix_columns
    )
    VALUES (
        p_result,
        a.matrix_rows,
        b.matrix_columns
    )
    RETURNING matrix_id INTO v_result_id;

    INSERT INTO matrix_elements (
        matrix_id,
        row_index,
        column_index,
        element_value
    )
    SELECT
        v_result_id,
        x.row_index,
        y.column_index,
        SUM(x.element_value * y.element_value)
    FROM matrix_elements x
    JOIN matrix_elements y
      ON x.column_index = y.row_index
    WHERE x.matrix_id = a.matrix_id
      AND y.matrix_id = b.matrix_id
    GROUP BY x.row_index, y.column_index;
END;
$$;


-- MATRIX TRANSPOSE

CREATE OR REPLACE PROCEDURE matrix_transpose(
    p_matrix VARCHAR,
    p_result VARCHAR
)
LANGUAGE plpgsql
AS $$
DECLARE
    a RECORD;
    v_result_id BIGINT;
BEGIN
    SELECT * INTO a
    FROM matrices
    WHERE matrix_name = p_matrix;

    IF a.matrix_id IS NULL THEN
        RAISE EXCEPTION 'Matrix does not exist.';
    END IF;

    INSERT INTO matrices (
        matrix_name,
        matrix_rows,
        matrix_columns
    )
    VALUES (
        p_result,
        a.matrix_columns,
        a.matrix_rows
    )
    RETURNING matrix_id INTO v_result_id;

    INSERT INTO matrix_elements (
        matrix_id,
        row_index,
        column_index,
        element_value
    )
    SELECT
        v_result_id,
        column_index,
        row_index,
        element_value
    FROM matrix_elements
    WHERE matrix_id = a.matrix_id;
END;
$$;


-- SAMPLE MATRICES

CALL create_matrix('A', 2, 3);
CALL create_matrix('B', 2, 3);
CALL create_matrix('C', 3, 2);

CALL set_matrix_element('A', 1, 1, 1);
CALL set_matrix_element('A', 1, 2, 2);
CALL set_matrix_element('A', 1, 3, 3);
CALL set_matrix_element('A', 2, 1, 4);
CALL set_matrix_element('A', 2, 2, 5);
CALL set_matrix_element('A', 2, 3, 6);

CALL set_matrix_element('B', 1, 1, 7);
CALL set_matrix_element('B', 1, 2, 8);
CALL set_matrix_element('B', 1, 3, 9);
CALL set_matrix_element('B', 2, 1, 10);
CALL set_matrix_element('B', 2, 2, 11);
CALL set_matrix_element('B', 2, 3, 12);

CALL set_matrix_element('C', 1, 1, 1);
CALL set_matrix_element('C', 1, 2, 2);
CALL set_matrix_element('C', 2, 1, 3);
CALL set_matrix_element('C', 2, 2, 4);
CALL set_matrix_element('C', 3, 1, 5);
CALL set_matrix_element('C', 3, 2, 6);


-- EXECUTE OPERATIONS

CALL matrix_addition('A', 'B', 'A_PLUS_B');

CALL matrix_multiplication('A', 'C', 'A_TIMES_C');

CALL matrix_transpose('A', 'A_TRANSPOSE');


-- DISPLAY RESULTS

SELECT 'MATRIX A' AS operation, *
FROM display_matrix('A');

SELECT 'MATRIX B' AS operation, *
FROM display_matrix('B');

SELECT 'MATRIX ADDITION' AS operation, *
FROM display_matrix('A_PLUS_B');

SELECT 'MATRIX MULTIPLICATION' AS operation, *
FROM display_matrix('A_TIMES_C');

SELECT 'MATRIX TRANSPOSE' AS operation, *
FROM display_matrix('A_TRANSPOSE');
