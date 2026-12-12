-- ============================================================
-- MULTIVARIABLE CHAIN RULE AND COMPUTATIONAL GRAPHS
-- PostgreSQL implementation of reverse-mode automatic
-- differentiation using a directed acyclic computational graph.
--
-- Function:
-- f(x,y) = sin(x*y) + exp(x+y^2)
--
-- Input:
-- x = 1.2
-- y = 0.7
-- ============================================================

BEGIN;

DROP SCHEMA IF EXISTS chain_rule CASCADE;
CREATE SCHEMA chain_rule;

SET search_path TO chain_rule, public;

-- ------------------------------------------------------------
-- 1. Computational graph node definitions
-- ------------------------------------------------------------

CREATE TABLE graph_nodes (
    node_id INTEGER PRIMARY KEY,
    operation TEXT NOT NULL CHECK (
        operation IN (
            'variable',
            'constant',
            'add',
            'sub',
            'mul',
            'div',
            'sin',
            'cos',
            'exp',
            'log',
            'pow'
        )
    ),
    left_id INTEGER REFERENCES graph_nodes(node_id),
    right_id INTEGER REFERENCES graph_nodes(node_id),
    data DOUBLE PRECISION NOT NULL DEFAULT 0,
    node_name TEXT,
    value DOUBLE PRECISION,
    gradient DOUBLE PRECISION NOT NULL DEFAULT 0
);

-- ------------------------------------------------------------
-- 2. Insert graph in topological order
-- ------------------------------------------------------------

INSERT INTO graph_nodes
(node_id, operation, data, node_name)
VALUES
(1, 'variable', 1.2, 'x'),
(2, 'variable', 0.7, 'y');

INSERT INTO graph_nodes
(node_id, operation, left_id, right_id)
VALUES
(3, 'mul', 1, 2);

INSERT INTO graph_nodes
(node_id, operation, left_id)
VALUES
(4, 'sin', 3);

INSERT INTO graph_nodes
(node_id, operation, left_id, data)
VALUES
(5, 'pow', 2, 2);

INSERT INTO graph_nodes
(node_id, operation, left_id, right_id)
VALUES
(6, 'add', 1, 5);

INSERT INTO graph_nodes
(node_id, operation, left_id)
VALUES
(7, 'exp', 6);

INSERT INTO graph_nodes
(node_id, operation, left_id, right_id)
VALUES
(8, 'add', 4, 7);

-- ------------------------------------------------------------
-- 3. Validate graph structure
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_graph()
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    n RECORD;
BEGIN
    FOR n IN
        SELECT * FROM graph_nodes ORDER BY node_id
    LOOP
        IF n.operation IN ('variable', 'constant') THEN
            IF n.left_id IS NOT NULL OR n.right_id IS NOT NULL THEN
                RAISE EXCEPTION
                    'Leaf node % cannot have parent nodes', n.node_id;
            END IF;

        ELSIF n.operation IN ('add', 'sub', 'mul', 'div') THEN
            IF n.left_id IS NULL OR n.right_id IS NULL THEN
                RAISE EXCEPTION
                    'Binary operation % requires two parents',
                    n.node_id;
            END IF;

        ELSE
            IF n.left_id IS NULL OR n.right_id IS NOT NULL THEN
                RAISE EXCEPTION
                    'Unary operation % requires exactly one parent',
                    n.node_id;
            END IF;
        END IF;

        IF n.left_id IS NOT NULL AND n.left_id >= n.node_id THEN
            RAISE EXCEPTION
                'Graph is not in topological order at node %',
                n.node_id;
        END IF;

        IF n.right_id IS NOT NULL AND n.right_id >= n.node_id THEN
            RAISE EXCEPTION
                'Graph is not in topological order at node %',
                n.node_id;
        END IF;
    END LOOP;
END;
$$;

-- ------------------------------------------------------------
-- 4. Forward propagation
-- Evaluate each graph node in topological order.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION forward_pass()
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    n RECORD;
    a DOUBLE PRECISION;
    b DOUBLE PRECISION;
    result_value DOUBLE PRECISION;
