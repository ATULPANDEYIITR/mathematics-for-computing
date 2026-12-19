/*
DAY 110: Numerical Linear Algebra
Linear systems, SPD matrices, residuals, conjugate-gradient recurrence, stopping tolerance, conditioning and preconditioning.
PostgreSQL 14+, dedicated schema, repeatable sample data. No existing tables are dropped.
*/
BEGIN;
CREATE SCHEMA IF NOT EXISTS day_110_numerical_linear_algebra;
CREATE TABLE IF NOT EXISTS day_110_numerical_linear_algebra.systems(id TEXT PRIMARY KEY,a DOUBLE PRECISION[][],b DOUBLE PRECISION[],reference_solution DOUBLE PRECISION[]);
INSERT INTO day_110_numerical_linear_algebra.systems VALUES('spd-2x2',ARRAY[[4,1],[1,3]],ARRAY[1,2],ARRAY[1.0/11,7.0/11]) ON CONFLICT(id) DO NOTHING;
SELECT id,reference_solution,ARRAY[4*reference_solution[1]+reference_solution[2]-1,reference_solution[1]+3*reference_solution[2]-2] residual FROM day_110_numerical_linear_algebra.systems;
COMMIT;
