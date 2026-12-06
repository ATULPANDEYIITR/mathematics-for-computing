# Matrix Decompositions: LU, QR and Eigendecomposition

## 1. Project scope

This project implements three fundamental matrix decomposition techniques:

- LU decomposition using partial pivoting.
- QR decomposition using Householder transformations.
- Symmetric eigendecomposition using Jacobi rotations.

The implementations examine matrix structure, factorization, linear-system solving, least-squares estimation, spectral properties, numerical validation and execution management.

Five technical implementations provide different engineering perspectives:

| File | Implementation responsibility |
|---|---|
| Python | Numerical algorithms and mathematical experimentation |
| JavaScript | Event-driven decomposition execution and reporting |
| C++17 | Efficient numerical computation and domain modeling |
| Java 17 | Enterprise decomposition services and policy validation |
| PostgreSQL | Experiment management, execution records and numerical result persistence |

All implementations use standard language capabilities without third-party numerical libraries.

## 2. Mathematical foundations

A matrix decomposition expresses a matrix as a product of simpler matrices.

Instead of performing every numerical operation directly on the original matrix, a decomposition exposes its internal structure.

This approach supports:

- Solving systems of linear equations.
- Least-squares estimation.
- Determinant calculation.
- Numerical stability analysis.
- Eigenvalue computation.
- Spectral analysis.
- Orthogonal transformations.

Consider a linear system:

\[
Ax=b
\]

Here:

- \(A\) is the coefficient matrix.
- \(x\) is the unknown vector.
- \(b\) is the known right-hand-side vector.

The decomposition determines how the system can be solved efficiently.

## 3. LU decomposition

### Mathematical definition

LU decomposition factorizes a square matrix into lower and upper triangular matrices.

\[
A=LU
\]

With partial pivoting, the more general relationship is:

\[
PA=LU
\]

Where:

- \(P\) is a permutation matrix.
- \(L\) is a lower triangular matrix.
- \(U\) is an upper triangular matrix.

A lower triangular matrix has zero elements above its main diagonal.

An upper triangular matrix has zero elements below its main diagonal.

### Partial pivoting

Gaussian elimination can encounter zero or very small pivot elements.

Partial pivoting selects the largest absolute value in the current column among the remaining rows.

The selected row is exchanged with the current pivot row.

The corresponding permutation is recorded in \(P\).

This reduces numerical instability caused by unnecessarily small pivot elements.

The implementation must also exchange previously calculated elements of \(L\). Failing to perform these exchanges produces an incorrect factorization.

### Linear-system solution

Starting with:

\[
PA=LU
\]

The original system becomes:

\[
LUx=Pb
\]

Introduce an intermediate vector \(y\):

\[
Ly=Pb
\]

First, solve the lower triangular system using forward substitution.

Then solve:

\[
Ux=y
\]

using backward substitution.

This approach avoids repeatedly calculating an inverse matrix.

### Determinant

The determinant can be obtained from the diagonal elements of \(U\):

\[
\det(A)=(-1)^s\prod_{i=1}^{n}U_{ii}
\]

Here, \(s\) represents the number of row exchanges.

### Complexity

| Operation | Time complexity |
|---|---|
| LU factorization | \(O(n^3)\) |
| Forward substitution | \(O(n^2)\) |
| Backward substitution | \(O(n^2)\) |
| Determinant after factorization | \(O(n)\) |

LU is particularly useful when several right-hand-side vectors must be solved against the same coefficient matrix.

The factorization can be calculated once and reused.

### Implemented validation

The implementations verify:

\[
\|PA-LU\|_F
\]

The Frobenius norm measures the reconstruction error.

A small residual indicates that the computed factors reproduce the original matrix within the selected numerical tolerance.

Singular and numerically singular matrices are rejected.

## 4. QR decomposition

### Mathematical definition

QR decomposition represents a matrix as:

\[
A=QR
\]

Where:

