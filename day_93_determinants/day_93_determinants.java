import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.LinkedHashMap;

/*
 * DETERMINANTS: ENTERPRISE MATRIX ANALYSIS
 *
 * Java 17
 *
 * Features:
 * - Immutable matrix domain model
 * - Determinant calculation
 * - Gaussian elimination
 * - Cofactor expansion
 * - Matrix properties
 * - Geometric interpretation
 * - Invertibility assessment
 * - Inverse calculation
 * - Cramer's rule
 * - Domain-specific exceptions
 * - Service-based analysis
 * - Automated verification
 */

public class DeterminantAnalysis {

    private static final double EPSILON = 1e-10;

    enum MatrixStatus {
        INVERTIBLE,
        SINGULAR,
        NUMERICALLY_SINGULAR
    }

    record AnalysisResult(
        String identifier,
        int order,
        double determinant,
        MatrixStatus status,
        String interpretation
    ) {}

    static class MatrixException extends RuntimeException {
        MatrixException(String message) {
            super(message);
        }
    }

    static final class Matrix {

        private final double[][] values;
        private final int rows;
        private final int columns;

        Matrix(double[][] input) {
            if (input == null || input.length == 0) {
                throw new MatrixException("Matrix cannot be empty.");
            }

            if (input[0] == null || input[0].length == 0) {
                throw new MatrixException("Matrix cannot have empty rows.");
            }

            rows = input.length;
            columns = input[0].length;

            values = new double[rows][columns];

            for (int i = 0; i < rows; i++) {
                if (
                    input[i] == null ||
                    input[i].length != columns
                ) {
                    throw new MatrixException(
                        "Matrix must be rectangular."
                    );
                }

                for (int j = 0; j < columns; j++) {
                    double value = input[i][j];

                    if (!Double.isFinite(value)) {
                        throw new MatrixException(
                            "Matrix entries must be finite."
                        );
                    }

                    values[i][j] = value;
                }
            }
        }

        int rows() {
            return rows;
        }

        int columns() {
            return columns;
        }

        void requireSquare() {
            if (rows != columns) {
                throw new MatrixException(
                    "Determinants require square matrices."
                );
            }
        }

        double[][] copyValues() {
            double[][] copy = new double[rows][columns];

            for (int i = 0; i < rows; i++) {
                System.arraycopy(
                    values[i], 0, copy[i], 0, columns
                );
            }

            return copy;
        }

        void display() {
            for (double[] row : values) {
                for (double value : row) {
                    System.out.printf("%12.4f", value);
                }

                System.out.println();
            }
        }

        double determinant() {
            requireSquare();

            double[][] a = copyValues();
            double result = 1.0;
            int sign = 1;

            for (int column = 0; column < rows; column++) {

                int pivot = column;

                for (int row = column + 1; row < rows; row++) {
                    if (
                        Math.abs(a[row][column]) >
                        Math.abs(a[pivot][column])
                    ) {
                        pivot = row;
                    }
                }

                if (a[pivot][column] == 0.0) {
                    return 0.0;
                }

                if (pivot != column) {
                    double[] temporary = a[column];
                    a[column] = a[pivot];
                    a[pivot] = temporary;

                    sign *= -1;
                }

                double pivotValue = a[column][column];
                result *= pivotValue;

                for (int row = column + 1; row < rows; row++) {
                    double factor = a[row][column] / pivotValue;

                    a[row][column] = 0.0;

                    for (int j = column + 1; j < columns; j++) {
                        a[row][j] -= factor * a[column][j];
                    }
                }
            }

            result *= sign;

            if (!Double.isFinite(result)) {
                throw new MatrixException(
                    "Determinant exceeds floating-point range."
                );
            }

            return result;
        }

        double cofactorDeterminant() {
            requireSquare();
            return cofactor(copyValues());
        }

        private static double cofactor(double[][] a) {
            int n = a.length;

            if (n == 1) {
                return a[0][0];
            }

            if (n == 2) {
                return a[0][0] * a[1][1]
                    - a[0][1] * a[1][0];
            }

            double result = 0.0;

            for (int column = 0; column < n; column++) {
                double[][] minor = new double[n - 1][n - 1];

                for (int i = 1; i < n; i++) {
                    int targetColumn = 0;

                    for (int j = 0; j < n; j++) {
                        if (j == column) {
                            continue;
                        }

                        minor[i - 1][targetColumn++] = a[i][j];
                    }
                }

                double sign = column % 2 == 0 ? 1.0 : -1.0;

                result += sign
                    * a[0][column]
                    * cofactor(minor);
            }

            return result;
        }

        Matrix transpose() {
            double[][] result = new double[columns][rows];

            for (int i = 0; i < rows; i++) {
                for (int j = 0; j < columns; j++) {
                    result[j][i] = values[i][j];
                }
            }

            return new Matrix(result);
        }

