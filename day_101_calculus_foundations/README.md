# Calculus Foundations

## Scope

This project implements four foundational areas of differential calculus:

1. Limits
2. Continuity
3. Derivatives
4. Derivative rules

The implementations use numerical approximation, symbolic differentiation, polynomial algebra, immutable mathematical expressions, and relational data management.

The same mathematical concepts are represented through five different engineering approaches:

| Implementation | Primary approach |
|---|---|
| Python | Numerical calculus and symbolic expression trees |
| JavaScript | Event-driven calculus evaluation |
| C++17 | Polynomial algebra and numerical computation |
| Java 17 | Immutable domain modeling and calculus services |
| PostgreSQL | Relational storage and database-side computation |

## 1. Mathematical foundations

### 1.1 Functions

A mathematical function maps an input from its domain to an output.

\[
f:D\rightarrow \mathbb{R}
\]

For example:

\[
f(x)=x^2
\]

If \(x=3\):

\[
f(3)=9
\]

A function has three important characteristics:

- Domain: permissible input values.
- Codomain: the declared output set.
- Range: values actually produced by the function.

A function may be defined only for certain inputs. For example:

\[
f(x)=\frac{1}{x}
\]

is undefined at \(x=0\).

The implementations distinguish invalid inputs, domain violations, and non-finite numerical results.

### 1.2 Limits

A limit describes the value a function approaches as its input approaches a specified point.

\[
\lim_{x\rightarrow a}f(x)=L
\]

The definition does not require the function to be defined at \(a\).

For a two-sided limit to exist, both one-sided limits must exist and agree:

\[
\lim_{x\rightarrow a^-}f(x)
=
\lim_{x\rightarrow a^+}f(x)
=
L
\]

The left-hand limit approaches the point from smaller input values.

The right-hand limit approaches it from larger input values.

Consider:

\[
f(x)=\frac{x^2-1}{x-1}
\]

For \(x\neq 1\), factorization gives:

\[
f(x)=x+1
\]

Therefore:

\[
\lim_{x\rightarrow 1}
\frac{x^2-1}{x-1}=2
\]

The original expression is undefined at \(x=1\), but its limit exists.

This is an example of a removable discontinuity.

#### Numerical implementation

The implementations estimate limits by evaluating the function at progressively smaller distances from the target point.

\[
h_n=\frac{0.1}{2^n}
\]

The sampled inputs are:

\[
a-h_n,\qquad a+h_n
\]

The final samples provide separate estimates of the left-hand and right-hand limits.

A tolerance determines whether the estimates are sufficiently close.

**Important limitation:** Numerical convergence tests do not constitute a mathematical proof that a limit exists. Oscillatory functions, slowly converging functions, singularities, and numerical overflow can produce misleading results.

### 1.3 Continuity

A function is continuous at \(x=a\) when all three conditions hold:

1. \(f(a)\) exists.
2. \(\lim_{x\rightarrow a}f(x)\) exists.
3. The function value equals the limit.

Mathematically:

\[
\boxed{
\lim_{x\rightarrow a}f(x)=f(a)
}
\]

Consider:

\[
f(x)=x^2
\]

At \(x=2\):

\[
f(2)=4
\]

and:

\[
\lim_{x\rightarrow 2}x^2=4
\]

Therefore, the function is continuous at \(x=2\).

#### Types of discontinuity

| Type | Characteristic |
|---|---|
| Removable | The limit exists, but the function value is missing or different. |
| Jump | Left-hand and right-hand limits are finite but unequal. |
| Infinite | Function values become unbounded near a point. |
| Oscillatory | Function values do not approach one common value. |

The implementations explicitly model continuity status and distinguish undefined function values from failed limit estimates.

### 1.4 Derivatives

A derivative measures the instantaneous rate of change of a function.

It is defined using a limit:

\[
f'(x)=
\lim_{h\rightarrow 0}
\frac{f(x+h)-f(x)}{h}
\]

