# Vector Spaces: Span, Linear Independence, Basis and Dimension

## Mathematical Scope

A vector space is a set of objects called vectors together with vector addition and scalar multiplication. These operations must satisfy the vector-space axioms, including closure, associativity, distributivity, additive identity, additive inverses and scalar identity.

This project implements computational methods for studying finite-dimensional real vector spaces represented by coordinate vectors.

The central mathematical relationship is:

**Span → Linear Independence → Basis → Dimension**

These concepts describe how vectors generate a space, whether their representation is redundant, and how many independent directions the space contains.

## 1. Fundamental Concepts

### Vector

A vector in the real coordinate space \(\mathbb{R}^n\) is represented as an ordered collection of \(n\) real numbers.

\[
v=(v_1,v_2,\ldots,v_n)
\]

For example:

\[
v=(2,3,4)\in\mathbb{R}^3
\]

The integer \(n\) is the ambient dimension. Every vector belonging to the same coordinate space must have the same number of coordinates.

Vector addition is defined component-wise:

\[
u+v=(u_1+v_1,\ldots,u_n+v_n)
\]

Scalar multiplication is defined by:

\[
cv=(cv_1,cv_2,\ldots,cv_n)
\]

The dot product is:

\[
u\cdot v=\sum_{i=1}^{n}u_iv_i
\]

The implementations validate coordinate dimensions before performing operations.

### Linear Combination

A linear combination of vectors \(v_1,\ldots,v_k\) is an expression of the form:

\[
v=c_1v_1+c_2v_2+\cdots+c_kv_k
\]

The coefficients \(c_i\) are scalars.

A vector can be generated from a collection when suitable scalar coefficients exist.

### Span

The span of a collection of vectors is the set of all possible linear combinations of those vectors.

\[
\operatorname{Span}(v_1,\ldots,v_k)
=
\left\{
\sum_{i=1}^{k}c_iv_i:c_i\in\mathbb{R}
\right\}
\]

The span is always a subspace of the original vector space.

For example, consider:

\[
v_1=(1,0,1)
\]

\[
v_2=(0,1,1)
\]

Their span is:

\[
\operatorname{Span}(v_1,v_2)
=
\{(a,b,a+b):a,b\in\mathbb{R}\}
\]

This is a plane passing through the origin in \(\mathbb{R}^3\).

A target vector belongs to this span if and only if its coordinates satisfy:

\[
x_3=x_1+x_2
\]

Therefore:

\[
(3,4,7)\in\operatorname{Span}(v_1,v_2)
\]

But:

\[
(1,1,0)\notin\operatorname{Span}(v_1,v_2)
\]

### Linear Independence

A collection of vectors is linearly independent when:

\[
c_1v_1+\cdots+c_kv_k=0
\]

has only the trivial solution:

\[
c_1=c_2=\cdots=c_k=0
\]

If a nonzero coefficient combination produces the zero vector, the collection is linearly dependent.

For example:

\[
v_1=(1,2,3)
\]

\[
v_2=(2,4,6)
\]

Since:

\[
v_2=2v_1
\]

the vectors are dependent.

Important properties:

- A collection containing the zero vector is dependent, unless the collection is empty.
- Any collection containing more than \(n\) vectors in \(\mathbb{R}^n\) is dependent.
- A subset of an independent collection is independent.
- Independent vectors do not contain redundant directions.

The empty collection is conventionally considered linearly independent.

### Basis

A basis is a collection of vectors satisfying two conditions:

1. The vectors are linearly independent.
2. Their span equals the entire vector space.

For example, the standard basis of \(\mathbb{R}^3\) is:

\[
e_1=(1,0,0)
\]

\[
e_2=(0,1,0)
\]

\[
e_3=(0,0,1)
\]

Every vector in \(\mathbb{R}^3\) can be represented uniquely as:

\[
v=ae_1+be_2+ce_3
\]

A basis therefore provides a minimal, nonredundant representation of a vector space.

### Dimension

The dimension of a finite-dimensional vector space is the number of vectors in any basis of that space.

\[
\dim(V)=|\mathcal{B}|
\]