BEGIN
    PERFORM validate_graph();

    FOR n IN
        SELECT * FROM graph_nodes ORDER BY node_id
    LOOP
        result_value := NULL;

        IF n.operation IN ('variable', 'constant') THEN
            result_value := n.data;
        ELSE
            SELECT value INTO a
            FROM graph_nodes
            WHERE node_id = n.left_id;

            IF n.right_id IS NOT NULL THEN
                SELECT value INTO b
                FROM graph_nodes
                WHERE node_id = n.right_id;
            ELSE
                b := NULL;
            END IF;

            CASE n.operation
                WHEN 'add' THEN
                    result_value := a + b;

                WHEN 'sub' THEN
                    result_value := a - b;

                WHEN 'mul' THEN
                    result_value := a * b;

                WHEN 'div' THEN
                    IF b = 0 THEN
                        RAISE EXCEPTION 'Division by zero at node %',
                            n.node_id;
                    END IF;
                    result_value := a / b;

                WHEN 'sin' THEN
                    result_value := SIN(a);

                WHEN 'cos' THEN
                    result_value := COS(a);

                WHEN 'exp' THEN
                    result_value := EXP(a);

                WHEN 'log' THEN
                    IF a <= 0 THEN
                        RAISE EXCEPTION
                            'Logarithm requires positive input at node %',
                            n.node_id;
                    END IF;
                    result_value := LN(a);

                WHEN 'pow' THEN
                    result_value := POWER(a, n.data);

                ELSE
                    RAISE EXCEPTION
                        'Unsupported operation: %', n.operation;
            END CASE;
        END IF;

        IF result_value IS NULL OR
           result_value = 'Infinity'::DOUBLE PRECISION OR
           result_value = '-Infinity'::DOUBLE PRECISION OR
           result_value = 'NaN'::DOUBLE PRECISION THEN
            RAISE EXCEPTION
                'Invalid numeric result at node %', n.node_id;
        END IF;

        UPDATE graph_nodes
        SET value = result_value
        WHERE node_id = n.node_id;
    END LOOP;
END;
$$;

-- ------------------------------------------------------------
-- 5. Reverse propagation
-- Apply the local derivatives and accumulate gradients.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION backward_pass(output_node INTEGER)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    n RECORD;
    a DOUBLE PRECISION;
    b DOUBLE PRECISION;
    g DOUBLE PRECISION;
    local_a DOUBLE PRECISION;
    local_b DOUBLE PRECISION;
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM graph_nodes
        WHERE node_id = output_node
    ) THEN
        RAISE EXCEPTION 'Output node does not exist';
    END IF;

    UPDATE graph_nodes SET gradient = 0;

    UPDATE graph_nodes
    SET gradient = 1
    WHERE node_id = output_node;

    FOR n IN
        SELECT *
        FROM graph_nodes
        ORDER BY node_id DESC
    LOOP
        g := n.gradient;

        IF n.operation IN ('variable', 'constant') THEN
            CONTINUE;
        END IF;

        SELECT value INTO a
        FROM graph_nodes
        WHERE node_id = n.left_id;

        IF n.right_id IS NOT NULL THEN
            SELECT value INTO b
            FROM graph_nodes
            WHERE node_id = n.right_id;
        END IF;

        local_a := 0;
        local_b := 0;

        CASE n.operation
            WHEN 'add' THEN
                local_a := 1;
                local_b := 1;

            WHEN 'sub' THEN
                local_a := 1;
                local_b := -1;

            WHEN 'mul' THEN
                local_a := b;
                local_b := a;

            WHEN 'div' THEN
                IF b = 0 THEN
                    RAISE EXCEPTION 'Division by zero';
                END IF;

                local_a := 1 / b;
                local_b := -a / POWER(b, 2);

            WHEN 'sin' THEN
                local_a := COS(a);

            WHEN 'cos' THEN
                local_a := -SIN(a);

            WHEN 'exp' THEN
                local_a := n.value;

            WHEN 'log' THEN
                IF a <= 0 THEN
                    RAISE EXCEPTION 'Invalid logarithm derivative';
                END IF;

                local_a := 1 / a;

            WHEN 'pow' THEN
                IF n.data <> 0 THEN
                    local_a := n.data * POWER(a, n.data - 1);
                END IF;

            ELSE
                RAISE EXCEPTION
                    'Unsupported backward operation: %', n.operation;
        END CASE;

        UPDATE graph_nodes
        SET gradient = gradient + g * local_a
        WHERE node_id = n.left_id;

        IF n.right_id IS NOT NULL THEN
            UPDATE graph_nodes
            SET gradient = gradient + g * local_b
            WHERE node_id = n.right_id;
        END IF;
    END LOOP;

    IF EXISTS (
        SELECT 1 FROM graph_nodes
        WHERE gradient IS NULL
           OR gradient = 'Infinity'::DOUBLE PRECISION
           OR gradient = '-Infinity'::DOUBLE PRECISION
           OR gradient = 'NaN'::DOUBLE PRECISION
    ) THEN
        RAISE EXCEPTION 'Invalid gradient detected';
    END IF;
