# Matrix Properties and Linear Algebra

## 1. Mathematical Foundation

A matrix is a rectangular arrangement of numerical elements organized into rows and columns.

A matrix with \(m\) rows and \(n\) columns has dimensions \(m \times n\):

\[
A =
\begin{bmatrix}
a_{11} & a_{12} & \cdots & a_{1n}\\
a_{21} & a_{22} & \cdots & a_{2n}\\
\vdots & \vdots & \ddots & \vdots\\
a_{m1} & a_{m2} & \cdots & a_{mn}
\end{bmatrix}
\]

The row and column dimensions determine which operations are mathematically valid.

A square matrix has equal numbers of rows and columns. Several important properties, including identity, inverse, diagonal, symmetric, and triangular classifications, require square matrices.

The implementations use floating-point values. Consequently, mathematical equality is evaluated using a numerical tolerance rather than exact equality.

\[
|a-b| \leq \varepsilon
\]

The default tolerance is \(10^{-10}\).

## 2. Identity Matrix

An identity matrix is a square matrix with ones along its principal diagonal and zeros everywhere else.

\[
I_n =
\begin{bmatrix}
1 & 0 & 0\\
0 & 1 & 0\\
0 & 0 & 1
\end{bmatrix}
\]

Its defining multiplication property is:

\[
AI_n = I_nA = A
\]

The identity matrix is the multiplicative identity of matrix algebra.

Important properties:

- It is square.
- It is diagonal.
- It is symmetric.
- It is both upper and lower triangular.
- Its determinant is one.
- Its inverse is itself.
- Its rank equals its dimension.

The implementations provide identity constructors and classification functions.

The Python, JavaScript, C++17, and Java 17 programs construct identity matrices programmatically. PostgreSQL stores their elements in the matrix cell table.

Identity matrices are useful in linear transformations, equation solving, numerical algorithms, and matrix inversion.

## 3. Inverse Matrix

For a square matrix \(A\), an inverse \(A^{-1}\) satisfies:

\[
AA^{-1}=A^{-1}A=I
\]

A matrix is invertible when it is nonsingular.

The determinant provides the mathematical condition:

\[
\det(A)\neq 0
\]

A matrix with a zero determinant is singular and has no inverse.

Consider:

\[
A =
\begin{bmatrix}
4 & 7\\
2 & 6
\end{bmatrix}
\]

Its determinant is:

\[
\det(A)=(4)(6)-(7)(2)=10
\]

Its inverse is:

\[
A^{-1} =
\frac{1}{10}
\begin{bmatrix}
6 & -7\\
-2 & 4
\end{bmatrix}
\]

Therefore:

\[
A^{-1} =
\begin{bmatrix}
0.6 & -0.7\\
-0.2 & 0.4
\end{bmatrix}
\]

The implementations use Gauss-Jordan elimination with partial pivoting.

The algorithm operates on an augmented matrix:

\[
[A\mid I]
\]

Elementary row operations transform the left-hand side into the identity matrix. The resulting right-hand side is the inverse.

### Inversion workflow

1. Validate that the matrix is square.
2. Create an identity matrix of equal dimensions.
3. Select a suitable pivot for each column.
4. Exchange rows when necessary.
5. Normalize the pivot row.
6. Eliminate the corresponding column from other rows.
7. Return the transformed identity matrix.
8. Verify the result by multiplying the original matrix by its inverse.

Partial pivoting reduces numerical problems caused by small pivot values.

A singular matrix raises an explicit exception instead of returning an invalid inverse.

The implementations use a tolerance-based singularity test. This is suitable for educational computation, but production numerical systems should also consider matrix conditioning and backward error.

## 4. Diagonal Matrix

A diagonal matrix is a square matrix in which every element outside the principal diagonal is zero.

\[
D =
\begin{bmatrix}
4 & 0 & 0\\
0 & 5 & 0\\
0 & 0 & 6
\end{bmatrix}
\]

The diagonal elements may be zero or nonzero.

Properties:

- Every diagonal matrix is square.
- Every diagonal matrix is symmetric.
- Every diagonal matrix is upper triangular.
- Every diagonal matrix is lower triangular.
- A diagonal matrix is invertible only when all diagonal entries are nonzero.

Its determinant is the product of its diagonal entries:

\[
\det(D)=\prod_{i=1}^{n}d_{ii}
\]

Its trace is:

\[
\operatorname{tr}(D)=\sum_{i=1}^{n}d_{ii}
\]

Diagonal matrices simplify multiplication, determinant calculation, eigenvalue analysis, and scaling transformations.

The implementations provide diagonal constructors and inspect non-diagonal elements to establish the property.

## 5. Symmetric Matrix

A square matrix is symmetric when it equals its transpose.

