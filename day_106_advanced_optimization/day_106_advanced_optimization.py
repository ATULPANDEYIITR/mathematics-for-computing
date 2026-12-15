#!/usr/bin/env python3
"""
Newton's Method: Hessian-Based Second-Order Optimization

Minimizes a differentiable multivariate objective function using
Newton's method with:
- Analytical gradient and Hessian
- Damped Newton steps
- Armijo backtracking line search
- Hessian regularization
- Positive-definiteness checks
- Convergence and numerical stability checks

Objective:
    f(x, y) = (x - 3)^2 + 2(y + 2)^2 + xy
"""

from __future__ import annotations

import math
from dataclasses import dataclass
from typing import Callable

Vector = list[float]
Matrix = list[list[float]]


@dataclass
class OptimizationResult:
    point: Vector
    value: float
    iterations: int
    converged: bool
    gradient_norm: float
    message: str


class OptimizationError(Exception):
    """Raised when an optimization operation cannot proceed safely."""


def objective(x: Vector) -> float:
    if len(x) != 2:
        raise ValueError("Expected exactly two variables.")

    a, b = x
    return (a - 3.0) ** 2 + 2.0 * (b + 2.0) ** 2 + a * b


def gradient(x: Vector) -> Vector:
    a, b = x
    return [
        2.0 * (a - 3.0) + b,
        4.0 * (b + 2.0) + a,
    ]


def hessian(x: Vector) -> Matrix:
    return [
        [2.0, 1.0],
        [1.0, 4.0],
    ]


def dot(a: Vector, b: Vector) -> float:
    return math.fsum(x * y for x, y in zip(a, b))


def norm(a: Vector) -> float:
    return math.sqrt(dot(a, a))


def solve_positive_definite(
    matrix: Matrix,
    vector: Vector,
) -> Vector:
    """Solve Ax=b using Cholesky decomposition."""

    n = len(vector)
    lower = [[0.0] * n for _ in range(n)]

    for i in range(n):
        for j in range(i + 1):
            value = matrix[i][j] - math.fsum(
                lower[i][k] * lower[j][k]
                for k in range(j)
            )

            if i == j:
                if value <= 1e-14 or not math.isfinite(value):
                    raise OptimizationError(
                        "Matrix is not sufficiently positive definite."
                    )
                lower[i][j] = math.sqrt(value)
            else:
                lower[i][j] = value / lower[j][j]

    # Forward substitution: Ly=b
    y = [0.0] * n

    for i in range(n):
        y[i] = (
            vector[i]
            - math.fsum(lower[i][j] * y[j] for j in range(i))
        ) / lower[i][i]

    # Backward substitution: L^T x=y
    result = [0.0] * n

    for i in range(n - 1, -1, -1):
        result[i] = (
            y[i]
            - math.fsum(
                lower[j][i] * result[j]
                for j in range(i + 1, n)
            )
        ) / lower[i][i]

    return result


def newton_method(
    function: Callable[[Vector], float],
    grad_function: Callable[[Vector], Vector],
    hessian_function: Callable[[Vector], Matrix],
    initial: Vector,
    tolerance: float = 1e-9,
    max_iterations: int = 100,
    armijo: float = 1e-4,
    backtracking: float = 0.5,
) -> OptimizationResult:

    if not initial or not all(math.isfinite(v) for v in initial):
        raise ValueError("Initial point must contain finite values.")

    if tolerance <= 0 or max_iterations <= 0:
        raise ValueError("Tolerance and iterations must be positive.")

    if not 0 < armijo < 0.5:
        raise ValueError("Armijo parameter must be between 0 and 0.5.")

    if not 0 < backtracking < 1:
        raise ValueError("Backtracking factor must be between 0 and 1.")

    x = initial.copy()
    dimension = len(x)

    for iteration in range(max_iterations + 1):

        value = function(x)
        g = grad_function(x)
        h = hessian_function(x)

        if not math.isfinite(value):
            raise OptimizationError("Objective became non-finite.")

        if len(g) != dimension or len(h) != dimension:
            raise OptimizationError("Inconsistent gradient or Hessian size.")

        if norm(g) <= tolerance:
            return OptimizationResult(
                x, value, iteration, True, norm(g),
                "Gradient tolerance satisfied."
            )

        if iteration == max_iterations:
            break

        if any(len(row) != dimension for row in h):
            raise OptimizationError("Hessian must be square.")

        # Verify Hessian symmetry.
        for i in range(dimension):
            for j in range(i + 1, dimension):
                if abs(h[i][j] - h[j][i]) > 1e-9:
                    raise OptimizationError("Hessian is not symmetric.")

        # Try progressively regularized Hessians.
        direction = None

        for regularization in (0.0, 1e-8, 1e-6, 1e-4, 1e-2, 1.0):
            regularized = [
                [
                    h[i][j] + (regularization if i == j else 0.0)
                    for j in range(dimension)
                ]
                for i in range(dimension)
            ]

            try:
                direction = solve_positive_definite(
                    regularized,
                    [-v for v in g],
                )
                break
            except OptimizationError:
                continue

        if direction is None:
            raise OptimizationError(
                "Unable to construct a positive-definite Newton system."
            )

        directional_derivative = dot(g, direction)

        if directional_derivative >= 0:
            raise OptimizationError("Newton direction is not a descent direction.")

        # Armijo backtracking line search.
        step_size = 1.0
        accepted = False

        while step_size >= 1e-12:
            candidate = [
                x[i] + step_size * direction[i]
                for i in range(dimension)
            ]

            candidate_value = function(candidate)

            if (
                math.isfinite(candidate_value)
                and candidate_value <= (
                    value + armijo * step_size * directional_derivative
                )
            ):
                x = candidate
                accepted = True
                break

            step_size *= backtracking

        if not accepted:
            return OptimizationResult(
                x, value, iteration, False, norm(g),
                "Line search could not find an acceptable step."
            )

    final_gradient = gradient(x)

    return OptimizationResult(
        x,
        function(x),
        max_iterations,
        False,
        norm(final_gradient),
        "Maximum iterations reached."
    )


def main() -> None:
    result = newton_method(
        objective,
        gradient,
        hessian,
        initial=[0.0, 0.0],
    )

    print("NEWTON'S METHOD OPTIMIZATION")
    print("-" * 40)
    print(f"Optimal point: {result.point}")
    print(f"Minimum value: {result.value:.12f}")
    print(f"Iterations: {result.iterations}")
    print(f"Gradient norm: {result.gradient_norm:.3e}")
    print(f"Converged: {result.converged}")
    print(f"Status: {result.message}")

    if result.converged:
        assert abs(result.point[0] - 8.0 / 7.0) < 1e-7
        assert abs(result.point[1] + 9.0 / 7.0) < 1e-7


if __name__ == "__main__":
    main()
