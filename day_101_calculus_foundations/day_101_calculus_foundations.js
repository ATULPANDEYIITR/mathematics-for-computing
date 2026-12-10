"use strict";

/*
 * CALCULUS FOUNDATIONS
 * Limits, continuity, derivatives, and derivative rules.
 *
 * Runtime: Node.js 18+
 * Dependencies: None
 */

const { EventEmitter } = require("node:events");
const assert = require("node:assert/strict");

class CalculusError extends Error {}
class DomainError extends CalculusError {}
class ValidationError extends CalculusError {}

const Status = Object.freeze({
    CONTINUOUS: "CONTINUOUS",
    DISCONTINUOUS: "DISCONTINUOUS",
    UNDEFINED: "UNDEFINED",
    INCONCLUSIVE: "INCONCLUSIVE"
});

function validateNumber(value, name = "value") {
    if (
        typeof value !== "number" ||
        !Number.isFinite(value)
    ) {
        throw new ValidationError(`${name} must be finite.`);
    }
    return value;
}

class MathematicalFunction {
    constructor(name, evaluator) {
        if (!name || typeof name !== "string") {
            throw new ValidationError("A function name is required.");
        }

        if (typeof evaluator !== "function") {
            throw new ValidationError("Evaluator must be callable.");
        }

        this.name = name;
        this.evaluator = evaluator;
    }

    evaluate(x) {
        validateNumber(x, "x");

        let result;

        try {
            result = this.evaluator(x);
        } catch (error) {
            if (error instanceof CalculusError) throw error;
            throw new DomainError(
                `${this.name}: ${error.message}`
            );
        }

        return validateNumber(result, "function result");
    }
}

class Expression {
    evaluate(x) {
        throw new Error("Expression evaluation is not implemented.");
    }

    derivative() {
        throw new Error("Differentiation is not implemented.");
    }
}

class NumberExpression extends Expression {
    constructor(value) {
        super();
        this.value = validateNumber(value);
        Object.freeze(this);
    }

    evaluate() {
        return this.value;
    }

    derivative() {
        return new NumberExpression(0);
    }
}

class VariableExpression extends Expression {
    evaluate(x) {
        return validateNumber(x);
    }

    derivative() {
        return new NumberExpression(1);
    }
}

class BinaryExpression extends Expression {
    constructor(left, right) {
        super();

        if (!(left instanceof Expression) ||
            !(right instanceof Expression)) {
            throw new ValidationError("Invalid expression operands.");
        }

        this.left = left;
        this.right = right;
    }
}

class Addition extends BinaryExpression {
    evaluate(x) {
        return this.left.evaluate(x) + this.right.evaluate(x);
    }

    derivative() {
        return new Addition(
            this.left.derivative(),
            this.right.derivative()
        );
    }
}

class Multiplication extends BinaryExpression {
    evaluate(x) {
        return this.left.evaluate(x) * this.right.evaluate(x);
    }

    derivative() {
        return new Addition(
            new Multiplication(
                this.left.derivative(), this.right
            ),
            new Multiplication(
                this.left, this.right.derivative()
            )
        );
    }
}

class IntegerPower extends Expression {
    constructor(base, exponent) {
        super();

        if (!(base instanceof Expression)) {
            throw new ValidationError("Invalid power base.");
        }

        if (!Number.isSafeInteger(exponent)) {
            throw new ValidationError("Exponent must be a safe integer.");
        }

        this.base = base;
        this.exponent = exponent;
    }

    evaluate(x) {
        const result = this.base.evaluate(x) ** this.exponent;

        if (!Number.isFinite(result)) {
            throw new DomainError("Power result is not finite.");
        }

        return result;
    }

    derivative() {
        if (this.exponent === 0) {
            return new NumberExpression(0);
        }

        return new Multiplication(
            new Multiplication(
                new NumberExpression(this.exponent),
                new IntegerPower(this.base, this.exponent - 1)
            ),
            this.base.derivative()
        );
    }
}

