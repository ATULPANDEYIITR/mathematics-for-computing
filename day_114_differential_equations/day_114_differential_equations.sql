/*
DAY 114: Differential Equations
ODEs, initial conditions, separable equations, Euler integration, RK4, truncation error and stability.
PostgreSQL 14+, dedicated schema, repeatable sample data. No existing tables are dropped.
*/
BEGIN;
CREATE SCHEMA IF NOT EXISTS day_114_differential_equations;
CREATE TABLE IF NOT EXISTS day_114_differential_equations.exact_solution(t DOUBLE PRECISION PRIMARY KEY,y DOUBLE PRECISION);
INSERT INTO day_114_differential_equations.exact_solution SELECT t,EXP(-2*t) FROM generate_series(0,1,.1) t ON CONFLICT(t) DO UPDATE SET y=EXCLUDED.y;
SELECT * FROM day_114_differential_equations.exact_solution ORDER BY t;
COMMIT;
