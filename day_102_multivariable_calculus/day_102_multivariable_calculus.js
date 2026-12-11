"use strict";

/*
 * Multivariable Calculus: Event-driven numerical analysis.
 *
 * Scalar field:
 * f(x,y,z) = x²y + 3yz² + sin(x)
 *
 * Node.js standard library only.
 */

const { EventEmitter } = require("node:events");
const fs = require("node:fs/promises");

class CalculusError extends Error {}
class DimensionError extends CalculusError {}
class NumericalError extends CalculusError {}

const FIELD_DIMENSION = 3;
const DEFAULT_STEP = 1e-5;

function validateVector(vector, expectedDimension = null) {
    if (!Array.isArray(vector) || vector.length === 0) {
        throw new DimensionError("A non-empty vector is required.");
    }

    if (
        expectedDimension !== null &&
        vector.length !== expectedDimension
    ) {
        throw new DimensionError("Unexpected vector dimension.");
    }

    if (!vector.every(Number.isFinite)) {
        throw new TypeError("Vector components must be finite numbers.");
    }
}

function dot(a, b) {
    validateVector(a);
    validateVector(b, a.length);

    return a.reduce((sum, value, index) => {
        return sum + value * b[index];
    }, 0);
}

function magnitude(vector) {
    validateVector(vector);

    // Scaled hypot avoids unnecessary overflow for large components.
    return Math.hypot(...vector);
}

function normalize(vector) {
    const length = magnitude(vector);

    if (length === 0) {
        throw new RangeError("Cannot normalize a zero vector.");
    }

    return vector.map(value => value / length);
}

function scalarField([x, y, z]) {
    return x * x * y + 3 * y * z * z + Math.sin(x);
}

function analyticalGradient([x, y, z]) {
    return [
        2 * x * y + Math.cos(x),
        x * x + 3 * z * z,
        6 * y * z
    ];
}

class CalculusEngine extends EventEmitter {
    #function;
    #dimension;
    #step;
    #calculationCount = 0;

    constructor(fn, dimension, step = DEFAULT_STEP) {
        super();

        if (typeof fn !== "function") {
            throw new TypeError("A scalar function is required.");
        }

        if (!Number.isInteger(dimension) || dimension < 1) {
            throw new RangeError("Dimension must be a positive integer.");
        }

        if (!Number.isFinite(step) || step <= 0) {
            throw new RangeError("Step size must be positive and finite.");
        }

        this.#function = fn;
        this.#dimension = dimension;
        this.#step = step;
    }

    get calculationCount() {
        return this.#calculationCount;
    }

