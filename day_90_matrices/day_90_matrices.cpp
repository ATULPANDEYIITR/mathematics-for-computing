/*
MATRICES
Matrix notation, addition, multiplication, and transpose.
*/

#include <iostream>
#include <vector>
#include <stdexcept>
#include <cmath>
#include <iomanip>

using namespace std;

using Matrix = vector<vector<double>>;

void validateMatrix(const Matrix& matrix) {
    if (matrix.empty() || matrix[0].empty()) {
        throw invalid_argument("Matrix cannot be empty.");
    }

    size_t columns = matrix[0].size();

    for (const auto& row : matrix) {
        if (row.size() != columns) {
            throw invalid_argument("Matrix must be rectangular.");
        }
    }
}

pair<size_t, size_t> dimensions(const Matrix& matrix) {
    validateMatrix(matrix);

    return {
        matrix.size(),
        matrix[0].size()
    };
}

void displayMatrix(const Matrix& matrix) {
    validateMatrix(matrix);

    for (const auto& row : matrix) {
        for (double value : row) {
            cout << setw(10) << fixed << setprecision(2)
                 << value;
        }
        cout << '\n';
    }
}

Matrix matrixAddition(const Matrix& A, const Matrix& B) {
    validateMatrix(A);
    validateMatrix(B);

    auto [rowsA, colsA] = dimensions(A);
    auto [rowsB, colsB] = dimensions(B);

    if (rowsA != rowsB || colsA != colsB) {
        throw invalid_argument(
            "Matrix addition requires identical dimensions."
        );
    }

    Matrix result(
        rowsA,
        vector<double>(colsA, 0)
    );

    for (size_t i = 0; i < rowsA; i++) {
        for (size_t j = 0; j < colsA; j++) {
            result[i][j] = A[i][j] + B[i][j];
        }
    }

    return result;
}

Matrix matrixMultiplication(const Matrix& A, const Matrix& B) {
    validateMatrix(A);
    validateMatrix(B);

    auto [rowsA, colsA] = dimensions(A);
    auto [rowsB, colsB] = dimensions(B);

    if (colsA != rowsB) {
        throw invalid_argument(
            "Columns of first matrix must equal rows of second matrix."
        );
    }

    Matrix result(
        rowsA,
        vector<double>(colsB, 0)
    );

    for (size_t i = 0; i < rowsA; i++) {
        for (size_t j = 0; j < colsB; j++) {
            for (size_t k = 0; k < colsA; k++) {
                result[i][j] += A[i][k] * B[k][j];
            }
        }
    }

    return result;
}

Matrix matrixTranspose(const Matrix& matrix) {
    validateMatrix(matrix);

    auto [rows, cols] = dimensions(matrix);

    Matrix result(
        cols,
        vector<double>(rows, 0)
    );

    for (size_t i = 0; i < rows; i++) {
        for (size_t j = 0; j < cols; j++) {
            result[j][i] = matrix[i][j];
        }
    }

    return result;
}

Matrix identityMatrix(size_t size) {
    if (size == 0) {
        throw invalid_argument(
            "Identity matrix size must be positive."
        );
    }

    Matrix result(
        size,
        vector<double>(size, 0)
    );

    for (size_t i = 0; i < size; i++) {
        result[i][i] = 1;
    }

    return result;
}

bool matricesEqual(
    const Matrix& A,
    const Matrix& B,
    double epsilon = 1e-9
) {
    validateMatrix(A);
    validateMatrix(B);

    auto [rowsA, colsA] = dimensions(A);
    auto [rowsB, colsB] = dimensions(B);

    if (rowsA != rowsB || colsA != colsB) {
        return false;
    }

    for (size_t i = 0; i < rowsA; i++) {
        for (size_t j = 0; j < colsA; j++) {
            if (abs(A[i][j] - B[i][j]) >= epsilon) {
                return false;
            }
        }
    }

    return true;
}

int main() {
    try {
        Matrix A = {
            {1, 2, 3},
            {4, 5, 6}
        };

        Matrix B = {
            {7, 8, 9},
            {10, 11, 12}
        };

        Matrix C = {
            {1, 2},
            {3, 4},
            {5, 6}
        };

        cout << "MATRIX A\n";
        displayMatrix(A);

        cout << "\nMATRIX B\n";
        displayMatrix(B);

        cout << "\nMATRIX ADDITION: A + B\n";
        displayMatrix(matrixAddition(A, B));

        cout << "\nMATRIX MULTIPLICATION: A x C\n";
        displayMatrix(matrixMultiplication(A, C));

        cout << "\nMATRIX TRANSPOSE: A^T\n";
        displayMatrix(matrixTranspose(A));

        cout << "\nIDENTITY MATRIX\n";
        displayMatrix(identityMatrix(3));

        cout << "\nMATRIX DIMENSIONS\n";

        auto [rows, cols] = dimensions(A);

        cout << "Rows: " << rows
             << ", Columns: " << cols << '\n';

        cout << "\nMATRIX EQUALITY\n";
        cout << boolalpha << matricesEqual(A, B) << '\n';

    } catch (const exception& error) {
        cerr << "Error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
