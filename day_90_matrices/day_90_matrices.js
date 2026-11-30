"use strict";

/*
MATRICES
Matrix notation, addition, multiplication, and transpose.
*/

function validateMatrix(matrix) {
    if (!Array.isArray(matrix) || matrix.length === 0) {
        throw new Error("Matrix cannot be empty.");
    }

    if (!Array.isArray(matrix[0]) || matrix[0].length === 0) {
        throw new Error("Matrix rows cannot be empty.");
    }

    const columns = matrix[0].length;

    for (const row of matrix) {
        if (!Array.isArray(row) || row.length !== columns) {
            throw new Error("Matrix must be rectangular.");
        }

        for (const value of row) {
            if (typeof value !== "number" || !Number.isFinite(value)) {
                throw new Error("Matrix elements must be finite numbers.");
            }
        }
    }
}

function dimensions(matrix) {
    validateMatrix(matrix);
    return [matrix.length, matrix[0].length];
}

function displayMatrix(matrix) {
    validateMatrix(matrix);

    for (const row of matrix) {
        console.log(
            row.map(value => value.toFixed(2)).join("\t")
        );
    }
}

function matrixAddition(A, B) {
    validateMatrix(A);
    validateMatrix(B);

    const [rowsA, colsA] = dimensions(A);
    const [rowsB, colsB] = dimensions(B);

    if (rowsA !== rowsB || colsA !== colsB) {
        throw new Error(
            "Matrix addition requires identical dimensions."
        );
    }

    return A.map((row, i) =>
        row.map((value, j) => value + B[i][j])
    );
}

function matrixMultiplication(A, B) {
    validateMatrix(A);
    validateMatrix(B);

    const [rowsA, colsA] = dimensions(A);
    const [rowsB, colsB] = dimensions(B);

    if (colsA !== rowsB) {
        throw new Error(
            "Columns of first matrix must equal rows of second matrix."
        );
    }

    const result = Array.from(
        { length: rowsA },
        () => Array(colsB).fill(0)
    );

    for (let i = 0; i < rowsA; i++) {
        for (let j = 0; j < colsB; j++) {
            for (let k = 0; k < colsA; k++) {
                result[i][j] += A[i][k] * B[k][j];
            }
        }
    }

    return result;
}

function matrixTranspose(matrix) {
    validateMatrix(matrix);

    const [rows, cols] = dimensions(matrix);

    return Array.from(
        { length: cols },
        (_, j) => Array.from(
            { length: rows },
            (_, i) => matrix[i][j]
        )
    );
}

function identityMatrix(size) {
    if (!Number.isInteger(size) || size <= 0) {
        throw new Error("Identity matrix size must be positive.");
    }

    return Array.from(
        { length: size },
        (_, i) => Array.from(
            { length: size },
            (_, j) => i === j ? 1 : 0
        )
    );
}

function matricesEqual(A, B, epsilon = 1e-9) {
    validateMatrix(A);
    validateMatrix(B);

    const [rowsA, colsA] = dimensions(A);
    const [rowsB, colsB] = dimensions(B);

    if (rowsA !== rowsB || colsA !== colsB) {
        return false;
    }

    return A.every((row, i) =>
        row.every((value, j) =>
            Math.abs(value - B[i][j]) < epsilon
        )
    );
}

function main() {
    const A = [
        [1, 2, 3],
        [4, 5, 6]
    ];

    const B = [
        [7, 8, 9],
        [10, 11, 12]
    ];

    const C = [
        [1, 2],
        [3, 4],
        [5, 6]
    ];

    console.log("MATRIX A");
    displayMatrix(A);

    console.log("\nMATRIX B");
    displayMatrix(B);

    console.log("\nMATRIX ADDITION: A + B");
    displayMatrix(matrixAddition(A, B));

    console.log("\nMATRIX MULTIPLICATION: A x C");
    displayMatrix(matrixMultiplication(A, C));

    console.log("\nMATRIX TRANSPOSE: A^T");
    displayMatrix(matrixTranspose(A));

    console.log("\nIDENTITY MATRIX");
    displayMatrix(identityMatrix(3));

    console.log("\nMATRIX DIMENSIONS");
    console.log("A:", dimensions(A));
    console.log("B:", dimensions(B));

    console.log("\nMATRIX EQUALITY");
    console.log(matricesEqual(A, B));
}

main();
