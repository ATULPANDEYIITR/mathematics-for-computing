"use strict";

/*
 * Singular Value Decomposition and dimensionality reduction.
 * Node.js standard library only.
 *
 * Implements symmetric Jacobi diagonalization of A^T A.
 * The EventEmitter exposes decomposition stages and policy events.
 */

const fs = require("node:fs/promises");
const { EventEmitter } = require("node:events");

class MatrixError extends Error {}
class ConvergenceError extends Error {}

function validateMatrix(matrix) {
    if (!Array.isArray(matrix) || matrix.length === 0) {
        throw new MatrixError("Matrix must contain at least one row.");
    }

    if (!Array.isArray(matrix[0]) || matrix[0].length === 0) {
        throw new MatrixError("Matrix must contain at least one column.");
    }

    const columns = matrix[0].length;

    return matrix.map((row, index) => {
        if (!Array.isArray(row) || row.length !== columns) {
            throw new MatrixError(`Invalid row dimensions at row ${index}.`);
        }

        return row.map(value => {
            if (typeof value !== "number" || !Number.isFinite(value)) {
                throw new MatrixError("All entries must be finite numbers.");
            }

            return value;
        });
    });
}

function transpose(matrix) {
    return matrix[0].map((_, column) =>
        matrix.map(row => row[column])
    );
}

function multiply(a, b) {
    if (a[0].length !== b.length) {
        throw new MatrixError("Incompatible matrix dimensions.");
    }

    const bt = transpose(b);

    return a.map(row =>
        bt.map(column =>
            row.reduce((sum, value, index) =>
                sum + value * column[index], 0
            )
        )
    );
}

function identity(n) {
    return Array.from({ length: n }, (_, i) =>
        Array.from({ length: n }, (_, j) => i === j ? 1 : 0)
    );
}

function norm(matrix) {
    let sum = 0;

    for (const row of matrix) {
        for (const value of row) {
            sum += value * value;
        }
    }

    return Math.sqrt(sum);
}

function jacobiEigen(input, tolerance = 1e-12, maxIterations = 10000) {
    const n = input.length;
    const a = input.map(row => [...row]);
    const vectors = identity(n);

    for (let i = 0; i < n; i++) {
        for (let j = i + 1; j < n; j++) {
            const scale = Math.max(1, Math.abs(a[i][j]), Math.abs(a[j][i]));

            if (Math.abs(a[i][j] - a[j][i]) > tolerance * scale) {
                throw new MatrixError("Matrix must be symmetric.");
            }

            a[i][j] = a[j][i] = (a[i][j] + a[j][i]) / 2;
        }
    }

    const scale = Math.max(0, ...a.flat().map(Math.abs));

    if (scale === 0) {
        return { values: Array(n).fill(0), vectors };
    }

    for (let iteration = 0; iteration < maxIterations; iteration++) {
        let p = 0;
        let q = 0;
        let maximum = 0;

        for (let i = 0; i < n; i++) {
            for (let j = i + 1; j < n; j++) {
                if (Math.abs(a[i][j]) > maximum) {
                    maximum = Math.abs(a[i][j]);
                    p = i;
                    q = j;
                }
            }
        }

        if (maximum <= tolerance * scale) {
            const order = Array.from({ length: n }, (_, i) => i)
                .sort((x, y) => a[y][y] - a[x][x]);

            return {
                values: order.map(i => a[i][i]),
                vectors: vectors.map(row => order.map(i => row[i]))
            };
        }

        const app = a[p][p];
        const aqq = a[q][q];
        const apq = a[p][q];

        const tau = (aqq - app) / (2 * apq);

        const t = Math.sign(tau || 1) /
            (Math.abs(tau) + Math.sqrt(1 + tau * tau));

        const c = 1 / Math.sqrt(1 + t * t);
        const s = t * c;

        a[p][p] = app - t * apq;
        a[q][q] = aqq + t * apq;
        a[p][q] = a[q][p] = 0;

        for (let k = 0; k < n; k++) {
            if (k !== p && k !== q) {
                const kp = a[k][p];
                const kq = a[k][q];

                a[k][p] = a[p][k] = c * kp - s * kq;
                a[k][q] = a[q][k] = s * kp + c * kq;
            }

            const vp = vectors[k][p];
            const vq = vectors[k][q];

            vectors[k][p] = c * vp - s * vq;
            vectors[k][q] = s * vp + c * vq;
        }
    }

    throw new ConvergenceError("Jacobi iteration did not converge.");
}

class SVDModel extends EventEmitter {
    constructor({ tolerance = 1e-10 } = {}) {
        super();

        if (!Number.isFinite(tolerance) || tolerance <= 0) {
            throw new RangeError("Tolerance must be positive.");
        }

        this.tolerance = tolerance;
        this.state = "IDLE";
        this.result = null;
        this.version = 0;
    }

