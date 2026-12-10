#!/usr/bin/env python3
"""
CALCULUS FOUNDATIONS
Topics:
- Limits
- Continuity
- Derivatives
- Derivative rules

Self-contained implementation using Python standard library.
"""

from __future__ import annotations

import math
import unittest
from dataclasses import dataclass
from enum import Enum
from typing import Callable, Optional


EPSILON = 1e-10


class CalculusError(Exception):
    """Base exception for calculus operations."""


class DomainError(CalculusError):
    """Raised when a function is evaluated outside its domain."""


class InvalidInputError(CalculusError):
    """Raised when an invalid numerical parameter is supplied."""


class ContinuityStatus(Enum):
    CONTINUOUS = "continuous"
    DISCONTINUOUS = "discontinuous"
    UNDEFINED = "undefined"
    INCONCLUSIVE = "inconclusive"


@dataclass(frozen=True)
class NumericalResult:
    value: Optional[float]
    method: str
    error_estimate: Optional[float] = None

    def __post_init__(self):
        if self.value is not None and not math.isfinite(self.value):
            raise InvalidInputError("Numerical results must be finite.")


@dataclass(frozen=True)
class LimitResult:
    left_limit: Optional[float]
    right_limit: Optional[float]
    limit: Optional[float]
    exists: bool
    explanation: str


@dataclass(frozen=True)
class ContinuityResult:
    status: ContinuityStatus
    function_value: Optional[float]
    limit_value: Optional[float]
    explanation: str


class Function:
    """Validated real-valued mathematical function."""

    def __init__(
        self,
        name: str,
        evaluator: Callable[[float], float],
        derivative: Optional[Callable[[float], float]] = None,
    ):
        if not name.strip():
            raise InvalidInputError("Function name cannot be empty.")
        if not callable(evaluator):
            raise InvalidInputError("Evaluator must be callable.")

        self.name = name
        self._evaluator = evaluator
        self._derivative = derivative

    def __call__(self, x: float) -> float:
        if not isinstance(x, (int, float)) or isinstance(x, bool):
            raise InvalidInputError("Input must be a real number.")

        if not math.isfinite(float(x)):
            raise InvalidInputError("Input must be finite.")

        try:
            result = float(self._evaluator(float(x)))
        except (ValueError, ZeroDivisionError, OverflowError) as exc:
            raise DomainError(
                f"{self.name} is undefined at x={x}: {exc}"
            ) from exc

        if not math.isfinite(result):
            raise DomainError(f"{self.name} produced a non-finite result.")

        return result

    def derivative(self, x: float) -> float:
        if self._derivative is None:
            return NumericalCalculus.derivative(self, x).value

        result = float(self._derivative(x))

        if not math.isfinite(result):
            raise DomainError("Derivative produced a non-finite result.")

        return result


