'use strict';

/*
 * DETERMINANTS
 * Properties, geometric meaning, and invertibility.
 *
 * Node.js 18+
 *
 * Demonstrates:
 * - Determinant calculation with partial pivoting
 * - Cofactor expansion
 * - Determinant properties
 * - Geometric transformations
 * - Matrix invertibility
 * - Matrix inverse
 * - Cramer's rule
 * - Asynchronous matrix analysis
 * - Event-driven evaluation
 * - Numerical validation
 */

const { EventEmitter } = require('node:events');

const EPSILON = 1e-10;

class MatrixError extends Error {
    constructor(message) {
        super(message);
        this.name = 'MatrixError';
    }
}

class Matrix {
    constructor(values) {
        if (!Array.isArray(values) || values.length === 0) {
            throw new MatrixError('Matrix cannot be empty.');
        }

        if (!values.every(Array.isArray)) {
            throw new MatrixError('Rows must be arrays.');
        }

        const columns = values[0].length;

        if (
            columns === 0 ||
            values.some(row => row.length !== columns)
        ) {
            throw new MatrixError('Matrix must be rectangular.');
        }

        this.data = values.map(row =>
            row.map(value => {
                if (
                    typeof value !== 'number' ||
                    !Number.isFinite(value)
                ) {
                    throw new MatrixError(
                        'Every matrix entry must be a finite number.'
                    );
                }

                return value;
            })
        );

        this.rows = this.data.length;
        this.columns = columns;
    }

    requireSquare() {
        if (this.rows !== this.columns) {
            throw new MatrixError(
                'Determinants require square matrices.'
            );
        }
    }

    determinant() {
        this.requireSquare();

        const n = this.rows;
        const a = this.data.map(row => [...row]);

        let sign = 1;
        let result = 1;

        for (let column = 0; column < n; column++) {
            let pivot = column;

            for (let row = column + 1; row < n; row++) {
                if (
                    Math.abs(a[row][column]) >
                    Math.abs(a[pivot][column])
                ) {
                    pivot = row;
                }
            }

            if (a[pivot][column] === 0) {
                return 0;
            }

            if (pivot !== column) {
                [a[column], a[pivot]] = [
                    a[pivot],
                    a[column]
                ];

                sign *= -1;
            }

            const pivotValue = a[column][column];
            result *= pivotValue;

            for (let row = column + 1; row < n; row++) {
                const factor = a[row][column] / pivotValue;

                a[row][column] = 0;

                for (let j = column + 1; j < n; j++) {
                    a[row][j] -= factor * a[column][j];
                }
            }
        }

        result *= sign;

        if (!Number.isFinite(result)) {
            throw new ArithmeticError(
                'Determinant exceeds floating-point range.'
            );
        }

        return result;
    }

    cofactorDeterminant() {
        this.requireSquare();

        const calculate = matrix => {
            const n = matrix.length;

            if (n === 1) return matrix[0][0];

            if (n === 2) {
                return (
                    matrix[0][0] * matrix[1][1] -
                    matrix[0][1] * matrix[1][0]
                );
            }

            let result = 0;

            for (let column = 0; column < n; column++) {
                const minor = matrix.slice(1).map(row =>
                    row.filter((_, index) => index !== column)
                );

                result += (
                    (column % 2 === 0 ? 1 : -1) *
                    matrix[0][column] *
                    calculate(minor)
                );
            }

            return result;
        };

        return calculate(this.data);
    }

    transpose() {
        return new Matrix(
            Array.from(
                { length: this.columns },
                (_, j) => this.data.map(row => row[j])
            )
        );
    }

    multiply(other) {
        if (!(other instanceof Matrix)) {
            throw new MatrixError('Expected another Matrix.');
        }

        if (this.columns !== other.rows) {
            throw new MatrixError(
                'Matrix dimensions are incompatible.'
            );
        }

        const result = Array.from(
            { length: this.rows },
            (_, i) => Array.from(
                { length: other.columns },
                (_, j) => {
                    let sum = 0;

                    for (let k = 0; k < this.columns; k++) {
                        sum += this.data[i][k] * other.data[k][j];
                    }

                    return sum;
                }
            )
        );

        return new Matrix(result);
    }

    scale(scalar) {
        if (!Number.isFinite(scalar)) {
            throw new MatrixError('Scalar must be finite.');
        }

        return new Matrix(
            this.data.map(row =>
                row.map(value => value * scalar)
            )
        );
    }

    inverse(tolerance = EPSILON) {
        this.requireSquare();

        if (!Number.isFinite(tolerance) || tolerance < 0) {
            throw new MatrixError('Invalid tolerance.');
        }

        const n = this.rows;

        const a = this.data.map((row, i) => [
            ...row,
            ...Array.from(
                { length: n },
                (_, j) => i === j ? 1 : 0
            )
        ]);

        for (let column = 0; column < n; column++) {
            let pivot = column;

            for (let row = column + 1; row < n; row++) {
                if (
                    Math.abs(a[row][column]) >
                    Math.abs(a[pivot][column])
                ) {
                    pivot = row;
                }
            }

            if (Math.abs(a[pivot][column]) <= tolerance) {
                throw new MatrixError(
                    'Matrix is singular or numerically singular.'
                );
            }

            [a[column], a[pivot]] = [
                a[pivot],
                a[column]
            ];

            const divisor = a[column][column];

            a[column] = a[column].map(
                value => value / divisor
            );

            for (let row = 0; row < n; row++) {
                if (row === column) continue;

                const factor = a[row][column];

                for (let j = 0; j < 2 * n; j++) {
                    a[row][j] -= factor * a[column][j];
                }
            }
        }

        return new Matrix(
            a.map(row => row.slice(n))
        );
    }

