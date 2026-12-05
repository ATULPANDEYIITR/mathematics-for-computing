"use strict";

/*
 * Eigenvalues and Eigenvectors
 * Characteristic Equations and Eigenspaces
 *
 * Node.js standard-library implementation.
 *
 * Engineering perspective:
 * - Event-driven spectral computation
 * - Asynchronous analysis requests
 * - Matrix validation
 * - Characteristic polynomial calculation
 * - Jacobi eigenvalue decomposition
 * - Power iteration
 * - Eigenspace calculation
 * - Numerical diagnostics
 * - Structured result events
 */

const { EventEmitter } = require("node:events");

class MatrixValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = "MatrixValidationError";
    }
}

class ComputationError extends Error {
    constructor(message) {
        super(message);
        this.name = "ComputationError";
    }
}

class Matrix {
    constructor(values) {
        if (!Array.isArray(values) || values.length === 0) {
            throw new MatrixValidationError(
                "Matrix must contain at least one row."
            );
        }

        const n = values.length;

        if (values.some(
            row => !Array.isArray(row) || row.length !== n
        )) {
            throw new MatrixValidationError(
                "Matrix must be square."
            );
        }

        this.values = values.map(row => row.map(value => {
            if (
                typeof value !== "number" ||
                !Number.isFinite(value)
            ) {
                throw new MatrixValidationError(
                    "All entries must be finite numbers."
                );
            }

            return value;
        }));

        Object.freeze(this.values);
    }

    get size() {
        return this.values.length;
    }

    isSymmetric(tolerance = 1e-10) {
        for (let i = 0; i < this.size; i++) {
            for (let j = i + 1; j < this.size; j++) {
                if (
                    Math.abs(
                        this.values[i][j] - this.values[j][i]
                    ) > tolerance
                ) {
                    return false;
                }
            }
        }

        return true;
    }

    multiplyVector(vector) {
        if (vector.length !== this.size) {
            throw new MatrixValidationError(
                "Vector dimension does not match matrix."
            );
        }

        return this.values.map(row =>
            row.reduce(
                (sum, value, index) =>
                    sum + value * vector[index],
                0
            )
        );
    }

    characteristicCoefficients() {
        const n = this.size;

        let b = identity(n);
        const coefficients = [1];

        for (let k = 1; k <= n; k++) {
            const product = multiply(this.values, b);

            const trace = product.reduce(
                (sum, row, index) => sum + row[index],
                0
            );

            const coefficient = -trace / k;

            coefficients.push(coefficient);

            b = product.map((row, i) =>
                row.map((value, j) =>
                    value + (i === j ? coefficient : 0)
                )
            );
        }

        return coefficients;
    }
}

function identity(n) {
    return Array.from(
        { length: n },
        (_, i) => Array.from(
            { length: n },
            (_, j) => i === j ? 1 : 0
        )
    );
}

function transpose(matrix) {
    return matrix[0].map(
        (_, j) => matrix.map(row => row[j])
    );
}

function multiply(a, b) {
    const bt = transpose(b);

    return a.map(row =>
        bt.map(col =>
            row.reduce(
                (sum, value, index) =>
                    sum + value * col[index],
                0
            )
        )
    );
}

function norm(vector) {
    return Math.sqrt(
        vector.reduce((sum, value) => sum + value * value, 0)
    );
}

function normalize(vector) {
    const length = norm(vector);

    if (length < 1e-14) {
        throw new ComputationError(
            "Zero vector cannot be normalized."
        );
    }

    return vector.map(value => value / length);
}

