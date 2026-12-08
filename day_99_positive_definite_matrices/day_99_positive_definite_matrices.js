
"use strict";

const { EventEmitter } = require("node:events");
const fs = require("node:fs");

class MatrixError extends Error {
    constructor(message) {
        super(message);
        this.name = "MatrixError";
    }
}

class DenseMatrix {
    constructor(data, tolerance = 1e-10) {
        if (!Array.isArray(data) || data.length === 0) {
            throw new MatrixError("Matrix must be nonempty.");
        }

        const n = data.length;

        if (!data.every(row => Array.isArray(row) && row.length === n)) {
            throw new MatrixError("Matrix must be square.");
        }

        if (!Number.isFinite(tolerance) || tolerance <= 0) {
            throw new MatrixError("Invalid tolerance.");
        }

        this.n = n;
        this.tolerance = tolerance;
        this.values = data.map(row => row.map(value => {
            if (typeof value !== "number" || !Number.isFinite(value)) {
                throw new MatrixError("All elements must be finite numbers.");
            }
            return value;
        }));
    }

    static identity(n) {
        if (!Number.isInteger(n) || n <= 0) {
            throw new MatrixError("Dimension must be positive.");
        }
        return new DenseMatrix(
            Array.from({ length: n }, (_, i) =>
                Array.from({ length: n }, (_, j) => Number(i === j))
            )
        );
    }

    static fromFile(path) {
        const data = JSON.parse(fs.readFileSync(path, "utf8"));
        return new DenseMatrix(data);
    }

    transpose() {
        return new DenseMatrix(
            Array.from({ length: this.n }, (_, i) =>
                Array.from({ length: this.n }, (_, j) => this.values[j][i])
            )
        );
    }

    isSymmetric() {
        let scale = 1;
        for (const row of this.values) {
            for (const value of row) {
                scale = Math.max(scale, Math.abs(value));
            }
        }

        for (let i = 0; i < this.n; i++) {
            for (let j = i + 1; j < this.n; j++) {
                if (Math.abs(this.values[i][j] - this.values[j][i]) >
                    this.tolerance * scale) {
                    return false;
                }
            }
        }
        return true;
    }

    multiply(other) {
        this.checkDimension(other);

        const result = Array.from({ length: this.n }, () =>
            Array(this.n).fill(0)
        );

        for (let i = 0; i < this.n; i++) {
            for (let k = 0; k < this.n; k++) {
                for (let j = 0; j < this.n; j++) {
                    result[i][j] += this.values[i][k] * other.values[k][j];
                }
            }
        }

        return new DenseMatrix(result);
    }

    checkDimension(other) {
        if (!(other instanceof DenseMatrix) || other.n !== this.n) {
            throw new MatrixError("Incompatible matrix dimensions.");
        }
    }

    quadraticForm(vector) {
        if (!Array.isArray(vector) || vector.length !== this.n ||
            !vector.every(Number.isFinite)) {
            throw new MatrixError("Invalid vector.");
        }

        let result = 0;

        for (let i = 0; i < this.n; i++) {
            for (let j = 0; j < this.n; j++) {
                result += vector[i] * this.values[i][j] * vector[j];
            }
        }

        return result;
    }

    cholesky() {
        if (!this.isSymmetric()) {
            throw new MatrixError("Cholesky requires a symmetric matrix.");
        }

        const lower = Array.from({ length: this.n }, () =>
            Array(this.n).fill(0)
        );

        for (let i = 0; i < this.n; i++) {
            for (let j = 0; j <= i; j++) {
                let value = this.values[i][j];

                for (let k = 0; k < j; k++) {
                    value -= lower[i][k] * lower[j][k];
                }

                if (i === j) {
                    if (value <= this.tolerance) {
                        throw new MatrixError("Matrix is not positive definite.");
                    }
                    lower[i][j] = Math.sqrt(value);
                } else {
                    lower[i][j] = value / lower[j][j];
                }
            }
        }

        return new DenseMatrix(lower);
    }

    determinant() {
        const a = this.values.map(row => [...row]);
        let result = 1;

        for (let i = 0; i < this.n; i++) {
            let pivot = i;

            for (let r = i + 1; r < this.n; r++) {
                if (Math.abs(a[r][i]) > Math.abs(a[pivot][i])) {
                    pivot = r;
                }
            }

            if (Math.abs(a[pivot][i]) <= this.tolerance) return 0;

            if (pivot !== i) {
                [a[pivot], a[i]] = [a[i], a[pivot]];
                result *= -1;
            }

            const value = a[i][i];
            result *= value;

            for (let r = i + 1; r < this.n; r++) {
                const factor = a[r][i] / value;
                for (let c = i + 1; c < this.n; c++) {
                    a[r][c] -= factor * a[i][c];
                }
            }
        }

        return result;
    }

