"""
Vector Spaces: Span, Linear Independence, Basis, and Dimension

A self-contained implementation using exact rational arithmetic.
Python 3.10+
"""

from __future__ import annotations

from dataclasses import dataclass
from fractions import Fraction
from itertools import combinations
from typing import Iterable, Sequence


class VectorError(ValueError):
    """Raised when vector operations violate mathematical requirements."""


def to_fraction(value: int | float | str | Fraction) -> Fraction:
    if isinstance(value, float):
        return Fraction(str(value))
    return Fraction(value)


@dataclass(frozen=True)
class Vector:
    coordinates: tuple[Fraction, ...]

    def __init__(self, coordinates: Iterable[int | float | str | Fraction]):
        values = tuple(to_fraction(x) for x in coordinates)
        if not values:
            raise VectorError("A vector must have at least one coordinate.")
        object.__setattr__(self, "coordinates", values)

    @property
    def dimension(self) -> int:
        return len(self.coordinates)

    def _check(self, other: Vector) -> None:
        if self.dimension != other.dimension:
            raise VectorError("Vector dimensions must match.")

    def __add__(self, other: Vector) -> Vector:
        self._check(other)
        return Vector(a + b for a, b in zip(self.coordinates, other.coordinates))

    def __sub__(self, other: Vector) -> Vector:
        self._check(other)
        return Vector(a - b for a, b in zip(self.coordinates, other.coordinates))

    def __mul__(self, scalar: int | float | str | Fraction) -> Vector:
        factor = to_fraction(scalar)
        return Vector(x * factor for x in self.coordinates)

    def __rmul__(self, scalar: int | float | str | Fraction) -> Vector:
        return self * scalar

    def __truediv__(self, scalar: int | float | str | Fraction) -> Vector:
        factor = to_fraction(scalar)
        if factor == 0:
            raise ZeroDivisionError("A vector cannot be divided by zero.")
        return self * (1 / factor)

    def dot(self, other: Vector) -> Fraction:
        self._check(other)
        return sum(
            (a * b for a, b in zip(self.coordinates, other.coordinates)),
            Fraction(0)
        )

    def is_zero(self) -> bool:
        return all(x == 0 for x in self.coordinates)

    def __repr__(self) -> str:
        return "(" + ", ".join(str(x) for x in self.coordinates) + ")"


def validate_vectors(vectors: Sequence[Vector]) -> int:
    if not vectors:
        raise VectorError("At least one vector is required.")

    dimension = vectors[0].dimension

    if any(v.dimension != dimension for v in vectors):
        raise VectorError("All vectors must belong to the same ambient space.")

    return dimension


def rref(matrix: list[list[Fraction]]) -> tuple[list[list[Fraction]], list[int]]:
    """Compute reduced row-echelon form using exact arithmetic."""

    if not matrix:
        return [], []

    rows = [row[:] for row in matrix]
    row_count = len(rows)
    column_count = len(rows[0])

    if any(len(row) != column_count for row in rows):
        raise VectorError("Matrix rows must have equal lengths.")

    pivot_columns = []
    pivot_row = 0

    for column in range(column_count):
        candidate = next(
            (r for r in range(pivot_row, row_count) if rows[r][column] != 0),
            None
        )

        if candidate is None:
            continue

        rows[pivot_row], rows[candidate] = rows[candidate], rows[pivot_row]

        pivot = rows[pivot_row][column]
        rows[pivot_row] = [x / pivot for x in rows[pivot_row]]

        for r in range(row_count):
            if r != pivot_row:
                factor = rows[r][column]
                if factor != 0:
                    rows[r] = [
                        rows[r][c] - factor * rows[pivot_row][c]
                        for c in range(column_count)
                    ]

        pivot_columns.append(column)
        pivot_row += 1

        if pivot_row == row_count:
            break

    return rows, pivot_columns


def matrix_from_columns(vectors: Sequence[Vector]) -> list[list[Fraction]]:
    """Arrange vectors as columns of a matrix."""

    dimension = validate_vectors(vectors)

    return [
        [vector.coordinates[row] for vector in vectors]
        for row in range(dimension)
    ]


