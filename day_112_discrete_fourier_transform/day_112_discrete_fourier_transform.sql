/*
DAY 112: Discrete Fourier Transform
Sampling, complex coefficients, frequency bins, inverse DFT, circular convolution and FFT complexity.
PostgreSQL 14+, dedicated schema, repeatable sample data. No existing tables are dropped.
*/
BEGIN;
CREATE SCHEMA IF NOT EXISTS day_112_discrete_fourier_transform;
CREATE TABLE IF NOT EXISTS day_112_discrete_fourier_transform.samples(n INTEGER PRIMARY KEY,x DOUBLE PRECISION,h DOUBLE PRECISION);
INSERT INTO day_112_discrete_fourier_transform.samples VALUES(0,1,1),(1,2,1),(2,0,0),(3,0,0) ON CONFLICT(n) DO UPDATE SET x=EXCLUDED.x,h=EXCLUDED.h;
CREATE OR REPLACE VIEW day_112_discrete_fourier_transform.circular_convolution AS SELECT n.n,SUM(a.x*b.h) result FROM day_112_discrete_fourier_transform.samples n CROSS JOIN day_112_discrete_fourier_transform.samples a JOIN day_112_discrete_fourier_transform.samples b ON b.n=MOD(n.n-a.n+4,4) GROUP BY n.n;
SELECT * FROM day_112_discrete_fourier_transform.circular_convolution ORDER BY n;
COMMIT;
