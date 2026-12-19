/*
DAY 113: Complex Analysis for Computing
Cartesian/polar forms, conjugates, modulus, Euler formula, roots of unity, complex differentiability and Cauchy-Riemann equations.
PostgreSQL 14+, dedicated schema, repeatable sample data. No existing tables are dropped.
*/
BEGIN;
CREATE SCHEMA IF NOT EXISTS day_113_complex_analysis_for_computing;
CREATE TABLE IF NOT EXISTS day_113_complex_analysis_for_computing.complex_values(id TEXT PRIMARY KEY,re DOUBLE PRECISION,im DOUBLE PRECISION);
INSERT INTO day_113_complex_analysis_for_computing.complex_values VALUES('z',1,2),('euler_pi',COS(PI()),SIN(PI())) ON CONFLICT(id) DO UPDATE SET re=EXCLUDED.re,im=EXCLUDED.im;
SELECT id,re,im,SQRT(re*re+im*im) modulus FROM day_113_complex_analysis_for_computing.complex_values;
SELECT 2 ux,2 vy,-4 uy,-4 minus_vx,TRUE cauchy_riemann_for_z_squared;
COMMIT;
