# Linear Transformations: Matrices, Kernel, Image and Rank-Nullity Theorem

## 1. Mathematical Foundation

A linear transformation is a function between two vector spaces that preserves vector addition and scalar multiplication.

For vector spaces \(V\) and \(W\), a transformation

\[
T:V\rightarrow W
\]

is linear when the following conditions hold:

**Additivity**

\[
T(u+v)=T(u)+T(v)
\]

**Homogeneity**

\[
T(cv)=cT(v)
\]

Combining these properties gives:

\[
T(au+bv)=aT(u)+bT(v)
\]

Every linear transformation between finite-dimensional vector spaces can be represented by a matrix after choosing bases for the domain and codomain.

## 2. Transformation Matrices

For a transformation from \(\mathbb{R}^n\) to \(\mathbb{R}^m\), its matrix has dimensions \(m\times n\).

The transformation is evaluated using:

\[
T(x)=Ax
\]

where:

- \(A\) is the transformation matrix.
- \(x\) is an input vector with \(n\) components.
- \(Ax\) is an output vector with \(m\) components.

Consider:

\[
A=
\begin{bmatrix}
1&0&0\\
0&1&0\\
0&0&0
\end{bmatrix}
\]

For the vector:

\[
x=
\begin{bmatrix}
3\\4\\5
\end{bmatrix}
\]

the output is:

\[
Ax=
\begin{bmatrix}
3\\4\\0
\end{bmatrix}
\]

This transformation projects three-dimensional vectors onto the XY plane.

### Important transformation types

| Transformation | Mathematical operation |
|---|---|
| Identity | Preserves every vector |
| Scaling | Changes vector magnitudes along specified directions |
| Rotation | Changes vector orientation |
| Reflection | Reverses orientation across a specified subspace |
| Projection | Maps vectors onto a subspace |
| Zero transformation | Maps every vector to the zero vector |

### Matrix composition

Two transformations can be combined through matrix multiplication.

Suppose:

\[
T_1(x)=A_1x
\]

and:

\[
T_2(y)=A_2y
\]

Applying \(T_1\) first and \(T_2\) second produces:

\[
(T_2\circ T_1)(x)=A_2A_1x
\]

Matrix multiplication is generally not commutative:

\[
A_2A_1\neq A_1A_2
\]

The order of operations is therefore important.

## 3. Kernel

The kernel, also called the null space, contains every input vector that the transformation maps to the zero vector.

Its definition is:

\[
\ker(T)=\{x\in V:T(x)=0\}
\]

For a matrix representation:

\[
Ax=0
\]

The kernel is a subspace of the domain.

### Example

Consider:

\[
A=
\begin{bmatrix}
1&0&0\\
0&1&0\\
0&0&0
\end{bmatrix}
\]

Solving:

\[
Ax=0
\]

gives:

\[
x_1=0,\quad x_2=0
\]

The third variable is free.

Therefore:

\[
\ker(T)=
\left\{
\begin{bmatrix}
0\\0\\c
\end{bmatrix}:c\in\mathbb{R}
\right\}
\]

A basis for the kernel is:

\[
\left\{
\begin{bmatrix}
0\\0\\1
\end{bmatrix}
\right\}
\]

The dimension of the kernel is called the nullity.

### Kernel calculation

The implementations use Gaussian elimination to obtain reduced row-echelon form.

The calculation involves:

1. Selecting a nonzero pivot.
2. Moving the pivot row into position.
3. Normalizing the pivot.
4. Eliminating other entries in the pivot column.
5. Identifying pivot and free variables.
6. Constructing independent basis vectors from free variables.

The kernel basis must contain exactly one independent vector for each free variable.

## 4. Image

The image, also called the range or column space, contains all possible outputs of the transformation.

\[
\operatorname{Im}(T)=\{T(x):x\in V\}
\]

For a matrix:

\[
\operatorname{Im}(T)=\operatorname{Col}(A)
\]

The image is a subspace of the codomain.

Consider:

\[
A=
\begin{bmatrix}
1&2&3\\
2&4&6
\end{bmatrix}
\]

Its columns are:

\[
c_1=
\begin{bmatrix}
1\\2
\end{bmatrix},
\quad
c_2=
\begin{bmatrix}
2\\4
\end{bmatrix},
\quad
c_3=
\begin{bmatrix}
3\\6
\end{bmatrix}
\]

All three columns are scalar multiples of the first column.

Consequently:

\[
\operatorname{Im}(T)=
\operatorname{span}
\left\{
\begin{bmatrix}
1\\2
\end{bmatrix}
\right\}
\]

The image has dimension one.

### Important implementation distinction

The reduced row-echelon form identifies which columns are pivot columns.

The basis vectors for the image must be taken from the corresponding columns of the original matrix, not from the reduced matrix.

Row operations preserve linear dependence relationships among columns, but they do not preserve the original column space.

## 5. Rank and Nullity

