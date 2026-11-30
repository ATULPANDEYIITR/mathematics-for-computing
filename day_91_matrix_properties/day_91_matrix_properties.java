import java.util.ArrayList;
import java.util.Collections;
import java.util.EnumSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;

public class MatrixProperties {

    private static final double EPSILON = 1e-10;

    enum Property {
        IDENTITY,
        INVERTIBLE,
        DIAGONAL,
        SYMMETRIC,
        UPPER_TRIANGULAR,
        LOWER_TRIANGULAR,
        SPARSE
    }

    enum MatrixCategory {
        DENSE,
        SPARSE
    }

    static class MatrixException extends RuntimeException {
        public MatrixException(String message) {
            super(message);
        }
    }

    record MatrixReport(
        int rows,
        int columns,
        int rank,
        Double determinant,
        Double trace,
        int nonzeroCount,
        double sparsity,
        Set<Property> properties
    ) {
        MatrixReport {
            properties = Collections.unmodifiableSet(
                EnumSet.copyOf(properties)
            );
        }
    }

    static final class Matrix {
        private final double[][] data;
        private final int rows;
        private final int columns;

        Matrix(double[][] values) {
            Objects.requireNonNull(values, "Matrix cannot be null.");

            if (values.length == 0 || values[0].length == 0) {
                throw new MatrixException("Matrix cannot be empty.");
            }

            rows = values.length;
            columns = values[0].length;
            data = new double[rows][columns];

            for (int i = 0; i < rows; i++) {
                if (values[i] == null || values[i].length != columns) {
                    throw new MatrixException("Matrix must be rectangular.");
                }

                for (int j = 0; j < columns; j++) {
                    if (!Double.isFinite(values[i][j])) {
                        throw new MatrixException(
                            "Matrix values must be finite."
                        );
                    }

                    data[i][j] = values[i][j];
                }
            }
        }

        static Matrix zeros(int rows, int columns) {
            if (rows <= 0 || columns <= 0) {
                throw new MatrixException(
                    "Dimensions must be positive."
                );
            }

            return new Matrix(new double[rows][columns]);
        }

        static Matrix identity(int size) {
            Matrix result = zeros(size, size);

            for (int i = 0; i < size; i++) {
                result.data[i][i] = 1.0;
            }

            return result;
        }

        static Matrix diagonal(double... values) {
            if (values == null || values.length == 0) {
                throw new MatrixException(
                    "Diagonal values cannot be empty."
                );
            }

            Matrix result = zeros(values.length, values.length);

            for (int i = 0; i < values.length; i++) {
                if (!Double.isFinite(values[i])) {
                    throw new MatrixException(
                        "Diagonal values must be finite."
                    );
                }

                result.data[i][i] = values[i];
            }

            return result;
        }

        int rows() {
            return rows;
        }

        int columns() {
            return columns;
        }

        double get(int row, int column) {
            if (
                row < 0 || column < 0 ||
                row >= rows || column >= columns
            ) {
                throw new MatrixException("Index out of bounds.");
            }

            return data[row][column];
        }

        private void requireSquare() {
            if (rows != columns) {
                throw new MatrixException(
                    "Operation requires a square matrix."
                );
            }
        }

        Matrix add(Matrix other) {
            requireSameShape(other);

            double[][] result = new double[rows][columns];

            for (int i = 0; i < rows; i++) {
                for (int j = 0; j < columns; j++) {
                    result[i][j] = data[i][j] + other.data[i][j];
                }
            }

            return new Matrix(result);
        }

        private void requireSameShape(Matrix other) {
            Objects.requireNonNull(other);

            if (rows != other.rows || columns != other.columns) {
                throw new MatrixException(
                    "Matrix dimensions must match."
                );
            }
        }

        Matrix multiply(Matrix other) {
            Objects.requireNonNull(other);

            if (columns != other.rows) {
                throw new MatrixException(
                    "Incompatible multiplication dimensions."
                );
            }

            double[][] result = new double[rows][other.columns];

            for (int i = 0; i < rows; i++) {
                for (int k = 0; k < columns; k++) {
                    double value = data[i][k];

                    if (Math.abs(value) <= EPSILON) {
                        continue;
                    }

                    for (int j = 0; j < other.columns; j++) {
                        result[i][j] += value * other.data[k][j];
                    }
                }
            }

            return new Matrix(result);
        }

