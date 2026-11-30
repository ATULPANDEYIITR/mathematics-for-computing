"use strict";

const EPSILON = 1e-10;

class MatrixError extends Error {
    constructor(message) {
        super(message);
        this.name = "MatrixError";
    }
}

class Matrix {
    #values;

    constructor(values) {
        if (!Array.isArray(values) || values.length === 0) {
            throw new MatrixError("Matrix requires at least one row.");
        }

        if (!Array.isArray(values[0]) || values[0].length === 0) {
            throw new MatrixError("Matrix requires at least one column.");
        }

        const width = values[0].length;

        if (values.some(row => !Array.isArray(row) || row.length !== width)) {
            throw new MatrixError("Matrix must be rectangular.");
        }

        this.#values = values.map(row => row.map(value => {
            if (
                typeof value !== "number" ||
                !Number.isFinite(value)
            ) {
                throw new MatrixError("Matrix values must be finite numbers.");
            }
            return value;
        }));

        this.rows = values.length;
        this.columns = width;
    }

    static zeros(rows, columns) {
        Matrix.validateDimensions(rows, columns);

        return new Matrix(
            Array.from({ length: rows }, () => Array(columns).fill(0))
        );
    }

    static identity(size) {
        Matrix.validateDimensions(size, size);

        const result = Matrix.zeros(size, size);

        for (let i = 0; i < size; i++) {
            result.#values[i][i] = 1;
        }

        return result;
    }

    static diagonal(values) {
        if (!Array.isArray(values) || values.length === 0) {
            throw new MatrixError("Diagonal requires values.");
        }

        const result = Matrix.zeros(values.length, values.length);

        values.forEach((value, index) => {
            if (typeof value !== "number" || !Number.isFinite(value)) {
                throw new MatrixError("Diagonal values must be finite.");
            }
            result.#values[index][index] = value;
        });

        return result;
    }

    static validateDimensions(rows, columns) {
        if (
            !Number.isInteger(rows) ||
            !Number.isInteger(columns) ||
            rows <= 0 ||
            columns <= 0
        ) {
            throw new MatrixError("Dimensions must be positive integers.");
        }
    }

    toArray() {
        return this.#values.map(row => [...row]);
    }

    get(row, column) {
        this.validateIndex(row, column);
        return this.#values[row][column];
    }

    validateIndex(row, column) {
        if (
            !Number.isInteger(row) ||
            !Number.isInteger(column) ||
            row < 0 ||
            column < 0 ||
            row >= this.rows ||
            column >= this.columns
        ) {
            throw new MatrixError("Matrix index out of bounds.");
        }
    }

    requireSquare() {
        if (this.rows !== this.columns) {
            throw new MatrixError("Operation requires a square matrix.");
        }
    }

    add(other) {
        this.requireSameShape(other);

        return new Matrix(
            this.#values.map((row, i) =>
                row.map((value, j) => value + other.#values[i][j])
            )
        );
    }

    requireSameShape(other) {
        if (
            !(other instanceof Matrix) ||
            this.rows !== other.rows ||
            this.columns !== other.columns
        ) {
            throw new MatrixError("Matrix dimensions must match.");
        }
    }

    multiply(other) {
        if (!(other instanceof Matrix) || this.columns !== other.rows) {
            throw new MatrixError("Incompatible multiplication dimensions.");
        }

        const result = Matrix.zeros(this.rows, other.columns);

        for (let i = 0; i < this.rows; i++) {
            for (let k = 0; k < this.columns; k++) {
                const value = this.#values[i][k];

                if (Math.abs(value) <= EPSILON) continue;

                for (let j = 0; j < other.columns; j++) {
                    result.#values[i][j] += value * other.#values[k][j];
                }
            }
        }

        return result;
    }

    transpose() {
        return new Matrix(
            Array.from({ length: this.columns }, (_, j) =>
                this.#values.map(row => row[j])
            )
        );
    }

    isIdentity() {
        if (this.rows !== this.columns) return false;

        return this.#values.every((row, i) =>
            row.every((value, j) =>
                Math.abs(value - (i === j ? 1 : 0)) <= EPSILON
            )
        );
    }

    isDiagonal() {
        if (this.rows !== this.columns) return false;

        return this.#values.every((row, i) =>
            row.every((value, j) =>
                i === j || Math.abs(value) <= EPSILON
            )
        );
    }

    isSymmetric() {
        if (this.rows !== this.columns) return false;

        for (let i = 0; i < this.rows; i++) {
            for (let j = i + 1; j < this.columns; j++) {
                if (
                    Math.abs(this.#values[i][j] - this.#values[j][i]) >
                    EPSILON
                ) return false;
            }
        }

        return true;
    }

    isUpperTriangular() {
        if (this.rows !== this.columns) return false;

        return this.#values.every((row, i) =>
            row.slice(0, i).every(value => Math.abs(value) <= EPSILON)
        );
    }

    isLowerTriangular() {
        if (this.rows !== this.columns) return false;

        return this.#values.every((row, i) =>
            row.slice(i + 1).every(value => Math.abs(value) <= EPSILON)
        );
    }

    nonzeroCount() {
        return this.#values.reduce(
            (total, row) => total + row.filter(
                value => Math.abs(value) > EPSILON
            ).length,
            0
        );
    }

    sparsity() {
        return 1 - this.nonzeroCount() / (this.rows * this.columns);
    }

    isSparse(threshold = 0.5) {
        if (
            typeof threshold !== "number" ||
            threshold < 0 ||
            threshold > 1
        ) {
            throw new MatrixError("Invalid sparsity threshold.");
        }

        return this.sparsity() >= threshold;
    }

    trace() {
        this.requireSquare();

        return this.#values.reduce(
            (sum, row, index) => sum + row[index],
            0
        );
    }

    determinant() {
        this.requireSquare();

        const data = this.toArray();
        let determinant = 1;

        for (let column = 0; column < this.rows; column++) {
            let pivot = column;

            for (let row = column + 1; row < this.rows; row++) {
                if (
                    Math.abs(data[row][column]) >
                    Math.abs(data[pivot][column])
                ) pivot = row;
            }

            if (Math.abs(data[pivot][column]) <= EPSILON) return 0;

            if (pivot !== column) {
                [data[pivot], data[column]] = [data[column], data[pivot]];
                determinant *= -1;
            }

            const pivotValue = data[column][column];
            determinant *= pivotValue;

            for (let row = column + 1; row < this.rows; row++) {
                const factor = data[row][column] / pivotValue;

                for (let j = column + 1; j < this.columns; j++) {
                    data[row][j] -= factor * data[column][j];
                }
            }
        }

        return determinant;
    }

    inverse() {
        this.requireSquare();

        const n = this.rows;
        const left = this.toArray();
        const right = Matrix.identity(n).toArray();

        for (let column = 0; column < n; column++) {
            let pivotRow = column;

            for (let row = column + 1; row < n; row++) {
                if (
                    Math.abs(left[row][column]) >
                    Math.abs(left[pivotRow][column])
                ) pivotRow = row;
            }

            if (Math.abs(left[pivotRow][column]) <= EPSILON) {
                throw new MatrixError("Matrix is singular.");
            }

            [left[column], left[pivotRow]] = [left[pivotRow], left[column]];
            [right[column], right[pivotRow]] = [right[pivotRow], right[column]];

            const pivot = left[column][column];

            for (let j = 0; j < n; j++) {
                left[column][j] /= pivot;
                right[column][j] /= pivot;
            }

            for (let row = 0; row < n; row++) {
                if (row === column) continue;

                const factor = left[row][column];

                for (let j = 0; j < n; j++) {
                    left[row][j] -= factor * left[column][j];
                    right[row][j] -= factor * right[column][j];
                }
            }
        }

        return new Matrix(right);
    }

    analyze() {
        const properties = new Set();

        if (this.isIdentity()) properties.add("identity");
        if (this.isDiagonal()) properties.add("diagonal");
        if (this.isSymmetric()) properties.add("symmetric");
        if (this.isUpperTriangular()) properties.add("upper_triangular");
        if (this.isLowerTriangular()) properties.add("lower_triangular");
        if (this.isSparse()) properties.add("sparse");

        let invertible = false;

        if (this.rows === this.columns) {
            invertible = Math.abs(this.determinant()) > EPSILON;
        }

        if (invertible) properties.add("invertible");

        return Object.freeze({
            rows: this.rows,
            columns: this.columns,
            properties: [...properties],
            determinant: this.rows === this.columns
                ? this.determinant()
                : null,
            trace: this.rows === this.columns ? this.trace() : null,
            nonzeroCount: this.nonzeroCount(),
            sparsity: this.sparsity()
        });
    }
}