class Sine extends Expression {
    constructor(argument) {
        super();
        this.argument = argument;
    }

    evaluate(x) {
        return Math.sin(this.argument.evaluate(x));
    }

    derivative() {
        return new Multiplication(
            new Cosine(this.argument),
            this.argument.derivative()
        );
    }
}

class Cosine extends Expression {
    constructor(argument) {
        super();
        this.argument = argument;
    }

    evaluate(x) {
        return Math.cos(this.argument.evaluate(x));
    }

    derivative() {
        return new Multiplication(
            new NumberExpression(-1),
            new Multiplication(
                new Sine(this.argument),
                this.argument.derivative()
            )
        );
    }
}

class NaturalLog extends Expression {
    constructor(argument) {
        super();
        this.argument = argument;
    }

    evaluate(x) {
        const value = this.argument.evaluate(x);

        if (value <= 0) {
            throw new DomainError("Logarithm requires positive input.");
        }

        return Math.log(value);
    }

    derivative() {
        return new Multiplication(
            new IntegerPower(this.argument, -1),
            this.argument.derivative()
        );
    }
}

class CalculusEngine extends EventEmitter {
    constructor(options = {}) {
        super();

        this.tolerance = options.tolerance ?? 1e-5;
        this.iterations = options.iterations ?? 30;
        this.history = [];

        if (
            !Number.isFinite(this.tolerance) ||
            this.tolerance <= 0 ||
            !Number.isInteger(this.iterations) ||
            this.iterations < 3
        ) {
            throw new ValidationError("Invalid engine configuration.");
        }
    }

    record(operation, result) {
        const event = Object.freeze({
            operation,
            result,
            timestamp: new Date().toISOString()
        });

        this.history.push(event);
        this.emit("calculation", event);

        return result;
    }

    derivative(fn, x) {
        validateNumber(x);

        const h = Math.pow(Number.EPSILON, 1 / 4) *
            Math.max(1, Math.abs(x));

        const central = step =>
            (
                fn.evaluate(x + step) -
                fn.evaluate(x - step)
            ) / (2 * step);

        const coarse = central(h);
        const fine = central(h / 2);

        const value = fine + (fine - coarse) / 3;

        return this.record("derivative", {
            value,
            errorEstimate: Math.abs(value - fine),
            method: "Richardson extrapolation"
        });
    }

    async derivativeAsync(fn, x) {
        // Yield control so concurrent consumers can process events.
        await Promise.resolve();
        return this.derivative(fn, x);
    }

    limit(fn, point) {
        validateNumber(point);

        const left = [];
        const right = [];

        for (let i = 0; i < this.iterations; i++) {
            const h = 0.1 / (2 ** i);

            if (h < 1e-12) break;

            try {
                left.push(fn.evaluate(point - h));
                right.push(fn.evaluate(point + h));
            } catch (error) {
                if (!(error instanceof DomainError)) throw error;
            }
        }

        if (left.length < 3 || right.length < 3) {
            return this.record("limit", {
                exists: false,
                reason: "Insufficient valid samples."
            });
        }

        const average = values =>
            values.slice(-3).reduce((a, b) => a + b, 0) / 3;

        const spread = values =>
            Math.max(...values.slice(-3)) -
            Math.min(...values.slice(-3));

        const leftLimit = average(left);
        const rightLimit = average(right);

        const stable =
            spread(left) <= this.tolerance &&
            spread(right) <= this.tolerance;

        const equal =
            Math.abs(leftLimit - rightLimit) <= this.tolerance;

        return this.record("limit", {
            exists: stable && equal,
            leftLimit,
            rightLimit,
            value: stable && equal
                ? (leftLimit + rightLimit) / 2
                : null
        });
    }

