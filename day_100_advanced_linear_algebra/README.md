# Advanced Linear Algebra: Spectral Theorem, Orthogonality, Projections and Spectral Decomposition

## 1. Mathematical Scope

This project implements four interconnected concepts in advanced linear algebra:

1. The spectral theorem for real symmetric matrices.
2. Orthogonality and orthonormal bases.
3. Orthogonal projections onto vector subspaces.
4. Spectral decomposition and reconstruction of matrices.

The central objective is to understand how the geometry of vector spaces and the algebraic properties of matrices combine to produce useful numerical representations.

The implementations use real-valued matrices and vectors. The numerical eigendecomposition is based on the Jacobi rotation algorithm.

## 2. Mathematical Foundations

### 2.1 Vector spaces and inner products

A real vector space supports vector addition and scalar multiplication.

For vectors \(x,y \in \mathbb{R}^n\), the standard Euclidean inner product is:

\[
\langle x,y\rangle=x^Ty
=\sum_{i=1}^{n}x_iy_i
\]

The Euclidean norm is:

\[
\|x\|_2=\sqrt{x^Tx}
\]

Two vectors are orthogonal when:

\[
x^Ty=0
\]

A vector is normalized when its norm equals one:

\[
\|x\|_2=1
\]

Orthogonality provides the foundation for constructing independent coordinate directions and decomposing vectors into perpendicular components.

### 2.2 Orthogonal and orthonormal bases

A basis consists of linearly independent vectors that span a vector space.

An orthogonal basis satisfies:

\[
q_i^Tq_j=0,\qquad i\ne j
\]

An orthonormal basis additionally satisfies:

\[
q_i^Tq_i=1
\]

For a square matrix \(Q\) whose columns form an orthonormal basis:

\[
Q^TQ=QQ^T=I
\]

Such a matrix is called an orthogonal matrix.

Orthogonal transformations preserve Euclidean lengths and inner products:

\[
\|Qx\|_2=\|x\|_2
\]

\[
(Qx)^T(Qy)=x^Ty
\]

An important distinction is that orthogonal matrices describe transformations, while orthonormal basis matrices describe coordinate directions. The same matrix representation can serve both purposes.

### 2.3 Gram-Schmidt orthogonalization

The Gram-Schmidt process transforms a linearly independent set into an orthonormal basis spanning the same subspace.

For an independent set \(v_1,\ldots,v_k\), the first orthogonal vector is:

\[
u_1=v_1
\]

Subsequent vectors are calculated using:

\[
u_j=v_j-
\sum_{i=1}^{j-1}
\frac{u_i^Tv_j}{u_i^Tu_i}u_i
\]

Normalization produces:

\[
q_j=\frac{u_j}{\|u_j\|_2}
\]

The Python, JavaScript, C++17 and Java 17 implementations use modified Gram-Schmidt with a second orthogonalization pass.

The second pass reduces accumulated floating-point errors, especially when input vectors are nearly linearly dependent.

Numerically dependent vectors are rejected instead of silently producing an invalid basis.

### 2.4 Orthogonal projections

An orthogonal projection maps a vector onto a subspace while minimizing the Euclidean distance between the original vector and its projection.

Suppose the columns of \(Q\) form an orthonormal basis of a subspace.

The projection of \(x\) is:

\[
\boxed{p=QQ^Tx}
\]

The projection matrix is:

\[
\boxed{P=QQ^T}
\]

A valid orthogonal projection matrix satisfies:

**Symmetry:**

\[
P^T=P
\]

**Idempotence:**

\[
P^2=P
\]

**Orthogonal residual:**

\[
Q^T(x-p)=0
\]

**Distance minimization:**

\[
\|x-p\|_2
\leq
\|x-y\|_2
\]

for every vector \(y\) in the projected subspace.

The residual:

\[
r=x-p
\]

is orthogonal to every direction in the subspace.

The projection is unique, even when a subspace has multiple possible orthonormal bases.

### 2.5 Spectral theorem

