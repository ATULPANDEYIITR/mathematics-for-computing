# Advanced Optimization: Newton's Method, Hessian and Second-Order Optimization

## 1. Project Overview

This project implements Newton's method for multivariable numerical optimization using five programming and database technologies:

1. Python 3
2. JavaScript (Node.js)
3. C++17
4. Java 17
5. PostgreSQL

Each implementation independently solves the same mathematical optimization problem.

The project demonstrates how second-order optimization uses both the gradient and Hessian matrix to determine an efficient search direction.

The implementations include numerical stability checks, Hessian regularization, line search, convergence monitoring and error handling.

## 2. Mathematical Problem

Minimize the following objective function:

f(x, y) = (x - 3)^2 + 2(y + 2)^2 + xy

The objective is a differentiable quadratic function of two variables.

### Gradient

The gradient contains the first-order partial derivatives:

∇f(x, y) =

[2(x - 3) + y]

[4(y + 2) + x]

The gradient indicates the direction of the steepest increase in the objective function.

Optimization algorithms generally move in the opposite direction to reduce the objective.

### Hessian Matrix

The Hessian contains the second-order partial derivatives:

H(x, y) =

[2  1]

[1  4]

The Hessian describes the local curvature of the objective function.

Its off-diagonal elements represent interactions between the optimization variables.

### Newton's Update Rule

Newton's method calculates the search direction by solving:

H(xₖ) dₖ = -∇f(xₖ)

The optimization point is updated using:

xₖ₊₁ = xₖ + αₖdₖ

Where:

- xₖ represents the current optimization point.
- H(xₖ) represents the Hessian matrix.
- ∇f(xₖ) represents the gradient.
- dₖ represents the Newton search direction.
- αₖ represents the step size.

When the Hessian is positive definite and the objective is sufficiently well behaved, the Newton direction is a descent direction.

## 3. Analytical Solution

The optimum occurs when both gradient components equal zero.

Solving:

2x + y = 6

x + 4y = -8

Produces:

x* = 8/7

y* = -9/7

The corresponding minimum objective value is:

f(x*, y*) = -19/7

Approximately:

- Optimal x: 1.1428571429
- Optimal y: -1.2857142857
- Minimum objective: -2.7142857143

The Hessian is positive definite because its leading principal minors are positive:

First principal minor = 2 > 0

Determinant = (2 × 4) - (1 × 1) = 7 > 0

Therefore, the objective function is strictly convex and the analytical stationary point is its unique global minimum.

## 4. Implementation Architecture

### Python

The Python implementation uses:

- Type annotations.
- Dataclasses for optimization results.
- Analytical gradient and Hessian functions.
- Cholesky decomposition.
- Forward and backward substitution.
- Hessian regularization.
- Armijo backtracking.
- Floating-point validation.
- Assertions for analytical verification.

The implementation uses only Python's standard library.

Execution:

python newton_optimization.py

### JavaScript

The JavaScript implementation uses:

- ES6 functions and classes.
- Array-based vector and matrix operations.
- Number.isFinite() for numerical validation.
- Cholesky decomposition.
- Exception-based error handling.
- Armijo line search.
- Analytical solution verification.

Execution:

node newton_optimization.js

### C++17

The C++ implementation uses:

- std::vector for numerical storage.
- Strongly typed function interfaces.
- std::runtime_error for optimization failures.
- Cholesky decomposition.
- Efficient forward and backward substitution.
- Standard mathematical library functions.
- Exception handling.

Compilation:

g++ -std=c++17 -O2 -Wall -Wextra -pedantic newton_optimization.cpp -o newton_optimization

Execution:

./newton_optimization

On Windows:

newton_optimization.exe

### Java 17

The Java implementation uses:

- Java 17 language features.
- Records for optimization results.
- Encapsulated numerical functions.
- Primitive arrays for numerical calculations.
- Cholesky decomposition.
- Runtime validation.
- Exception-based failure handling.

Compilation:

javac NewtonOptimization.java

Execution:

java NewtonOptimization

### PostgreSQL

The PostgreSQL implementation uses PL/pgSQL and provides reusable database functions.

Database components include:

- objective(): Calculates the objective function.
- gradient(): Calculates the first-order derivatives.
- hessian(): Returns the Hessian matrix.
- solve_2x2(): Solves the Newton linear system using Cholesky decomposition.
- newton_method(): Executes the complete optimization procedure.

Execution:

psql -U postgres -d your_database -f newton_optimization.sql

The SQL script creates a dedicated optimization schema and uses database functions to separate mathematical calculations from optimization control logic.

## 5. Numerical Optimization Techniques

### Newton's Method

Newton's method uses second-order information to estimate the local behavior of an objective function.

Unlike gradient descent, which relies exclusively on first-order derivatives, Newton's method accounts for curvature.

For well-conditioned convex problems, it can achieve quadratic convergence near the optimum.

### Hessian Regularization

A Hessian may be singular, indefinite or poorly conditioned.

To improve numerical stability, the implementations use diagonal regularization:

H_regularized = H + λI

Where:

- H is the original Hessian.
- λ is the regularization parameter.
- I is the identity matrix.

The implementations progressively increase λ when Cholesky decomposition fails.

This approach is related to damped Newton optimization and helps obtain a positive-definite search system.

Regularization does not guarantee a solution for every possible objective function. The implementation reports failure when the configured attempts cannot produce a valid direction.

### Cholesky Decomposition

The Newton system is solved using:

H = LLᵀ

Where L is a lower triangular matrix.