        Matrix transpose() {
            double[][] result = new double[columns][rows];

            for (int i = 0; i < rows; i++) {
                for (int j = 0; j < columns; j++) {
                    result[j][i] = data[i][j];
                }
            }

            return new Matrix(result);
        }

        boolean isIdentity() {
            if (rows != columns) return false;

            for (int i = 0; i < rows; i++) {
                for (int j = 0; j < columns; j++) {
                    double expected = i == j ? 1.0 : 0.0;

                    if (Math.abs(data[i][j] - expected) > EPSILON) {
                        return false;
                    }
                }
            }

            return true;
        }

        boolean isDiagonal() {
            if (rows != columns) return false;

            for (int i = 0; i < rows; i++) {
                for (int j = 0; j < columns; j++) {
                    if (i != j && Math.abs(data[i][j]) > EPSILON) {
                        return false;
                    }
                }
            }

            return true;
        }

        boolean isSymmetric() {
            if (rows != columns) return false;

            for (int i = 0; i < rows; i++) {
                for (int j = i + 1; j < columns; j++) {
                    if (
                        Math.abs(data[i][j] - data[j][i]) > EPSILON
                    ) {
                        return false;
                    }
                }
            }

            return true;
        }

        boolean isUpperTriangular() {
            if (rows != columns) return false;

            for (int i = 0; i < rows; i++) {
                for (int j = 0; j < i; j++) {
                    if (Math.abs(data[i][j]) > EPSILON) return false;
                }
            }

            return true;
        }

        boolean isLowerTriangular() {
            if (rows != columns) return false;

            for (int i = 0; i < rows; i++) {
                for (int j = i + 1; j < columns; j++) {
                    if (Math.abs(data[i][j]) > EPSILON) return false;
                }
            }

            return true;
        }

        int nonzeroCount() {
            int count = 0;

            for (double[] row : data) {
                for (double value : row) {
                    if (Math.abs(value) > EPSILON) count++;
                }
            }

            return count;
        }

        double sparsity() {
            return 1.0 - (double) nonzeroCount() / (rows * columns);
        }

        double determinant() {
            requireSquare();

            double[][] work = copyData();
            double result = 1.0;

            for (int column = 0; column < rows; column++) {
                int pivot = column;

                for (int row = column + 1; row < rows; row++) {
                    if (
                        Math.abs(work[row][column]) >
                        Math.abs(work[pivot][column])
                    ) {
                        pivot = row;
                    }
                }

                if (Math.abs(work[pivot][column]) <= EPSILON) {
                    return 0.0;
                }

                if (pivot != column) {
                    double[] temporary = work[pivot];
                    work[pivot] = work[column];
                    work[column] = temporary;
                    result *= -1.0;
                }

                double pivotValue = work[column][column];
                result *= pivotValue;

                for (int row = column + 1; row < rows; row++) {
                    double factor = work[row][column] / pivotValue;

                    for (int j = column + 1; j < columns; j++) {
                        work[row][j] -= factor * work[column][j];
                    }
                }
            }

            return result;
        }

        double trace() {
            requireSquare();

            double result = 0;

            for (int i = 0; i < rows; i++) {
                result += data[i][i];
            }

            return result;
        }

        Matrix inverse() {
            requireSquare();

            int n = rows;
            double[][] left = copyData();
            double[][] right = identity(n).copyData();

            for (int column = 0; column < n; column++) {
                int pivot = column;

                for (int row = column + 1; row < n; row++) {
                    if (
                        Math.abs(left[row][column]) >
                        Math.abs(left[pivot][column])
                    ) {
                        pivot = row;
                    }
                }

                if (Math.abs(left[pivot][column]) <= EPSILON) {
                    throw new MatrixException(
                        "Singular matrix has no inverse."
                    );
                }

                double[] temporary = left[pivot];
                left[pivot] = left[column];
                left[column] = temporary;

                temporary = right[pivot];
                right[pivot] = right[column];
                right[column] = temporary;

                double divisor = left[column][column];

                for (int j = 0; j < n; j++) {
                    left[column][j] /= divisor;
                    right[column][j] /= divisor;
                }

                for (int row = 0; row < n; row++) {
                    if (row == column) continue;

                    double factor = left[row][column];

                    for (int j = 0; j < n; j++) {
                        left[row][j] -= factor * left[column][j];
                        right[row][j] -= factor * right[column][j];
                    }
                }
            }

            return new Matrix(right);
        }