where \(\mathcal{B}\) denotes a basis.

The dimension does not depend on which basis is selected.

For example:

| Vector space | Dimension |
|---|---:|
| \(\mathbb{R}\) | 1 |
| \(\mathbb{R}^2\) | 2 |
| \(\mathbb{R}^3\) | 3 |
| A line through the origin in \(\mathbb{R}^3\) | 1 |
| A plane through the origin in \(\mathbb{R}^3\) | 2 |
| Zero vector space | 0 |

The ambient dimension and the dimension of a subspace are different quantities.

A plane in \(\mathbb{R}^3\) has ambient dimension 3 but subspace dimension 2.

## 2. Matrix Representation

Vectors can be arranged as columns of a matrix.

For vectors:

\[
v_1=(1,0,1),\quad v_2=(0,1,1)
\]

the matrix is:

\[
A=
\begin{bmatrix}
1&0\\
0&1\\
1&1
\end{bmatrix}
\]

The number of independent columns is the rank of the matrix.

\[
\dim(\operatorname{Span}(v_1,\ldots,v_k))
=
\operatorname{rank}(A)
\]

The rank provides a computational connection between span, independence, basis and dimension.

### Reduced Row-Echelon Form

Gaussian elimination transforms a matrix through elementary row operations.

The reduced row-echelon form identifies pivot columns.

A pivot column corresponds to an independent column in the original matrix.

The number of pivots is the matrix rank.

The implemented algorithms use partial pivoting and a numerical tolerance when working with floating-point values.

### Span Membership Through Rank

Suppose \(A\) contains the generator vectors as columns and \(b\) is a target vector.

The target belongs to the span precisely when:

\[
Ax=b
\]

has a solution.

Equivalently:

\[
\operatorname{rank}(A)
=
\operatorname{rank}([A|b])
\]

This criterion is used by all five implementations.

### Extracting a Basis

Given a potentially redundant collection of generators:

1. Start with an empty selected collection.
2. Consider each candidate vector.
3. Calculate the rank after adding it.
4. Retain the candidate only if the rank increases.
5. Continue until all candidates have been examined.

The resulting collection is independent and spans the same subspace as the original generators.

## 3. Mathematical Relationships

The main properties are summarized below.

| Concept | Mathematical condition |
|---|---|
| Span | Set of all linear combinations |
| Linear independence | Only trivial zero combination |
| Basis | Independent and spanning collection |
| Dimension | Number of basis vectors |
| Rank | Number of independent columns |
| Subspace | Contains zero and is closed under vector operations |

For a matrix with \(n\) rows and \(k\) columns:

\[
\operatorname{rank}(A)\leq\min(n,k)
\]

If the rank equals the number of columns, the columns are independent.

If the rank equals the ambient dimension, the columns span the entire ambient space.

A square matrix is invertible precisely when its rank equals its order.

### Basis Coordinates

Let:

\[
\mathcal{B}=(b_1,b_2,\ldots,b_k)
\]

be a basis of a vector space.

Each vector in the space has a unique coordinate representation:

\[
v=c_1b_1+c_2b_2+\cdots+c_kb_k
\]

The coordinate vector is:

\[
[v]_{\mathcal{B}}=
\begin{bmatrix}
c_1\\
c_2\\
\vdots\\
c_k
\end{bmatrix}
\]

The implementations provide a coordinate-solving operation using augmented matrices.

## 4. Python Implementation

**File:** `vector_spaces.py`

The Python implementation uses exact rational arithmetic through `fractions.Fraction`.

This avoids floating-point rounding errors in the principal mathematical operations.

Its components include:

| Component | Responsibility |
|---|---|
| `Vector` | Immutable coordinate representation |
| `VectorError` | Domain validation failures |
| `rref()` | Reduced row-echelon form |
| `rank()` | Matrix rank |
| `is_linearly_independent()` | Independence testing |
| `span_contains()` | Span membership |
| `find_basis()` | Basis extraction |
| `coordinates_relative_to_basis()` | Coordinate representation |
| `VectorSpace` | Space-level domain model |
| `determinant()` | Determinant calculation |

The script progresses from elementary vector arithmetic to rank, basis extraction and coordinate representation.