\[
A=A^T
\]

For every pair of indices:

\[
a_{ij}=a_{ji}
\]

Example:

\[
A =
\begin{bmatrix}
4 & 2 & 1\\
2 & 5 & 3\\
1 & 3 & 6
\end{bmatrix}
\]

The elements above and below the principal diagonal are equal.

Properties:

- A symmetric matrix must be square.
- Every real symmetric matrix has real eigenvalues.
- A real symmetric matrix can be orthogonally diagonalized.
- Its inverse, when it exists, is also symmetric.

Symmetry is important in covariance matrices, optimization, graph representations, physical systems, and machine learning.

The implementations compare corresponding off-diagonal elements using the configured floating-point tolerance.

Only one triangular half needs to be inspected because the other half is determined by symmetry.

## 6. Triangular Matrices

Triangular matrices are square matrices whose entries on one side of the principal diagonal are zero.

### 6.1 Upper triangular matrix

An upper triangular matrix has zeros below the principal diagonal.

\[
U =
\begin{bmatrix}
2 & 3 & 4\\
0 & 5 & 6\\
0 & 0 & 7
\end{bmatrix}
\]

The condition is:

\[
a_{ij}=0 \quad \text{when } i>j
\]

Its determinant is the product of its diagonal entries:

\[
\det(U)=\prod_{i=1}^{n}u_{ii}
\]

### 6.2 Lower triangular matrix

A lower triangular matrix has zeros above the principal diagonal.

\[
L =
\begin{bmatrix}
2 & 0 & 0\\
3 & 5 & 0\\
4 & 6 & 7
\end{bmatrix}
\]

The condition is:

\[
a_{ij}=0 \quad \text{when } i<j
\]

Its determinant is also the product of its diagonal entries.

### Practical applications

Triangular matrices are important in:

- Gaussian elimination.
- LU decomposition.
- Forward substitution.
- Backward substitution.
- Numerical optimization.
- Linear system solving.

The implementations classify upper and lower triangular matrices independently. A diagonal matrix satisfies both conditions.

The C++17, Python, JavaScript, and Java 17 programs also demonstrate determinant calculation through elimination.

## 7. Sparse Matrices

A sparse matrix contains predominantly zero elements.

Consider:

\[
S =
\begin{bmatrix}
5 & 0 & 0 & 0\\
0 & 0 & 0 & 0\\
0 & 0 & 9 & 0\\
0 & 0 & 0 & 3
\end{bmatrix}
\]

It contains 16 total elements but only three nonzero elements.

Sparsity is defined as:

\[
\text{Sparsity}
=
1-\frac{\text{Number of nonzero elements}}
{\text{Total number of elements}}
\]

For this example:

\[
\text{Sparsity}=1-\frac{3}{16}=0.8125
\]

The sparsity percentage is 81.25%.

A sparse matrix is a storage and computational representation, not a separate algebraic condition such as symmetry or diagonality.

A matrix can simultaneously be sparse, symmetric, diagonal, or triangular.

### 7.1 Dense representation

A dense matrix stores every element, including zeros.

For an \(m \times n\) matrix, the storage requirement is:

\[
O(mn)
\]

This representation provides direct indexing and is appropriate when most entries are nonzero or dimensions are relatively small.

### 7.2 Dictionary-based sparse representation

The Python implementation uses dictionary keys containing row and column positions.

The JavaScript implementation uses a `Map` with composite coordinate keys.

The C++17 implementation uses an ordered map with coordinate pairs.

The Java implementation uses a map with a composite integer key.

Only nonzero elements are stored.

Storage becomes proportional to the number of stored entries:

\[
O(k)
\]

where \(k\) is the number of nonzero elements.

Sparse matrix-vector multiplication requires approximately:

\[
O(k)
\]

arithmetic operations, excluding representation-specific lookup overhead.

### 7.3 Sparse matrix storage formats

Common sparse storage approaches include:

| Format | Structure | Typical application |
|---|---|---|
| COO | Row, column, value triplets | Construction and coordinate-based data |
| CSR | Compressed sparse rows | Row-oriented multiplication |
| CSC | Compressed sparse columns | Column-oriented operations |
| Dictionary | Coordinate-to-value mapping | Dynamic sparse updates |
| DOK | Dictionary of keys | Incremental construction |

The source implementations use dictionary or map-based storage to demonstrate sparse operations without external dependencies.

The PostgreSQL implementation stores only nonzero cells for matrices declared as `SPARSE`.

## 8. Relationships Between Matrix Properties

Matrix properties are not mutually exclusive.

