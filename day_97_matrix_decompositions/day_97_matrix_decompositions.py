#!/usr/bin/env python3
"""
Matrix Decompositions: LU, QR, and Eigendecomposition.

Pure Python implementation using the standard library.
Includes partial-pivoting LU, Householder QR, symmetric Jacobi
eigendecomposition, linear-system solving, least squares, and validation.
"""

from __future__ import annotations

import json
import math
import argparse
from dataclasses import dataclass
from pathlib import Path
from typing import Sequence


Matrix = list[list[float]]
EPSILON = 1e-12


class MatrixError(Exception):
    """Base exception for matrix operations."""


class DimensionError(MatrixError):
    """Raised when matrix dimensions are incompatible."""


class SingularMatrixError(MatrixError):
    """Raised when a matrix cannot be inverted or factorized."""


class ConvergenceError(MatrixError):
    """Raised when an iterative algorithm fails to converge."""


def validate_matrix(matrix: Sequence[Sequence[float]]) -> Matrix:
    if not isinstance(matrix, (list, tuple)) or not matrix:
        raise DimensionError("Matrix must contain at least one row.")

    if not all(isinstance(row, (list, tuple)) and row for row in matrix):
        raise DimensionError("Every matrix row must be nonempty.")

    columns = len(matrix[0])

    if any(len(row) != columns for row in matrix):
        raise DimensionError("Matrix must be rectangular.")

    result = []

    for row in matrix:
        converted = []
        for value in row:
            if isinstance(value, bool) or not isinstance(value, (int, float)):
                raise MatrixError("Matrix elements must be numeric.")
            number = float(value)
            if not math.isfinite(number):
                raise MatrixError("Matrix elements must be finite.")
            converted.append(number)
        result.append(converted)

    return result


def identity(size: int) -> Matrix:
    return [
        [1.0 if i == j else 0.0 for j in range(size)]
        for i in range(size)
    ]


def transpose(matrix: Matrix) -> Matrix:
    return [list(column) for column in zip(*matrix)]


def multiply(a: Matrix, b: Matrix) -> Matrix:
    a = validate_matrix(a)
    b = validate_matrix(b)

    if len(a[0]) != len(b):
        raise DimensionError("Incompatible multiplication dimensions.")

    bt = transpose(b)

    return [
        [math.fsum(x * y for x, y in zip(row, col)) for col in bt]
        for row in a
    ]


def subtract(a: Matrix, b: Matrix) -> Matrix:
    if len(a) != len(b) or len(a[0]) != len(b[0]):
        raise DimensionError("Matrix dimensions must match.")

    return [
        [x - y for x, y in zip(row_a, row_b)]
        for row_a, row_b in zip(a, b)
    ]


def frobenius_norm(matrix: Matrix) -> float:
    return math.sqrt(math.fsum(x * x for row in matrix for x in row))


def residual(a: Matrix, b: Matrix) -> float:
    return frobenius_norm(subtract(a, b))


def determinant_from_lu(u: Matrix, swaps: int) -> float:
    determinant = -1.0 if swaps % 2 else 1.0
    for i in range(len(u)):
        determinant *= u[i][i]
    return determinant


@dataclass
class LUResult:
    lower: Matrix
    upper: Matrix
    permutation: Matrix
    swaps: int

    @property
    def determinant(self) -> float:
        return determinant_from_lu(self.upper, self.swaps)


@dataclass
class QRResult:
    q: Matrix
    r: Matrix


@dataclass
class EigenResult:
    values: list[float]
    vectors: Matrix
    iterations: int
    converged: bool


def lu_decomposition(matrix: Matrix, tolerance: float = EPSILON) -> LUResult:
    """
    Factorize P*A = L*U using partial pivoting.

    Time complexity: O(n^3).
    Partial pivoting improves numerical stability.
    """
    a = validate_matrix(matrix)

    n = len(a)

    if len(a[0]) != n:
        raise DimensionError("LU decomposition requires a square matrix.")

    u = [row[:] for row in a]
    l = identity(n)
    p = identity(n)
    swaps = 0

    scale = max(abs(x) for row in a for x in row)

    if scale == 0:
        raise SingularMatrixError("Zero matrix is singular.")

    threshold = tolerance * scale

    for k in range(n):
        pivot = max(range(k, n), key=lambda i: abs(u[i][k]))

        if abs(u[pivot][k]) <= threshold:
            raise SingularMatrixError(
                f"Numerically singular pivot at column {k}."
            )

        if pivot != k:
            u[k], u[pivot] = u[pivot], u[k]
            p[k], p[pivot] = p[pivot], p[k]

            for j in range(k):
                l[k][j], l[pivot][j] = l[pivot][j], l[k][j]

            swaps += 1

        for i in range(k + 1, n):
            factor = u[i][k] / u[k][k]
            l[i][k] = factor
            u[i][k] = 0.0

            for j in range(k + 1, n):
                u[i][j] -= factor * u[k][j]

    return LUResult(l, u, p, swaps)


