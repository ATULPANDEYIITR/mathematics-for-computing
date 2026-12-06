import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.List;
import java.util.Objects;

/**
 * Enterprise matrix decomposition service.
 *
 * Java 17.
 *
 * Implements LU, Householder QR, symmetric Jacobi eigendecomposition,
 * numerical diagnostics, immutable result records and service validation.
 */
public class MatrixDecompositionEnterprise {

    private static final double EPSILON = 1e-12;

    enum Algorithm {
        LU,
        QR,
        EIGEN
    }

    enum RunStatus {
        CREATED,
        VALIDATING,
        RUNNING,
        COMPLETED,
        FAILED
    }

    static class MatrixException extends RuntimeException {
        MatrixException(String message) {
            super(message);
        }
    }

    static class DimensionException extends MatrixException {
        DimensionException(String message) {
            super(message);
        }
    }

    static class SingularMatrixException extends MatrixException {
        SingularMatrixException(String message) {
            super(message);
        }
    }

    static class ConvergenceException extends MatrixException {
        ConvergenceException(String message) {
            super(message);
        }
    }

    record MatrixData(List<List<Double>> values) {
        MatrixData {
            Objects.requireNonNull(values, "Matrix is required.");

            if (values.isEmpty() || values.get(0).isEmpty()) {
                throw new DimensionException("Matrix cannot be empty.");
            }

            int columns = values.get(0).size();
            List<List<Double>> copy = new ArrayList<>();

            for (List<Double> row : values) {
                if (row == null || row.size() != columns) {
                    throw new DimensionException("Matrix must be rectangular.");
                }

                List<Double> copiedRow = new ArrayList<>();

                for (Double value : row) {
                    if (value == null || !Double.isFinite(value)) {
                        throw new MatrixException(
                            "Matrix elements must be finite."
                        );
                    }

                    copiedRow.add(value);
                }

                copy.add(List.copyOf(copiedRow));
            }

            values = List.copyOf(copy);
        }

        int rows() {
            return values.size();
        }

        int columns() {
            return values.get(0).size();
        }

        double get(int i, int j) {
            return values.get(i).get(j);
        }

        double[][] toArray() {
            double[][] result = new double[rows()][columns()];

            for (int i = 0; i < rows(); i++) {
                for (int j = 0; j < columns(); j++) {
                    result[i][j] = get(i, j);
                }
            }

            return result;
        }

        static MatrixData fromArray(double[][] array) {
            List<List<Double>> values = new ArrayList<>();

            for (double[] row : array) {
                List<Double> converted = new ArrayList<>();

                for (double value : row) {
                    converted.add(value);
                }

                values.add(converted);
            }

            return new MatrixData(values);
        }
    }

    record LUResult(
        MatrixData lower,
        MatrixData upper,
        MatrixData permutation,
        int swaps,
        double determinant
    ) {}

    record QRResult(
        MatrixData q,
        MatrixData r
    ) {}

    record EigenResult(
        List<Double> eigenvalues,
        MatrixData eigenvectors,
        int iterations
    ) {
        EigenResult {
            eigenvalues = List.copyOf(eigenvalues);
        }
    }

    record DecompositionReport(
        long runId,
        Algorithm algorithm,
        RunStatus status,
        Object result,
        String error,
        long executionNanos
    ) {}

    interface DecompositionPolicy {
        void validate(MatrixData matrix);
    }

    static class SquareMatrixPolicy implements DecompositionPolicy {
        @Override
        public void validate(MatrixData matrix) {
            if (matrix.rows() != matrix.columns()) {
                throw new DimensionException(
                    "This operation requires a square matrix."
                );
            }
        }
    }

    static class SymmetricMatrixPolicy implements DecompositionPolicy {
        private final double tolerance;

        SymmetricMatrixPolicy(double tolerance) {
            this.tolerance = tolerance;
        }

        @Override
        public void validate(MatrixData matrix) {
            new SquareMatrixPolicy().validate(matrix);

            double scale = 1.0;

            for (int i = 0; i < matrix.rows(); i++) {
                for (int j = 0; j < matrix.columns(); j++) {
                    scale = Math.max(scale, Math.abs(matrix.get(i, j)));
                }
            }

            for (int i = 0; i < matrix.rows(); i++) {
                for (int j = i + 1; j < matrix.columns(); j++) {
                    if (Math.abs(
                        matrix.get(i, j) - matrix.get(j, i)
                    ) > tolerance * scale) {
                        throw new MatrixException(
                            "Symmetric eigendecomposition requires symmetry."
                        );
                    }
                }
            }
        }
    }