        Matrix multiply(Matrix other) {
            if (columns != other.rows) {
                throw new MatrixException(
                    "Incompatible matrix dimensions."
                );
            }

            double[][] result = new double[rows][other.columns];

            for (int i = 0; i < rows; i++) {
                for (int k = 0; k < columns; k++) {
                    for (int j = 0; j < other.columns; j++) {
                        result[i][j] +=
                            values[i][k] * other.values[k][j];
                    }
                }
            }

            return new Matrix(result);
        }

        Matrix scale(double scalar) {
            if (!Double.isFinite(scalar)) {
                throw new MatrixException("Scalar must be finite.");
            }

            double[][] result = copyValues();

            for (int i = 0; i < rows; i++) {
                for (int j = 0; j < columns; j++) {
                    result[i][j] *= scalar;
                }
            }

            return new Matrix(result);
        }

        Matrix inverse() {
            requireSquare();

            double[][] a = new double[rows][2 * rows];

            for (int i = 0; i < rows; i++) {
                System.arraycopy(values[i], 0, a[i], 0, rows);
                a[i][rows + i] = 1.0;
            }

            for (int column = 0; column < rows; column++) {
                int pivot = column;

                for (int row = column + 1; row < rows; row++) {
                    if (
                        Math.abs(a[row][column]) >
                        Math.abs(a[pivot][column])
                    ) {
                        pivot = row;
                    }
                }

                if (Math.abs(a[pivot][column]) <= EPSILON) {
                    throw new MatrixException(
                        "Matrix is singular or numerically singular."
                    );
                }

                double[] temporary = a[column];
                a[column] = a[pivot];
                a[pivot] = temporary;

                double divisor = a[column][column];

                for (int j = 0; j < 2 * rows; j++) {
                    a[column][j] /= divisor;
                }

                for (int row = 0; row < rows; row++) {
                    if (row == column) {
                        continue;
                    }

                    double factor = a[row][column];

                    for (int j = 0; j < 2 * rows; j++) {
                        a[row][j] -= factor * a[column][j];
                    }
                }
            }

            double[][] inverse = new double[rows][rows];

            for (int i = 0; i < rows; i++) {
                System.arraycopy(
                    a[i], rows, inverse[i], 0, rows
                );
            }

            return new Matrix(inverse);
        }

        MatrixStatus classify() {
            double determinant = determinant();

            if (determinant == 0.0) {
                return MatrixStatus.SINGULAR;
            }

            if (Math.abs(determinant) <= EPSILON) {
                return MatrixStatus.NUMERICALLY_SINGULAR;
            }

            return MatrixStatus.INVERTIBLE;
        }
    }

    static final class Geometry {

        static double areaScale(Matrix matrix) {
            if (matrix.rows() != 2 || matrix.columns() != 2) {
                throw new MatrixException(
                    "Area scaling requires a 2x2 matrix."
                );
            }

            return Math.abs(matrix.determinant());
        }

        static double volumeScale(Matrix matrix) {
            if (matrix.rows() != 3 || matrix.columns() != 3) {
                throw new MatrixException(
                    "Volume scaling requires a 3x3 matrix."
                );
            }

            return Math.abs(matrix.determinant());
        }

        static String orientation(Matrix matrix) {
            double determinant = matrix.determinant();

            if (determinant > EPSILON) {
                return "Orientation preserved";
            }

            if (determinant < -EPSILON) {
                return "Orientation reversed";
            }

            return "Degenerate transformation";
        }
    }

    interface AnalysisPolicy {
        AnalysisResult evaluate(String identifier, Matrix matrix);
    }

    static final class StandardAnalysisPolicy
            implements AnalysisPolicy {

        @Override
        public AnalysisResult evaluate(
            String identifier,
            Matrix matrix
        ) {
            double determinant = matrix.determinant();
            MatrixStatus status = matrix.classify();

            String interpretation;

            if (matrix.rows() == 2) {
                interpretation = Geometry.orientation(matrix);
            } else {
                interpretation = status.name();
            }

            return new AnalysisResult(
                identifier,
                matrix.rows(),
                determinant,
                status,
                interpretation
            );
        }
    }

    static final class MatrixAnalysisService {

        private final AnalysisPolicy policy;

        private final Map<String, AnalysisResult> reports =
            new LinkedHashMap<>();

        MatrixAnalysisService(AnalysisPolicy policy) {
            this.policy = policy;
        }

        AnalysisResult analyze(String identifier, Matrix matrix) {
            if (identifier == null || identifier.isBlank()) {
                throw new MatrixException(
                    "Matrix identifier cannot be empty."
                );
            }

            if (matrix == null) {
                throw new MatrixException("Matrix cannot be null.");
            }

            AnalysisResult result = policy.evaluate(
                identifier,
                matrix
            );

            reports.put(identifier, result);

            return result;
        }

