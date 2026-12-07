#!/usr/bin/env python3
"""
Singular Value Decomposition (SVD)
Low-rank approximation and dimensionality reduction.

Pure Python implementation using the Jacobi eigenvalue algorithm.
No external dependencies required.
"""

from __future__ import annotations

import argparse
import csv
import json
import math
import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Sequence


Matrix = list[list[float]]


class SVDException(Exception):
    """Base exception for SVD operations."""


class MatrixValidationError(SVDException):
    """Invalid matrix dimensions or values."""


class ConvergenceError(SVDException):
    """Numerical algorithm did not converge."""


def validate_matrix(matrix: Sequence[Sequence[float]]) -> Matrix:
    if not matrix:
        raise MatrixValidationError("Matrix cannot be empty.")

    rows = len(matrix)
    cols = len(matrix[0])

    if cols == 0:
        raise MatrixValidationError("Matrix cannot have zero columns.")

    result = []

    for row in matrix:
        if len(row) != cols:
            raise MatrixValidationError("Matrix must be rectangular.")

        converted = []

        for value in row:
            number = float(value)

            if not math.isfinite(number):
                raise MatrixValidationError(
                    "Matrix values must be finite."
                )

            converted.append(number)

        result.append(converted)

    return result


def transpose(matrix: Matrix) -> Matrix:
    return [list(column) for column in zip(*matrix)]


def multiply(a: Matrix, b: Matrix) -> Matrix:
    if not a or not b or len(a[0]) != len(b):
        raise MatrixValidationError("Incompatible matrix dimensions.")

    bt = transpose(b)

    return [
        [
            math.fsum(x * y for x, y in zip(row, column))
            for column in bt
        ]
        for row in a
    ]


def identity(size: int) -> Matrix:
    return [
        [1.0 if i == j else 0.0 for j in range(size)]
        for i in range(size)
    ]


def frobenius_norm(matrix: Matrix) -> float:
    return math.sqrt(
        math.fsum(value * value for row in matrix for value in row)
    )


def jacobi_eigen(
    matrix: Matrix,
    tolerance: float = 1e-12,
    max_iterations: int = 10000,
) -> tuple[list[float], Matrix]:
    """
    Find eigenvalues and eigenvectors of a real symmetric matrix.

    Returns eigenvalues and an eigenvector matrix whose columns
    correspond to the eigenvalues.
    """

    n = len(matrix)

    if any(len(row) != n for row in matrix):
        raise MatrixValidationError("Expected a square matrix.")

    a = [row[:] for row in matrix]
    vectors = identity(n)

    for i in range(n):
        for j in range(i + 1, n):
            if abs(a[i][j] - a[j][i]) > tolerance * max(
                1.0, abs(a[i][j]), abs(a[j][i])
            ):
                raise MatrixValidationError(
                    "Jacobi algorithm requires a symmetric matrix."
                )

            a[i][j] = a[j][i] = (a[i][j] + a[j][i]) / 2.0

    scale = max(
        (abs(value) for row in a for value in row),
        default=0.0,
    )

    if scale == 0.0:
        return [0.0] * n, vectors

    for _ in range(max_iterations):
        p, q = max(
            (
                (i, j)
                for i in range(n)
                for j in range(i + 1, n)
            ),
            key=lambda pair: abs(a[pair[0]][pair[1]]),
            default=(0, 0),
        )

        if n == 1 or abs(a[p][q]) <= tolerance * scale:
            break

        app = a[p][p]
        aqq = a[q][q]
        apq = a[p][q]

        tau = (aqq - app) / (2.0 * apq)

        t = math.copysign(
            1.0 / (abs(tau) + math.sqrt(1.0 + tau * tau)),
            tau,
        )

        c = 1.0 / math.sqrt(1.0 + t * t)
        s = t * c

        a[p][p] = app - t * apq
        a[q][q] = aqq + t * apq
        a[p][q] = a[q][p] = 0.0

        for k in range(n):
            if k != p and k != q:
                akp = a[k][p]
                akq = a[k][q]

                a[k][p] = a[p][k] = c * akp - s * akq
                a[k][q] = a[q][k] = s * akp + c * akq

            vkp = vectors[k][p]
            vkq = vectors[k][q]

            vectors[k][p] = c * vkp - s * vkq
            vectors[k][q] = s * vkp + c * vkq
    else:
        raise ConvergenceError("Jacobi eigenvalue iteration failed.")

    eigenvalues = [a[i][i] for i in range(n)]

    order = sorted(
        range(n),
        key=lambda i: eigenvalues[i],
        reverse=True,
    )

    return (
        [eigenvalues[i] for i in order],
        [
            [vectors[row][i] for i in order]
            for row in range(n)
        ],
    )