        int rank() {
            double[][] work = copyData();
            int pivotRow = 0;

            for (int column = 0; column < columns; column++) {
                if (pivotRow >= rows) break;

                int pivot = pivotRow;

                for (int row = pivotRow + 1; row < rows; row++) {
                    if (
                        Math.abs(work[row][column]) >
                        Math.abs(work[pivot][column])
                    ) {
                        pivot = row;
                    }
                }

                if (Math.abs(work[pivot][column]) <= EPSILON) {
                    continue;
                }

                double[] temporary = work[pivot];
                work[pivot] = work[pivotRow];
                work[pivotRow] = temporary;

                double divisor = work[pivotRow][column];

                for (int row = pivotRow + 1; row < rows; row++) {
                    double factor = work[row][column] / divisor;

                    for (int j = column; j < columns; j++) {
                        work[row][j] -= factor * work[pivotRow][j];
                    }
                }

                pivotRow++;
            }

            return pivotRow;
        }

        private double[][] copyData() {
            double[][] copy = new double[rows][columns];

            for (int i = 0; i < rows; i++) {
                copy[i] = data[i].clone();
            }

            return copy;
        }

        Set<Property> properties() {
            EnumSet<Property> result = EnumSet.noneOf(Property.class);

            if (isIdentity()) result.add(Property.IDENTITY);
            if (isDiagonal()) result.add(Property.DIAGONAL);
            if (isSymmetric()) result.add(Property.SYMMETRIC);

            if (isUpperTriangular()) {
                result.add(Property.UPPER_TRIANGULAR);
            }

            if (isLowerTriangular()) {
                result.add(Property.LOWER_TRIANGULAR);
            }

            if (sparsity() >= 0.5) result.add(Property.SPARSE);

            if (rows == columns && Math.abs(determinant()) > EPSILON) {
                result.add(Property.INVERTIBLE);
            }

            return Collections.unmodifiableSet(result);
        }

        MatrixReport analyze() {
            Double determinant = rows == columns ? determinant() : null;
            Double trace = rows == columns ? trace() : null;

            return new MatrixReport(
                rows,
                columns,
                rank(),
                determinant,
                trace,
                nonzeroCount(),
                sparsity(),
                properties()
            );
        }

        @Override
        public String toString() {
            StringBuilder output = new StringBuilder();

            for (double[] row : data) {
                output.append("[ ");

                for (double value : row) {
                    output.append(String.format("%9.3f ", value));
                }

                output.append("]\n");
            }

            return output.toString();
        }
    }

    // Sparse storage uses a composite key instead of allocating a dense array.
    static final class SparseMatrix {
        private final int rows;
        private final int columns;
        private final Map<Long, Double> entries = new LinkedHashMap<>();

        SparseMatrix(int rows, int columns) {
            if (rows <= 0 || columns <= 0) {
                throw new MatrixException(
                    "Sparse dimensions must be positive."
                );
            }

            this.rows = rows;
            this.columns = columns;
        }

        private long key(int row, int column) {
            if (
                row < 0 || column < 0 ||
                row >= rows || column >= columns
            ) {
                throw new MatrixException("Sparse index out of bounds.");
            }

            return (long) row * columns + column;
        }

        void set(int row, int column, double value) {
            if (!Double.isFinite(value)) {
                throw new MatrixException("Sparse value must be finite.");
            }

            long key = key(row, column);

            if (Math.abs(value) <= EPSILON) {
                entries.remove(key);
            } else {
                entries.put(key, value);
            }
        }

        double get(int row, int column) {
            return entries.getOrDefault(key(row, column), 0.0);
        }

        double[] multiplyVector(double[] vector) {
            if (vector.length != columns) {
                throw new MatrixException("Vector dimension mismatch.");
            }

            for (double value : vector) {
                if (!Double.isFinite(value)) {
                    throw new MatrixException(
                        "Vector values must be finite."
                    );
                }
            }

            double[] result = new double[rows];

            entries.forEach((key, value) -> {
                int row = (int) (key / columns);
                int column = (int) (key % columns);
                result[row] += value * vector[column];
            });

            return result;
        }