The real spectral theorem states that every real symmetric matrix can be diagonalized using an orthogonal matrix.

For:

\[
A=A^T
\]

there exists an orthogonal matrix \(Q\) and a real diagonal matrix \(\Lambda\) such that:

\[
\boxed{A=Q\Lambda Q^T}
\]

Here:

\[
Q^TQ=I
\]

and:

\[
\Lambda=
\begin{bmatrix}
\lambda_1&0&\cdots&0\\
0&\lambda_2&\cdots&0\\
\vdots&\vdots&\ddots&\vdots\\
0&0&\cdots&\lambda_n
\end{bmatrix}
\]

The diagonal entries are eigenvalues, and the columns of \(Q\) are corresponding orthonormal eigenvectors.

Each eigenpair satisfies:

\[
Aq_i=\lambda_iq_i
\]

The eigenvalues of a real symmetric matrix are always real.

Eigenvectors corresponding to distinct eigenvalues are orthogonal. Within an eigenspace associated with a repeated eigenvalue, an orthonormal basis can be selected.

The theorem does not assert that every arbitrary square matrix has an orthogonal diagonalization.

### 2.6 Spectral decomposition

Expanding the matrix product gives:

\[
\boxed{
A=\sum_{i=1}^{n}\lambda_iq_iq_i^T
}
\]

Each term:

\[
q_iq_i^T
\]

is a rank-one projection onto the corresponding eigenvector direction.

This representation separates a matrix into independent directional contributions.

For a symmetric matrix, its trace and determinant are related to its eigenvalues:

\[
\operatorname{tr}(A)=\sum_{i=1}^{n}\lambda_i
\]

\[
\det(A)=\prod_{i=1}^{n}\lambda_i
\]

Its integer powers can be calculated using:

\[
A^k=Q\Lambda^kQ^T
\]

provided the spectral decomposition is available.

Negative integer powers require all eigenvalues to be nonzero.

## 3. Numerical Algorithm: Jacobi Eigenvalue Method

### 3.1 Purpose

The Jacobi method calculates the eigenvalues and eigenvectors of real symmetric matrices through repeated orthogonal rotations.

It progressively transforms the matrix into a diagonal form.

At every iteration, the algorithm identifies the largest off-diagonal element:

\[
a_{pq}
\]

It then constructs a plane rotation that eliminates this element while preserving symmetry.

The rotation matrix has the form:

\[
J=
\begin{bmatrix}
1&&&&\\
&\ddots&&&\\
&&c&\cdots&s\\
&&\vdots&\ddots&\vdots\\
&&-s&\cdots&c\\
&&&&\ddots
\end{bmatrix}
\]

where:

\[
c=\cos(\theta),\qquad s=\sin(\theta)
\]

The matrix transformation is:

\[
A_{\text{new}}=J^TAJ
\]

The accumulated eigenvector transformation is:

\[
Q_{\text{new}}=QJ
\]

When the off-diagonal entries become sufficiently small:

\[
A_{\text{transformed}}\approx\Lambda
\]

The resulting columns of \(Q\) approximate the orthonormal eigenvectors.

### 3.2 Rotation parameter

The implementation uses:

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

The implementation handles the special case \(\tau=0\) explicitly.

This avoids unnecessary trigonometric function evaluation and provides a numerically stable rotation formula for ordinary finite input values.

### 3.3 Convergence

The stopping condition is:

\[
\max_{i\ne j}|a_{ij}|\leq\epsilon
\]

where \(\epsilon\) is the configured convergence tolerance.

The iteration limit prevents indefinite execution.

A failure to converge produces an explicit error rather than returning an unverified decomposition.

The residual reported by the programs measures the remaining largest off-diagonal element.

## 4. Python Implementation

**File:** `advanced_linear_algebra.py`

The Python implementation provides a complete mathematical workflow using the standard library.