    decompose(input) {
        if (this.state === "RUNNING") {
            throw new Error("A decomposition is already running.");
        }

        this.state = "RUNNING";
        this.emit("started");

        try {
            const matrix = validateMatrix(input);
            const m = matrix.length;
            const n = matrix[0].length;

            this.emit("validated", { rows: m, columns: n });

            const gram = multiply(transpose(matrix), matrix);
            const eigen = jacobiEigen(gram);

            const largest = Math.sqrt(
                Math.max(0, eigen.values[0] || 0)
            );

            const threshold = this.tolerance * largest;

            const singularValues = [];
            const uColumns = [];
            const vColumns = [];

            for (let index = 0; index < n; index++) {
                const sigma = Math.sqrt(Math.max(0, eigen.values[index]));

                if (sigma <= threshold) continue;

                let v = eigen.vectors.map(row => row[index]);

                const pivot = v.reduce(
                    (best, value, i) =>
                        Math.abs(value) > Math.abs(v[best]) ? i : best,
                    0
                );

                if (v[pivot] < 0) {
                    v = v.map(value => -value);
                }

                const u = matrix.map(row =>
                    row.reduce(
                        (sum, value, j) => sum + value * v[j],
                        0
                    ) / sigma
                );

                singularValues.push(sigma);
                uColumns.push(u);
                vColumns.push(v);
            }

            const rank = singularValues.length;

            const U = matrix.map((_, i) =>
                uColumns.map(column => column[i])
            );

            const VT = vColumns.map(column => [...column]);

            this.result = {
                U,
                singularValues,
                VT,
                rank,
                shape: [m, n],
                threshold,
                version: ++this.version
            };

            this.state = "COMPLETED";

            this.emit("decomposed", this.result);
            this.emit("completed", { rank, shape: [m, n] });

            return this.result;
        } catch (error) {
            this.state = "FAILED";
            this.emit("failed", error);
            throw error;
        }
    }

    reconstruct(k = this.result?.rank) {
        if (!this.result) {
            throw new Error("No decomposition is available.");
        }

        const { U, VT, singularValues, shape, rank } = this.result;

        if (!Number.isInteger(k) || k < 0 || k > rank) {
            throw new RangeError("Invalid approximation rank.");
        }

        return Array.from({ length: shape[0] }, (_, i) =>
            Array.from({ length: shape[1] }, (_, j) => {
                let value = 0;

                for (let component = 0; component < k; component++) {
                    value += U[i][component]
                        * singularValues[component]
                        * VT[component][j];
                }

                return value;
            })
        );
    }

    explainedVariance() {
        if (!this.result) {
            throw new Error("Decompose a matrix first.");
        }

        const squares = this.result.singularValues.map(x => x * x);
        const total = squares.reduce((a, b) => a + b, 0);

        return total === 0
            ? squares.map(() => 0)
            : squares.map(value => value / total);
    }

    chooseRank(target = 0.95) {
        if (!(target > 0 && target <= 1)) {
            throw new RangeError("Target must be in (0, 1].");
        }

        let cumulative = 0;

        for (const [index, value] of this.explainedVariance().entries()) {
            cumulative += value;

            if (cumulative >= target) return index + 1;
        }

        return this.result.rank;
    }

    reconstructionError(original, k = this.result?.rank) {
        const matrix = validateMatrix(original);
        const approximation = this.reconstruct(k);

        return norm(matrix.map((row, i) =>
            row.map((value, j) => value - approximation[i][j])
        ));
    }
}

async function readCSV(filePath) {
    const content = await fs.readFile(filePath, "utf8");

    const matrix = content
        .split(/\r?\n/)
        .filter(line => line.trim().length > 0)
        .map(line => line.split(",").map(value => {
            const number = Number(value.trim());

            if (!Number.isFinite(number)) {
                throw new MatrixError("CSV contains a nonnumeric value.");
            }

            return number;
        }));

    return validateMatrix(matrix);
}

async function main() {
    const model = new SVDModel();

    model.on("started", () => console.log("Decomposition started."));
    model.on("validated", info => console.log("Validated:", info));
    model.on("completed", info => console.log("Completed:", info));
    model.on("failed", error => console.error("Failed:", error.message));

    const csvIndex = process.argv.indexOf("--csv");

    const matrix = csvIndex >= 0
        ? await readCSV(process.argv[csvIndex + 1])
        : [
            [4, 0, 0],
            [0, 3, 0],
            [0, 0, 1],
            [4, 0, 0]
        ];

    const result = model.decompose(matrix);

    const rankIndex = process.argv.indexOf("--rank");
    const requestedRank = rankIndex >= 0
        ? Number(process.argv[rankIndex + 1])
        : 2;

    const selectedRank = model.chooseRank(0.95);

    const approximation = model.reconstruct(requestedRank);

    console.log(JSON.stringify({
        state: model.state,
        shape: result.shape,
        rank: result.rank,
        singularValues: result.singularValues,
        explainedVariance: model.explainedVariance(),
        selectedRank,
        requestedRank,
        approximation,
        reconstructionError: model.reconstructionError(
            matrix,
            requestedRank
        )
    }, null, 2));
}

if (require.main === module) {
    main().catch(error => {
        console.error(`Execution error: ${error.message}`);
        process.exitCode = 1;
    });
}

module.exports = {
    SVDModel,
    validateMatrix,
    jacobiEigen,
    readCSV
};
