#!/usr/bin/env python3
"""
Optimization Foundations
Objective functions, constraints, minima, maxima, local/global optima.

Problem:
    Minimize and maximize f(x) = x^4 - 4x^2 + x

Subject to:
    x >= -2
    x <= 1.8

The program identifies:
    - Feasible solutions
    - Stationary points
    - Local minima and maxima
    - Global minimum and maximum
    - Objective function values
"""

from dataclasses import dataclass
from typing import List, Tuple
import math


@dataclass
class Candidate:
    x: float
    value: float
    classification: str


class OptimizationError(Exception):
    """Raised when optimization cannot be completed."""


class OptimizationProblem:
    def __init__(
        self,
        lower_bound: float = -2.0,
        upper_bound: float = 1.8,
        steps: int = 2000,
        tolerance: float = 1e-10,
    ):
        if not math.isfinite(lower_bound) or not math.isfinite(upper_bound):
            raise ValueError("Bounds must be finite.")

        if lower_bound >= upper_bound:
            raise ValueError("Lower bound must be smaller than upper bound.")

        if steps < 100:
            raise ValueError("At least 100 search steps are required.")

        if tolerance <= 0 or not math.isfinite(tolerance):
            raise ValueError("Tolerance must be positive and finite.")

        self.lower = lower_bound
        self.upper = upper_bound
        self.steps = steps
        self.tolerance = tolerance

    @staticmethod
    def objective(x: float) -> float:
        return x**4 - 4.0 * x**2 + x

    @staticmethod
    def derivative(x: float) -> float:
        return 4.0 * x**3 - 8.0 * x + 1.0

    @staticmethod
    def second_derivative(x: float) -> float:
        return 12.0 * x**2 - 8.0

    def is_feasible(self, x: float) -> bool:
        return (
            math.isfinite(x)
            and self.lower - self.tolerance <= x
            and x <= self.upper + self.tolerance
        )

    def bisect(self, left: float, right: float) -> float:
        """Find a derivative root using bisection."""

        f_left = self.derivative(left)
        f_right = self.derivative(right)

        if abs(f_left) <= self.tolerance:
            return left

        if abs(f_right) <= self.tolerance:
            return right

        if f_left * f_right > 0:
            raise OptimizationError("Bisection interval has no sign change.")

        for _ in range(100):
            middle = (left + right) / 2.0
            f_middle = self.derivative(middle)

            if abs(f_middle) <= self.tolerance:
                return middle

            if abs(right - left) <= self.tolerance:
                return middle

            if f_left * f_middle < 0:
                right = middle
                f_right = f_middle
            else:
                left = middle
                f_left = f_middle

        return (left + right) / 2.0

    def find_stationary_points(self) -> List[float]:
        """Locate stationary points through derivative sign changes."""

        roots = []
        width = (self.upper - self.lower) / self.steps

        left = self.lower
        f_left = self.derivative(left)

        for index in range(1, self.steps + 1):
            right = self.lower + index * width
            f_right = self.derivative(right)

            if abs(f_left) <= self.tolerance:
                roots.append(left)

            if f_left * f_right < 0:
                roots.append(self.bisect(left, right))

            left = right
            f_left = f_right

        if abs(f_left) <= self.tolerance:
            roots.append(self.upper)

        roots.sort()

        unique_roots = []

        for root in roots:
            if not unique_roots or abs(root - unique_roots[-1]) > 1e-7:
                if self.is_feasible(root):
                    unique_roots.append(root)

        return unique_roots

    def classify_stationary_point(self, x: float) -> str:
        second = self.second_derivative(x)

        if second > self.tolerance:
            return "Local Minimum"

        if second < -self.tolerance:
            return "Local Maximum"

        return "Inconclusive: Higher-order analysis required"

    def optimize(self) -> Tuple[List[Candidate], Candidate, Candidate]:
        stationary_points = self.find_stationary_points()

        candidates = [
            Candidate(
                self.lower,
                self.objective(self.lower),
                "Feasible Boundary",
            ),
            Candidate(
                self.upper,
                self.objective(self.upper),
                "Feasible Boundary",
            ),
        ]

        for x in stationary_points:
            candidates.append(
                Candidate(
                    x,
                    self.objective(x),
                    self.classify_stationary_point(x),
                )
            )

        if not candidates:
            raise OptimizationError("No feasible candidates found.")

        minimum = min(candidates, key=lambda item: item.value)
        maximum = max(candidates, key=lambda item: item.value)

        return candidates, minimum, maximum


def main() -> None:
    try:
        problem = OptimizationProblem()

        candidates, minimum, maximum = problem.optimize()

        print("=" * 65)
        print("OPTIMIZATION FOUNDATIONS")
        print("=" * 65)

        print("\nObjective Function:")
        print("f(x) = x^4 - 4x^2 + x")

        print("\nConstraints:")
        print(f"x >= {problem.lower}")
        print(f"x <= {problem.upper}")

        print("\nFeasible Region:")
        print(f"[{problem.lower}, {problem.upper}]")

        print("\nCandidate Solutions:")
        print("-" * 65)
        print(f"{'x':>15} {'f(x)':>20} {'Classification':>28}")
        print("-" * 65)

        for candidate in sorted(candidates, key=lambda item: item.x):
            print(
                f"{candidate.x:15.8f} "
                f"{candidate.value:20.8f} "
                f"{candidate.classification:>28}"
            )

        print("\nGLOBAL OPTIMUM RESULTS")
        print("-" * 65)

        print("\nGlobal Minimum:")
        print(f"x = {minimum.x:.10f}")
        print(f"f(x) = {minimum.value:.10f}")

        print("\nGlobal Maximum:")
        print(f"x = {maximum.x:.10f}")
        print(f"f(x) = {maximum.value:.10f}")

        print("\nVerification:")
        print(f"Minimum feasible: {problem.is_feasible(minimum.x)}")
        print(f"Maximum feasible: {problem.is_feasible(maximum.x)}")

        print("\nOptimization completed successfully.")

    except (ValueError, OptimizationError, OverflowError) as error:
        print(f"Optimization error: {error}")
        raise SystemExit(1)


if __name__ == "__main__":
    main()
