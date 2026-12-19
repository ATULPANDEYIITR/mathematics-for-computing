/*
DAY 111: Fourier Mathematics
Periodic functions, orthogonality, Fourier coefficients, harmonics, truncation, convergence and Gibbs phenomenon.
PostgreSQL 14+, dedicated schema, repeatable sample data. No existing tables are dropped.
*/
BEGIN;
CREATE SCHEMA IF NOT EXISTS day_111_fourier_mathematics;
CREATE TABLE IF NOT EXISTS day_111_fourier_mathematics.series(harmonics INTEGER PRIMARY KEY,approximation DOUBLE PRECISION,target DOUBLE PRECISION);
INSERT INTO day_111_fourier_mathematics.series SELECT n,4/PI()*SUM(SIN((2*k+1)*PI()/4)/(2*k+1)),1 FROM (VALUES(1),(3),(10),(50)) v(n) CROSS JOIN LATERAL generate_series(0,n-1) k GROUP BY n ON CONFLICT(harmonics) DO UPDATE SET approximation=EXCLUDED.approximation;
SELECT *,ABS(approximation-target) error FROM day_111_fourier_mathematics.series ORDER BY harmonics;
COMMIT;
