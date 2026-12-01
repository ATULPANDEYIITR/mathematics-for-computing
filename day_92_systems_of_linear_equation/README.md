# Systems of Linear Equations: Gaussian Elimination, Row Reduction, and Rank

## 1. Mathematical Foundations

A system of linear equations consists of multiple linear relationships involving a common set of unknown variables.

A general system with `m` equations and `n` variables is represented by:

\[
Ax=b
\]

where:

- `A` is the coefficient matrix of dimension \(m \times n\).
- `x` is the unknown-variable vector of dimension \(n \times 1\).
- `b` is the constant vector of dimension \(m \times 1\).

For example:

\[
\begin{aligned}
2x+y &= 5\\
x-y &= 1
\end{aligned}
\]

Its matrix representation is:

\[
\begin{bmatrix}
2&1\\
1&-1
\end{bmatrix}
\begin{bmatrix}
x\\y
\end{bmatrix}
=
\begin{bmatrix}
5\\1
\end{bmatrix}
\]

The solution is:

\[
x=2,\qquad y=1
\]

The same mathematical problem can be represented, transformed, solved, and validated through different computational implementations.

## 2. Gaussian Elimination

Gaussian elimination transforms a matrix into row echelon form using elementary row operations.

The three permitted operations are:

1. Interchange two rows.
2. Multiply a row by a nonzero scalar.
3. Add a scalar multiple of one row to another row.

These operations preserve the solution set of the original system.

### 2.1 Row echelon form

A matrix is in row echelon form when:

- All zero rows appear below nonzero rows.
- The first nonzero element of each nonzero row is its leading entry.
- Each leading entry appears to the right of the leading entry in the preceding row.
- All entries below each leading entry are zero.

The leading entries are called pivots.

For example:

\[
\begin{bmatrix}
1&2&3\\
0&1&4\\
0&0&0
\end{bmatrix}
\]

This matrix has two pivots and rank two.

### 2.2 Partial pivoting

Floating-point calculations introduce rounding errors.

A pivot that is very close to zero can amplify numerical errors during division and elimination.

Partial pivoting selects the entry with the greatest absolute value in the current pivot column among the remaining rows.

For a pivot column \(j\), the selected row is:

\[
r=\arg\max_{i\geq k}|a_{ij}|
\]

where \(k\) is the current pivot row.

The selected row is exchanged with the current pivot row before elimination.

Partial pivoting improves numerical stability without requiring external numerical libraries.

It does not guarantee accuracy for every ill-conditioned system.

## 3. Gauss-Jordan Elimination and Row Reduction

Gaussian elimination and Gauss-Jordan elimination are related but distinct procedures.

| Property | Gaussian elimination | Gauss-Jordan elimination |
|---|---|---|
| Transformation | Row echelon form | Reduced row echelon form |
| Entries below pivots | Zero | Zero |
| Entries above pivots | May be nonzero | Zero |
| Pivot values | Need not equal one | Equal one |
| Back substitution | Usually required | Not required for pivot variables |
| Main application | Efficient solution of linear systems | Direct solution and structural analysis |

### 3.1 Reduced row echelon form

A matrix is in reduced row echelon form (RREF) when:

- It satisfies all row echelon form conditions.
- Every pivot equals one.
- Each pivot is the only nonzero entry in its column.

Consider:

\[
\left[
\begin{array}{cc|c}
1&0&2\\
0&1&1
\end{array}
\right]
\]

This represents:

\[
x=2,\qquad y=1
\]

RREF provides a canonical representation of the row-equivalent matrix for a given coefficient matrix and right-hand side.

It also makes pivot and free-variable identification straightforward.

### 3.2 Augmented matrices

The augmented matrix combines the coefficient matrix and constants:

\[
[A|b]
\]

For the example:

\[
\left[
\begin{array}{cc|c}
2&1&5\\
1&-1&1
\end{array}
\right]
\]

The vertical separator distinguishes variable coefficients from equation constants.

