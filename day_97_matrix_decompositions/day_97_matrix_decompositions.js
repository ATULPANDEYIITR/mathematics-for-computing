"use strict";

/*
 * Matrix decomposition engine.
 *
 * Node.js 18+.
 *
 * Provides:
 * - Partial-pivoting LU factorization
 * - Householder QR factorization
 * - Symmetric Jacobi eigendecomposition
 * - Event-driven decomposition execution
 * - Numerical diagnostics
 * - JSON report persistence
 */

const fs = require("node:fs/promises");
const { EventEmitter } = require("node:events");

class MatrixError extends Error {}
class DimensionError extends MatrixError {}
class SingularMatrixError extends MatrixError {}
class ConvergenceError extends MatrixError {}

const EPSILON = 1e-12;

function validateMatrix(matrix) {
    if (!Array.isArray(matrix) || matrix.length === 0) {
        throw new DimensionError("Matrix must contain rows.");
    }

    if (!Array.isArray(matrix[0]) || matrix[0].length === 0) {
        throw new DimensionError("Matrix rows cannot be empty.");
    }

    const columns = matrix[0].length;

    const result = matrix.map((row) => {
        if (!Array.isArray(row) || row.length !== columns) {
            throw new DimensionError("Matrix must be rectangular.");
        }

        return row.map((value) => {
            if (
                typeof value !== "number" ||
                !Number.isFinite(value)
            ) {
                throw new MatrixError("Matrix elements must be finite numbers.");
            }

            return value;
        });
    });

    return result;
}

function identity(n) {
    return Array.from({ length: n }, (_, i) =>
        Array.from({ length: n }, (_, j) => i === j ? 1 : 0)
    );
}

function transpose(a) {
    return a[0].map((_, j) => a.map(row => row[j]));
}

function multiply(a, b) {
    a = validateMatrix(a);
    b = validateMatrix(b);

    if (a[0].length !== b.length) {
        throw new DimensionError("Incompatible multiplication dimensions.");
    }

    const result = Array.from({ length: a.length }, () =>
        Array(b[0].length).fill(0)
    );

    for (let i = 0; i < a.length; i++) {
        for (let k = 0; k < b.length; k++) {
            for (let j = 0; j < b[0].length; j++) {
                result[i][j] += a[i][k] * b[k][j];
            }
        }
    }

    return result;
}

function norm(a) {
    let sum = 0;

    for (const row of a) {
        for (const value of row) {
            sum += value * value;
        }
    }

    return Math.sqrt(sum);
}

function differenceNorm(a, b) {
    if (a.length !== b.length || a[0].length !== b[0].length) {
        throw new DimensionError("Matrix dimensions must match.");
    }

    return norm(a.map((row, i) =>
        row.map((value, j) => value - b[i][j])
    ));
}

function forwardSolve(l, b) {
    const n = l.length;

    if (b.length !== n) {
        throw new DimensionError("Right-hand side dimension mismatch.");
    }

    const x = Array(n).fill(0);

    for (let i = 0; i < n; i++) {
        if (Math.abs(l[i][i]) <= EPSILON) {
            throw new SingularMatrixError("Singular lower triangular matrix.");
        }

        let value = b[i];

        for (let j = 0; j < i; j++) {
            value -= l[i][j] * x[j];
        }

        x[i] = value / l[i][i];
    }

    return x;
}

function backwardSolve(u, b) {
    const n = u.length;

    if (b.length !== n) {
        throw new DimensionError("Right-hand side dimension mismatch.");
    }

    const x = Array(n).fill(0);

    for (let i = n - 1; i >= 0; i--) {
        if (Math.abs(u[i][i]) <= EPSILON) {
            throw new SingularMatrixError("Singular upper triangular matrix.");
        }

        let value = b[i];

        for (let j = i + 1; j < n; j++) {
            value -= u[i][j] * x[j];
        }

        x[i] = value / u[i][i];
    }

    return x;
}

class MatrixEngine extends EventEmitter {
    constructor({ tolerance = 1e-10, maxIterations = 10000 } = {}) {
        super();

        if (!(tolerance > 0) || !Number.isFinite(tolerance)) {
            throw new RangeError("Tolerance must be positive and finite.");
        }

        if (!Number.isInteger(maxIterations) || maxIterations <= 0) {
            throw new RangeError("Iteration limit must be positive.");
        }

        this.tolerance = tolerance;
        this.maxIterations = maxIterations;
        this.completedRuns = new Map();
        this.nextRunId = 1;
    }

