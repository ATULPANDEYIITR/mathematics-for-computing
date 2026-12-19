/*
DAY 119: Mathematical Theory Integration
Discrete graph representation, empirical probability, mean, variance, covariance, eigenvalues, gradients and optimization.
PostgreSQL 14+, dedicated schema, repeatable sample data. No existing tables are dropped.
*/
BEGIN;
CREATE SCHEMA IF NOT EXISTS day_119_mathematical_theory_integration;
CREATE TABLE IF NOT EXISTS day_119_mathematical_theory_integration.observations(id INTEGER PRIMARY KEY,x DOUBLE PRECISION,y DOUBLE PRECISION);
INSERT INTO day_119_mathematical_theory_integration.observations VALUES(1,1,2),(2,2,3),(3,3,5),(4,4,4),(5,5,7) ON CONFLICT(id) DO UPDATE SET x=EXCLUDED.x,y=EXCLUDED.y;
SELECT COUNT(*) n,AVG(x) mean_x,AVG(y) mean_y,VAR_SAMP(x) var_x,VAR_SAMP(y) var_y,COVAR_SAMP(x,y) covariance,REGR_SLOPE(y,x) slope,REGR_INTERCEPT(y,x) intercept FROM day_119_mathematical_theory_integration.observations;
CREATE TABLE IF NOT EXISTS day_119_mathematical_theory_integration.edges(u INTEGER,v INTEGER,PRIMARY KEY(u,v));INSERT INTO day_119_mathematical_theory_integration.edges VALUES(0,1),(1,2),(0,2),(2,3) ON CONFLICT DO NOTHING;SELECT COUNT(*) edge_count FROM day_119_mathematical_theory_integration.edges;
COMMIT;
