# Multivariable Calculus: Partial Derivatives, Gradients and Directional Derivatives

## 1. Mathematical Foundation

Multivariable calculus studies functions whose inputs contain two or more independent variables.

A scalar-valued function of three variables can be represented as:

\[
f:\mathbb{R}^{3}\rightarrow\mathbb{R}
\]

For example:

\[
f(x,y,z)=x^2y+y^2z+z^2x
\]

The input is a point in three-dimensional space:

\[
\mathbf{x}=(x,y,z)
\]

The output is one real number.

Three important concepts describe how the output changes when the input changes:

- Partial derivatives measure changes along individual coordinate directions.
- The gradient combines all first-order partial derivatives into a vector.
- Directional derivatives measure changes along an arbitrary specified direction.

These concepts are closely related but represent different mathematical operations.

## 2. Partial Derivatives

A partial derivative measures the rate of change of a multivariable function with respect to one variable while holding the other variables constant.

For a function of three variables:

\[
f(x,y,z)
\]

The three first-order partial derivatives are:

\[
\frac{\partial f}{\partial x},
\quad
\frac{\partial f}{\partial y},
\quad
\frac{\partial f}{\partial z}
\]

Consider:

\[
f(x,y,z)=x^2y+y^2z+z^2x
\]

Differentiating with respect to \(x\):

\[
\frac{\partial f}{\partial x}=2xy+z^2
\]

Differentiating with respect to \(y\):

\[
\frac{\partial f}{\partial y}=x^2+2yz
\]

Differentiating with respect to \(z\):

\[
\frac{\partial f}{\partial z}=y^2+2zx
\]

At the point:

\[
P=(1,2,3)
\]

The derivatives are:

\[
\frac{\partial f}{\partial x}=13
\]

\[
\frac{\partial f}{\partial y}=13
\]

\[
\frac{\partial f}{\partial z}=7
\]

The numerical implementations approximate these derivatives using central differences.

\[
\frac{\partial f}{\partial x_i}
\approx
\frac{
f(\mathbf{x}+h\mathbf{e}_i)
-
f(\mathbf{x}-h\mathbf{e}_i)
}{2h}
\]

Where:

- \(h\) is a small numerical step.
- \(\mathbf{e}_i\) is the unit vector along coordinate \(i\).
- \(\mathbf{x}\) is the evaluation point.

Central differences use function evaluations on both sides of the point. Their truncation error is generally of order \(O(h^2)\) for sufficiently smooth functions.

A smaller step does not always improve accuracy because floating-point cancellation becomes more significant as the step approaches machine precision.

## 3. Gradient Vectors

The gradient is a vector containing all first-order partial derivatives.

For a function of three variables:

\[
\nabla f(x,y,z)=
\begin{bmatrix}
\frac{\partial f}{\partial x}\\
\frac{\partial f}{\partial y}\\
\frac{\partial f}{\partial z}
\end{bmatrix}
\]

For the polynomial:

\[
\nabla f=
\begin{bmatrix}
2xy+z^2\\
x^2+2yz\\
y^2+2zx
\end{bmatrix}
\]

At \(P=(1,2,3)\):

\[
\nabla f(P)=
\begin{bmatrix}
13\\
13\\
7
\end{bmatrix}
\]

The gradient magnitude is:

\[
\|\nabla f\|=
\sqrt{
\left(\frac{\partial f}{\partial x}\right)^2+
\left(\frac{\partial f}{\partial y}\right)^2+
\left(\frac{\partial f}{\partial z}\right)^2
}
\]

Therefore:

\[
\|\nabla f(P)\|=\sqrt{387}
\]

The gradient has two important geometric properties:

1. It points in the direction of the greatest instantaneous increase of the function, provided the gradient is nonzero.
2. It is perpendicular to the level surface through the point, wherever that surface is regular.

A zero gradient indicates a stationary point. It does not establish whether that point is a minimum, maximum or saddle point.

## 4. Directional Derivatives

A directional derivative measures the instantaneous rate of change of a scalar field in a specified direction.

Let the direction vector be:

\[
\mathbf{v}=(a,b,c)
\]

Its magnitude is:

\[
\|\mathbf{v}\|=\sqrt{a^2+b^2+c^2}
\]

The corresponding unit direction is:

\[
\mathbf{u}=\frac{\mathbf{v}}{\|\mathbf{v}\|}
\]

The directional derivative is:

\[
D_{\mathbf{u}}f(P)=\nabla f(P)\cdot\mathbf{u}
\]

Consider:

\[
P=(1,2,3)
\]

\[
\nabla f(P)=(13,13,7)
\]

Choose:

\[
\mathbf{v}=(1,1,0)
\]