class NumericalCalculus:
    """Numerical algorithms for limits and derivatives."""

    @staticmethod
    def validate_step(h: float) -> None:
        if not math.isfinite(h) or h <= 0:
            raise InvalidInputError("Step size must be positive and finite.")

    @staticmethod
    def derivative(
        function: Function,
        x: float,
        h: Optional[float] = None,
    ) -> NumericalResult:
        """
        Central difference approximation.

        f'(x) approximately equals [f(x+h)-f(x-h)]/(2h).
        Richardson extrapolation improves the estimate.
        """

        if h is None:
            h = math.sqrt(EPSILON) * max(1.0, abs(x))

        NumericalCalculus.validate_step(h)

        coarse = (
            function(x + h) - function(x - h)
        ) / (2.0 * h)

        half = h / 2.0

        fine = (
            function(x + half) - function(x - half)
        ) / (2.0 * half)

        improved = fine + (fine - coarse) / 3.0

        return NumericalResult(
            value=improved,
            method="Central difference with Richardson extrapolation",
            error_estimate=abs(improved - fine),
        )

    @staticmethod
    def one_sided_derivative(
        function: Function,
        x: float,
        direction: str,
        h: float = 1e-5,
    ) -> float:
        NumericalCalculus.validate_step(h)

        if direction == "left":
            return (function(x) - function(x - h)) / h

        if direction == "right":
            return (function(x + h) - function(x)) / h

        raise InvalidInputError("Direction must be left or right.")

    @staticmethod
    def limit(
        function: Function,
        point: float,
        tolerance: float = 1e-5,
        max_iterations: int = 30,
    ) -> LimitResult:
        """
        Estimate both one-sided limits.

        Multiple shrinking distances reduce dependence on one
        arbitrary sampling distance.
        """

        if tolerance <= 0 or not math.isfinite(tolerance):
            raise InvalidInputError("Tolerance must be positive.")

        if max_iterations < 3:
            raise InvalidInputError("At least three iterations are required.")

        left_values = []
        right_values = []

        for i in range(max_iterations):
            h = 0.1 / (2 ** i)

            if h < 1e-12:
                break

            try:
                left_values.append(function(point - h))
                right_values.append(function(point + h))
            except DomainError:
                continue

        if len(left_values) < 3 or len(right_values) < 3:
            return LimitResult(
                None, None, None, False,
                "Insufficient valid samples near the point."
            )

        def estimate(values):
            return sum(values[-3:]) / 3.0

        left = estimate(left_values)
        right = estimate(right_values)

        left_stable = max(left_values[-3:]) - min(left_values[-3:])
        right_stable = max(right_values[-3:]) - min(right_values[-3:])

        stable = (
            left_stable <= tolerance
            and right_stable <= tolerance
        )

        agrees = abs(left - right) <= tolerance

        if stable and agrees:
            return LimitResult(
                left, right, (left + right) / 2.0,
                True, "Both one-sided limits converge to the same value."
            )

        return LimitResult(
            left, right, None, False,
            "The one-sided limits do not establish a common finite limit."
        )

    @staticmethod
    def continuity(
        function: Function,
        point: float,
        tolerance: float = 1e-5,
    ) -> ContinuityResult:
        try:
            value = function(point)
        except DomainError:
            return ContinuityResult(
                ContinuityStatus.UNDEFINED,
                None,
                None,
                "The function is undefined at the specified point."
            )

        result = NumericalCalculus.limit(
            function, point, tolerance
        )

        if not result.exists:
            return ContinuityResult(
                ContinuityStatus.DISCONTINUOUS,
                value,
                None,
                result.explanation
            )

        if abs(value - result.limit) <= tolerance:
            return ContinuityResult(
                ContinuityStatus.CONTINUOUS,
                value,
                result.limit,
                "Function value equals the two-sided limit."
            )

        return ContinuityResult(
            ContinuityStatus.DISCONTINUOUS,
            value,
            result.limit,
            "Function value differs from its limit."
        )


class Expr:
    """Base class for symbolic mathematical expressions."""

    def evaluate(self, x: float) -> float:
        raise NotImplementedError

    def differentiate(self) -> Expr:
        raise NotImplementedError


@dataclass(frozen=True)
class Constant(Expr):
    value: float

    def evaluate(self, x):
        return self.value

    def differentiate(self):
        return Constant(0.0)


@dataclass(frozen=True)
class Variable(Expr):
    def evaluate(self, x):
        return x

    def differentiate(self):
        return Constant(1.0)


@dataclass(frozen=True)
class Add(Expr):
    left: Expr
    right: Expr

    def evaluate(self, x):
        return self.left.evaluate(x) + self.right.evaluate(x)

    def differentiate(self):
        return Add(
            self.left.differentiate(),
            self.right.differentiate()
        )


@dataclass(frozen=True)
class Multiply(Expr):
    left: Expr
    right: Expr

    def evaluate(self, x):
        return self.left.evaluate(x) * self.right.evaluate(x)

    def differentiate(self):
        return Add(
            Multiply(self.left.differentiate(), self.right),
            Multiply(self.left, self.right.differentiate())
        )


@dataclass(frozen=True)
class Power(Expr):
    base: Expr
    exponent: int

    def __post_init__(self):
        if not isinstance(self.exponent, int):
            raise InvalidInputError("Exponent must be an integer.")

    def evaluate(self, x):
        try:
            result = self.base.evaluate(x) ** self.exponent
        except (OverflowError, ZeroDivisionError) as exc:
            raise DomainError(str(exc)) from exc

        if not math.isfinite(result):
            raise DomainError("Power expression is not finite.")

        return result

    def differentiate(self):
        if self.exponent == 0:
            return Constant(0.0)

        return Multiply(
            Multiply(
                Constant(float(self.exponent)),
                Power(self.base, self.exponent - 1)
            ),
            self.base.differentiate()
        )


@dataclass(frozen=True)
class Sin(Expr):
    argument: Expr

    def evaluate(self, x):
        return math.sin(self.argument.evaluate(x))

    def differentiate(self):
        return Multiply(
            Cos(self.argument),
            self.argument.differentiate()
        )


@dataclass(frozen=True)
class Cos(Expr):
    argument: Expr

    def evaluate(self, x):
        return math.cos(self.argument.evaluate(x))

    def differentiate(self):
        return Multiply(
            Constant(-1.0),
            Multiply(
                Sin(self.argument),
                self.argument.differentiate()
            )
        )


