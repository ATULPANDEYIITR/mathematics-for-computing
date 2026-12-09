#!/usr/bin/env python3
"""Advanced Linear Algebra: Spectral Theorem, Orthogonality,
Projections, and Spectral Decomposition.

Standard-library-only implementation for real symmetric matrices.
"""

from __future__ import annotations

import math
import unittest
from dataclasses import dataclass
from typing import Sequence


Vector = list[float]
Matrix = list[list[float]]

EPSILON = 1e-10


class LinearAlgebraError(ValueError):
    """Raised when a linear algebra operation is mathematically invalid."""


def validate_vector(vector: Sequence[float]) -> None:
    if not vector:
        raise LinearAlgebraError("Vector cannot be empty.")
    if any(not math.isfinite(x) for x in vector):
        raise LinearAlgebraError("Vector contains non-finite values.")


def validate_matrix(matrix: Sequence[Sequence[float]]) -> None:
    if not matrix:
        raise LinearAlgebraError("Matrix cannot be empty.")

    columns = len(matrix[0])

    if columns == 0:
        raise LinearAlgebraError("Matrix cannot have empty rows.")

    if any(len(row) != columns for row in matrix):
        raise LinearAlgebraError("Matrix must be rectangular.")

    if any(not math.isfinite(x) for row in matrix for x in row):
        raise LinearAlgebraError("Matrix contains non-finite values.")


def validate_square(matrix: Matrix) -> None:
    validate_matrix(matrix)
    if len(matrix) != len(matrix[0]):
        raise LinearAlgebraError("Matrix must be square.")


def transpose(matrix: Matrix) -> Matrix:
    validate_matrix(matrix)
    return [list(row) for row in zip(*matrix)]


def identity(size: int) -> Matrix:
    if size <= 0:
        raise LinearAlgebraError("Identity size must be positive.")
    return [
        [1.0 if i == j else 0.0 for j in range(size)]
        for i in range(size)
    ]


def dot(a: Vector, b: Vector) -> float:
    validate_vector(a)
    validate_vector(b)

    if len(a) != len(b):
        raise LinearAlgebraError("Vector dimensions differ.")

    return math.fsum(x * y for x, y in zip(a, b))


def norm(vector: Vector) -> float:
    return math.sqrt(dot(vector, vector))


def normalize(vector: Vector) -> Vector:
    length = norm(vector)

    if length <= EPSILON:
        raise LinearAlgebraError("Cannot normalize a zero vector.")

    return [x / length for x in vector]


def add(a: Vector, b: Vector) -> Vector:
    if len(a) != len(b):
        raise LinearAlgebraError("Vector dimensions differ.")
    return [x + y for x, y in zip(a, b)]


def subtract(a: Vector, b: Vector) -> Vector:
    if len(a) != len(b):
        raise LinearAlgebraError("Vector dimensions differ.")
    return [x - y for x, y in zip(a, b)]


def scale(vector: Vector, scalar: float) -> Vector:
    if not math.isfinite(scalar):
        raise LinearAlgebraError("Scalar must be finite.")
    return [scalar * x for x in vector]


def matrix_vector(matrix: Matrix, vector: Vector) -> Vector:
    validate_matrix(matrix)
    validate_vector(vector)

    if len(matrix[0]) != len(vector):
        raise LinearAlgebraError("Matrix-vector dimensions are incompatible.")

    return [dot(row, vector) for row in matrix]


def matrix_multiply(a: Matrix, b: Matrix) -> Matrix:
    validate_matrix(a)
    validate_matrix(b)

    if len(a[0]) != len(b):
        raise LinearAlgebraError("Matrix multiplication dimensions are incompatible.")

    bt = transpose(b)

    return [
        [dot(row, column) for column in bt]
        for row in a
    ]


def is_symmetric(matrix: Matrix, tolerance: float = EPSILON) -> bool:
    validate_square(matrix)

    if tolerance < 0 or not math.isfinite(tolerance):
        raise LinearAlgebraError("Invalid tolerance.")

    n = len(matrix)

    return all(
        abs(matrix[i][j] - matrix[j][i]) <= tolerance
        for i in range(n)
        for j in range(i + 1, n)
    )


