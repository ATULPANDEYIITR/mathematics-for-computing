#!/usr/bin/env python3
"""
Eigenvalues and Eigenvectors
Characteristic Equations, Eigenvectors, and Eigenspaces

A self-contained numerical linear algebra implementation using
Python's standard library.

Features:
- Matrix validation and operations
- Determinants and characteristic polynomials
- Characteristic equations
- Eigenvalue computation for real symmetric matrices
- Jacobi eigenvalue algorithm
- Eigenvector normalization
- Eigenspace computation using Gaussian elimination
- Eigenvalue multiplicity analysis
- Residual and orthogonality validation
- Numerical stability checks
- Reproducible test cases
"""

from __future__ import annotations

import math
from dataclasses import dataclass
from enum import Enum
from typing import Sequence


Matrix = list[list[float]]
Vector = list[float]

EPSILON = 1e-10


class MatrixError(ValueError):
    """Raised when a matrix is invalid."""


class NumericalError(RuntimeError):
    """Raised when a numerical algorithm fails."""


class MatrixProperty(Enum):
    SYMMETRIC = "symmetric"
    NON_SYMMETRIC = "non-symmetric"
    SINGULAR = "singular"
    NON_SINGULAR = "non-singular"


@dataclass(frozen=True)
class EigenPair:
    eigenvalue: float
    eigenvector: tuple[float, ...]
    residual: float
    algebraic_multiplicity: int = 1


@dataclass
class SpectralResult:
    eigenvalues: list[float]
    eigenvectors: Matrix
    characteristic_coefficients: list[float]
    eigenpairs: list[EigenPair]
    converged: bool
    iterations: int


def validate_matrix(matrix: Sequence[Sequence[float]]) -> Matrix:
    if not matrix:
        raise MatrixError("Matrix cannot be empty.")

    n = len(matrix)

    if any(len(row) != n for row in matrix):
        raise MatrixError("Matrix must be square.")

    result = []

    for row in matrix:
        converted = []

        for value in row:
            number = float(value)

            if not math.isfinite(number):
                raise MatrixError("Matrix contains a non-finite value.")

            converted.append(number)

        result.append(converted)

    return result


def identity(n: int) -> Matrix:
    return [
        [1.0 if i == j else 0.0 for j in range(n)]
        for i in range(n)
    ]


def transpose(matrix: Matrix) -> Matrix:
    return [list(row) for row in zip(*matrix)]


def multiply(a: Matrix, b: Matrix) -> Matrix:
    if len(a[0]) != len(b):
        raise MatrixError("Incompatible matrix dimensions.")

    columns = transpose(b)

    return [
        [
            math.fsum(x * y for x, y in zip(row, col))
            for col in columns
        ]
        for row in a
    ]


def matrix_subtract(a: Matrix, b: Matrix) -> Matrix:
    return [
        [x - y for x, y in zip(row_a, row_b)]
        for row_a, row_b in zip(a, b)
    ]


def determinant(matrix: Sequence[Sequence[float]]) -> float:
    """Compute determinant using Gaussian elimination."""
    a = validate_matrix(matrix)
    n = len(a)
    result = 1.0

    for col in range(n):
        pivot = max(
            range(col, n),
            key=lambda row: abs(a[row][col])
        )

        if abs(a[pivot][col]) < EPSILON:
            return 0.0

        if pivot != col:
            a[col], a[pivot] = a[pivot], a[col]
            result *= -1.0

        pivot_value = a[col][col]
        result *= pivot_value

        for row in range(col + 1, n):
            factor = a[row][col] / pivot_value

            for j in range(col + 1, n):
                a[row][j] -= factor * a[col][j]

    return result


def is_symmetric(matrix: Matrix, tolerance: float = EPSILON) -> bool:
    n = len(matrix)

    return all(
        abs(matrix[i][j] - matrix[j][i]) <= tolerance
        for i in range(n)
        for j in range(n)
    )


