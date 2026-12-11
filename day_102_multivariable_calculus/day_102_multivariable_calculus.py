#!/usr/bin/env python3
"""
Multivariable Calculus: Partial Derivatives, Gradients and Directional Derivatives.

Scalar field:
    f(x, y, z) = x²y + 3yz² + sin(x)

Uses central finite differences, analytical derivatives, gradient vectors,
directional derivatives, numerical error analysis and validation.
"""

from __future__ import annotations

import math
import unittest
from dataclasses import dataclass
from typing import Callable, Sequence


Vector = tuple[float, ...]
ScalarFunction = Callable[[Vector], float]


class CalculusError(Exception):
    """Base exception for calculus operations."""


class DimensionError(CalculusError):
    """Raised when vector dimensions do not match."""


class NumericalError(CalculusError):
    """Raised when a numerical calculation is invalid."""


@dataclass(frozen=True)
class Point:
    coordinates: Vector

    def __post_init__(self) -> None:
        if not self.coordinates:
            raise DimensionError("A point must have at least one coordinate.")
        if not all(math.isfinite(v) for v in self.coordinates):
            raise ValueError("Coordinates must be finite.")

    @property
    def dimension(self) -> int:
        return len(self.coordinates)


@dataclass(frozen=True)
class GradientResult:
    point: Point
    components: Vector
    method: str

    @property
    def magnitude(self) -> float:
        return math.hypot(*self.components)


@dataclass(frozen=True)
class DirectionalResult:
    point: Point
    direction: Vector
    unit_direction: Vector
    derivative: float


class MultivariableCalculus:
    def __init__(
        self,
        function: ScalarFunction,
        dimension: int,
        step: float = 1e-5,
    ) -> None:
        if dimension < 1:
            raise ValueError("Dimension must be positive.")
        if not math.isfinite(step) or step <= 0:
            raise ValueError("Step size must be positive and finite.")

        self.function = function
        self.dimension = dimension
        self.step = step

    def _validate_point(self, point: Point) -> None:
        if point.dimension != self.dimension:
            raise DimensionError("Point dimension does not match function.")

    def evaluate(self, point: Point) -> float:
        self._validate_point(point)
        result = self.function(point.coordinates)

        if not math.isfinite(result):
            raise NumericalError("Function returned a non-finite value.")

        return result

    def partial_derivative(
        self,
        point: Point,
        variable: int,
        step: float | None = None,
    ) -> float:
        self._validate_point(point)

        if not 0 <= variable < self.dimension:
            raise IndexError("Variable index is outside the point dimension.")

        h = self.step if step is None else step

        if not math.isfinite(h) or h <= 0:
            raise ValueError("Step size must be positive and finite.")

        coordinates = list(point.coordinates)

        # Central difference has second-order truncation accuracy.
        coordinates[variable] += h
        forward = self.evaluate(Point(tuple(coordinates)))

        coordinates[variable] -= 2 * h
        backward = self.evaluate(Point(tuple(coordinates)))

        derivative = (forward - backward) / (2 * h)

        if not math.isfinite(derivative):
            raise NumericalError("Partial derivative is not finite.")

        return derivative

    def gradient(self, point: Point) -> GradientResult:
        components = tuple(
            self.partial_derivative(point, i)
            for i in range(self.dimension)
        )

        return GradientResult(
            point=point,
            components=components,
            method="central finite differences",
        )

    @staticmethod
    def dot_product(a: Sequence[float], b: Sequence[float]) -> float:
        if len(a) != len(b):
            raise DimensionError("Vector dimensions must match.")

        return math.fsum(x * y for x, y in zip(a, b))

    @staticmethod
    def normalize(direction: Sequence[float]) -> Vector:
        if not direction:
            raise DimensionError("Direction cannot be empty.")

        if not all(math.isfinite(v) for v in direction):
            raise ValueError("Direction components must be finite.")

        magnitude = math.hypot(*direction)

        if magnitude == 0:
            raise ValueError("Zero vector has no direction.")

        return tuple(v / magnitude for v in direction)

    def directional_derivative(
        self,
        point: Point,
        direction: Sequence[float],
    ) -> DirectionalResult:
        self._validate_point(point)

        if len(direction) != self.dimension:
            raise DimensionError("Direction dimension must match point.")

        unit = self.normalize(direction)
        grad = self.gradient(point)

        value = self.dot_product(grad.components, unit)

        return DirectionalResult(
            point=point,
            direction=tuple(direction),
            unit_direction=unit,
            derivative=value,
        )

    def second_partial_derivative(
        self,
        point: Point,
        first_variable: int,
        second_variable: int,
    ) -> float:
        """Approximate a second partial derivative using finite differences."""

        self._validate_point(point)

        if not (
            0 <= first_variable < self.dimension
            and 0 <= second_variable < self.dimension
        ):
            raise IndexError("Variable index outside dimension.")

        h = self.step
        base = list(point.coordinates)

        if first_variable == second_variable:
            plus = base.copy()
            minus = base.copy()
            plus[first_variable] += h
            minus[first_variable] -= h

            return (
                self.evaluate(Point(tuple(plus)))
                - 2 * self.evaluate(point)
                + self.evaluate(Point(tuple(minus)))
            ) / (h * h)

        pp = base.copy()
        pm = base.copy()
        mp = base.copy()
        mm = base.copy()

        pp[first_variable] += h
        pp[second_variable] += h

        pm[first_variable] += h
        pm[second_variable] -= h

        mp[first_variable] -= h
        mp[second_variable] += h

        mm[first_variable] -= h
        mm[second_variable] -= h

        return (
            self.evaluate(Point(tuple(pp)))
            - self.evaluate(Point(tuple(pm)))
            - self.evaluate(Point(tuple(mp)))
            + self.evaluate(Point(tuple(mm)))
        ) / (4 * h * h)