    eigenvalues(maxIterations = 10000) {
        if (!this.isSymmetric()) {
            throw new MatrixError("Symmetric matrix required.");
        }

        const a = this.values.map(row => [...row]);

        for (let iteration = 0; iteration < maxIterations; iteration++) {
            let p = 0;
            let q = 0;
            let largest = 0;

            for (let i = 0; i < this.n; i++) {
                for (let j = i + 1; j < this.n; j++) {
                    if (Math.abs(a[i][j]) > largest) {
                        largest = Math.abs(a[i][j]);
                        p = i;
                        q = j;
                    }
                }
            }

            if (largest <= this.tolerance) {
                return a.map((row, i) => row[i]).sort((x, y) => x - y);
            }

            const angle = 0.5 * Math.atan2(
                2 * a[p][q], a[q][q] - a[p][p]
            );

            const c = Math.cos(angle);
            const s = Math.sin(angle);

            const app = a[p][p];
            const aqq = a[q][q];
            const apq = a[p][q];

            a[p][p] = c*c*app - 2*s*c*apq + s*s*aqq;
            a[q][q] = s*s*app + 2*s*c*apq + c*c*aqq;
            a[p][q] = a[q][p] = 0;

            for (let k = 0; k < this.n; k++) {
                if (k !== p && k !== q) {
                    const x = a[k][p];
                    const y = a[k][q];

                    a[k][p] = a[p][k] = c*x - s*y;
                    a[k][q] = a[q][k] = s*x + c*y;
                }
            }
        }

        throw new MatrixError("Eigenvalue iteration did not converge.");
    }

    analyze() {
        if (!this.isSymmetric()) {
            throw new MatrixError("Definiteness requires symmetry.");
        }

        const eigenvalues = this.eigenvalues();
        const scale = Math.max(1, ...eigenvalues.map(Math.abs));
        const eps = this.tolerance * scale;

        const positive = eigenvalues.every(x => x > eps);
        const negative = eigenvalues.every(x => x < -eps);
        const nonnegative = eigenvalues.every(x => x >= -eps);
        const nonpositive = eigenvalues.every(x => x <= eps);

        let classification = "indefinite";

        if (positive) classification = "positive_definite";
        else if (negative) classification = "negative_definite";
        else if (nonnegative) classification = "positive_semidefinite";
        else if (nonpositive) classification = "negative_semidefinite";

        let choleskyAvailable = true;

        try {
            this.cholesky();
        } catch {
            choleskyAvailable = false;
        }

        return Object.freeze({
            eigenvalues,
            determinant: this.determinant(),
            trace: this.values.reduce((sum, row, i) => sum + row[i], 0),
            classification,
            choleskyAvailable
        });
    }
}

function covariance(observations) {
    if (!Array.isArray(observations) || observations.length < 2) {
        throw new MatrixError("At least two observations are required.");
    }

    const dimension = observations[0].length;

    if (!dimension || observations.some(
        row => !Array.isArray(row) || row.length !== dimension ||
            !row.every(Number.isFinite)
    )) {
        throw new MatrixError("Invalid observation data.");
    }

    const means = Array(dimension).fill(0);

    for (const row of observations) {
        for (let j = 0; j < dimension; j++) {
            means[j] += row[j] / observations.length;
        }
    }

    const result = Array.from({ length: dimension }, () =>
        Array(dimension).fill(0)
    );

    for (let i = 0; i < dimension; i++) {
        for (let j = 0; j < dimension; j++) {
            for (const row of observations) {
                result[i][j] +=
                    (row[i] - means[i]) * (row[j] - means[j]) /
                    (observations.length - 1);
            }
        }
    }

    return new DenseMatrix(result);
}

class MatrixAnalysisService extends EventEmitter {
    constructor() {
        super();
        this.results = new Map();
    }

    async analyzeAsync(id, matrix) {
        if (typeof id !== "string" || !id.trim()) {
            throw new MatrixError("Analysis identifier is required.");
        }

        if (!(matrix instanceof DenseMatrix)) {
            throw new MatrixError("A valid matrix is required.");
        }

        // Yield to the event loop before numerical processing.
        await new Promise(resolve => setImmediate(resolve));

        try {
            const result = matrix.analyze();
            this.results.set(id, result);
            this.emit("analysisCompleted", { id, result });
            return result;
        } catch (error) {
            this.emit("analysisFailed", { id, message: error.message });
            throw error;
        }
    }

    getResult(id) {
        return this.results.get(id) ?? null;
    }
}

async function main() {
    const examples = new Map([
        ["Positive definite", new DenseMatrix([[4, 1], [1, 3]])],
        ["Positive semidefinite", new DenseMatrix([[1, 1], [1, 1]])],
        ["Indefinite", new DenseMatrix([[1, 2], [2, 1]])],
        ["Negative definite", new DenseMatrix([[-4, 0], [0, -2]])]
    ]);

    const service = new MatrixAnalysisService();

    service.on("analysisCompleted", event => {
        console.log(`Completed: ${event.id}`);
    });

    service.on("analysisFailed", event => {
        console.error(`Failed: ${event.id}: ${event.message}`);
    });

    for (const [name, matrix] of examples) {
        const result = await service.analyzeAsync(name, matrix);
        console.log(name, result);
    }

    const matrix = examples.get("Positive definite");
    console.log("Quadratic form:", matrix.quadraticForm([2, 3]));
    console.log("Cholesky:", matrix.cholesky().values);

    const samples = [
        [10, 20],
        [12, 24],
        [14, 28],
        [16, 32],
        [18, 36]
    ];

    const covarianceMatrix = covariance(samples);
    console.log("Covariance:", covarianceMatrix.values);
    console.log("Covariance analysis:", covarianceMatrix.analyze());

    if (matrix.analyze().classification !== "positive_definite") {
        throw new Error("Positive definiteness assertion failed.");
    }

    if (covarianceMatrix.analyze().classification !== "positive_semidefinite") {
        throw new Error("Covariance validation failed.");
    }

    try {
        new DenseMatrix([[1, 2], [3, 4]]).analyze();
    } catch (error) {
        console.log("Expected validation:", error.message);
    }
}

main().catch(error => {
    console.error("Execution failure:", error.message);
    process.exitCode = 1;
});