@dataclass
class SVDResult:
    u: Matrix
    singular_values: list[float]
    vt: Matrix
    original_shape: tuple[int, int]
    numerical_rank: int
    tolerance: float

    def reconstruct(self, k: int | None = None) -> Matrix:
        rank = len(self.singular_values)

        if k is None:
            k = rank

        if not 0 <= k <= rank:
            raise ValueError("Invalid approximation rank.")

        result = []

        for i in range(self.original_shape[0]):
            row = []

            for j in range(self.original_shape[1]):
                value = math.fsum(
                    self.u[i][component]
                    * self.singular_values[component]
                    * self.vt[component][j]
                    for component in range(k)
                )

                row.append(value)

            result.append(row)

        return result

    def explained_variance_ratio(self) -> list[float]:
        total = math.fsum(
            value * value for value in self.singular_values
        )

        if total == 0:
            return [0.0] * len(self.singular_values)

        return [
            value * value / total
            for value in self.singular_values
        ]

    def cumulative_variance(self) -> list[float]:
        total = 0.0
        result = []

        for value in self.explained_variance_ratio():
            total += value
            result.append(total)

        return result

    def select_components(self, variance_threshold: float) -> int:
        if not 0 < variance_threshold <= 1:
            raise ValueError("Threshold must be between 0 and 1.")

        cumulative = self.cumulative_variance()

        for index, value in enumerate(cumulative, start=1):
            if value >= variance_threshold:
                return index

        return len(cumulative)

    def reconstruction_error(
        self,
        original: Matrix,
        k: int | None = None,
    ) -> float:
        reconstructed = self.reconstruct(k)

        difference = [
            [
                original[i][j] - reconstructed[i][j]
                for j in range(len(original[0]))
            ]
            for i in range(len(original))
        ]

        return frobenius_norm(difference)


def svd(
    matrix: Sequence[Sequence[float]],
    relative_tolerance: float = 1e-10,
) -> SVDResult:
    """
    Compute A = U * Sigma * V^T.

    Uses the symmetric eigenvalue problem A^T A.
    This implementation is intended for educational and
    moderate-sized matrices, not production numerical computing.
    """

    a = validate_matrix(matrix)

    if relative_tolerance <= 0:
        raise ValueError("Tolerance must be positive.")

    m = len(a)
    n = len(a[0])

    # The Gram matrix contains pairwise column dot products.
    gram = multiply(transpose(a), a)

    eigenvalues, eigenvectors = jacobi_eigen(gram)

    largest = max(
        (math.sqrt(max(value, 0.0)) for value in eigenvalues),
        default=0.0,
    )

    threshold = relative_tolerance * largest

    singular_values = []
    u_columns = []
    v_columns = []

    for index, eigenvalue in enumerate(eigenvalues):
        # Small negative eigenvalues can occur from roundoff.
        singular = math.sqrt(max(0.0, eigenvalue))

        if singular <= threshold:
            continue

        v = [
            eigenvectors[row][index]
            for row in range(n)
        ]

        # Canonicalize signs for reproducible presentation.
        pivot = max(range(n), key=lambda j: abs(v[j]))

        if v[pivot] < 0:
            v = [-value for value in v]

        u = [
            math.fsum(a[i][j] * v[j] for j in range(n))
            / singular
            for i in range(m)
        ]

        singular_values.append(singular)
        u_columns.append(u)
        v_columns.append(v)

    rank = len(singular_values)

    u_matrix = [
        [u_columns[j][i] for j in range(rank)]
        for i in range(m)
    ]

    vt_matrix = transpose(v_columns) if v_columns else []

    return SVDResult(
        u=u_matrix,
        singular_values=singular_values,
        vt=vt_matrix,
        original_shape=(m, n),
        numerical_rank=rank,
        tolerance=threshold,
    )


