# Eigenvalues and Eigenvectors: Characteristic Equations and Eigenspaces

## 1. Mathematical foundation

Eigenvalues and eigenvectors describe the behavior of a square matrix under linear transformation.

Let \(A\) be an \(n \times n\) square matrix. A nonzero vector \(v\) is an eigenvector of \(A\) if:

\[
Av=\lambda v
\]

Here:

- \(A\) is the square matrix.
- \(v\) is a nonzero eigenvector.
- \(\lambda\) is the corresponding eigenvalue.

The equation states that multiplying an eigenvector by a matrix changes its magnitude or direction through scalar multiplication, without changing its underlying direction.

Rearranging:

\[
Av-\lambda v=0
\]

\[
(A-\lambda I)v=0
\]

where \(I\) is the identity matrix.

For a nonzero solution to exist, the matrix \(A-\lambda I\) must be singular.

Therefore:

\[
\boxed{\det(A-\lambda I)=0}
\]

This is the characteristic equation.

The eigenvalues are the roots of the characteristic equation. Each eigenvector is a nonzero solution of the corresponding homogeneous system.

## 2. Characteristic polynomial and characteristic equation

The characteristic polynomial is obtained from:

\[
p(\lambda)=\det(\lambda I-A)
\]

For an \(n \times n\) matrix, it is a polynomial of degree \(n\):

\[
p(\lambda)=
\lambda^n+c_1\lambda^{n-1}
+\cdots+c_{n-1}\lambda+c_n
\]

The characteristic equation is:

\[
p(\lambda)=0
\]

The characteristic polynomial contains information about the eigenvalues, including their algebraic multiplicities.

### Worked example

Consider:

\[
A=
\begin{bmatrix}
4&1\\
1&3
\end{bmatrix}
\]

Construct the matrix \(\lambda I-A\):

\[
\lambda I-A=
\begin{bmatrix}
\lambda-4&-1\\
-1&\lambda-3
\end{bmatrix}
\]

Calculate its determinant:

\[
p(\lambda)=
(\lambda-4)(\lambda-3)-1
\]

Expanding:

\[
p(\lambda)=\lambda^2-7\lambda+11
\]

The characteristic equation becomes:

\[
\boxed{\lambda^2-7\lambda+11=0}
\]

Using the quadratic formula:

\[
\lambda=
\frac{7\pm\sqrt{49-44}}{2}
\]

Therefore:

\[
\lambda_1=\frac{7+\sqrt5}{2}
\]

\[
\lambda_2=\frac{7-\sqrt5}{2}
\]

Numerically:

| Eigenvalue | Approximate value |
|---|---:|
| \(\lambda_1\) | 4.618034 |
| \(\lambda_2\) | 2.381966 |

Two important relationships follow:

\[
\lambda_1+\lambda_2=\operatorname{trace}(A)=7
\]

\[
\lambda_1\lambda_2=\det(A)=11
\]

These relationships are useful for validating computed eigenvalues.

## 3. Eigenvectors

An eigenvector is calculated separately for each eigenvalue.

For an eigenvalue \(\lambda\), solve:

\[
(A-\lambda I)v=0
\]

Using the first eigenvalue:

\[
\lambda_1=\frac{7+\sqrt5}{2}
\]

The homogeneous system is:

\[
\begin{bmatrix}
4-\lambda_1&1\\
1&3-\lambda_1
\end{bmatrix}
\begin{bmatrix}
x\\y
\end{bmatrix}
=
\begin{bmatrix}
0\\0
\end{bmatrix}
\]

The first equation gives:

\[
(4-\lambda_1)x+y=0
\]

Therefore:

\[
y=(\lambda_1-4)x
\]

Choosing a nonzero value for \(x\) produces an eigenvector.

An eigenvector can be multiplied by any nonzero scalar without losing its eigenvector property.

For numerical applications, normalized eigenvectors are often preferred:

\[
\|v\|_2=1
\]

Normalization produces a vector of unit length.

For symmetric real matrices, eigenvectors associated with distinct eigenvalues are orthogonal.

## 4. Eigenspaces

An eigenspace is the set of all eigenvectors corresponding to an eigenvalue, together with the zero vector.

For eigenvalue \(\lambda\):

