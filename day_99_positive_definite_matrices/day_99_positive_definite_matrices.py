
from __future__ import annotations

import json
import math
import random
from dataclasses import dataclass
from enum import Enum
from pathlib import Path
from typing import Sequence


class MatrixError(ValueError):
    """Raised when matrix input violates mathematical requirements."""


class Definiteness(Enum):
    POSITIVE_DEFINITE = "positive_definite"
    POSITIVE_SEMIDEFINITE = "positive_semidefinite"
    INDEFINITE = "indefinite"
    NEGATIVE_DEFINITE = "negative_definite"
    NEGATIVE_SEMIDEFINITE = "negative_semidefinite"


@dataclass
class MatrixAnalysis:
    symmetric: bool
    eigenvalues: list[float]
    determinant: float
    trace: float
    definiteness: Definiteness
    cholesky_available: bool


class Matrix:
    """Dense square matrix with numerical linear algebra operations."""

    def __init__(self, data: Sequence[Sequence[float]], tolerance: float = 1e-10):
        if not data or not all(isinstance(row, (list, tuple)) for row in data):
            raise MatrixError("Matrix must contain nonempty rows.")

        self.n = len(data)

        if any(len(row) != self.n for row in data):
            raise MatrixError("Matrix must be square.")

        if tolerance <= 0 or not math.isfinite(tolerance):
            raise MatrixError("Tolerance must be finite and positive.")

        self.tol = tolerance
        self.data = []

        for row in data:
            converted = []
            for value in row:
                number = float(value)
                if not math.isfinite(number):
                    raise MatrixError("Matrix contains a non-finite value.")
                converted.append(number)
            self.data.append(converted)

    @classmethod
    def identity(cls, n: int) -> Matrix:
        if n <= 0:
            raise MatrixError("Dimension must be positive.")
        return cls([[float(i == j) for j in range(n)] for i in range(n)])

    @classmethod
    def from_json(cls, path: str) -> Matrix:
        with open(path, "r", encoding="utf-8") as file:
            return cls(json.load(file))

    def to_list(self) -> list[list[float]]:
        return [row[:] for row in self.data]

    def transpose(self) -> Matrix:
        return Matrix([
            [self.data[j][i] for j in range(self.n)]
            for i in range(self.n)
        ])

    def is_symmetric(self) -> bool:
        scale = max(1.0, max(abs(x) for row in self.data for x in row))
        return all(
            abs(self.data[i][j] - self.data[j][i]) <= self.tol * scale
            for i in range(self.n)
            for j in range(self.n)
        )

    def add(self, other: Matrix) -> Matrix:
        self._same_dimension(other)
        return Matrix([
            [self.data[i][j] + other.data[i][j] for j in range(self.n)]
            for i in range(self.n)
        ])

    def multiply(self, other: Matrix) -> Matrix:
        self._same_dimension(other)
        return Matrix([
            [
                sum(self.data[i][k] * other.data[k][j] for k in range(self.n))
                for j in range(self.n)
            ]
            for i in range(self.n)
        ])

    def scale(self, factor: float) -> Matrix:
        if not math.isfinite(factor):
            raise MatrixError("Scale factor must be finite.")
        return Matrix([[factor * x for x in row] for row in self.data])

    def _same_dimension(self, other: Matrix) -> None:
        if self.n != other.n:
            raise MatrixError("Matrix dimensions do not match.")

    def quadratic_form(self, vector: Sequence[float]) -> float:
        if len(vector) != self.n:
            raise MatrixError("Vector dimension does not match matrix.")

        v = [float(x) for x in vector]
        if not all(math.isfinite(x) for x in v):
            raise MatrixError("Vector contains non-finite values.")

        result = sum(
            v[i] * self.data[i][j] * v[j]
            for i in range(self.n)
            for j in range(self.n)
        )
        return result

    def determinant(self) -> float:
        a = self.to_list()
        determinant = 1.0

        for i in range(self.n):
            pivot = max(range(i, self.n), key=lambda r: abs(a[r][i]))

            if abs(a[pivot][i]) <= self.tol:
                return 0.0

            if pivot != i:
                a[i], a[pivot] = a[pivot], a[i]
                determinant *= -1

            value = a[i][i]
            determinant *= value

            for r in range(i + 1, self.n):
                factor = a[r][i] / value
                for c in range(i + 1, self.n):
                    a[r][c] -= factor * a[i][c]

        return determinant

    def cholesky(self) -> Matrix:
        """Compute lower triangular L satisfying A = L L^T."""
        if not self.is_symmetric():
            raise MatrixError("Cholesky decomposition requires symmetry.")

        lower = [[0.0] * self.n for _ in range(self.n)]

        for i in range(self.n):
            for j in range(i + 1):
                value = self.data[i][j] - sum(
                    lower[i][k] * lower[j][k] for k in range(j)
                )

                if i == j:
                    if value <= self.tol:
                        raise MatrixError("Matrix is not numerically positive definite.")
                    lower[i][j] = math.sqrt(value)
                else:
                    lower[i][j] = value / lower[j][j]

        return Matrix(lower)

    def solve(self, b: Sequence[float]) -> list[float]:
        """Solve Ax=b using Cholesky decomposition."""
        if len(b) != self.n:
            raise MatrixError("Right-hand side dimension mismatch.")

        lower = self.cholesky().data
        values = [float(x) for x in b]

        if not all(math.isfinite(x) for x in values):
            raise MatrixError("Right-hand side contains non-finite values.")

        y = [0.0] * self.n

        for i in range(self.n):
            y[i] = (
                values[i] - sum(lower[i][j] * y[j] for j in range(i))
            ) / lower[i][i]

        x = [0.0] * self.n

        for i in range(self.n - 1, -1, -1):
            x[i] = (
                y[i] - sum(lower[j][i] * x[j] for j in range(i + 1, self.n))
            ) / lower[i][i]

        return x

    def jacobi_eigenvalues(self, max_iterations: int = 10000) -> list[float]:
        """Approximate eigenvalues of a real symmetric matrix."""
        if not self.is_symmetric():
            raise MatrixError("Eigenvalue analysis requires symmetry.")

        a = self.to_list()
        n = self.n

        for _ in range(max_iterations):
            p, q = 0, 0
            largest = 0.0

            for i in range(n):
                for j in range(i + 1, n):
                    if abs(a[i][j]) > largest:
                        largest = abs(a[i][j])
                        p, q = i, j

            if largest <= self.tol:
                return sorted(a[i][i] for i in range(n))

            if p == q:
                return sorted(a[i][i] for i in range(n))

            angle = 0.5 * math.atan2(
                2.0 * a[p][q], a[q][q] - a[p][p]
            )
            c = math.cos(angle)
            s = math.sin(angle)

            app = a[p][p]
            aqq = a[q][q]
            apq = a[p][q]

            a[p][p] = c*c*app - 2*s*c*apq + s*s*aqq
            a[q][q] = s*s*app + 2*s*c*apq + c*c*aqq
            a[p][q] = a[q][p] = 0.0

            for k in range(n):
                if k != p and k != q:
                    akp = a[k][p]
                    akq = a[k][q]
                    a[k][p] = a[p][k] = c*akp - s*akq
                    a[k][q] = a[q][k] = s*akp + c*akq

        raise MatrixError("Jacobi eigenvalue algorithm did not converge.")

    def analyze(self) -> MatrixAnalysis:
        symmetric = self.is_symmetric()

        if not symmetric:
            raise MatrixError(
                "Positive definiteness classification requires a symmetric matrix."
            )

        eigenvalues = self.jacobi_eigenvalues()
        scale = max(1.0, max(abs(x) for x in eigenvalues))
        threshold = self.tol * scale

        positive = all(x > threshold for x in eigenvalues)
        negative = all(x < -threshold for x in eigenvalues)
        nonnegative = all(x >= -threshold for x in eigenvalues)
        nonpositive = all(x <= threshold for x in eigenvalues)

        if positive:
            classification = Definiteness.POSITIVE_DEFINITE
        elif negative:
            classification = Definiteness.NEGATIVE_DEFINITE
        elif nonnegative:
            classification = Definiteness.POSITIVE_SEMIDEFINITE
        elif nonpositive:
            classification = Definiteness.NEGATIVE_SEMIDEFINITE
        else:
            classification = Definiteness.INDEFINITE

        try:
            self.cholesky()
            cholesky_available = True
        except MatrixError:
            cholesky_available = False

        return MatrixAnalysis(
            symmetric=symmetric,
            eigenvalues=eigenvalues,
            determinant=self.determinant(),
            trace=sum(self.data[i][i] for i in range(self.n)),
            definiteness=classification,
            cholesky_available=cholesky_available,
        )


