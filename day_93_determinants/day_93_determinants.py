#!/usr/bin/env python3
"""
DETERMINANTS: Properties, Geometric Meaning, and Invertibility

A self-contained implementation covering:
- Determinant calculation using Gaussian elimination
- Recursive cofactor expansion
- Elementary determinant properties
- Triangular and diagonal matrices
- Geometric interpretation
- Matrix invertibility
- Linear systems and Cramer's rule
- Numerical stability and floating-point tolerance
- Validation and automated tests

Python 3.10+
"""

from dataclasses import dataclass
from enum import Enum
from typing import Sequence
import math
import random


EPSILON = 1e-10


class MatrixError(Exception):
    """Raised when a matrix operation receives invalid input."""


class MatrixClassification(Enum):
    INVERTIBLE = "Invertible"
    SINGULAR = "Singular"
    NUMERICALLY_SINGULAR = "Numerically singular"


@dataclass
class DeterminantResult:
    value: float
    classification: MatrixClassification
    order: int
    algorithm: str


class Matrix:
    def __init__(self, values: Sequence[Sequence[float]]):
        if not values:
            raise MatrixError("Matrix cannot be empty.")

        if any(not isinstance(row, (list, tuple)) for row in values):
            raise MatrixError("Every matrix row must be a sequence.")

        columns = len(values[0])

        if columns == 0 or any(len(row) != columns for row in values):
            raise MatrixError("Matrix must be rectangular.")

        self.data = []

        for row in values:
            converted = []
            for value in row:
                if isinstance(value, bool):
                    raise MatrixError("Boolean values are not valid entries.")

                try:
                    number = float(value)
                except (TypeError, ValueError, OverflowError) as exc:
                    raise MatrixError("Matrix entries must be numeric.") from exc

                if not math.isfinite(number):
                    raise MatrixError("Matrix entries must be finite.")

                converted.append(number)

            self.data.append(converted)

        self.rows = len(self.data)
        self.columns = columns

    def require_square(self):
        if self.rows != self.columns:
            raise MatrixError("Determinants require square matrices.")

    def display(self):
        for row in self.data:
            print("  " + " ".join(f"{x:10.4f}" for x in row))

    def determinant(self, tolerance=EPSILON):
        """Calculate determinant using partial-pivoting elimination."""
        self.require_square()

        if tolerance < 0 or not math.isfinite(tolerance):
            raise MatrixError("Tolerance must be finite and nonnegative.")

        n = self.rows
        a = [row[:] for row in self.data]
        sign = 1.0
        determinant = 1.0

        for column in range(n):
            pivot = max(
                range(column, n),
                key=lambda row: abs(a[row][column])
            )

            pivot_value = a[pivot][column]

            if pivot_value == 0.0:
                return 0.0

            if pivot != column:
                a[column], a[pivot] = a[pivot], a[column]
                sign *= -1.0

            pivot_value = a[column][column]
            determinant *= pivot_value

            for row in range(column + 1, n):
                factor = a[row][column] / pivot_value
                a[row][column] = 0.0

                for j in range(column + 1, n):
                    a[row][j] -= factor * a[column][j]

        result = sign * determinant

        if not math.isfinite(result):
            raise ArithmeticError("Determinant exceeded floating-point range.")

        return result

    def cofactor_determinant(self):
        """Recursive Laplace expansion; useful for small matrices."""
        self.require_square()

        def calculate(a):
            n = len(a)

            if n == 1:
                return a[0][0]

            if n == 2:
                return a[0][0] * a[1][1] - a[0][1] * a[1][0]

            result = 0.0

            for column in range(n):
                minor = [
                    row[:column] + row[column + 1:]
                    for row in a[1:]
                ]

                result += (
                    (-1) ** column
                    * a[0][column]
                    * calculate(minor)
                )

            return result

        return calculate(self.data)

    def transpose(self):
        return Matrix([
            [self.data[i][j] for i in range(self.rows)]
            for j in range(self.columns)
        ])

    def scale(self, scalar):
        if not math.isfinite(scalar):
            raise MatrixError("Scalar must be finite.")

        return Matrix([
            [scalar * value for value in row]
            for row in self.data
        ])

    def multiply(self, other):
        if self.columns != other.rows:
            raise MatrixError("Incompatible matrix dimensions.")

        result = [
            [
                sum(
                    self.data[i][k] * other.data[k][j]
                    for k in range(self.columns)
                )
                for j in range(other.columns)
            ]
            for i in range(self.rows)
        ]

        return Matrix(result)

    def classification(self, tolerance=EPSILON):
        self.require_square()

        determinant = self.determinant(tolerance)

        if determinant == 0.0:
            status = MatrixClassification.SINGULAR
        elif abs(determinant) <= tolerance:
            status = MatrixClassification.NUMERICALLY_SINGULAR
        else:
            status = MatrixClassification.INVERTIBLE

        return DeterminantResult(
            determinant,
            status,
            self.rows,
            "Gaussian elimination with partial pivoting"
        )

    def inverse(self, tolerance=EPSILON):
        """Gauss-Jordan inverse with partial pivoting."""
        self.require_square()

        n = self.rows
        a = [
            self.data[i][:]
            + [1.0 if i == j else 0.0 for j in range(n)]
            for i in range(n)
        ]

        for column in range(n):
            pivot = max(
                range(column, n),
                key=lambda row: abs(a[row][column])
            )

            if abs(a[pivot][column]) <= tolerance:
                raise MatrixError("Matrix is singular or numerically singular.")

            a[column], a[pivot] = a[pivot], a[column]

            divisor = a[column][column]
            a[column] = [value / divisor for value in a[column]]

            for row in range(n):
                if row == column:
                    continue

                factor = a[row][column]

                for j in range(2 * n):
                    a[row][j] -= factor * a[column][j]

        return Matrix([row[n:] for row in a])