def characteristic_polynomial(matrix: Matrix) -> list[float]:
    """
    Calculate coefficients of det(lambda I - A).

    Uses the Faddeev-LeVerrier algorithm.

    For an n x n matrix:
    p(lambda) = lambda^n + c1*lambda^(n-1) + ... + cn

    Returns coefficients in descending order.
    """
    a = validate_matrix(matrix)
    n = len(a)

    b = identity(n)
    coefficients = [1.0]

    for k in range(1, n + 1):
        product = multiply(a, b)

        coefficient = -sum(
            product[i][i] for i in range(n)
        ) / k

        coefficients.append(coefficient)

        b = [
            [
                product[i][j] + (
                    coefficient if i == j else 0.0
                )
                for j in range(n)
            ]
            for i in range(n)
        ]

    return coefficients


def evaluate_polynomial(
    coefficients: Sequence[float],
    x: float
) -> float:
    result = 0.0

    for coefficient in coefficients:
        result = result * x + coefficient

    return result


def jacobi_eigendecomposition(
    matrix: Sequence[Sequence[float]],
    tolerance: float = 1e-12,
    max_iterations: int = 10000
) -> tuple[list[float], Matrix, int]:
    """
    Calculate eigenvalues and orthonormal eigenvectors
    of a real symmetric matrix using Jacobi rotations.

    Eigenvectors are returned as columns.
    """
    a = validate_matrix(matrix)
    n = len(a)

    if not is_symmetric(a):
        raise MatrixError(
            "Jacobi algorithm requires a symmetric matrix."
        )

    if tolerance <= 0 or not math.isfinite(tolerance):
        raise ValueError("Tolerance must be finite and positive.")

    if max_iterations < 0:
        raise ValueError("Maximum iterations cannot be negative.")

    vectors = identity(n)

    if n == 1:
        return [a[0][0]], vectors, 0

    for iteration in range(max_iterations + 1):
        p, q = max(
            (
                (i, j)
                for i in range(n)
                for j in range(i + 1, n)
            ),
            key=lambda pair: abs(a[pair[0]][pair[1]])
        )

        if abs(a[p][q]) <= tolerance:
            order = sorted(
                range(n),
                key=lambda i: a[i][i],
                reverse=True
            )

            values = [a[i][i] for i in order]

            sorted_vectors = [
                [vectors[row][col] for col in order]
                for row in range(n)
            ]

            return values, sorted_vectors, iteration

        if iteration == max_iterations:
            break

        tau = (a[q][q] - a[p][p]) / (2.0 * a[p][q])

        t = (
            math.copysign(1.0, tau)
            / (abs(tau) + math.sqrt(1.0 + tau * tau))
        )

        c = 1.0 / math.sqrt(1.0 + t * t)
        s = t * c

        app = a[p][p]
        aqq = a[q][q]
        apq = a[p][q]

        a[p][p] = app - t * apq
        a[q][q] = aqq + t * apq
        a[p][q] = 0.0
        a[q][p] = 0.0

        for k in range(n):
            if k != p and k != q:
                akp = a[k][p]
                akq = a[k][q]

                a[k][p] = c * akp - s * akq
                a[p][k] = a[k][p]

                a[k][q] = s * akp + c * akq
                a[q][k] = a[k][q]

            vkp = vectors[k][p]
            vkq = vectors[k][q]

            vectors[k][p] = c * vkp - s * vkq
            vectors[k][q] = s * vkp + c * vkq

    raise NumericalError(
        f"Jacobi algorithm did not converge after "
        f"{max_iterations} iterations."
    )


def vector_norm(vector: Sequence[float]) -> float:
    return math.sqrt(math.fsum(x * x for x in vector))


def normalize(vector: Sequence[float]) -> Vector:
    norm = vector_norm(vector)

    if norm <= EPSILON:
        raise NumericalError("Cannot normalize a zero vector.")

    return [x / norm for x in vector]


def matrix_vector_product(matrix: Matrix, vector: Vector) -> Vector:
    if len(matrix[0]) != len(vector):
        raise MatrixError("Incompatible matrix and vector dimensions.")

    return [
        math.fsum(x * y for x, y in zip(row, vector))
        for row in matrix
    ]