- \(Q\) is an orthogonal matrix.
- \(R\) is an upper triangular matrix.

Orthogonality means:

\[
Q^TQ=I
\]

For a matrix with \(m\) rows and \(n\) columns, where \(m\geq n\), the implemented decomposition produces:

\[
Q\in\mathbb{R}^{m\times m}
\]

\[
R\in\mathbb{R}^{m\times n}
\]

The implementation uses Householder transformations.

### Householder transformations

A Householder transformation reflects a vector across a hyperplane.

Its matrix representation is:

\[
H=I-2vv^T
\]

Where \(v\) is a normalized reflection vector.

The transformation eliminates entries below a selected diagonal position.

Repeated transformations convert the original matrix into upper triangular form.

The accumulated transformations produce the orthogonal matrix \(Q\).

Householder QR is generally more numerically stable than classical Gram-Schmidt orthogonalization.

### Least-squares estimation

QR decomposition is useful for overdetermined systems:

\[
Ax\approx b
\]

These systems have more equations than unknowns.

The least-squares objective is:

\[
\min_x\|Ax-b\|_2^2
\]

Using QR:

\[
QRx\approx b
\]

Multiplying by \(Q^T\):

\[
Rx=Q^Tb
\]

The resulting triangular system can be solved using backward substitution.

The Python, C++17 and JavaScript implementations include least-squares functionality.

The solution assumes that the design matrix has full column rank.

A rank-deficient matrix requires a different numerical strategy, such as rank-revealing QR or singular value decomposition.

### Complexity

For an \(m\times n\) matrix:

\[
O(mn^2)
\]

This complexity applies to the implemented Householder factorization when \(m\geq n\).

### Validation

Two important properties are tested:

Reconstruction:

\[
\|A-QR\|_F
\]

Orthogonality:

\[
\|Q^TQ-I\|_F
\]

Both residuals should remain small relative to the numerical scale of the problem.

## 5. Eigendecomposition

### Mathematical definition

Eigendecomposition expresses a diagonalizable square matrix as:

\[
A=VDV^{-1}
\]

For a real symmetric matrix, the spectral theorem gives:

\[
A=VDV^T
\]

Where:

- \(V\) contains orthonormal eigenvectors.
- \(D\) is a diagonal matrix of eigenvalues.
- \(V^T\) is the transpose of \(V\).

An eigenvector satisfies:

\[
Av=\lambda v
\]

Here, \(\lambda\) is the corresponding eigenvalue.

An eigenvalue describes how the transformation acts along its associated eigenvector direction.

### Symmetric matrices

The implemented Jacobi algorithm specifically supports real symmetric matrices.

For these matrices:

- Eigenvalues are real.
- Eigenvectors can be selected to be orthonormal.
- Eigenvectors associated with distinct eigenvalues are orthogonal.

The symmetry requirement is checked before computation.

### Jacobi rotations

The Jacobi method repeatedly identifies the largest off-diagonal element.

A plane rotation is applied to eliminate that element while preserving symmetry.

The corresponding eigenvector matrix is updated using the same rotation.

The process continues until the largest off-diagonal element falls below the specified tolerance.

The diagonal elements then approximate the eigenvalues.

The eigenvectors are stored as columns of \(V\).

The implementation sorts eigenvalues in descending order and rearranges the corresponding eigenvector columns.

### Complexity

A Jacobi iteration requires:

\[
O(n^2)
\]

operations for locating the largest off-diagonal element and applying the rotation.

The number of iterations depends on the matrix and the requested convergence tolerance.

The practical implementation is suitable for small and medium symmetric matrices, not large-scale spectral computations.

### Spectral radius

The spectral radius is:

\[
\rho(A)=\max_i|\lambda_i|
\]

It is useful in numerical analysis, iterative methods, dynamical systems and stability studies.

The Python implementation calculates this quantity from the computed eigenvalues.

### Validation

