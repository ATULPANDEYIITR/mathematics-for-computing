#!/usr/bin/env python3
"""
Gradient-Based Optimization
Implements gradient descent with:
- Analytical gradients
- Configurable learning rate
- Convergence detection
- Gradient clipping
- Optimization history
- Multiple starting points
- Learning-rate validation

Objective function:
f(x, y) = (x - 3)^2 + 2(y + 2)^2

Global minimum: (3, -2)
Minimum value: 0
"""

from dataclasses import dataclass
from typing import List, Tuple
import math
import json


@dataclass
class OptimizationConfig:
    learning_rate: float = 0.1
    tolerance: float = 1e-8
    max_iterations: int = 10000
    gradient_clip: float = 100.0
    patience: int = 5


@dataclass
class OptimizationResult:
    point: Tuple[float, float]
    function_value: float
    iterations: int
    converged: bool
    reason: str
    history: List[dict]


class GradientDescent:
    def __init__(self, config: OptimizationConfig):
        if not math.isfinite(config.learning_rate) or config.learning_rate <= 0:
            raise ValueError("Learning rate must be positive and finite.")

        if not math.isfinite(config.tolerance) or config.tolerance <= 0:
            raise ValueError("Tolerance must be positive and finite.")

        if config.max_iterations <= 0:
            raise ValueError("Maximum iterations must be positive.")

        if not math.isfinite(config.gradient_clip) or config.gradient_clip <= 0:
            raise ValueError("Gradient clipping threshold must be positive.")

        if config.patience <= 0:
            raise ValueError("Patience must be positive.")

        self.config = config

    @staticmethod
    def objective(x: float, y: float) -> float:
        return (x - 3.0) ** 2 + 2.0 * (y + 2.0) ** 2

    @staticmethod
    def gradient(x: float, y: float) -> Tuple[float, float]:
        return 2.0 * (x - 3.0), 4.0 * (y + 2.0)

    def optimize(self, initial: Tuple[float, float]) -> OptimizationResult:
        x, y = initial

        if not all(math.isfinite(v) for v in (x, y)):
            raise ValueError("Initial coordinates must be finite.")

        history = []
        stable_iterations = 0
        converged = False
        reason = "Maximum iterations reached"

        previous_value = self.objective(x, y)

        for iteration in range(self.config.max_iterations + 1):
            value = self.objective(x, y)
            gx, gy = self.gradient(x, y)
            gradient_norm = math.hypot(gx, gy)

            history.append({
                "iteration": iteration,
                "x": x,
                "y": y,
                "objective": value,
                "gradient_norm": gradient_norm,
                "learning_rate": self.config.learning_rate
            })

            if not all(math.isfinite(v) for v in (value, gradient_norm)):
                reason = "Numerical instability detected"
                break

            if gradient_norm <= self.config.tolerance:
                converged = True
                reason = "Gradient norm reached tolerance"
                break

            if iteration == self.config.max_iterations:
                break

            # Gradient clipping prevents excessively large updates.
            if gradient_norm > self.config.gradient_clip:
                scale = self.config.gradient_clip / gradient_norm
                gx *= scale
                gy *= scale

            next_x = x - self.config.learning_rate * gx
            next_y = y - self.config.learning_rate * gy

            if not math.isfinite(next_x) or not math.isfinite(next_y):
                reason = "Numerical overflow detected"
                break

            next_value = self.objective(next_x, next_y)

            if not math.isfinite(next_value):
                reason = "Non-finite objective detected"
                break

            if abs(previous_value - next_value) <= self.config.tolerance:
                stable_iterations += 1
            else:
                stable_iterations = 0

            if stable_iterations >= self.config.patience:
                x, y = next_x, next_y
                converged = True
                reason = "Objective improvement stabilized"
                break

            x, y = next_x, next_y
            previous_value = next_value

        return OptimizationResult(
            point=(x, y),
            function_value=self.objective(x, y),
            iterations=len(history) - 1,
            converged=converged,
            reason=reason,
            history=history
        )


def run_experiments():
    learning_rates = [0.01, 0.05, 0.1, 0.2, 0.3]

    print("GRADIENT-BASED OPTIMIZATION")
    print("=" * 65)
    print("Objective: f(x,y) = (x-3)^2 + 2(y+2)^2")
    print("Expected minimum: (3, -2)")
    print()

    results = []

    for rate in learning_rates:
        config = OptimizationConfig(
            learning_rate=rate,
            tolerance=1e-8,
            max_iterations=10000
        )

        optimizer = GradientDescent(config)
        result = optimizer.optimize((10.0, 8.0))

        results.append({
            "learning_rate": rate,
            "minimum": result.point,
            "function_value": result.function_value,
            "iterations": result.iterations,
            "converged": result.converged,
            "reason": result.reason
        })

        print(f"Learning rate: {rate}")
        print(f"Minimum: {result.point}")
        print(f"Objective: {result.function_value:.12f}")
        print(f"Iterations: {result.iterations}")
        print(f"Converged: {result.converged}")
        print(f"Reason: {result.reason}")
        print("-" * 65)

    with open("optimization_results.json", "w", encoding="utf-8") as file:
        json.dump(results, file, indent=4)

    print("Results saved to optimization_results.json")


if __name__ == "__main__":
    run_experiments()
