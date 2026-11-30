"""
MATRICES
Matrix notation, addition, multiplication, and transpose.

Features:
- Matrix representation
- Matrix validation
- Matrix addition
- Matrix multiplication
- Matrix transpose
- Matrix dimensions
- Identity matrix
- Matrix equality
- Interactive demonstration
"""

from typing import List

Matrix = List[List[float]]


def validate_matrix(matrix: Matrix) -> None:
    if not matrix:
        raise ValueError("Matrix cannot be empty.")

    if not matrix[0]:
        raise ValueError("Matrix rows cannot be empty.")

    columns = len(matrix[0])

    for row in matrix:
        if len(row) != columns:
            raise ValueError("Matrix must be rectangular.")


def dimensions(matrix: Matrix) -> tuple[int, int]:
    validate_matrix(matrix)
    return len(matrix), len(matrix[0])


def display_matrix(matrix: Matrix) -> None:
    validate_matrix(matrix)

    for row in matrix:
        print(" ".join(f"{value:8.2f}" for value in row))


def matrix_addition(a: Matrix, b: Matrix) -> Matrix:
    validate_matrix(a)
    validate_matrix(b)

    if dimensions(a) != dimensions(b):
        raise ValueError(
            "Matrix addition requires identical dimensions."
        )

    return [
        [a[i][j] + b[i][j] for j in range(len(a[0]))]
        for i in range(len(a))
    ]


def matrix_multiplication(a: Matrix, b: Matrix) -> Matrix:
    validate_matrix(a)
    validate_matrix(b)

    rows_a, cols_a = dimensions(a)
    rows_b, cols_b = dimensions(b)

    if cols_a != rows_b:
        raise ValueError(
            "Columns of first matrix must equal rows of second matrix."
        )

    result = [
        [0.0 for _ in range(cols_b)]
        for _ in range(rows_a)
    ]

    for i in range(rows_a):
        for j in range(cols_b):
            for k in range(cols_a):
                result[i][j] += a[i][k] * b[k][j]

    return result


def matrix_transpose(matrix: Matrix) -> Matrix:
    validate_matrix(matrix)

    rows, cols = dimensions(matrix)

    return [
        [matrix[i][j] for i in range(rows)]
        for j in range(cols)
    ]


def identity_matrix(size: int) -> Matrix:
    if size <= 0:
        raise ValueError("Identity matrix size must be positive.")

    return [
        [1.0 if i == j else 0.0 for j in range(size)]
        for i in range(size)
    ]


def matrices_equal(a: Matrix, b: Matrix) -> bool:
    validate_matrix(a)
    validate_matrix(b)

    return dimensions(a) == dimensions(b) and all(
        abs(a[i][j] - b[i][j]) < 1e-9
        for i in range(len(a))
        for j in range(len(a[0]))
    )


def main() -> None:
    A = [
        [1, 2, 3],
        [4, 5, 6]
    ]

    B = [
        [7, 8, 9],
        [10, 11, 12]
    ]

    C = [
        [1, 2],
        [3, 4],
        [5, 6]
    ]

    print("MATRIX A")
    display_matrix(A)

    print("\nMATRIX B")
    display_matrix(B)

    print("\nMATRIX ADDITION: A + B")
    display_matrix(matrix_addition(A, B))

    print("\nMATRIX MULTIPLICATION: A x C")
    display_matrix(matrix_multiplication(A, C))

    print("\nMATRIX TRANSPOSE: A^T")
    display_matrix(matrix_transpose(A))

    print("\nIDENTITY MATRIX")
    display_matrix(identity_matrix(3))

    print("\nMATRIX DIMENSIONS")
    print("A:", dimensions(A))
    print("B:", dimensions(B))

    print("\nMATRIX EQUALITY")
    print(matrices_equal(A, B))


if __name__ == "__main__":
    main()
