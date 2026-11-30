/*
MATRICES
Matrix notation, addition, multiplication, and transpose.
*/

import java.util.Arrays;

public class Matrices {

    public static void validateMatrix(double[][] matrix) {
        if (matrix == null || matrix.length == 0 ||
                matrix[0] == null || matrix[0].length == 0) {
            throw new IllegalArgumentException(
                    "Matrix cannot be empty."
            );
        }

        int columns = matrix[0].length;

        for (double[] row : matrix) {
            if (row == null || row.length != columns) {
                throw new IllegalArgumentException(
                        "Matrix must be rectangular."
                );
            }

            for (double value : row) {
                if (!Double.isFinite(value)) {
                    throw new IllegalArgumentException(
                            "Matrix elements must be finite."
                    );
                }
            }
        }
    }

    public static int[] dimensions(double[][] matrix) {
        validateMatrix(matrix);

        return new int[]{
                matrix.length,
                matrix[0].length
        };
    }

    public static void displayMatrix(double[][] matrix) {
        validateMatrix(matrix);

        for (double[] row : matrix) {
            for (double value : row) {
                System.out.printf("%10.2f", value);
            }
            System.out.println();
        }
    }

    public static double[][] matrixAddition(
            double[][] A,
            double[][] B
    ) {
        validateMatrix(A);
        validateMatrix(B);

        int[] a = dimensions(A);
        int[] b = dimensions(B);

        if (!Arrays.equals(a, b)) {
            throw new IllegalArgumentException(
                    "Matrix addition requires identical dimensions."
            );
        }

        double[][] result = new double[a[0]][a[1]];

        for (int i = 0; i < a[0]; i++) {
            for (int j = 0; j < a[1]; j++) {
                result[i][j] = A[i][j] + B[i][j];
            }
        }

        return result;
    }

    public static double[][] matrixMultiplication(
            double[][] A,
            double[][] B
    ) {
        validateMatrix(A);
        validateMatrix(B);

        int[] a = dimensions(A);
        int[] b = dimensions(B);

        if (a[1] != b[0]) {
            throw new IllegalArgumentException(
                    "Columns of first matrix must equal rows of second."
            );
        }

        double[][] result = new double[a[0]][b[1]];

        for (int i = 0; i < a[0]; i++) {
            for (int j = 0; j < b[1]; j++) {
                for (int k = 0; k < a[1]; k++) {
                    result[i][j] += A[i][k] * B[k][j];
                }
            }
        }

        return result;
    }

    public static double[][] matrixTranspose(double[][] matrix) {
        validateMatrix(matrix);

        int[] size = dimensions(matrix);

        double[][] result = new double[size[1]][size[0]];

        for (int i = 0; i < size[0]; i++) {
            for (int j = 0; j < size[1]; j++) {
                result[j][i] = matrix[i][j];
            }
        }

        return result;
    }

    public static double[][] identityMatrix(int size) {
        if (size <= 0) {
            throw new IllegalArgumentException(
                    "Identity matrix size must be positive."
            );
        }

        double[][] result = new double[size][size];

        for (int i = 0; i < size; i++) {
            result[i][i] = 1.0;
        }

        return result;
    }

    public static boolean matricesEqual(
            double[][] A,
            double[][] B,
            double epsilon
    ) {
        validateMatrix(A);
        validateMatrix(B);

        int[] a = dimensions(A);
        int[] b = dimensions(B);

        if (!Arrays.equals(a, b)) {
            return false;
        }

        for (int i = 0; i < a[0]; i++) {
            for (int j = 0; j < a[1]; j++) {
                if (Math.abs(A[i][j] - B[i][j]) >= epsilon) {
                    return false;
                }
            }
        }

        return true;
    }

    public static void main(String[] args) {

        double[][] A = {
                {1, 2, 3},
                {4, 5, 6}
        };

        double[][] B = {
                {7, 8, 9},
                {10, 11, 12}
        };

        double[][] C = {
                {1, 2},
                {3, 4},
                {5, 6}
        };

        System.out.println("MATRIX A");
        displayMatrix(A);

        System.out.println("\nMATRIX B");
        displayMatrix(B);

        System.out.println("\nMATRIX ADDITION: A + B");
        displayMatrix(matrixAddition(A, B));

        System.out.println("\nMATRIX MULTIPLICATION: A x C");
        displayMatrix(matrixMultiplication(A, C));

        System.out.println("\nMATRIX TRANSPOSE: A^T");
        displayMatrix(matrixTranspose(A));

        System.out.println("\nIDENTITY MATRIX");
        displayMatrix(identityMatrix(3));

        System.out.println("\nMATRIX DIMENSIONS");
        System.out.println(Arrays.toString(dimensions(A)));

        System.out.println("\nMATRIX EQUALITY");
        System.out.println(matricesEqual(A, B, 1e-9));
    }
}
