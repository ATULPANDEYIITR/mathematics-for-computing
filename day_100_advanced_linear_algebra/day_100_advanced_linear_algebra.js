'use strict';

/*
 * Advanced Linear Algebra
 * Spectral theorem, orthogonality, projections and spectral decomposition.
 *
 * Runtime: Node.js 18+
 * Dependencies: none
 */

const { EventEmitter } = require('node:events');
const assert = require('node:assert/strict');

class AlgebraError extends Error {
    constructor(message, code = 'LINEAR_ALGEBRA_ERROR') {
        super(message);
        this.name = 'AlgebraError';
        this.code = code;
    }
}

class Matrix {
    #data;
    #rows;
    #columns;

    constructor(data) {
        if (!Array.isArray(data) || data.length === 0) {
            throw new AlgebraError('Matrix cannot be empty.');
        }

        if (!Array.isArray(data[0]) || data[0].length === 0) {
            throw new AlgebraError('Matrix rows cannot be empty.');
        }

        const columns = data[0].length;

        for (const row of data) {
            if (!Array.isArray(row) || row.length !== columns) {
                throw new AlgebraError('Matrix must be rectangular.');
            }

            for (const value of row) {
                if (typeof value !== 'number' || !Number.isFinite(value)) {
                    throw new AlgebraError('Matrix values must be finite numbers.');
                }
            }
        }

        this.#data = data.map(row => [...row]);
        this.#rows = data.length;
        this.#columns = columns;
    }

    get rows() {
        return this.#rows;
    }

    get columns() {
        return this.#columns;
    }

    get square() {
        return this.#rows === this.#columns;
    }

    get data() {
        return this.#data.map(row => [...row]);
    }

    at(i, j) {
        return this.#data[i][j];
    }