The primary reconstruction test is:

\[
\|A-VDV^T\|_F
\]

The orthogonality condition is:

\[
\|V^TV-I\|_F
\]

The implementation also checks the trace relationship:

\[
\operatorname{trace}(A)=\sum_i\lambda_i
\]

These checks provide independent evidence of numerical consistency.

## 6. Comparison of the three decompositions

| Property | LU | QR | Eigendecomposition |
|---|---|---|---|
| Primary purpose | Linear systems | Least squares | Spectral analysis |
| Input shape | Square | Rectangular or square, rows >= columns | Square |
| Main factors | P, L, U | Q, R | V, D |
| Pivoting | Partial pivoting | Not implemented | Jacobi rotations |
| Orthogonality | Not required | Required for Q | Required for symmetric eigenvectors |
| Main numerical method | Gaussian elimination | Householder reflections | Jacobi rotations |
| Typical complexity | \(O(n^3)\) | \(O(mn^2)\) | \(O(n^3)\) per full Jacobi sweep |

The methods solve different mathematical problems.

LU is designed primarily for elimination-based linear-system solving.

QR is designed for orthogonal factorization and least-squares computation.

Eigendecomposition reveals the directional and spectral structure of a square matrix.

They should not be treated as interchangeable algorithms.

## 7. Python implementation

The Python file provides the principal mathematical experimentation environment.

### Main components

| Component | Responsibility |
|---|---|
| `validate_matrix` | Checks dimensions and finite numeric values |
| `LUResult` | Stores L, U, P and determinant information |
| `QRResult` | Stores Q and R |
| `EigenResult` | Stores eigenvalues and eigenvectors |
| `lu_decomposition` | Performs partial-pivoting elimination |
| `lu_solve` | Solves linear systems |
| `qr_decomposition` | Performs Householder QR |
| `qr_least_squares` | Calculates least-squares coefficients |
| `eigen_decomposition` | Performs symmetric Jacobi rotations |
| `run_tests` | Checks numerical properties |

Python lists and dataclasses represent matrices and decomposition results.

The standard-library `math.fsum` function improves summation accuracy in selected operations.

The implementation also provides JSON report persistence.

### Execution

Run the complete demonstration:

`python matrix_decomposition.py`

Run numerical validation:

`python matrix_decomposition.py --test`

Save the numerical report:

`python matrix_decomposition.py --output matrix-report.json`

The script does not require external packages.

## 8. JavaScript implementation

The JavaScript implementation emphasizes event-driven numerical processing.

### Engineering design

The `MatrixEngine` class extends Node.js `EventEmitter`.

It produces three execution events:

| Event | Meaning |
|---|---|
| `started` | A decomposition run has begun |
| `completed` | A result has been calculated and recorded |
| `failed` | Numerical processing has failed |

Each execution receives a unique run identifier.

The `execute` method returns a Promise and allows multiple independent decomposition operations to be scheduled together.

`Promise.all` coordinates LU, QR and eigendecomposition tasks.

The engine maintains a `Map` containing completed execution records.

### Error handling

The implementation distinguishes:

- Invalid matrix dimensions.
- Singular matrices.
- Unsupported operations.
- Non-finite input values.
- Non-convergent Jacobi calculations.

Failures produce a `failed` event and propagate through the Promise rejection mechanism.

The report is persisted using the Node.js filesystem API.

### Execution

Run:

`node matrix-decomposition.js`

The program creates `matrix-report.json` in its working directory.

The implementation is designed for independent computational tasks. It does not provide CPU parallelism: JavaScript calculations still execute on the event-loop thread.

Large numerical matrices should use optimized numerical libraries or worker-based computation.

## 9. C++17 implementation

The C++ implementation emphasizes numerical computation and explicit domain modeling.

### Main components