END;
$$;

-- ------------------------------------------------------------
-- 6. Execute forward and backward passes
-- ------------------------------------------------------------

SELECT forward_pass();
SELECT backward_pass(8);

-- ------------------------------------------------------------
-- 7. Display computational graph
-- ------------------------------------------------------------

SELECT
    node_id,
    operation,
    node_name,
    ROUND(value::NUMERIC, 10) AS forward_value,
    ROUND(gradient::NUMERIC, 10) AS reverse_gradient
FROM graph_nodes
ORDER BY node_id;

-- ------------------------------------------------------------
-- 8. Display final function value and partial derivatives
-- ------------------------------------------------------------

SELECT
    ROUND(out.value::NUMERIC, 10) AS function_value,
    ROUND(x.gradient::NUMERIC, 10) AS df_dx,
    ROUND(y.gradient::NUMERIC, 10) AS df_dy
FROM graph_nodes out
CROSS JOIN graph_nodes x
CROSS JOIN graph_nodes y
WHERE out.node_id = 8
  AND x.node_id = 1
  AND y.node_id = 2;

-- ------------------------------------------------------------
-- 9. Analytical verification
--
-- df/dx = y*cos(x*y) + exp(x+y^2)
-- df/dy = x*cos(x*y) + 2*y*exp(x+y^2)
-- ------------------------------------------------------------

DO $$
DECLARE
    x DOUBLE PRECISION;
    y DOUBLE PRECISION;
    actual_dx DOUBLE PRECISION;
    actual_dy DOUBLE PRECISION;
    expected_dx DOUBLE PRECISION;
    expected_dy DOUBLE PRECISION;
BEGIN
    SELECT data INTO x
    FROM graph_nodes WHERE node_id = 1;

    SELECT data INTO y
    FROM graph_nodes WHERE node_id = 2;

    SELECT gradient INTO actual_dx
    FROM graph_nodes WHERE node_id = 1;

    SELECT gradient INTO actual_dy
    FROM graph_nodes WHERE node_id = 2;

    expected_dx := y * COS(x * y) + EXP(x + POWER(y, 2));

    expected_dy := x * COS(x * y) +
                   2 * y * EXP(x + POWER(y, 2));

    IF ABS(actual_dx - expected_dx) > 1e-10 OR
       ABS(actual_dy - expected_dy) > 1e-10 THEN
        RAISE EXCEPTION 'Gradient verification failed';
    END IF;

    RAISE NOTICE 'Gradient verification: PASSED';
    RAISE NOTICE 'df/dx = %', actual_dx;
    RAISE NOTICE 'df/dy = %', actual_dy;
END;
$$;

COMMIT;