It is important not to confuse the augmented matrix with the coefficient matrix. Their ranks answer different questions.

## 4. Matrix Rank

The rank of a matrix is the maximum number of linearly independent rows or columns.

For a matrix \(A\):

\[
\operatorname{rank}(A)
=
\text{number of pivots}
\]

Row operations preserve matrix rank.

The coefficient matrix and augmented matrix have separate ranks:

\[
r_A=\operatorname{rank}(A)
\]

\[
r_{Aug}=\operatorname{rank}([A|b])
\]

These ranks determine whether a system has a solution and whether that solution is unique.

### 4.1 Rank and solution classification

The Rouché-Capelli theorem provides the classification rules.

| Condition | Classification | Result |
|---|---|---|
| \(r_A=r_{Aug}=n\) | Consistent, full column rank | Unique solution |
| \(r_A=r_{Aug}<n\) | Consistent, deficient rank | Infinitely many solutions |
| \(r_A<r_{Aug}\) | Inconsistent | No solution |

Here, \(n\) is the number of unknown variables.

For a system with two variables:

**Unique solution**

\[
\operatorname{rank}(A)=
\operatorname{rank}([A|b])=2
\]

**Infinitely many solutions**

\[
\operatorname{rank}(A)=
\operatorname{rank}([A|b])=1
\]

**No solution**

\[
\operatorname{rank}(A)=1,\qquad
\operatorname{rank}([A|b])=2
\]

The number of equations alone does not determine uniqueness.

A system with more equations than unknowns may still have a unique solution when its coefficient matrix has full column rank and the equations are consistent.

## 5. Free Variables and Parametric Solutions

A pivot variable corresponds to a pivot column.

A free variable corresponds to a non-pivot column.

For a consistent system:

\[
\text{Number of free variables}
=
n-\operatorname{rank}(A)
\]

Consider:

\[
\begin{aligned}
x+2y&=3\\
2x+4y&=6
\end{aligned}
\]

The RREF is:

\[
\left[
\begin{array}{cc|c}
1&2&3\\
0&0&0
\end{array}
\right]
\]

The variable \(y\) is free.

Let:

\[
y=t
\]

Then:

\[
x=3-2t
\]

The complete solution set is:

\[
(x,y)=(3-2t,t),\qquad t\in\mathbb{R}
\]

The implementations identify free variables explicitly. They do not incorrectly report a single numerical solution when infinitely many solutions exist.

## 6. Numerical Accuracy and Tolerance

The implementations use floating-point arithmetic for their primary numerical algorithms.

A tolerance determines whether a calculated value should be treated as zero.

For example:

\[
|v|\leq\epsilon
\]

A typical tolerance in the implementations is:

\[
\epsilon=10^{-10}
\]

The appropriate value depends on the scale and conditioning of the problem.

An excessively large tolerance may incorrectly classify a meaningful coefficient as zero.

An excessively small tolerance may retain numerical noise as a nonzero value.

### 6.1 Residual verification

A computed solution should be checked against the original equations.

The residual vector is:

\[
r=Ax-b
\]

A solution is numerically acceptable when its residual is sufficiently small.

The implementations compare the calculated residual with a tolerance scaled by the magnitude of the corresponding constant.

Residual verification is necessary because a result produced by elimination is not automatically evidence of numerical accuracy.

### 6.2 Exact arithmetic

The Python implementation also supports exact rational calculations through `fractions.Fraction`.

For example:

\[
\frac{1}{3}+\frac{1}{6}=\frac{1}{2}
\]

Exact arithmetic avoids floating-point rounding for rational inputs.

Its computational and memory costs increase as numerators and denominators grow.

## 7. Implementation Architecture

The five executable implementations provide different engineering perspectives on the same mathematical problem.