        int storedElements() {
            return entries.size();
        }

        double sparsity() {
            return 1.0 - (double) entries.size() / ((double) rows * columns);
        }
    }

    interface AnalysisListener {
        void onAnalysisCompleted(MatrixReport report);
    }

    static final class MatrixAnalysisService {
        private final List<AnalysisListener> listeners = new ArrayList<>();
        private final Map<String, MatrixReport> reports = new LinkedHashMap<>();

        void addListener(AnalysisListener listener) {
            listeners.add(Objects.requireNonNull(listener));
        }

        MatrixReport analyze(String name, Matrix matrix) {
            if (name == null || name.isBlank()) {
                throw new MatrixException("Analysis name is required.");
            }

            Objects.requireNonNull(matrix);

            MatrixReport report = matrix.analyze();

            reports.put(name, report);

            for (AnalysisListener listener : listeners) {
                listener.onAnalysisCompleted(report);
            }

            return report;
        }

        Map<String, MatrixReport> getReports() {
            return Collections.unmodifiableMap(reports);
        }
    }

    public static void main(String[] args) {
        try {
            MatrixAnalysisService service = new MatrixAnalysisService();

            service.addListener(report ->
                System.out.println(
                    "Analysis completed: " + report.rows() +
                    " x " + report.columns()
                )
            );

            Map<String, Matrix> examples = new LinkedHashMap<>();

            examples.put("Identity", Matrix.identity(3));
            examples.put("Diagonal", Matrix.diagonal(2, 4, 8));

            examples.put("Symmetric", new Matrix(new double[][] {
                {4, 2, 1},
                {2, 5, 3},
                {1, 3, 6}
            }));

            examples.put("Upper triangular", new Matrix(new double[][] {
                {2, 3, 4},
                {0, 5, 6},
                {0, 0, 7}
            }));

            examples.put("Sparse", new Matrix(new double[][] {
                {1, 0, 0},
                {0, 0, 2},
                {0, 0, 0}
            }));

            System.out.println("MATRIX PROPERTY REPORTS");

            examples.forEach((name, matrix) -> {
                MatrixReport report = service.analyze(name, matrix);

                System.out.println("\n" + name);
                System.out.println(matrix);
                System.out.println(report);
            });

            Matrix original = new Matrix(new double[][] {
                {4, 7},
                {2, 6}
            });

            Matrix inverse = original.inverse();

            System.out.println("\nINVERSE");
            System.out.println(inverse);

            Matrix verification = original.multiply(inverse);

            if (!verification.isIdentity()) {
                throw new MatrixException(
                    "Inverse verification failed."
                );
            }

            System.out.println("Inverse verification passed.");

            System.out.println("\nSPARSE STORAGE");

            SparseMatrix sparse = new SparseMatrix(1000, 1000);
            sparse.set(0, 0, 5);
            sparse.set(500, 700, 9);
            sparse.set(999, 999, 3);

            double[] input = new double[1000];

            for (int i = 0; i < input.length; i++) {
                input[i] = 1.0;
            }

            double[] output = sparse.multiplyVector(input);

            System.out.println("Stored entries: " + sparse.storedElements());
            System.out.println("Sparsity: " + sparse.sparsity());
            System.out.println("Output at row 500: " + output[500]);

            System.out.println("\nEDGE CASES");

            try {
                new Matrix(new double[][] {
                    {1, 2},
                    {2, 4}
                }).inverse();
            } catch (MatrixException exception) {
                System.out.println(
                    "Singular matrix rejected: " + exception.getMessage()
                );
            }

            try {
                new Matrix(new double[][] {
                    {1, 2, 3},
                    {4, 5, 6}
                }).determinant();
            } catch (MatrixException exception) {
                System.out.println(
                    "Nonsquare matrix rejected: " + exception.getMessage()
                );
            }

            System.out.println("\nAll assertions completed successfully.");

        } catch (RuntimeException exception) {
            System.err.println("Application error: " + exception.getMessage());
            System.exit(1);
        }
    }
}
