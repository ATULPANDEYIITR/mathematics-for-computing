"use strict";

/**
 * Newton's Method: Hessian-Based Second-Order Optimization.
 *
 * Features:
 * - Analytical gradient and Hessian
 * - Cholesky decomposition
 * - Hessian regularization
 * - Armijo backtracking
 * - Input validation
 * - Numerical stability checks
 *
 * Objective:
 * f(x, y) = (x - 3)^2 + 2(y + 2)^2 + xy
 */

class OptimizationError extends Error {}

function objective(x) {
    if (!Array.isArray(x) || x.length !== 2) {
        throw new TypeError("Expected two variables.");
    }

    const [a, b] = x;
    return (a - 3) ** 2 + 2 * (b + 2) ** 2 + a * b;
}

function gradient(x) {
    const [a, b] = x;

    return [
        2 * (a - 3) + b,
        4 * (b + 2) + a
    ];
}

function hessian() {
    return [
        [2, 1],
        [1, 4]
    ];
}

function dot(a, b) {
    return a.reduce((sum, value, i) => sum + value * b[i], 0);
}

function norm(vector) {
    return Math.sqrt(dot(vector, vector));
}

function solvePositiveDefinite(matrix, vector) {
    const n = vector.length;
    const L = Array.from(
        { length: n },
        () => Array(n).fill(0)
    );

    // Cholesky decomposition.
    for (let i = 0; i < n; i++) {
        for (let j = 0; j <= i; j++) {
            let value = matrix[i][j];

            for (let k = 0; k < j; k++) {
                value -= L[i][k] * L[j][k];
            }

            if (i === j) {
                if (!(value > 1e-14) || !Number.isFinite(value)) {
                    throw new OptimizationError(
                        "Matrix is not positive definite."
                    );
                }

                L[i][j] = Math.sqrt(value);
            } else {
                L[i][j] = value / L[j][j];
            }
        }
    }

    // Forward substitution.
    const y = Array(n).fill(0);

    for (let i = 0; i < n; i++) {
        let value = vector[i];

        for (let j = 0; j < i; j++) {
            value -= L[i][j] * y[j];
        }

        y[i] = value / L[i][i];
    }

    // Backward substitution.
    const result = Array(n).fill(0);

    for (let i = n - 1; i >= 0; i--) {
        let value = y[i];

        for (let j = i + 1; j < n; j++) {
            value -= L[j][i] * result[j];
        }

        result[i] = value / L[i][i];
    }

    return result;
}

function newtonMethod({
    fn,
    grad,
    hess,
    initial,
    tolerance = 1e-9,
    maxIterations = 100,
    armijo = 1e-4,
    backtracking = 0.5
}) {
    if (
        !Array.isArray(initial) ||
        initial.length === 0 ||
        !initial.every(Number.isFinite)
    ) {
        throw new TypeError("Initial point must contain finite numbers.");
    }

    if (!(tolerance > 0) || !Number.isInteger(maxIterations) ||
        maxIterations <= 0) {
        throw new RangeError("Invalid convergence parameters.");
    }

    if (!(armijo > 0 && armijo < 0.5)) {
        throw new RangeError("Invalid Armijo parameter.");
    }

    if (!(backtracking > 0 && backtracking < 1)) {
        throw new RangeError("Invalid backtracking parameter.");
    }

    let x = [...initial];
    const n = x.length;

    for (let iteration = 0; iteration <= maxIterations; iteration++) {
        const value = fn(x);
        const g = grad(x);
        const H = hess(x);
        const gradientNorm = norm(g);

        if (!Number.isFinite(value) ||
            !Number.isFinite(gradientNorm)) {
            throw new OptimizationError("Non-finite optimization result.");
        }

        if (g.length !== n || H.length !== n ||
            H.some(row => row.length !== n)) {
            throw new OptimizationError("Invalid gradient or Hessian dimensions.");
        }

        if (gradientNorm <= tolerance) {
            return {
                point: x,
                value,
                iterations: iteration,
                converged: true,
                gradientNorm,
                message: "Gradient tolerance satisfied."
            };
        }

        if (iteration === maxIterations) break;

        for (let i = 0; i < n; i++) {
            for (let j = i + 1; j < n; j++) {
                if (Math.abs(H[i][j] - H[j][i]) > 1e-9) {
                    throw new OptimizationError("Hessian is not symmetric.");
                }
            }
        }

        let direction = null;

        for (const regularization of [0, 1e-8, 1e-6, 1e-4, 1e-2, 1]) {
            const regularized = H.map((row, i) =>
                row.map((v, j) =>
                    v + (i === j ? regularization : 0)
                )
            );

            try {
                direction = solvePositiveDefinite(
                    regularized,
                    g.map(v => -v)
                );
                break;
            } catch (error) {
                if (!(error instanceof OptimizationError)) throw error;
            }
        }

        if (direction === null) {
            throw new OptimizationError("Unable to obtain a Newton direction.");
        }

        const slope = dot(g, direction);

        if (!(slope < 0)) {
            throw new OptimizationError("Direction is not a descent direction.");
        }

        let step = 1;
        let accepted = false;

        while (step >= 1e-12) {
            const candidate = x.map(
                (v, i) => v + step * direction[i]
            );

            const candidateValue = fn(candidate);

            if (
                Number.isFinite(candidateValue) &&
                candidateValue <= value + armijo * step * slope
            ) {
                x = candidate;
                accepted = true;
                break;
            }

            step *= backtracking;
        }

        if (!accepted) {
            return {
                point: x,
                value,
                iterations: iteration,
                converged: false,
                gradientNorm,
                message: "Line search failed."
            };
        }
    }

    const finalGradientNorm = norm(grad(x));

    return {
        point: x,
        value: fn(x),
        iterations: maxIterations,
        converged: false,
        gradientNorm: finalGradientNorm,
        message: "Maximum iterations reached."
    };
}

function main() {
    const result = newtonMethod({
        fn: objective,
        grad: gradient,
        hess: hessian,
        initial: [0, 0]
    });

    console.log("NEWTON'S METHOD OPTIMIZATION");
    console.log("--------------------------------");
    console.log("Optimal point:", result.point);
    console.log("Minimum value:", result.value);
    console.log("Iterations:", result.iterations);
    console.log("Gradient norm:", result.gradientNorm);
    console.log("Converged:", result.converged);
    console.log("Status:", result.message);

    if (result.converged) {
        if (
            Math.abs(result.point[0] - 8 / 7) > 1e-7 ||
            Math.abs(result.point[1] + 9 / 7) > 1e-7
        ) {
            throw new Error("Numerical verification failed.");
        }
    }
}

try {
    main();
} catch (error) {
    console.error("Optimization error:", error.message);
    process.exitCode = 1;
}
