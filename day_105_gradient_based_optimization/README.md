# Gradient-Based Optimization

## 1. Project Overview

This project implements gradient-based optimization using gradient descent in five different programming environments:

1. Python 3
2. JavaScript (Node.js)
3. C++17
4. Java 17
5. PostgreSQL

All implementations solve the same mathematical optimization problem independently.

The project demonstrates how gradient descent updates model parameters using derivatives to minimize an objective function.

## 2. Problem Definition

Consider the objective function:

f(x, y) = (x - 3)^2 + 2(y + 2)^2

The objective is to find values of x and y that minimize this function.

The global minimum is:

x = 3

y = -2

Minimum objective value:

f(3, -2) = 0

This is a convex quadratic optimization problem with a unique global minimum.

## 3. Mathematical Foundation

### 3.1 Gradient Descent

Gradient descent is an iterative optimization algorithm.

It updates parameters in the direction opposite to the gradient.

General update rule:

θ(t+1) = θ(t) - α∇f(θ(t))

Where:

- θ represents the model parameters.
- α represents the learning rate.
- ∇f represents the gradient.
- t represents the current iteration.

For this project:

θ = (x, y)

### 3.2 Gradient Calculation

The objective function is:

f(x, y) = (x - 3)^2 + 2(y + 2)^2

Partial derivatives:

∂f/∂x = 2(x - 3)

∂f/∂y = 4(y + 2)

Therefore:

∇f(x, y) = (2(x - 3), 4(y + 2))

### 3.3 Parameter Updates

The update equations become:

x(t+1) = x(t) - α × 2(x(t) - 3)

y(t+1) = y(t) - α × 4(y(t) + 2)

Each iteration moves the parameters closer to the minimum when the learning rate is appropriately selected.

## 4. Learning Rate

The learning rate controls the size of each optimization step.

The project evaluates five learning rates:

| Learning Rate | Expected Behaviour |
|---|---|
| 0.01 | Small, gradual updates |
| 0.05 | Moderate updates |
| 0.10 | Faster convergence |
| 0.20 | Faster updates |
| 0.30 | Larger updates |

For this particular objective, the Hessian matrix is:

H = [[2, 0], [0, 4]]

Its largest eigenvalue is 4.

For ordinary gradient descent on this quadratic objective, convergence occurs when:

0 < α < 2 / 4

Therefore:

0 < α < 0.5

A learning rate outside this interval does not guarantee convergence.

The appropriate learning rate depends on the objective function and its curvature.

## 5. Convergence

An optimization algorithm should stop when it reaches a sufficiently accurate solution.

This project uses two stopping criteria.

### 5.1 Gradient Norm

The gradient norm is:

||∇f|| = sqrt((∂f/∂x)^2 + (∂f/∂y)^2)

Optimization converges when:

||∇f|| <= tolerance

The default tolerance is 1e-8.

### 5.2 Objective Stabilization

The implementation also monitors the change in objective value.

If the objective improvement remains below the configured tolerance for a specified number of consecutive iterations, optimization stops.

The default patience is five iterations.

Objective stabilization alone does not prove that a global minimum has been reached. The gradient norm is the stronger stopping condition.

## 6. Optimization Landscape

The selected function is a convex quadratic surface.

Its optimization landscape is shaped like an elliptical bowl.

The minimum occurs at:

(3, -2)

The coefficient of the y component is larger than the coefficient of the x component. Therefore, the function has greater curvature along the y direction.

This difference in curvature influences the optimization step sizes and convergence behaviour.

The Hessian matrix is positive definite, confirming strict convexity.

## 7. Gradient Clipping

Gradient clipping limits the magnitude of the gradient before applying the parameter update.

The implementation uses:

If ||∇f|| > threshold:

g_clipped = g × threshold / ||g||

Otherwise:

g_clipped = g

The default threshold is 100.

Gradient clipping can help control excessively large updates.

It does not guarantee convergence or replace appropriate learning-rate selection.

## 8. Implementation Details

### Python

File: gradient_descent.py

Features:

- Dataclasses for configuration and results.
- Analytical gradient computation.
- Gradient clipping.
- Convergence monitoring.
- Optimization history.
- JSON output.
- Input and numerical validation.

Execution:

    python gradient_descent.py

Output:

    optimization_results.json

### JavaScript

File: gradient_descent.js

Features:

- Native JavaScript classes.
- Configuration validation.
- Floating-point numerical checks.
- Gradient clipping.
- Optimization history.
- JSON serialization.
- Node.js file-system integration.

Execution:

    node gradient_descent.js

Output:

    optimization_results.json

Requirement:

Node.js 18 or later.

### C++17

File: gradient_descent.cpp

Features:

- Encapsulated optimization class.
- Structures for configuration and results.
- Standard mathematical library.
- Vector-based optimization history.
- Numerical validation.
- CSV output.
- Exception handling.

Compile:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic gradient_descent.cpp -o gradient_descent

Run:

    ./gradient_descent

On Windows:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic gradient_descent.cpp -o gradient_descent.exe

    .\gradient_descent.exe

Output:

    optimization_results.csv

### Java 17

File: GradientDescent.java