    transpose() {
        return new Matrix(
            Array.from(
                { length: this.#columns },
                (_, j) => this.#data.map(row => row[j])
            )
        );
    }

    multiply(other) {
        if (!(other instanceof Matrix)) {
            throw new AlgebraError('Expected a Matrix instance.');
        }

        if (this.#columns !== other.#rows) {
            throw new AlgebraError('Incompatible matrix dimensions.');
        }

        const result = Array.from(
            { length: this.#rows },
            () => Array(other.#columns).fill(0)
        );

        for (let i = 0; i < this.#rows; i++) {
            for (let k = 0; k < this.#columns; k++) {
                const value = this.#data[i][k];

                for (let j = 0; j < other.#columns; j++) {
                    result[i][j] += value * other.#data[k][j];
                }
            }
        }

        return new Matrix(result);
    }

    multiplyVector(vector) {
        validateVector(vector);

        if (vector.length !== this.#columns) {
            throw new AlgebraError('Incompatible matrix-vector dimensions.');
        }

        return this.#data.map(row => dot(row, vector));
    }

    isSymmetric(tolerance = 1e-10) {
        if (!this.square) {
            return false;
        }

        if (!Number.isFinite(tolerance) || tolerance < 0) {
            throw new AlgebraError('Invalid tolerance.');
        }

        for (let i = 0; i < this.#rows; i++) {
            for (let j = i + 1; j < this.#columns; j++) {
                if (Math.abs(this.#data[i][j] - this.#data[j][i]) > tolerance) {
                    return false;
                }
            }
        }

        return true;
    }

    static identity(n) {
        if (!Number.isInteger(n) || n <= 0) {
            throw new AlgebraError('Identity dimension must be positive.');
        }

        return new Matrix(
            Array.from(
                { length: n },
                (_, i) => Array.from(
                    { length: n },
                    (_, j) => i === j ? 1 : 0
                )
            )
        );
    }
}

function validateVector(vector) {
    if (!Array.isArray(vector) || vector.length === 0) {
        throw new AlgebraError('Vector cannot be empty.');
    }

    if (vector.some(x => typeof x !== 'number' || !Number.isFinite(x))) {
        throw new AlgebraError('Vector must contain finite numbers.');
    }
}

function dot(a, b) {
    validateVector(a);
    validateVector(b);

    if (a.length !== b.length) {
        throw new AlgebraError('Vector dimensions differ.');
    }

    return a.reduce((sum, x, i) => sum + x * b[i], 0);
}

function vectorNorm(v) {
    return Math.sqrt(dot(v, v));
}

function normalize(v) {
    const length = vectorNorm(v);

    if (length <= 1e-12) {
        throw new AlgebraError('Cannot normalize a zero vector.');
    }

    return v.map(x => x / length);
}

function subtract(a, b) {
    if (a.length !== b.length) {
        throw new AlgebraError('Vector dimensions differ.');
    }

    return a.map((x, i) => x - b[i]);
}

function scale(v, scalar) {
    if (!Number.isFinite(scalar)) {
        throw new AlgebraError('Scalar must be finite.');
    }

    return v.map(x => x * scalar);
}

function add(a, b) {
    if (a.length !== b.length) {
        throw new AlgebraError('Vector dimensions differ.');
    }

    return a.map((x, i) => x + b[i]);
}

function orthonormalize(vectors, tolerance = 1e-10) {
    if (!Array.isArray(vectors) || vectors.length === 0) {
        throw new AlgebraError('At least one basis vector is required.');
    }

    const dimension = vectors[0].length;
    const basis = [];

    for (const vector of vectors) {
        validateVector(vector);

        if (vector.length !== dimension) {
            throw new AlgebraError('Inconsistent basis dimensions.');
        }

        let residual = [...vector];

        // Two passes of modified Gram-Schmidt.
        for (let pass = 0; pass < 2; pass++) {
            for (const q of basis) {
                residual = subtract(
                    residual,
                    scale(q, dot(q, residual))
                );
            }
        }

        const length = vectorNorm(residual);

        if (length <= tolerance) {
            throw new AlgebraError('Linearly dependent basis vectors.');
        }

        basis.push(scale(residual, 1 / length));
    }

    return new Matrix(
        Array.from(
            { length: dimension },
            (_, i) => basis.map(q => q[i])
        )
    );
}

function orthogonalityError(q) {
    const gram = q.transpose().multiply(q);
    let error = 0;

    for (let i = 0; i < gram.rows; i++) {
        for (let j = 0; j < gram.columns; j++) {
            const expected = i === j ? 1 : 0;
            error = Math.max(error, Math.abs(gram.at(i, j) - expected));
        }
    }

    return error;
}

function project(vector, basis) {
    validateVector(vector);

    if (!(basis instanceof Matrix)) {
        throw new AlgebraError('Basis must be a Matrix.');
    }

    if (basis.rows !== vector.length) {
        throw new AlgebraError('Projection dimensions differ.');
    }

    if (orthogonalityError(basis) > 1e-8) {
        throw new AlgebraError('Basis columns must be orthonormal.');
    }

    const coefficients = basis.transpose().multiplyVector(vector);
    return basis.multiplyVector(coefficients);
}

function projectionMatrix(basis) {
    if (orthogonalityError(basis) > 1e-8) {
        throw new AlgebraError('Basis columns must be orthonormal.');
    }

    return basis.multiply(basis.transpose());
}

class SpectralEngine extends EventEmitter {
    constructor({ tolerance = 1e-12, maxIterations = 100000 } = {}) {
        super();

        if (!Number.isFinite(tolerance) || tolerance <= 0) {
            throw new AlgebraError('Tolerance must be positive.');
        }

        if (!Number.isInteger(maxIterations) || maxIterations <= 0) {
            throw new AlgebraError('Invalid iteration limit.');
        }

        this.tolerance = tolerance;
        this.maxIterations = maxIterations;
    }

    async decompose(matrix) {
        if (!(matrix instanceof Matrix) || !matrix.square) {
            throw new AlgebraError('A square Matrix is required.');
        }

        if (!matrix.isSymmetric()) {
            throw new AlgebraError('Spectral decomposition requires symmetry.');
        }

        const n = matrix.rows;
        const a = matrix.data;
        const q = Matrix.identity(n).data;

        let residual = 0;
        let iteration = 0;

        for (iteration = 1; iteration <= this.maxIterations; iteration++) {
            let p = 0;
            let r = 0;
            let largest = 0;

            for (let i = 0; i < n; i++) {
                for (let j = i + 1; j < n; j++) {
                    if (Math.abs(a[i][j]) > largest) {
                        largest = Math.abs(a[i][j]);
                        p = i;
                        r = j;
                    }
                }
            }

            residual = largest;

            if (largest <= this.tolerance) {
                break;
            }

            const tau = (a[r][r] - a[p][p]) / (2 * a[p][r]);

            const t = tau === 0
                ? 1
                : Math.sign(tau) / (Math.abs(tau) + Math.sqrt(1 + tau * tau));

            const c = 1 / Math.sqrt(1 + t * t);
            const s = t * c;

            const app = a[p][p];
            const arr = a[r][r];
            const apr = a[p][r];

            a[p][p] = app - t * apr;
            a[r][r] = arr + t * apr;
            a[p][r] = 0;
            a[r][p] = 0;

            for (let k = 0; k < n; k++) {
                if (k !== p && k !== r) {
                    const kp = a[k][p];
                    const kr = a[k][r];

                    a[k][p] = c * kp - s * kr;
                    a[p][k] = a[k][p];

                    a[k][r] = s * kp + c * kr;
                    a[r][k] = a[k][r];
                }

                const qp = q[k][p];
                const qr = q[k][r];

                q[k][p] = c * qp - s * qr;
                q[k][r] = s * qp + c * qr;
            }

            // Yield periodically so asynchronous callers can process events.
            if (iteration % 64 === 0) {
                this.emit('progress', {
                    iteration,
                    residual
                });

                await new Promise(resolve => setImmediate(resolve));
            }
        }

        if (iteration > this.maxIterations) {
            throw new AlgebraError('Jacobi algorithm failed to converge.');
        }

        const pairs = Array.from({ length: n }, (_, i) => ({
            value: a[i][i],
            vector: normalize(q.map(row => row[i]))
        })).sort((x, y) => y.value - x.value);

        const eigenvectors = new Matrix(
            Array.from(
                { length: n },
                (_, i) => pairs.map(pair => pair.vector[i])
            )
        );

        const result = Object.freeze({
            eigenvalues: Object.freeze(pairs.map(pair => pair.value)),
            eigenvectors,
            iterations: iteration,
            residual
        });

        if (orthogonalityError(eigenvectors) > 1e-8) {
            throw new AlgebraError('Eigenvector orthogonality validation failed.');
        }

        this.emit('completed', {
            iterations: iteration,
            residual
        });

        return result;
    }
}

function reconstruct(decomposition) {
    const { eigenvalues, eigenvectors: q } = decomposition;
    const n = eigenvalues.length;

    const weighted = new Matrix(
        Array.from(
            { length: n },
            (_, i) => Array.from(
                { length: n },
                (_, j) => q.at(i, j) * eigenvalues[j]
            )
        )
    );

    return weighted.multiply(q.transpose());
}

function frobeniusError(a, b) {
    if (a.rows !== b.rows || a.columns !== b.columns) {
        throw new AlgebraError('Matrix dimensions differ.');
    }

    let sum = 0;

    for (let i = 0; i < a.rows; i++) {
        for (let j = 0; j < a.columns; j++) {
            sum += (a.at(i, j) - b.at(i, j)) ** 2;
        }
    }

    return Math.sqrt(sum);
}

async function runTests() {
    const a = new Matrix([
        [4, 1, 1],
        [1, 3, 0],
        [1, 0, 2]
    ]);

    const engine = new SpectralEngine();

    const progressEvents = [];
    engine.on('progress', event => progressEvents.push(event));

    const result = await engine.decompose(a);
    const rebuilt = reconstruct(result);

    assert.ok(frobeniusError(a, rebuilt) < 1e-8);
    assert.ok(orthogonalityError(result.eigenvectors) < 1e-8);

    // Verify Av = lambda*v for every computed eigenpair.
    for (let i = 0; i < result.eigenvalues.length; i++) {
        const v = result.eigenvectors.data.map(row => row[i]);
        const av = a.multiplyVector(v);
        const lv = scale(v, result.eigenvalues[i]);

        assert.ok(Math.sqrt(dot(subtract(av, lv), subtract(av, lv))) < 1e-8);
    }

    const basis = orthonormalize([
        [1, 0, 0],
        [0, 1, 0]
    ]);

    const vector = [3, 4, 5];
    const projected = project(vector, basis);

    assert.deepEqual(projected, [3, 4, 0]);

    const p = projectionMatrix(basis);
    const pSquared = p.multiply(p);

    assert.ok(frobeniusError(p, pSquared) < 1e-8);
    assert.ok(frobeniusError(p, p.transpose()) < 1e-8);

    assert.throws(
        () => new Matrix([[1, 2], [3]]),
        AlgebraError
    );

    assert.throws(
        () => dot([1, 2], [1]),
        AlgebraError
    );

    assert.throws(
        () => orthonormalize([[1, 2], [2, 4]]),
        AlgebraError
    );

    await assert.rejects(
        () => engine.decompose(new Matrix([[1, 2], [0, 1]])),
        AlgebraError
    );

    console.log('All JavaScript validation tests passed.');
    console.log('Eigenvalues:', result.eigenvalues);
    console.log('Iterations:', result.iterations);
    console.log('Final residual:', result.residual);
    console.log('Reconstruction error:', frobeniusError(a, rebuilt));
    console.log('Projection:', projected);
    console.log('Progress events:', progressEvents.length);

    console.log('\nReconstructed matrix:');
    console.table(rebuilt.data);
}

async function main() {
    console.log('ADVANCED LINEAR ALGEBRA');
    console.log('=======================');

    const engine = new SpectralEngine();

    engine.on('completed', event => {
        console.log('Decomposition completed:', event);
    });

    await runTests();
}

if (require.main === module) {
    main().catch(error => {
        console.error(`[${error.code || error.name}] ${error.message}`);
        process.exitCode = 1;
    });
}

module.exports = {
    AlgebraError,
    Matrix,
    SpectralEngine,
    dot,
    orthonormalize,
    orthogonalityError,
    project,
    projectionMatrix,
    reconstruct
};
