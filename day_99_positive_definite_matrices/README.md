
# Positive Definite Matrices, Quadratic Forms and Covariance Matrices

## Mathematical foundations

A real square matrix \(A\) is symmetric when

\[
A=A^T
\]

A symmetric matrix is positive definite if

\[
x^TAx>0
\]

for every nonzero real vector \(x\).

It is positive semidefinite if

\[
x^TAx\geq 0
\]

for every real vector \(x\), including the zero vector.

The distinction concerns whether zero quadratic-form values are possible for nonzero vectors.

A positive definite matrix has strictly positive curvature in every direction. A positive semidefinite matrix can have directions with zero curvature.

## Quadratic forms

A quadratic form maps a vector to a scalar:

\[
q(x)=x^TAx
\]

For a two-dimensional symmetric matrix,

\[
A=
\begin{bmatrix}
a&b\\
b&c
\end{bmatrix}
\]

and

\[
x=
\begin{bmatrix}
x_1\\x_2
\end{bmatrix}
\]

the quadratic form is

\[
q(x)=ax_1^2+2bx_1x_2+cx_2^2
\]

The matrix determines the curvature and interaction between vector components.

For positive definite matrices, every nonzero vector produces a positive scalar. This property is important in optimization, least-squares estimation, statistical modeling and numerical analysis.

For symmetric matrices, positive definiteness can be characterized by positive eigenvalues or positive leading principal minors.

For a two-dimensional matrix, the leading principal minor conditions are

\[
a>0
\]

and

\[
ac-b^2>0
\]

## Eigenvalues and definiteness

A matrix eigenvalue satisfies

\[
Av=\lambda v
\]

For real symmetric matrices, eigenvalues are real.

| Classification | Eigenvalue condition |
|---|---|
| Positive definite | All eigenvalues are strictly positive |
| Positive semidefinite | All eigenvalues are nonnegative |
| Negative definite | All eigenvalues are strictly negative |
| Negative semidefinite | All eigenvalues are nonpositive |
| Indefinite | At least one positive and one negative eigenvalue |

The eigenvalue decomposition of a real symmetric matrix is

\[
A=Q\Lambda Q^T
\]

where \(Q\) is an orthogonal matrix and \(\Lambda\) is diagonal.

Consequently,

\[
x^TAx=(Q^Tx)^T\Lambda(Q^Tx)
\]

This expression explains why the signs of eigenvalues determine the definiteness of a symmetric matrix.

## Positive semidefinite matrices

A positive semidefinite matrix may be singular.

For example,

\[
A=
\begin{bmatrix}
1&1\\
1&1
\end{bmatrix}
\]

has eigenvalues \(2\) and \(0\).

Its quadratic form is

\[
q(x)=(x_1+x_2)^2
\]

This expression cannot be negative, but it can equal zero for nonzero vectors such as

\[
x=
\begin{bmatrix}
1\\-1
\end{bmatrix}
\]

Positive semidefinite matrices therefore include cases that positive definite matrices exclude.

## Cholesky decomposition

For a real symmetric positive definite matrix, there exists a unique lower triangular matrix \(L\) with positive diagonal entries such that

\[
A=LL^T
\]

For example,

\[
A=
\begin{bmatrix}
4&1\\
1&3
\end{bmatrix}
\]

has the decomposition

\[
L=
\begin{bmatrix}
2&0\\
0.5&\sqrt{2.75}
\end{bmatrix}
\]

Cholesky decomposition requires positive definiteness, not merely positive semidefiniteness.

Its computational cost for a dense matrix is approximately

\[
O(n^3)
\]

It is generally more efficient than a general-purpose eigenvalue decomposition when solving linear systems involving positive definite matrices.

For

\[
Ax=b
\]

the decomposition produces two triangular systems:

\[
Ly=b
\]

\[
L^Tx=y
\]

Forward and backward substitution solve these systems efficiently.

## Covariance matrices

A covariance matrix describes the variances and pairwise covariances of multiple variables.

For a random vector

\[
X=
\begin{bmatrix}
X_1\\X_2\\\vdots\\X_n
\end{bmatrix}
\]

its covariance matrix is

\[
\Sigma=E[(X-\mu)(X-\mu)^T]
\]

where

\[
\mu=E[X]
\]

The diagonal elements represent variances:

\[
\Sigma_{ii}=\operatorname{Var}(X_i)
\]

The off-diagonal elements represent covariance:

\[
\Sigma_{ij}=\operatorname{Cov}(X_i,X_j)
\]

A covariance matrix is always positive semidefinite when its entries are defined using a valid probability distribution and finite second moments.

For any vector \(x\),

\[
x^T\Sigma x
=
\operatorname{Var}(x^TX)
\geq 0
\]

A covariance matrix becomes positive definite when no nonzero linear combination of its variables has zero variance.

### Sample covariance

For \(m\) observations and \(n\) variables, the sample covariance matrix is

\[
S=\frac{1}{m-1}X_c^TX_c
\]

where \(X_c\) is the centered observation matrix.