def forward_substitution(l: Matrix, b: Sequence[float]) -> list[float]:
    n = len(l)

    if len(b) != n:
        raise DimensionError("Right-hand side dimension mismatch.")

    result = [0.0] * n

    for i in range(n):
        if abs(l[i][i]) <= EPSILON:
            raise SingularMatrixError("Zero diagonal in lower matrix.")

        result[i] = (
            b[i] - math.fsum(l[i][j] * result[j] for j in range(i))
        ) / l[i][i]

    return result


def backward_substitution(u: Matrix, b: Sequence[float]) -> list[float]:
    n = len(u)

    if len(b) != n:
        raise DimensionError("Right-hand side dimension mismatch.")

    result = [0.0] * n

    for i in range(n - 1, -1, -1):
        if abs(u[i][i]) <= EPSILON:
            raise SingularMatrixError("Zero diagonal in upper matrix.")

        result[i] = (
            b[i] - math.fsum(u[i][j] * result[j] for j in range(i + 1, n))
        ) / u[i][i]

    return result


def lu_solve(matrix: Matrix, b: Sequence[float]) -> list[float]:
    result = lu_decomposition(matrix)

    permuted_b = [
        math.fsum(result.permutation[i][j] * b[j] for j in range(len(b)))
        for i in range(len(b))
    ]

    y = forward_substitution(result.lower, permuted_b)
    return backward_substitution(result.upper, y)


def qr_decomposition(matrix: Matrix) -> QRResult:
    """
    Householder QR decomposition for m >= n.

    A = Q*R, where Q is orthogonal and R is upper triangular.
    Time complexity: O(m*n^2).
    """
    a = validate_matrix(matrix)
    m, n = len(a), len(a[0])

    if m < n:
        raise DimensionError("Householder QR requires rows >= columns.")

    r = [row[:] for row in a]
    q = identity(m)

    for k in range(n):
        x = [r[i][k] for i in range(k, m)]
        norm_x = math.sqrt(math.fsum(v * v for v in x))

        if norm_x <= EPSILON:
            continue

        alpha = -math.copysign(norm_x, x[0] if x[0] != 0 else 1.0)

        v = x[:]
        v[0] -= alpha

        norm_v = math.sqrt(math.fsum(value * value for value in v))

        if norm_v <= EPSILON:
            continue

        v = [value / norm_v for value in v]

        # Apply the Householder reflector to R.
        for j in range(k, n):
            projection = 2.0 * math.fsum(
                v[i - k] * r[i][j] for i in range(k, m)
            )

            for i in range(k, m):
                r[i][j] -= projection * v[i - k]

        # Accumulate Q by right multiplication with the reflector.
        for i in range(m):
            projection = 2.0 * math.fsum(
                q[i][j] * v[j - k] for j in range(k, m)
            )

            for j in range(k, m):
                q[i][j] -= projection * v[j - k]

    return QRResult(q, r)


def qr_least_squares(matrix: Matrix, b: Sequence[float]) -> list[float]:
    """Solve an overdetermined full-column-rank least-squares problem."""
    a = validate_matrix(matrix)
    m, n = len(a), len(a[0])

    if m < n or len(b) != m:
        raise DimensionError("Invalid least-squares dimensions.")

    result = qr_decomposition(a)
    qt_b = [
        math.fsum(result.q[j][i] * b[j] for j in range(m))
        for i in range(n)
    ]

    r = [row[:n] for row in result.r[:n]]

    return backward_substitution(r, qt_b)


def is_symmetric(matrix: Matrix, tolerance: float = 1e-10) -> bool:
    n = len(matrix)

    if any(len(row) != n for row in matrix):
        return False

    scale = max(1.0, max(abs(x) for row in matrix for x in row))

    return all(
        abs(matrix[i][j] - matrix[j][i]) <= tolerance * scale
        for i in range(n)
        for j in range(i + 1, n)
    )


def eigen_decomposition(
    matrix: Matrix,
    tolerance: float = 1e-10,
    max_iterations: int = 10000
) -> EigenResult:
    """
    Symmetric eigendecomposition using Jacobi rotations.

    A = V*D*V.T

    Eigenvalues are sorted in descending order.
    Eigenvectors are stored as columns of V.
    Time complexity: O(n^3) per iteration.
    """
    a = validate_matrix(matrix)
    n = len(a)

    if len(a[0]) != n:
        raise DimensionError("Eigendecomposition requires a square matrix.")

    if not is_symmetric(a):
        raise MatrixError("Jacobi implementation requires symmetry.")

    if tolerance <= 0 or max_iterations <= 0:
        raise ValueError("Tolerance and iteration limit must be positive.")

    v = identity(n)

    if n == 1:
        return EigenResult([a[0][0]], v, 0, True)

    scale = max(1.0, max(abs(x) for row in a for x in row))

    for iteration in range(max_iterations):
        p, q = max(
            ((i, j) for i in range(n) for j in range(i + 1, n)),
            key=lambda pair: abs(a[pair[0]][pair[1]])
        )

        if abs(a[p][q]) <= tolerance * scale:
            order = sorted(range(n), key=lambda i: a[i][i], reverse=True)
            values = [a[i][i] for i in order]
            vectors = [
                [v[row][column] for column in order]
                for row in range(n)
            ]

            return EigenResult(values, vectors, iteration, True)

        tau = (a[q][q] - a[p][p]) / (2.0 * a[p][q])

        t = math.copysign(1.0, tau) / (
            abs(tau) + math.sqrt(1.0 + tau * tau)
        ) if tau != 0 else 1.0

        c = 1.0 / math.sqrt(1.0 + t * t)
        s = t * c

        app = a[p][p]
        aqq = a[q][q]
        apq = a[p][q]

        a[p][p] = app - t * apq
        a[q][q] = aqq + t * apq
        a[p][q] = a[q][p] = 0.0

        for k in range(n):
            if k != p and k != q:
                akp = a[k][p]
                akq = a[k][q]

                a[k][p] = a[p][k] = c * akp - s * akq
                a[k][q] = a[q][k] = s * akp + c * akq

            vkp = v[k][p]
            vkq = v[k][q]

            v[k][p] = c * vkp - s * vkq
            v[k][q] = s * vkp + c * vkq

    raise ConvergenceError(
        f"Jacobi iteration did not converge after {max_iterations} iterations."
    )