def covariance_matrix(
    observations: Sequence[Sequence[float]],
) -> Matrix:
    """Calculate unbiased sample covariance using denominator n-1."""
    if len(observations) < 2:
        raise MatrixError("At least two observations are required.")

    dimension = len(observations[0])

    if dimension == 0 or any(len(row) != dimension for row in observations):
        raise MatrixError("Observations must have consistent nonzero dimensions.")

    data = [[float(x) for x in row] for row in observations]

    if not all(math.isfinite(x) for row in data for x in row):
        raise MatrixError("Observations must contain finite numbers.")

    n = len(data)
    means = [
        sum(row[j] for row in data) / n
        for j in range(dimension)
    ]

    covariance = [[0.0] * dimension for _ in range(dimension)]

    for i in range(dimension):
        for j in range(dimension):
            covariance[i][j] = sum(
                (row[i] - means[i]) * (row[j] - means[j])
                for row in data
            ) / (n - 1)

    return Matrix(covariance)


def generate_positive_definite(n: int, seed: int = 42) -> Matrix:
    """Generate A = B B^T + I, guaranteeing positive definiteness."""
    if n <= 0:
        raise MatrixError("Dimension must be positive.")

    rng = random.Random(seed)
    b = [[rng.uniform(-1, 1) for _ in range(n)] for _ in range(n)]
    matrix = Matrix(b).multiply(Matrix(b).transpose())
    return matrix.add(Matrix.identity(n))


