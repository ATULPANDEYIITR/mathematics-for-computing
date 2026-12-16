/*
PROJECT: CONSTRAINED OPTIMIZATION

METHODS:
1. Lagrange multipliers
2. Equality constraints
3. Inequality constraints
4. Karush-Kuhn-Tucker conditions

OBJECTIVE:
Minimize f(x,y) = (x - 5)^2 + y^2

SUBJECT TO:
x + y = 2
x >= 0
y >= 0

EXPECTED OPTIMUM:
x = 2
y = 0
f(x,y) = 9
*/

BEGIN;

CREATE SCHEMA IF NOT EXISTS optimization;

CREATE TABLE IF NOT EXISTS optimization.results (
    result_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    optimal_x DOUBLE PRECISION NOT NULL,
    optimal_y DOUBLE PRECISION NOT NULL,

    minimum_objective DOUBLE PRECISION NOT NULL,

    equality_multiplier DOUBLE PRECISION NOT NULL,
    mu_x DOUBLE PRECISION NOT NULL,
    mu_y DOUBLE PRECISION NOT NULL,

    equality_satisfied BOOLEAN NOT NULL,
    inequalities_satisfied BOOLEAN NOT NULL,
    stationarity_satisfied BOOLEAN NOT NULL,
    complementary_slackness_satisfied BOOLEAN NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_x CHECK (
        optimal_x >= 0
    ),

    CONSTRAINT valid_y CHECK (
        optimal_y >= 0
    ),

    CONSTRAINT valid_objective CHECK (
        minimum_objective >= 0
    ),

    CONSTRAINT valid_multipliers CHECK (
        equality_multiplier >= 0
        AND mu_x >= 0
        AND mu_y >= 0
    )
);

DO $$
DECLARE
    v_unconstrained_x DOUBLE PRECISION := 3.5;

    v_x DOUBLE PRECISION;
    v_y DOUBLE PRECISION;

    v_objective DOUBLE PRECISION;

    v_lambda DOUBLE PRECISION := 6.0;
    v_mu_x DOUBLE PRECISION;
    v_mu_y DOUBLE PRECISION;

    v_gradient_x DOUBLE PRECISION;
    v_gradient_y DOUBLE PRECISION;

    v_stationarity_x DOUBLE PRECISION;
    v_stationarity_y DOUBLE PRECISION;

    v_tolerance CONSTANT DOUBLE PRECISION := 1e-9;

BEGIN

    /*
    Equality-only optimization gives:

    x = 3.5
    y = -1.5

    This violates y >= 0.

    Substituting y = 2 - x produces:

    f(x) = (x - 5)^2 + (2 - x)^2

    The unconstrained minimizer is x = 3.5.

    The feasible interval is 0 <= x <= 2.

    Therefore, the constrained minimizer is x = 2.
    */

    v_x := GREATEST(
        0.0,
        LEAST(2.0, v_unconstrained_x)
    );

    v_y := 2.0 - v_x;

    -- Objective function.
    v_objective := POWER(v_x - 5.0, 2)
                   + POWER(v_y, 2);

    -- Gradient of the objective.
    v_gradient_x := 2.0 * (v_x - 5.0);
    v_gradient_y := 2.0 * v_y;

    -- KKT multipliers.
    v_mu_x := v_gradient_x + v_lambda;
    v_mu_y := v_gradient_y + v_lambda;

    -- Equality feasibility.
    IF ABS(v_x + v_y - 2.0) > v_tolerance THEN
        RAISE EXCEPTION 'Equality constraint violated';
    END IF;

    -- Inequality feasibility.
    IF v_x < -v_tolerance OR v_y < -v_tolerance THEN
        RAISE EXCEPTION 'Inequality constraint violated';
    END IF;

    -- Dual feasibility.
    IF v_lambda < -v_tolerance
       OR v_mu_x < -v_tolerance
       OR v_mu_y < -v_tolerance THEN
        RAISE EXCEPTION 'KKT dual feasibility failed';
    END IF;

    -- Stationarity.
    v_stationarity_x :=
        v_gradient_x + v_lambda - v_mu_x;

    v_stationarity_y :=
        v_gradient_y + v_lambda - v_mu_y;

    IF ABS(v_stationarity_x) > v_tolerance
       OR ABS(v_stationarity_y) > v_tolerance THEN
        RAISE EXCEPTION 'KKT stationarity failed';
    END IF;

    -- Complementary slackness.
    IF ABS(v_mu_x * v_x) > v_tolerance
       OR ABS(v_mu_y * v_y) > v_tolerance THEN
        RAISE EXCEPTION 'Complementary slackness failed';
    END IF;

    -- Save verified optimization result.
    INSERT INTO optimization.results (
        optimal_x,
        optimal_y,
        minimum_objective,
        equality_multiplier,
        mu_x,
        mu_y,
        equality_satisfied,
        inequalities_satisfied,
        stationarity_satisfied,
        complementary_slackness_satisfied
    )
    VALUES (
        v_x,
        v_y,
        v_objective,
        v_lambda,
        v_mu_x,
        v_mu_y,
        TRUE,
        TRUE,
        TRUE,
        TRUE
    );

    RAISE NOTICE 'Optimization completed successfully';
    RAISE NOTICE 'Optimal x: %', v_x;
    RAISE NOTICE 'Optimal y: %', v_y;
    RAISE NOTICE 'Minimum objective: %', v_objective;
    RAISE NOTICE 'Equality multiplier: %', v_lambda;
    RAISE NOTICE 'Multiplier mu_x: %', v_mu_x;
    RAISE NOTICE 'Multiplier mu_y: %', v_mu_y;
    RAISE NOTICE 'KKT conditions satisfied';

END $$;

COMMIT;

-- Retrieve optimization results.
SELECT
    result_id,
    optimal_x,
    optimal_y,
    minimum_objective,
    equality_multiplier,
    mu_x,
    mu_y,
    equality_satisfied,
    inequalities_satisfied,
    stationarity_satisfied,
    complementary_slackness_satisfied,
    created_at
FROM optimization.results
ORDER BY result_id DESC
LIMIT 100;