Exact fractions are useful for educational calculations and small rational matrices.

The implementation is not intended to replace optimized numerical linear algebra libraries for large dense matrices.

## 5. JavaScript Implementation

**File:** `vector_spaces.js`

The JavaScript implementation uses immutable vector coordinates and private class fields.

It introduces an event-driven analysis service.

The `VectorAnalysisService` calculates:

- Generator count.
- Matrix rank.
- Dimension.
- Linear independence.
- Basis vectors.
- Target membership.

It emits an `analysis:complete` event after a successful calculation.

The returned unsubscribe function allows listeners to be removed.

The implementation also uses Promises to support integration into asynchronous application workflows.

Its principal engineering distinction is the separation between:

- Vector representation.
- Numerical matrix operations.
- Vector-space domain modeling.
- Event-driven analysis.

The floating-point tolerance is configurable in the matrix algorithms.

Floating-point calculations are approximate, so results for nearly dependent vectors require particular care.

## 6. C++17 Implementation

**File:** `vector_spaces.cpp`

The C++ implementation uses STL containers and explicit domain classes.

Its main components include:

- `Vector`: coordinate storage and arithmetic.
- `Matrix`: two-dimensional matrix representation.
- `EliminationResult`: elimination output and pivot positions.
- `matrixRank()`: rank calculation.
- `independent()`: independence evaluation.
- `belongsToSpan()`: span membership.
- `extractBasis()`: independent generator extraction.
- `coordinatesInBasis()`: basis-coordinate calculation.
- `VectorSpace`: ambient-space validation and domain reporting.

The implementation uses partial pivoting when selecting matrix pivots.

Exceptions represent invalid mathematical operations, incompatible dimensions and malformed matrices.

The program uses no external dependencies.

Compile with:

`g++ -std=c++17 -O2 -Wall -Wextra -pedantic vector_spaces.cpp -o vector_spaces`

Execute with:

`./vector_spaces`

The C++ implementation emphasizes explicit memory ownership through STL containers and clear separation of mathematical operations.

## 7. Java 17 Implementation

**File:** `VectorSpaces.java`

The Java implementation provides an enterprise-oriented domain model.

Its principal components are:

| Component | Responsibility |
|---|---|
| `Vector` | Immutable vector record |
| `EliminationResult` | Immutable matrix calculation result |
| `MatrixOperations` | Matrix construction, elimination and rank |
| `IndependencePolicy` | Independence evaluation |
| `SpanService` | Membership, basis and coordinates |
| `VectorSpace` | Validated vector-space record |
| `VectorSpaceService` | Space reporting and evaluation |

The design separates domain representation from mathematical services.

Immutable records reduce accidental modification of mathematical inputs and calculation results.

The independence policy and span service can be reused independently of the reporting layer.

Compile with:

`javac --release 17 VectorSpaces.java`

Execute with:

`java VectorSpaces`

## 8. PostgreSQL Implementation

**File:** `vector_spaces.sql`

The PostgreSQL implementation stores vector-space information relationally.

### Relational Model

The primary tables are:

| Table | Purpose |
|---|---|
| `vector_spaces` | Defines ambient vector spaces |
| `vectors` | Stores vector coordinates |
| `basis_members` | Records designated basis vectors |
| `span_queries` | Stores span-membership requests and results |

The relationships are:

`vector_spaces → vectors → basis_members`

`vector_spaces → span_queries`

A vector belongs to exactly one registered vector space.

A basis member must reference a vector belonging to the same space.

### Integrity Controls

The database enforces:

- Positive ambient dimensions.
- Nonempty coordinate arrays.
- Unique vector names within a space.
- Valid foreign-key relationships.
- Valid basis positions.
- Matching coordinate dimensions.
- Finite, non-null coordinate values.

Triggers validate coordinate dimensions when vectors are inserted or updated.

### Mathematical Functions

The database provides:

| Function | Operation |
|---|---|
| `vector_matrix()` | Builds a matrix from vector records |
| `matrix_rank()` | Performs Gaussian elimination |
| `vector_space_dimension()` | Calculates span dimension |
| `vectors_are_independent()` | Tests linear independence |
| `vector_belongs_to_span()` | Tests target membership |
| `extract_basis()` | Extracts independent generators |