The resulting system is solved in two stages:

1. Ly = -∇f
2. Lᵀd = y

Cholesky decomposition is appropriate for symmetric positive-definite matrices.

It avoids explicitly calculating the inverse Hessian, which is generally less numerically stable and less efficient.

### Armijo Backtracking Line Search

A full Newton step may not always decrease the objective function.

The implementations use the Armijo sufficient-decrease condition:

f(x + αd) ≤ f(x) + cα∇f(x)ᵀd

Where:

- α is the step size.
- c is the sufficient-decrease parameter.
- d is the Newton direction.

The initial step size is 1.

If the condition is not satisfied, the step size is reduced until an acceptable step is found or the minimum permitted step is reached.

## 6. Input Validation and Numerical Safety

The implementations include the following safeguards:

- Initial coordinates must be finite.
- Optimization tolerance must be positive.
- Iteration limits must be valid.
- Gradient and Hessian dimensions must match.
- The Hessian must be symmetric.
- Cholesky decomposition checks positive definiteness.
- Numerical calculations are checked for invalid values.
- Non-descent directions are rejected.
- Line search failures are reported.
- Maximum iteration limits prevent indefinite execution.

The example uses an analytical Hessian, avoiding numerical differentiation errors.

For more general optimization problems, gradients and Hessians must be supplied consistently with the objective function.

## 7. Complexity Analysis

Let:

- n represent the number of optimization variables.
- k represent the number of Newton iterations.
- L represent the number of line-search evaluations.

### Time Complexity

| Operation | Complexity |
|---|---|
| Objective evaluation | O(1) for this example |
| Gradient evaluation | O(n) for this example |
| Hessian evaluation | O(n²) for a dense Hessian |
| Cholesky decomposition | O(n³) |
| Forward substitution | O(n²) |
| Backward substitution | O(n²) |
| Line search | O(L × C_f) |

Here, C_f represents the cost of evaluating the objective function.

For a dense Hessian, the dominant computational cost per iteration is O(n³).

Overall complexity is approximately:

O(k(n³ + L × C_f))

### Space Complexity

Dense Hessian storage requires O(n²) memory.

Cholesky decomposition requires O(n²) additional storage.

Therefore, overall space complexity is:

O(n²)

For sparse Hessians and specialized linear solvers, memory and computation requirements can be substantially reduced.

## 8. Expected Results

Starting from:

x₀ = [0, 0]

The optimizer should converge to:

x = 1.1428571429

y = -1.2857142857

Minimum objective:

-2.7142857143

The final gradient norm should be close to zero.

Because the example is a strictly convex quadratic function with a constant positive-definite Hessian, an undamped Newton step reaches the analytical minimum in one iteration, subject to floating-point precision.

## 9. Testing and Verification

Recommended validation tests include:

1. Start from the origin and verify convergence.
2. Start from a different finite coordinate pair.
3. Verify that the analytical gradient approaches zero.
4. Verify that the Hessian is symmetric.
5. Verify positive definiteness using its principal minors.
6. Verify the analytical minimum against the computed result.
7. Test invalid initial coordinates.
8. Test zero or negative tolerances.
9. Test insufficient iteration limits.
10. Test line-search failure handling using a suitable non-quadratic objective.

For this example, the following mathematical conditions must hold at the optimum:

∇f(x*) ≈ 0

H(x*) is positive definite.

f(x*) = -19/7

## 10. Practical Applications

Newton's method and Hessian-based optimization are useful in:

- Machine learning model training.
- Logistic regression.
- Statistical maximum likelihood estimation.
- Numerical optimization.
- Portfolio optimization.
- Computational economics.
- Scientific computing.
- Parameter estimation.
- Nonlinear least-squares problems.
- Engineering design optimization.

In machine learning, second-order information can improve convergence, although explicitly storing and decomposing large Hessian matrices may be prohibitively expensive.

For large-scale applications, common alternatives include:

- BFGS.
- L-BFGS.
- Newton-CG.
- Truncated Newton methods.
- Hessian-free optimization.
- Trust-region Newton methods.

## 11. Technical Limitations

This project uses a two-variable quadratic objective to make the mathematics and numerical behavior easy to verify.

The implementations are educational reference implementations rather than production-grade general-purpose optimization libraries.

Important limitations include:

- The analytical objective, gradient and Hessian are specific to the example.
- Dense matrix decomposition does not scale efficiently to very large dimensions.
- Regularization parameters are selected from a fixed sequence.
- Armijo backtracking may fail for difficult or poorly specified objectives.
- Local Newton optimization does not guarantee a global minimum for non-convex objectives.
- Numerical accuracy depends on floating-point precision and problem conditioning.

For production applications, consider adaptive regularization, trust-region methods, sparse matrix solvers, automatic differentiation and independent gradient/Hessian verification.

## 12. Learning Outcomes

After studying and executing the five implementations, learners should understand:

1. The difference between first-order and second-order optimization.
2. How gradients identify stationary points.
3. How Hessians represent curvature.
4. How Newton's method derives its search direction.
5. Why solving linear systems is preferable to explicitly calculating matrix inverses.
6. How Cholesky decomposition works.
7. Why Hessian regularization is useful.
8. How Armijo backtracking controls step size.
9. How convergence criteria affect numerical optimization.
10. How the same mathematical algorithm can be implemented independently across multiple programming languages and PostgreSQL.

The project provides a foundation for exploring advanced numerical optimization, machine learning optimization algorithms and large-scale second-order methods.