    factorLU(matrix) {
        const a = validateMatrix(matrix);
        const n = a.length;

        if (a[0].length !== n) {
            throw new DimensionError("LU requires a square matrix.");
        }

        const u = a.map(row => [...row]);
        const l = identity(n);
        const p = identity(n);
        const scale = Math.max(...a.flat().map(Math.abs));

        if (scale === 0) {
            throw new SingularMatrixError("Zero matrix is singular.");
        }

        let swaps = 0;

        for (let k = 0; k < n; k++) {
            let pivot = k;

            for (let i = k + 1; i < n; i++) {
                if (Math.abs(u[i][k]) > Math.abs(u[pivot][k])) {
                    pivot = i;
                }
            }

            if (Math.abs(u[pivot][k]) <= this.tolerance * scale) {
                throw new SingularMatrixError(`Singular pivot at ${k}.`);
            }

            if (pivot !== k) {
                [u[k], u[pivot]] = [u[pivot], u[k]];
                [p[k], p[pivot]] = [p[pivot], p[k]];

                for (let j = 0; j < k; j++) {
                    [l[k][j], l[pivot][j]] = [l[pivot][j], l[k][j]];
                }

                swaps++;
            }

            for (let i = k + 1; i < n; i++) {
                const factor = u[i][k] / u[k][k];
                l[i][k] = factor;
                u[i][k] = 0;

                for (let j = k + 1; j < n; j++) {
                    u[i][j] -= factor * u[k][j];
                }
            }
        }

        return {
            L: l,
            U: u,
            P: p,
            swaps,
            determinant: (swaps % 2 ? -1 : 1) *
                u.reduce((product, row, i) => product * row[i], 1)
        };
    }

    solveLU(matrix, b) {
        const result = this.factorLU(matrix);

        if (!Array.isArray(b) || b.length !== matrix.length ||
            b.some(x => !Number.isFinite(x))) {
            throw new DimensionError("Invalid right-hand side.");
        }

        const pb = result.P.map(row =>
            row.reduce((sum, value, j) => sum + value * b[j], 0)
        );

        return backwardSolve(result.U, forwardSolve(result.L, pb));
    }

    factorQR(matrix) {
        const a = validateMatrix(matrix);
        const m = a.length;
        const n = a[0].length;

        if (m < n) {
            throw new DimensionError("QR requires rows >= columns.");
        }

        const r = a.map(row => [...row]);
        const q = identity(m);

        for (let k = 0; k < n; k++) {
            const x = r.slice(k).map(row => row[k]);
            const magnitude = Math.hypot(...x);

            if (magnitude <= EPSILON) continue;

            const alpha = -Math.sign(x[0] || 1) * magnitude;
            const v = [...x];
            v[0] -= alpha;

            const vNorm = Math.hypot(...v);

            if (vNorm <= EPSILON) continue;

            const unit = v.map(value => value / vNorm);

            for (let j = k; j < n; j++) {
                let projection = 0;

                for (let i = k; i < m; i++) {
                    projection += unit[i - k] * r[i][j];
                }

                for (let i = k; i < m; i++) {
                    r[i][j] -= 2 * projection * unit[i - k];
                }
            }

            for (let i = 0; i < m; i++) {
                let projection = 0;

                for (let j = k; j < m; j++) {
                    projection += q[i][j] * unit[j - k];
                }

                for (let j = k; j < m; j++) {
                    q[i][j] -= 2 * projection * unit[j - k];
                }
            }
        }

        return { Q: q, R: r };
    }

    leastSquares(matrix, b) {
        const a = validateMatrix(matrix);
        const m = a.length;
        const n = a[0].length;

        if (m < n || b.length !== m ||
            b.some(x => !Number.isFinite(x))) {
            throw new DimensionError("Invalid least-squares input.");
        }

        const { Q, R } = this.factorQR(a);

        const qtB = Array(n).fill(0);

        for (let i = 0; i < n; i++) {
            for (let j = 0; j < m; j++) {
                qtB[i] += Q[j][i] * b[j];
            }
        }

        const upper = R.slice(0, n).map(row => row.slice(0, n));

        return backwardSolve(upper, qtB);
    }

