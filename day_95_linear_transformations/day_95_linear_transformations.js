"use strict";

/*
 * Linear Transformation Engine
 *
 * Event-driven implementation of transformation matrices,
 * vector transformations, kernel, image, rank and nullity.
 *
 * Runtime: Node.js 18+
 */

const EPSILON = 1e-10;

class LinearAlgebraError extends Error {
    constructor(message) {
        super(message);
        this.name = "LinearAlgebraError";
    }
}

class Matrix {
    #data;

    constructor(rows) {
        if (!Array.isArray(rows) || rows.length === 0) {
            throw new LinearAlgebraError("Matrix cannot be empty.");
        }

        if (!Array.isArray(rows[0]) || rows[0].length === 0) {
            throw new LinearAlgebraError("Matrix columns cannot be empty.");
        }

        const columns = rows[0].length;

        if (rows.some(row => !Array.isArray(row) || row.length !== columns)) {
            throw new LinearAlgebraError("Matrix must be rectangular.");
        }

        if (rows.some(row =>
            row.some(value => !Number.isFinite(value))
        )) {
            throw new LinearAlgebraError("Entries must be finite numbers.");
        }

        this.#data = rows.map(row => [...row]);
        this.rows = rows.length;
        this.cols = columns;

        Object.freeze(this);
    }

    get data() {
        return this.#data.map(row => [...row]);
    }

    apply(vector) {
        if (!Array.isArray(vector) ||
            vector.length !== this.cols ||
            vector.some(x => !Number.isFinite(x))) {
            throw new LinearAlgebraError(
                "Invalid input vector or incompatible dimensions."
            );
        }

        return this.#data.map(row =>
            row.reduce((sum, value, index) =>
                sum + value * vector[index], 0)
        );
    }

    multiply(other) {
        if (!(other instanceof Matrix) || this.cols !== other.rows) {
            throw new LinearAlgebraError(
                "Incompatible matrices for multiplication."
            );
        }

        const result = Array.from(
            { length: this.rows },
            (_, i) => Array.from(
                { length: other.cols },
                (_, j) => {
                    let sum = 0;

                    for (let k = 0; k < this.cols; k++) {
                        sum += this.#data[i][k] * other.#data[k][j];
                    }

                    return sum;
                }
            )
        );

        return new Matrix(result);
    }

    transpose() {
        return new Matrix(
            Array.from(
                { length: this.cols },
                (_, j) => this.#data.map(row => row[j])
            )
        );
    }

    rref() {
        const a = this.data;
        const pivots = [];
        let pivotRow = 0;

        for (let col = 0; col < this.cols; col++) {
            if (pivotRow >= this.rows) break;

            let selected = pivotRow;

            for (let row = pivotRow + 1; row < this.rows; row++) {
                if (Math.abs(a[row][col]) >
                    Math.abs(a[selected][col])) {
                    selected = row;
                }
            }

            if (Math.abs(a[selected][col]) < EPSILON) continue;

            [a[pivotRow], a[selected]] =
                [a[selected], a[pivotRow]];

            const pivot = a[pivotRow][col];

            a[pivotRow] = a[pivotRow].map(x => x / pivot);

            for (let row = 0; row < this.rows; row++) {
                if (row === pivotRow) continue;

                const factor = a[row][col];

                if (Math.abs(factor) > EPSILON) {
                    for (let j = 0; j < this.cols; j++) {
                        a[row][j] -= factor * a[pivotRow][j];
                    }
                }
            }

            a[pivotRow] = a[pivotRow].map(
                x => Math.abs(x) < EPSILON ? 0 : x
            );

            pivots.push(col);
            pivotRow++;
        }

        return { matrix: new Matrix(a), pivots };
    }

    rank() {
        return this.rref().pivots.length;
    }

    kernelBasis() {
        const { matrix: reduced, pivots } = this.rref();

        const pivotSet = new Set(pivots);
        const freeColumns = Array.from(
            { length: this.cols },
            (_, i) => i
        ).filter(i => !pivotSet.has(i));

        return freeColumns.map(freeColumn => {
            const vector = Array(this.cols).fill(0);
            vector[freeColumn] = 1;

            pivots.forEach((pivotColumn, row) => {
                vector[pivotColumn] =
                    -reduced.#data[row][freeColumn];
            });

            return vector.map(x =>
                Math.abs(x) < EPSILON ? 0 : x
            );
        });
    }

    imageBasis() {
        const { pivots } = this.rref();

        return pivots.map(column =>
            this.#data.map(row => row[column])
        );
    }

    display() {
        return this.#data.map(row =>
            `[${row.map(x => x.toFixed(3)).join(", ")}]`
        ).join("\n");
    }
}

class TransformationEventBus {
    #listeners = new Map();

    on(event, listener) {
        if (typeof listener !== "function") {
            throw new TypeError("Listener must be a function.");
        }

        if (!this.#listeners.has(event)) {
            this.#listeners.set(event, new Set());
        }

        this.#listeners.get(event).add(listener);

        return () => this.off(event, listener);
    }