\[
E_\lambda=\ker(A-\lambda I)
\]

Equivalently:

\[
E_\lambda=
\{v\in\mathbb R^n:(A-\lambda I)v=0\}
\]

An eigenspace is a vector subspace.

Its basis consists of linearly independent eigenvectors associated with the same eigenvalue.

Its dimension is called the geometric multiplicity.

### Example: repeated eigenvalues

Consider:

\[
A=
\begin{bmatrix}
5&0&0\\
0&5&0\\
0&0&2
\end{bmatrix}
\]

The characteristic polynomial is:

\[
p(\lambda)=(\lambda-5)^2(\lambda-2)
\]

The eigenvalues are:

- \(\lambda=5\), algebraic multiplicity 2.
- \(\lambda=2\), algebraic multiplicity 1.

For \(\lambda=5\):

\[
A-5I=
\begin{bmatrix}
0&0&0\\
0&0&0\\
0&0&-3
\end{bmatrix}
\]

The homogeneous equations imply:

\[
z=0
\]

The eigenspace is:

\[
E_5=
\left\{
\begin{bmatrix}
x\\y\\0
\end{bmatrix}
:x,y\in\mathbb R
\right\}
\]

A basis is:

\[
\left\{
\begin{bmatrix}1\\0\\0\end{bmatrix},
\begin{bmatrix}0\\1\\0\end{bmatrix}
\right\}
\]

Its geometric multiplicity is 2.

For \(\lambda=2\), the eigenspace is:

\[
E_2=
\operatorname{span}
\left\{
\begin{bmatrix}0\\0\\1\end{bmatrix}
\right\}
\]

Its geometric multiplicity is 1.

## 5. Algebraic and geometric multiplicity

Two different multiplicity concepts are important.

**Algebraic multiplicity**

The number of times an eigenvalue appears as a root of the characteristic polynomial.

**Geometric multiplicity**

The dimension of the corresponding eigenspace.

The relationship is:

\[
1\leq GM(\lambda)\leq AM(\lambda)
\]

where:

- \(GM\) represents geometric multiplicity.
- \(AM\) represents algebraic multiplicity.

A matrix is diagonalizable when it has enough linearly independent eigenvectors to form a basis of the underlying vector space.

For an \(n \times n\) matrix, this requires \(n\) linearly independent eigenvectors.

If every eigenvalue has equal algebraic and geometric multiplicities, the matrix is diagonalizable.

A real symmetric matrix is always orthogonally diagonalizable.

This property is particularly useful in scientific computing and numerical optimization.

## 6. Numerical algorithms implemented

The five source files implement complementary approaches to spectral computation.

### 6.1 Faddeev-LeVerrier algorithm

The characteristic polynomial is calculated without repeatedly expanding determinants.

For a matrix \(A\), initialize:

\[
B_0=I
\]

For \(k=1,\ldots,n\):

\[
c_k=-\frac{1}{k}\operatorname{tr}(AB_{k-1})
\]

Then:

\[
B_k=AB_{k-1}+c_kI
\]

The resulting coefficients define:

\[
p(\lambda)=
\lambda^n+c_1\lambda^{n-1}+\cdots+c_n
\]

The Python, JavaScript, C++17, and Java implementations use this method.

Its advantage is that it avoids symbolic determinant expansion.

Its disadvantage is numerical sensitivity for larger or poorly conditioned matrices. Floating-point round-off can accumulate during repeated matrix multiplication.

It is most appropriate in these implementations for small and moderate educational examples.

### 6.2 Jacobi eigenvalue algorithm

The Jacobi method is used to calculate the eigenvalues and eigenvectors of real symmetric matrices.

It repeatedly applies plane rotations to reduce off-diagonal entries.

For a selected pair of indices \(p,q\), a rotation matrix is constructed using:

\[
\tau=\frac{a_{qq}-a_{pp}}{2a_{pq}}
\]

\[
t=
\frac{\operatorname{sign}(\tau)}
{|\tau|+\sqrt{1+\tau^2}}
\]

\[
c=\frac{1}{\sqrt{1+t^2}}
\]

\[
s=tc
\]

The matrix is transformed using:

\[
A'=J^TAJ
\]

The eigenvector matrix is updated using:

\[
V'=VJ
\]

After convergence:

\[
A'\approx
\begin{bmatrix}
\lambda_1&0&\cdots&0\\
0&\lambda_2&\cdots&0\\
\vdots&\vdots&\ddots&\vdots\\
0&0&\cdots&\lambda_n
\end{bmatrix}
\]

The columns of \(V\) are the corresponding eigenvectors.

The algorithm preserves symmetry and orthogonality under exact arithmetic.

Its convergence is controlled by a numerical tolerance and iteration limit.

### 6.3 Gaussian elimination and nullspace computation

Eigenspaces require solving:

\[
(A-\lambda I)v=0
\]

The implementations use row reduction to calculate the reduced row echelon form.

The procedure identifies:

- Pivot columns.
- Free variables.
- Independent basis vectors.
- Nullspace dimension.

The number of free variables equals the geometric multiplicity.

The implementation also normalizes basis vectors to simplify their numerical interpretation.

### 6.4 Power iteration

The JavaScript implementation provides an additional algorithm for estimating the dominant eigenpair.

Starting with a nonzero vector:

\[
v_{k+1}=\frac{Av_k}{\|Av_k\|}
\]

The dominant eigenvalue is estimated using the Rayleigh quotient:

\[
\lambda\approx
\frac{v^TAv}{v^Tv}
\]

Power iteration is efficient for estimating a dominant eigenvalue when the required convergence conditions hold.

It does not calculate the complete spectrum.

It may also fail when the initial vector has no component in the dominant eigendirection or when the spectral structure prevents convergence.

## 7. Architecture of the five implementations

| Implementation | Primary engineering perspective |
|---|---|
| Python | Mathematical modeling, validation, numerical analysis and testing |
| JavaScript | Event-driven computation, asynchronous jobs and dominant eigenpair estimation |
| C++17 | Matrix domain modeling, numerical algorithms and efficient STL-based computation |
| Java 17 | Enterprise-oriented services, immutable records and configurable numerical policies |
| PostgreSQL | Relational persistence, integrity constraints, result validation and reporting |

### Python

The Python implementation provides the main numerical workflow.

Important components:

- `validate_matrix()` checks matrix dimensions and finite entries.
- `determinant()` calculates determinants using Gaussian elimination.
- `characteristic_polynomial()` calculates polynomial coefficients.
- `jacobi_eigendecomposition()` calculates the complete symmetric spectrum.
- `nullspace()` calculates independent basis vectors.
- `eigenspace()` calculates the eigenspace for a selected eigenvalue.
- `analyze()` coordinates the numerical workflow.

The `EigenPair` dataclass stores an eigenvalue, normalized eigenvector, residual and algebraic multiplicity.

The `SpectralResult` dataclass stores the complete analysis result.

Assertions verify numerical relationships and reject invalid input.

### JavaScript

The JavaScript implementation treats spectral computation as an asynchronous service.

`SpectralAnalyzer` extends Node.js `EventEmitter`.

It publishes three events:

| Event | Purpose |
|---|---|
| `analysis.started` | Indicates that an analysis has started |
| `analysis.completed` | Publishes a successful result |
| `analysis.failed` | Reports a computation failure |

Each job has an identifier and lifecycle status.

`Promise.all()` allows independent matrices to be submitted concurrently.

The `PowerIteration` class provides a separate approach to estimating the dominant eigenpair.

This design separates numerical computation from job lifecycle management.

### C++17

The C++ implementation uses explicit domain modeling.

`SquareMatrix` validates matrix dimensions and stores the matrix.

`SpectralEngine` coordinates characteristic polynomial calculation, Jacobi decomposition and residual verification.

The `EigenPair` and `EigenResult` structures hold the computed information.

The implementation uses STL vectors and algorithms for matrix storage, sorting, pivot selection and vector operations.

Exceptions distinguish invalid matrix input from numerical convergence failures.

### Java 17

The Java implementation uses service-oriented organization.

Its major components are:

- `Matrix`: immutable matrix representation.
- `NumericalPolicy`: tolerance and iteration configuration.
- `CharacteristicPolynomialService`: polynomial calculation.
- `JacobiSolver`: eigenvalue decomposition.
- `EigenspaceService`: nullspace and basis calculation.
- `SpectralAnalysisService`: orchestration and result publication.