The rank of a matrix is the dimension of its image.

\[
\operatorname{rank}(A)=
\dim(\operatorname{Im}(T))
\]

The nullity is the dimension of its kernel.

\[
\operatorname{nullity}(A)=
\dim(\ker(T))
\]

Rank counts independent output directions. Nullity counts independent input directions that disappear under the transformation.

### Rank-Nullity Theorem

For a linear transformation from a finite-dimensional vector space \(V\):

\[
\boxed{
\dim(V)=\operatorname{rank}(T)+
\operatorname{nullity}(T)
}
\]

For an \(m\times n\) matrix:

\[
\boxed{
n=\operatorname{rank}(A)+
\operatorname{nullity}(A)
}
\]

Consider:

\[
A=
\begin{bmatrix}
1&2&3\\
2&4&6
\end{bmatrix}
\]

Its rank is one because there is only one independent row.

Its domain has dimension three.

Therefore:

\[
\operatorname{nullity}(A)=3-1=2
\]

The theorem gives:

\[
3=1+2
\]

This relationship provides an important correctness check for numerical implementations.

## 6. Geometric Interpretation

| Property | Geometric meaning |
|---|---|
| Domain | Space containing input vectors |
| Codomain | Space containing possible output vectors |
| Kernel | Directions mapped to zero |
| Image | Subspace containing actual outputs |
| Rank | Number of independent output directions |
| Nullity | Number of independent directions lost |
| Injective | Different inputs cannot produce the same output |
| Surjective | Every vector in the codomain is attainable |
| Bijective | Both injective and surjective |

A transformation is injective exactly when:

\[
\operatorname{nullity}(T)=0
\]

A transformation is surjective exactly when:

\[
\operatorname{rank}(T)=\dim(W)
\]

For a square matrix, injectivity and surjectivity are equivalent.

## 7. Python Implementation

The Python implementation provides a numerical linear algebra model.

### Main components

| Component | Responsibility |
|---|---|
| `Vector` | Stores validated vector components |
| `Matrix` | Represents rectangular transformation matrices |
| `LinearTransformation` | Associates a matrix with its domain and codomain |
| `rref()` | Calculates reduced row-echelon form |
| `rank()` | Counts pivot columns |
| `kernel_basis()` | Calculates a basis for the null space |
| `image_basis()` | Calculates a basis for the column space |
| `apply()` | Evaluates a transformation |
| `multiply()` | Composes transformation matrices |
| `is_linear()` | Checks linearity for selected inputs |

The script uses dataclasses for transformation metadata and immutable vector values.

It includes projection, rotation, composition, transpose, rectangular matrices, zero transformations and identity transformations.

Assertions validate the rank-nullity theorem and verify that calculated kernel vectors are mapped to zero.

### Numerical considerations

The implementation uses floating-point arithmetic.

A tolerance of \(10^{-10}\) determines whether a numerical value is sufficiently close to zero.

Partial pivoting selects the largest available absolute pivot in the current column. This reduces numerical instability compared with always selecting the first available nonzero value.

It does not provide exact symbolic arithmetic.

## 8. JavaScript Implementation

The JavaScript implementation uses an event-driven transformation service.

### Architecture

The implementation separates numerical calculations from transformation registration and execution.

| Component | Responsibility |
|---|---|
| `Matrix` | Matrix operations and numerical calculations |
| `TransformationEventBus` | Publishes registration and execution events |
| `TransformationService` | Registers and executes transformations |
| `Map` | Stores transformations by unique names |
| `Set` | Maintains unique event listeners |

The service emits events when transformations are registered, executed and analyzed.

Promise-based execution provides an asynchronous service boundary.

The matrix implementation uses private fields to protect its internal numerical data.

The registry rejects duplicate names, while the matrix constructor rejects non-finite values and irregular dimensions.

This design separates the mathematical engine from application-level orchestration.

## 9. C++17 Implementation

The C++ program emphasizes numerical computation and explicit domain modeling.

### Main components

- `Vector` represents input and output vectors.
- `Matrix` stores a rectangular matrix.
- `RREFResult` contains the reduced matrix and pivot positions.
- `Transformation` associates mathematical metadata with a matrix.
- `TransformationType` identifies transformation categories.

The implementation uses STL vectors for numerical storage.

It uses exceptions for invalid dimensions and incompatible operations.

Assertions verify important mathematical invariants.

The composition example compares sequential matrix application against direct multiplication of the composed matrix.

This verifies that the implemented multiplication order is correct.

### Performance

For an \(m\times n\) matrix:

| Operation | Approximate time complexity |
|---|---|
| Matrix-vector multiplication | \(O(mn)\) |
| Matrix multiplication | \(O(mnk)\) |
| Transpose | \(O(mn)\) |
| Gaussian elimination | \(O(mn\min(m,n))\) |
| Kernel basis construction | \(O(mn\min(m,n))\) |