def geometric_area(matrix):
    """Area scaling factor for a two-dimensional transformation."""
    if matrix.rows != 2 or matrix.columns != 2:
        raise MatrixError("Area scaling requires a 2x2 matrix.")

    return abs(matrix.determinant())


def geometric_volume(matrix):
    """Volume scaling factor for a three-dimensional transformation."""
    if matrix.rows != 3 or matrix.columns != 3:
        raise MatrixError("Volume scaling requires a 3x3 matrix.")

    return abs(matrix.determinant())


def orientation(matrix):
    determinant = matrix.determinant()

    if determinant > EPSILON:
        return "Orientation preserved"

    if determinant < -EPSILON:
        return "Orientation reversed"

    return "Degenerate transformation"


def cramer_rule(coefficients, constants):
    """Solve a nonsingular linear system using Cramer's rule."""
    coefficients.require_square()

    n = coefficients.rows

    if len(constants) != n:
        raise MatrixError("Constant vector dimension mismatch.")

    constants = [float(value) for value in constants]

    if not all(math.isfinite(value) for value in constants):
        raise MatrixError("Constants must be finite.")

    determinant = coefficients.determinant()

    if abs(determinant) <= EPSILON:
        raise MatrixError("Cramer's rule requires a nonsingular matrix.")

    solution = []

    for column in range(n):
        replaced = [row[:] for row in coefficients.data]

        for row in range(n):
            replaced[row][column] = constants[row]

        solution.append(
            Matrix(replaced).determinant() / determinant
        )

    return solution


def verify_properties():
    a = Matrix([[2, 1], [3, 4]])
    b = Matrix([[1, 2], [0, 3]])

    # Determinant of a transpose equals the original determinant.
    assert math.isclose(
        a.determinant(),
        a.transpose().determinant(),
        abs_tol=EPSILON
    )

    # Determinant of a product equals the product of determinants.
    assert math.isclose(
        a.multiply(b).determinant(),
        a.determinant() * b.determinant(),
        abs_tol=EPSILON
    )

    # Scaling an n x n matrix multiplies its determinant by c^n.
    assert math.isclose(
        a.scale(3).determinant(),
        9 * a.determinant(),
        abs_tol=EPSILON
    )

    # A row swap changes determinant sign.
    swapped = Matrix([[3, 4], [2, 1]])
    assert math.isclose(
        swapped.determinant(),
        -a.determinant(),
        abs_tol=EPSILON
    )

    # Repeated rows produce a zero determinant.
    singular = Matrix([[1, 2], [1, 2]])
    assert singular.determinant() == 0.0

    # Inverse multiplied by the original matrix gives identity.
    inverse = a.inverse()
    product = a.multiply(inverse)

    for i in range(2):
        for j in range(2):
            expected = 1.0 if i == j else 0.0
            assert math.isclose(
                product.data[i][j],
                expected,
                abs_tol=EPSILON
            )

    print("All determinant property tests passed.")


def demonstrate():
    print("=" * 65)
    print("DETERMINANTS: COMPUTATION AND MATRIX ANALYSIS")
    print("=" * 65)

    examples = {
        "2x2 matrix": Matrix([[3, 2], [1, 4]]),
        "3x3 matrix": Matrix([[2, 1, 3], [1, 0, 2], [4, 1, 8]]),
        "Singular matrix": Matrix([[1, 2], [2, 4]]),
        "Triangular matrix": Matrix([[2, 3, 1], [0, 4, 5], [0, 0, 6]])
    }

    for name, matrix in examples.items():
        print(f"\n{name}")
        matrix.display()

        result = matrix.classification()

        print("Determinant:", result.value)
        print("Classification:", result.classification.value)

    print("\nDETERMINANT PROPERTIES")

    a = examples["2x2 matrix"]
    print("det(A):", a.determinant())
    print("det(A transpose):", a.transpose().determinant())
    print("det(2A):", a.scale(2).determinant())

    print("\nGEOMETRIC INTERPRETATION")

    transformation = Matrix([[2, 1], [1, 3]])

    print("Area scaling:", geometric_area(transformation))
    print("Orientation:", orientation(transformation))

    reflection = Matrix([[-1, 0], [0, 1]])
    print("Reflection determinant:", reflection.determinant())
    print("Reflection:", orientation(reflection))

    print("\nINVERSE MATRIX")

    invertible = Matrix([[4, 7], [2, 6]])
    inverse = invertible.inverse()
    inverse.display()

    print("\nCRAMER'S RULE")

    coefficients = Matrix([[2, 1], [1, -1]])
    constants = [5, 1]

    solution = cramer_rule(coefficients, constants)
    print("Solution:", solution)

    print("\nRANDOMIZED CROSS-VALIDATION")

    random.seed(42)

    for _ in range(20):
        values = [
            [random.randint(-5, 5) for _ in range(3)]
            for _ in range(3)
        ]

        matrix = Matrix(values)

        gaussian = matrix.determinant()
        cofactor = matrix.cofactor_determinant()

        assert math.isclose(
            gaussian,
            cofactor,
            rel_tol=1e-8,
            abs_tol=1e-8
        )

    print("20 randomized determinant comparisons passed.")

    verify_properties()


if __name__ == "__main__":
    demonstrate()