- `Matrix` represents a two-dimensional numerical structure.
- `DecompositionEngine` provides algorithm services.
- `LUResult` stores permutation and triangular factors.
- `QRResult` stores orthogonal and triangular factors.
- `EigenResult` stores spectral information.
- Custom exceptions distinguish mathematical failures.

The STL provides vectors, algorithms, sorting, accumulation and numerical utilities.

### Design decisions

The implementation uses partial pivoting in LU.

Householder transformations construct the QR factors.

Jacobi rotations calculate eigenvalues and eigenvectors for symmetric matrices.

The `std::hypot` function helps reduce intermediate overflow and underflow during norm calculations.

The numerical tests validate reconstruction, determinant calculation, orthogonality and least-squares coefficients.

### Compilation

Compile with:

`g++ -std=c++17 -O2 -Wall -Wextra -pedantic matrix_decomposition.cpp -o matrix_decomposition`

Execute:

`./matrix_decomposition`

On Windows:

`matrix_decomposition.exe`

The implementation uses no third-party libraries.

## 10. Java 17 implementation

The Java implementation emphasizes enterprise service design and controlled execution.

### Domain types

Java records provide immutable representations of:

- `MatrixData`
- `LUResult`
- `QRResult`
- `EigenResult`
- `DecompositionReport`

The `Algorithm` enumeration identifies supported operations.

The `RunStatus` enumeration represents execution states.

### Execution lifecycle

The service models the following state progression:

`CREATED → VALIDATING → RUNNING → COMPLETED`

A failed operation enters:

`FAILED`

The terminal status is retained in the execution report.

### Policy validation

The implementation separates matrix validation from algorithm execution.

`SquareMatrixPolicy` checks square dimensions.

`SymmetricMatrixPolicy` checks both square dimensions and numerical symmetry.

The decomposition service applies the relevant policy before executing an algorithm.

### Enterprise implications

This separation makes it possible to extend the system with:

- Execution authorization.
- Research ownership.
- Audit records.
- Resource limits.
- Numerical quality requirements.
- Persistent execution histories.
- Distributed computation services.

The implementation uses Java 17 records, immutable collections, streams, enumerations, interfaces and switch expressions.

### Compilation

Compile:

`javac MatrixDecompositionEnterprise.java`

Execute:

`java MatrixDecompositionEnterprise`

No external dependencies are required.

## 11. PostgreSQL implementation

The PostgreSQL implementation models the management and persistence layer rather than performing the numerical algorithms inside SQL.

This separation is intentional.

Numerical factorization is performed by the computation service. PostgreSQL maintains experiment metadata, matrix inputs, execution states, result records and validation outcomes.

### Relational structure

The main relationships are:

`research_users → experiments → matrices → decomposition_runs → decomposition_results`

Additional relationships connect execution records with validation records.

### Table responsibilities

| Table | Responsibility |
|---|---|
| `research_users` | Researcher identities and roles |
| `experiments` | Research experiment ownership and purpose |
| `matrices` | Matrix inputs and dimensions |
| `decomposition_runs` | Algorithm selection and execution state |
| `decomposition_results` | Computed decomposition outputs |
| `validation_records` | Numerical quality measurements |

### Matrix storage

Matrix values are stored as PostgreSQL `JSONB`.

For example, a two-dimensional matrix is represented as an array of numerical arrays.

The database stores row and column counts separately.

This allows the validation function to check that:

- The input is an array.
- Every row is an array.
- Every row has the expected number of elements.
- All matrix elements are numeric.
- Matrix dimensions match the declared dimensions.

The integrity trigger applies additional checks to square and symmetric matrices.

### Execution management

The execution lifecycle is controlled through a state-transition trigger.

A completed or failed execution cannot be reopened.

An execution cannot be marked completed unless it was previously running.

The result-consistency trigger ensures that each algorithm has its required output fields.

LU requires L, U and P.

QR requires Q and R.

Eigendecomposition requires eigenvalues and eigenvectors.

### Stored procedures