The RREF result is recomputed by separate analysis operations. A production numerical library could cache a decomposition when the underlying matrix remains unchanged.

## 10. Java 17 Implementation

The Java implementation models transformation analysis as an enterprise-oriented service.

### Architectural layers

**Domain layer**

- `Vector`
- `Matrix`
- `Transformation`
- `TransformationCategory`
- `AnalysisReport`
- `AnalysisStatus`

**Registry layer**

`TransformationRegistry` stores transformation records and enforces unique identifiers.

**Service layer**

`AnalysisService` performs execution, analysis and composition.

The implementation uses Java records for immutable data structures and defensive copying for matrix and vector values.

Collections returned by the domain objects are immutable.

The service verifies the rank-nullity invariant before returning an analysis report.

It also determines whether a transformation is injective or surjective.

The registry provides a distinct location for managing multiple transformations without coupling registration to numerical calculations.

## 11. PostgreSQL Implementation

The database represents linear transformations as structured relational data.

### Relational model

| Table | Purpose |
|---|---|
| `transformations` | Transformation definitions and dimensions |
| `matrix_entries` | Individual matrix values |
| `vectors` | Input vector metadata |
| `vector_components` | Individual vector values |
| `transformation_results` | Transformation execution records |
| `result_components` | Calculated output components |
| `transformation_analysis` | Rank and nullity results |
| `basis_vectors` | Kernel and image basis metadata |
| `basis_components` | Components of stored basis vectors |

### Database relationships

Transformation  
→ Matrix Entries  
→ Input Vectors  
→ Vector Components  
→ Transformation Results  
→ Result Components

Transformation  
→ Analysis  
→ Rank and Nullity

Transformation  
→ Basis Vectors  
→ Basis Components

### Database mechanisms

**Constraints**

Primary keys and foreign keys maintain entity relationships.

Check constraints prevent invalid dimensions, indices and non-finite numerical values.

Unique constraints prevent duplicate transformation codes and vector codes.

**Triggers**

Matrix-entry validation checks whether an inserted matrix coordinate exceeds the declared dimensions.

Vector-component validation prevents components outside the declared vector dimension.

**Functions**

`get_transformation_matrix()` reconstructs a matrix from its relational entries.

`apply_transformation()` calculates the output vector.

`calculate_matrix_rank()` performs numerical Gaussian elimination.

**Procedures**

`analyze_transformation()` calculates rank and nullity and stores the analysis result.

**Views**

`transformation_summary` provides transformation properties, including rank, nullity, injectivity and surjectivity.

`transformation_usage` reports execution activity.

### Database limitations

The database implementation uses floating-point numerical values rather than exact rational numbers.

The rank calculation depends on a configurable tolerance.

The stored kernel and image basis vectors are sample persisted analytical results. The database does not automatically derive complete basis vectors through its analysis procedure.

The SQL implementation is intended for educational relational modeling and moderate numerical workloads, not as a replacement for specialized numerical computing libraries.

## 12. Practical Numerical Considerations

### Floating-point precision

Floating-point operations can produce small numerical residuals.

For example, an expected zero might be represented as:

\[
0.00000000001
\]

A tolerance-based comparison is therefore necessary.

### Pivot selection

Selecting a pivot with a larger absolute magnitude generally improves numerical stability.

Partial pivoting is implemented in the Python, JavaScript, C++ and Java matrix reduction algorithms.

### Singular matrices

A singular square matrix has linearly dependent columns.

Consequently:

\[
\operatorname{rank}(A)<n
\]

Its kernel contains at least one nonzero vector.

### Rectangular matrices

A transformation does not need to be square.

For an \(m\times n\) matrix, the domain has dimension \(n\) and the codomain has dimension \(m\).

The rank-nullity theorem always uses the domain dimension:

\[
n=\operatorname{rank}(A)+\operatorname{nullity}(A)
\]

Using the row count instead would produce an incorrect result for rectangular matrices.

## 13. Execution and Validation

| Implementation | Execution |
|---|---|
| Python | `python linear_transformations.py` |
| JavaScript | `node linear_transformations.js` |
| C++17 | `g++ -std=c++17 -O2 -Wall -Wextra -pedantic linear_transformations.cpp -o linear_transformations` |
| Java 17 | `javac LinearTransformationSystem.java` followed by `java LinearTransformationSystem` |
| PostgreSQL | Execute the SQL script in a PostgreSQL session |

The examples test:

- Projection onto a coordinate plane.
- Rotation in two dimensions.
- Matrix composition.
- Rectangular transformations.
- Zero transformations.
- Identity transformations.
- Kernel and image calculations.
- Matrix-vector multiplication.
- Invalid dimensions.
- Rank-nullity verification.

The central mathematical invariant across the implementations is:

\[
\boxed{
\operatorname{rank}(A)+
\operatorname{nullity}(A)=
\text{number of columns of }A
}
\]

This invariant connects the dimension of the image with the dimension of the kernel and the dimension of the original domain.