def rank(vectors: Sequence[Vector]) -> int:
    if not vectors:
        return 0

    matrix = matrix_from_columns(vectors)
    _, pivots = rref(matrix)
    return len(pivots)


def is_linearly_independent(vectors: Sequence[Vector]) -> bool:
    if not vectors:
        return True

    return rank(vectors) == len(vectors)


def span_contains(
    generators: Sequence[Vector],
    target: Vector
) -> bool:
    """
    Determine whether target belongs to the span of generators.

    A target belongs to the span exactly when adding it does
    not increase the matrix rank.
    """

    if not generators:
        return target.is_zero()

    validate_vectors(generators)

    if target.dimension != generators[0].dimension:
        raise VectorError("Target and generators have different dimensions.")

    original_rank = rank(generators)
    augmented_rank = rank([*generators, target])

    return original_rank == augmented_rank


def coordinates_relative_to_basis(
    basis: Sequence[Vector],
    target: Vector
) -> Vector:
    """
    Find unique coefficients c satisfying:
        c1*b1 + ... + cn*bn = target.

    The basis must be linearly independent and span the target.
    """

    if not basis:
        if target.is_zero():
            return Vector([])
        raise VectorError("An empty basis spans only the zero vector.")

    validate_vectors(basis)

    if not is_linearly_independent(basis):
        raise VectorError("The supplied vectors are not independent.")

    if not span_contains(basis, target):
        raise VectorError("Target does not belong to the supplied span.")

    matrix = matrix_from_columns(basis)

    augmented = [
        matrix[row] + [target.coordinates[row]]
        for row in range(target.dimension)
    ]

    reduced, pivots = rref(augmented)

    if len(pivots) < len(basis):
        raise VectorError("The coordinate representation is not unique.")

    coefficients = [Fraction(0) for _ in basis]

    for row, pivot in enumerate(pivots):
        if pivot < len(basis):
            coefficients[pivot] = reduced[row][-1]

    return Vector(coefficients)


def find_basis(vectors: Sequence[Vector]) -> list[Vector]:
    """
    Extract a basis for the span by retaining original
    vectors that increase the current rank.
    """

    if not vectors:
        return []

    validate_vectors(vectors)
    selected: list[Vector] = []

    for vector in vectors:
        if not selected:
            if not vector.is_zero():
                selected.append(vector)
            continue

        if rank([*selected, vector]) > len(selected):
            selected.append(vector)

    return selected


def determinant(matrix: Sequence[Sequence[Fraction]]) -> Fraction:
    """Calculate determinant using elimination."""

    n = len(matrix)

    if n == 0:
        return Fraction(1)

    if any(len(row) != n for row in matrix):
        raise VectorError("Determinant requires a square matrix.")

    rows = [list(map(to_fraction, row)) for row in matrix]
    result = Fraction(1)

    for column in range(n):
        pivot = next(
            (r for r in range(column, n) if rows[r][column] != 0),
            None
        )

        if pivot is None:
            return Fraction(0)

        if pivot != column:
            rows[column], rows[pivot] = rows[pivot], rows[column]
            result *= -1

        value = rows[column][column]
        result *= value

        for r in range(column + 1, n):
            factor = rows[r][column] / value

            for c in range(column + 1, n):
                rows[r][c] -= factor * rows[column][c]

    return result


@dataclass
class VectorSpace:
    name: str
    ambient_dimension: int
    generators: list[Vector]

    def __post_init__(self) -> None:
        if self.ambient_dimension <= 0:
            raise VectorError("Ambient dimension must be positive.")

        if not self.name.strip():
            raise VectorError("Vector space name cannot be empty.")

        for vector in self.generators:
            if vector.dimension != self.ambient_dimension:
                raise VectorError("Generator dimension mismatch.")

    @property
    def dimension(self) -> int:
        return rank(self.generators)

    @property
    def basis(self) -> list[Vector]:
        return find_basis(self.generators)

    @property
    def is_full_space(self) -> bool:
        return self.dimension == self.ambient_dimension

    def contains(self, vector: Vector) -> bool:
        if vector.dimension != self.ambient_dimension:
            return False
        return span_contains(self.generators, vector)

    def describe(self) -> None:
        print(f"\nVector space: {self.name}")
        print(f"Ambient dimension: {self.ambient_dimension}")
        print(f"Generator count: {len(self.generators)}")
        print(f"Dimension: {self.dimension}")
        print(f"Basis: {self.basis}")
        print(f"Full ambient space: {self.is_full_space}")


