"use strict";

/**
 * Multivariable Chain Rule and Computational Graphs.
 * Reverse-mode automatic differentiation using JavaScript.
 *
 * f(x, y) = sin(x*y) + exp(x + y^2)
 */

class Node {
    constructor(operation, parents = [], data = 0, name = "") {
        this.operation = operation;
        this.parents = parents;
        this.data = data;
        this.name = name;
        this.value = data;
        this.grad = 0;
    }
}

class ComputationalGraph {
    constructor() {
        this.nodes = [];
    }

    create(operation, parents = [], data = 0, name = "") {
        const node = new Node(operation, parents, data, name);
        this.nodes.push(node);
        return node;
    }

    variable(value, name) {
        this.validateNumber(value);
        return this.create("variable", [], value, name);
    }

    constant(value) {
        this.validateNumber(value);
        return this.create("constant", [], value);
    }

    validateNumber(value) {
        if (typeof value !== "number" || !Number.isFinite(value)) {
            throw new TypeError("Expected a finite numeric value.");
        }
    }

    validateOperands(...nodes) {
        for (const node of nodes) {
            if (!this.nodes.includes(node)) {
                throw new Error("Operand does not belong to this graph.");
            }
        }
    }

    add(a, b) {
        this.validateOperands(a, b);
        return this.create("add", [a, b]);
    }

    subtract(a, b) {
        this.validateOperands(a, b);
        return this.create("sub", [a, b]);
    }

    multiply(a, b) {
        this.validateOperands(a, b);
        return this.create("mul", [a, b]);
    }

    divide(a, b) {
        this.validateOperands(a, b);
        return this.create("div", [a, b]);
    }

    sine(a) {
        this.validateOperands(a);
        return this.create("sin", [a]);
    }

    cosine(a) {
        this.validateOperands(a);
        return this.create("cos", [a]);
    }

    exponential(a) {
        this.validateOperands(a);
        return this.create("exp", [a]);
    }

    logarithm(a) {
        this.validateOperands(a);
        return this.create("log", [a]);
    }

    power(a, exponent) {
        this.validateOperands(a);
        this.validateNumber(exponent);
        return this.create("pow", [a], exponent);
    }

    forward() {
        for (const node of this.nodes) {
            const p = node.parents.map(parent => parent.value);

            switch (node.operation) {
                case "variable":
                case "constant":
                    node.value = node.data;
                    break;
                case "add":
                    node.value = p[0] + p[1];
                    break;
                case "sub":
                    node.value = p[0] - p[1];
                    break;
                case "mul":
                    node.value = p[0] * p[1];
                    break;
                case "div":
                    if (p[1] === 0) {
                        throw new RangeError("Division by zero.");
                    }
                    node.value = p[0] / p[1];
                    break;
                case "sin":
                    node.value = Math.sin(p[0]);
                    break;
                case "cos":
                    node.value = Math.cos(p[0]);
                    break;
                case "exp":
                    node.value = Math.exp(p[0]);
                    break;
                case "log":
                    if (p[0] <= 0) {
                        throw new RangeError(
                            "Logarithm requires a positive input."
                        );
                    }
                    node.value = Math.log(p[0]);
                    break;
                case "pow":
                    node.value = p[0] ** node.data;
                    break;
                default:
                    throw new Error("Unsupported operation.");
            }

            this.validateNumber(node.value);
        }
    }

    backward(output) {
        this.validateOperands(output);

        for (const node of this.nodes) {
            node.grad = 0;
        }

        output.grad = 1;

        for (let i = this.nodes.length - 1; i >= 0; i--) {
            const node = this.nodes[i];
            const p = node.parents;
            const g = node.grad;

            switch (node.operation) {
                case "variable":
                case "constant":
                    break;

                case "add":
                    p[0].grad += g;
                    p[1].grad += g;
                    break;

                case "sub":
                    p[0].grad += g;
                    p[1].grad -= g;
                    break;

                case "mul":
                    p[0].grad += g * p[1].value;
                    p[1].grad += g * p[0].value;
                    break;

                case "div":
                    p[0].grad += g / p[1].value;
                    p[1].grad -= g * p[0].value / (p[1].value ** 2);
                    break;

                case "sin":
                    p[0].grad += g * Math.cos(p[0].value);
                    break;

                case "cos":
                    p[0].grad -= g * Math.sin(p[0].value);
                    break;

                case "exp":
                    p[0].grad += g * node.value;
                    break;

                case "log":
                    p[0].grad += g / p[0].value;
                    break;

                case "pow":
                    if (node.data !== 0) {
                        p[0].grad +=
                            g * node.data * (p[0].value ** (node.data - 1));
                    }
                    break;
            }

            this.validateNumber(node.grad);
        }
    }

    gradient(output, variables) {
        this.forward();
        this.backward(output);

        return Object.fromEntries(
            variables.map(variable => [variable.name, variable.grad])
        );
    }
}

function evaluateFunction(x, y) {
    return Math.sin(x * y) + Math.exp(x + y * y);
}

function finiteDifference(x, y, h = 1e-6) {
    const dx =
        (evaluateFunction(x + h, y) -
            evaluateFunction(x - h, y)) / (2 * h);

    const dy =
        (evaluateFunction(x, y + h) -
            evaluateFunction(x, y - h)) / (2 * h);

    return { dx, dy };
}

function main() {
    const xValue = 1.2;
    const yValue = 0.7;

    const graph = new ComputationalGraph();

    const x = graph.variable(xValue, "x");
    const y = graph.variable(yValue, "y");

    const xy = graph.multiply(x, y);
    const firstTerm = graph.sine(xy);

    const ySquared = graph.power(y, 2);
    const exponentArgument = graph.add(x, ySquared);
    const secondTerm = graph.exponential(exponentArgument);

    const output = graph.add(firstTerm, secondTerm);

    const gradients = graph.gradient(output, [x, y]);
    const numerical = finiteDifference(xValue, yValue);

    console.log("MULTIVARIABLE CHAIN RULE");
    console.log("---------------------------------------------");
    console.log("f(x,y) = sin(x*y) + exp(x+y^2)");
    console.log(`x = ${xValue}, y = ${yValue}`);
    console.log(`f(x,y) = ${output.value.toFixed(10)}`);
    console.log(`df/dx = ${gradients.x.toFixed(10)}`);
    console.log(`df/dy = ${gradients.y.toFixed(10)}`);

    console.log("\nFinite Difference Verification");
    console.log(`Numerical df/dx = ${numerical.dx.toFixed(10)}`);
    console.log(`Numerical df/dy = ${numerical.dy.toFixed(10)}`);

    const tolerance = 1e-6;

    if (
        Math.abs(gradients.x - numerical.dx) > tolerance ||
        Math.abs(gradients.y - numerical.dy) > tolerance
    ) {
        throw new Error("Gradient verification failed.");
    }

    console.log("\nGradient verification: PASSED");
}

main();
