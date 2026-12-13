"use strict";

/**
 * Optimization Foundations
 *
 * Objective:
 *   f(x) = x^4 - 4x^2 + x
 *
 * Constraints:
 *   x >= -2
 *   x <= 1.8
 *
 * Identifies stationary points, local extrema,
 * global minimum and global maximum.
 */

class OptimizationProblem {
    constructor({
        lowerBound = -2.0,
        upperBound = 1.8,
        steps = 2000,
        tolerance = 1e-10
    } = {}) {
        if (
            !Number.isFinite(lowerBound) ||
            !Number.isFinite(upperBound) ||
            lowerBound >= upperBound
        ) {
            throw new Error("Invalid optimization bounds.");
        }

        if (!Number.isInteger(steps) || steps < 100) {
            throw new Error("At least 100 search steps are required.");
        }

        if (!Number.isFinite(tolerance) || tolerance <= 0) {
            throw new Error("Tolerance must be positive and finite.");
        }

        this.lower = lowerBound;
        this.upper = upperBound;
        this.steps = steps;
        this.tolerance = tolerance;
    }

    objective(x) {
        return x ** 4 - 4 * x ** 2 + x;
    }

    derivative(x) {
        return 4 * x ** 3 - 8 * x + 1;
    }

    secondDerivative(x) {
        return 12 * x ** 2 - 8;
    }

    isFeasible(x) {
        return (
            Number.isFinite(x) &&
            x >= this.lower - this.tolerance &&
            x <= this.upper + this.tolerance
        );
    }

    bisect(left, right) {
        let fLeft = this.derivative(left);
        const fRight = this.derivative(right);

        if (Math.abs(fLeft) <= this.tolerance) {
            return left;
        }

        if (Math.abs(fRight) <= this.tolerance) {
            return right;
        }

        if (fLeft * fRight > 0) {
            throw new Error("Bisection interval has no sign change.");
        }

        for (let iteration = 0; iteration < 100; iteration++) {
            const middle = (left + right) / 2;
            const fMiddle = this.derivative(middle);

            if (Math.abs(fMiddle) <= this.tolerance) {
                return middle;
            }

            if (Math.abs(right - left) <= this.tolerance) {
                return middle;
            }

            if (fLeft * fMiddle < 0) {
                right = middle;
            } else {
                left = middle;
                fLeft = fMiddle;
            }
        }

        return (left + right) / 2;
    }

    findStationaryPoints() {
        const roots = [];
        const width = (this.upper - this.lower) / this.steps;

        let left = this.lower;
        let fLeft = this.derivative(left);

        for (let i = 1; i <= this.steps; i++) {
            const right = this.lower + i * width;
            const fRight = this.derivative(right);

            if (Math.abs(fLeft) <= this.tolerance) {
                roots.push(left);
            }

            if (fLeft * fRight < 0) {
                roots.push(this.bisect(left, right));
            }

            left = right;
            fLeft = fRight;
        }

        if (Math.abs(fLeft) <= this.tolerance) {
            roots.push(this.upper);
        }

        roots.sort((a, b) => a - b);

        return roots.filter((root, index) => {
            const isUnique =
                index === 0 || Math.abs(root - roots[index - 1]) > 1e-7;

            return isUnique && this.isFeasible(root);
        });
    }

    classifyStationaryPoint(x) {
        const second = this.secondDerivative(x);

        if (second > this.tolerance) {
            return "Local Minimum";
        }

        if (second < -this.tolerance) {
            return "Local Maximum";
        }

        return "Inconclusive: Higher-order analysis required";
    }

    optimize() {
        const stationaryPoints = this.findStationaryPoints();

        const candidates = [
            {
                x: this.lower,
                value: this.objective(this.lower),
                classification: "Feasible Boundary"
            },
            {
                x: this.upper,
                value: this.objective(this.upper),
                classification: "Feasible Boundary"
            }
        ];

        for (const x of stationaryPoints) {
            candidates.push({
                x,
                value: this.objective(x),
                classification: this.classifyStationaryPoint(x)
            });
        }

        if (candidates.length === 0) {
            throw new Error("No feasible candidates found.");
        }

        const minimum = candidates.reduce(
            (best, current) => current.value < best.value ? current : best
        );

        const maximum = candidates.reduce(
            (best, current) => current.value > best.value ? current : best
        );

        return { candidates, minimum, maximum };
    }
}

function main() {
    try {
        const problem = new OptimizationProblem();
        const { candidates, minimum, maximum } = problem.optimize();

        console.log("=".repeat(65));
        console.log("OPTIMIZATION FOUNDATIONS");
        console.log("=".repeat(65));

        console.log("\nObjective Function:");
        console.log("f(x) = x^4 - 4x^2 + x");

        console.log("\nConstraints:");
        console.log(`x >= ${problem.lower}`);
        console.log(`x <= ${problem.upper}`);

        console.log("\nCandidate Solutions:");

        console.table(
            [...candidates]
                .sort((a, b) => a.x - b.x)
                .map(candidate => ({
                    x: candidate.x.toFixed(8),
                    objective: candidate.value.toFixed(8),
                    classification: candidate.classification
                }))
        );

        console.log("\nGLOBAL MINIMUM");
        console.log(`x = ${minimum.x.toFixed(10)}`);
        console.log(`f(x) = ${minimum.value.toFixed(10)}`);

        console.log("\nGLOBAL MAXIMUM");
        console.log(`x = ${maximum.x.toFixed(10)}`);
        console.log(`f(x) = ${maximum.value.toFixed(10)}`);

        console.log("\nFeasibility Verification:");
        console.log("Minimum:", problem.isFeasible(minimum.x));
        console.log("Maximum:", problem.isFeasible(maximum.x));

        console.log("\nOptimization completed successfully.");

    } catch (error) {
        console.error("Optimization error:", error.message);
        process.exitCode = 1;
    }
}

if (require.main === module) {
    main();
}

module.exports = { OptimizationProblem };