| File | Main responsibility | Technical approach |
|---|---|---|
| Python | Mathematical computation and experimentation | Functions, dataclasses, enums, exact fractions |
| JavaScript | Event-driven matrix processing | Classes, Maps, Sets, events, Promises |
| C++17 | Numerical computation engine | STL, structures, classes, optional values |
| Java 17 | Enterprise computation service | Records, interfaces, immutable models, service classes |
| PostgreSQL | Persistent mathematical workflow | Relational schema, PL/pgSQL, constraints, triggers, views |

## 8. Python Implementation

The Python implementation defines a `LinearSystemSolver` that accepts a coefficient matrix and constant vector.

Its main operations include:

- Matrix dimension validation.
- Non-finite number rejection.
- Augmented matrix construction.
- Partial pivoting.
- Pivot normalization.
- Elimination above and below pivots.
- Coefficient rank calculation.
- Augmented rank determination.
- Solution classification.
- Free-variable identification.
- Row-operation recording.

### 8.1 Result modeling

`LinearSystemResult` is a dataclass containing the computational result.

Its attributes include:

| Attribute | Meaning |
|---|---|
| `coefficient_rank` | Rank of the coefficient matrix |
| `augmented_rank` | Rank of the augmented matrix |
| `classification` | Unique, infinite, or inconsistent |
| `solution` | Numerical solution when unique |
| `rref` | Reduced augmented matrix |
| `pivot_columns` | Pivot variable positions |
| `free_variables` | Non-pivot variable positions |
| `operations` | Recorded elementary row operations |

### 8.2 Exact rational calculation

The `solve_exact()` method uses `Fraction`.

It performs row operations without introducing floating-point approximation.

This is useful for symbolic-style educational calculations and systems whose coefficients are integers or rational numbers.

### 8.3 Execution

Run:

`python linear_systems.py`

The script displays four examples and executes assertions covering unique, infinite, inconsistent, overdetermined, zero, and invalid systems.

## 9. JavaScript Implementation

The JavaScript implementation uses an event-driven architecture.

`LinearSystem` models the input data, while `GaussianEliminationEngine` performs row reduction.

### 9.1 Event-driven row operations

The engine extends Node.js `EventEmitter`.

Every significant operation produces a `rowOperation` event.

The event contains:

- Operation sequence.
- Operation type.
- Target row.
- Source row.
- Operation factor.

This separates numerical computation from operation monitoring.

A consumer can observe the sequence of matrix transformations without changing the elimination algorithm.

### 9.2 Batch processing

`BatchProcessor` accepts multiple systems and processes them using asynchronous Promise-based execution.

Each system has an independent success or failure result.

An invalid system does not automatically terminate processing of the remaining systems.

### 9.3 Verification and persistence

`SolutionVerifier` checks the numerical residual against the original system.

The program writes a structured JSON report using the Node.js filesystem API.

The output contains classification, matrix rank, and available solutions.

### 9.4 Execution

Run:

`node linear_systems.js`

The program requires Node.js 18 or later and uses only built-in modules.

## 10. C++17 Implementation

The C++ implementation emphasizes numerical efficiency and explicit domain modeling.

Its main components are:

- `Matrix`
- `LinearSystem`
- `RowOperation`
- `Solution`
- `GaussianEliminationSolver`

### 10.1 Matrix representation

The coefficient matrix is stored as:

`vector<vector<double>>`

The representation provides dynamic dimensions and convenient row access.

The solver creates a separate augmented matrix so that the original input remains unchanged.

### 10.2 Numerical processing

Partial pivoting selects the largest absolute pivot candidate.

The algorithm then normalizes the pivot row and eliminates the corresponding column from all other rows.

The solution structure retains the RREF, ranks, pivot columns, free variables, and operation history.

### 10.3 Failure handling

Invalid dimensions and non-finite values are rejected through exceptions.

Residual verification checks the final unique solution.

Assertions in the main workflow verify the expected classifications.

### 10.4 Compilation and execution

Compile:

`g++ -std=c++17 -O2 -Wall -Wextra -pedantic linear_systems.cpp -o linear_systems`

Execute:

`./linear_systems`

On Windows:

`linear_systems.exe`

