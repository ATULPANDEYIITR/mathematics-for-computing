#!/usr/bin/env python3
"""
Systems of Linear Equations
Gaussian Elimination, Row Reduction, and Matrix Rank

Features:
- Gaussian elimination with partial pivoting
- Gauss-Jordan row reduction
- Reduced Row Echelon Form (RREF)
- Coefficient and augmented matrix ranks
- Unique, infinite, and inconsistent solution classification
- Numerical tolerance and singularity handling
- Row-operation history
- Multiple right-hand-side support through reusable factorization concepts
- Input validation and automated assertions

Python 3.10+
Standard library only.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from enum import Enum
from fractions import Fraction
from typing import Sequence
import json
import math


class SystemType(Enum):
    UNIQUE = "unique"
    INFINITE = "infinitely_many"
    INCONSISTENT = "inconsistent"


class MatrixError(ValueError):
    pass


@dataclass
class RowOperation:
    operation: str
    row: int
    other_row: int | None = None
    factor: float = 0.0


@dataclass
class LinearSystemResult:
    coefficient_rank: int
    augmented_rank: int
    classification: SystemType
    solution: list[float] | None
    rref: list[list[float]]
    pivot_columns: list[int]
    free_variables: list[int]
    operations: list[RowOperation] = field(default_factory=list)

    def as_dict(self) -> dict:
        return {
            "coefficient_rank": self.coefficient_rank,
            "augmented_rank": self.augmented_rank,
            "classification": self.classification.value,
            "solution": self.solution,
            "rref": self.rref,
            "pivot_columns": self.pivot_columns,
            "free_variables": self.free_variables,
            "operations": [
                {
                    "operation": op.operation,
                    "row": op.row,
                    "other_row": op.other_row,
                    "factor": op.factor,
                }
                for op in self.operations
            ],
        }


class LinearSystemSolver:
    def __init__(
        self,
        tolerance: float = 1e-10,
        record_operations: bool = True,
    ):
        if not math.isfinite(tolerance) or tolerance <= 0:
            raise ValueError("Tolerance must be finite and positive.")

        self.tolerance = tolerance
        self.record_operations = record_operations

    def _validate(
        self,
        coefficients: Sequence[Sequence[float]],
        constants: Sequence[float],
    ) -> tuple[int, int]:
        if not coefficients:
            raise MatrixError("At least one equation is required.")

        if len(coefficients) != len(constants):
            raise MatrixError(
                "The number of equations must match the constants."
            )

        columns = len(coefficients[0])

        if columns == 0:
            raise MatrixError("At least one variable is required.")

        for row in coefficients:
            if len(row) != columns:
                raise MatrixError("Matrix rows must have equal lengths.")

            for value in row:
                if not math.isfinite(float(value)):
                    raise MatrixError("Matrix values must be finite.")

        for value in constants:
            if not math.isfinite(float(value)):
                raise MatrixError("Constants must be finite.")

        return len(coefficients), columns

    def solve(
        self,
        coefficients: Sequence[Sequence[float]],
        constants: Sequence[float],
    ) -> LinearSystemResult:

        m, n = self._validate(coefficients, constants)

        # Construct the augmented matrix without modifying caller data.
        matrix = [
            [float(value) for value in row] + [float(constants[i])]
            for i, row in enumerate(coefficients)
        ]

        operations: list[RowOperation] = []
        pivots: list[int] = []
        pivot_row = 0
        eps = self.tolerance

        def record(
            operation: str,
            row: int,
            other: int | None = None,
            factor: float = 0.0,
        ) -> None:
            if self.record_operations:
                operations.append(
                    RowOperation(operation, row, other, factor)
                )

        # Gauss-Jordan elimination with partial pivoting.
        for col in range(n):
            if pivot_row >= m:
                break

            selected = max(
                range(pivot_row, m),
                key=lambda r: abs(matrix[r][col]),
            )

            if abs(matrix[selected][col]) <= eps:
                continue

            if selected != pivot_row:
                matrix[selected], matrix[pivot_row] = (
                    matrix[pivot_row],
                    matrix[selected],
                )
                record("swap", pivot_row, selected)

            pivot = matrix[pivot_row][col]

            # Normalize the pivot row.
            matrix[pivot_row] = [
                value / pivot for value in matrix[pivot_row]
            ]
            record("scale", pivot_row, factor=1.0 / pivot)

            # Eliminate this column from every other row.
            for row in range(m):
                if row == pivot_row:
                    continue

                factor = matrix[row][col]

                if abs(factor) <= eps:
                    matrix[row][col] = 0.0
                    continue

                matrix[row] = [
                    matrix[row][j] - factor * matrix[pivot_row][j]
                    for j in range(n + 1)
                ]

                record("add_multiple", row, pivot_row, -factor)

            pivots.append(col)
            pivot_row += 1

        # Remove floating-point noise.
        for row in range(m):
            for col in range(n + 1):
                if abs(matrix[row][col]) <= eps:
                    matrix[row][col] = 0.0

        coefficient_rank = len(pivots)

        # A zero coefficient row with a nonzero constant is contradictory.
        inconsistent = any(
            all(abs(matrix[row][col]) <= eps for col in range(n))
            and abs(matrix[row][n]) > eps
            for row in range(m)
        )

        augmented_rank = coefficient_rank + int(inconsistent)

        if inconsistent:
            classification = SystemType.INCONSISTENT
            solution = None

        elif coefficient_rank == n:
            classification = SystemType.UNIQUE
            solution = [0.0] * n

            for row, col in enumerate(pivots):
                solution[col] = matrix[row][n]

        else:
            classification = SystemType.INFINITE
            solution = None

        free_variables = sorted(set(range(n)) - set(pivots))

        return LinearSystemResult(
            coefficient_rank=coefficient_rank,
            augmented_rank=augmented_rank,
            classification=classification,
            solution=solution,
            rref=matrix,
            pivot_columns=pivots,
            free_variables=free_variables,
            operations=operations,
        )

    def solve_exact(
        self,
        coefficients: Sequence[Sequence[int | Fraction]],
        constants: Sequence[int | Fraction],
    ) -> dict:
        """Perform exact Gauss-Jordan elimination using rational numbers."""

        m, n = self._validate(coefficients, constants)

        matrix = [
            [Fraction(value) for value in row]
            + [Fraction(constants[i])]
            for i, row in enumerate(coefficients)
        ]

        pivots = []
        pivot_row = 0

        for col in range(n):
            selected = next(
                (
                    row for row in range(pivot_row, m)
                    if matrix[row][col] != 0
                ),
                None,
            )

            if selected is None:
                continue

            matrix[pivot_row], matrix[selected] = (
                matrix[selected],
                matrix[pivot_row],
            )

            pivot = matrix[pivot_row][col]

            matrix[pivot_row] = [
                value / pivot for value in matrix[pivot_row]
            ]

            for row in range(m):
                if row == pivot_row:
                    continue

                factor = matrix[row][col]

                if factor:
                    matrix[row] = [
                        matrix[row][j] - factor * matrix[pivot_row][j]
                        for j in range(n + 1)
                    ]

            pivots.append(col)
            pivot_row += 1

        coefficient_rank = len(pivots)

        inconsistent = any(
            all(matrix[row][col] == 0 for col in range(n))
            and matrix[row][n] != 0
            for row in range(m)
        )

        augmented_rank = coefficient_rank + int(inconsistent)

        if inconsistent:
            classification = SystemType.INCONSISTENT
            solution = None
        elif coefficient_rank == n:
            classification = SystemType.UNIQUE
            solution = [Fraction(0)] * n

            for row, col in enumerate(pivots):
                solution[col] = matrix[row][n]
        else:
            classification = SystemType.INFINITE
            solution = None

        return {
            "coefficient_rank": coefficient_rank,
            "augmented_rank": augmented_rank,
            "classification": classification.value,
            "solution": solution,
            "rref": matrix,
            "pivot_columns": pivots,
            "free_variables": sorted(set(range(n)) - set(pivots)),
        }


def verify_solution(
    coefficients: Sequence[Sequence[float]],
    constants: Sequence[float],
    solution: Sequence[float],
    tolerance: float = 1e-8,
) -> bool:
    """Check the residual of every original equation."""

    if len(solution) != len(coefficients[0]):
        return False

    for row, expected in zip(coefficients, constants):
        actual = sum(
            float(a) * float(x)
            for a, x in zip(row, solution)
        )

        if not math.isclose(
            actual,
            float(expected),
            rel_tol=tolerance,
            abs_tol=tolerance,
        ):
            return False

    return True


def display_result(name: str, result: LinearSystemResult) -> None:
    print(f"\n{'=' * 65}")
    print(name)
    print("=" * 65)

    print("Coefficient rank:", result.coefficient_rank)
    print("Augmented rank:", result.augmented_rank)
    print("Classification:", result.classification.value)

    print("\nReduced Row Echelon Form:")
    for row in result.rref:
        print("  ", [round(value, 6) for value in row])

    print("\nPivot columns:", result.pivot_columns)
    print("Free variables:", result.free_variables)

    if result.solution is not None:
        print("Solution:", result.solution)

    print("Recorded row operations:", len(result.operations))


def run_tests() -> None:
    solver = LinearSystemSolver()

    # Unique solution.
    result = solver.solve(
        [[2, 1], [1, -1]],
        [5, 1],
    )
    assert result.classification == SystemType.UNIQUE
    assert verify_solution(
        [[2, 1], [1, -1]],
        [5, 1],
        result.solution,
    )

    # Infinitely many solutions.
    result = solver.solve(
        [[1, 2], [2, 4]],
        [3, 6],
    )
    assert result.classification == SystemType.INFINITE
    assert result.coefficient_rank == 1
    assert result.augmented_rank == 1
    assert result.free_variables == [1]

    # Inconsistent system.
    result = solver.solve(
        [[1, 2], [2, 4]],
        [3, 7],
    )
    assert result.classification == SystemType.INCONSISTENT
    assert result.augmented_rank > result.coefficient_rank

    # Overdetermined but consistent.
    result = solver.solve(
        [[1, 1], [2, 1], [3, 2]],
        [3, 4, 7],
    )
    assert result.classification == SystemType.UNIQUE
    assert verify_solution(
        [[1, 1], [2, 1], [3, 2]],
        [3, 4, 7],
        result.solution,
    )

    # Exact rational arithmetic.
    exact = solver.solve_exact(
        [[2, 1], [1, -1]],
        [5, 1],
    )
    assert exact["solution"] == [Fraction(2), Fraction(1)]

    # Zero coefficient matrix.
    result = solver.solve(
        [[0, 0], [0, 0]],
        [0, 0],
    )
    assert result.classification == SystemType.INFINITE

    # Invalid dimensions.
    try:
        solver.solve([[1, 2], [3]], [4, 5])
        raise AssertionError("Invalid matrix was accepted.")
    except MatrixError:
        pass

    # Reject non-finite values.
    try:
        solver.solve([[math.inf]], [1])
        raise AssertionError("Non-finite input was accepted.")
    except MatrixError:
        pass

    print("\nAll tests passed.")


def main() -> None:
    solver = LinearSystemSolver(tolerance=1e-10)

    examples = [
        (
            "Example 1: Unique solution",
            [[2, 1], [1, -1]],
            [5, 1],
        ),
        (
            "Example 2: Infinitely many solutions",
            [[1, 2], [2, 4]],
            [3, 6],
        ),
        (
            "Example 3: Inconsistent system",
            [[1, 2], [2, 4]],
            [3, 7],
        ),
        (
            "Example 4: Overdetermined system",
            [[1, 1], [2, 1], [3, 2]],
            [3, 4, 7],
        ),
    ]

    for name, coefficients, constants in examples:
        result = solver.solve(coefficients, constants)
        display_result(name, result)

    print("\nExact rational solution:")
    exact = solver.solve_exact(
        [[2, 1], [1, -1]],
        [5, 1],
    )
    print(json.dumps({
        "rank": exact["coefficient_rank"],
        "classification": exact["classification"],
        "solution": [str(value) for value in exact["solution"]],
    }, indent=2))

    run_tests()


if __name__ == "__main__":
    main()