    evaluate(point) {
        validateVector(point, this.#dimension);

        const result = this.#function([...point]);

        if (!Number.isFinite(result)) {
            throw new NumericalError("Scalar function returned invalid output.");
        }

        return result;
    }

    partialDerivative(point, variable, step = this.#step) {
        validateVector(point, this.#dimension);

        if (!Number.isInteger(variable) ||
            variable < 0 ||
            variable >= this.#dimension) {
            throw new RangeError("Invalid variable index.");
        }

        if (!Number.isFinite(step) || step <= 0) {
            throw new RangeError("Invalid differentiation step.");
        }

        const forward = [...point];
        const backward = [...point];

        forward[variable] += step;
        backward[variable] -= step;

        const result = (
            this.evaluate(forward) - this.evaluate(backward)
        ) / (2 * step);

        if (!Number.isFinite(result)) {
            throw new NumericalError("Partial derivative is invalid.");
        }

        return result;
    }

    gradient(point) {
        validateVector(point, this.#dimension);

        const components = Array.from(
            { length: this.#dimension },
            (_, index) => this.partialDerivative(point, index)
        );

        return Object.freeze({
            point: Object.freeze([...point]),
            components: Object.freeze(components),
            magnitude: magnitude(components)
        });
    }

    directionalDerivative(point, direction) {
        validateVector(direction, this.#dimension);

        const unitDirection = normalize(direction);
        const gradient = this.gradient(point);

        return Object.freeze({
            unitDirection: Object.freeze(unitDirection),
            derivative: dot(gradient.components, unitDirection)
        });
    }

    secondPartialDerivative(point, i, j) {
        validateVector(point, this.#dimension);

        if (![i, j].every(
            index => Number.isInteger(index) &&
                index >= 0 &&
                index < this.#dimension
        )) {
            throw new RangeError("Invalid second derivative indices.");
        }

        const h = this.#step;

        if (i === j) {
            const plus = [...point];
            const minus = [...point];

            plus[i] += h;
            minus[i] -= h;

            return (
                this.evaluate(plus) -
                2 * this.evaluate(point) +
                this.evaluate(minus)
            ) / (h * h);
        }

        const points = [];

        for (const signI of [1, -1]) {
            for (const signJ of [1, -1]) {
                const p = [...point];
                p[i] += signI * h;
                p[j] += signJ * h;
                points.push(p);
            }
        }

        const [pp, pm, mp, mm] = points;

        return (
            this.evaluate(pp) -
            this.evaluate(pm) -
            this.evaluate(mp) +
            this.evaluate(mm)
        ) / (4 * h * h);
    }

    async process(request) {
        const { id, point, direction } = request;

        if (typeof id !== "string" || id.trim() === "") {
            throw new TypeError("A calculation identifier is required.");
        }

        // Yield to the event loop before processing a potentially
        // expensive batch of calculations.
        await new Promise(resolve => setImmediate(resolve));

        const value = this.evaluate(point);
        const gradient = this.gradient(point);
        const directional = this.directionalDerivative(point, direction);

        const result = Object.freeze({
            id,
            value,
            gradient,
            directional
        });

        this.#calculationCount++;

        this.emit("calculation:completed", result);

        return result;
    }
}

async function run() {
    const engine = new CalculusEngine(scalarField, FIELD_DIMENSION);

    engine.on("calculation:completed", result => {
        process.stdout.write(
            `Completed calculation: ${result.id}\n`
        );
    });

    engine.on("error", error => {
        process.stderr.write(`Engine error: ${error.message}\n`);
    });

    const request = Object.freeze({
        id: "CALC-001",
        point: Object.freeze([2, 3, 1]),
        direction: Object.freeze([1, 2, 2])
    });

    const result = await engine.process(request);

    console.log("\nMULTIVARIABLE CALCULUS");
    console.log("----------------------");
    console.log("Function: x²y + 3yz² + sin(x)");
    console.log("Point:", request.point);
    console.log("Function value:", result.value);

    console.log("\nPartial derivatives:");

    ["x", "y", "z"].forEach((name, index) => {
        console.log(
            `df/d${name}:`,
            engine.partialDerivative(request.point, index)
        );
    });

    console.log("\nGradient:", result.gradient.components);
    console.log("Gradient magnitude:", result.gradient.magnitude);

    console.log("\nDirectional derivative:");
    console.log("Unit direction:", result.directional.unitDirection);
    console.log("Value:", result.directional.derivative);

    console.log("\nAnalytical gradient:");
    console.log(analyticalGradient(request.point));

    console.log("\nSecond partial derivative:");
    console.log(
        "d²f/dx²:",
        engine.secondPartialDerivative(request.point, 0, 0)
    );

    // Batch processing preserves individual request results.
    const batch = await Promise.all([
        engine.process({
            id: "CALC-002",
            point: [1, 1, 1],
            direction: [1, 0, 0]
        }),
        engine.process({
            id: "CALC-003",
            point: [3, 2, 1],
            direction: [0, 1, 0]
        })
    ]);

    console.log("\nBatch results:");

    for (const item of batch) {
        console.log(item.id, item.gradient.components);
    }

    console.log("\nValidation:");

    const exact = analyticalGradient(request.point);

    exact.forEach((value, index) => {
        const numerical = result.gradient.components[index];

        if (Math.abs(value - numerical) > 1e-7) {
            throw new NumericalError("Gradient verification failed.");
        }
    });

    if (Math.abs(magnitude(result.directional.unitDirection) - 1) > 1e-12) {
        throw new NumericalError("Direction normalization failed.");
    }

    console.log("Numerical gradient verified.");
    console.log("Unit direction verified.");

    try {
        engine.directionalDerivative(request.point, [0, 0, 0]);
    } catch (error) {
        console.log("Expected edge-case rejection:", error.message);
    }

    const audit = {
        timestamp: new Date().toISOString(),
        totalCalculations: engine.calculationCount,
        function: "x^2*y + 3*y*z^2 + sin(x)",
        result
    };

    // Exclusive file creation avoids accidentally overwriting an audit file.
    const auditPath = "calculus-audit.json";

    try {
        await fs.writeFile(
            auditPath,
            JSON.stringify(audit, null, 2),
            { flag: "wx", mode: 0o600 }
        );

        console.log("Audit file written:", auditPath);
    } catch (error) {
        if (error.code === "EEXIST") {
            console.log("Audit file already exists; no overwrite performed.");
        } else {
            throw error;
        }
    }
}

run().catch(error => {
    console.error("Calculation failed:", error.message);
    process.exitCode = 1;
});