class SparseMatrix {
    #entries = new Map();

    constructor(rows, columns) {
        Matrix.validateDimensions(rows, columns);
        this.rows = rows;
        this.columns = columns;
    }

    set(row, column, value) {
        if (
            !Number.isInteger(row) ||
            !Number.isInteger(column) ||
            row < 0 ||
            column < 0 ||
            row >= this.rows ||
            column >= this.columns
        ) {
            throw new MatrixError("Sparse index out of bounds.");
        }

        if (typeof value !== "number" || !Number.isFinite(value)) {
            throw new MatrixError("Sparse values must be finite.");
        }

        const key = `${row}:${column}`;

        if (Math.abs(value) <= EPSILON) {
            this.#entries.delete(key);
        } else {
            this.#entries.set(key, { row, column, value });
        }
    }

    get(row, column) {
        const key = `${row}:${column}`;
        return this.#entries.get(key)?.value ?? 0;
    }

    multiplyVector(vector) {
        if (!Array.isArray(vector) || vector.length !== this.columns) {
            throw new MatrixError("Vector dimension mismatch.");
        }

        if (!vector.every(Number.isFinite)) {
            throw new MatrixError("Vector must contain finite numbers.");
        }

        const result = Array(this.rows).fill(0);

        for (const entry of this.#entries.values()) {
            result[entry.row] += entry.value * vector[entry.column];
        }

        return result;
    }

