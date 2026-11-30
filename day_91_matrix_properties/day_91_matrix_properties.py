from __future__ import annotations

from dataclasses import dataclass
from enum import Enum
from typing import Iterable, Sequence
import json
import math
import random


class MatrixError(Exception):
    """Raised when a matrix operation violates mathematical constraints."""


class MatrixProperty(Enum):
    IDENTITY = "identity"
    INVERSE = "inverse"
    DIAGONAL = "diagonal"
    SYMMETRIC = "symmetric"
    UPPER_TRIANGULAR = "upper_triangular"
    LOWER_TRIANGULAR = "lower_triangular"
    SPARSE = "sparse"


@dataclass(frozen=True)
class MatrixAnalysis:
    rows: int
    columns: int
    rank: int
    determinant: float | None
    trace: float | None
    properties: tuple[str, ...]
    nonzero_count: int
    sparsity: float


class Matrix:
    """Dense matrix implementation using Python standard-library features."""

    EPSILON = 1e-10

    def __init__(self, values: Sequence[Sequence[float]]):
        if not values:
            raise MatrixError("A matrix must contain at least one row.")

        if not values[0]:
            raise MatrixError("A matrix must contain at least one column.")

        width = len(values[0])

        if any(len(row) != width for row in values):
            raise MatrixError("Matrix rows must have equal lengths.")

        self._data = []

        for row in values:
            converted = []

            for value in row:
                if isinstance(value, bool) or not isinstance(value, (int, float)):
                    raise MatrixError("Matrix entries must be numeric.")

                number = float(value)

                if not math.isfinite(number):
                    raise MatrixError("Matrix entries must be finite.")

                converted.append(number)

            self._data.append(converted)

        self.rows = len(self._data)
        self.columns = width

    @classmethod
    def zeros(cls, rows: int, columns: int) -> Matrix:
        cls._validate_dimensions(rows, columns)
        return cls([[0.0] * columns for _ in range(rows)])

    @classmethod
    def identity(cls, size: int) -> Matrix:
        cls._validate_dimensions(size, size)
        result = cls.zeros(size, size)

        for index in range(size):
            result._data[index][index] = 1.0

        return result

    @classmethod
    def diagonal(cls, values: Sequence[float]) -> Matrix:
        if not values:
            raise MatrixError("Diagonal requires at least one value.")

        result = cls.zeros(len(values), len(values))

        for index, value in enumerate(values):
            result._data[index][index] = float(value)

        return result

    @staticmethod
    def _validate_dimensions(rows: int, columns: int) -> None:
        if (
            isinstance(rows, bool)
            or isinstance(columns, bool)
            or not isinstance(rows, int)
            or not isinstance(columns, int)
            or rows <= 0
            or columns <= 0
        ):
            raise MatrixError("Dimensions must be positive integers.")

    def to_list(self) -> list[list[float]]:
        return [row.copy() for row in self._data]

    def __getitem__(self, index: int) -> list[float]:
        return self._data[index].copy()

    def __repr__(self) -> str:
        return json.dumps(self._data, indent=2)

    def _require_same_shape(self, other: Matrix) -> None:
        if self.rows != other.rows or self.columns != other.columns:
            raise MatrixError("Matrix dimensions must match.")

    def _require_square(self) -> None:
        if self.rows != self.columns:
            raise MatrixError("Operation requires a square matrix.")

    def add(self, other: Matrix) -> Matrix:
        self._require_same_shape(other)

        return Matrix([
            [
                self._data[i][j] + other._data[i][j]
                for j in range(self.columns)
            ]
            for i in range(self.rows)
        ])

    def subtract(self, other: Matrix) -> Matrix:
        self._require_same_shape(other)

        return Matrix([
            [
                self._data[i][j] - other._data[i][j]
                for j in range(self.columns)
            ]
            for i in range(self.rows)
        ])

    def scalar_multiply(self, scalar: float) -> Matrix:
        if not math.isfinite(scalar):
            raise MatrixError("Scalar must be finite.")

        return Matrix([
            [value * scalar for value in row]
            for row in self._data
        ])

    def multiply(self, other: Matrix) -> Matrix:
        if self.columns != other.rows:
            raise MatrixError("Incompatible dimensions for multiplication.")

        result = Matrix.zeros(self.rows, other.columns)

        # The i-k-j ordering reuses each left-hand value across a row.
        for i in range(self.rows):
            for k in range(self.columns):
                value = self._data[i][k]

                if abs(value) <= self.EPSILON:
                    continue

                for j in range(other.columns):
                    result._data[i][j] += value * other._data[k][j]

        return result

    def transpose(self) -> Matrix:
        return Matrix([
            [self._data[i][j] for i in range(self.rows)]
            for j in range(self.columns)
        ])

    def is_square(self) -> bool:
        return self.rows == self.columns

    def is_identity(self) -> bool:
        if not self.is_square():
            return False

        for i in range(self.rows):
            for j in range(self.columns):
                expected = 1.0 if i == j else 0.0

                if abs(self._data[i][j] - expected) > self.EPSILON:
                    return False

        return True

    def is_diagonal(self) -> bool:
        if not self.is_square():
            return False

        return all(
            abs(self._data[i][j]) <= self.EPSILON
            for i in range(self.rows)
            for j in range(self.columns)
            if i != j
        )

    def is_symmetric(self) -> bool:
        if not self.is_square():
            return False

        return all(
            abs(self._data[i][j] - self._data[j][i]) <= self.EPSILON
            for i in range(self.rows)
            for j in range(i + 1, self.columns)
        )

    def is_upper_triangular(self) -> bool:
        if not self.is_square():
            return False

        return all(
            abs(self._data[i][j]) <= self.EPSILON
            for i in range(self.rows)
            for j in range(i)
        )

    def is_lower_triangular(self) -> bool:
        if not self.is_square():
            return False

        return all(
            abs(self._data[i][j]) <= self.EPSILON
            for i in range(self.rows)
            for j in range(i + 1, self.columns)
        )

    def nonzero_count(self) -> int:
        return sum(
            abs(value) > self.EPSILON
            for row in self._data
            for value in row
        )

    def sparsity(self) -> float:
        total = self.rows * self.columns
        return 1.0 - self.nonzero_count() / total

    def is_sparse(self, threshold: float = 0.5) -> bool:
        if not 0.0 <= threshold <= 1.0:
            raise MatrixError("Sparsity threshold must be between 0 and 1.")

        return self.sparsity() >= threshold

    def trace(self) -> float:
        self._require_square()

        return sum(self._data[i][i] for i in range(self.rows))

    def determinant(self) -> float:
        self._require_square()

        # Gaussian elimination with partial pivoting.
        data = self.to_list()
        determinant = 1.0
        n = self.rows

        for column in range(n):
            pivot = max(
                range(column, n),
                key=lambda row: abs(data[row][column])
            )

            if abs(data[pivot][column]) <= self.EPSILON:
                return 0.0

            if pivot != column:
                data[column], data[pivot] = data[pivot], data[column]
                determinant *= -1.0

            pivot_value = data[column][column]
            determinant *= pivot_value

            for row in range(column + 1, n):
                factor = data[row][column] / pivot_value

                for j in range(column + 1, n):
                    data[row][j] -= factor * data[column][j]

                data[row][column] = 0.0

        return determinant

    def rank(self) -> int:
        data = self.to_list()
        rows, columns = self.rows, self.columns
        pivot_row = 0

        for column in range(columns):
            if pivot_row >= rows:
                break

            selected = max(
                range(pivot_row, rows),
                key=lambda row: abs(data[row][column])
            )

            if abs(data[selected][column]) <= self.EPSILON:
                continue

            data[pivot_row], data[selected] = (
                data[selected], data[pivot_row]
            )

            pivot = data[pivot_row][column]

            for row in range(pivot_row + 1, rows):
                factor = data[row][column] / pivot

                for j in range(column, columns):
                    data[row][j] -= factor * data[pivot_row][j]

            pivot_row += 1

        return pivot_row

    def inverse(self) -> Matrix:
        self._require_square()

        n = self.rows
        left = self.to_list()
        right = Matrix.identity(n).to_list()

        # Gauss-Jordan elimination transforms A into I and I into A^-1.
        for column in range(n):
            pivot_row = max(
                range(column, n),
                key=lambda row: abs(left[row][column])
            )

            if abs(left[pivot_row][column]) <= self.EPSILON:
                raise MatrixError("Singular matrix has no inverse.")

            left[column], left[pivot_row] = (
                left[pivot_row], left[column]
            )
            right[column], right[pivot_row] = (
                right[pivot_row], right[column]
            )

            pivot = left[column][column]

            left[column] = [value / pivot for value in left[column]]
            right[column] = [value / pivot for value in right[column]]

            for row in range(n):
                if row == column:
                    continue

                factor = left[row][column]

                for j in range(n):
                    left[row][j] -= factor * left[column][j]
                    right[row][j] -= factor * right[column][j]

        return Matrix(right)

    def properties(self) -> set[MatrixProperty]:
        properties = set()

        if self.is_identity():
            properties.add(MatrixProperty.IDENTITY)

        if self.is_diagonal():
            properties.add(MatrixProperty.DIAGONAL)

        if self.is_symmetric():
            properties.add(MatrixProperty.SYMMETRIC)

        if self.is_upper_triangular():
            properties.add(MatrixProperty.UPPER_TRIANGULAR)

        if self.is_lower_triangular():
            properties.add(MatrixProperty.LOWER_TRIANGULAR)

        if self.is_sparse():
            properties.add(MatrixProperty.SPARSE)

        if self.is_square() and abs(self.determinant()) > self.EPSILON:
            properties.add(MatrixProperty.INVERSE)

        return properties

    def analyze(self) -> MatrixAnalysis:
        properties = tuple(sorted(
            item.value for item in self.properties()
        ))

        return MatrixAnalysis(
            rows=self.rows,
            columns=self.columns,
            rank=self.rank(),
            determinant=self.determinant() if self.is_square() else None,
            trace=self.trace() if self.is_square() else None,
            properties=properties,
            nonzero_count=self.nonzero_count(),
            sparsity=self.sparsity()
        )

    def solve(self, vector: Sequence[float]) -> list[float]:
        self._require_square()

        if len(vector) != self.rows:
            raise MatrixError("Vector dimension does not match matrix.")

        if any(not math.isfinite(float(value)) for value in vector):
            raise MatrixError("Vector entries must be finite.")

        solution = self.inverse().multiply(
            Matrix([[float(value)] for value in vector])
        )

        return [solution._data[i][0] for i in range(self.rows)]