def eigen_residual(
    matrix: Matrix,
    eigenvalue: float,
    eigenvector: Sequence[float]
) -> float:
    av = matrix_vector_product(matrix, list(eigenvector))

    return math.sqrt(
        math.fsum(
            (av[i] - eigenvalue * eigenvector[i]) ** 2
            for i in range(len(av))
        )
    )


def nullspace(
    matrix: Sequence[Sequence[float]],
    tolerance: float = 1e-9
) -> Matrix:
    """
    Return a basis for the nullspace using reduced row echelon form.

    Each returned vector is represented as a list.
    """
    if not matrix:
        raise MatrixError("Matrix cannot be empty.")

    a = [
        [float(value) for value in row]
        for row in matrix
    ]

    columns = len(a[0])

    if columns == 0 or any(len(row) != columns for row in a):
        raise MatrixError("Invalid matrix dimensions.")

    if any(
        not math.isfinite(value)
        for row in a
        for value in row
    ):
        raise MatrixError("Matrix contains non-finite values.")

    rows = len(a)
    pivot_columns = []
    pivot_row = 0

    for col in range(columns):
        if pivot_row >= rows:
            break

        selected = max(
            range(pivot_row, rows),
            key=lambda r: abs(a[r][col])
        )

        if abs(a[selected][col]) <= tolerance:
            continue

        a[pivot_row], a[selected] = (
            a[selected],
            a[pivot_row]
        )

        pivot = a[pivot_row][col]

        a[pivot_row] = [
            value / pivot for value in a[pivot_row]
        ]

        for row in range(rows):
            if row == pivot_row:
                continue

            factor = a[row][col]

            if abs(factor) > tolerance:
                a[row] = [
                    a[row][j] - factor * a[pivot_row][j]
                    for j in range(columns)
                ]

        pivot_columns.append(col)
        pivot_row += 1

    free_columns = [
        col for col in range(columns)
        if col not in pivot_columns
    ]

    basis = []

    for free_col in free_columns:
        vector = [0.0] * columns
        vector[free_col] = 1.0

        for row, pivot_col in enumerate(pivot_columns):
            vector[pivot_col] = -a[row][free_col]

        basis.append(normalize(vector))

    return basis


def eigenspace(
    matrix: Matrix,
    eigenvalue: float,
    tolerance: float = 1e-9
) -> Matrix:
    """Find the eigenspace ker(A - lambda I)."""
    n = len(matrix)

    shifted = [
        [
            matrix[i][j] - (
                eigenvalue if i == j else 0.0
            )
            for j in range(n)
        ]
        for i in range(n)
    ]

    return nullspace(shifted, tolerance)


def group_eigenvalue_multiplicities(
    eigenvalues: Sequence[float],
    tolerance: float = 1e-8
) -> list[tuple[float, int]]:
    groups = []

    for value in sorted(eigenvalues, reverse=True):
        matched = False

        for index, (existing, count) in enumerate(groups):
            if abs(value - existing) <= tolerance:
                groups[index] = (
                    (existing * count + value) / (count + 1),
                    count + 1
                )
                matched = True
                break

        if not matched:
            groups.append((value, 1))

    return groups


def analyze(matrix: Sequence[Sequence[float]]) -> SpectralResult:
    a = validate_matrix(matrix)

    if not is_symmetric(a):
        raise MatrixError(
            "This spectral analyzer supports real symmetric matrices."
        )

    coefficients = characteristic_polynomial(a)

    eigenvalues, eigenvectors, iterations = (
        jacobi_eigendecomposition(a)
    )

    multiplicities = group_eigenvalue_multiplicities(
        eigenvalues
    )

    pairs = []

    for col, eigenvalue in enumerate(eigenvalues):
        vector = tuple(
            eigenvectors[row][col]
            for row in range(len(a))
        )

        multiplicity = next(
            count
            for value, count in multiplicities
            if abs(value - eigenvalue) <= 1e-8
        )

        residual = eigen_residual(a, eigenvalue, vector)

        pairs.append(
            EigenPair(
                eigenvalue=eigenvalue,
                eigenvector=vector,
                residual=residual,
                algebraic_multiplicity=multiplicity
            )
        )

    return SpectralResult(
        eigenvalues=eigenvalues,
        eigenvectors=eigenvectors,
        characteristic_coefficients=coefficients,
        eigenpairs=pairs,
        converged=True,
        iterations=iterations
    )