    off(event, listener) {
        this.#listeners.get(event)?.delete(listener);
    }

    emit(event, payload) {
        for (const listener of this.#listeners.get(event) ?? []) {
            listener(payload);
        }
    }
}

class TransformationService {
    constructor(eventBus) {
        this.eventBus = eventBus;
        this.registry = new Map();
    }

    register(name, matrix, domain, codomain) {
        if (typeof name !== "string" || name.trim() === "") {
            throw new LinearAlgebraError("Transformation name required.");
        }

        if (!(matrix instanceof Matrix)) {
            throw new LinearAlgebraError("A valid matrix is required.");
        }

        if (this.registry.has(name)) {
            throw new LinearAlgebraError("Transformation already exists.");
        }

        const transformation = Object.freeze({
            name,
            matrix,
            domain,
            codomain
        });

        this.registry.set(name, transformation);

        this.eventBus.emit("registered", { name, domain, codomain });

        return transformation;
    }

    async execute(name, vector) {
        const transformation = this.registry.get(name);

        if (!transformation) {
            throw new LinearAlgebraError("Transformation not found.");
        }

        // Promise-based execution permits integration with asynchronous
        // services without changing the mathematical interface.
        await Promise.resolve();

        const result = transformation.matrix.apply(vector);

        const event = {
            name,
            input: [...vector],
            output: [...result]
        };

        this.eventBus.emit("transformed", event);

        return result;
    }

    analyze(name) {
        const transformation = this.registry.get(name);

        if (!transformation) {
            throw new LinearAlgebraError("Unknown transformation.");
        }

        const matrix = transformation.matrix;
        const rank = matrix.rank();
        const kernel = matrix.kernelBasis();
        const image = matrix.imageBasis();
        const nullity = kernel.length;

        const report = {
            name,
            domain: transformation.domain,
            codomain: transformation.codomain,
            rows: matrix.rows,
            columns: matrix.cols,
            rank,
            nullity,
            kernel,
            image,
            rankNullityVerified: rank + nullity === matrix.cols
        };

        this.eventBus.emit("analyzed", report);

        return report;
    }

    list() {
        return [...this.registry.keys()];
    }
}

async function main() {
    const events = new TransformationEventBus();

    events.on("registered", event => {
        console.log("Registered:", event.name);
    });

    events.on("transformed", event => {
        console.log("Transformation event:", event);
    });

    events.on("analyzed", event => {
        console.log(
            `Analysis completed: rank=${event.rank}, nullity=${event.nullity}`
        );
    });

    const service = new TransformationService(events);

    const projection = new Matrix([
        [1, 0, 0],
        [0, 1, 0],
        [0, 0, 0]
    ]);

    service.register(
        "xy-projection",
        projection,
        "R3",
        "R3"
    );

    console.log("\n1. Transformation matrix");
    console.log(projection.display());

    console.log("\n2. Transforming a vector");

    const output = await service.execute(
        "xy-projection",
        [3, 4, 5]
    );

    console.log("Output:", output);

    console.log("\n3. Kernel and image analysis");

    const report = service.analyze("xy-projection");

    console.log("Rank:", report.rank);
    console.log("Nullity:", report.nullity);
    console.log("Kernel basis:", report.kernel);
    console.log("Image basis:", report.image);
    console.log("Rank-nullity theorem:", report.rankNullityVerified);

    console.log("\n4. Composition");

    const scaling = new Matrix([
        [2, 0],
        [0, 3]
    ]);

    const rotation = new Matrix([
        [0, -1],
        [1, 0]
    ]);

    const composition = rotation.multiply(scaling);

    console.log(composition.display());
    console.log("Result:", composition.apply([1, 2]));

    console.log("\n5. Rectangular transformation");

    const rectangular = new Matrix([
        [1, 2, 3],
        [2, 4, 6]
    ]);

    console.log("Rank:", rectangular.rank());
    console.log("Kernel:", rectangular.kernelBasis());
    console.log("Image:", rectangular.imageBasis());

    console.log("\n6. Identity transformation");

    const identity = new Matrix([
        [1, 0],
        [0, 1]
    ]);

    console.log("Rank:", identity.rank());
    console.log("Kernel:", identity.kernelBasis());

    console.log("\n7. Validation");

    try {
        await service.execute("xy-projection", [1, 2]);
    } catch (error) {
        console.log("Expected failure:", error.message);
    }

    try {
        new Matrix([[1, 2], [3]]);
    } catch (error) {
        console.log("Expected matrix failure:", error.message);
    }

    console.log("\n8. Automated assertions");

    console.assert(report.rankNullityVerified);
    console.assert(projection.rank() === 2);
    console.assert(projection.kernelBasis().length === 1);
    console.assert(rectangular.rank() === 1);
    console.assert(identity.rank() === 2);

    console.log("All assertions completed.");
    console.log("Registered transformations:", service.list());
}

main().catch(error => {
    console.error("Execution failed:", error.message);
    process.exitCode = 1;
});