    continuity(fn, point) {
        let functionValue;

        try {
            functionValue = fn.evaluate(point);
        } catch (error) {
            if (!(error instanceof DomainError)) throw error;

            return this.record("continuity", {
                status: Status.UNDEFINED,
                explanation: "Function is undefined at the point."
            });
        }

        const limit = this.limit(fn, point);

        if (!limit.exists) {
            return this.record("continuity", {
                status: Status.DISCONTINUOUS,
                functionValue,
                limitValue: null
            });
        }

        const continuous =
            Math.abs(functionValue - limit.value) <= this.tolerance;

        return this.record("continuity", {
            status: continuous
                ? Status.CONTINUOUS
                : Status.DISCONTINUOUS,
            functionValue,
            limitValue: limit.value
        });
    }
}

class CalculusApplication {
    constructor() {
        this.engine = new CalculusEngine();
        this.results = new Map();

        this.engine.on("calculation", event => {
            this.results.set(
                `${event.operation}-${this.results.size + 1}`,
                event.result
            );
        });
    }

    run() {
        const functions = {
            quadratic: new MathematicalFunction(
                "x^2",
                x => x * x
            ),
            sine: new MathematicalFunction(
                "sin(x)",
                Math.sin
            ),
            absolute: new MathematicalFunction(
                "|x|",
                Math.abs
            ),
            removable: new MathematicalFunction(
                "(x^2-1)/(x-1)",
                x => {
                    if (x === 1) {
                        throw new DomainError("Division by zero.");
                    }
                    return (x * x - 1) / (x - 1);
                }
            )
        };

        console.log("CALCULUS FOUNDATIONS");

        console.log(
            "\nLimit of x^2 as x approaches 2:",
            this.engine.limit(functions.quadratic, 2)
        );

        console.log(
            "\nContinuity of x^2 at 2:",
            this.engine.continuity(functions.quadratic, 2)
        );

        console.log(
            "\nContinuity of removable function at 1:",
            this.engine.continuity(functions.removable, 1)
        );

        console.log(
            "\nDerivative of x^2 at 3:",
            this.engine.derivative(functions.quadratic, 3)
        );

        console.log(
            "\nContinuity of |x| at 0:",
            this.engine.continuity(functions.absolute, 0)
        );

        this.demonstrateRules();
    }

    demonstrateRules() {
        const x = new VariableExpression();

        const expressions = new Map([
            ["Power rule", new IntegerPower(x, 3)],
            ["Sum rule", new Addition(
                new IntegerPower(x, 2),
                new IntegerPower(x, 3)
            )],
            ["Product rule", new Multiplication(
                new IntegerPower(x, 2),
                new IntegerPower(x, 3)
            )],
            ["Chain rule", new Sine(
                new IntegerPower(x, 2)
            )],
            ["Logarithm rule", new NaturalLog(x)]
        ]);

        console.log("\nSYMBOLIC DERIVATIVE RULES");

        for (const [name, expression] of expressions) {
            const derivative = expression.derivative();

            console.log(
                `${name}: derivative at x=2 =`,
                derivative.evaluate(2)
            );
        }
    }
}

async function runTests() {
    const x = new VariableExpression();

    assert.equal(
        new IntegerPower(x, 3).derivative().evaluate(2),
        12
    );

    assert.equal(
        new NaturalLog(x).derivative().evaluate(2),
        0.5
    );

    const product = new Multiplication(
        new IntegerPower(x, 2),
        new IntegerPower(x, 3)
    );

    assert.equal(product.derivative().evaluate(2), 80);

    const engine = new CalculusEngine();

    const quadratic = new MathematicalFunction(
        "x^2", value => value * value
    );

    assert.ok(
        Math.abs(engine.derivative(quadratic, 3).value - 6) < 1e-5
    );

    assert.equal(
        engine.continuity(quadratic, 2).status,
        Status.CONTINUOUS
    );

    await assert.rejects(
        engine.derivativeAsync(quadratic, Infinity),
        ValidationError
    );

    assert.throws(
        () => new NaturalLog(x).evaluate(-1),
        DomainError
    );

    console.log("\nAll JavaScript tests passed.");
}

async function main() {
    const application = new CalculusApplication();
    application.run();
    await runTests();
}

main().catch(error => {
    console.error("Execution failed:", error.message);
    process.exitCode = 1;
});