def orthogonality_error(basis: Matrix) -> float:
    """Maximum deviation of Q^T Q from the identity matrix."""
    validate_matrix(basis)

    columns = transpose(basis)
    gram = matrix_multiply(transpose(columns), columns)

    return max(
        abs(gram[i][j] - (1.0 if i == j else 0.0))
        for i in range(len(gram))
        for j in range(len(gram))
    )


def orthonormalize(
    vectors: Sequence[Vector],
    tolerance: float = EPSILON
) -> Matrix:
    """Modified Gram-Schmidt orthonormalization.

    Returns basis vectors as columns.
    Dependent or numerically negligible vectors are rejected.
    """
    if not vectors:
        raise LinearAlgebraError("At least one vector is required.")

    dimension = len(vectors[0])
    if dimension == 0:
        raise LinearAlgebraError("Vectors cannot be empty.")

    basis: list[Vector] = []

    for vector in vectors:
        validate_vector(vector)

        if len(vector) != dimension:
            raise LinearAlgebraError("Inconsistent vector dimensions.")

        residual = list(vector)

        # Reorthogonalization reduces numerical loss of orthogonality.
        for _ in range(2):
            for q in basis:
                residual = subtract(
                    residual,
                    scale(q, dot(q, residual))
                )

        residual_norm = norm(residual)

        if residual_norm <= tolerance:
            raise LinearAlgebraError(
                "Input vectors are linearly dependent or nearly dependent."
            )

        basis.append(scale(residual, 1.0 / residual_norm))

    return transpose(basis)


def project_onto_basis(
    vector: Vector,
    orthonormal_basis: Matrix
) -> Vector:
    """Orthogonal projection onto a subspace with orthonormal columns."""
    validate_vector(vector)
    validate_matrix(orthonormal_basis)

    basis_vectors = transpose(orthonormal_basis)

    if any(len(q) != len(vector) for q in basis_vectors):
        raise LinearAlgebraError("Projection dimensions are incompatible.")

    error = orthogonality_error(orthonormal_basis)

    if error > 1e-8:
        raise LinearAlgebraError("Projection basis is not orthonormal.")

    projection = [0.0] * len(vector)

    for q in basis_vectors:
        projection = add(
            projection,
            scale(q, dot(q, vector))
        )

    return projection


def projector(orthonormal_basis: Matrix) -> Matrix:
    """Construct P = Q Q^T."""
    validate_matrix(orthonormal_basis)

    q = orthonormal_basis

    if orthogonality_error(q) > 1e-8:
        raise LinearAlgebraError("Basis must be orthonormal.")

    return matrix_multiply(q, transpose(q))


@dataclass(frozen=True)
class EigenPair:
    eigenvalue: float
    eigenvector: Vector


@dataclass
class SpectralResult:
    eigenpairs: list[EigenPair]
    iterations: int
    residual: float

    def eigenvector_matrix(self) -> Matrix:
        return transpose([p.eigenvector for p in self.eigenpairs])

    def eigenvalues(self) -> Vector:
        return [p.eigenvalue for p in self.eigenpairs]