The denominator \(m-1\) gives the unbiased sample covariance estimator under independent, identically distributed sampling with finite second moments.

The covariance matrix is symmetric and positive semidefinite.

Its rank cannot exceed

\[
\min(n,m-1)
\]

Consequently, when the number of variables exceeds the number of centered observations, the sample covariance matrix must be singular.

Perfect linear relationships between variables can also produce singular covariance matrices.

## Implementation architecture

The five source files demonstrate different engineering approaches to the same mathematical domain.

| File | Implementation perspective | Main mechanisms |
|---|---|---|
| Python | Numerical modeling | Matrix class, dataclasses, validation, eigenvalues, Cholesky and covariance |
| JavaScript | Event-driven numerical analysis | Matrix objects, asynchronous analysis, event notifications and result storage |
| C++17 | Performance-oriented computation | STL containers, matrix operations, Jacobi eigenvalue algorithm and covariance calculation |
| Java 17 | Enterprise-oriented domain model | Immutable records, matrix policies, service layer and validation |
| PostgreSQL | Relational numerical workflow | Matrix registry, element storage, constraints, functions, triggers and analytical queries |

## Python implementation

The Python implementation uses a square dense-matrix representation based on nested lists.

The `Matrix` class provides:

- Matrix validation and symmetry checking.
- Matrix multiplication, addition, scaling and transposition.
- Quadratic-form evaluation.
- Determinant calculation with partial pivoting.
- Cholesky decomposition.
- Linear-system solving.
- Jacobi eigenvalue computation.
- Numerical definiteness classification.

`MatrixAnalysis` stores the results of an analysis in a dataclass.

The `covariance_matrix` function calculates unbiased sample covariance. It validates the observation count, dimensions and numerical values before calculating the covariance entries.

The `generate_positive_definite` function constructs

\[
A=BB^T+I
\]

where \(B\) is a real square matrix and \(I\) is the identity matrix.

For every nonzero vector,

\[
x^TAx=\|B^Tx\|^2+\|x\|^2>0
\]

Therefore, the generated matrix is guaranteed to be positive definite.

Assertions verify the main mathematical properties and expected classifications.

## JavaScript implementation

The JavaScript implementation separates numerical operations from asynchronous analysis management.

`DenseMatrix` contains the numerical representation and operations.

`MatrixAnalysisService` extends Node.js `EventEmitter` and manages analysis requests.

Its event-driven interface supports:

- Successful analysis notifications.
- Failure notifications.
- Asynchronous processing.
- Result storage through a `Map`.
- Retrieval of previously calculated results.

The asynchronous interface uses a Promise and yields to the Node.js event loop before numerical processing.

This is an event-driven execution model, not parallel numerical computation. Large matrix operations still execute synchronously and can block the event loop.

The covariance function calculates the sample covariance matrix without requiring external packages.

## C++17 implementation

The C++ implementation emphasizes explicit data structures and controlled resource ownership.

The `Matrix` class uses `std::vector<std::vector<double>>` to represent dense matrices.

The `Definiteness` enumeration represents the five mathematical classifications.

The implementation includes:

- Input validation.
- Symmetry checking.
- Transposition and multiplication.
- Quadratic-form evaluation.
- Determinant calculation.
- Cholesky decomposition.
- Jacobi eigenvalue iteration.
- Sample covariance calculation.

Exceptions derived from `std::runtime_error` represent invalid mathematical operations and input conditions.

The implementation uses partial pivoting during determinant calculation to reduce numerical instability compared with elimination without pivoting.

The Jacobi algorithm is suitable for educational analysis of relatively small real symmetric matrices.

## Java 17 implementation

The Java implementation introduces a domain-oriented structure.

`SymmetricMatrix` validates and stores matrix data.

`MatrixReport` is an immutable record containing eigenvalues, determinant, trace, classification and Cholesky availability.

`Observation` protects its measurement array by copying input data and returning copies.

The policy interface separates matrix classification from business acceptance rules.

Two policies are implemented:

- `PositiveDefinitePolicy` accepts only strictly positive definite matrices.
- `CovariancePolicy` accepts positive definite and positive semidefinite matrices.

`AnalyticsService` maintains identified matrix reports and rejects duplicate identifiers.

This distinction demonstrates that different numerical applications can impose different acceptance conditions on the same mathematical classification.

## PostgreSQL implementation

The PostgreSQL script creates the `matrix_lab` schema.

Its relational design separates matrix metadata, individual matrix elements, observations and analysis results.

### Database tables

| Table | Purpose |
|---|---|
| `matrix_registry` | Matrix identity, dimension, type and tolerance |
| `matrix_elements` | Individual matrix entries and coordinates |
| `observations` | Multivariate observation values |
| `matrix_analysis` | Persisted analytical results |

Primary keys and foreign keys maintain entity relationships.

Unique constraints prevent duplicate matrix names and duplicate observation-variable combinations.

Check constraints validate dimensions, tolerance values, element coordinates and classification labels.

Indexes support matrix-element retrieval, observation grouping and historical analysis queries.

### Database functions

The SQL implementation includes functions for:

- Matrix-element retrieval.
- Symmetry validation.
- Quadratic-form evaluation.
- Sample covariance calculation.
- Positive definiteness checking through Cholesky decomposition.
- Trace calculation.
- Determinant calculation.
- Persistent matrix-analysis reporting.

The matrix-element trigger prevents coordinates from exceeding the registered matrix dimension.

The covariance function uses a centered-data calculation and denominator \(m-1\).

The determinant function uses Gaussian elimination with partial pivoting.

The positive-definiteness function uses Cholesky decomposition and positive pivots.

The SQL definiteness reporting function is intentionally limited: its non-positive-definite branch uses determinant and trace conditions that classify the supplied two-dimensional positive semidefinite example but do not constitute a general positive semidefinite test for arbitrary dimensions. A production implementation should use a complete symmetric eigenvalue or principal-minor algorithm.

## Numerical stability and validation

Floating-point calculations introduce rounding errors.

An exact comparison with zero is therefore inappropriate for most numerical definiteness tests.

The implementations use a tolerance to distinguish positive, negative and approximately zero values.

The classification threshold is scaled using the magnitude of the eigenvalues:

\[
\epsilon_{\text{effective}}
=
\epsilon\max(1,\max_i|\lambda_i|)
\]

This is a practical numerical convention, not a universal guarantee of correct classification for ill-conditioned matrices.

Important failure conditions include:

- Nonsquare matrices.
- Nonsymmetric matrices.
- Non-finite numerical inputs.
- Incompatible vector dimensions.
- Singular matrices.
- Non-positive Cholesky pivots.
- Insufficient observations.
- Inconsistent observation dimensions.
- Nonconvergent eigenvalue iterations.

A tolerance-based Cholesky test may reject a mathematically positive definite matrix when its smallest eigenvalue is too close to numerical precision.

For high-dimensional or ill-conditioned problems, a tested numerical linear algebra library with stable symmetric eigensolvers, pivoted factorizations and condition-number estimation is preferable.

## Computational complexity

Let \(n\) represent the matrix dimension and \(m\) the number of observations.

| Operation | Time complexity |
|---|---|
| Matrix validation | \(O(n^2)\) |
| Symmetry checking | \(O(n^2)\) |
| Matrix transposition | \(O(n^2)\) |
| Matrix multiplication | \(O(n^3)\) |
| Quadratic-form evaluation | \(O(n^2)\) |
| Gaussian-elimination determinant | \(O(n^3)\) |
| Cholesky decomposition | \(O(n^3)\) |
| Forward and backward substitution | \(O(n^2)\) |
| Sample covariance calculation | \(O(mn^2)\) |
| Jacobi eigenvalue iteration | Up to \(O(kn^2)\), where \(k\) is the number of rotations |

The implemented Jacobi method repeatedly searches for the largest off-diagonal element. Its total cost includes the search performed for every rotation.

The implementations favor clarity and explicit mathematical operations over large-scale numerical performance.

## Practical applications

Positive definite and positive semidefinite matrices appear in several technical areas.

| Application | Role of matrix definiteness |
|---|---|
| Convex optimization | Positive semidefinite Hessians characterize convex quadratic objectives |
| Strict convex optimization | Positive definite Hessians guarantee strict convexity |
| Statistics | Covariance matrices are positive semidefinite |
| Portfolio analysis | Covariance matrices describe relationships between asset returns |
| Machine learning | Kernel matrices are commonly required to be positive semidefinite |
| Gaussian models | Covariance matrices determine the shape and dependence structure of multivariate distributions |
| Numerical optimization | Cholesky decomposition supports efficient positive-definite linear-system solutions |
| Signal processing | Positive semidefinite matrices represent valid second-order correlation structures |

For a quadratic objective,

\[
f(x)=\frac12x^THx+b^Tx+c
\]

a positive semidefinite Hessian \(H\) makes the objective convex.

If \(H\) is positive definite, the objective is strictly convex and has a unique global minimizer.

## Limitations

These implementations are educational dense-matrix implementations rather than replacements for specialized numerical libraries.

The principal limitations are:

- The Jacobi eigenvalue method is intended for small symmetric matrices.
- The numerical tolerance is configurable in the Python and JavaScript implementations but fixed in the C++ and Java examples.
- The C++ and Java implementations use dense storage.
- The JavaScript asynchronous service does not provide worker-thread parallelism.
- The SQL determinant and Cholesky implementations are intended for small matrices.
- The SQL reporting classification is not a general arbitrary-dimensional semidefinite classifier.
- The sample covariance calculation assumes complete observations.
- None of the implementations performs automatic covariance regularization.

A covariance matrix can be regularized by adding a positive multiple of the identity:

\[
\Sigma_{\lambda}=\Sigma+\lambda I
\]

where \(\lambda>0\).

If \(\Sigma\) is positive semidefinite, then \(\Sigma_\lambda\) is positive definite.

This operation changes the covariance model and should be treated as a deliberate statistical or numerical modeling decision rather than a correction that preserves the original covariance exactly.
