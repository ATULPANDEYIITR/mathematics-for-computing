# Singular Value Decomposition: SVD, Low-Rank Approximation and Dimensionality Reduction

## 1. Project Overview

This project implements Singular Value Decomposition (SVD) and its applications in numerical linear algebra.

It examines three closely connected subjects:

- Singular Value Decomposition: factorization of a real matrix into orthogonal components.
- Low-rank approximation: representation of a matrix using fewer singular components.
- Dimensionality reduction: transformation of high-dimensional observations into a smaller feature space.

Five independent implementations provide numerical algorithms, computational workflows, enterprise processing models and relational data management.

## 2. Mathematical Foundation

For a real matrix \(A\) with dimensions \(m \times n\), Singular Value Decomposition expresses the matrix as:

\[
A=U\Sigma V^T
\]

Where:

| Component | Dimensions | Meaning |
|---|---|---|
| \(A\) | \(m \times n\) | Original matrix |
| \(U\) | \(m \times r\) | Left singular vectors |
| \(\Sigma\) | \(r \times r\) | Diagonal matrix of singular values |
| \(V^T\) | \(r \times n\) | Transposed right singular vectors |
| \(r\) | Scalar | Numerical rank |

The singular values are nonnegative and arranged in descending order:

\[
\sigma_1 \geq \sigma_2 \geq \cdots \geq \sigma_r > 0
\]

The left singular vectors are orthonormal, as are the right singular vectors.

\[
U^TU=I
\]

\[
VV^T=I
\]

The matrix can also be expressed as a sum of rank-one matrices:

\[
A=\sum_{i=1}^{r}\sigma_i u_i v_i^T
\]

Each singular component represents a contribution to the original matrix.

## 3. Eigenvalue Connection

SVD is closely related to eigenvalue decomposition.

For a real matrix \(A\):

\[
A^TA=V\Sigma^2V^T
\]

Similarly:

\[
AA^T=U\Sigma^2U^T
\]

The right singular vectors are eigenvectors of \(A^TA\).

The left singular vectors are eigenvectors of \(AA^T\).

The singular values are the square roots of the corresponding nonnegative eigenvalues:

\[
\sigma_i=\sqrt{\lambda_i}
\]

The Python, JavaScript, C++17 and Java 17 implementations use the symmetric Jacobi eigenvalue algorithm on \(A^TA\).

This provides a self-contained numerical implementation without third-party libraries.

## 4. Low-Rank Approximation

A rank-\(k\) approximation retains only the first \(k\) singular components.

\[
A_k=U_k\Sigma_kV_k^T
\]

Where:

\[
k<r
\]

The approximation discards components associated with smaller singular values.

This reduces storage requirements and can suppress less significant variation.

The Eckart-Young theorem establishes that truncating the SVD produces the best rank-\(k\) approximation under the Frobenius norm and spectral norm.

The Frobenius reconstruction error is:

\[
\|A-A_k\|_F
=
\sqrt{\sum_{i=k+1}^{r}\sigma_i^2}
\]

This provides a mathematical basis for evaluating compression and approximation quality.

### Approximation workflow

1. Obtain a numeric matrix.
2. Validate its dimensions and values.
3. Calculate the singular values and vectors.
4. Select the required component count.
5. Reconstruct the matrix using the retained components.
6. Calculate the reconstruction error.
7. Compare approximation quality across component counts.

The implementations distinguish the original matrix from its approximation. The original observations are not modified when a lower-rank representation is calculated.

## 5. Dimensionality Reduction

Dimensionality reduction transforms an observation matrix into a smaller representation.

For an observation matrix with \(m\) observations and \(n\) features:

\[
A\in\mathbb{R}^{m\times n}
\]

The reduced representation is:

\[
Z=U_k\Sigma_k
\]

Its dimensions are:

\[
Z\in\mathbb{R}^{m\times k}
\]

The transformation replaces the original feature representation with \(k\) latent dimensions.

The right singular vectors define the directions of the transformation.

### Explained variance

For each singular component:

\[
EV_i=
\frac{\sigma_i^2}
{\sum_{j=1}^{r}\sigma_j^2}
\]

Cumulative explained variance is:

\[
CEV_k=\sum_{i=1}^{k}EV_i
\]