    get storedElements() {
        return this.#entries.size;
    }

    sparsity() {
        return 1 - this.storedElements / (this.rows * this.columns);
    }
}

// Event-driven analysis service separates computation from reporting.
class MatrixAnalysisService extends EventTarget {
    constructor() {
        super();
        this.history = [];
    }

    async analyze(name, matrix) {
        if (!(matrix instanceof Matrix)) {
            throw new MatrixError("Analysis requires a Matrix instance.");
        }

        // Yield control so callers can schedule multiple analysis requests.
        await Promise.resolve();

        const report = Object.freeze({
            name,
            ...matrix.analyze(),
            analyzedAt: new Date().toISOString()
        });

        this.history.push(report);

        this.dispatchEvent(new CustomEvent("matrix-analyzed", {
            detail: report
        }));

        return report;
    }

    getHistory() {
        return this.history.map(report => ({ ...report }));
    }
}

async function main() {
    const service = new MatrixAnalysisService();

    service.addEventListener("matrix-analyzed", event => {
        console.log(`Analysis completed: ${event.detail.name}`);
    });

    const examples = new Map([
        ["Identity", Matrix.identity(3)],
        ["Diagonal", Matrix.diagonal([2, 4, 8])],
        ["Symmetric", new Matrix([
            [4, 2, 1],
            [2, 5, 3],
            [1, 3, 6]
        ])],
        ["Upper triangular", new Matrix([
            [2, 3, 4],
            [0, 5, 6],
            [0, 0, 7]
        ])],
        ["Sparse", new Matrix([
            [1, 0, 0],
            [0, 0, 2],
            [0, 0, 0]
        ])]
    ]);

    const reports = await Promise.all(
        [...examples].map(([name, matrix]) => service.analyze(name, matrix))
    );

    console.log("\nPROPERTY REPORTS");

    for (const report of reports) {
        console.log(JSON.stringify(report, null, 2));
    }

    const matrix = new Matrix([
        [4, 7],
        [2, 6]
    ]);

    const inverse = matrix.inverse();
    const product = matrix.multiply(inverse);

    console.log("\nINVERSE");
    console.log(inverse.toArray());
    console.log("Verification:", product.isIdentity());

    if (!product.isIdentity()) {
        throw new Error("Inverse verification failed.");
    }

    const sparse = new SparseMatrix(1000, 1000);
    sparse.set(0, 0, 5);
    sparse.set(500, 700, 9);
    sparse.set(999, 999, 3);

    console.log("\nSPARSE MATRIX");
    console.log("Stored:", sparse.storedElements);
    console.log("Sparsity:", sparse.sparsity());
    console.log("Vector result:", sparse.multiplyVector(
        Array(1000).fill(1)
    ));

    console.log("\nEDGE CASES");

    try {
        new Matrix([[1, 2], [2, 4]]).inverse();
    } catch (error) {
        if (!(error instanceof MatrixError)) throw error;
        console.log("Singular matrix rejected:", error.message);
    }

    try {
        new Matrix([[1, 2], [3]]); 
    } catch (error) {
        console.log("Irregular matrix rejected:", error.message);
    }

    console.log("\nCompleted successfully.");
}

main().catch(error => {
    console.error("Application failure:", error.message);
    process.exitCode = 1;
});