@dataclass(frozen=True)
class Log(Expr):
    argument: Expr

    def evaluate(self, x):
        value = self.argument.evaluate(x)

        if value <= 0:
            raise DomainError("Natural logarithm requires a positive input.")

        return math.log(value)

    def differentiate(self):
        return Multiply(
            Power(self.argument, -1),
            self.argument.differentiate()
        )


def demonstrate_derivative_rules():
    x = Variable()

    expressions = {
        "Power rule: x^3": Power(x, 3),
        "Sum rule: x^2 + x^3": Add(
            Power(x, 2), Power(x, 3)
        ),
        "Product rule: x^2 * x^3": Multiply(
            Power(x, 2), Power(x, 3)
        ),
        "Chain rule: sin(x^2)": Sin(Power(x, 2)),
        "Logarithmic rule: ln(x)": Log(x),
    }

    print("\nSYMBOLIC DERIVATIVE RULES")

    for name, expression in expressions.items():
        derivative = expression.differentiate()

        print(f"\n{name}")
        print(f"Original value at x=2: {expression.evaluate(2):.6f}")
        print(f"Derivative at x=2: {derivative.evaluate(2):.6f}")


def demonstrate_numerical_calculus():
    functions = {
        "Quadratic": Function(
            "x^2", lambda x: x ** 2,
            lambda x: 2 * x
        ),
        "Sine": Function(
            "sin(x)", math.sin, math.cos
        ),
        "Removable discontinuity": Function(
            "(x^2-1)/(x-1)",
            lambda x: (x ** 2 - 1) / (x - 1)
        ),
        "Absolute value": Function(
            "|x|", abs
        ),
    }

    print("LIMITS AND CONTINUITY")

    quadratic = functions["Quadratic"]

    result = NumericalCalculus.limit(
        quadratic, 2.0
    )

    print("\nLimit of x^2 as x approaches 2")
    print(result)

    print("\nContinuity of x^2 at 2")
    print(
        NumericalCalculus.continuity(
            quadratic, 2.0
        )
    )

    removable = functions["Removable discontinuity"]

    print("\nRemovable discontinuity near x=1")
    print(
        NumericalCalculus.limit(
            removable, 1.0
        )
    )

    print("\nContinuity of |x| at 0")
    print(
        NumericalCalculus.continuity(
            functions["Absolute value"], 0.0
        )
    )

    print("\nNUMERICAL DERIVATIVES")

    for name, function in functions.items():
        try:
            result = NumericalCalculus.derivative(
                function, 2.0
            )
            print(
                f"{name}: {result.value:.8f} "
                f"({result.method})"
            )
        except CalculusError as exc:
            print(f"{name}: {exc}")

    print("\nONE-SIDED DERIVATIVES OF |x| AT ZERO")

    absolute = functions["Absolute value"]

    print(
        "Left:",
        NumericalCalculus.one_sided_derivative(
            absolute, 0, "left"
        )
    )

    print(
        "Right:",
        NumericalCalculus.one_sided_derivative(
            absolute, 0, "right"
        )
    )


class CalculusTests(unittest.TestCase):

    def test_power_rule(self):
        expression = Power(Variable(), 3)
        derivative = expression.differentiate()
        self.assertAlmostEqual(derivative.evaluate(2), 12)

    def test_product_rule(self):
        expression = Multiply(
            Power(Variable(), 2),
            Power(Variable(), 3)
        )
        derivative = expression.differentiate()
        self.assertAlmostEqual(derivative.evaluate(2), 80)

    def test_chain_rule(self):
        expression = Sin(Power(Variable(), 2))
        derivative = expression.differentiate()

        expected = 4 * math.cos(4)
        self.assertAlmostEqual(
            derivative.evaluate(2), expected
        )

    def test_logarithm_rule(self):
        derivative = Log(Variable()).differentiate()
        self.assertAlmostEqual(derivative.evaluate(2), 0.5)

    def test_numerical_derivative(self):
        function = Function("x^2", lambda x: x * x)
        result = NumericalCalculus.derivative(function, 3)
        self.assertAlmostEqual(result.value, 6, places=5)

    def test_continuity(self):
        function = Function("x^2", lambda x: x * x)
        result = NumericalCalculus.continuity(function, 2)
        self.assertEqual(
            result.status, ContinuityStatus.CONTINUOUS
        )

    def test_log_domain(self):
        with self.assertRaises(DomainError):
            Log(Variable()).evaluate(-1)

    def test_invalid_step(self):
        with self.assertRaises(InvalidInputError):
            NumericalCalculus.validate_step(0)


if __name__ == "__main__":
    demonstrate_numerical_calculus()
    demonstrate_derivative_rules()

    print("\nRUNNING VALIDATION TESTS")

    unittest.main(argv=["calculus"], exit=False)
