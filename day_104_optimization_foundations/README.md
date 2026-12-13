# Optimization Foundations

## 1. Project Overview

This project demonstrates fundamental mathematical optimization concepts through five independent implementations:

1. Python 3
2. JavaScript (Node.js)
3. C++17
4. Java 17
5. PostgreSQL

The implementations solve the same constrained optimization problem and independently calculate candidate solutions, local extrema, global minima, and global maxima.

## 2. Mathematical Problem

Consider the objective function:

f(x) = x⁴ - 4x² + x

The optimization problem is:

Minimize:

f(x) = x⁴ - 4x² + x

Maximize:

f(x) = x⁴ - 4x² + x

Subject to:

- x ≥ -2
- x ≤ 1.8

The feasible region is:

[-2, 1.8]

The objective function is continuous and differentiable over this closed, bounded interval. Therefore, both a global minimum and a global maximum exist.

## 3. Optimization Foundations

### 3.1 Objective Functions

An objective function represents the mathematical quantity being optimized.

Examples include:

- Minimizing operational costs.
- Maximizing business revenue.
- Minimizing prediction errors.
- Maximizing machine learning accuracy.
- Minimizing resource consumption.

In this project:

f(x) = x⁴ - 4x² + x

### 3.2 Constraints

Constraints restrict the solutions that an optimization algorithm can consider.

Two constraints are implemented:

x ≥ -2

x ≤ 1.8

A solution outside this interval is infeasible and cannot be accepted as an optimal solution.

### 3.3 Stationary Points

Stationary points occur where the first derivative equals zero.

First derivative:

f'(x) = 4x³ - 8x + 1

Stationary-point condition:

f'(x) = 0

The implementation identifies roots of this derivative numerically.

### 3.4 Local Minimum

A local minimum is a point whose objective value is smaller than the values at sufficiently nearby points.

The second derivative is:

f''(x) = 12x² - 8

Second derivative test:

- f''(x) > 0: Local minimum.
- f''(x) < 0: Local maximum.
- f''(x) = 0: The test is inconclusive.

### 3.5 Local Maximum

A local maximum is a point whose objective value is greater than the values at sufficiently nearby points.

A negative second derivative indicates a local maximum when the second derivative test applies.

### 3.6 Global Minimum

The global minimum is the smallest objective value across the entire feasible region.

It is determined by comparing:

- All stationary points inside the feasible region.
- The lower boundary.
- The upper boundary.

### 3.7 Global Maximum

The global maximum is the largest objective value across the entire feasible region.

The same candidate comparison is used.

A local optimum is not necessarily a global optimum.

## 4. Algorithm and Approach

The implementations use a numerical optimization procedure.

### Step 1: Define the problem

Specify the objective function and feasible interval.

### Step 2: Validate constraints

Verify that:

- Bounds are finite.
- The lower bound is smaller than the upper bound.
- Numerical precision is positive.
- The search resolution is sufficient.

### Step 3: Calculate derivatives

Evaluate the first and second derivatives.

### Step 4: Identify stationary points

Divide the feasible interval into 2,000 subintervals.

Evaluate the first derivative at consecutive points.

A derivative sign change identifies an interval containing a stationary point.

### Step 5: Apply bisection

Use the bisection method to refine each identified root.

The method repeatedly divides an interval into two parts and retains the part containing the sign change.

### Step 6: Classify stationary points

Use the second derivative test to identify local minima and maxima.

### Step 7: Evaluate boundaries

Include both feasible endpoints in the candidate set.

### Step 8: Calculate global optima

Compare the objective values of all candidates.

The smallest value is the global minimum.

The largest value is the global maximum.

### Step 9: Verify feasibility

Confirm that the selected solutions satisfy both constraints.

## 5. Implementation Details

### Python

File: optimization.py

Features:

- Dataclasses for candidate solutions.
- Object-oriented optimization problem.
- Numerical root detection.
- Bisection algorithm.
- Local-extrema classification.
- Global optimum calculation.
- Input validation and exception handling.

Execution:

    python optimization.py

### JavaScript

File: optimization.js

Requirements:

- Node.js.

Features:

- ES6 classes.
- Native numerical operations.
- Array-based candidate management.
- Array reduction for global extrema.
- Error handling.
- Feasibility verification.

Execution:

    node optimization.js

### C++17

File: optimization.cpp

Requirements:

- C++17-compatible compiler.

Features:

- Encapsulated optimization class.
- STL vectors and algorithms.
- Numerical root detection.
- Bisection algorithm.
- Standard exception handling.
- Formatted numerical output.

Compilation:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic optimization.cpp -o optimization

Execution:

    ./optimization

On Windows:

    optimization.exe

### Java 17

File: OptimizationFoundations.java

Requirements:

- Java 17 or later.

Features:

- Object-oriented design.
- Immutable candidate fields.
- ArrayList-based candidate storage.
- Comparator-based optimization.
- Numerical root detection.
- Exception handling.

Compilation:

    javac OptimizationFoundations.java

Execution:

    java OptimizationFoundations

### PostgreSQL

File: optimization.sql

Requirements:

- PostgreSQL database.
- Permission to create temporary tables and functions.