The normalized direction is:

\[
\mathbf{u}=
\left(
\frac{1}{\sqrt{2}},
\frac{1}{\sqrt{2}},
0
\right)
\]

Thus:

\[
D_{\mathbf{u}}f(P)
=
13\frac{1}{\sqrt{2}}
+
13\frac{1}{\sqrt{2}}
\]

\[
\boxed{D_{\mathbf{u}}f(P)=13\sqrt{2}}
\]

The direction must be nonzero. Normalization is essential because directional derivatives are defined using unit directions.

A positive directional derivative indicates an increase in the specified direction. A negative value indicates a decrease. A zero value indicates no first-order change in that direction.

## 5. Relationship Between the Three Concepts

| Concept | Mathematical representation | Purpose |
|---|---|---|
| Partial derivative | \(\partial f/\partial x_i\) | Measures change along one coordinate axis |
| Gradient | \(\nabla f\) | Combines all first-order partial derivatives |
| Directional derivative | \(\nabla f\cdot\mathbf{u}\) | Measures change along a selected unit direction |

The relationship is:

\[
\text{Partial derivatives}
\rightarrow
\text{Gradient}
\rightarrow
\text{Directional derivative}
\]

The gradient provides the information needed to calculate the directional derivative in any valid direction.

The maximum directional derivative at a point is:

\[
\max_{\|\mathbf{u}\|=1}D_{\mathbf{u}}f
=
\|\nabla f\|
\]

This maximum occurs in the gradient direction when the gradient is nonzero.

## 6. Python Implementation

The Python implementation uses object-oriented modeling and immutable result records.

### Main components

| Component | Responsibility |
|---|---|
| `ScalarField` | Represents and evaluates a multivariable function |
| `NumericalConfig` | Stores differentiation and optimization settings |
| `DerivativeResult` | Stores one partial derivative |
| `GradientResult` | Stores gradient components and magnitude |
| `DirectionalResult` | Stores normalized direction and derivative |
| `OptimizationResult` | Stores optimization outcome |
| `OptimizationStatus` | Defines convergence states |

### Implemented mechanisms

- Function evaluation with dimensional validation.
- Central-difference partial derivatives.
- Gradient construction using coordinate-wise differentiation.
- Unit-vector normalization.
- Dot-product evaluation.
- Gradient verification against an analytical solution.
- Gradient descent for a convex objective.
- JSON experiment reporting.
- Assertions covering numerical and validation behavior.

The polynomial example provides a known analytical gradient against which numerical calculations can be checked.

The optimization example uses:

\[
g(x,y)=(x-2)^2+2(y+1)^2
\]

Its analytical gradient is:

\[
\nabla g=
\begin{bmatrix}
2(x-2)\\
4(y+1)
\end{bmatrix}
\]

The global minimum is:

\[
(x^*,y^*)=(2,-1)
\]

This provides a controlled test of numerical optimization.

## 7. JavaScript Implementation

The JavaScript implementation uses an event-driven optimization architecture.

### Main components

| Component | Responsibility |
|---|---|
| `ScalarField` | Validates and evaluates scalar functions |
| `ExperimentRunner` | Manages iterative optimization |
| `CalculusError` | Base calculation exception |
| `ValidationError` | Handles invalid input |
| `NumericalError` | Handles unstable calculations |
| `saveReport` | Writes structured JSON results |

### Event-driven behavior

The optimization engine emits events:

- `iteration`: reports the latest optimization state.
- `completed`: reports successful convergence.
- `failed`: reports numerical failure.
- `cancelled`: reports cancellation.

The asynchronous execution model periodically yields control using Node.js scheduling.

This is useful when numerical experiments run alongside other application tasks.

The implementation supports both:

- Gradient descent for minimization.
- Gradient ascent for maximization.

The direction of movement is determined by the optimization mode.

An important limitation is that the optimization implementation does not automatically reduce the learning rate when a candidate step worsens the objective. It reports divergence instead.

## 8. C++17 Implementation

The C++ implementation uses explicit domain modeling and standard library containers.

### Main components

| Component | Responsibility |
|---|---|
| `ScalarField` | Owns the scalar function and numerical configuration |
| `NumericalConfig` | Controls step size and iteration limits |
| `GradientResult` | Stores a gradient and its magnitude |
| `DirectionalResult` | Stores directional derivative information |
| `OptimizationResult` | Stores optimization state |
| `OptimizationStatus` | Represents termination conditions |

`std::vector<double>` represents points and vectors in arbitrary dimensions.

`std::inner_product` performs dot-product calculations.

`std::hypot` computes vector magnitudes.

The implementation separates numerical operations from domain validation.

