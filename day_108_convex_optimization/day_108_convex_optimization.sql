/*
DAY 108: Convex Optimization
Convex sets and functions, global minima, Hessians, projected gradient, feasibility and convergence.
PostgreSQL 14+, dedicated schema, repeatable sample data. No existing tables are dropped.
*/
BEGIN;
CREATE SCHEMA IF NOT EXISTS day_108_convex_optimization;
CREATE TABLE IF NOT EXISTS day_108_convex_optimization.solutions(iteration INTEGER PRIMARY KEY,x DOUBLE PRECISION,y DOUBLE PRECISION,objective DOUBLE PRECISION,feasible BOOLEAN);
INSERT INTO day_108_convex_optimization.solutions VALUES(0,2.5,1.5,2.5,true) ON CONFLICT(iteration) DO UPDATE SET x=EXCLUDED.x,y=EXCLUDED.y,objective=EXCLUDED.objective,feasible=EXCLUDED.feasible;
SELECT *,x+y budget_used FROM day_108_convex_optimization.solutions;
COMMIT;