    static class MatrixOperations {

        static double[][] identity(int n) {
            double[][] result = new double[n][n];

            for (int i = 0; i < n; i++) {
                result[i][i] = 1.0;
            }

            return result;
        }

        static double[][] multiply(double[][] a, double[][] b) {
            if (a[0].length != b.length) {
                throw new DimensionException(
                    "Incompatible multiplication dimensions."
                );
            }

            double[][] result = new double[a.length][b[0].length];

            for (int i = 0; i < a.length; i++) {
                for (int k = 0; k < b.length; k++) {
                    for (int j = 0; j < b[0].length; j++) {
                        result[i][j] += a[i][k] * b[k][j];
                    }
                }
            }

            return result;
        }

        static double[][] transpose(double[][] a) {
            double[][] result = new double[a[0].length][a.length];

            for (int i = 0; i < a.length; i++) {
                for (int j = 0; j < a[0].length; j++) {
                    result[j][i] = a[i][j];
                }
            }

            return result;
        }

        static double differenceNorm(double[][] a, double[][] b) {
            if (a.length != b.length ||
                a[0].length != b[0].length) {
                throw new DimensionException("Dimensions must match.");
            }

            double norm = 0.0;

            for (int i = 0; i < a.length; i++) {
                for (int j = 0; j < a[0].length; j++) {
                    double difference = a[i][j] - b[i][j];
                    norm = Math.hypot(norm, difference);
                }
            }

            return norm;
        }
    }

    static class DecompositionService {

        private final double tolerance;
        private final int maxIterations;
        private long nextRunId = 1;

        DecompositionService(double tolerance, int maxIterations) {
            if (!Double.isFinite(tolerance) || tolerance <= 0 ||
                maxIterations <= 0) {
                throw new IllegalArgumentException(
                    "Invalid decomposition configuration."
                );
            }

            this.tolerance = tolerance;
            this.maxIterations = maxIterations;
        }

        LUResult lu(MatrixData input) {
            new SquareMatrixPolicy().validate(input);

            double[][] u = input.toArray();
            int n = input.rows();

            double[][] l = MatrixOperations.identity(n);
            double[][] p = MatrixOperations.identity(n);

            double scale = 0.0;

            for (double[] row : u) {
                for (double value : row) {
                    scale = Math.max(scale, Math.abs(value));
                }
            }

            if (scale == 0.0) {
                throw new SingularMatrixException("Zero matrix is singular.");
            }

            int swaps = 0;

            for (int k = 0; k < n; k++) {
                int pivot = k;

                for (int i = k + 1; i < n; i++) {
                    if (Math.abs(u[i][k]) > Math.abs(u[pivot][k])) {
                        pivot = i;
                    }
                }

                if (Math.abs(u[pivot][k]) <= tolerance * scale) {
                    throw new SingularMatrixException(
                        "Numerically singular pivot."
                    );
                }

                if (pivot != k) {
                    double[] temporary = u[k];
                    u[k] = u[pivot];
                    u[pivot] = temporary;

                    temporary = p[k];
                    p[k] = p[pivot];
                    p[pivot] = temporary;

                    for (int j = 0; j < k; j++) {
                        double value = l[k][j];
                        l[k][j] = l[pivot][j];
                        l[pivot][j] = value;
                    }

                    swaps++;
                }

                for (int i = k + 1; i < n; i++) {
                    double factor = u[i][k] / u[k][k];

                    l[i][k] = factor;
                    u[i][k] = 0.0;

                    for (int j = k + 1; j < n; j++) {
                        u[i][j] -= factor * u[k][j];
                    }
                }
            }

            double determinant = swaps % 2 == 0 ? 1.0 : -1.0;

            for (int i = 0; i < n; i++) {
                determinant *= u[i][i];
            }

            return new LUResult(
                MatrixData.fromArray(l),
                MatrixData.fromArray(u),
                MatrixData.fromArray(p),
                swaps,
                determinant
            );
        }