def main() -> None:
    print("POSITIVE DEFINITE MATRIX ANALYSIS")

    examples = {
        "Positive definite": [[4, 1], [1, 3]],
        "Positive semidefinite": [[1, 1], [1, 1]],
        "Indefinite": [[1, 2], [2, 1]],
        "Negative definite": [[-4, 0], [0, -2]],
        "Zero matrix": [[0, 0], [0, 0]],
    }

    for name, values in examples.items():
        matrix = Matrix(values)
        result = matrix.analyze()

        print(f"\n{name}")
        print("Eigenvalues:", result.eigenvalues)
        print("Determinant:", round(result.determinant, 6))
        print("Trace:", round(result.trace, 6))
        print("Classification:", result.definiteness.value)
        print("Cholesky available:", result.cholesky_available)

    positive = Matrix([[4, 1], [1, 3]])

    print("\nQuadratic form:")
    print("x =", [2, 3])
    print("x^T A x =", positive.quadratic_form([2, 3]))

    print("\nCholesky decomposition:")
    print(positive.cholesky().to_list())

    print("\nLinear system Ax = b:")
    print("Solution:", positive.solve([1, 2]))

    observations = [
        [10, 20],
        [12, 24],
        [14, 28],
        [16, 32],
        [18, 36],
    ]

    covariance = covariance_matrix(observations)

    print("\nSample covariance matrix:")
    print(covariance.to_list())
    print("Covariance classification:", covariance.analyze().definiteness.value)

    generated = generate_positive_definite(3)
    print("\nGenerated positive definite matrix:")
    print(generated.to_list())

    assert Matrix([[2, 0], [0, 3]]).analyze().definiteness == Definiteness.POSITIVE_DEFINITE
    assert Matrix([[1, 1], [1, 1]]).analyze().definiteness == Definiteness.POSITIVE_SEMIDEFINITE
    assert Matrix([[1, 2], [2, 1]]).analyze().definiteness == Definiteness.INDEFINITE
    assert covariance.is_symmetric()
    assert generated.cholesky() is not None

    try:
        Matrix([[1, 2], [3, 4]]).analyze()
    except MatrixError as exc:
        print("\nExpected validation error:", exc)

    try:
        Matrix([[1, 0], [0, -1]]).cholesky()
    except MatrixError as exc:
        print("Expected Cholesky failure:", exc)


if __name__ == "__main__":
    main()