Features:

- SQL mathematical functions.
- PL/pgSQL procedural calculations.
- Temporary candidate and results tables.
- Numerical bisection.
- Constraint verification.
- Ordered global minimum and maximum results.
- Transaction management.

Execution:

    psql -U postgres -d optimization_db -f optimization.sql

## 6. Validation and Edge Cases

All implementations validate:

1. Finite optimization boundaries.
2. Correct ordering of lower and upper bounds.
3. Positive numerical tolerance.
4. Minimum search resolution.
5. Feasibility of candidate solutions.
6. Duplicate stationary-point detection.
7. Empty candidate collections.
8. Bisection intervals containing a derivative sign change.
9. Numerical termination conditions.

The objective function and its derivatives are evaluated using native numerical operations.

### Numerical Considerations

The root-search method uses derivative sign changes.

It is suitable for the simple stationary roots in this particular problem.

A repeated stationary root that does not produce a sign change may be missed by this scanning method. A general-purpose optimization library or polynomial root solver should be used for arbitrary objective functions.

The second derivative test is inconclusive when the second derivative is approximately zero. Such points require higher-order derivative analysis or a local neighborhood test.

The numerical tolerance is 1e-10.

The stationary-point classification uses a separate deduplication threshold of 1e-7.

## 7. Complexity Analysis

Let:

- N = Number of grid intervals.
- K = Maximum number of bisection iterations.
- R = Number of identified stationary points.

| Operation | Time Complexity |
|---|---|
| Objective evaluation | O(1) |
| First derivative evaluation | O(1) |
| Second derivative evaluation | O(1) |
| Feasibility verification | O(1) |
| Grid-based root scanning | O(N) |
| Bisection per root | O(K) |
| Candidate sorting | O(R log R) |
| Global minimum selection | O(R) |
| Global maximum selection | O(R) |

Overall time complexity:

O(N + RK + R log R)

Auxiliary space complexity:

O(R)

The PostgreSQL implementation also stores candidate and result records in temporary tables.

## 8. Expected Results

The implementations should identify three stationary points approximately:

| Stationary Point | Approximate x | Classification |
|---|---:|---|
| First | -1.473 | Local Minimum |
| Second | 0.126 | Local Maximum |
| Third | 1.348 | Local Minimum |

The global minimum and global maximum are determined by evaluating these stationary points and both feasible boundaries.

The global optimum must always belong to the feasible candidate set.

Minor differences in the final decimal places are possible because of floating-point arithmetic and numerical termination conditions.

## 9. Testing Checklist

- [ ] Python implementation executes successfully.
- [ ] JavaScript implementation executes successfully.
- [ ] C++17 implementation compiles successfully.
- [ ] Java 17 implementation compiles successfully.
- [ ] PostgreSQL script executes successfully.
- [ ] Three stationary points are identified.
- [ ] Local minima are classified correctly.
- [ ] Local maximum is classified correctly.
- [ ] Both boundaries are evaluated.
- [ ] Global minimum is identified.
- [ ] Global maximum is identified.
- [ ] Global solutions satisfy the constraints.

## 10. Practical Applications

Optimization foundations are used in:

### Artificial Intelligence

- Loss function minimization.
- Model parameter optimization.
- Hyperparameter tuning.
- Gradient-based learning.

### Machine Learning

- Linear regression.
- Logistic regression.
- Neural network training.
- Regularization.
- Support vector machines.

### Operations Research

- Production scheduling.
- Resource allocation.
- Transportation optimization.
- Inventory management.

### Business and Finance

- Portfolio optimization.
- Cost minimization.
- Revenue maximization.
- Risk management.

### Engineering

- Structural optimization.
- Energy efficiency.
- Control systems.
- Manufacturing optimization.

## 11. Technical Considerations

This project demonstrates numerical optimization for a one-dimensional polynomial objective with linear interval constraints.

It is not a general-purpose optimization framework.

For more advanced optimization problems, relevant techniques include:

- Gradient descent.
- Newton's method.
- Lagrange multipliers.
- Karush-Kuhn-Tucker (KKT) conditions.
- Linear programming.
- Integer programming.
- Quadratic programming.
- Convex optimization.
- Stochastic optimization.
- Genetic algorithms.

For multidimensional problems, gradient and Hessian-based methods provide additional information about optimality.

For constrained nonlinear problems, feasibility and constraint qualification must also be considered.

## 12. Learning Outcomes

After completing this project, the learner should understand:

1. How to define an objective function.
2. How constraints establish a feasible region.
3. How derivatives identify stationary points.
4. How to distinguish local minima from local maxima.
5. How to calculate global extrema over a bounded interval.
6. How numerical root-finding works.
7. How to implement optimization logic in five technologies.
8. How floating-point precision affects numerical algorithms.
9. Why feasible solutions must be checked before accepting an optimum.
10. How mathematical optimization supports AI, engineering, business, and operations research.

## 13. Project Conclusion

This project establishes the mathematical and computational foundations of constrained optimization.

All five implementations solve the same problem using native language features and independently implement the numerical search, candidate evaluation, local-extrema classification, and global optimization procedures.
