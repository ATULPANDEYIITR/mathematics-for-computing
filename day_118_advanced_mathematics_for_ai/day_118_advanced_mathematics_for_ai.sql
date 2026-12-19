/*
DAY 118: Advanced Mathematics for AI
Bayesian prior and posterior, conjugacy, entropy, matrix calculus, stochastic gradients and uncertainty calibration.
PostgreSQL 14+, dedicated schema, repeatable sample data. No existing tables are dropped.
*/
BEGIN;
CREATE SCHEMA IF NOT EXISTS day_118_advanced_mathematics_for_ai;
CREATE TABLE IF NOT EXISTS day_118_advanced_mathematics_for_ai.posterior(id TEXT PRIMARY KEY,prior_a DOUBLE PRECISION,prior_b DOUBLE PRECISION,successes INTEGER,failures INTEGER,post_a DOUBLE PRECISION,post_b DOUBLE PRECISION,mean DOUBLE PRECISION,entropy_bits DOUBLE PRECISION);
INSERT INTO day_118_advanced_mathematics_for_ai.posterior SELECT 'beta-bernoulli',2,2,8,2,10,4,10.0/14,-(10.0/14)*LN(10.0/14)/LN(2)-(4.0/14)*LN(4.0/14)/LN(2) ON CONFLICT(id) DO UPDATE SET post_a=EXCLUDED.post_a,post_b=EXCLUDED.post_b,mean=EXCLUDED.mean,entropy_bits=EXCLUDED.entropy_bits;
SELECT * FROM day_118_advanced_mathematics_for_ai.posterior;
COMMIT;