def jacobi_eigendecomposition(
    matrix: Matrix,
    tolerance: float = 1e-12,
    max_iterations: int = 100000
) -> SpectralResult:
    """Jacobi eigenvalue algorithm for real symmetric matrices.

    A = Q Lambda Q^T

    The largest off-diagonal entry is eliminated at each iteration.
    Complexity is approximately O(n^3) per full convergence process.
    """
    validate_square(matrix)

    if not is_symmetric(matrix):
        raise LinearAlgebraError(
            "The spectral theorem implementation requires a symmetric matrix."
        )

    if tolerance <= 0 or not math.isfinite(tolerance):
        raise LinearAlgebraError("Tolerance must be positive and finite.")

    if max_iterations <= 0:
        raise LinearAlgebraError("Maximum iterations must be positive.")

    n = len(matrix)
    a = [row.copy() for row in matrix]
    q = identity(n)

    iterations = 0

    for iterations in range(1, max_iterations + 1):
        p, r = 0, 0
        largest = 0.0

        for i in range(n):
            for j in range(i + 1, n):
                if abs(a[i][j]) > largest:
                    largest = abs(a[i][j])
                    p, r = i, j

        if largest <= tolerance:
            break

        # Stable Jacobi rotation parameters.
        tau = (a[r][r] - a[p][p]) / (2.0 * a[p][r])

        t = (
            math.copysign(1.0, tau)
            / (abs(tau) + math.sqrt(1.0 + tau * tau))
            if tau != 0.0
            else 1.0
        )

        c = 1.0 / math.sqrt(1.0 + t * t)
        s = t * c

        app = a[p][p]
        arr = a[r][r]
        apr = a[p][r]

        a[p][p] = app - t * apr
        a[r][r] = arr + t * apr
        a[p][r] = 0.0
        a[r][p] = 0.0

        for k in range(n):
            if k != p and k != r:
                akp = a[k][p]
                akr = a[k][r]

                a[k][p] = c * akp - s * akr
                a[p][k] = a[k][p]

                a[k][r] = s * akp + c * akr
                a[r][k] = a[k][r]

        for k in range(n):
            qkp = q[k][p]
            qkr = q[k][r]

            q[k][p] = c * qkp - s * qkr
            q[k][r] = s * qkp + c * qkr

    else:
        raise LinearAlgebraError(
            "Jacobi algorithm did not converge within the iteration limit."
        )

    pairs = [
        EigenPair(
            eigenvalue=a[i][i],
            eigenvector=normalize([q[k][i] for k in range(n)])
        )
        for i in range(n)
    ]

    # Sorting improves readability and makes output deterministic.
    pairs.sort(key=lambda pair: pair.eigenvalue, reverse=True)

    result = SpectralResult(
        eigenpairs=pairs,
        iterations=iterations,
        residual=largest
    )

    if orthogonality_error(result.eigenvector_matrix()) > 1e-8:
        raise LinearAlgebraError("Computed eigenvectors lost orthogonality.")

    return result


def spectral_reconstruction(result: SpectralResult) -> Matrix:
    """Reconstruct A = sum(lambda_i * q_i * q_i^T)."""
    if not result.eigenpairs:
        raise LinearAlgebraError("No eigenpairs available.")

    n = len(result.eigenpairs[0].eigenvector)
    reconstructed = [[0.0] * n for _ in range(n)]

    for pair in result.eigenpairs:
        v = pair.eigenvector
        lam = pair.eigenvalue

        for i in range(n):
            for j in range(n):
                reconstructed[i][j] += lam * v[i] * v[j]

    return reconstructed


def frobenius_error(a: Matrix, b: Matrix) -> float:
    if len(a) != len(b) or len(a[0]) != len(b[0]):
        raise LinearAlgebraError("Matrix dimensions differ.")

    return math.sqrt(
        math.fsum(
            (a[i][j] - b[i][j]) ** 2
            for i in range(len(a))
            for j in range(len(a[0]))
        )
    )


def spectral_power(
    result: SpectralResult,
    exponent: int
) -> Matrix:
    """Calculate integer matrix powers through spectral decomposition."""
    if not isinstance(exponent, int):
        raise LinearAlgebraError("Exponent must be an integer.")

    n = len(result.eigenpairs[0].eigenvector)

    if exponent < 0 and any(
        abs(pair.eigenvalue) <= EPSILON
        for pair in result.eigenpairs
    ):
        raise LinearAlgebraError("Negative powers require an invertible matrix.")

    transformed = SpectralResult(
        eigenpairs=[
            EigenPair(
                eigenvalue=pair.eigenvalue ** exponent,
                eigenvector=pair.eigenvector
            )
            for pair in result.eigenpairs
        ],
        iterations=result.iterations,
        residual=result.residual
    )

    return spectral_reconstruction(transformed)


def quadratic_form(matrix: Matrix, vector: Vector) -> float:
    return dot(vector, matrix_vector(matrix, vector))


