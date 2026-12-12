#!/usr/bin/env python3
"""Multivariable Chain Rule and Computational Graphs.

Implements reverse-mode automatic differentiation on a computational DAG.
Example function:
    f(x, y) = sin(x*y) + exp(x + y*y)
"""

from __future__ import annotations

import math
from dataclasses import dataclass, field
from typing import List, Optional


@dataclass
class Node:
    op: str
    parents: tuple["Node", ...] = ()
    data: float = 0.0
    grad: float = 0.0
    name: str = ""
    value: float = field(init=False, default=0.0)

    def __post_init__(self):
        self.value = self.data


class ComputationalGraph:
    def __init__(self):
        self.nodes: List[Node] = []

    def add_node(self, op, parents=(), data=0.0, name=""):
        node = Node(op, tuple(parents), float(data), name=name)
        self.nodes.append(node)
        return node

    def variable(self, value, name):
        return self.add_node("variable", data=value, name=name)

    def constant(self, value):
        return self.add_node("constant", data=value)

    def add(self, a, b):
        return self.add_node("add", (a, b))

    def subtract(self, a, b):
        return self.add_node("sub", (a, b))

    def multiply(self, a, b):
        return self.add_node("mul", (a, b))

    def divide(self, a, b):
        return self.add_node("div", (a, b))

    def sine(self, a):
        return self.add_node("sin", (a,))

    def cosine(self, a):
        return self.add_node("cos", (a,))

    def exponential(self, a):
        return self.add_node("exp", (a,))

    def logarithm(self, a):
        return self.add_node("log", (a,))

    def power(self, a, exponent):
        return self.add_node("pow", (a,), float(exponent))

    def forward(self):
        for node in self.nodes:
            p = [parent.value for parent in node.parents]

            if node.op in ("variable", "constant"):
                node.value = node.data
            elif node.op == "add":
                node.value = p[0] + p[1]
            elif node.op == "sub":
                node.value = p[0] - p[1]
            elif node.op == "mul":
                node.value = p[0] * p[1]
            elif node.op == "div":
                if p[1] == 0:
                    raise ZeroDivisionError("Division by zero.")
                node.value = p[0] / p[1]
            elif node.op == "sin":
                node.value = math.sin(p[0])
            elif node.op == "cos":
                node.value = math.cos(p[0])
            elif node.op == "exp":
                node.value = math.exp(p[0])
            elif node.op == "log":
                if p[0] <= 0:
                    raise ValueError("Logarithm requires a positive input.")
                node.value = math.log(p[0])
            elif node.op == "pow":
                node.value = p[0] ** node.data
            else:
                raise ValueError(f"Unsupported operation: {node.op}")

            if not math.isfinite(node.value):
                raise OverflowError(f"Non-finite result at operation {node.op}.")

    def backward(self, output):
        if output not in self.nodes:
            raise ValueError("Output does not belong to this graph.")

        for node in self.nodes:
            node.grad = 0.0

        output.grad = 1.0

        for node in reversed(self.nodes):
            p = node.parents
            g = node.grad

            if node.op in ("variable", "constant"):
                continue
            elif node.op == "add":
                p[0].grad += g
                p[1].grad += g
            elif node.op == "sub":
                p[0].grad += g
                p[1].grad -= g
            elif node.op == "mul":
                p[0].grad += g * p[1].value
                p[1].grad += g * p[0].value
            elif node.op == "div":
                p[0].grad += g / p[1].value
                p[1].grad -= g * p[0].value / p[1].value**2
            elif node.op == "sin":
                p[0].grad += g * math.cos(p[0].value)
            elif node.op == "cos":
                p[0].grad -= g * math.sin(p[0].value)
            elif node.op == "exp":
                p[0].grad += g * node.value
            elif node.op == "log":
                p[0].grad += g / p[0].value
            elif node.op == "pow":
                exponent = node.data
                if exponent != 0:
                    p[0].grad += (
                        g * exponent * p[0].value ** (exponent - 1)
                    )

    def gradient(self, output, variables):
        self.forward()
        self.backward(output)
        return {v.name: v.grad for v in variables}


def finite_difference(function, x, y, h=1e-6):
    dx = (function(x + h, y) - function(x - h, y)) / (2 * h)
    dy = (function(x, y + h) - function(x, y - h)) / (2 * h)
    return dx, dy


def main():
    x_value = 1.2
    y_value = 0.7

    graph = ComputationalGraph()

    x = graph.variable(x_value, "x")
    y = graph.variable(y_value, "y")

    xy = graph.multiply(x, y)
    first_term = graph.sine(xy)

    y_squared = graph.power(y, 2)
    exponent_argument = graph.add(x, y_squared)
    second_term = graph.exponential(exponent_argument)

    output = graph.add(first_term, second_term)

    gradients = graph.gradient(output, [x, y])

    def function(a, b):
        return math.sin(a * b) + math.exp(a + b * b)

    numerical = finite_difference(function, x_value, y_value)

    print("MULTIVARIABLE CHAIN RULE")
    print("-" * 45)
    print("Function: f(x,y) = sin(x*y) + exp(x+y^2)")
    print(f"x = {x_value}, y = {y_value}")
    print(f"f(x,y) = {output.value:.10f}")
    print(f"df/dx = {gradients['x']:.10f}")
    print(f"df/dy = {gradients['y']:.10f}")
    print("\nFinite Difference Verification")
    print(f"Numerical df/dx = {numerical[0]:.10f}")
    print(f"Numerical df/dy = {numerical[1]:.10f}")

    assert math.isclose(
        gradients["x"], numerical[0], rel_tol=1e-6, abs_tol=1e-6
    )
    assert math.isclose(
        gradients["y"], numerical[1], rel_tol=1e-6, abs_tol=1e-6
    )

    print("\nGradient verification: PASSED")


if __name__ == "__main__":
    main()