| Component | Responsibility |
|---|---|
| `validate_vector` | Checks vector dimensions and finite values |
| `validate_matrix` | Checks rectangular structure and numerical validity |
| `transpose` | Calculates matrix transpose |
| `dot` | Calculates the Euclidean inner product |
| `norm` | Calculates vector magnitude |
| `orthonormalize` | Applies modified Gram-Schmidt |
| `project_onto_basis` | Calculates an orthogonal projection |
| `projector` | Constructs the projection matrix |
| `jacobi_eigendecomposition` | Calculates eigenvalues and eigenvectors |
| `spectral_reconstruction` | Reconstructs the original matrix |
| `spectral_power` | Calculates integer matrix powers |
| `quadratic_form` | Evaluates \(x^TAx\) |

The `EigenPair` dataclass associates an eigenvalue with its eigenvector.

The `SpectralResult` dataclass stores the decomposition and convergence information.

The test suite validates:

- Matrix reconstruction.
- Eigenvector orthogonality.
- Eigenvalue equations.
- Projection accuracy.
- Projection matrix symmetry.
- Projection matrix idempotence.
- Repeated eigenvalues.
- Zero matrices.
- Invalid matrix symmetry.
- Incompatible vector dimensions.
- Linearly dependent basis vectors.

The implementation deliberately rejects malformed input before numerical processing.

## 5. JavaScript Implementation

**File:** `advanced-linear-algebra.js`

The JavaScript implementation uses object-oriented design and asynchronous event-driven processing.

Its main components are:

| Component | Responsibility |
|---|---|
| `Matrix` | Encapsulates validated matrix data |
| `AlgebraError` | Represents domain-specific failures |
| `SpectralEngine` | Executes asynchronous eigendecomposition |
| `orthonormalize` | Builds an orthonormal basis |
| `project` | Projects vectors onto a subspace |
| `projectionMatrix` | Constructs a projection operator |
| `reconstruct` | Reconstructs a symmetric matrix |

### Event-driven numerical processing

`SpectralEngine` extends Node.js `EventEmitter`.

It publishes:

- `progress`: periodic convergence information.
- `completed`: successful decomposition metadata.

The solver periodically yields through `setImmediate`, allowing other event-loop work to proceed.

The matrix class protects its internal array from external modification by returning copies.

The implementation also separates numerical calculation from event reporting.

Asynchronous execution does not make the Jacobi algorithm parallel. It provides cooperative event-loop scheduling.

The validation suite checks the eigenvalue equation, orthogonality, projection identities, malformed matrices, and dependent basis vectors.

## 6. C++17 Implementation

**File:** `advanced_linear_algebra.cpp`

The C++ implementation emphasizes explicit numerical data structures and efficient memory access.

It uses:

- `std::vector<double>` for vectors.
- `std::vector<std::vector<double>>` for matrices.
- Structures for eigenpairs and spectral results.
- A dedicated `SpectralSolver` class.
- Exceptions for invalid numerical operations.
- STL algorithms for sorting and inner products.

The matrix multiplication implementation uses an `i-k-j` loop arrangement to reuse values and improve memory access.

The solver maintains the orthogonal eigenvector transformation directly.

This avoids repeatedly multiplying complete matrices during each Jacobi rotation.

The implementation includes assertions for:

- Spectral reconstruction.
- Orthogonality.
- Eigenvalue equations.
- Projection correctness.
- Projection matrix identities.
- Invalid symmetry.
- Dependent basis vectors.

The program uses no external numerical libraries.

## 7. Java 17 Implementation

**File:** `AdvancedLinearAlgebra.java`

The Java implementation adopts an enterprise-oriented service architecture.

### Domain types

| Type | Purpose |
|---|---|
| `Vector` | Immutable vector representation |
| `Matrix` | Validated matrix representation |
| `EigenPair` | Immutable eigenvalue-eigenvector association |
| `SpectralResult` | Decomposition output and convergence metadata |
| `SolverPolicy` | Numerical configuration |
| `DecompositionService` | Decomposition contract |
| `JacobiSolver` | Concrete decomposition service |
| `SpectralService` | Reconstruction and matrix-power operations |
| `ProjectionService` | Basis construction and projection operations |

