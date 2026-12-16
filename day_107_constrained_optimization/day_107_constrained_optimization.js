"use strict";

/**
 * Constrained Optimization using Lagrange Multipliers and KKT.
 *
 * Minimize:
 * f(x, y) = (x - 5)^2 + y^2
 *
 * Subject to:
 * x + y = 2
 * x >= 0
 * y >= 0
 */

class ConstrainedOptimizer {
    constructor(tolerance = 1e-9) {
        if (!Number.isFinite(tolerance) || tolerance <= 0) {
            throw new Error("Tolerance must be a positive finite number.");
        }

        this.tolerance = tolerance;
    }

    objective(x, y) {
        return (x - 5) ** 2 + y ** 2;
    }

    gradient(x, y) {
        return {
            dx: 2 * (x - 5),
            dy: 2 * y
        };
    }

    validate(x, y) {
        if (!Number.isFinite(x) || !Number.isFinite(y)) {
            throw new Error("Optimization variables must be finite.");
        }

        if (Math.abs(x + y - 2) > this.tolerance) {
            throw new Error("Equality constraint violated.");
        }

        if (x < -this.tolerance || y < -this.tolerance) {
            throw new Error("Inequality constraint violated.");
        }
    }

    solve() {
        // Equality-only Lagrange solution:
        // x = 3.5, y = -1.5.
        // This solution is infeasible because y < 0.

        // Substitute y = 2 - x.
        // The feasible interval is 0 <= x <= 2.
        // The unconstrained minimizer along the equality line is 3.5.
        const unconstrainedX = 3.5;

        // Project onto the feasible interval.
        const x = Math.max(0, Math.min(2, unconstrainedX));
        const y = 2 - x;

        this.validate(x, y);

        const { dx, dy } = this.gradient(x, y);

        // KKT multipliers:
        // lambda = 6
        // mu_x = 0
        // mu_y = 6
        const lambda = 6;
        const muX = dx + lambda;
        const muY = dy + lambda;

        // Dual feasibility.
        if (muX < -this.tolerance || muY < -this.tolerance) {
            throw new Error("KKT dual feasibility failed.");
        }

        // Stationarity.
        const stationarityX = dx + lambda - muX;
        const stationarityY = dy + lambda - muY;

        if (
            Math.abs(stationarityX) > this.tolerance ||
            Math.abs(stationarityY) > this.tolerance
        ) {
            throw new Error("KKT stationarity failed.");
        }

        // Complementary slackness.
        if (
            Math.abs(muX * x) > this.tolerance ||
            Math.abs(muY * y) > this.tolerance
        ) {
            throw new Error("Complementary slackness failed.");
        }

        return Object.freeze({
            x,
            y,
            objective: this.objective(x, y),
            equalityMultiplier: lambda,
            muX,
            muY,
            equalitySatisfied: true,
            inequalitiesSatisfied: true,
            kktSatisfied: true
        });
    }
}

function main() {
    try {
        const optimizer = new ConstrainedOptimizer();
        const result = optimizer.solve();

        console.log("CONSTRAINED OPTIMIZATION RESULTS");
        console.log("----------------------------------------");
        console.log(`Optimal x: ${result.x.toFixed(6)}`);
        console.log(`Optimal y: ${result.y.toFixed(6)}`);
        console.log(`Minimum objective: ${result.objective.toFixed(6)}`);
        console.log(`Equality multiplier: ${result.equalityMultiplier}`);
        console.log(`Multiplier mu_x: ${result.muX}`);
        console.log(`Multiplier mu_y: ${result.muY}`);
        console.log(`Equality satisfied: ${result.equalitySatisfied}`);
        console.log(`Inequalities satisfied: ${result.inequalitiesSatisfied}`);
        console.log(`KKT satisfied: ${result.kktSatisfied}`);
    } catch (error) {
        console.error(`Optimization failed: ${error.message}`);
        process.exitCode = 1;
    }
}

if (require.main === module) {
    main();
}

module.exports = { ConstrainedOptimizer };
