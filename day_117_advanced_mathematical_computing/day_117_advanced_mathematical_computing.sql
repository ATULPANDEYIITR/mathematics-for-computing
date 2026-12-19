/*
DAY 117: Advanced Mathematical Computing
Newton and quasi-Newton methods, distance geometry, tensor shapes, contractions, time complexity, memory complexity and numerical stability.
PostgreSQL 14+, dedicated schema, repeatable sample data. No existing tables are dropped.
*/
BEGIN;
CREATE SCHEMA IF NOT EXISTS day_117_advanced_mathematical_computing;
CREATE TABLE IF NOT EXISTS day_117_advanced_mathematical_computing.complexity(id TEXT PRIMARY KEY,method TEXT,n INTEGER,estimated_operations BIGINT,estimated_memory_bytes BIGINT);
INSERT INTO day_117_advanced_mathematical_computing.complexity VALUES('newton','2D Hessian solve',2,8,32),('contract','2x3 tensor contraction',3,12,80),('dense256','dense matrix multiply',256,16777216,524288) ON CONFLICT(id) DO UPDATE SET estimated_operations=EXCLUDED.estimated_operations,estimated_memory_bytes=EXCLUDED.estimated_memory_bytes;
SELECT *,ROUND(estimated_memory_bytes/1024.0,2) memory_kib FROM day_117_advanced_mathematical_computing.complexity;
COMMIT;