function jacobi(matrix, tolerance = 1e-12, maxIterations = 10000) {
    const source = new Matrix(matrix);

    if (!source.isSymmetric()) {
        throw new MatrixValidationError(
            "Jacobi decomposition requires a symmetric matrix."
        );
    }

    const n = source.size;
    const a = source.values.map(row => [...row]);
    const vectors = identity(n);

    if (n === 1) {
        return {
            eigenvalues: [a[0][0]],
            eigenvectors: vectors,
            iterations: 0
        };
    }

    for (let iteration = 0; iteration <= maxIterations; iteration++) {
        let p = 0;
        let q = 1;
        let maximum = Math.abs(a[p][q]);

        for (let i = 0; i < n; i++) {
            for (let j = i + 1; j < n; j++) {
                const candidate = Math.abs(a[i][j]);

                if (candidate > maximum) {
                    maximum = candidate;
                    p = i;
                    q = j;
                }
            }
        }

        if (maximum <= tolerance) {
            const order = Array.from(
                { length: n },
                (_, i) => i
            ).sort((i, j) => a[j][j] - a[i][i]);

            return {
                eigenvalues: order.map(i => a[i][i]),
                eigenvectors: vectors.map(
                    row => order.map(col => row[col])
                ),
                iterations: iteration
            };
        }

        if (iteration === maxIterations) {
            break;
        }

        const tau = (a[q][q] - a[p][p]) / (2 * a[p][q]);

        const t = (
            Math.sign(tau || 1) /
            (Math.abs(tau) + Math.sqrt(1 + tau * tau))
        );

        const c = 1 / Math.sqrt(1 + t * t);
        const s = t * c;

        const app = a[p][p];
        const aqq = a[q][q];
        const apq = a[p][q];

        a[p][p] = app - t * apq;
        a[q][q] = aqq + t * apq;
        a[p][q] = 0;
        a[q][p] = 0;

        for (let k = 0; k < n; k++) {
            if (k !== p && k !== q) {
                const akp = a[k][p];
                const akq = a[k][q];

                a[k][p] = c * akp - s * akq;
                a[p][k] = a[k][p];

                a[k][q] = s * akp + c * akq;
                a[q][k] = a[k][q];
            }

            const vkp = vectors[k][p];
            const vkq = vectors[k][q];

            vectors[k][p] = c * vkp - s * vkq;
            vectors[k][q] = s * vkp + c * vkq;
        }
    }

    throw new ComputationError(
        "Jacobi decomposition did not converge."
    );
}

function residual(matrix, eigenvalue, eigenvector) {
    const av = matrix.multiplyVector(eigenvector);

    return norm(
        av.map((value, i) =>
            value - eigenvalue * eigenvector[i]
        )
    );
}

function nullspace(matrix, tolerance = 1e-9) {
    const a = matrix.map(row => [...row]);
    const rows = a.length;
    const columns = a[0].length;

    let pivotRow = 0;
    const pivots = [];

    for (let col = 0; col < columns; col++) {
        if (pivotRow >= rows) break;

        let selected = pivotRow;

        for (let r = pivotRow + 1; r < rows; r++) {
            if (
                Math.abs(a[r][col]) >
                Math.abs(a[selected][col])
            ) {
                selected = r;
            }
        }

        if (Math.abs(a[selected][col]) <= tolerance) {
            continue;
        }

        [a[pivotRow], a[selected]] = [
            a[selected],
            a[pivotRow]
        ];

        const divisor = a[pivotRow][col];

        a[pivotRow] = a[pivotRow].map(
            value => value / divisor
        );

        for (let r = 0; r < rows; r++) {
            if (r === pivotRow) continue;

            const factor = a[r][col];

            for (let j = 0; j < columns; j++) {
                a[r][j] -= factor * a[pivotRow][j];
            }
        }

        pivots.push(col);
        pivotRow++;
    }

    const free = Array.from(
        { length: columns },
        (_, i) => i
    ).filter(col => !pivots.includes(col));

    return free.map(freeColumn => {
        const vector = Array(columns).fill(0);
        vector[freeColumn] = 1;

        pivots.forEach((pivot, row) => {
            vector[pivot] = -a[row][freeColumn];
        });

        return normalize(vector);
    });
}

function calculateEigenspace(matrix, eigenvalue) {
    const n = matrix.size;

    const shifted = matrix.values.map(
        (row, i) => row.map(
            (value, j) =>
                value - (i === j ? eigenvalue : 0)
        )
    );

    return nullspace(shifted);
}

class PowerIteration {
    constructor(matrix) {
        this.matrix = matrix;
    }

    execute(maxIterations = 10000, tolerance = 1e-10) {
        const n = this.matrix.size;

        let vector = normalize(
            Array.from({ length: n }, (_, i) => i + 1)
        );

        let eigenvalue = 0;

        for (let iteration = 1; iteration <= maxIterations; iteration++) {
            const next = normalize(
                this.matrix.multiplyVector(vector)
            );

            const av = this.matrix.multiplyVector(next);

            const nextEigenvalue = next.reduce(
                (sum, value, i) => sum + value * av[i],
                0
            );

            const error = norm(
                next.map((value, i) => value - vector[i])
            );

            vector = next;
            eigenvalue = nextEigenvalue;

            if (error <= tolerance) {
                return {
                    eigenvalue,
                    eigenvector: vector,
                    iterations: iteration,
                    residual: residual(
                        this.matrix,
                        eigenvalue,
                        vector
                    )
                };
            }
        }

        throw new ComputationError(
            "Power iteration did not converge."
        );
    }
}

class SpectralAnalyzer extends EventEmitter {
    constructor() {
        super();
        this.jobs = new Map();
        this.nextJobId = 1;
    }