`start_decomposition` validates experiment ownership, matrix dimensions and algorithm requirements before creating an execution.

`complete_decomposition` evaluates numerical reconstruction quality and determines whether an execution can be completed.

`fail_decomposition` records a failure reason and moves an eligible execution into the failed state.

### Validation records

The database stores reconstruction and orthogonality measurements separately.

This permits historical quality analysis without recalculating every numerical result.

### Performance considerations

The schema includes indexes for:

- Experiment execution history.
- Algorithm and execution status.
- Matrix references.
- Reconstruction-error analysis.

JSONB provides flexible result storage, although frequent numerical operations directly against JSONB would be less efficient than using optimized numerical data structures.

For large matrices, a specialized binary storage or external numerical storage system may be more appropriate.

### Execution

Execute the complete script using PostgreSQL:

`psql -U postgres -d matrix_database -f matrix_decomposition.sql`

The script creates its schema, functions, procedures, triggers, sample data and reporting queries.

The sample decomposition results represent outputs from the numerical computation layer. They are persisted by PostgreSQL rather than calculated by SQL.

## 12. Numerical accuracy and failure conditions

Floating-point arithmetic is approximate.

Consequently, mathematically equivalent expressions can produce slightly different numerical results.

The implementations use configurable tolerances instead of requiring exact equality.

### Important failure conditions

| Condition | Handling |
|---|---|
| Empty matrix | Reject input |
| Ragged matrix | Reject input |
| Non-finite elements | Reject input |
| Singular LU input | Raise singular-matrix error |
| Numerically small pivot | Reject unstable factorization |
| Invalid QR dimensions | Reject input |
| Rank-deficient least-squares system | Reject triangular solve |
| Nonsymmetric eigen input | Reject input |
| Jacobi non-convergence | Raise convergence error |
| Invalid execution transition | Reject state update |

### Residual interpretation

A residual is not a complete measure of numerical accuracy.

For example, a small reconstruction error does not necessarily indicate that a linear system is well-conditioned.

The condition number measures the sensitivity of a problem to input perturbations.

For a nonsingular matrix:

\[
\kappa(A)=\|A\|\|A^{-1}\|
\]

A large condition number indicates that small input errors may produce large output errors.

The implementations do not calculate a full condition number.

They therefore provide numerical reconstruction checks, not a complete numerical stability certification.

## 13. Security and reliability considerations

The numerical computation layer and database layer have different security responsibilities.

### Computation layer

- Validate dimensions before allocating large structures.
- Reject NaN and infinite values.
- Apply practical matrix-size limits in production.
- Avoid accepting untrusted serialized objects.
- Handle numerical exceptions explicitly.
- Record algorithm parameters and execution times.
- Avoid treating numerical output as automatically reliable.

### Database layer

- Apply role-based database privileges.
- Restrict direct writes to execution and result tables.
- Use parameterized database operations.
- Maintain transaction boundaries.
- Preserve execution histories.
- Back up matrix inputs and numerical results.
- Avoid storing database credentials in experiment records.

The database schema provides integrity controls but does not replace application-level authentication and authorization.

## 14. Educational outcomes

The five implementations demonstrate complementary aspects of numerical computing.

| Learning area | Technical mechanism |
|---|---|
| Matrix representation | Two-dimensional arrays and lists |
| Elimination | Partial-pivoting Gaussian elimination |
| Orthogonal transformations | Householder reflections |
| Spectral analysis | Jacobi rotations |
| Linear algebra applications | System solving and regression |
| Numerical reliability | Residual and orthogonality validation |
| Software architecture | Domain types and service classes |
| Event processing | Promises and event emitters |
| Enterprise processing | Execution states and validation policies |
| Data management | Relational tables and JSONB |
| Database integrity | Constraints and triggers |
| Operational reporting | Aggregation and analytical queries |

The implementations distinguish mathematical decomposition from the software systems responsible for validating, executing, storing and monitoring numerical computations.
