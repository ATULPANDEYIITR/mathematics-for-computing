import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.List;
import java.util.Objects;

/**
 * Enterprise-oriented SVD service.
 *
 * Models matrix validation, decomposition execution,
 * component selection, reconstruction and audit reporting.
 *
 * Requires Java 17.
 */
public class SVDEnterprise {

    enum RunStatus {
        CREATED,
        VALIDATED,
        PROCESSING,
        COMPLETED,
        FAILED
    }

    record MatrixMetadata(
        String datasetName,
        String owner,
        String classification
    ) {
        MatrixMetadata {
            if (datasetName == null || datasetName.isBlank()) {
                throw new IllegalArgumentException("Dataset name is required.");
            }

            if (owner == null || owner.isBlank()) {
                throw new IllegalArgumentException("Owner is required.");
            }

            if (classification == null || classification.isBlank()) {
                throw new IllegalArgumentException(
                    "Classification is required."
                );
            }
        }
    }

    record Policy(
        double relativeTolerance,
        double requiredExplainedVariance,
        int maximumComponents
    ) {
        Policy {
            if (!Double.isFinite(relativeTolerance)
                    || relativeTolerance <= 0) {
                throw new IllegalArgumentException(
                    "Tolerance must be positive."
                );
            }

            if (!(requiredExplainedVariance > 0
                    && requiredExplainedVariance <= 1)) {
                throw new IllegalArgumentException(
                    "Variance target must be in (0, 1]."
                );
            }

            if (maximumComponents < 0) {
                throw new IllegalArgumentException(
                    "Maximum components cannot be negative."
                );
            }
        }
    }

    record AuditEvent(
        String operation,
        RunStatus status,
        String details
    ) {}

    static class Matrix {
        private final double[][] values;
        private final int rows;
        private final int columns;

        Matrix(double[][] input) {
            Objects.requireNonNull(input, "Matrix is required.");

            if (input.length == 0 || input[0] == null
                    || input[0].length == 0) {
                throw new IllegalArgumentException(
                    "Matrix cannot be empty."
                );
            }

            rows = input.length;
            columns = input[0].length;
            values = new double[rows][columns];

            for (int i = 0; i < rows; i++) {
                if (input[i] == null || input[i].length != columns) {
                    throw new IllegalArgumentException(
                        "Matrix must be rectangular."
                    );
                }

                for (int j = 0; j < columns; j++) {
                    if (!Double.isFinite(input[i][j])) {
                        throw new IllegalArgumentException(
                            "Matrix values must be finite."
                        );
                    }

                    values[i][j] = input[i][j];
                }
            }
        }

        int rows() {
            return rows;
        }

        int columns() {
            return columns;
        }

        double get(int i, int j) {
            return values[i][j];
        }