class SparseMatrix:
    """Dictionary-based sparse matrix storing only nonzero elements."""

    def __init__(self, rows: int, columns: int):
        Matrix._validate_dimensions(rows, columns)
        self.rows = rows
        self.columns = columns
        self._entries: dict[tuple[int, int], float] = {}

    def set(self, row: int, column: int, value: float) -> None:
        if not (0 <= row < self.rows and 0 <= column < self.columns):
            raise MatrixError("Sparse matrix index out of bounds.")

        if not math.isfinite(value):
            raise MatrixError("Sparse matrix values must be finite.")

        key = (row, column)

        if abs(value) <= Matrix.EPSILON:
            self._entries.pop(key, None)
        else:
            self._entries[key] = float(value)

    def get(self, row: int, column: int) -> float:
        if not (0 <= row < self.rows and 0 <= column < self.columns):
            raise MatrixError("Sparse matrix index out of bounds.")

        return self._entries.get((row, column), 0.0)

    def multiply_vector(self, vector: Sequence[float]) -> list[float]:
        if len(vector) != self.columns:
            raise MatrixError("Vector dimension mismatch.")

        if any(not math.isfinite(float(x)) for x in vector):
            raise MatrixError("Vector values must be finite.")

        result = [0.0] * self.rows

        for (row, column), value in self._entries.items():
            result[row] += value * vector[column]

        return result

    def to_dense(self) -> Matrix:
        result = Matrix.zeros(self.rows, self.columns)

        for (row, column), value in self._entries.items():
            result._data[row][column] = value

        return result

    @property
    def stored_elements(self) -> int:
        return len(self._entries)

    def sparsity(self) -> float:
        return 1.0 - self.stored_elements / (self.rows * self.columns)