The `evaluate_span_query()` procedure processes stored span requests and records the result.

The reporting views provide vector-space statistics and designated basis information.

### Transaction Handling

The SQL script uses a transaction to ensure that schema objects, sample records and demonstrations are applied together.

The span-query procedure locks its target record before updating the evaluation result.

In production systems, concurrent vector updates and mathematical evaluations should be coordinated through appropriate transaction isolation and application-level version control.

### Database Limitations

The database uses `DOUBLE PRECISION` rather than exact rational arithmetic.

Consequently, numerical tolerance affects rank and independence decisions.

The designated basis-membership table records an asserted basis. Its foreign keys and triggers enforce structural validity, but they do not independently prove that the complete collection is a mathematical basis. The supplied eligibility query evaluates independence and cardinality.

## 9. Numerical Accuracy and Performance

### Exact Arithmetic

Python uses rational arithmetic.

For rational input values, calculations can preserve exact results.

The tradeoff is increased computational cost as numerators and denominators grow.

### Floating-Point Arithmetic

JavaScript, C++17, Java 17 and PostgreSQL use double-precision numerical operations.

A tolerance is used to classify values close to zero.

For example:

\[
|x|\leq\epsilon
\]

is treated as numerical zero.

A tolerance that is too large can classify independent vectors as dependent.

A tolerance that is too small can interpret numerical noise as a genuine pivot.

### Complexity

For an \(m\times n\) matrix, Gaussian elimination generally requires:

\[
O(mn\min(m,n))
\]

operations.

For a square \(n\times n\) matrix:

\[
O(n^3)
\]

is the usual complexity.

Storing the matrix requires:

\[
O(mn)
\]

space.

Repeated basis extraction using rank calculations can be more expensive than performing a single elimination and selecting pivot columns directly.

For large matrices, a rank-revealing QR decomposition or singular value decomposition may be preferable.

## 10. Edge Cases and Failure Conditions

The implementations explicitly consider:

- Empty vector collections.
- Zero vectors.
- Duplicate vectors.
- Scalar multiples.
- Dependent generator collections.
- Incompatible coordinate dimensions.
- Invalid scalar values.
- Non-finite floating-point coordinates.
- Targets outside a generated span.
- Non-independent proposed bases.
- Empty spans.
- Redundant generators.
- Near-zero numerical pivots.

An empty collection spans the zero subspace.

The zero vector belongs to every vector space and every subspace.

The zero vector cannot belong to a linearly independent nonempty collection.

A basis must have exactly as many independent vectors as the dimension of the space it spans.

## 11. Practical Applications

Vector spaces and their associated concepts are important in:

**Computer graphics:** Coordinate transformations, geometric representations and spatial calculations.

**Machine learning:** Feature vectors, dimensionality reduction, linear models and embedding representations.

**Signal processing:** Signal decomposition, orthogonal representations and transformations.

**Cryptography:** Linear algebra over finite fields, matrix operations and algebraic constructions. Real vector-space calculations should not be confused with arithmetic over finite fields.

**Scientific computing:** Systems of linear equations, numerical simulation and matrix decomposition.

**Data analysis:** Feature redundancy, rank deficiency and dimensionality assessment.

**Quantum computing:** State-vector representations and linear operators over complex vector spaces. The real-valued implementations in this project are not complete quantum-state simulators.

## 12. Important Mathematical Distinctions

| Question | Relevant concept |
|---|---|
| Which vectors can be generated? | Span |
| Are any vectors redundant? | Linear independence |
| What is a minimal generating collection? | Basis |
| How many independent directions exist? | Dimension |
| How many independent matrix columns exist? | Rank |
| Can a target be represented by generators? | Span membership |
| What are the coefficients in a basis representation? | Basis coordinates |

These concepts are related but are not interchangeable.

Span concerns the set of generated vectors.

Linear independence concerns redundancy.

A basis combines independence and spanning.

Dimension measures the size of a basis, not the number of vectors originally supplied.