    eigenSymmetric(matrix) {
        const a = validateMatrix(matrix);
        const n = a.length;

        if (a[0].length !== n) {
            throw new DimensionError("Eigen decomposition requires square input.");
        }

        const scale = Math.max(1, ...a.flat().map(Math.abs));

        for (let i = 0; i < n; i++) {
            for (let j = i + 1; j < n; j++) {
                if (Math.abs(a[i][j] - a[j][i]) >
                    this.tolerance * scale) {
                    throw new MatrixError("Matrix must be symmetric.");
                }
            }
        }

        const v = identity(n);

        if (n === 1) {
            return { values: [a[0][0]], vectors: v, iterations: 0 };
        }

        for (let iteration = 0; iteration < this.maxIterations; iteration++) {
            let p = 0;
            let q = 1;

            for (let i = 0; i < n; i++) {
                for (let j = i + 1; j < n; j++) {
                    if (Math.abs(a[i][j]) > Math.abs(a[p][q])) {
                        p = i;
                        q = j;
                    }
                }
            }

            if (Math.abs(a[p][q]) <= this.tolerance * scale) {
                const order = Array.from({ length: n }, (_, i) => i)
                    .sort((i, j) => a[j][j] - a[i][i]);

                return {
                    values: order.map(i => a[i][i]),
                    vectors: v.map(row => order.map(j => row[j])),
                    iterations: iteration
                };
            }

            const tau = (a[q][q] - a[p][p]) / (2 * a[p][q]);

            const t = tau === 0 ? 1 :
                Math.sign(tau) / (Math.abs(tau) + Math.hypot(1, tau));

            const c = 1 / Math.hypot(1, t);
            const s = t * c;

            const app = a[p][p];
            const aqq = a[q][q];
            const apq = a[p][q];

            a[p][p] = app - t * apq;
            a[q][q] = aqq + t * apq;
            a[p][q] = a[q][p] = 0;

            for (let k = 0; k < n; k++) {
                if (k !== p && k !== q) {
                    const akp = a[k][p];
                    const akq = a[k][q];

                    a[k][p] = a[p][k] = c * akp - s * akq;
                    a[k][q] = a[q][k] = s * akp + c * akq;
                }

                const vkp = v[k][p];
                const vkq = v[k][q];

                v[k][p] = c * vkp - s * vkq;
                v[k][q] = s * vkp + c * vkq;
            }
        }

        throw new ConvergenceError("Jacobi algorithm did not converge.");
    }

    async execute(name, matrix) {
        const runId = this.nextRunId++;

        this.emit("started", { runId, name });

        try {
            // Yield to the event loop between scheduling and computation.
            await new Promise(resolve => setImmediate(resolve));

            let result;

            switch (name) {
                case "LU":
                    result = this.factorLU(matrix);
                    break;
                case "QR":
                    result = this.factorQR(matrix);
                    break;
                case "EIGEN":
                    result = this.eigenSymmetric(matrix);
                    break;
                default:
                    throw new MatrixError(`Unsupported operation: ${name}`);
            }

            const record = Object.freeze({
                runId,
                name,
                completedAt: new Date().toISOString(),
                result
            });

            this.completedRuns.set(runId, record);
            this.emit("completed", record);

            return record;
        } catch (error) {
            this.emit("failed", {
                runId,
                name,
                error: error.message
            });

            throw error;
        }
    }
}

async function main() {
    const engine = new MatrixEngine();

    engine.on("started", event => {
        console.log(`Started run ${event.runId}: ${event.name}`);
    });

    engine.on("completed", event => {
        console.log(`Completed run ${event.runId}: ${event.name}`);
    });

    engine.on("failed", event => {
        console.error(`Failed run ${event.runId}: ${event.error}`);
    });

    const a = [[4, 3], [6, 3]];
    const rectangular = [[1, 1], [1, 2], [1, 3]];
    const symmetric = [[4, 1], [1, 3]];

    const [lu, qr, eigen] = await Promise.all([
        engine.execute("LU", a),
        engine.execute("QR", rectangular),
        engine.execute("EIGEN", symmetric)
    ]);

    const solution = engine.solveLU(a, [10, 12]);
    const leastSquares = engine.leastSquares(rectangular, [1, 2, 2]);

    const report = {
        LU: {
            ...lu.result,
            solution
        },
        QR: {
            ...qr.result,
            leastSquares
        },
        EIGEN: eigen.result,
        diagnostics: {
            luReconstructionError: differenceNorm(
                multiply(lu.result.P, a),
                multiply(lu.result.L, lu.result.U)
            ),
            qrReconstructionError: differenceNorm(
                rectangular,
                multiply(qr.result.Q, qr.result.R)
            ),
            eigenvaluesSum: eigen.result.values.reduce((a, b) => a + b, 0)
        }
    };

    if (report.diagnostics.luReconstructionError > 1e-8 ||
        report.diagnostics.qrReconstructionError > 1e-8) {
        throw new MatrixError("Numerical reconstruction validation failed.");
    }

    console.log("\nNumerical report:");
    console.log(JSON.stringify(report, null, 2));

    // Atomic-style report replacement prevents incomplete output files.
    const temporary = "matrix-report.json.tmp";

    try {
        await fs.writeFile(temporary, JSON.stringify(report, null, 2), {
            encoding: "utf8",
            mode: 0o600
        });

        await fs.rename(temporary, "matrix-report.json");
        console.log("\nSaved matrix-report.json");
    } catch (error) {
        await fs.rm(temporary, { force: true });
        throw error;
    }
}

main().catch(error => {
    console.error(`Execution error: ${error.message}`);
    process.exitCode = 1;
});