| Property | Square required | Important relationships |
|---|---|---|
| Identity | Yes | Diagonal, symmetric, upper triangular, lower triangular, invertible |
| Invertible | Yes | Nonzero determinant, full rank |
| Diagonal | Yes | Symmetric, upper triangular, lower triangular |
| Symmetric | Yes | Equal to its transpose |
| Upper triangular | Yes | Zeros below the diagonal |
| Lower triangular | Yes | Zeros above the diagonal |
| Sparse | No | Depends on the proportion of zero elements |

A zero matrix is diagonal, symmetric, upper triangular, and lower triangular, but it is not invertible when its dimension is positive.

A diagonal matrix containing only nonzero diagonal entries is invertible.

An identity matrix is a special diagonal matrix.

A symmetric matrix is not necessarily diagonal or invertible.

An upper triangular matrix is not necessarily symmetric.

These distinctions are implemented through independent property checks.

## 9. Rank, Determinant, and Trace

### Rank

Rank is the number of linearly independent rows or columns.

\[
\operatorname{rank}(A)\leq \min(m,n)
\]

For a square matrix:

\[
A \text{ is invertible}
\iff
\operatorname{rank}(A)=n
\]

The implementations calculate rank using Gaussian elimination and pivot detection.

### Determinant

The determinant is a scalar associated with a square matrix.

It describes important properties of a linear transformation, including whether the transformation preserves volume without collapsing dimensions.

\[
A \text{ is singular}
\iff
\det(A)=0
\]

The determinant implementations use Gaussian elimination with partial pivoting.

### Trace

The trace is the sum of the principal diagonal elements:

\[
\operatorname{tr}(A)=\sum_{i=1}^{n}a_{ii}
\]

It is defined for square matrices.

Trace is useful in eigenvalue analysis, linear algebra, statistical models, and optimization.

## 10. Implementation Architecture

The five source files provide different computational and engineering perspectives.

| File | Main design | Important implementation |
|---|---|---|
| Python | Object-oriented mathematical model | Matrix analysis, inverse, rank, sparse storage |
| JavaScript | Event-driven analysis service | Asynchronous reporting, Maps, Sets, events |
| C++17 | STL-based computation engine | Value-oriented operations, map-based sparse storage |
| Java 17 | Enterprise domain model | Records, immutable reports, enums, service interfaces |
| PostgreSQL | Relational matrix management | Normalized storage, integrity triggers, analysis, reporting |

### 10.1 Python implementation

The `Matrix` class centralizes validation, mathematical operations, and property classification.

The `MatrixAnalysis` dataclass provides structured analysis results.

The `MatrixProperty` enum prevents inconsistent property naming.

The `SparseMatrix` class separates sparse storage from dense matrix computation.

The demonstration function exercises constructors, inversion, linear system solving, and expected failures.

### 10.2 JavaScript implementation

The `Matrix` class uses private fields to protect its internal numerical data.

The `MatrixAnalysisService` separates property computation from reporting.

It supports event listeners and asynchronous analysis requests.

`Map` stores named matrix examples, while `Set` represents detected properties without duplicates.

`SparseMatrix` demonstrates coordinate-based sparse storage and vector multiplication.

The asynchronous service is a scheduling and event-driven design example, not a parallel numerical computation engine.

### 10.3 C++17 implementation

The C++17 program uses `vector<vector<double>>` for dense matrices.

The `Matrix` class owns its data and validates its dimensions during construction.

The `MatrixProperty` enum provides typed classifications.

The sparse implementation uses an ordered map with coordinate pairs.

STL algorithms support nonzero counting and pivot selection.

Exceptions provide explicit handling of invalid dimensions, singular matrices, and incompatible operations.

### 10.4 Java 17 implementation

The Java implementation separates mathematical computation from enterprise-style reporting.

Its domain components include:

- `Matrix`: validated numerical data and operations.
- `Property`: matrix classification.
- `MatrixReport`: immutable analysis results.
- `SparseMatrix`: sparse numerical storage.
- `AnalysisListener`: reporting event contract.
- `MatrixAnalysisService`: centralized analysis and report management.

The use of records provides a compact immutable report model.

`EnumSet` represents property classifications efficiently.

The service uses listeners to notify interested components when analysis completes.

### 10.5 PostgreSQL implementation

The relational model separates matrix metadata, matrix elements, analysis results, and property classifications.

The main relationships are:

    matrix_catalog
         |
         +---- matrix_cells
         |
         +---- matrix_analysis
                    |
                    +---- matrix_properties

`matrix_catalog` stores dimensions, storage mode, and numerical tolerance.

`matrix_cells` stores individual nonzero or dense matrix entries.

`matrix_analysis` stores calculated numerical results.

`matrix_properties` stores the properties detected during an analysis.

`matrix_operation_log` records operations and their outcomes.

The composite primary key on `matrix_cells` prevents duplicate coordinates within a matrix.

Foreign keys maintain referential integrity.