        QRResult qr(MatrixData input) {
            int m = input.rows();
            int n = input.columns();

            if (m < n) {
                throw new DimensionException("QR requires rows >= columns.");
            }

            double[][] r = input.toArray();
            double[][] q = MatrixOperations.identity(m);

            for (int k = 0; k < n; k++) {
                double[] v = new double[m - k];
                double magnitude = 0.0;

                for (int i = k; i < m; i++) {
                    v[i - k] = r[i][k];
                    magnitude = Math.hypot(magnitude, r[i][k]);
                }

                if (magnitude <= EPSILON) {
                    continue;
                }

                double alpha = -Math.copySign(
                    magnitude, v[0] == 0 ? 1.0 : v[0]
                );

                v[0] -= alpha;

                double vNorm = 0.0;

                for (double value : v) {
                    vNorm = Math.hypot(vNorm, value);
                }

                if (vNorm <= EPSILON) {
                    continue;
                }

                for (int i = 0; i < v.length; i++) {
                    v[i] /= vNorm;
                }

                for (int j = k; j < n; j++) {
                    double projection = 0.0;

                    for (int i = k; i < m; i++) {
                        projection += v[i - k] * r[i][j];
                    }

                    for (int i = k; i < m; i++) {
                        r[i][j] -= 2 * projection * v[i - k];
                    }
                }

                for (int i = 0; i < m; i++) {
                    double projection = 0.0;

                    for (int j = k; j < m; j++) {
                        projection += q[i][j] * v[j - k];
                    }

                    for (int j = k; j < m; j++) {
                        q[i][j] -= 2 * projection * v[j - k];
                    }
                }
            }

            return new QRResult(
                MatrixData.fromArray(q),
                MatrixData.fromArray(r)
            );
        }

        EigenResult eigen(MatrixData input) {
            new SymmetricMatrixPolicy(tolerance).validate(input);

            double[][] a = input.toArray();
            int n = input.rows();

            double[][] v = MatrixOperations.identity(n);
            double scale = 1.0;

            for (double[] row : a) {
                for (double value : row) {
                    scale = Math.max(scale, Math.abs(value));
                }
            }

            if (n == 1) {
                return new EigenResult(
                    List.of(a[0][0]),
                    MatrixData.fromArray(v),
                    0
                );
            }

            for (int iteration = 0;
                 iteration < maxIterations;
                 iteration++) {

                int p = 0;
                int q = 1;

                for (int i = 0; i < n; i++) {
                    for (int j = i + 1; j < n; j++) {
                        if (Math.abs(a[i][j]) > Math.abs(a[p][q])) {
                            p = i;
                            q = j;
                        }
                    }
                }

                if (Math.abs(a[p][q]) <= tolerance * scale) {
                    List<Integer> order = new ArrayList<>();

                    for (int i = 0; i < n; i++) {
                        order.add(i);
                    }

                    order.sort(
                        Comparator.comparingDouble(
                            (Integer i) -> a[i][i]
                        ).reversed()
                    );

                    List<Double> values = order.stream()
                        .map(i -> a[i][i])
                        .toList();

                    double[][] sortedVectors = new double[n][n];

                    for (int i = 0; i < n; i++) {
                        for (int j = 0; j < n; j++) {
                            sortedVectors[i][j] = v[i][order.get(j)];
                        }
                    }

                    return new EigenResult(
                        values,
                        MatrixData.fromArray(sortedVectors),
                        iteration
                    );
                }

                double tau = (a[q][q] - a[p][p]) / (2 * a[p][q]);

                double t = tau == 0 ? 1.0 :
                    Math.copySign(1.0, tau) /
                    (Math.abs(tau) + Math.hypot(1.0, tau));

                double c = 1.0 / Math.hypot(1.0, t);
                double s = t * c;

                double app = a[p][p];
                double aqq = a[q][q];
                double apq = a[p][q];

                a[p][p] = app - t * apq;
                a[q][q] = aqq + t * apq;
                a[p][q] = a[q][p] = 0.0;

                for (int k = 0; k < n; k++) {
                    if (k != p && k != q) {
                        double akp = a[k][p];
                        double akq = a[k][q];

                        a[k][p] = a[p][k] = c * akp - s * akq;
                        a[k][q] = a[q][k] = s * akp + c * akq;
                    }

                    double vkp = v[k][p];
                    double vkq = v[k][q];

                    v[k][p] = c * vkp - s * vkq;
                    v[k][q] = s * vkp + c * vkq;
                }
            }

            throw new ConvergenceException(
                "Symmetric Jacobi iteration did not converge."
            );
        }

        DecompositionReport execute(
            Algorithm algorithm,
            MatrixData input
        ) {
            long id = nextRunId++;
            long start = System.nanoTime();

            RunStatus status = RunStatus.CREATED;

            try {
                status = RunStatus.VALIDATING;
                Objects.requireNonNull(algorithm);
                Objects.requireNonNull(input);

                status = RunStatus.RUNNING;

                Object result = switch (algorithm) {
                    case LU -> lu(input);
                    case QR -> qr(input);
                    case EIGEN -> eigen(input);
                };

                status = RunStatus.COMPLETED;

                return new DecompositionReport(
                    id,
                    algorithm,
                    status,
                    result,
                    null,
                    System.nanoTime() - start
                );

            } catch (RuntimeException exception) {
                status = RunStatus.FAILED;

                return new DecompositionReport(
                    id,
                    algorithm,
                    status,
                    null,
                    exception.getMessage(),
                    System.nanoTime() - start
                );
            }
        }
    }