def demonstrate() -> None:
    print("=" * 65)
    print("VECTOR SPACES: FUNDAMENTAL AND ADVANCED OPERATIONS")
    print("=" * 65)

    # Standard basis of R3.
    e1 = Vector([1, 0, 0])
    e2 = Vector([0, 1, 0])
    e3 = Vector([0, 0, 1])

    print("\n1. Vector operations")
    v = Vector([2, 3, 4])
    w = Vector([1, 2, 1])

    print("v =", v)
    print("w =", w)
    print("v + w =", v + w)
    print("v - w =", v - w)
    print("3v =", 3 * v)
    print("Dot product =", v.dot(w))

    print("\n2. Linear independence")

    independent = [e1, e2, e3]
    dependent = [
        Vector([1, 2, 3]),
        Vector([2, 4, 6]),
        Vector([1, 0, 1])
    ]

    print("Standard basis independent:",
          is_linearly_independent(independent))
    print("Dependent collection independent:",
          is_linearly_independent(dependent))

    print("\n3. Span membership")

    generators = [Vector([1, 0, 1]), Vector([0, 1, 1])]
    inside = Vector([3, 2, 5])
    outside = Vector([1, 1, 0])

    print(f"{inside} belongs to span:", span_contains(generators, inside))
    print(f"{outside} belongs to span:", span_contains(generators, outside))

    print("\n4. Basis extraction")

    collection = [
        Vector([1, 0, 0]),
        Vector([0, 1, 0]),
        Vector([1, 1, 0]),
        Vector([0, 0, 1])
    ]

    extracted = find_basis(collection)
    print("Original collection:", collection)
    print("Extracted basis:", extracted)
    print("Dimension:", len(extracted))

    print("\n5. Coordinates relative to a basis")

    basis = [
        Vector([1, 1, 0]),
        Vector([0, 1, 1]),
        Vector([1, 0, 1])
    ]

    target = Vector([4, 5, 3])
    coordinates = coordinates_relative_to_basis(basis, target)

    print("Basis:", basis)
    print("Target:", target)
    print("Basis coordinates:", coordinates)

    reconstructed = Vector([0, 0, 0])
    for coefficient, basis_vector in zip(coordinates.coordinates, basis):
        reconstructed += coefficient * basis_vector

    assert reconstructed == target
    print("Reconstructed target:", reconstructed)

    print("\n6. Vector space model")

    space = VectorSpace(
        name="A plane in R3",
        ambient_dimension=3,
        generators=[
            Vector([1, 0, 1]),
            Vector([0, 1, 1]),
            Vector([1, 1, 2])
        ]
    )

    space.describe()
    print("Contains (2, 3, 5):", space.contains(Vector([2, 3, 5])))
    print("Contains (1, 1, 0):", space.contains(Vector([1, 1, 0])))

    print("\n7. Determinant and invertibility")

    matrix = [
        [Fraction(1), Fraction(2), Fraction(3)],
        [Fraction(0), Fraction(1), Fraction(4)],
        [Fraction(5), Fraction(6), Fraction(0)]
    ]

    print("Determinant:", determinant(matrix))
    assert determinant(matrix) == Fraction(1)

    print("\n8. Edge cases and validation")

    assert rank([]) == 0
    assert is_linearly_independent([])
    assert not is_linearly_independent([Vector([0, 0])])
    assert span_contains([], Vector([0, 0]))
    assert not span_contains([], Vector([1, 0]))

    try:
        Vector([1, 2]) + Vector([1, 2, 3])
    except VectorError as error:
        print("Expected validation error:", error)

    try:
        coordinates_relative_to_basis(
            [Vector([1, 0]), Vector([2, 0])],
            Vector([1, 0])
        )
    except VectorError as error:
        print("Expected basis error:", error)

    print("\nAll mathematical assertions passed.")


if __name__ == "__main__":
    demonstrate()