Features:

- Java records for configuration, iteration history, and results.
- Encapsulated optimization logic.
- Immutable returned history.
- Floating-point validation.
- Gradient clipping.
- Buffered file output.
- Exception handling.

Compile:

    javac --release 17 GradientDescent.java

Run:

    java GradientDescent

Output:

    optimization_results.csv

Requirement:

Java Development Kit 17 or later.

### PostgreSQL

File: gradient_descent.sql

Features:

- Dedicated database schema.
- Configuration table.
- Optimization-run table.
- Iteration-history table.
- Objective-function implementation.
- Gradient calculation function.
- Gradient-descent stored procedure.
- Input constraints.
- Convergence monitoring.
- Experiment comparison queries.

Execution:

    psql -U postgres -d postgres -f gradient_descent.sql

The script creates a schema named gradient_optimization.

It removes an existing schema with that name before recreating it. Existing data in that schema will therefore be deleted.

Use a test database when running the complete script.

Requirement:

PostgreSQL 14 or later.

## 9. Input Validation and Error Handling

All implementations validate:

- Positive learning rate.
- Positive convergence tolerance.
- Positive maximum iteration count.
- Positive gradient clipping threshold.
- Positive patience value.
- Finite initial coordinates.

They also monitor:

- Non-finite objective values.
- Invalid gradients.
- Numerical overflow.
- Excessive iteration counts.
- Output-file failures where applicable.

The PostgreSQL implementation uses database constraints and stored-procedure validation.

## 10. Expected Results

All five implementations should approach:

x = 3

y = -2

f(x, y) = 0

Small differences can occur because of floating-point precision and stopping conditions.

The optimization runs begin at:

x = 10

y = 8

The initial objective value is:

f(10, 8) = 301

The learning-rate experiments allow the convergence behaviour to be compared across different step sizes.

## 11. Complexity Analysis

Let:

- n represent the number of optimization iterations.
- d represent the number of parameters.

For this implementation, d = 2.

### Time Complexity

Each iteration calculates:

- The objective function.
- The gradient.
- The gradient norm.
- The parameter update.

Each operation requires constant time for this two-dimensional problem.

Therefore:

Time complexity = O(n × d)

Since d = 2:

Time complexity = O(n)

### Space Complexity

The implementations store iteration history.

Each iteration stores a fixed number of values.

Therefore:

Space complexity = O(n × d)

For this problem:

Space complexity = O(n)

If only the final optimization result is required, iteration history can be omitted to reduce auxiliary memory usage to O(d).

The PostgreSQL implementation also incurs database storage and indexing overhead for its persisted iteration history.

## 12. Technical Considerations

### Learning Rate Selection

A learning rate that is too small can cause slow convergence.

A learning rate that is too large can cause oscillations or divergence.

Learning-rate selection should consider the curvature of the objective function.

### Convex and Non-Convex Landscapes

This project uses a convex objective function with one global minimum.

Real-world machine learning problems can have non-convex optimization landscapes.

These may contain:

- Local minima.
- Saddle points.
- Flat regions.
- Steep gradients.
- Narrow valleys.

Gradient descent does not guarantee finding a global minimum for arbitrary non-convex functions.

### Floating-Point Precision

The implementations use double-precision floating-point arithmetic where available.

Small numerical differences between programming languages are expected.

### Gradient Verification

For practical machine learning applications, analytical gradients should be checked against numerical approximations.

A central finite-difference approximation is:

∂f/∂x ≈ [f(x + ε, y) - f(x - ε, y)] / (2ε)

This helps detect derivative implementation errors.

### Production Considerations

For larger optimization problems, consider:

- Adaptive learning rates.
- Momentum.
- RMSProp.
- Adam.
- Mini-batch gradient descent.
- Learning-rate scheduling.
- Backtracking line search.
- Automatic differentiation.
- Checkpointing.
- Early stopping.

Gradient clipping should be treated as a numerical stabilization technique rather than a universal solution to optimization instability.

## 13. Testing and Verification

Verify the following conditions:

1. All implementations start from the same initial coordinates.
2. All implementations use the same objective function.
3. All implementations calculate the same analytical gradient.
4. All implementations apply the same learning-rate values.
5. All implementations use consistent convergence criteria.
6. The final coordinates approach (3, -2).
7. The final objective approaches zero.
8. Invalid learning rates are rejected.
9. Non-finite coordinates are rejected.
10. Maximum iteration limits are enforced.

## 14. Project Learning Outcomes

After completing this project, the learner should understand:

- Mathematical optimization.
- Gradient calculation.
- Partial derivatives.
- Gradient descent.
- Learning-rate selection.
- Convergence criteria.
- Optimization landscapes.
- Gradient clipping.
- Numerical stability.
- Convex optimization.
- Cross-language algorithm implementation.
- PostgreSQL stored procedures.
- Optimization experiment tracking.

## 15. Conclusion

This project provides five independent implementations of gradient descent using Python, JavaScript, C++17, Java 17, and PostgreSQL.

The implementations solve the same convex optimization problem and demonstrate how learning rates, gradients, convergence criteria, and optimization landscapes influence iterative parameter updates.