        List<AnalysisResult> reports() {
            return List.copyOf(reports.values());
        }
    }

    static double[] cramerRule(
        Matrix matrix,
        double[] constants
    ) {
        matrix.requireSquare();

        if (
            constants == null ||
            constants.length != matrix.rows()
        ) {
            throw new MatrixException(
                "Invalid constant vector."
            );
        }

        for (double value : constants) {
            if (!Double.isFinite(value)) {
                throw new MatrixException(
                    "Constants must be finite."
                );
            }
        }

        double determinant = matrix.determinant();

        if (Math.abs(determinant) <= EPSILON) {
            throw new MatrixException(
                "Cramer's rule requires an invertible matrix."
            );
        }

        double[][] original = matrix.copyValues();

        double[] solution = new double[matrix.rows()];

        for (int column = 0; column < matrix.rows(); column++) {
            double[][] replaced = matrix.copyValues();

            for (int row = 0; row < matrix.rows(); row++) {
                replaced[row][column] = constants[row];
            }

            solution[column] =
                new Matrix(replaced).determinant() / determinant;
        }

        return solution;
    }

    static void verifyProperties() {
        Matrix a = new Matrix(new double[][] {
            {2, 1},
            {3, 4}
        });

        Matrix b = new Matrix(new double[][] {
            {1, 2},
            {0, 3}
        });

        assertClose(
            a.determinant(),
            a.transpose().determinant(),
            "Transpose property"
        );

        assertClose(
            a.multiply(b).determinant(),
            a.determinant() * b.determinant(),
            "Product property"
        );

        assertClose(
            a.scale(3).determinant(),
            9 * a.determinant(),
            "Scalar multiplication property"
        );

        assertClose(
            a.determinant(),
            a.cofactorDeterminant(),
            "Cofactor property"
        );

        Matrix identity = a.multiply(a.inverse());

        for (int i = 0; i < 2; i++) {
            for (int j = 0; j < 2; j++) {
                assertClose(
                    identity.values[i][j],
                    i == j ? 1.0 : 0.0,
                    "Inverse verification"
                );
            }
        }

        Matrix singular = new Matrix(new double[][] {
            {1, 2},
            {2, 4}
        });

        if (singular.determinant() != 0.0) {
            throw new AssertionError("Singularity test failed.");
        }

        System.out.println("All property tests passed.");
    }

    static void assertClose(
        double actual,
        double expected,
        String description
    ) {
        if (
            Math.abs(actual - expected) >
            1e-8 * Math.max(1.0, Math.abs(expected))
        ) {
            throw new AssertionError(description + " failed.");
        }
    }

    public static void main(String[] args) {

        try {
            System.out.println(
                "ENTERPRISE DETERMINANT ANALYSIS\n"
            );

            MatrixAnalysisService service =
                new MatrixAnalysisService(
                    new StandardAnalysisPolicy()
                );

            Matrix transformation = new Matrix(new double[][] {
                {2, 1},
                {1, 3}
            });

            Matrix singular = new Matrix(new double[][] {
                {1, 2},
                {2, 4}
            });

            Matrix spatial = new Matrix(new double[][] {
                {2, 1, 3},
                {1, 0, 2},
                {4, 1, 8}
            });

            List<Matrix> matrices = new ArrayList<>(
                List.of(transformation, singular, spatial)
            );

            String[] identifiers = {
                "TRANSFORMATION_2D",
                "SINGULAR_2D",
                "SPATIAL_3D"
            };

            for (int i = 0; i < matrices.size(); i++) {
                Matrix matrix = matrices.get(i);

                AnalysisResult result = service.analyze(
                    identifiers[i],
                    matrix
                );

                System.out.println(result);
            }

            System.out.println("\nGEOMETRIC ANALYSIS");

            System.out.println(
                "Area scaling: " +
                Geometry.areaScale(transformation)
            );

            System.out.println(
                "Orientation: " +
                Geometry.orientation(transformation)
            );

            System.out.println("\nCRAMER'S RULE");

            Matrix coefficients = new Matrix(new double[][] {
                {2, 1},
                {1, -1}
            });

            double[] solution = cramerRule(
                coefficients,
                new double[] {5, 1}
            );

            for (double value : solution) {
                System.out.println(value);
            }

            System.out.println("\nINVERSE");

            coefficients.inverse().display();

            System.out.println("\nPROPERTY VERIFICATION");

            verifyProperties();

            System.out.println(
                "\nTotal stored reports: " +
                service.reports().size()
            );

            try {
                singular.inverse();
            } catch (MatrixException exception) {
                System.out.println(
                    "Expected failure: " + exception.getMessage()
                );
            }

        } catch (MatrixException exception) {
            System.err.println(
                "Analysis failure: " + exception.getMessage()
            );

            System.exit(1);
        }
    }
}