    async analyze(name, values) {
        const id = this.nextJobId++;

        if (typeof name !== "string" || !name.trim()) {
            throw new MatrixValidationError(
                "Analysis name is required."
            );
        }

        const matrix = new Matrix(values);

        if (!matrix.isSymmetric()) {
            throw new MatrixValidationError(
                "Only real symmetric matrices are supported."
            );
        }

        const job = {
            id,
            name: name.trim(),
            status: "RUNNING",
            startedAt: new Date().toISOString()
        };

        this.jobs.set(id, job);
        this.emit("analysis.started", { ...job });

        try {
            // Yield to the Node.js event loop before numerical work.
            await new Promise(resolve => setImmediate(resolve));

            const coefficients = matrix.characteristicCoefficients();
            const decomposition = jacobi(matrix.values);

            const eigenpairs = decomposition.eigenvalues.map(
                (value, index) => {
                    const vector = normalize(
                        decomposition.eigenvectors.map(
                            row => row[index]
                        )
                    );

                    return {
                        eigenvalue: value,
                        eigenvector: vector,
                        residual: residual(matrix, value, vector)
                    };
                }
            );

            const result = {
                id,
                name: job.name,
                characteristicCoefficients: coefficients,
                eigenpairs,
                eigenspaces: eigenpairs.map(pair => ({
                    eigenvalue: pair.eigenvalue,
                    basis: calculateEigenspace(
                        matrix,
                        pair.eigenvalue
                    )
                })),
                iterations: decomposition.iterations
            };

            job.status = "COMPLETED";
            job.completedAt = new Date().toISOString();

            this.emit("analysis.completed", result);

            return result;
        } catch (error) {
            job.status = "FAILED";
            job.error = error.message;

            this.emit("analysis.failed", {
                id,
                name: job.name,
                error: error.message
            });

            throw error;
        }
    }

    getJob(id) {
        const job = this.jobs.get(id);

        return job ? { ...job } : null;
    }
}

async function main() {
    const analyzer = new SpectralAnalyzer();

    analyzer.on("analysis.started", job => {
        console.log(`Started analysis ${job.id}: ${job.name}`);
    });

    analyzer.on("analysis.completed", result => {
        console.log(
            `Completed analysis ${result.id}: ` +
            `${result.eigenpairs.length} eigenpairs calculated.`
        );
    });

    analyzer.on("analysis.failed", failure => {
        console.error("Analysis failed:", failure.error);
    });

    const cases = [
        {
            name: "Two-dimensional matrix",
            matrix: [
                [4, 1],
                [1, 3]
            ]
        },
        {
            name: "Repeated eigenvalues",
            matrix: [
                [5, 0, 0],
                [0, 5, 0],
                [0, 0, 2]
            ]
        },
        {
            name: "Three-dimensional matrix",
            matrix: [
                [4, 1, 0],
                [1, 3, 1],
                [0, 1, 2]
            ]
        }
    ];

    const results = await Promise.all(
        cases.map(async item => {
            return analyzer.analyze(item.name, item.matrix);
        })
    );

    for (const result of results) {
        console.log("\nAnalysis:", result.name);

        console.log(
            "Characteristic coefficients:",
            result.characteristicCoefficients
        );

        for (const pair of result.eigenpairs) {
            console.log({
                eigenvalue: pair.eigenvalue,
                eigenvector: pair.eigenvector,
                residual: pair.residual
            });
        }

        console.log("Eigenspaces:", result.eigenspaces);
    }

    const powerMatrix = new Matrix([
        [4, 1],
        [1, 3]
    ]);

    const dominant = new PowerIteration(powerMatrix).execute();

    console.log("\nDominant eigenpair using power iteration:");
    console.log(dominant);

    console.log("\nValidation tests:");

    const identityMatrix = new Matrix([
        [1, 0],
        [0, 1]
    ]);

    const identitySpace = calculateEigenspace(
        identityMatrix,
        1
    );

    if (identitySpace.length !== 2) {
        throw new ComputationError(
            "Identity eigenspace test failed."
        );
    }

    if (results.some(
        result => result.eigenpairs.some(
            pair => pair.residual > 1e-8
        )
    )) {
        throw new ComputationError(
            "Residual validation failed."
        );
    }

    try {
        new Matrix([[1, 2], [3]]);
        throw new Error("Invalid matrix was accepted.");
    } catch (error) {
        if (!(error instanceof MatrixValidationError)) {
            throw error;
        }
    }

    console.log("All tests passed.");
}

main().catch(error => {
    console.error("Fatal execution error:", error.message);
    process.exitCode = 1;
});
