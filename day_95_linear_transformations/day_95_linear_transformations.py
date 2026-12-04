#!/usr/bin/env python3
"""
Linear Transformations: Transformation Matrices, Kernel, Image,
Rank-Nullity Theorem.

A self-contained numerical linear algebra implementation using
Python's standard library.
"""

from dataclasses import dataclass
from typing import List, Tuple, Sequence
import math


EPSILON = 1e-10


class LinearAlgebraError(Exception):
    """Raised when a linear algebra operation is invalid."""


@dataclass(frozen=True)
class Vector:
    values: Tuple[float, ...]

    def __post_init__(self):
        if not self.values:
            raise LinearAlgebraError("A vector cannot be empty.")
        if not all(math.isfinite(x) for x in self.values):
            raise LinearAlgebraError("Vector values must be finite.")

    @property
    def dimension(self) -> int:
        return len(self.values)

    def __repr__(self):
        return f"Vector({list(self.values)})"


class Matrix:
    """Represents a rectangular matrix over the real numbers."""

    def __init__(self, rows: Sequence[Sequence[float]]):
        if not rows or not rows[0]:
            raise LinearAlgebraError("Matrix dimensions must be positive.")

        self.rows = len(rows)
        self.cols = len(rows[0])

        if any(len(row) != self.cols for row in rows):
            raise LinearAlgebraError("Matrix rows must have equal lengths.")

        if any(not math.isfinite(float(x)) for row in rows for x in row):
            raise LinearAlgebraError("Matrix entries must be finite.")

        self.data = [[float(x) for x in row] for row in rows]

    @classmethod
    def identity(cls, n: int):
        if n <= 0:
            raise LinearAlgebraError("Identity dimension must be positive.")
        return cls([
            [1.0 if i == j else 0.0 for j in range(n)]
            for i in range(n)
        ])

    def transpose(self):
        return Matrix([
            [self.data[i][j] for i in range(self.rows)]
            for j in range(self.cols)
        ])

    def multiply(self, other: "Matrix"):
        if self.cols != other.rows:
            raise LinearAlgebraError(
                "Matrix multiplication dimensions are incompatible."
            )

        result = [
            [
                sum(
                    self.data[i][k] * other.data[k][j]
                    for k in range(self.cols)
                )
                for j in range(other.cols)
            ]
            for i in range(self.rows)
        ]

        return Matrix(result)

    def apply(self, vector: Vector):
        if vector.dimension != self.cols:
            raise LinearAlgebraError(
                "Vector dimension must equal matrix column count."
            )

        return Vector(tuple(
            sum(
                self.data[i][j] * vector.values[j]
                for j in range(self.cols)
            )
            for i in range(self.rows)
        ))

    def rref(self):
        """Compute reduced row-echelon form using partial pivoting."""

        a = [row[:] for row in self.data]
        pivot_columns = []
        pivot_row = 0

        for col in range(self.cols):
            if pivot_row >= self.rows:
                break

            candidate = max(
                range(pivot_row, self.rows),
                key=lambda r: abs(a[r][col])
            )

            if abs(a[candidate][col]) < EPSILON:
                continue

            a[pivot_row], a[candidate] = (
                a[candidate], a[pivot_row]
            )

            pivot = a[pivot_row][col]
            a[pivot_row] = [x / pivot for x in a[pivot_row]]

            for r in range(self.rows):
                if r == pivot_row:
                    continue

                factor = a[r][col]

                if abs(factor) > EPSILON:
                    a[r] = [
                        a[r][j] - factor * a[pivot_row][j]
                        for j in range(self.cols)
                    ]

            a[pivot_row] = [
                0.0 if abs(x) < EPSILON else x
                for x in a[pivot_row]
            ]

            pivot_columns.append(col)
            pivot_row += 1

        return Matrix(a), pivot_columns

    def rank(self):
        """Rank equals the number of pivot columns."""
        _, pivots = self.rref()
        return len(pivots)

    def kernel_basis(self):
        """
        Find a basis for the null space.

        Free variables generate independent null-space vectors.
        """

        reduced, pivots = self.rref()
        pivot_set = set(pivots)
        free_columns = [
            j for j in range(self.cols)
            if j not in pivot_set
        ]

        basis = []

        for free_col in free_columns:
            vector = [0.0] * self.cols
            vector[free_col] = 1.0

            for row, pivot_col in enumerate(pivots):
                vector[pivot_col] = -reduced.data[row][free_col]

            basis.append(Vector(tuple(
                0.0 if abs(x) < EPSILON else x
                for x in vector
            )))

        return basis

    def image_basis(self):
        """
        Find a basis for the image using original pivot columns.

        Pivot columns of the original matrix, not its RREF,
        form a basis for the column space.
        """

        _, pivots = self.rref()

        return [
            Vector(tuple(self.data[i][col] for i in range(self.rows)))
            for col in pivots
        ]

    def is_linear(self, u: Vector, v: Vector,
                  alpha: float, beta: float):
        """Check T(alpha*u + beta*v) = alpha*T(u) + beta*T(v)."""

        if u.dimension != self.cols or v.dimension != self.cols:
            raise LinearAlgebraError("Input dimensions are incompatible.")

        combined = Vector(tuple(
            alpha * u.values[i] + beta * v.values[i]
            for i in range(self.cols)
        ))

        left = self.apply(combined)
        tu = self.apply(u)
        tv = self.apply(v)

        right = Vector(tuple(
            alpha * tu.values[i] + beta * tv.values[i]
            for i in range(self.rows)
        ))

        return all(
            math.isclose(left.values[i], right.values[i],
                         abs_tol=EPSILON)
            for i in range(self.rows)
        )

    def display(self):
        for row in self.data:
            print("  [" + ", ".join(f"{x:8.3f}" for x in row) + " ]")

    def __repr__(self):
        return f"Matrix({self.data})"