The function is represented by a callable function pointer, making the engine independent of the particular polynomial and quadratic examples.

Exceptions are used to distinguish invalid dimensions from numerical failures.

The implementation demonstrates how mathematical operations can be encapsulated in a reusable computational engine without external dependencies.

## 9. Java 17 Implementation

The Java implementation uses an enterprise-oriented domain structure.

### Domain types

| Type | Purpose |
|---|---|
| `Point` | Immutable representation of a point in \(\mathbb{R}^n\) |
| `ScalarField` | Defines a scalar-valued mathematical function |
| `DerivativeResult` | Represents a derivative calculation |
| `GradientResult` | Represents gradient information |
| `DirectionalResult` | Represents a directional calculation |
| `OptimizationPolicy` | Defines optimization constraints |
| `OptimizationResult` | Represents the final optimization state |

Java records provide immutable result objects.

The `ScalarFunction` interface allows different mathematical functions to be registered without modifying the differentiation engine.

`OptimizationPolicy` separates optimization configuration from optimization execution.

`OptimizationService` handles the actual iterative process.

This separation makes it possible to introduce different optimization policies without changing the underlying scalar-field implementation.

The Java implementation supports minimization and maximization through explicit enumerated modes.

## 10. PostgreSQL Data Model

The PostgreSQL implementation stores mathematical definitions, numerical inputs, calculated results and optimization histories.

The schema is named:

`multivariable_calculus`

### Relational entities

| Table | Stored information |
|---|---|
| `scalar_fields` | Mathematical functions and dimensions |
| `numerical_configurations` | Step sizes, tolerances and iteration limits |
| `calculus_points` | Coordinates in multidimensional space |
| `partial_derivatives` | Individual partial derivative results |
| `gradient_results` | Gradient vectors and magnitudes |
| `directional_derivatives` | Direction vectors and directional derivatives |
| `optimization_experiments` | Optimization configuration and current state |
| `optimization_iterations` | Individual optimization iterations |

### Relationships

The database follows this logical structure:

Scalar Fields  
→ Calculus Points  
→ Partial Derivatives  
→ Gradient Results  
→ Directional Derivatives

Scalar Fields  
→ Optimization Experiments  
→ Optimization Iterations

Foreign keys maintain relationships between mathematical functions, points and calculated results.

Composite foreign keys ensure that a point or gradient belongs to the correct scalar field.

### Database functions

The script implements:

- `validate_coordinates`
- `evaluate_field`
- `calculate_partial_derivative`
- `calculate_gradient`
- `vector_magnitude`
- `calculate_directional_derivative`

These functions perform numerical operations directly inside PostgreSQL.

### Stored procedures

`record_calculus_analysis` calculates and persists partial derivatives and gradient information for a selected point.

`execute_optimization_iteration` performs one optimization iteration.

The optimization procedure locks its experiment row using `FOR UPDATE`. This prevents two concurrent workers from modifying the same experiment state simultaneously.

Each iteration records the updated coordinates, objective value and gradient magnitude.

The procedure can be executed repeatedly until the experiment converges, diverges or reaches its iteration limit.

### Database integrity

The schema uses:

- Primary keys.
- Foreign keys.
- Unique constraints.
- Check constraints.
- Enumerated types.
- Numerical validation.
- Indexes for common retrieval operations.
- Transactions for consistent initialization.

The database deliberately restricts registered mathematical functions to those implemented in `evaluate_field`. Registering a new function requires adding its corresponding evaluation logic.

## 11. Gradient Descent and Optimization

Gradient descent uses the gradient to move toward a local minimum.

The update rule is:

\[
\mathbf{x}_{k+1}
=
\mathbf{x}_k-\alpha\nabla f(\mathbf{x}_k)
\]

Where:

- \(\mathbf{x}_k\) is the current point.
- \(\alpha\) is the learning rate.
- \(\nabla f(\mathbf{x}_k)\) is the current gradient.

For maximization, the update direction changes:

\[
\mathbf{x}_{k+1}
=
\mathbf{x}_k+\alpha\nabla f(\mathbf{x}_k)
\]

### Optimization states

| State | Meaning |
|---|---|
| Converged | Gradient magnitude satisfies the tolerance |
| Maximum iterations | The iteration limit has been reached |
| Diverged | The numerical update becomes invalid or moves in the wrong direction |
| Cancelled | The JavaScript experiment was explicitly cancelled |

A small gradient magnitude is a numerical stopping condition, not proof of global optimality.

For non-convex functions, gradient-based methods can converge to local minima, local maxima or saddle points.

The learning rate strongly affects convergence.

A large learning rate can cause overshooting or divergence. A small learning rate can require many iterations.

