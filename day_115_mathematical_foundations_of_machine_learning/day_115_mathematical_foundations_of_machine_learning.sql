/*
DAY 115: Mathematical Foundations of Machine Learning
Features, parameterized models, empirical risk, loss gradients, gradient descent, regularization and generalization.
PostgreSQL 14+, dedicated schema, repeatable sample data. No existing tables are dropped.
*/
BEGIN;
CREATE SCHEMA IF NOT EXISTS day_115_mathematical_foundations_of_machine_learning;
CREATE TABLE IF NOT EXISTS day_115_mathematical_foundations_of_machine_learning.observations(id INTEGER PRIMARY KEY,x DOUBLE PRECISION,y DOUBLE PRECISION);
INSERT INTO day_115_mathematical_foundations_of_machine_learning.observations VALUES(1,1,3),(2,2,5),(3,3,7),(4,4,9),(5,5,11) ON CONFLICT(id) DO UPDATE SET x=EXCLUDED.x,y=EXCLUDED.y;
SELECT COUNT(*) n,AVG(x) mean_x,AVG(y) mean_y,COVAR_POP(x,y)/VAR_POP(x) slope,AVG(y)-COVAR_POP(x,y)/VAR_POP(x)*AVG(x) intercept FROM day_115_mathematical_foundations_of_machine_learning.observations;
COMMIT;
