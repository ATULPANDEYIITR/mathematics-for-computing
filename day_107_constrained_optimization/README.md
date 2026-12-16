# Constrained Optimization: Lagrange Multipliers and KKT Conditions

## 1. Project Overview

This project implements constrained optimization using five independent programming approaches:

1. Python 3
2. JavaScript
3. C++17
4. Java 17
5. PostgreSQL

The project demonstrates mathematical optimization involving equality constraints, inequality constraints, Lagrange multipliers, and Karush-Kuhn-Tucker (KKT) conditions.

All implementations solve the same mathematical problem and independently verify the resulting optimum.

## 2. Mathematical Problem

Consider the objective function:

    Minimize:

    f(x, y) = (x - 5)^2 + y^2

Subject to:

    Equality constraint:

    h(x, y) = x + y - 2 = 0

    Inequality constraints:

    x >= 0
    y >= 0

The objective is to find feasible values of x and y that minimize the objective function.

The objective function is convex, and the feasible region is a convex line segment.

Therefore, any point satisfying the KKT conditions is a global minimum.

## 3. Mathematical Approach

### 3.1 Unconstrained optimization

First, differentiate the objective function.

    ∂f/∂x = 2(x - 5)

    ∂f/∂y = 2y

Set both derivatives equal to zero.

    x = 5

    y = 0

This solution does not satisfy the equality constraint.

### 3.2 Equality-constrained optimization

Construct the Lagrangian:

    L(x, y, λ) = (x - 5)^2 + y^2
                 + λ(x + y - 2)

First-order conditions:

    2(x - 5) + λ = 0

    2y + λ = 0

    x + y = 2

Solving these equations produces:

    x = 3.5

    y = -1.5

    λ = 3

Although this solution satisfies the equality constraint, it violates the inequality constraint y >= 0.

Therefore, it is infeasible.

### 3.3 Incorporating inequality constraints

Substitute the equality constraint:

    y = 2 - x

The objective becomes:

    f(x) = (x - 5)^2 + (2 - x)^2

Differentiate:

    f'(x) = 4x - 14

Set the derivative equal to zero:

    x = 3.5

The inequality constraints require:

    0 <= x <= 2

The unconstrained minimizer is outside this feasible interval.

The minimum therefore occurs at the boundary:

    x = 2

    y = 0

### 3.4 KKT formulation

Express the inequality constraints in standard form:

    g1(x, y) = -x <= 0

    g2(x, y) = -y <= 0

The complete Lagrangian is:

    L = (x - 5)^2 + y^2
        + λ(x + y - 2)
        - μx*x
        - μy*y

The KKT conditions are:

**1. Stationarity**

    ∇f + λ∇h + μx∇g1 + μy∇g2 = 0

**2. Primal feasibility**

    x + y = 2

    x >= 0

    y >= 0

**3. Dual feasibility**

    μx >= 0

    μy >= 0

**4. Complementary slackness**

    μx*x = 0

    μy*y = 0

### 3.5 Optimal multipliers

At the optimal solution:

    x = 2

    y = 0

The objective gradient is:

    ∇f = (-6, 0)

The equality multiplier is:

    λ = 6

The inequality multipliers are:

    μx = 0

    μy = 6

Stationarity:

    (-6, 0) + (6, 6) + (0, -6) = (0, 0)

Complementary slackness:

    μx*x = 0*2 = 0

    μy*y = 6*0 = 0

All KKT conditions are satisfied.

## 4. Expected Results

| Parameter | Expected value |
|---|---:|
| Optimal x | 2 |
| Optimal y | 0 |
| Minimum objective | 9 |
| Equality multiplier | 6 |
| μx | 0 |
| μy | 6 |
| Equality constraint | Satisfied |
| Inequality constraints | Satisfied |
| Stationarity | Satisfied |
| Complementary slackness | Satisfied |

## 5. Implementation Details

### Python

The Python implementation uses:

- Classes for optimization logic.
- Dataclasses for structured results.
- Mathematical differentiation.
- Feasibility verification.
- KKT condition validation.
- Exception handling.
- Floating-point tolerance checks.

No external Python packages are required.

### JavaScript

The JavaScript implementation uses:

- ES6 classes.
- Strict mode.
- Object-based optimization results.
- Floating-point validation.
- Immutable result objects.
- Exception handling.
- CommonJS-compatible module exports.

It runs using Node.js.

### C++17

The C++ implementation uses:

- Object-oriented programming.
- Structures for optimization results.
- Standard mathematical functions.
- Standard library clamping.
- Exception handling.
- Const-correctness.
- Numerical tolerance validation.

It requires a C++17-compatible compiler.

### Java 17

The Java implementation uses:

- Java 17 records.
- Static mathematical methods.
- Structured result handling.
- Floating-point validation.
- Exception handling.
- Locale-independent numerical formatting.

It uses only standard Java libraries.