def matrix_power_spectral_radius(result: EigenResult) -> float:
    return max(abs(value) for value in result.values)


def run_tests() -> None:
    a = [[4, 3], [6, 3]]

    lu = lu_decomposition(a)

    assert residual(
        multiply(lu.permutation, a),
        multiply(lu.lower, lu.upper)
    ) < 1e-9

    assert abs(lu.determinant + 6.0) < 1e-9

    solution = lu_solve(a, [10, 12])
    assert max(abs(x - y) for x, y in zip(solution, [1.0, 2.0])) < 1e-9

    rectangular = [
        [1, 1],
        [1, 2],
        [1, 3]
    ]

    qr = qr_decomposition(rectangular)

    assert residual(
        rectangular,
        multiply(qr.q, qr.r)
    ) < 1e-9

    assert residual(
        multiply(transpose(qr.q), qr.q),
        identity(3)
    ) < 1e-9

    least_squares = qr_least_squares(
        rectangular, [1, 2, 2]
    )

    assert abs(least_squares[0] - 2 / 3) < 1e-9
    assert abs(least_squares[1] - 0.5) < 1e-9

    symmetric = [
        [4, 1],
        [1, 3]
    ]

    eigen = eigen_decomposition(symmetric)

    diagonal = [
        [eigen.values[i] if i == j else 0.0 for j in range(2)]
        for i in range(2)
    ]

    assert residual(
        symmetric,
        multiply(multiply(eigen.vectors, diagonal), transpose(eigen.vectors))
    ) < 1e-8

    assert residual(
        multiply(transpose(eigen.vectors), eigen.vectors),
        identity(2)
    ) < 1e-8

    assert abs(
        sum(eigen.values) - 7.0
    ) < 1e-9

    try:
        lu_decomposition([[1, 2], [2, 4]])
        raise AssertionError("Singular matrix was not rejected.")
    except SingularMatrixError:
        pass

    try:
        eigen_decomposition([[1, 2], [0, 1]])
        raise AssertionError("Nonsymmetric matrix was not rejected.")
    except MatrixError:
        pass

    print("All numerical validation tests passed.")


def demonstration() -> dict:
    a = [[4, 3], [6, 3]]

    lu = lu_decomposition(a)

    rectangular = [[1, 1], [1, 2], [1, 3]]
    qr = qr_decomposition(rectangular)

    symmetric = [[4, 1], [1, 3]]
    eigen = eigen_decomposition(symmetric)

    report = {
        "LU": {
            "P": lu.permutation,
            "L": lu.lower,
            "U": lu.upper,
            "determinant": lu.determinant,
            "solution": lu_solve(a, [10, 12])
        },
        "QR": {
            "Q": qr.q,
            "R": qr.r,
            "least_squares_solution": qr_least_squares(
                rectangular, [1, 2, 2]
            )
        },
        "Eigendecomposition": {
            "eigenvalues": eigen.values,
            "eigenvectors": eigen.vectors,
            "iterations": eigen.iterations,
            "spectral_radius": matrix_power_spectral_radius(eigen)
        }
    }

    return report


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Matrix decomposition laboratory."
    )

    parser.add_argument(
        "--output",
        type=Path,
        help="Optional JSON report destination."
    )

    parser.add_argument(
        "--test",
        action="store_true",
        help="Run numerical validation tests."
    )

    args = parser.parse_args()

    if args.test:
        run_tests()

    report = demonstration()
    output = json.dumps(report, indent=2)

    if args.output:
        # Write to a temporary file first to avoid partial reports.
        temporary = args.output.with_suffix(args.output.suffix + ".tmp")
        try:
            temporary.write_text(output + "\n", encoding="utf-8")
            temporary.replace(args.output)
        except OSError:
            temporary.unlink(missing_ok=True)
            raise
        print(f"Report saved to {args.output}")
    else:
        print(output)


if __name__ == "__main__":
    main()