        double[][] copyValues() {
            double[][] copy = new double[rows][columns];

            for (int i = 0; i < rows; i++) {
                copy[i] = values[i].clone();
            }

            return copy;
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
                throw new IllegalArgumentException(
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

        double frobeniusNorm() {
            double sum = 0;

            for (double[] row : values) {
                for (double value : row) {
                    sum += value * value;
                }
            }

            return Math.sqrt(sum);
        }
    }

    record EigenResult(
        double[] eigenvalues,
        Matrix eigenvectors
    ) {}

    record Decomposition(
        Matrix U,
        List<Double> singularValues,
        Matrix VT,
        int numericalRank,
        double threshold
    ) {
        Decomposition {
            singularValues = List.copyOf(singularValues);
        }

        Matrix reconstruct(int k) {
            if (k < 0 || k > numericalRank) {
                throw new IllegalArgumentException(
                    "Invalid approximation rank."
                );
            }

            double[][] result = new double[U.rows()][VT.columns()];

            for (int i = 0; i < U.rows(); i++) {
                for (int j = 0; j < VT.columns(); j++) {
                    for (int c = 0; c < k; c++) {
                        result[i][j] +=
                            U.get(i, c)
                            * singularValues.get(c)
                            * VT.get(c, j);
                    }
                }
            }

            return new Matrix(result);
        }

        List<Double> explainedVariance() {
            double total = singularValues.stream()
                .mapToDouble(value -> value * value)
                .sum();

            return singularValues.stream()
                .map(value -> total == 0
                    ? 0.0
                    : value * value / total)
                .toList();
        }

        int selectComponents(double target) {
            if (!(target > 0 && target <= 1)) {
                throw new IllegalArgumentException(
                    "Target must be in (0, 1]."
                );
            }

            double cumulative = 0;
            List<Double> ratios = explainedVariance();

            for (int i = 0; i < ratios.size(); i++) {
                cumulative += ratios.get(i);

                if (cumulative >= target) {
                    return i + 1;
                }
            }

            return numericalRank;
        }

        double reconstructionError(Matrix original, int k) {
            Matrix approximation = reconstruct(k);

            double[][] difference = new double[original.rows()]
                [original.columns()];

            for (int i = 0; i < original.rows(); i++) {
                for (int j = 0; j < original.columns(); j++) {
                    difference[i][j] =
                        original.get(i, j) - approximation.get(i, j);
                }
            }

            return new Matrix(difference).frobeniusNorm();
        }
    }

    interface DecompositionService {
        Decomposition execute(Matrix matrix, Policy policy);
    }

    static class JacobiSVDService implements DecompositionService {

        private EigenResult diagonalize(Matrix input) {
            int n = input.rows();
            double[][] a = input.copyValues();
            double[][] vectors = new double[n][n];

            for (int i = 0; i < n; i++) {
                vectors[i][i] = 1.0;
            }

            double scale = 0;

            for (double[] row : a) {
                for (double value : row) {
                    scale = Math.max(scale, Math.abs(value));
                }
            }

            if (scale == 0) {
                return new EigenResult(
                    new double[n],
                    new Matrix(vectors)
                );
            }

            for (int iteration = 0; iteration < 10000; iteration++) {
                int p = 0;
                int q = 0;
                double maximum = 0;

                for (int i = 0; i < n; i++) {
                    for (int j = i + 1; j < n; j++) {
                        if (Math.abs(a[i][j]) > maximum) {
                            maximum = Math.abs(a[i][j]);
                            p = i;
                            q = j;
                        }
                    }
                }

                if (maximum <= 1e-12 * scale) {
                    Integer[] order = new Integer[n];

                    for (int i = 0; i < n; i++) {
                        order[i] = i;
                    }

                    Arrays.sort(order,
                        Comparator.comparingDouble(
                            (Integer i) -> a[i][i]
                        ).reversed()
                    );

                    double[] eigenvalues = new double[n];
                    double[][] sortedVectors = new double[n][n];

                    for (int j = 0; j < n; j++) {
                        eigenvalues[j] = a[order[j]][order[j]];

                        for (int i = 0; i < n; i++) {
                            sortedVectors[i][j] = vectors[i][order[j]];
                        }
                    }

                    return new EigenResult(
                        eigenvalues,
                        new Matrix(sortedVectors)
                    );
                }

                double app = a[p][p];
                double aqq = a[q][q];
                double apq = a[p][q];

                double tau = (aqq - app) / (2 * apq);

                double t = Math.copySign(
                    1.0 / (Math.abs(tau) + Math.hypot(1, tau)),
                    tau
                );

                double c = 1.0 / Math.hypot(1, t);
                double s = t * c;

                a[p][p] = app - t * apq;
                a[q][q] = aqq + t * apq;
                a[p][q] = a[q][p] = 0;

                for (int k = 0; k < n; k++) {
                    if (k != p && k != q) {
                        double kp = a[k][p];
                        double kq = a[k][q];

                        a[k][p] = a[p][k] = c * kp - s * kq;
                        a[k][q] = a[q][k] = s * kp + c * kq;
                    }

                    double vp = vectors[k][p];
                    double vq = vectors[k][q];

                    vectors[k][p] = c * vp - s * vq;
                    vectors[k][q] = s * vp + c * vq;
                }
            }

            throw new IllegalStateException(
                "Eigenvalue algorithm did not converge."
            );
        }

        @Override
        public Decomposition execute(Matrix matrix, Policy policy) {
            Matrix gram = matrix.transpose().multiply(matrix);
            EigenResult eigen = diagonalize(gram);

            int n = matrix.columns();

            double largest = 0;

            for (double value : eigen.eigenvalues()) {
                largest = Math.max(
                    largest,
                    Math.sqrt(Math.max(0, value))
                );
            }

            double threshold = policy.relativeTolerance() * largest;

            List<Double> singularValues = new ArrayList<>();
            List<double[]> uColumns = new ArrayList<>();
            List<double[]> vColumns = new ArrayList<>();

            for (int component = 0; component < n; component++) {
                double sigma = Math.sqrt(
                    Math.max(0, eigen.eigenvalues()[component])
                );

                if (sigma <= threshold) {
                    continue;
                }

                double[] v = new double[n];

                for (int j = 0; j < n; j++) {
                    v[j] = eigen.eigenvectors().get(j, component);
                }

                int pivot = 0;

                for (int j = 1; j < n; j++) {
                    if (Math.abs(v[j]) > Math.abs(v[pivot])) {
                        pivot = j;
                    }
                }

                if (v[pivot] < 0) {
                    for (int j = 0; j < n; j++) {
                        v[j] = -v[j];
                    }
                }

                double[] u = new double[matrix.rows()];

                for (int i = 0; i < matrix.rows(); i++) {
                    for (int j = 0; j < n; j++) {
                        u[i] += matrix.get(i, j) * v[j];
                    }

                    u[i] /= sigma;
                }

                singularValues.add(sigma);
                uColumns.add(u);
                vColumns.add(v);
            }

            int rank = singularValues.size();

            double[][] u = new double[matrix.rows()][rank];
            double[][] vt = new double[rank][n];

            for (int c = 0; c < rank; c++) {
                for (int i = 0; i < matrix.rows(); i++) {
                    u[i][c] = uColumns.get(c)[i];
                }

                for (int j = 0; j < n; j++) {
                    vt[c][j] = vColumns.get(c)[j];
                }
            }

            return new Decomposition(
                new Matrix(u),
                singularValues,
                new Matrix(vt),
                rank,
                threshold
            );
        }
    }

    static class ProcessingService {
        private final DecompositionService decompositionService;
        private final List<AuditEvent> auditLog = new ArrayList<>();

        private RunStatus status = RunStatus.CREATED;

        ProcessingService(DecompositionService service) {
            this.decompositionService = Objects.requireNonNull(service);
        }

        Decomposition process(
            Matrix matrix,
            MatrixMetadata metadata,
            Policy policy
        ) {
            try {
                Objects.requireNonNull(matrix);
                Objects.requireNonNull(metadata);
                Objects.requireNonNull(policy);

                record("INPUT_VALIDATION", RunStatus.VALIDATED,
                    metadata.datasetName());

                status = RunStatus.PROCESSING;

                Decomposition result =
                    decompositionService.execute(matrix, policy);

                if (result.numericalRank() > policy.maximumComponents()) {
                    throw new IllegalStateException(
                        "Numerical rank exceeds configured component limit."
                    );
                }

                int selected = result.selectComponents(
                    policy.requiredExplainedVariance()
                );

                record("DECOMPOSITION", RunStatus.COMPLETED,
                    "Rank=" + result.numericalRank()
                    + ", selected components=" + selected);

                status = RunStatus.COMPLETED;

                return result;

            } catch (RuntimeException error) {
                status = RunStatus.FAILED;

                record("PROCESSING_FAILURE", RunStatus.FAILED,
                    error.getMessage());

                throw error;
            }
        }

        private void record(
            String operation,
            RunStatus state,
            String details
        ) {
            auditLog.add(new AuditEvent(operation, state, details));
        }

        List<AuditEvent> getAuditLog() {
            return List.copyOf(auditLog);
        }

        RunStatus getStatus() {
            return status;
        }
    }

    private static void printMatrix(Matrix matrix) {
        for (double[] row : matrix.copyValues()) {
            System.out.println(Arrays.toString(row));
        }
    }

    private static void runTests() {
        Matrix original = new Matrix(new double[][] {
            {1, 0},
            {0, 2},
            {0, 0}
        });

        JacobiSVDService service = new JacobiSVDService();

        Decomposition result = service.execute(
            original,
            new Policy(1e-10, 0.95, 2)
        );

        if (result.numericalRank() != 2) {
            throw new AssertionError("Rank test failed.");
        }

        if (result.reconstructionError(original, 2) > 1e-8) {
            throw new AssertionError("Reconstruction test failed.");
        }

        Matrix dependent = new Matrix(new double[][] {
            {1, 2},
            {2, 4}
        });

        if (service.execute(
            dependent,
            new Policy(1e-10, 0.95, 2)
        ).numericalRank() != 1) {
            throw new AssertionError("Rank-deficiency test failed.");
        }

        Matrix zero = new Matrix(new double[][] {
            {0, 0},
            {0, 0}
        });

        if (service.execute(
            zero,
            new Policy(1e-10, 0.95, 2)
        ).numericalRank() != 0) {
            throw new AssertionError("Zero matrix test failed.");
        }

        System.out.println("All tests passed.");
    }

    public static void main(String[] args) {
        try {
            if (args.length > 0 && args[0].equals("--test")) {
                runTests();
                return;
            }

            Matrix dataset = new Matrix(new double[][] {
                {4, 0, 0},
                {0, 3, 0},
                {0, 0, 1},
                {4, 0, 0}
            });

            MatrixMetadata metadata = new MatrixMetadata(
                "Operational Measurement Dataset",
                "Data Science Department",
                "INTERNAL"
            );

            Policy policy = new Policy(
                1e-10,
                0.95,
                3
            );

            ProcessingService processor = new ProcessingService(
                new JacobiSVDService()
            );

            Decomposition result = processor.process(
                dataset,
                metadata,
                policy
            );

            int selected = result.selectComponents(
                policy.requiredExplainedVariance()
            );

            System.out.println("Processing status: "
                + processor.getStatus());

            System.out.println("Dataset: " + metadata.datasetName());

            System.out.println("Original dimensions: "
                + dataset.rows() + " x " + dataset.columns());

            System.out.println("Numerical rank: "
                + result.numericalRank());

            System.out.println("Singular values: "
                + result.singularValues());

            System.out.println("Explained variance: "
                + result.explainedVariance());

            System.out.println("Components selected: " + selected);

            System.out.println("\nU:");
            printMatrix(result.U());

            System.out.println("\nV transpose:");
            printMatrix(result.VT());

            System.out.println("\nLow-rank approximation:");
            printMatrix(result.reconstruct(selected));

            System.out.println("\nReconstruction error: "
                + result.reconstructionError(dataset, selected));

            System.out.println("\nAudit events:");

            for (AuditEvent event : processor.getAuditLog()) {
                System.out.println(event);
            }

        } catch (RuntimeException error) {
            System.err.println("Processing error: " + error.getMessage());
            System.exit(1);
        }
    }
}