class SpectralTests(unittest.TestCase):

    def setUp(self):
        self.a = [
            [4.0, 1.0, 1.0],
            [1.0, 3.0, 0.0],
            [1.0, 0.0, 2.0]
        ]

    def test_spectral_decomposition(self):
        result = jacobi_eigendecomposition(self.a)
        reconstructed = spectral_reconstruction(result)

        self.assertLess(frobenius_error(self.a, reconstructed), 1e-8)

    def test_orthogonality(self):
        result = jacobi_eigendecomposition(self.a)
        q = result.eigenvector_matrix()

        self.assertLess(orthogonality_error(q), 1e-8)

    def test_eigenvalue_equation(self):
        result = jacobi_eigendecomposition(self.a)

        for pair in result.eigenpairs:
            av = matrix_vector(self.a, pair.eigenvector)
            lv = scale(pair.eigenvector, pair.eigenvalue)

            self.assertLess(norm(subtract(av, lv)), 1e-8)

    def test_projection(self):
        basis = orthonormalize([
            [1.0, 0.0, 0.0],
            [0.0, 1.0, 0.0]
        ])

        vector = [3.0, 4.0, 5.0]
        projected = project_onto_basis(vector, basis)

        self.assertEqual(projected, [3.0, 4.0, 0.0])

        residual = subtract(vector, projected)

        for q in transpose(basis):
            self.assertAlmostEqual(dot(q, residual), 0.0)

    def test_projector_properties(self):
        basis = orthonormalize([
            [1.0, 1.0, 0.0],
            [0.0, 1.0, 1.0]
        ])

        p = projector(basis)
        p_squared = matrix_multiply(p, p)

        self.assertLess(frobenius_error(p, p_squared), 1e-8)
        self.assertLess(frobenius_error(p, transpose(p)), 1e-8)

    def test_repeated_eigenvalues(self):
        a = [
            [5.0, 0.0, 0.0],
            [0.0, 5.0, 0.0],
            [0.0, 0.0, 2.0]
        ]

        result = jacobi_eigendecomposition(a)

        self.assertAlmostEqual(result.eigenvalues()[0], 5.0)
        self.assertAlmostEqual(result.eigenvalues()[1], 5.0)

    def test_zero_matrix(self):
        a = [[0.0, 0.0], [0.0, 0.0]]
        result = jacobi_eigendecomposition(a)

        self.assertLess(
            frobenius_error(a, spectral_reconstruction(result)),
            1e-8
        )

    def test_invalid_non_symmetric_matrix(self):
        with self.assertRaises(LinearAlgebraError):
            jacobi_eigendecomposition([[1.0, 2.0], [0.0, 1.0]])

    def test_dimension_validation(self):
        with self.assertRaises(LinearAlgebraError):
            dot([1.0, 2.0], [1.0])

    def test_dependent_basis(self):
        with self.assertRaises(LinearAlgebraError):
            orthonormalize([
                [1.0, 2.0],
                [2.0, 4.0]
            ])


def print_matrix(name: str, matrix: Matrix) -> None:
    print(f"\n{name}")
    for row in matrix:
        print("  " + "  ".join(f"{x:12.7f}" for x in row))


def main() -> None:
    matrix = [
        [4.0, 1.0, 1.0],
        [1.0, 3.0, 0.0],
        [1.0, 0.0, 2.0]
    ]

    print("ADVANCED LINEAR ALGEBRA")
    print("=" * 60)

    print_matrix("Original symmetric matrix:", matrix)

    result = jacobi_eigendecomposition(matrix)
    q = result.eigenvector_matrix()

    print("\nEigenvalues:")
    for index, pair in enumerate(result.eigenpairs, 1):
        print(f"  lambda_{index} = {pair.eigenvalue:.10f}")
        print(f"  eigenvector = {pair.eigenvector}")

    print(f"\nJacobi iterations: {result.iterations}")
    print(f"Final off-diagonal residual: {result.residual:.3e}")
    print(f"Orthogonality error: {orthogonality_error(q):.3e}")

    reconstructed = spectral_reconstruction(result)
    print_matrix("Spectral reconstruction Q Lambda Q^T:", reconstructed)

    print(
        "\nReconstruction error:",
        f"{frobenius_error(matrix, reconstructed):.3e}"
    )

    basis = orthonormalize([
        [1.0, 0.0, 0.0],
        [0.0, 1.0, 0.0]
    ])

    vector = [3.0, 4.0, 5.0]
    projected = project_onto_basis(vector, basis)

    print("\nOrthogonal projection:")
    print("  Original vector:", vector)
    print("  Projected vector:", projected)
    print("  Residual:", subtract(vector, projected))

    print_matrix("Projection matrix:", projector(basis))

    print("\nQuadratic form x^T A x:")
    print(f"  {quadratic_form(matrix, vector):.7f}")

    print("\nMatrix square A^2:")
    print_matrix("Spectral matrix power:", spectral_power(result, 2))

    print("\nRunning validation tests...")
    suite = unittest.defaultTestLoader.loadTestsFromTestCase(SpectralTests)
    test_result = unittest.TextTestRunner(verbosity=2).run(suite)

    if not test_result.wasSuccessful():
        raise SystemExit(1)


if __name__ == "__main__":
    main()