## 12. Numerical Accuracy and Error Analysis

Numerical differentiation introduces approximation errors.

Central differences have two principal sources of error:

1. Truncation error caused by approximating the derivative with finite steps.
2. Floating-point error caused by finite numerical precision.

For sufficiently smooth functions, central differences have truncation error proportional to:

\[
O(h^2)
\]

The choice of \(h\) depends on function scale, numerical precision and the behavior of the function near the evaluation point.

The implementations use configurable step sizes instead of assuming that one value works for every mathematical problem.

### Numerical validation

The implementations check:

- Coordinate dimensions.
- Non-finite coordinates.
- Invalid variable indices.
- Zero direction vectors.
- Invalid differentiation steps.
- Non-finite function values.
- Non-finite derivative results.
- Invalid learning rates.
- Iteration limits.
- Optimization divergence.

Numerical derivatives should be compared with analytical derivatives whenever the latter are available.

## 13. Computational Complexity

Let \(n\) represent the number of independent variables.

| Operation | Computational complexity |
|---|---|
| Scalar function evaluation | Depends on the function |
| One numerical partial derivative | Approximately two function evaluations |
| Complete numerical gradient | Approximately \(2n\) function evaluations |
| Gradient magnitude | \(O(n)\) |
| Direction normalization | \(O(n)\) |
| Directional derivative | \(O(n)\), excluding gradient calculation |
| One gradient descent iteration | Approximately \(2n\) function evaluations |

For a function evaluation cost of \(T_f\), the numerical gradient costs approximately:

\[
O(nT_f)
\]

An optimization run with \(k\) iterations therefore has approximate computational cost:

\[
O(knT_f)
\]

The implementations use coordinate-wise differentiation because it is straightforward and works for arbitrary dimensional scalar fields.

For large-scale problems, analytical derivatives, automatic differentiation or more advanced numerical techniques can reduce computational overhead.

## 14. Practical Applications

### Machine learning

The gradient of a loss function indicates how model parameters should change to reduce prediction error.

\[
\nabla_\theta L(\theta)
\]

Gradient descent uses this information to update model parameters.

### Engineering optimization

Multivariable functions can represent performance, cost, energy consumption or material stress.

Partial derivatives identify the influence of individual design variables.

### Physics

Scalar fields describe quantities such as temperature, electric potential and pressure.

The gradient identifies spatial variation.

### Economics and finance

Multivariable functions can represent utility, production, cost and portfolio objectives.

Partial derivatives measure the marginal effect of individual inputs.

### Scientific computing

Numerical gradients are useful when a mathematical function is available for evaluation but its analytical derivative is difficult to obtain.

## 15. Implementation Limitations

The five implementations use numerical differentiation rather than symbolic differentiation.

Their principal limitations are:

- Numerical derivatives depend on the selected step size.
- Discontinuous and non-differentiable functions can produce misleading approximations.
- Domain boundaries may prevent symmetric central-difference evaluations.
- Gradient descent does not guarantee a global optimum for non-convex functions.
- The JavaScript and C++ implementations stop when a proposed optimization step worsens the objective.
- The Java and Python implementations use explicit optimization policies and termination states.
- The PostgreSQL evaluator supports only its two registered sample functions.
- The implementations do not calculate Hessian matrices or second-order derivatives.

The examples use smooth polynomial and quadratic functions so that numerical calculations can be checked against known analytical results.

## 16. Execution and Verification

| Implementation | Runtime | Main execution |
|---|---|---|
| Python | Python 3.10+ | `python multivariable_calculus.py` |
| JavaScript | Node.js 18+ | `node multivariable_calculus.js` |
| C++17 | C++17 compiler | `g++ -std=c++17 -O2 -Wall -Wextra -pedantic multivariable_calculus.cpp -o calculus` |
| Java | Java 17 | `javac MultivariableCalculus.java` followed by `java MultivariableCalculus` |
| PostgreSQL | PostgreSQL 14+ | Execute the SQL script using `psql` |

The Python, JavaScript, C++17 and Java 17 programs include executable tests.

The expected numerical results for the polynomial example are:

| Calculation | Expected result |
|---|---:|
| Function value at (1,2,3) | 29 |
| Partial derivative with respect to x | 13 |
| Partial derivative with respect to y | 13 |
| Partial derivative with respect to z | 7 |
| Gradient | (13,13,7) |
| Gradient magnitude | \(\sqrt{387}\) |
| Directional derivative along (1,1,0) | \(13\sqrt{2}\) |

The quadratic optimization example has a known minimum at:

\[
\boxed{(2,-1)}
\]

with:

\[
\boxed{f(2,-1)=0}
\]

These known values provide reference points for checking the numerical implementations.