def demonstrate() -> None:
    matrices = {
        "Identity": Matrix.identity(3),
        "Diagonal": Matrix.diagonal([4, 5, 6]),
        "Symmetric": Matrix([
            [4, 2, 1],
            [2, 5, 3],
            [1, 3, 6]
        ]),
        "Upper triangular": Matrix([
            [2, 3, 4],
            [0, 5, 6],
            [0, 0, 7]
        ]),
        "Lower triangular": Matrix([
            [2, 0, 0],
            [3, 5, 0],
            [4, 6, 7]
        ]),
        "Sparse": Matrix([
            [1, 0, 0],
            [0, 0, 2],
            [0, 0, 0]
        ])
    }

    print("MATRIX PROPERTY ANALYSIS")

    for name, matrix in matrices.items():
        print(f"\n{name}")
        print(matrix)
        print(matrix.analyze())

    example = Matrix([
        [4, 7],
        [2, 6]
    ])

    inverse = example.inverse()

    print("\nINVERSE CALCULATION")
    print("Original:", example)
    print("Inverse:", inverse)
    print("A multiplied by A^-1:", example.multiply(inverse))
    assert example.multiply(inverse).is_identity()

    print("\nLINEAR SYSTEM")
    coefficients = Matrix([
        [3, 1],
        [1, 2]
    ])
    solution = coefficients.solve([9, 8])
    print("Solution:", solution)

    assert math.isclose(solution[0], 2.0, abs_tol=1e-9)
    assert math.isclose(solution[1], 3.0, abs_tol=1e-9)

    print("\nSPARSE STORAGE")
    sparse = SparseMatrix(1000, 1000)
    sparse.set(0, 0, 5)
    sparse.set(500, 700, 9)
    sparse.set(999, 999, 3)

    result = sparse.multiply_vector([1.0] * 1000)

    print("Dimensions:", sparse.rows, "x", sparse.columns)
    print("Stored elements:", sparse.stored_elements)
    print("Sparsity:", sparse.sparsity())
    print("Nonzero output entries:", sum(x != 0 for x in result))

    print("\nEDGE CASES")

    try:
        Matrix([[1, 2], [2, 4]]).inverse()
    except MatrixError as error:
        print("Expected singular matrix error:", error)

    try:
        Matrix([[1, 2, 3], [4, 5, 6]]).determinant()
    except MatrixError as error:
        print("Expected nonsquare matrix error:", error)

    print("\nAll assertions passed.")


if __name__ == "__main__":
    demonstrate()