def load_csv(path: Path) -> Matrix:
    with path.open("r", newline="", encoding="utf-8") as file:
        reader = csv.reader(file)
        rows = []

        for line_number, row in enumerate(reader, start=1):
            if not row:
                continue

            try:
                rows.append([float(value.strip()) for value in row])
            except ValueError as error:
                raise MatrixValidationError(
                    f"Invalid numeric value at CSV line {line_number}."
                ) from error

    return validate_matrix(rows)


def run_tests() -> None:
    sample = [
        [1.0, 0.0],
        [0.0, 2.0],
        [0.0, 0.0],
    ]

    result = svd(sample)

    assert result.numerical_rank == 2
    assert abs(result.singular_values[0] - 2.0) < 1e-8
    assert abs(result.singular_values[1] - 1.0) < 1e-8
    assert result.reconstruction_error(sample) < 1e-8

    zero = svd([[0.0, 0.0], [0.0, 0.0]])
    assert zero.numerical_rank == 0

    low_rank = svd([[1.0, 2.0], [2.0, 4.0]])
    assert low_rank.numerical_rank == 1

    assert result.select_components(0.99) == 2

    try:
        validate_matrix([[1, 2], [3]])
        raise AssertionError("Ragged matrix was accepted.")
    except MatrixValidationError:
        pass

    print("All tests passed.")


def main() -> None:
    parser = argparse.ArgumentParser(
        description="SVD, low-rank approximation and dimensionality reduction."
    )

    parser.add_argument(
        "--csv",
        type=Path,
        help="Optional CSV file containing a numeric matrix.",
    )

    parser.add_argument(
        "--rank",
        type=int,
        default=1,
        help="Number of components for low-rank approximation.",
    )

    parser.add_argument(
        "--variance",
        type=float,
        default=0.95,
        help="Cumulative explained variance target.",
    )

    parser.add_argument(
        "--test",
        action="store_true",
        help="Run built-in validation tests.",
    )

    args = parser.parse_args()

    if args.test:
        run_tests()
        return

    matrix = load_csv(args.csv) if args.csv else [
        [4.0, 0.0, 0.0],
        [0.0, 3.0, 0.0],
        [0.0, 0.0, 1.0],
        [4.0, 0.0, 0.0],
    ]

    result = svd(matrix)

    if not 0 <= args.rank <= result.numerical_rank:
        raise ValueError(
            f"Rank must be between 0 and {result.numerical_rank}."
        )

    selected = result.select_components(args.variance)

    report = {
        "original_shape": result.original_shape,
        "numerical_rank": result.numerical_rank,
        "singular_values": result.singular_values,
        "explained_variance_ratio": result.explained_variance_ratio(),
        "cumulative_variance": result.cumulative_variance(),
        "components_for_variance_target": selected,
        "requested_rank": args.rank,
        "rank_k_approximation": result.reconstruct(args.rank),
        "rank_k_reconstruction_error": result.reconstruction_error(
            matrix, args.rank
        ),
        "full_reconstruction_error": result.reconstruction_error(matrix),
        "U": result.u,
        "V_transpose": result.vt,
    }

    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    try:
        main()
    except (SVDException, ValueError, OSError) as error:
        print(f"Error: {error}", file=sys.stderr)
        sys.exit(1)