Java records provide immutable data structures for eigenpairs, decomposition results, and solver configuration.

The service interface separates the numerical algorithm from the application-level contract.

The solver policy controls:

- Convergence tolerance.
- Maximum iterations.
- Orthogonality tolerance.

The projection service is independent of the eigendecomposition service. This distinction permits projections onto arbitrary orthonormal subspaces without requiring those subspaces to originate from eigenvectors.

The program validates numerical outputs before exposing them as successful results.

## 8. PostgreSQL Implementation

**File:** `advanced_linear_algebra.sql`

The PostgreSQL implementation models the numerical workflow using relational storage.

### Relational entities

| Table | Stored information |
|---|---|
| `matrix_registry` | Matrix identity, dimension and mathematical type |
| `matrix_entries` | Individual matrix elements |
| `vector_registry` | Vector identity and dimension |
| `vector_entries` | Individual vector components |
| `decomposition_runs` | Algorithm and convergence metadata |
| `eigenpairs` | Eigenvalues |
| `eigenvector_components` | Eigenvector components |

The design stores individual matrix and vector elements as relational records.

This allows database constraints, indexes, and queries to operate on numerical data without depending entirely on multidimensional array storage.

### Database integrity

Primary keys prevent duplicate matrix coordinates and vector components.

Foreign keys maintain relationships between matrices, vectors, decompositions, eigenpairs, and eigenvector components.

Check constraints reject invalid dimensions and non-finite numerical values.

Triggers enforce declared matrix and vector boundaries.

Retrieval functions verify completeness before returning numerical arrays.

### Implemented database operations

- Matrix reconstruction from relational entries.
- Vector reconstruction.
- Inner products.
- Euclidean norms.
- Symmetry verification.
- Positive-definiteness verification through Cholesky factorization.
- Matrix-vector multiplication.
- Eigenpair validation.
- Eigenvector orthonormality validation.
- Spectral reconstruction.
- Orthogonal projection using a stored orthonormal basis.
- Decomposition reporting.

The SQL implementation intentionally separates numerical computation from numerical persistence.

PostgreSQL stores and validates the decomposition produced by a numerical solver. It does not implement the Jacobi eigendecomposition algorithm itself.

The supplied identity-matrix example provides an exact orthonormal eigenbasis for testing database operations.

For arbitrary rank-\(k\) projections, a dedicated basis entity is preferable to representing every subspace through a full square eigendecomposition.

## 9. Worked Mathematical Example

Consider:

\[
A=
\begin{bmatrix}
4&1&1\\
1&3&0\\
1&0&2
\end{bmatrix}
\]

The matrix is symmetric because:

\[
A^T=A
\]

Therefore, the real spectral theorem applies.

The Jacobi algorithm calculates three real eigenvalues and three mutually orthogonal eigenvectors.

The numerical eigenvalues are approximately:

\[
\lambda_1\approx4.879385
\]

\[
\lambda_2\approx2.652704
\]

\[
\lambda_3\approx1.467911
\]

The corresponding normalized eigenvectors form the columns of \(Q\).

The resulting decomposition satisfies:

\[
A\approx Q\Lambda Q^T
\]

The numerical residual depends on the configured tolerance and floating-point arithmetic.

The eigenvalue sum satisfies:

\[
\lambda_1+\lambda_2+\lambda_3
=\operatorname{tr}(A)=9
\]

The eigenvalue product satisfies:

\[
\lambda_1\lambda_2\lambda_3
=\det(A)=19
\]

These identities provide independent checks of the computed eigenvalues.

## 10. Worked Projection Example

Consider:

\[
x=
\begin{bmatrix}
3\\4\\5
\end{bmatrix}
\]

Let the subspace be the \(xy\)-plane with orthonormal basis:

\[
q_1=
\begin{bmatrix}
1\\0\\0
\end{bmatrix},
\qquad
q_2=
\begin{bmatrix}
0\\1\\0
\end{bmatrix}
\]

The basis matrix is:

