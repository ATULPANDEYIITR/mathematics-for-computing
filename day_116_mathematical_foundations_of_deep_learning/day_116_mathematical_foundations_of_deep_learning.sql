/*
DAY 116: Mathematical Foundations of Deep Learning
Tensor shapes, affine layers, sigmoid activation, computational graphs, chain rule, gradients and backpropagation.
PostgreSQL 14+, dedicated schema, repeatable sample data. No existing tables are dropped.
*/
BEGIN;
CREATE SCHEMA IF NOT EXISTS day_116_mathematical_foundations_of_deep_learning;
CREATE TABLE IF NOT EXISTS day_116_mathematical_foundations_of_deep_learning.parameters(layer TEXT,name TEXT,value DOUBLE PRECISION,PRIMARY KEY(layer,name));
INSERT INTO day_116_mathematical_foundations_of_deep_learning.parameters VALUES('hidden','w11',.4),('hidden','w12',-.3),('hidden','w21',-.1),('hidden','w22',.2),('output','w1',.7),('output','w2',-.5),('output','bias',.05) ON CONFLICT(layer,name) DO UPDATE SET value=EXCLUDED.value;
SELECT * FROM day_116_mathematical_foundations_of_deep_learning.parameters ORDER BY layer,name;
COMMIT;