## 11. Java 17 Implementation

The Java implementation uses an enterprise-oriented service architecture.

Its components are separated according to mathematical responsibility and application responsibility.

### 11.1 Domain models

`LinearSystem` stores an immutable representation of the original problem.

Its constructor validates matrix dimensions and finite numerical values.

Deep copies prevent callers from modifying the stored coefficient matrix.

`NumericalPolicy` centralizes the tolerance configuration.

### 11.2 Solver interface

The `LinearSolver` interface defines the solver contract.

`GaussJordanSolver` implements that contract.

This separation allows another numerical algorithm to be introduced without changing the application service.

### 11.3 Result records

`SolverResult` is a Java record.

It captures:

- System identifier.
- Coefficient rank.
- Augmented rank.
- Classification.
- Solution.
- Pivot columns.
- Free variables.
- RREF.
- Operation history.

Collections are copied into immutable representations when the result is constructed.

### 11.4 Service architecture

`LinearSystemService` coordinates the solver and verification service.

The processing sequence is:

1. Accept a validated system.
2. Execute Gauss-Jordan elimination.
3. Determine the matrix ranks.
4. Classify the system.
5. Verify a unique solution.
6. Return an immutable result.

The separation between solver and verification logic prevents mathematical computation from becoming responsible for all application-level validation.

### 11.5 Compilation and execution

Compile:

`javac LinearSystemsEnterprise.java`

Execute:

`java LinearSystemsEnterprise`

Java 17 is required because the implementation uses records and modern collection APIs.

## 12. PostgreSQL Implementation

The database implementation models linear-system processing as a persistent relational workflow.

It stores the mathematical structure separately from calculated results.

### 12.1 Relational model

The principal tables are:

| Table | Responsibility |
|---|---|
| `linear_systems` | System metadata, tolerance, status, and ranks |
| `variables` | Ordered unknown variables |
| `equations` | Ordered equations and right-hand-side constants |
| `coefficients` | Individual variable coefficients |
| `solve_results` | Computed RREF, ranks, classification, and solution |
| `row_operations` | Audit records for elementary transformations |

The relationship is:

`linear_systems → variables`

`linear_systems → equations → coefficients`

`linear_systems → solve_results → row_operations`

The equation and variable positions preserve the original matrix structure.

### 12.2 Integrity enforcement

Primary keys uniquely identify records.

Foreign keys enforce relationships between systems, variables, equations, and coefficients.

Unique constraints prevent duplicate variable positions, equation positions, and equation-variable coefficient combinations.

Check constraints reject invalid numerical values and invalid tolerance configurations.

The coefficient trigger prevents an equation from referencing a variable belonging to another system.

The solver also checks that every equation contains exactly one coefficient for every variable.

### 12.3 Matrix construction

The `solve_linear_system()` function retrieves equations and variables in their declared positions.

It constructs two arrays:

\[
A
\]

and:

\[
[A|b]
\]

The coefficient matrix is used for coefficient-rank calculation.

The augmented matrix is transformed into RREF for solution classification.

### 12.4 Rank calculation

`calculate_matrix_rank()` implements partial-pivoting Gaussian elimination.

It counts the number of accepted pivots.

The rank calculation does not require the matrix to be square.

This is important because linear systems may be underdetermined or overdetermined.

### 12.5 Result persistence

The solver persists:

- Coefficient rank.
- Augmented rank.
- Classification.
- RREF.
- Unique solution when applicable.
- Pivot columns.
- Free variables.

It also updates the system's processing status.

The database transaction ensures that a failed operation does not leave partially committed solver results.

### 12.6 Reporting

The `system_analysis_report` view provides system-level reporting.

Other queries demonstrate:

- System retrieval.
- Equation and coefficient retrieval.
- Rank validation.
- Classification aggregation.
- Direct matrix-rank calculation.
- Incomplete-system failure handling.

### 12.7 Execution

Run the complete SQL file using PostgreSQL:

`psql -U postgres -d your_database -f linear_systems.sql`

The script creates its own `linear_algebra` schema.

The database user requires permission to create schemas, tables, functions, types, and triggers.

The SQL script uses floating-point arithmetic and tolerance-based rank determination. It is not an exact symbolic algebra engine.

## 13. Computational Complexity

Let:

- \(m\) represent the number of equations.
- \(n\) represent the number of variables.

For dense matrices, the dominant computational cost of elimination is:

\[
O(mn\min(m,n))
\]

For square matrices of dimension \(n\):

\[
O(n^3)
\]

The additional matrix storage is:

\[
O(mn)
\]

The augmented matrix adds one column.

The pivot-selection operation introduces additional comparisons but does not change the asymptotic complexity.

### 13.1 Performance characteristics

| Technique | Computational consideration |
|---|---|
| Partial pivoting | Adds pivot-search comparisons |
| Gauss-Jordan elimination | Eliminates above and below pivots |
| Gaussian elimination | Usually performs fewer operations before back substitution |
| RREF | Provides direct pivot and free-variable information |
| Exact rational arithmetic | Can cause substantial integer growth |
| Dense matrix storage | Efficient for small and moderately sized dense systems |
| Sparse matrix storage | More appropriate when most coefficients are zero |

For large dense systems, optimized numerical libraries and decomposition methods may be more appropriate than a basic educational Gauss-Jordan implementation.

## 14. Important Edge Cases

The implementations address the following mathematical and computational conditions.

| Edge case | Expected behavior |
|---|---|
| Unique solution | Return one numerical solution |
| Dependent equations | Detect reduced rank |
| Contradictory equations | Identify inconsistent augmented rank |
| More equations than variables | Process rectangular matrices |
| Fewer equations than variables | Identify free variables when consistent |
| Zero coefficient matrix and zero constants | Infinite solutions |
| Zero coefficient matrix and nonzero constants | Inconsistent system |
| Missing coefficients | Reject invalid database input |
| Unequal matrix row lengths | Reject invalid matrix |
| Non-finite floating-point values | Reject invalid input |
| Small pivot | Apply numerical tolerance |
| Row requiring exchange | Apply partial pivoting |

## 15. Important Mathematical Distinctions

The following concepts should not be treated as interchangeable.

| Concept | Meaning |
|---|---|
| Linear system | A collection of simultaneous linear equations |
| Coefficient matrix | Matrix containing variable coefficients |
| Augmented matrix | Coefficient matrix combined with constants |
| Gaussian elimination | Transformation into row echelon form |
| Gauss-Jordan elimination | Transformation into reduced row echelon form |
| Row reduction | Application of elementary row operations |
| Pivot | Leading nonzero element in a row-reduced matrix |
| Pivot column | Column containing a leading variable |
| Free variable | Variable without a pivot |
| Matrix rank | Number of independent rows or columns |
| Null space | Set of vectors satisfying \(Ax=0\) |
| Residual | Difference between calculated and expected constants |

In particular, a full-rank coefficient matrix does not by itself establish that a system is consistent.

Consistency must also be checked against the augmented matrix.

## 16. Limitations and Practical Implications

These implementations are designed for understanding, executing, and validating finite-dimensional linear systems.

They use dense matrix representations and numerical floating-point arithmetic in their principal solver workflows.

Consequently:

- Very large matrices can require substantial memory.
- Floating-point rank can depend on tolerance selection.
- Ill-conditioned systems may produce inaccurate solutions despite partial pivoting.
- Exact rational arithmetic can become computationally expensive.
- A unique solution classification does not guarantee that the numerical answer is well-conditioned.
- The SQL implementation provides a persistent numerical workflow rather than a symbolic mathematics system.
- The JavaScript event history is an application-level observation mechanism, not a formal mathematical proof of numerical stability.

The distinction between mathematical correctness, numerical accuracy, and computational reliability is essential when applying linear algebra to engineering, optimization, scientific computing, financial modeling, and data analysis.