\[
Q=
\begin{bmatrix}
1&0\\
0&1\\
0&0
\end{bmatrix}
\]

The projection matrix is:

\[
P=QQ^T
=
\begin{bmatrix}
1&0&0\\
0&1&0\\
0&0&0
\end{bmatrix}
\]

Therefore:

\[
p=Px=
\begin{bmatrix}
3\\4\\0
\end{bmatrix}
\]

The residual is:

\[
r=x-p=
\begin{bmatrix}
0\\0\\5
\end{bmatrix}
\]

The residual is orthogonal to both basis vectors:

\[
q_1^Tr=0
\]

\[
q_2^Tr=0
\]

The projection matrix satisfies:

\[
P^T=P
\]

and:

\[
P^2=P
\]

This example is implemented and tested in Python, JavaScript, C++17 and Java 17.

## 11. Relationship Between Spectral Decomposition and Projections

Spectral decomposition and orthogonal projection are closely connected.

For a symmetric matrix:

\[
A=\sum_{i=1}^{n}\lambda_iq_iq_i^T
\]

Each matrix:

\[
P_i=q_iq_i^T
\]

is an orthogonal projection onto a one-dimensional eigenspace.

These projection matrices satisfy:

\[
P_i^T=P_i
\]

\[
P_i^2=P_i
\]

For distinct orthogonal eigenvector directions:

\[
P_iP_j=0,\qquad i\ne j
\]

The complete set of eigenvector projections satisfies:

\[
\sum_{i=1}^{n}P_i=I
\]

Consequently:

\[
A=\sum_{i=1}^{n}\lambda_iP_i
\]

This is another expression of the spectral theorem.

When eigenvalues are repeated, individual eigenvectors within the repeated eigenspace are not uniquely determined. The projection onto the entire eigenspace remains uniquely determined.

## 12. Numerical Complexity and Performance

Let \(n\) represent the matrix dimension.

| Operation | Approximate complexity |
|---|---|
| Vector inner product | \(O(n)\) |
| Vector norm | \(O(n)\) |
| Matrix transpose | \(O(n^2)\) |
| Matrix-vector multiplication | \(O(n^2)\) |
| Dense matrix multiplication | \(O(n^3)\) |
| Modified Gram-Schmidt | \(O(nk^2)\) for \(k\) input vectors |
| Projection using \(k\) basis vectors | \(O(nk)\) |
| Projection matrix construction | \(O(n^2k)\) |
| Spectral reconstruction | \(O(n^3)\) for a full decomposition |

The Jacobi implementation repeatedly scans the off-diagonal matrix to identify the largest element.

Each rotation updates the matrix and eigenvector transformation.

This straightforward implementation is suitable for numerical demonstrations and moderate matrix dimensions.

For large dense matrices, repeated maximum-element searches can become expensive. Cyclic Jacobi sweeps and optimized symmetric eigensolvers provide alternative strategies.

Memory requirements for a dense matrix and its eigenvector matrix are:

\[
O(n^2)
\]

The implementations prioritize transparent numerical operations over large-scale performance.

## 13. Numerical Stability and Limitations

Floating-point arithmetic introduces rounding errors.

Mathematical equality must therefore be evaluated using tolerances rather than exact comparisons.

For example:

\[
A=Q\Lambda Q^T
\]

is checked numerically through a reconstruction error.

The implementations address several numerical risks:

- Non-finite matrix elements.
- Zero-vector normalization.
- Inconsistent dimensions.
- Non-symmetric matrices.
- Nearly dependent basis vectors.
- Insufficient convergence.
- Loss of eigenvector orthogonality.
- Invalid projection bases.
- Negative matrix powers with zero eigenvalues.

The Jacobi method is designed for real symmetric matrices. It is not a general-purpose eigensolver for arbitrary nonsymmetric matrices.

The implementation uses double-precision floating-point values.

Extremely large values, very small spectral gaps, ill-conditioned inputs, and severe scaling differences may still affect numerical accuracy.

A production numerical system should also consider residual-based validation, condition estimates, matrix scaling, and independent numerical verification.