@dataclass
class LinearTransformation:
    name: str
    matrix: Matrix
    domain: str
    codomain: str

    def transform(self, vector: Vector):
        return self.matrix.apply(vector)

    def analyze(self):
        rank = self.matrix.rank()
        nullity = len(self.matrix.kernel_basis())

        return {
            "name": self.name,
            "domain": self.domain,
            "codomain": self.codomain,
            "rank": rank,
            "nullity": nullity,
            "dimension": self.matrix.cols,
            "rank_nullity_valid": rank + nullity == self.matrix.cols,
            "kernel_basis": self.matrix.kernel_basis(),
            "image_basis": self.matrix.image_basis(),
        }


def demonstrate_projection():
    print("\n=== 1. Projection Transformation ===")

    # Projects R3 onto the xy-plane.
    projection = Matrix([
        [1, 0, 0],
        [0, 1, 0],
        [0, 0, 0]
    ])

    transformation = LinearTransformation(
        "Projection onto XY plane",
        projection,
        "R3",
        "R3"
    )

    projection.display()

    vector = Vector((3, 4, 5))
    print("Input:", vector)
    print("Output:", transformation.transform(vector))

    analysis = transformation.analyze()

    print("Rank:", analysis["rank"])
    print("Nullity:", analysis["nullity"])
    print("Kernel basis:", analysis["kernel_basis"])
    print("Image basis:", analysis["image_basis"])
    print("Rank-nullity theorem verified:",
          analysis["rank_nullity_valid"])


def demonstrate_rotation():
    print("\n=== 2. Rotation Transformation ===")

    angle = math.pi / 2

    rotation = Matrix([
        [math.cos(angle), -math.sin(angle)],
        [math.sin(angle), math.cos(angle)]
    ])

    vector = Vector((1, 0))

    print("Rotation matrix:")
    rotation.display()
    print("Input:", vector)
    print("Rotated:", rotation.apply(vector))
    print("Rank:", rotation.rank())
    print("Kernel:", rotation.kernel_basis())


def demonstrate_nontrivial_kernel():
    print("\n=== 3. Nontrivial Kernel ===")

    matrix = Matrix([
        [1, 2, 3],
        [2, 4, 6]
    ])

    matrix.display()

    print("Rank:", matrix.rank())
    print("Kernel basis:", matrix.kernel_basis())
    print("Image basis:", matrix.image_basis())

    assert matrix.rank() + len(matrix.kernel_basis()) == matrix.cols


def demonstrate_composition():
    print("\n=== 4. Composition of Transformations ===")

    scaling = Matrix([
        [2, 0],
        [0, 3]
    ])

    rotation = Matrix([
        [0, -1],
        [1, 0]
    ])

    composed = rotation.multiply(scaling)
    vector = Vector((1, 2))

    sequential = rotation.apply(scaling.apply(vector))
    direct = composed.apply(vector)

    print("Scaling matrix:")
    scaling.display()

    print("Rotation matrix:")
    rotation.display()

    print("Composed matrix:")
    composed.display()

    print("Sequential result:", sequential)
    print("Direct result:", direct)

    assert sequential == direct


def demonstrate_transpose():
    print("\n=== 5. Transpose and Dimension ===")

    matrix = Matrix([
        [1, 2, 3],
        [4, 5, 6]
    ])

    print("Original:")
    matrix.display()

    print("Transpose:")
    matrix.transpose().display()


def demonstrate_linearity():
    print("\n=== 6. Linearity Verification ===")

    transformation = Matrix([
        [1, 2],
        [3, 4]
    ])

    u = Vector((1, 2))
    v = Vector((3, 4))

    result = transformation.is_linear(u, v, 2, 3)

    print("Additivity and scalar compatibility:", result)
    assert result


def demonstrate_edge_cases():
    print("\n=== 7. Edge Cases ===")

    zero_matrix = Matrix([
        [0, 0, 0],
        [0, 0, 0]
    ])

    print("Zero matrix rank:", zero_matrix.rank())
    print("Zero matrix nullity:", len(zero_matrix.kernel_basis()))
    print("Zero matrix image:", zero_matrix.image_basis())

    assert zero_matrix.rank() == 0
    assert len(zero_matrix.kernel_basis()) == 3

    identity = Matrix.identity(3)

    print("Identity rank:", identity.rank())
    print("Identity kernel:", identity.kernel_basis())

    assert identity.rank() == 3
    assert not identity.kernel_basis()

    try:
        zero_matrix.apply(Vector((1, 2)))
    except LinearAlgebraError as error:
        print("Expected validation error:", error)


def run_tests():
    """Deterministic correctness checks."""

    matrix = Matrix([
        [1, 2, 3],
        [2, 4, 6]
    ])

    assert matrix.rank() == 1

    kernel = matrix.kernel_basis()
    assert len(kernel) == 2

    for vector in kernel:
        output = matrix.apply(vector)
        assert all(abs(x) < EPSILON for x in output.values)

    assert matrix.rank() + len(kernel) == matrix.cols

    identity = Matrix.identity(4)
    assert identity.rank() == 4

    zero = Matrix([[0, 0], [0, 0]])
    assert zero.rank() == 0

    print("\nAll automated tests passed.")


def main():
    print("=" * 65)
    print("LINEAR TRANSFORMATIONS AND MATRIX ANALYSIS")
    print("=" * 65)

    demonstrate_projection()
    demonstrate_rotation()
    demonstrate_nontrivial_kernel()
    demonstrate_composition()
    demonstrate_transpose()
    demonstrate_linearity()
    demonstrate_edge_cases()
    run_tests()

    print("\nExecution completed successfully.")


if __name__ == "__main__":
    main()