A target such as 95% determines the minimum number of components needed to reach the selected cumulative variance threshold.

This is a component-selection criterion rather than a guarantee that the retained dimensions preserve every meaningful feature.

## 6. Python Implementation

The Python program provides a complete matrix-processing workflow.

### Implemented mechanisms

| Mechanism | Implementation |
|---|---|
| Matrix validation | `validate_matrix()` |
| Matrix multiplication | `multiply()` |
| Transposition | `transpose()` |
| Eigenvalue decomposition | `jacobi_eigen()` |
| SVD | `svd()` |
| Low-rank reconstruction | `reconstruct()` |
| Explained variance | `explained_variance_ratio()` |
| Component selection | `select_components()` |
| Reconstruction evaluation | `reconstruction_error()` |
| CSV ingestion | `load_csv()` |
| Validation tests | `run_tests()` |

The `SVDResult` dataclass stores the decomposition and exposes operations for reconstruction, component selection and error evaluation.

The implementation uses lists, functions, dataclasses, exceptions and standard-library file operations.

### Execution

Run the program:

`python svd.py`

Execute validation tests:

`python svd.py --test`

Read a numeric CSV matrix:

`python svd.py --csv matrix.csv`

Select a rank-two approximation:

`python svd.py --rank 2`

Set a variance target:

`python svd.py --variance 0.95`

CSV input must contain rectangular numeric data without a header.

The program prints the decomposition, singular values, explained variance and reconstruction results as JSON.

## 7. JavaScript Implementation

The JavaScript implementation provides an event-driven processing model.

Its central class is `SVDModel`, which extends Node.js `EventEmitter`.

### Event lifecycle

The processing lifecycle is:

`IDLE → RUNNING → COMPLETED`

A failed computation transitions to:

`RUNNING → FAILED`

The following events are emitted:

| Event | Purpose |
|---|---|
| `started` | Processing begins |
| `validated` | Matrix dimensions are accepted |
| `decomposed` | Factorization is available |
| `completed` | Numerical processing succeeds |
| `failed` | An exception interrupts processing |

The model stores the latest decomposition and increments its version after successful processing.

It also provides methods for:

- Reconstruction at a selected rank.
- Explained variance calculation.
- Automatic component selection.
- Reconstruction error measurement.
- Asynchronous CSV file reading.

The event-driven design separates processing from reporting and allows additional application components to respond to decomposition events.

### Execution

Run:

`node svd.js`

Read a CSV matrix:

`node svd.js --csv matrix.csv`

Specify the approximation rank:

`node svd.js --rank 2`

The implementation requires no external npm packages.

## 8. C++17 Implementation

The C++ implementation emphasizes numerical computation, domain modeling and explicit state management.

### Main classes

| Class | Responsibility |
|---|---|
| `MatrixOperations` | Matrix validation and arithmetic |
| `JacobiEigenSolver` | Symmetric eigenvalue decomposition |
| `SVDEngine` | SVD calculation and state management |

### Domain structures

`SVDResult` stores:

- Left singular vectors.
- Singular values.
- Transposed right singular vectors.
- Matrix dimensions.
- Numerical rank.
- Numerical threshold.

`ComputationStatus` represents the processing state.

The implementation uses STL vectors, sorting, maximum-element selection, numeric algorithms and exceptions.

### Compilation

Compile:

`g++ -std=c++17 -O2 -Wall -Wextra -pedantic svd.cpp -o svd`

Execute:

`./svd`

Run tests:

`./svd --test`

The implementation uses dynamically allocated matrix storage and does not require external numerical libraries.

## 9. Java 17 Enterprise Implementation

The Java implementation separates numerical processing from enterprise-oriented execution management.

### Domain types

`Matrix` provides validated matrix storage and arithmetic operations.

`MatrixMetadata` identifies the dataset, owner and classification.

`Policy` defines numerical tolerance, explained variance requirements and maximum permitted components.

`Decomposition` represents the numerical result and supports reconstruction and component selection.

`AuditEvent` records significant processing activities.

### Service architecture

The processing architecture separates responsibilities:

| Component | Responsibility |
|---|---|
| `DecompositionService` | Numerical processing contract |
| `JacobiSVDService` | SVD implementation |
| `ProcessingService` | Workflow execution and validation |
| `Policy` | Processing constraints |
| `MatrixMetadata` | Dataset identification |
| `AuditEvent` | Processing history |

The processing service validates inputs, executes the numerical algorithm, evaluates component limits and records success or failure.

Java records provide immutable metadata and policy objects.

The implementation also uses interfaces, collections, streams, custom validation and defensive copying.

### Execution

Compile:

`javac SVDEnterprise.java`

Execute:

`java SVDEnterprise`

Run tests:

`java SVDEnterprise --test`

The enterprise model is an in-memory demonstration. It does not implement authentication, authorization or persistent audit storage.

## 10. PostgreSQL Data Model

The PostgreSQL implementation manages datasets, sparse matrix entries, decomposition runs, singular vectors, policies and evaluation records.

### Relational structure

The primary relationships are:

`datasets`
→ `matrix_entries`

`datasets`
→ `decomposition_runs`
→ `singular_values`
→ `left_singular_vectors`

`singular_values`
→ `right_singular_vectors`

`decomposition_runs`
→ `reconstructed_entries`

`datasets`
→ `policy_assignments`
→ `decomposition_policies`

`decomposition_runs`
→ `processing_audit`

### Table responsibilities

| Table | Stored information |
|---|---|
| `datasets` | Dataset metadata and dimensions |
| `matrix_entries` | Nonzero matrix coordinates |
| `decomposition_runs` | Processing configuration and execution state |
| `singular_values` | Singular values and variance ratios |
| `left_singular_vectors` | Entries of \(U\) |
| `right_singular_vectors` | Entries of \(V\) |
| `reconstructed_entries` | Approximation matrix entries |
| `decomposition_policies` | Processing requirements |
| `policy_assignments` | Dataset-policy relationships |
| `processing_audit` | Processing history |

The matrix is stored in sparse form. An omitted coordinate represents a zero value.

### Integrity mechanisms

The database implements:

- Primary and foreign keys.
- Unique dataset names.
- Numeric and dimension constraints.
- Coordinate-validation triggers.
- Dataset validation functions.
- Decomposition registration procedures.
- Reconstruction error calculations.
- Explained variance reporting.
- Policy-based eligibility views.
- JSONB audit records.

Indexes support matrix-coordinate retrieval, dataset-run filtering and audit-history queries.

### Important computational boundary

The SQL implementation manages the storage and evaluation of decomposition results.

It does not claim to perform a numerically stable full SVD using ordinary SQL statements.

The numerical factorization is performed by an external computational engine. Its results can then be stored in the relational model.

This separation allows PostgreSQL to manage persistent data and processing history without incorrectly treating relational queries as a substitute for a dedicated numerical algorithm.

### Execution

Execute the complete SQL script in PostgreSQL:

`psql -U postgres -d svd_database -f svd.sql`

The script creates the `svd_lab` schema, domain tables, functions, procedure, triggers, views and sample records.

## 11. Numerical Accuracy and Limitations

The four programming implementations use the symmetric eigenvalue problem:

\[
G=A^TA
\]

The matrix \(G\) is symmetric and positive semidefinite.

The Jacobi algorithm repeatedly applies orthogonal plane rotations to eliminate off-diagonal elements.

This approach is relatively straightforward and suitable for studying the mathematical relationship between eigenvalue decomposition and SVD.

There is an important numerical limitation.

Forming \(A^TA\) squares the condition number:

\[
\kappa(A^TA)=\kappa(A)^2
\]

Consequently, small singular values can lose accuracy when the original matrix is ill-conditioned.

A production numerical implementation should generally use a direct bidiagonalization-based SVD algorithm or a trusted numerical library.

Other limitations include:

- The implementations are intended for moderate-sized matrices.
- The Jacobi eigenvalue solver uses repeated maximum-off-diagonal searches.
- Dense matrix multiplication requires substantial memory.
- The full right-side Gram matrix requires \(O(n^2)\) storage.
- Repeated eigenvalue calculations can be computationally expensive.
- The numerical rank depends on the selected tolerance.
- Singular vectors can differ in sign without changing the decomposition.
- Repeated singular values can produce different valid orthogonal bases.