## 14. Execution Requirements

| Deliverable | Runtime | External dependencies |
|---|---|---|
| Python | Python 3.10+ | None |
| JavaScript | Node.js 18+ | None |
| C++17 | C++17 compiler | None |
| Java | Java 17 | None |
| PostgreSQL | PostgreSQL 18 | None |

### Python

Run `python advanced_linear_algebra.py`.

The program executes the mathematical examples and validation tests.

### JavaScript

Run `node advanced-linear-algebra.js`.

The program performs asynchronous decomposition, emits events, and executes validation tests.

### C++17

Compile with a C++17-compatible compiler and run the resulting executable.

The program executes decomposition, projection, reconstruction, and assertion-based tests.

### Java 17

Compile using `javac AdvancedLinearAlgebra.java` and execute using `java AdvancedLinearAlgebra`.

### PostgreSQL

Execute the SQL script against a PostgreSQL database using a role with permission to create schemas, tables, functions, triggers, and views.

The script creates its own schema, relational structures, mathematical functions, and demonstration records.

## 15. Cross-Language Concept Mapping

| Mathematical concept | Python | JavaScript | C++17 | Java 17 | PostgreSQL |
|---|---|---|---|---|---|
| Vector representation | List | Array | Vector | Immutable Vector | Vector tables |
| Matrix representation | Nested list | Matrix class | Nested STL vectors | Matrix class | Matrix-entry table |
| Inner product | `dot` | `dot` | `dot` | `Vector.dot` | `vector_dot` |
| Orthonormalization | Modified Gram-Schmidt | Modified Gram-Schmidt | Modified Gram-Schmidt | ProjectionService | Stored basis validation |
| Projection | `project_onto_basis` | `project` | `project` | `ProjectionService` | `orthogonal_projection` |
| Eigenpair calculation | Jacobi solver | SpectralEngine | SpectralSolver | JacobiSolver | Stored eigenpairs |
| Spectral reconstruction | Reconstruction function | `reconstruct` | `reconstruct` | `SpectralService` | Reconstruction function |
| Numerical validation | Unit tests | Assertions | Assertions | Validation service | SQL functions |

## 16. Practical Applications

**Principal component analysis:** Symmetric covariance matrices can be decomposed to identify principal directions of variation.

**Optimization:** Eigenvalues of Hessian matrices provide information about curvature and local extrema.

**Quantum mechanics:** Hermitian operators generalize real symmetric matrices to complex vector spaces. Their spectral structure is central to observable quantities.

**Signal processing:** Orthogonal transformations and spectral representations support filtering and signal analysis.

**Machine learning:** Eigenvalue decomposition supports dimensionality reduction, covariance analysis, and spectral methods.

**Numerical optimization:** Orthogonal projections enforce geometric constraints in constrained optimization problems.

**Scientific computing:** Spectral decomposition supports matrix functions, stability analysis, and differential-equation methods.

These applications rely on the mathematical properties of the relevant operators. In particular, the real symmetric spectral theorem must not be applied indiscriminately to arbitrary matrices.

## 17. Technical Boundaries

The five implementations have complementary responsibilities.

- Python emphasizes mathematical clarity, validation, and executable tests.
- JavaScript emphasizes asynchronous execution, event reporting, and encapsulated numerical state.
- C++17 emphasizes explicit numerical data structures, efficient iteration, and direct control over computation.
- Java 17 emphasizes immutable domain types, service separation, and configurable numerical policies.
- PostgreSQL emphasizes normalized storage, integrity constraints, relational retrieval, and validation of persisted numerical results.

All four programming-language implementations calculate the symmetric eigendecomposition.

The database implementation persists and validates decomposition data, but relies on a numerical program to calculate arbitrary eigenvalues and eigenvectors.

The implementations use real symmetric matrices and Euclidean geometry. Complex Hermitian matrices, generalized eigenvalue problems, sparse eigensolvers, singular value decomposition, and large-scale parallel numerical processing are outside the implemented scope.
