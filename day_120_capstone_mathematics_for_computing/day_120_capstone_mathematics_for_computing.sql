/*
DAY 120: Capstone: Mathematics for Computing
Data assumptions, expectation, covariance matrix, quadratic programming, simplex projection, portfolio risk, sensitivity and reproducibility.
PostgreSQL 14+, dedicated schema, repeatable sample data. No existing tables are dropped.
*/
BEGIN;
CREATE SCHEMA IF NOT EXISTS day_120_capstone_mathematics_for_computing;
CREATE TABLE IF NOT EXISTS day_120_capstone_mathematics_for_computing.asset_returns(id INTEGER PRIMARY KEY,a DOUBLE PRECISION,b DOUBLE PRECISION,c DOUBLE PRECISION);
INSERT INTO day_120_capstone_mathematics_for_computing.asset_returns VALUES(1,.010,.020,.015),(2,.030,.010,.025),(3,-.020,.005,.000),(4,.015,.025,.020),(5,.000,-.010,.010),(6,.020,.015,.030) ON CONFLICT(id) DO UPDATE SET a=EXCLUDED.a,b=EXCLUDED.b,c=EXCLUDED.c;
SELECT AVG(a) mean_a,AVG(b) mean_b,AVG(c) mean_c,VAR_SAMP(a) var_a,VAR_SAMP(b) var_b,VAR_SAMP(c) var_c,COVAR_SAMP(a,b) cov_ab,COVAR_SAMP(a,c) cov_ac,COVAR_SAMP(b,c) cov_bc FROM day_120_capstone_mathematics_for_computing.asset_returns;
CREATE TABLE IF NOT EXISTS day_120_capstone_mathematics_for_computing.weights(asset TEXT PRIMARY KEY,weight DOUBLE PRECISION CHECK(weight>=0 AND weight<=1));INSERT INTO day_120_capstone_mathematics_for_computing.weights VALUES('A',.33),('B',.33),('C',.34) ON CONFLICT(asset) DO UPDATE SET weight=EXCLUDED.weight;SELECT SUM(weight) budget_used,MIN(weight) min_weight,MAX(weight) max_weight FROM day_120_capstone_mathematics_for_computing.weights;
COMMIT;