Java records represent eigenpairs, eigenspaces, decomposition results and complete analysis results.

The service validates the matrix before computation and returns an immutable result.

### PostgreSQL

The database separates matrix inputs from computed spectral results.

The principal entities are:

| Table | Responsibility |
|---|---|
| `matrices` | Matrix metadata and dimensions |
| `matrix_entries` | Individual matrix elements |
| `spectral_analyses` | Analysis lifecycle and configuration |
| `characteristic_coefficients` | Characteristic polynomial coefficients |
| `eigenvalues` | Eigenvalue and multiplicity records |
| `eigenvector_components` | Ordered eigenvector components |
| `eigenspace_basis` | Basis vectors for eigenspaces |
| `eigenpair_verification` | Numerical verification results |

The database does not independently implement the Jacobi numerical solver. It stores and validates results produced by the mathematical application.

This division keeps numerical computation separate from persistent data management.

## 8. Database workflow

The PostgreSQL workflow follows these stages:

**Matrix registration**

A matrix is registered with its name, dimension, classification and purpose.

**Entry registration**

Every element is inserted using its row and column indices.

A primary key prevents duplicate coordinates.

A trigger rejects entries outside the registered matrix dimensions.

**Matrix validation**

The completeness function checks whether the matrix contains exactly:

\[
n^2
\]

entries.

The symmetry function compares corresponding entries:

\[
a_{ij}=a_{ji}
\]

**Analysis initialization**

An analysis is registered with an algorithm, numerical tolerance and maximum iteration count.

The `start_spectral_analysis` procedure validates the matrix before changing its status to `RUNNING`.

**Result persistence**

The application stores characteristic coefficients, eigenvalues, eigenvectors and eigenspace basis components.

**Verification**

Residual norms and vector norms are stored independently.

**Completion**

The `complete_spectral_analysis` procedure checks coefficient counts, multiplicities, vector dimensions, eigenspace basis counts and verification status.

The analysis is marked `COMPLETED` only when these conditions are satisfied.

The database uses transactions to ensure that a failed result-publication operation does not leave a partially committed transaction.

## 9. Numerical accuracy and verification

A calculated eigenpair should satisfy:

\[
Av\approx\lambda v
\]

The residual vector is:

\[
r=Av-\lambda v
\]

The residual norm is:

\[
\boxed{\|Av-\lambda v\|_2}
\]

A small residual indicates that the computed eigenpair approximately satisfies the eigenvalue equation.

A normalized eigenvector should also satisfy:

\[
\|v\|_2\approx1
\]

For a real symmetric matrix, distinct eigenvectors should be orthogonal:

\[
v_i^Tv_j\approx0
\]

The characteristic polynomial provides further verification.

For an \(n\times n\) matrix:

\[
\sum_{i=1}^{n}\lambda_i=\operatorname{tr}(A)
\]

and:

\[
\prod_{i=1}^{n}\lambda_i=\det(A)
\]

These relationships provide independent checks of the numerical results.

The implementations use floating-point tolerances rather than exact equality.

This is necessary because numerical algorithms operate with finite precision.

## 10. Complexity and performance

Let \(n\) denote the matrix dimension.

| Operation | Approximate complexity |
|---|---|
| Matrix validation | \(O(n^2)\) |
| Matrix-vector multiplication | \(O(n^2)\) |
| Matrix multiplication | \(O(n^3)\) |
| Gaussian elimination | \(O(n^3)\) |
| Determinant calculation | \(O(n^3)\) |
| Characteristic polynomial calculation | \(O(n^4)\) |
| Nullspace calculation | \(O(n^3)\) |
| One Jacobi rotation | \(O(n)\) |
| Full Jacobi decomposition | Depends on the number of rotations; commonly \(O(n^3)\) for convergence to a fixed relative accuracy |

The Faddeev-LeVerrier algorithm performs \(n\) matrix multiplications. Its straightforward implementation therefore requires approximately \(O(n^4)\) operations.

The Jacobi algorithm repeatedly selects the largest off-diagonal element. The selection operation itself costs \(O(n^2)\) per rotation, so this implementation has an additional selection cost compared with implementations using more efficient pivot-selection strategies.