    classify(tolerance = EPSILON) {
        const value = this.determinant();

        let status;

        if (value === 0) {
            status = 'SINGULAR';
        } else if (Math.abs(value) <= tolerance) {
            status = 'NUMERICALLY_SINGULAR';
        } else {
            status = 'INVERTIBLE';
        }

        return Object.freeze({
            determinant: value,
            status,
            order: this.rows
        });
    }
}

class Geometry {
    static areaScale(matrix) {
        if (matrix.rows !== 2 || matrix.columns !== 2) {
            throw new MatrixError(
                'Area scaling requires a 2x2 matrix.'
            );
        }

        return Math.abs(matrix.determinant());
    }

    static volumeScale(matrix) {
        if (matrix.rows !== 3 || matrix.columns !== 3) {
            throw new MatrixError(
                'Volume scaling requires a 3x3 matrix.'
            );
        }

        return Math.abs(matrix.determinant());
    }

    static orientation(matrix) {
        const value = matrix.determinant();

        if (value > EPSILON) return 'PRESERVED';
        if (value < -EPSILON) return 'REVERSED';

        return 'DEGENERATE';
    }
}

function cramerRule(matrix, constants) {
    matrix.requireSquare();

    if (
        !Array.isArray(constants) ||
        constants.length !== matrix.rows ||
        constants.some(value =>
            typeof value !== 'number' || !Number.isFinite(value)
        )
    ) {
        throw new MatrixError('Invalid constant vector.');
    }

    const determinant = matrix.determinant();

    if (Math.abs(determinant) <= EPSILON) {
        throw new MatrixError(
            'Cramer rule requires an invertible matrix.'
        );
    }

    return constants.map((_, column) => {
        const replaced = matrix.data.map((row, i) =>
            row.map((value, j) =>
                j === column ? constants[i] : value
            )
        );

        return new Matrix(replaced).determinant() / determinant;
    });
}

class DeterminantService extends EventEmitter {
    constructor() {
        super();
        this.results = new Map();
    }

    async analyze(identifier, matrix) {
        if (
            typeof identifier !== 'string' ||
            identifier.trim() === ''
        ) {
            throw new MatrixError('Invalid matrix identifier.');
        }

        if (!(matrix instanceof Matrix)) {
            throw new MatrixError('Invalid matrix object.');
        }

        // Yield control to the event loop for asynchronous consumers.
        await new Promise(resolve => setImmediate(resolve));

        const result = matrix.classify();

        const report = Object.freeze({
            identifier,
            ...result,
            orientation: matrix.rows === 2
                ? Geometry.orientation(matrix)
                : 'NOT_APPLICABLE'
        });

        this.results.set(identifier, report);
        this.emit('analyzed', report);

        return report;
    }

    getReport(identifier) {
        return this.results.get(identifier) ?? null;
    }
}

function verifyProperties() {
    const a = new Matrix([[2, 1], [3, 4]]);
    const b = new Matrix([[1, 2], [0, 3]]);

    const close = (x, y) =>
        Math.abs(x - y) < 1e-8;

    if (!close(a.determinant(), a.transpose().determinant())) {
        throw new Error('Transpose property failed.');
    }

    if (!close(
        a.multiply(b).determinant(),
        a.determinant() * b.determinant()
    )) {
        throw new Error('Product property failed.');
    }

    if (!close(
        a.scale(3).determinant(),
        9 * a.determinant()
    )) {
        throw new Error('Scalar multiplication property failed.');
    }

    if (new Matrix([[1, 2], [2, 4]]).determinant() !== 0) {
        throw new Error('Singularity test failed.');
    }

    if (!close(
        a.determinant(),
        a.cofactorDeterminant()
    )) {
        throw new Error('Cofactor calculation failed.');
    }

    const identity = a.multiply(a.inverse());

    for (let i = 0; i < 2; i++) {
        for (let j = 0; j < 2; j++) {
            const expected = i === j ? 1 : 0;

            if (!close(identity.data[i][j], expected)) {
                throw new Error('Inverse verification failed.');
            }
        }
    }

    console.log('All property tests passed.');
}

async function main() {
    console.log('DETERMINANT ANALYSIS SYSTEM\n');

    const service = new DeterminantService();

    service.on('analyzed', report => {
        console.log(
            `Event: ${report.identifier} -> ${report.status}`
        );
    });

    const matrices = new Map([
        ['Transformation', new Matrix([[2, 1], [1, 3]])],
        ['Singular', new Matrix([[1, 2], [2, 4]])],
        ['ThreeDimensional', new Matrix([
            [2, 1, 3],
            [1, 0, 2],
            [4, 1, 8]
        ])]
    ]);

    for (const [identifier, matrix] of matrices) {
        const report = await service.analyze(identifier, matrix);

        console.log('\nReport:', report);
    }

    const transformation = matrices.get('Transformation');

    console.log(
        '\nArea scaling:',
        Geometry.areaScale(transformation)
    );

    console.log(
        'Orientation:',
        Geometry.orientation(transformation)
    );

    console.log(
        'Cramer solution:',
        cramerRule(
            new Matrix([[2, 1], [1, -1]]),
            [5, 1]
        )
    );

    console.log(
        '\nStored reports:',
        service.results.size
    );

    verifyProperties();

    try {
        new Matrix([[1, 2], [2, 4]]).inverse();
    } catch (error) {
        console.log('\nExpected failure:', error.message);
    }
}

main().catch(error => {
    console.error('Application failure:', error.message);
    process.exitCode = 1;
});