### PostgreSQL

The PostgreSQL implementation uses:

- A dedicated optimization schema.
- A persistent results table.
- PL/pgSQL procedural calculations.
- Database constraints.
- Transaction management.
- KKT verification.
- Timestamp tracking.

Optimization results remain available for subsequent database queries.

## 6. Execution Instructions

### Python

Save the implementation as:

    constrained_optimization.py

Execute:

    python constrained_optimization.py

### JavaScript

Save the implementation as:

    constrained_optimization.js

Execute:

    node constrained_optimization.js

### C++17

Save the implementation as:

    constrained_optimization.cpp

Compile:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic constrained_optimization.cpp -o constrained_optimization

Execute:

    ./constrained_optimization

On Windows:

    constrained_optimization.exe

### Java 17

Save the implementation as:

    ConstrainedOptimization.java

Compile:

    javac ConstrainedOptimization.java

Execute:

    java ConstrainedOptimization

### PostgreSQL

Save the implementation as:

    constrained_optimization.sql

Execute:

    psql -U postgres -d your_database -f constrained_optimization.sql

Replace your_database with an existing PostgreSQL database name.

Retrieve stored results:

    SELECT *
    FROM optimization.results
    ORDER BY result_id DESC;

## 7. Input Validation and Error Handling

The implementations include the following safeguards:

1. Reject non-finite optimization variables.
2. Check equality constraint feasibility.
3. Check inequality constraint feasibility.
4. Verify nonnegative inequality multipliers.
5. Verify KKT stationarity.
6. Verify complementary slackness.
7. Use floating-point tolerances instead of exact floating-point comparisons.
8. Report optimization failures.
9. Prevent invalid database records through table constraints.
10. Use transactional database execution.

The numerical tolerance is:

    ε = 1e-9

## 8. Complexity Analysis

The implemented problem has two decision variables and one equality constraint.

The equality constraint reduces the problem to a one-dimensional optimization problem.

The feasible interval is:

    0 <= x <= 2

The solution is obtained through constant-time arithmetic and boundary projection.

| Operation | Time complexity | Space complexity |
|---|---|---|
| Objective evaluation | O(1) | O(1) |
| Gradient calculation | O(1) | O(1) |
| Equality constraint verification | O(1) | O(1) |
| Inequality verification | O(1) | O(1) |
| KKT verification | O(1) | O(1) |
| Complete optimization | O(1) | O(1) |

These complexity estimates apply to the specific two-variable analytical problem implemented here, not to general-purpose nonlinear optimization.

## 9. Technical Considerations

### Convexity

The objective function is strictly convex because its Hessian matrix is:

    H = | 2  0 |
        | 0  2 |

Both eigenvalues are positive.

The equality constraint is affine, and the inequality constraints define a convex feasible region.

Consequently, the KKT conditions are sufficient for global optimality in this problem.

### Active and inactive constraints

At the optimum:

- The equality constraint is active because it must hold exactly.
- The constraint y >= 0 is active because y = 0.
- The constraint x >= 0 is inactive because x = 2 > 0.

The positive multiplier μy = 6 indicates that the y >= 0 constraint is active.

### Numerical precision

Floating-point calculations can introduce small numerical errors.

The implementations therefore use a configurable or predefined tolerance when checking feasibility and optimality conditions.

### General-purpose optimization limitations

This project demonstrates an analytical solution for a specific convex optimization problem.

It is not a general-purpose nonlinear optimization library.

A general-purpose implementation would require additional capabilities, including:

- Arbitrary-dimensional decision variables.
- Multiple equality constraints.
- Multiple inequality constraints.
- Active-set identification.
- Numerical gradient estimation.
- Hessian calculations.
- Newton and quasi-Newton methods.
- Line searches.
- Convergence criteria.
- Infeasibility detection.
- Constraint qualification checks.

## 10. Applications

Constrained optimization is used in:

1. Portfolio optimization.
2. Financial risk management.
3. Resource allocation.
4. Supply chain optimization.
5. Machine learning.
6. Neural network training.
7. Engineering design.
8. Production planning.
9. Energy management.
10. Operations research.
11. Scheduling and logistics.
12. Scientific computing.

## 11. Learning Outcomes

After implementing this project, learners should understand:

- Objective functions.
- Equality constraints.
- Inequality constraints.
- Lagrange multipliers.
- Feasible and infeasible solutions.
- Active and inactive constraints.
- KKT stationarity.
- Primal feasibility.
- Dual feasibility.
- Complementary slackness.
- Convex optimization.
- Numerical validation.
- Cross-language implementation of mathematical algorithms.

## 12. Final Expected Solution

The globally optimal solution is:

    x* = 2

    y* = 0

    f(x*, y*) = 9

The corresponding KKT multipliers are:

    λ = 6

    μx = 0

    μy = 6

All five implementations independently calculate or verify the same constrained optimization solution.
