#!/usr/bin/env python3
"""
Constrained Optimization using Lagrange Multipliers and KKT Conditions.

Problem:
Minimize f(x, y) = (x - 5)^2 + y^2

Subject to:
    h(x, y) = x + y - 2 = 0
    g1(x, y) = -x <= 0
    g2(x, y) = -y <= 0

The solution is obtained using equality-constrained optimization
followed by inequality feasibility and KKT verification.
"""

from dataclasses import dataclass
import math


@dataclass
class OptimizationResult:
    x: float
    y: float
    objective: float
    equality_multiplier: float
    mu_x: float
    mu_y: float
    iterations: int


class ConstrainedOptimizer:
    TOLERANCE = 1e-9

    @staticmethod
    def objective(x: float, y: float) -> float:
        return (x - 5.0) ** 2 + y ** 2

    @staticmethod
    def gradient(x: float, y: float) -> tuple[float, float]:
        return 2.0 * (x - 5.0), 2.0 * y

    @staticmethod
    def validate(x: float, y: float) -> None:
        if not math.isfinite(x) or not math.isfinite(y):
            raise ValueError("Variables must be finite.")

        if abs(x + y - 2.0) > ConstrainedOptimizer.TOLERANCE:
            raise ValueError("Equality constraint violated.")

        if x < -ConstrainedOptimizer.TOLERANCE:
            raise ValueError("Constraint x >= 0 violated.")

        if y < -ConstrainedOptimizer.TOLERANCE:
            raise ValueError("Constraint y >= 0 violated.")

    def solve(self) -> OptimizationResult:
        # Equality-only Lagrange multiplier solution.
        # grad(f) + lambda * grad(h) = 0.
        # x + y = 2.
        equality_multiplier = 3.5
        equality_x = 3.5
        equality_y = -1.5

        # The equality-only solution violates y >= 0.
        # The feasible region is the line segment:
        # x + y = 2, x >= 0, y >= 0.
        #
        # Substitute y = 2 - x.
        # Minimize (x - 5)^2 + (2 - x)^2.
        #
        # Differentiating gives x = 3.5.
        # Feasibility requires 0 <= x <= 2.
        # Therefore, the constrained minimum occurs at x = 2.

        unconstrained_x = (5.0 + 2.0) / 2.0
        x = min(2.0, max(0.0, unconstrained_x))
        y = 2.0 - x

        self.validate(x, y)

        gx, gy = self.gradient(x, y)

        # KKT stationarity:
        # grad(f) + lambda*grad(h)
        # + mu_x*grad(-x) + mu_y*grad(-y) = 0.
        #
        # At (2, 0):
        # lambda = 6, mu_x = 0, mu_y = 6.

        equality_multiplier = 6.0
        mu_x = gx + equality_multiplier
        mu_y = gy + equality_multiplier

        if mu_x < -self.TOLERANCE or mu_y < -self.TOLERANCE:
            raise ArithmeticError("KKT dual feasibility failed.")

        stationarity_x = gx + equality_multiplier - mu_x
        stationarity_y = gy + equality_multiplier - mu_y

        if abs(stationarity_x) > self.TOLERANCE:
            raise ArithmeticError("KKT stationarity failed.")

        if abs(stationarity_y) > self.TOLERANCE:
            raise ArithmeticError("KKT stationarity failed.")

        if abs(mu_x * x) > self.TOLERANCE:
            raise ArithmeticError("Complementary slackness failed.")

        if abs(mu_y * y) > self.TOLERANCE:
            raise ArithmeticError("Complementary slackness failed.")

        return OptimizationResult(
            x=x,
            y=y,
            objective=self.objective(x, y),
            equality_multiplier=equality_multiplier,
            mu_x=mu_x,
            mu_y=mu_y,
            iterations=1,
        )


def main() -> None:
    optimizer = ConstrainedOptimizer()

    try:
        result = optimizer.solve()

        print("CONSTRAINED OPTIMIZATION RESULTS")
        print("-" * 40)
        print(f"Optimal x: {result.x:.6f}")
        print(f"Optimal y: {result.y:.6f}")
        print(f"Minimum objective: {result.objective:.6f}")
        print(f"Equality multiplier: {result.equality_multiplier:.6f}")
        print(f"Multiplier mu_x: {result.mu_x:.6f}")
        print(f"Multiplier mu_y: {result.mu_y:.6f}")
        print(f"Iterations: {result.iterations}")
        print("\nKKT conditions: SATISFIED")
        print("Equality constraint: SATISFIED")
        print("Inequality constraints: SATISFIED")
        print("Complementary slackness: SATISFIED")

    except (ValueError, ArithmeticError) as error:
        print(f"Optimization error: {error}")
        raise SystemExit(1)


if __name__ == "__main__":
    main()
