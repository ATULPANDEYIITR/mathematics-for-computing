"use strict";

/*
 * Gradient-Based Optimization
 * Native JavaScript implementation of gradient descent.
 *
 * Objective:
 * f(x,y) = (x-3)^2 + 2(y+2)^2
 *
 * Global minimum: (3,-2)
 */

const fs = require("node:fs");

class GradientDescent {
    constructor({
        learningRate = 0.1,
        tolerance = 1e-8,
        maxIterations = 10000,
        gradientClip = 100,
        patience = 5
    } = {}) {
        this.learningRate = learningRate;
        this.tolerance = tolerance;
        this.maxIterations = maxIterations;
        this.gradientClip = gradientClip;
        this.patience = patience;

        this.validateConfiguration();
    }

    validateConfiguration() {
        if (!Number.isFinite(this.learningRate) || this.learningRate <= 0) {
            throw new Error("Learning rate must be positive and finite.");
        }

        if (!Number.isFinite(this.tolerance) || this.tolerance <= 0) {
            throw new Error("Tolerance must be positive and finite.");
        }

        if (!Number.isInteger(this.maxIterations) || this.maxIterations <= 0) {
            throw new Error("Maximum iterations must be a positive integer.");
        }

        if (!Number.isFinite(this.gradientClip) || this.gradientClip <= 0) {
            throw new Error("Gradient clipping threshold must be positive.");
        }

        if (!Number.isInteger(this.patience) || this.patience <= 0) {
            throw new Error("Patience must be a positive integer.");
        }
    }

    objective(x, y) {
        return (x - 3) ** 2 + 2 * (y + 2) ** 2;
    }

    gradient(x, y) {
        return [
            2 * (x - 3),
            4 * (y + 2)
        ];
    }

    optimize(initialX, initialY) {
        if (!Number.isFinite(initialX) || !Number.isFinite(initialY)) {
            throw new Error("Initial coordinates must be finite.");
        }

        let x = initialX;
        let y = initialY;
        let stableIterations = 0;
        let converged = false;
        let reason = "Maximum iterations reached";

        const history = [];
        let previousValue = this.objective(x, y);

        for (let iteration = 0; iteration <= this.maxIterations; iteration++) {
            const value = this.objective(x, y);
            let [gx, gy] = this.gradient(x, y);

            const gradientNorm = Math.hypot(gx, gy);

            history.push({
                iteration,
                x,
                y,
                objective: value,
                gradientNorm,
                learningRate: this.learningRate
            });

            if (!Number.isFinite(value) || !Number.isFinite(gradientNorm)) {
                reason = "Numerical instability detected";
                break;
            }

            if (gradientNorm <= this.tolerance) {
                converged = true;
                reason = "Gradient norm reached tolerance";
                break;
            }

            if (iteration === this.maxIterations) {
                break;
            }

            // Clip gradient magnitude to limit unstable updates.
            if (gradientNorm > this.gradientClip) {
                const scale = this.gradientClip / gradientNorm;
                gx *= scale;
                gy *= scale;
            }

            const nextX = x - this.learningRate * gx;
            const nextY = y - this.learningRate * gy;

            if (!Number.isFinite(nextX) || !Number.isFinite(nextY)) {
                reason = "Numerical overflow detected";
                break;
            }

            const nextValue = this.objective(nextX, nextY);

            if (!Number.isFinite(nextValue)) {
                reason = "Non-finite objective detected";
                break;
            }

            if (Math.abs(previousValue - nextValue) <= this.tolerance) {
                stableIterations++;
            } else {
                stableIterations = 0;
            }

            x = nextX;
            y = nextY;

            if (stableIterations >= this.patience) {
                converged = true;
                reason = "Objective improvement stabilized";
                break;
            }

            previousValue = nextValue;
        }

        return {
            minimum: { x, y },
            functionValue: this.objective(x, y),
            iterations: history.length - 1,
            converged,
            reason,
            history
        };
    }
}

function main() {
    const learningRates = [0.01, 0.05, 0.1, 0.2, 0.3];
    const results = [];

    console.log("GRADIENT-BASED OPTIMIZATION");
    console.log("Objective: f(x,y) = (x-3)^2 + 2(y+2)^2");
    console.log("Expected minimum: (3,-2)");
    console.log("=".repeat(65));

    for (const learningRate of learningRates) {
        const optimizer = new GradientDescent({
            learningRate,
            tolerance: 1e-8,
            maxIterations: 10000
        });

        const result = optimizer.optimize(10, 8);

        results.push({
            learningRate,
            ...result
        });

        console.log(`Learning rate: ${learningRate}`);
        console.log(`Minimum: (${result.minimum.x}, ${result.minimum.y})`);
        console.log(`Objective: ${result.functionValue.toFixed(12)}`);
        console.log(`Iterations: ${result.iterations}`);
        console.log(`Converged: ${result.converged}`);
        console.log(`Reason: ${result.reason}`);
        console.log("-".repeat(65));
    }

    fs.writeFileSync(
        "optimization_results.json",
        JSON.stringify(results, null, 4),
        "utf8"
    );

    console.log("Results saved to optimization_results.json");
}

try {
    main();
} catch (error) {
    console.error(`Optimization failed: ${error.message}`);
    process.exitCode = 1;
}