The expression inside the limit is called the difference quotient.

For:

\[
f(x)=x^2
\]

the derivative is:

\[
f'(x)=2x
\]

At \(x=3\):

\[
f'(3)=6
\]

Geometrically, the derivative represents the slope of the tangent line to a curve at a point.

It also has practical interpretations:

- Position differentiated gives velocity.
- Velocity differentiated gives acceleration.
- Revenue differentiated gives marginal revenue.
- Cost differentiated gives marginal cost.

#### Numerical differentiation

A central difference approximation is:

\[
f'(x)\approx
\frac{f(x+h)-f(x-h)}{2h}
\]

This approximation generally has second-order truncation error.

The implementations also use Richardson extrapolation:

\[
D_{\text{improved}}
=
D(h/2)+
\frac{D(h/2)-D(h)}{3}
\]

The method combines estimates from two step sizes to reduce the leading approximation error.

A smaller step size is not always better. Excessively small values can increase floating-point cancellation errors.

#### One-sided derivatives

The left derivative is:

\[
f'_-(a)=
\lim_{h\rightarrow 0^+}
\frac{f(a)-f(a-h)}{h}
\]

The right derivative is:

\[
f'_+(a)=
\lim_{h\rightarrow 0^+}
\frac{f(a+h)-f(a)}{h}
\]

Consider:

\[
f(x)=|x|
\]

At zero:

\[
f'_-(0)=-1
\]

\[
f'_+(0)=1
\]

Since the one-sided derivatives differ, the function is not differentiable at zero.

The function is nevertheless continuous there.

This demonstrates that differentiability implies continuity, but continuity does not necessarily imply differentiability.

## 2. Derivative rules

Symbolic differentiation applies algebraic rules to mathematical expressions rather than estimating derivatives from sampled values.

### 2.1 Constant rule

For a constant \(c\):

\[
\boxed{
\frac{d}{dx}(c)=0
}
\]

Example:

\[
\frac{d}{dx}(7)=0
\]

### 2.2 Power rule

For a constant exponent \(n\):

\[
\boxed{
\frac{d}{dx}(x^n)=nx^{n-1}
}
\]

Example:

\[
\frac{d}{dx}(x^3)=3x^2
\]

### 2.3 Sum rule

For differentiable functions \(f\) and \(g\):

\[
\boxed{
\frac{d}{dx}[f(x)+g(x)]
=
f'(x)+g'(x)
}
\]

Example:

\[
\frac{d}{dx}(x^2+x^3)
=
2x+3x^2
\]

### 2.4 Product rule

For two differentiable functions:

\[
\boxed{
(fg)'=f'g+fg'
}
\]

Example:

\[
y=x^2x^3
\]

Applying the product rule:

\[
y'=2x(x^3)+x^2(3x^2)
\]

\[
y'=5x^4
\]

The product rule is implemented through recursive expression differentiation.

### 2.5 Chain rule

The chain rule differentiates composite functions.

If:

\[
y=f(g(x))
\]

then:

\[
\boxed{
\frac{dy}{dx}=f'(g(x))g'(x)
}
\]

Example:

\[
y=\sin(x^2)
\]

Therefore:

\[
y'=2x\cos(x^2)
\]

The symbolic implementations represent the outer and inner expressions separately.

### 2.6 Trigonometric rules

For sine:

\[
\frac{d}{dx}\sin(x)=\cos(x)
\]

For cosine:

\[
\frac{d}{dx}\cos(x)=-\sin(x)
\]

### 2.7 Natural logarithm rule

For positive \(x\):

\[
\boxed{
\frac{d}{dx}\ln(x)=\frac{1}{x}
}
\]

The chain rule gives the more general expression:

\[
\frac{d}{dx}\ln(g(x))
=
\frac{g'(x)}{g(x)}
\]

The symbolic expression engines implement these rules using recursive expression trees.

## 3. Python implementation

### Architecture

The Python implementation separates mathematical functions, numerical algorithms, and symbolic expressions.

| Component | Responsibility |
|---|---|
| `Function` | Validates and evaluates real-valued functions. |
| `NumericalCalculus` | Calculates numerical limits, derivatives, and continuity. |
| `Expr` | Defines the symbolic expression interface. |
| `Constant` | Represents constant expressions. |
| `Variable` | Represents the independent variable. |
| `Add` | Implements the sum rule. |
| `Multiply` | Implements the product rule. |
| `Power` | Implements the power rule and chain rule. |
| `Sin` | Implements sine differentiation. |
| `Cos` | Implements cosine differentiation. |
| `Log` | Implements natural logarithm differentiation. |

### Numerical processing

The `NumericalCalculus` class performs:

- Central difference differentiation.
- Richardson extrapolation.
- Left-hand limit estimation.
- Right-hand limit estimation.
- Two-sided limit comparison.
- Continuity classification.
- One-sided derivative estimation.

The numerical functions use configurable tolerances and iteration limits.

### Symbolic processing

Symbolic expressions form a tree.

For example:

\[
x^2+x^3
\]

is represented by an addition node containing two power nodes.

Differentiation recursively processes the expression tree.

The result is another expression tree that can be evaluated at any valid input.

The implementation also includes unit tests for the power, product, chain, and logarithm rules.

## 4. JavaScript implementation

### Event-driven evaluation

The JavaScript implementation uses Node.js event-driven programming.

`CalculusEngine` extends `EventEmitter`.

Every completed calculation produces a `calculation` event containing:

- Operation name.
- Calculated result.
- Timestamp.

The application listens for these events and maintains a `Map` of calculation results.

This separates computation from result collection.

### Asynchronous processing

The `derivativeAsync` method provides an asynchronous interface.

It returns a Promise and allows other asynchronous tasks to execute between scheduling and calculation.

This design supports integration into larger event-driven applications.

The mathematical calculation itself remains synchronous.

### Symbolic expressions

The JavaScript expression hierarchy uses classes:

- `NumberExpression`
- `VariableExpression`
- `Addition`
- `Multiplication`
- `IntegerPower`
- `Sine`
- `Cosine`
- `NaturalLog`

Each class owns its evaluation and differentiation behavior.

The application uses `Map` for named examples and `Object.freeze` for immutable constant expression instances and event records.

### Failure handling

The implementation distinguishes:

- Invalid numerical input.
- Mathematical domain errors.
- Non-finite results.
- Invalid expression operands.
- Invalid numerical configuration.

Assertions verify the mathematical rules and numerical derivative calculations.

## 5. C++17 implementation

### Polynomial representation

The C++ implementation provides a dedicated polynomial algebra engine.

Polynomial coefficients are stored in a `vector<double>` in ascending order.

For example:

\[
3x^2+2x+1
\]

is represented as:

\[
[1,2,3]
\]

This representation makes polynomial differentiation straightforward.

For:

\[
P(x)=a_0+a_1x+a_2x^2+\cdots+a_nx^n
\]

the derivative is:

\[
P'(x)=
a_1+2a_2x+\cdots+na_nx^{n-1}
\]

### Horner's method

Polynomial evaluation uses Horner's method.

Instead of independently calculating every power of \(x\), the polynomial is evaluated through nested multiplication.

For example:

\[
a_0+a_1x+a_2x^2
\]

becomes:

\[
a_0+x(a_1+a_2x)
\]

The time complexity is:

\[
O(n)
\]

where \(n\) is the polynomial degree.

### Polynomial operations

The implementation includes:

- Polynomial evaluation.
- Polynomial differentiation.
- Polynomial addition.
- Polynomial multiplication.
- Coefficient normalization.
- Numerical derivative estimation.
- Limit estimation.
- Continuity classification.

Polynomial addition takes linear time in the number of coefficients.

Naive polynomial multiplication takes:

\[
O(nm)
\]

for polynomials of degrees \(n\) and \(m\).

### Numerical safety

The implementation validates:

- Polynomial coefficients.
- Numerical inputs.
- Step sizes.
- Engine configuration.
- Intermediate numerical results.

Domain exceptions and validation exceptions are handled separately.

## 6. Java 17 implementation

### Enterprise-oriented domain model

The Java implementation uses records, interfaces, enums, and immutable collections to represent mathematical objects.

The `Expression` interface defines two essential operations:

- `evaluate(x)`
- `derivative()`

Individual expression records implement these operations.

This creates a consistent contract across mathematical expression types.

### Immutable expressions

Java records provide compact immutable representations.

Examples include:

- `Constant`
- `Variable`
- `Sum`
- `Product`
- `Power`
- `Sine`
- `Cosine`
- `NaturalLog`

The expression model is independent of the numerical calculus service.

This separation allows symbolic differentiation and numerical evaluation to be tested independently.

### Calculus service

`CalculusService` manages:

- Numerical derivatives.
- Richardson extrapolation.
- Limit estimation.
- Continuity classification.
- One-sided derivative calculations.

The service receives a mathematical function as a `DoubleUnaryOperator`.

This allows different functions to be evaluated without modifying the service.

### Polynomial operations

The `Polynomial` record stores immutable coefficients.

It implements:

- Horner evaluation.
- Symbolic differentiation.
- Polynomial addition.
- Polynomial multiplication.

The coefficient list is copied into an unmodifiable representation during construction.

This prevents accidental modification of polynomial state.

### Error handling

Custom exceptions distinguish domain errors from validation errors.

The service rejects invalid numerical configurations and non-finite values.

The implementation includes validation tests for symbolic rules, continuity, and numerical derivatives.

## 7. PostgreSQL implementation

### Relational model

The SQL implementation stores mathematical functions and their numerical experiments.

The principal entities are:

| Table | Purpose |
|---|---|
| `mathematical_functions` | Stores named polynomial functions and coefficients. |
| `calculus_experiments` | Stores numerical and symbolic calculation results. |

The relationship is:

`mathematical_functions`

↓

`calculus_experiments`

One mathematical function can have multiple experiments.

Foreign keys prevent experiments from referencing nonexistent functions.

Check constraints enforce valid numerical configurations.

### Polynomial storage

The database stores polynomial coefficients using PostgreSQL `DOUBLE PRECISION[]`.

For example:

| Function | Coefficients |
|---|---|
| \(x^2\) | `[0, 0, 1]` |
| \(x^3\) | `[0, 0, 0, 1]` |
| \(x^2+x^3\) | `[0, 0, 1, 1]` |
| \(7\) | `[7]` |

The coefficient array supports polynomial evaluation and symbolic differentiation.

### Database functions

| Function | Operation |
|---|---|
| `evaluate_polynomial` | Evaluates a polynomial using Horner's method. |
| `differentiate_polynomial` | Calculates exact polynomial derivative coefficients. |
| `numerical_derivative` | Calculates a numerical derivative with Richardson extrapolation. |
| `estimate_limit` | Estimates left-hand and right-hand limits. |
| `check_continuity` | Compares the function value with its estimated limit. |

### Stored procedure

`process_experiment` provides a centralized processing interface.

It supports:

- Function evaluation.
- Limit estimation.
- Derivative calculation.
- Continuity classification.

Each processed experiment is recorded in `calculus_experiments`.

### Integrity and performance

The database includes:

- Primary keys.
- Foreign keys.
- Unique function names.
- Numerical check constraints.
- A validation trigger.
- An experiment reporting view.
- Indexes on function identifiers, experiment types, and continuity classifications.

The function identifier and creation timestamp index supports retrieval of recent experiments for a particular function.

The experiment type index supports classification-based reporting.

The continuity index is partial because it excludes records without a continuity classification.

### Transactions

The SQL script uses a transaction to group schema creation, sample data, and experiment processing.

A savepoint demonstrates how an individual database operation can be rolled back without discarding earlier transactional work.

## 8. Relationship between continuity and differentiability

Continuity and differentiability are related but distinct mathematical properties.

The fundamental implication is:

\[
\boxed{
\text{Differentiability}
\Rightarrow
\text{Continuity}
}
\]

The reverse implication is not generally valid.

Consider:

\[
f(x)=|x|
\]

At zero:

\[
\lim_{x\rightarrow 0}|x|=0
\]

and:

\[
f(0)=0
\]

Therefore, the function is continuous.

Its left and right derivatives are:

\[
f'_-(0)=-1
\]

\[
f'_+(0)=1
\]

Since they are unequal, the derivative does not exist at zero.

This example is important because it demonstrates why continuity alone cannot establish differentiability.

## 9. Numerical methods versus symbolic methods

The implementations use two different approaches.

| Characteristic | Numerical differentiation | Symbolic differentiation |
|---|---|---|
| Input | Evaluatable function | Mathematical expression |
| Output | Approximate derivative value | Derivative expression |
| Precision | Affected by floating-point errors | Algebraically exact for supported rules |
| Function support | Broad, if evaluatable | Limited to implemented expression types |
| Main limitation | Step-size selection | Expression growth and supported syntax |
| Typical application | Numerical analysis | Algebraic manipulation |

For example, a numerical method estimates the derivative of \(x^2\) at \(x=3\).

A symbolic method produces the expression \(2x\), which can subsequently be evaluated at different points.

Neither approach eliminates the need to validate the function's mathematical domain.

## 10. Edge cases and limitations

| Case | Expected behavior |
|---|---|
| Constant function | Derivative equals zero. |
| Linear function | Derivative equals its slope. |
| Quadratic function | Derivative follows the power rule. |
| Function undefined at a point | Continuity classification is undefined. |
| Removable discontinuity | Limit may exist while function continuity fails. |
| Jump discontinuity | Two-sided limit does not exist. |
| Absolute value at zero | Continuous but not differentiable. |
| Invalid logarithm input | Domain error. |
| Zero or negative numerical step | Validation error. |
| Extremely large input | Non-finite numerical result is rejected. |
| Insufficient limit samples | Limit is not established. |

The numerical limit implementations use sampled convergence rather than a formal epsilon-delta proof.

The symbolic expression implementations support selected operations rather than a complete computer algebra system.

The PostgreSQL implementation represents polynomial functions. It does not implement arbitrary symbolic expressions or general transcendental functions.

Floating-point coefficients can introduce rounding errors even when polynomial differentiation is algebraically exact.

## 11. Execution requirements

| Implementation | Requirement |
|---|---|
| Python | Python 3.10 or later; standard library |
| JavaScript | Node.js 18 or later; standard library |
| C++17 | C++17-compatible compiler |
| Java | Java 17 or later |
| PostgreSQL | PostgreSQL 14 or later |

No third-party dependencies are required.

The Python implementation includes `unittest` validation.

The JavaScript implementation uses Node.js assertions.

The C++17 and Java implementations include executable validation tests.

The SQL implementation contains sample data, stored functions, a stored procedure, integrity enforcement, reporting queries, and transaction handling.

## 12. Practical applications

Calculus foundations provide mathematical tools for understanding changing quantities.

| Field | Application | Calculus concept |
|---|---|---|
| Physics | Velocity and acceleration | Derivatives |
| Engineering | Rate of change in system measurements | Derivatives |
| Economics | Marginal cost and marginal revenue | Derivatives |
| Finance | Sensitivity of a model to an input | Derivatives |
| Machine learning | Gradient-based optimization | Derivatives |
| Computer graphics | Curve tangents and smooth transitions | Derivatives |
| Numerical analysis | Approximation near singularities | Limits |
| Scientific computing | Smoothness of mathematical models | Continuity |

The five implementations establish a common computational foundation for evaluating functions, studying limiting behavior, testing continuity, and calculating derivatives through numerical and symbolic methods.