Dense matrix storage requires:

\[
O(n^2)
\]

memory.

For larger scientific matrices, sparse representations and specialized numerical eigensolvers are generally more appropriate.

## 11. Numerical and operational limitations

The implementations deliberately restrict the complete eigendecomposition to real symmetric matrices.

This restriction provides important mathematical guarantees:

- All eigenvalues are real.
- Eigenvectors associated with distinct eigenvalues are orthogonal.
- An orthonormal eigenvector basis exists.
- The matrix is orthogonally diagonalizable.

A general non-symmetric matrix can have complex eigenvalues and may not be diagonalizable.

The current Jacobi implementations do not support that general case.

Additional limitations include:

- Floating-point cancellation in characteristic polynomial calculations.
- Sensitivity of eigenspaces when eigenvalues are close.
- Accumulated rounding errors in repeated matrix operations.
- Dependence of convergence on tolerance and iteration limits.
- Potential numerical misclassification of repeated eigenvalues.
- Scaling difficulties for matrices with very different entry magnitudes.

For high-dimensional production workloads, specialized numerical libraries should be used instead of treating these educational implementations as substitutes for optimized scientific computing systems.

The PostgreSQL example also stores illustrative numerical results rather than claiming to calculate eigenvalues internally.

## 12. Practical applications

Eigenvalues and eigenvectors are used in several technical fields.

| Application | Mathematical role |
|---|---|
| Principal Component Analysis | Eigenvectors of covariance matrices define principal directions |
| Quantum mechanics | Eigenvalues represent possible measurement outcomes of suitable operators |
| Structural engineering | Eigenvalues and eigenvectors describe natural frequencies and vibration modes |
| Network analysis | Eigenvectors characterize important structural properties of graphs |
| Control systems | Eigenvalues determine the stability of linear dynamical systems |
| Differential equations | Eigenvalue decomposition can simplify systems of linear equations |
| Image processing | Eigenvectors support dimensionality reduction and feature extraction |
| Data science | Spectral methods identify directions and structures in high-dimensional data |

For example, in Principal Component Analysis, the covariance matrix is symmetric.

Its eigenvectors identify orthogonal directions of variation, while the corresponding eigenvalues quantify the variance associated with those directions.

In structural engineering, eigenvectors describe vibration modes, while eigenvalues are related to squared natural angular frequencies in an appropriate generalized eigenvalue formulation.

## 13. Execution requirements

| File | Runtime |
|---|---|
| Python | Python 3.10 or later |
| JavaScript | Node.js 18 or later |
| C++17 | Compiler supporting the C++17 standard |
| Java | Java 17 |
| PostgreSQL | PostgreSQL 18 |

No third-party packages are required by the Python, JavaScript, C++17 or Java implementations.

The database script uses native PostgreSQL features.

### Python

Run the complete Python script directly with Python 3.

### JavaScript

Run the JavaScript file using Node.js.

### C++17

Compile using a C++17-compatible compiler with optimization enabled when appropriate.

### Java 17

Compile the source file using Java 17 and run the `EigenAnalysis` class.

### PostgreSQL

Execute the SQL script against a PostgreSQL database with permission to create schemas, tables, functions, procedures, triggers and views.

## 14. Validation scenarios

The implementations include the following scenarios:

| Scenario | Expected behavior |
|---|---|
| Two-dimensional symmetric matrix | Calculate two eigenvalues and eigenvectors |
| Three-dimensional symmetric matrix | Calculate three eigenpairs |
| Repeated eigenvalues | Identify algebraic and geometric multiplicities |
| Identity matrix | Identify a full-dimensional eigenspace |
| Invalid matrix dimensions | Reject the input |
| Non-finite matrix entries | Reject the input |
| Non-symmetric matrix | Reject it in the symmetric Jacobi workflow |
| Zero vector normalization | Report a numerical error |
| Excessive convergence iterations | Report a convergence failure |
| Incorrect eigenpair residual | Fail numerical verification |
| Incomplete database matrix | Prevent analysis initialization |
| Invalid database coordinates | Reject the entry |
| Inconsistent eigenspace dimensions | Prevent analysis completion |

These scenarios distinguish mathematical correctness from input validation, numerical convergence and persistent data integrity.
