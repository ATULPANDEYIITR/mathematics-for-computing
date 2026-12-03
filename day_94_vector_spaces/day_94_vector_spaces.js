"use strict";

/*
 * Vector Spaces: Basis, Dimension, Span and Linear Independence
 * Runtime: Node.js 18+
 *
 * Uses an event-driven calculation service, numerical elimination,
 * immutable vector coordinates and explicit numerical tolerances.
 */

const EPSILON = 1e-10;

class VectorError extends Error {
    constructor(message) {
        super(message);
        this.name = "VectorError";
    }
}

function validateTolerance(tolerance) {
    if (!Number.isFinite(tolerance) || tolerance <= 0 || tolerance >= 1) {
        throw new VectorError("Tolerance must be between 0 and 1.");
    }
}

class Vector {
    #coordinates;

    constructor(coordinates) {
        if (!Array.isArray(coordinates) || coordinates.length === 0) {
            throw new VectorError("A vector needs at least one coordinate.");
        }

        if (!coordinates.every(Number.isFinite)) {
            throw new VectorError("All coordinates must be finite numbers.");
        }

        this.#coordinates = Object.freeze([...coordinates]);
        Object.freeze(this);
    }

    get coordinates() {
        return this.#coordinates;
    }

    get dimension() {
        return this.#coordinates.length;
    }

    assertCompatible(other) {
        if (!(other instanceof Vector) ||
            this.dimension !== other.dimension) {
            throw new VectorError("Incompatible vectors.");
        }
    }

    add(other) {
        this.assertCompatible(other);
        return new Vector(
            this.#coordinates.map((x, i) => x + other.coordinates[i])
        );
    }

    subtract(other) {
        this.assertCompatible(other);
        return new Vector(
            this.#coordinates.map((x, i) => x - other.coordinates[i])
        );
    }

    scale(scalar) {
        if (!Number.isFinite(scalar)) {
            throw new VectorError("Scalar must be finite.");
        }

        return new Vector(this.#coordinates.map(x => x * scalar));
    }

    dot(other) {
        this.assertCompatible(other);

        return this.#coordinates.reduce(
            (sum, x, i) => sum + x * other.coordinates[i],
            0
        );
    }

    get isZero() {
        return this.#coordinates.every(x => Math.abs(x) <= EPSILON);
    }

    toString() {
        return `(${this.#coordinates.join(", ")})`;
    }
}

function validateCollection(vectors) {
    if (!Array.isArray(vectors)) {
        throw new VectorError("Expected an array of vectors.");
    }

    if (vectors.length === 0) return 0;

    if (!vectors.every(v => v instanceof Vector)) {
        throw new VectorError("Every element must be a Vector.");
    }

    const dimension = vectors[0].dimension;

    if (!vectors.every(v => v.dimension === dimension)) {
        throw new VectorError("All vectors must have equal dimensions.");
    }

    return dimension;
}

function matrixFromColumns(vectors) {
    const dimension = validateCollection(vectors);

    return Array.from(
        { length: dimension },
        (_, row) => vectors.map(v => v.coordinates[row])
    );
}

function reducedRowEchelon(matrix, tolerance = EPSILON) {
    validateTolerance(tolerance);

    if (matrix.length === 0) {
        return { matrix: [], pivots: [] };
    }

    const rows = matrix.map(row => [...row]);
    const width = rows[0].length;

    if (rows.some(row => row.length !== width ||
        !row.every(Number.isFinite))) {
        throw new VectorError("Invalid matrix.");
    }

    let pivotRow = 0;
    const pivots = [];

    for (let column = 0; column < width; column++) {
        let selected = pivotRow;

        for (let r = pivotRow + 1; r < rows.length; r++) {
            if (Math.abs(rows[r][column]) >
                Math.abs(rows[selected]?.[column] ?? 0)) {
                selected = r;
            }
        }

        if (pivotRow >= rows.length ||
            Math.abs(rows[selected][column]) <= tolerance) {
            continue;
        }

        [rows[pivotRow], rows[selected]] =
            [rows[selected], rows[pivotRow]];

        const pivot = rows[pivotRow][column];

        rows[pivotRow] = rows[pivotRow].map(x => x / pivot);

        for (let r = 0; r < rows.length; r++) {
            if (r === pivotRow) continue;

            const factor = rows[r][column];

            if (Math.abs(factor) > tolerance) {
                rows[r] = rows[r].map(
                    (x, c) => x - factor * rows[pivotRow][c]
                );
            }
        }

        pivots.push(column);
        pivotRow++;

        if (pivotRow === rows.length) break;
    }

    return { matrix: rows, pivots };
}

function matrixRank(vectors, tolerance = EPSILON) {
    if (vectors.length === 0) return 0;

    const matrix = matrixFromColumns(vectors);

    return reducedRowEchelon(matrix, tolerance).pivots.length;
}

function isLinearlyIndependent(vectors, tolerance = EPSILON) {
    if (vectors.length === 0) return true;

    return matrixRank(vectors, tolerance) === vectors.length;
}

function belongsToSpan(generators, target, tolerance = EPSILON) {
    if (!(target instanceof Vector)) {
        throw new VectorError("Target must be a Vector.");
    }

    if (generators.length === 0) return target.isZero;

    const dimension = validateCollection(generators);

    if (target.dimension !== dimension) {
        throw new VectorError("Target dimension mismatch.");
    }

    return matrixRank([...generators, target], tolerance) ===
        matrixRank(generators, tolerance);
}