def scalar_field(coordinates: Vector) -> float:
    """Evaluate f(x,y,z) = x²y + 3yz² + sin(x)."""

    if len(coordinates) != 3:
        raise DimensionError("Scalar field requires exactly three variables.")

    x, y, z = coordinates
    return x * x * y + 3 * y * z * z + math.sin(x)


def analytical_gradient(point: Point) -> Vector:
    """Exact gradient used to verify numerical differentiation."""

    if point.dimension != 3:
        raise DimensionError("Analytical gradient requires three variables.")

    x, y, z = point.coordinates

    return (
        2 * x * y + math.cos(x),
        x * x + 3 * z * z,
        6 * y * z,
    )


def run_tests() -> None:
    engine = MultivariableCalculus(scalar_field, dimension=3)
    point = Point((2.0, 3.0, 1.0))

    gradient = engine.gradient(point)
    expected = analytical_gradient(point)

    for actual, exact in zip(gradient.components, expected):
        assert math.isclose(actual, exact, rel_tol=1e-7, abs_tol=1e-7)

    direction = (1.0, 2.0, 2.0)
    result = engine.directional_derivative(point, direction)

    assert math.isclose(
        math.hypot(*result.unit_direction),
        1.0,
        abs_tol=1e-12,
    )

    assert math.isclose(
        result.derivative,
        MultivariableCalculus.dot_product(expected, result.unit_direction),
        rel_tol=1e-7,
    )

    assert math.isfinite(engine.second_partial_derivative(point, 0, 0))

    with unittest.TestCase().assertRaises(ValueError):
        engine.normalize((0.0, 0.0, 0.0))

    with unittest.TestCase().assertRaises(DimensionError):
        engine.evaluate(Point((1.0, 2.0)))

    print("All numerical validation tests passed.")


def main() -> None:
    engine = MultivariableCalculus(
        function=scalar_field,
        dimension=3,
        step=1e-5,
    )

    point = Point((2.0, 3.0, 1.0))

    print("=" * 65)
    print("MULTIVARIABLE CALCULUS ENGINE")
    print("=" * 65)

    print("\nScalar field:")
    print("f(x,y,z) = x²y + 3yz² + sin(x)")

    print("\nEvaluation point:", point.coordinates)
    print("Function value:", engine.evaluate(point))

    print("\nPARTIAL DERIVATIVES")

    variable_names = ("x", "y", "z")

    for i, name in enumerate(variable_names):
        print(
            f"∂f/∂{name} = "
            f"{engine.partial_derivative(point, i):.10f}"
        )

    print("\nGRADIENT")

    gradient = engine.gradient(point)
    exact = analytical_gradient(point)

    print("Numerical gradient:", gradient.components)
    print("Analytical gradient:", exact)
    print("Gradient magnitude:", gradient.magnitude)

    print("\nDIRECTIONAL DERIVATIVE")

    direction = (1.0, 2.0, 2.0)
    directional = engine.directional_derivative(point, direction)

    print("Original direction:", directional.direction)
    print("Unit direction:", directional.unit_direction)
    print("Directional derivative:", directional.derivative)

    print("\nSECOND PARTIAL DERIVATIVES")

    for i in range(3):
        print(
            f"∂²f/∂{variable_names[i]}² = "
            f"{engine.second_partial_derivative(point, i, i):.8f}"
        )

    print("\nDIRECTION OF MAXIMUM INCREASE")
    print("Unit gradient:", engine.normalize(gradient.components))
    print("Maximum directional derivative:", gradient.magnitude)

    print("\nVALIDATION")
    run_tests()


if __name__ == "__main__":
    main()