    static void printMatrix(String label, MatrixData matrix) {
        System.out.println("\n" + label);

        for (List<Double> row : matrix.values()) {
            System.out.println(row);
        }
    }

    static void validateResults(DecompositionService service) {
        MatrixData a = MatrixData.fromArray(new double[][] {
            {4, 3},
            {6, 3}
        });

        LUResult lu = service.lu(a);

        double[][] reconstructed = MatrixOperations.multiply(
            lu.lower().toArray(),
            lu.upper().toArray()
        );

        if (MatrixOperations.differenceNorm(
            MatrixOperations.multiply(
                lu.permutation().toArray(), a.toArray()
            ),
            reconstructed
        ) > 1e-8) {
            throw new MatrixException("LU reconstruction failed.");
        }

        if (Math.abs(lu.determinant() + 6.0) > 1e-8) {
            throw new MatrixException("Determinant validation failed.");
        }

        MatrixData rectangular = MatrixData.fromArray(new double[][] {
            {1, 1},
            {1, 2},
            {1, 3}
        });

        QRResult qr = service.qr(rectangular);

        if (MatrixOperations.differenceNorm(
            rectangular.toArray(),
            MatrixOperations.multiply(
                qr.q().toArray(), qr.r().toArray()
            )
        ) > 1e-8) {
            throw new MatrixException("QR reconstruction failed.");
        }

        if (MatrixOperations.differenceNorm(
            MatrixOperations.multiply(
                MatrixOperations.transpose(qr.q().toArray()),
                qr.q().toArray()
            ),
            MatrixOperations.identity(3)
        ) > 1e-8) {
            throw new MatrixException("Orthogonality validation failed.");
        }

        MatrixData symmetric = MatrixData.fromArray(new double[][] {
            {4, 1},
            {1, 3}
        });

        EigenResult eigen = service.eigen(symmetric);

        double[][] diagonal = {
            {eigen.eigenvalues().get(0), 0},
            {0, eigen.eigenvalues().get(1)}
        };

        double[][] reconstructedEigen = MatrixOperations.multiply(
            MatrixOperations.multiply(
                eigen.eigenvectors().toArray(), diagonal
            ),
            MatrixOperations.transpose(
                eigen.eigenvectors().toArray()
            )
        );

        if (MatrixOperations.differenceNorm(
            symmetric.toArray(), reconstructedEigen
        ) > 1e-8) {
            throw new MatrixException("Eigen reconstruction failed.");
        }

        System.out.println("Enterprise validation tests passed.");
    }

    public static void main(String[] args) {
        DecompositionService service =
            new DecompositionService(1e-10, 10000);

        validateResults(service);

        MatrixData square = MatrixData.fromArray(new double[][] {
            {4, 3},
            {6, 3}
        });

        MatrixData rectangular = MatrixData.fromArray(new double[][] {
            {1, 1},
            {1, 2},
            {1, 3}
        });

        MatrixData symmetric = MatrixData.fromArray(new double[][] {
            {4, 1},
            {1, 3}
        });

        List<DecompositionReport> reports = List.of(
            service.execute(Algorithm.LU, square),
            service.execute(Algorithm.QR, rectangular),
            service.execute(Algorithm.EIGEN, symmetric)
        );

        for (DecompositionReport report : reports) {
            System.out.printf(
                "%nRun %d | Algorithm: %s | Status: %s | Time: %d ns%n",
                report.runId(),
                report.algorithm(),
                report.status(),
                report.executionNanos()
            );

            if (report.status() == RunStatus.FAILED) {
                System.err.println(report.error());
            } else if (report.result() instanceof LUResult result) {
                printMatrix("L", result.lower());
                printMatrix("U", result.upper());
                printMatrix("P", result.permutation());

                System.out.println("Determinant: " + result.determinant());

            } else if (report.result() instanceof QRResult result) {
                printMatrix("Q", result.q());
                printMatrix("R", result.r());

            } else if (report.result() instanceof EigenResult result) {
                System.out.println("Eigenvalues: " + result.eigenvalues());
                printMatrix("Eigenvectors", result.eigenvectors());
            }
        }

        System.out.println("\nAll enterprise decomposition runs completed.");
    }
}