function extractBasis(vectors, tolerance = EPSILON) {
    validateCollection(vectors);

    const basis = [];
    let currentRank = 0;

    for (const vector of vectors) {
        const newRank = matrixRank([...basis, vector], tolerance);

        if (newRank > currentRank) {
            basis.push(vector);
            currentRank = newRank;
        }
    }

    return Object.freeze(basis);
}

function basisCoordinates(basis, target, tolerance = EPSILON) {
    if (basis.length === 0) {
        if (target.isZero) return Object.freeze([]);
        throw new VectorError("Empty basis cannot represent target.");
    }

    validateCollection(basis);

    if (!isLinearlyIndependent(basis, tolerance)) {
        throw new VectorError("Coordinates require an independent basis.");
    }

    if (!belongsToSpan(basis, target, tolerance)) {
        throw new VectorError("Target is outside the basis span.");
    }

    const matrix = matrixFromColumns(basis);

    const augmented = matrix.map(
        (row, i) => [...row, target.coordinates[i]]
    );

    const reduced = reducedRowEchelon(augmented, tolerance);
    const result = new Array(basis.length).fill(0);

    reduced.pivots.forEach((pivot, row) => {
        if (pivot < basis.length) {
            result[pivot] = reduced.matrix[row].at(-1);
        }
    });

    return Object.freeze(result);
}

class VectorSpace {
    constructor(name, ambientDimension, generators) {
        if (typeof name !== "string" || !name.trim()) {
            throw new VectorError("A space requires a name.");
        }

        if (!Number.isInteger(ambientDimension) ||
            ambientDimension <= 0) {
            throw new VectorError("Invalid ambient dimension.");
        }

        validateCollection(generators);

        if (generators.some(v => v.dimension !== ambientDimension)) {
            throw new VectorError("Generator dimension mismatch.");
        }

        this.name = name;
        this.ambientDimension = ambientDimension;
        this.generators = Object.freeze([...generators]);
        Object.freeze(this);
    }

    get basis() {
        return extractBasis(this.generators);
    }

    get dimension() {
        return this.basis.length;
    }

    contains(vector) {
        if (vector.dimension !== this.ambientDimension) return false;
        return belongsToSpan(this.generators, vector);
    }
}

class VectorAnalysisService {
    #listeners = new Map();

    on(event, callback) {
        if (typeof callback !== "function") {
            throw new VectorError("Listener must be a function.");
        }

        if (!this.#listeners.has(event)) {
            this.#listeners.set(event, new Set());
        }

        this.#listeners.get(event).add(callback);

        return () => this.#listeners.get(event)?.delete(callback);
    }

    emit(event, payload) {
        for (const listener of this.#listeners.get(event) ?? []) {
            listener(payload);
        }
    }

    async analyze(name, generators, target) {
        // A Promise boundary allows this service to integrate with
        // asynchronous application workflows.
        const result = await Promise.resolve().then(() => {
            const basis = extractBasis(generators);

            return Object.freeze({
                name,
                generatorCount: generators.length,
                rank: matrixRank(generators),
                dimension: basis.length,
                independent: isLinearlyIndependent(generators),
                basis,
                targetInSpan: target
                    ? belongsToSpan(generators, target)
                    : null
            });
        });

        this.emit("analysis:complete", result);
        return result;
    }
}

async function main() {
    console.log("VECTOR SPACE ANALYSIS");
    console.log("=====================");

    const e1 = new Vector([1, 0, 0]);
    const e2 = new Vector([0, 1, 0]);
    const e3 = new Vector([0, 0, 1]);

    const generators = [
        new Vector([1, 0, 1]),
        new Vector([0, 1, 1]),
        new Vector([1, 1, 2])
    ];

    const target = new Vector([3, 4, 7]);

    const service = new VectorAnalysisService();

    const unsubscribe = service.on(
        "analysis:complete",
        result => console.log("Event: analysis completed for", result.name)
    );

    const result = await service.analyze(
        "Plane in R3",
        generators,
        target
    );

    console.log("\nGenerators:");
    generators.forEach(v => console.log(v.toString()));

    console.log("\nRank:", result.rank);
    console.log("Dimension:", result.dimension);
    console.log("Independent:", result.independent);
    console.log("Basis:", result.basis.map(v => v.toString()));
    console.log("Target in span:", result.targetInSpan);

    const coordinates = basisCoordinates(
        [e1, e2, e3],
        new Vector([5, 6, 7])
    );

    console.log("\nStandard basis coordinates:", coordinates);

    const dependent = [
        new Vector([1, 2]),
        new Vector([2, 4])
    ];

    console.log(
        "Dependent set independent:",
        isLinearlyIndependent(dependent)
    );

    const invalid = new Vector([0, 0, 0]);

    console.log(
        "Zero vector in empty span:",
        belongsToSpan([], new Vector([0, 0]))
    );

    try {
        basisCoordinates(dependent, invalid);
    } catch (error) {
        console.log("Expected failure:", error.message);
    }

    const space = new VectorSpace("R3 plane", 3, generators);

    console.log("\nSpace dimension:", space.dimension);
    console.log("Space basis:", space.basis.map(v => v.toString()));

    if (space.contains(new Vector([2, 3, 5]))) {
        console.log("Membership verification passed.");
    }

    unsubscribe();

    // Numerical algorithms use floating-point arithmetic. Near-singular
    // matrices require a documented tolerance and numerical review.
    console.log("\nNumerical tolerance:", EPSILON);
}

main().catch(error => {
    console.error("Analysis failed:", error.message);
    process.exitCode = 1;
});