The implementations use a relative threshold to identify numerically insignificant singular values.

The threshold is a numerical decision, not an exact determination of mathematical rank.

## 12. Computational Complexity

Let \(A\) have dimensions \(m\times n\), with \(m\geq n\).

| Operation | Approximate complexity |
|---|---|
| Matrix transpose | \(O(mn)\) |
| Matrix multiplication | \(O(mn^2)\) |
| Gram matrix construction | \(O(mn^2)\) |
| Jacobi eigenvalue iterations | Depends on convergence and matrix size |
| Reconstruction using \(k\) components | \(O(mnk)\) |
| Explained variance | \(O(n)\) |
| Full matrix storage | \(O(mn)\) |
| Gram matrix storage | \(O(n^2)\) |

The Jacobi implementations repeatedly search for the largest off-diagonal element. Each search requires \(O(n^2)\) work.

For high-dimensional data, randomized SVD or iterative truncated SVD methods can reduce computational requirements when only a small number of components is needed.

## 13. Security and Data Integrity

The implementations validate matrix dimensions and reject non-finite values.

The database uses foreign keys, constraints and triggers to protect stored relationships.

The enterprise implementation records processing events and dataset classification.

For sensitive datasets, access controls should be applied before retrieving matrix entries or decomposition results.

Numerical outputs should also be validated before they are used in downstream analytical systems.

A successful numerical decomposition does not establish that a dataset is statistically representative, unbiased or appropriate for a particular application.

## 14. Technical Distinctions

The three mathematical operations serve different purposes.

| Operation | Primary objective |
|---|---|
| SVD | Factorize a matrix into orthogonal components |
| Low-rank approximation | Approximate a matrix with fewer components |
| Dimensionality reduction | Represent observations using fewer dimensions |

SVD is the underlying mathematical decomposition.

Low-rank approximation uses truncated singular components to reconstruct the original matrix.

Dimensionality reduction uses selected singular directions to create a smaller representation of the observations.

These operations are related, but they are not interchangeable.

In particular, dimensionality reduction through SVD does not automatically standardize features or remove the need for data preprocessing.

## 15. Practical Applications

### Image compression

An image can be represented as a matrix of pixel intensities.

Retaining the largest singular values produces a lower-rank approximation that may require less storage.

### Text analysis

A term-document matrix can be decomposed into latent semantic dimensions.

The reduced representation can reveal relationships between documents and terms.

### Recommendation systems

A user-item interaction matrix can be approximated using a smaller number of latent factors.

This can support collaborative filtering and prediction workflows.

### Scientific data analysis

Large measurement matrices can be represented through dominant singular components.

This helps identify major patterns and reduce computational complexity.

### Feature reduction

High-dimensional numerical observations can be transformed into a lower-dimensional representation while retaining a selected proportion of total squared variation.

## 16. Validation Scenarios

The implementations include or support the following test cases:

| Test case | Expected behavior |
|---|---|
| Rectangular matrix | Valid decomposition |
| Square matrix | Valid decomposition |
| Zero matrix | Zero numerical rank |
| Rank-deficient matrix | Reduced numerical rank |
| Invalid dimensions | Validation failure |
| Non-finite values | Validation failure |
| Rank zero approximation | Zero reconstructed matrix |
| Full numerical rank approximation | Near-original reconstruction |
| Excessive approximation rank | Explicit error |
| Invalid variance threshold | Explicit error |
| Non-convergent numerical calculation | Failure state and exception |

The validation scenarios distinguish numerical correctness, approximation quality and input integrity.

## 17. End-to-End Processing Architecture

The complete computational workflow is:

Dataset ingestion  
↓  
Matrix validation  
↓  
Numerical representation  
↓  
Construction of the symmetric Gram matrix  
↓  
Jacobi eigenvalue decomposition  
↓  
Extraction of singular values and singular vectors  
↓  
Numerical rank determination  
↓  
Explained variance calculation  
↓  
Component selection  
↓  
Low-rank approximation  
↓  
Reconstruction error evaluation  
↓  
Reporting and persistent storage

The programming implementations demonstrate the numerical operations and their execution models. The PostgreSQL implementation manages the corresponding persistent records, integrity rules and evaluation reports.