Triggers validate coordinate boundaries, prevent explicit zero values in sparse matrices, and protect matrix dimensions when stored elements exist.

The `matrix_property_report` view provides a consolidated analysis report.

The `analyze_matrix` function calculates matrix properties, rank, determinant, trace, and sparsity.

The `sparse_matrix_vector` function demonstrates sparse multiplication.

Common retrieval and reporting operations use indexes on matrix coordinates, analysis status, and property classifications.

## 11. Numerical Algorithms and Complexity

Let \(n\) denote the dimension of a square matrix and \(m \times n\) denote a rectangular matrix.

| Operation | Time complexity | Space complexity |
|---|---:|---:|
| Identity construction | \(O(n^2)\) | \(O(n^2)\) |
| Diagonal classification | \(O(n^2)\) | \(O(1)\) auxiliary |
| Symmetric classification | \(O(n^2)\) | \(O(1)\) auxiliary |
| Triangular classification | \(O(n^2)\) | \(O(1)\) auxiliary |
| Transposition | \(O(mn)\) | \(O(mn)\) |
| Matrix addition | \(O(mn)\) | \(O(mn)\) |
| Standard multiplication | \(O(n^3)\) for square matrices | \(O(n^2)\) result |
| Determinant by elimination | \(O(n^3)\) | \(O(n^2)\) |
| Inverse by Gauss-Jordan | \(O(n^3)\) | \(O(n^2)\) |
| Rank by elimination | \(O(mn\min(m,n))\) | \(O(mn)\) |
| Sparse vector multiplication | \(O(k)\) | \(O(m)\) |

The listed inverse and determinant algorithms are educational implementations. High-performance numerical libraries may use optimized LU, QR, or other factorization algorithms.

When solving a linear system repeatedly with the same coefficient matrix, factorization reuse is generally more efficient than explicitly calculating the inverse for every right-hand side.

## 12. Validation and Failure Handling

The implementations address the following failure conditions:

| Condition | Expected behavior |
|---|---|
| Empty matrix | Reject construction |
| Unequal row lengths | Reject construction |
| Non-finite entries | Reject construction |
| Invalid dimensions | Raise validation error |
| Nonsquare determinant request | Reject operation |
| Nonsquare inverse request | Reject operation |
| Singular inverse request | Reject operation |
| Incompatible multiplication | Reject operation |
| Invalid sparse coordinate | Reject operation |
| Invalid vector dimension | Reject operation |
| Invalid sparsity threshold | Reject operation |
| Sparse explicit zero | Remove or reject according to implementation |

Floating-point tolerance is important because mathematically zero results may contain small numerical residuals.

The implementations use a common tolerance for property classification and pivot checks. This simplifies the educational model, but a single absolute tolerance is not suitable for every numerical scale.

Production systems should consider scale-aware tolerances, matrix conditioning, numerical overflow, and the stability of intermediate operations.

## 13. PostgreSQL Data Integrity and Operational Considerations

The database model uses relational constraints to prevent invalid matrix storage.

The coordinate trigger checks whether each element falls within the declared dimensions.

The sparse storage trigger rejects explicitly stored zero values within the configured tolerance.

The structure-protection trigger prevents dimension and storage-mode changes when elements exist.

The primary key on matrix coordinates guarantees uniqueness.

The reporting view aggregates detected properties for convenient retrieval.

The SQL script uses a transaction to group schema creation, sample data insertion, analysis, and reporting.

The analysis function uses temporary working tables for elimination. This makes the numerical workflow executable inside PostgreSQL but is not intended to replace specialized numerical computation libraries for large matrices.

The dense analysis path materializes a working matrix. Its memory requirement therefore grows quadratically with matrix dimensions.

For large sparse workloads, storage and computation should remain sparse throughout the algorithm. The sparse vector multiplication function demonstrates this principle by iterating only over stored elements.

## 14. Practical Applications

| Matrix property | Application |
|---|---|
| Identity | Preserving transformations and algebraic operations |
| Inverse | Solving nonsingular linear systems |
| Diagonal | Scaling, eigenvalue operations, and simplified transformations |
| Symmetric | Covariance analysis and quadratic optimization |
| Upper triangular | Backward substitution and factorization |
| Lower triangular | Forward substitution and factorization |
| Sparse | Graph processing, scientific simulation, and large optimization problems |

Matrix classification is useful because it identifies mathematical structure before selecting an algorithm.

For example, diagonal matrices do not require general matrix multiplication for every operation. Triangular matrices permit specialized substitution procedures. Sparse matrices benefit from representations that avoid storing and processing unnecessary zeros.

The distinction between mathematical properties and storage representations is essential when designing numerical software. A matrix can have multiple mathematical properties while independently using either dense or sparse storage.