def print_analysis(matrix: Matrix, name: str) -> None:
    print(f"\n{'=' * 65}")
    print(name)
    print(f"{'=' * 65}")

    result = analyze(matrix)

    print("\nMatrix:")

    for row in matrix:
        print(" ", [round(value, 6) for value in row])

    print("\nCharacteristic polynomial coefficients:")
    print(result.characteristic_coefficients)

    print("\nCharacteristic equation:")

    n = len(matrix)
    terms = []

    for index, coefficient in enumerate(
        result.characteristic_coefficients
    ):
        power = n - index

        if abs(coefficient) < EPSILON:
            continue

        if power == 0:
            terms.append(f"{coefficient:.6g}")
        elif power == 1:
            terms.append(f"{coefficient:.6g}λ")
        else:
            terms.append(f"{coefficient:.6g}λ^{power}")

    print(" + ".join(terms), "= 0")

    print("\nEigenvalues and eigenvectors:")

    for index, pair in enumerate(result.eigenpairs, start=1):
        print(f"\nEigenpair {index}")
        print(f"  Eigenvalue: {pair.eigenvalue:.10f}")
        print(f"  Eigenvector: {pair.eigenvector}")
        print(f"  Residual: {pair.residual:.3e}")
        print(
            f"  Algebraic multiplicity: "
            f"{pair.algebraic_multiplicity}"
        )

    print("\nEigenspaces:")

    for eigenvalue, multiplicity in group_eigenvalue_multiplicities(
        result.eigenvalues
    ):
        basis = eigenspace(matrix, eigenvalue)

        print(f"  λ = {eigenvalue:.8f}")
        print(f"  Algebraic multiplicity = {multiplicity}")
        print(f"  Geometric multiplicity = {len(basis)}")
        print(f"  Basis = {basis}")

    print(f"\nJacobi iterations: {result.iterations}")

    return


def run_tests() -> None:
    a = [
        [4, 1],
        [1, 3]
    ]

    result = analyze(a)

    assert len(result.eigenvalues) == 2
    assert abs(sum(result.eigenvalues) - 7.0) < 1e-8
    assert abs(
        result.eigenvalues[0] * result.eigenvalues[1] - 11.0
    ) < 1e-8

    for pair in result.eigenpairs:
        assert pair.residual < 1e-8
        assert abs(vector_norm(pair.eigenvector) - 1.0) < 1e-8

    repeated = [
        [5, 0, 0],
        [0, 5, 0],
        [0, 0, 2]
    ]

    repeated_result = analyze(repeated)

    basis = eigenspace(repeated, 5.0)

    assert len(basis) == 2
    assert repeated_result.eigenvalues.count(5.0) == 2

    identity_matrix = [
        [1, 0],
        [0, 1]
    ]

    assert len(eigenspace(identity_matrix, 1.0)) == 2

    assert abs(determinant(a) - 11.0) < 1e-9

    try:
        validate_matrix([[1, 2], [3]])
        raise AssertionError("Invalid matrix was accepted.")
    except MatrixError:
        pass

    try:
        analyze([[1, 2], [3, 4]])
        raise AssertionError("Non-symmetric matrix was accepted.")
    except MatrixError:
        pass

    try:
        validate_matrix([[float("nan")]])
        raise AssertionError("Non-finite input was accepted.")
    except MatrixError:
        pass

    print("\nAll validation tests passed.")


def main() -> None:
    examples = [
        (
            "Two-dimensional symmetric matrix",
            [[4, 1], [1, 3]]
        ),
        (
            "Diagonal matrix with repeated eigenvalues",
            [[5, 0, 0], [0, 5, 0], [0, 0, 2]]
        ),
        (
            "Three-dimensional symmetric matrix",
            [
                [4, 1, 0],
                [1, 3, 1],
                [0, 1, 2]
            ]
        ),
        (
            "Identity matrix",
            [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
        )
    ]

    for name, matrix in examples:
        print_analysis(matrix, name)

    print("\nRunning validation tests...")
    run_tests()


if __name__ == "__main__":
    main()
