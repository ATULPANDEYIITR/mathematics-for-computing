/*
DAY 109: Numerical Mathematics
IEEE-754 floating point, machine epsilon, absolute/relative error, conditioning, cancellation, stable algorithms and compensated summation.
PostgreSQL 14+, dedicated schema, repeatable sample data. No existing tables are dropped.
*/
BEGIN;
CREATE SCHEMA IF NOT EXISTS day_109_numerical_mathematics;
CREATE TABLE IF NOT EXISTS day_109_numerical_mathematics.stability(id TEXT PRIMARY KEY,naive_value DOUBLE PRECISION,stable_value DOUBLE PRECISION,explanation TEXT);
INSERT INTO day_109_numerical_mathematics.stability VALUES('sqrt_difference',SQRT(1e16+1)-SQRT(1e16),1/(SQRT(1e16+1)+SQRT(1e16)),'Rationalization avoids cancellation.')
ON CONFLICT(id) DO UPDATE SET naive_value=EXCLUDED.naive_value,stable_value=EXCLUDED.stable_value;
SELECT *,ABS(naive_value-stable_value) absolute_difference FROM day_109_numerical_mathematics.stability;
COMMIT;
