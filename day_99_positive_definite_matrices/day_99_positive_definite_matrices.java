
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.TreeMap;

public class PositiveDefiniteMatrices {

    private static final double EPSILON = 1e-10;

    enum Definiteness {
        POSITIVE_DEFINITE,
        POSITIVE_SEMIDEFINITE,
        NEGATIVE_DEFINITE,
        NEGATIVE_SEMIDEFINITE,
        INDEFINITE
    }

    record MatrixReport(
        List<Double> eigenvalues,
        double determinant,
        double trace,
        Definiteness definiteness,
        boolean choleskyAvailable
    ) {}

    record Observation(double[] measurements) {
        Observation {
            Objects.requireNonNull(measurements, "Measurements required.");
            if (measurements.length == 0) {
                throw new IllegalArgumentException("Empty observation.");
            }
            measurements = measurements.clone();

            for (double value : measurements) {
                if (!Double.isFinite(value)) {
                    throw new IllegalArgumentException("Non-finite measurement.");
                }
            }
        }

        @Override
        public double[] measurements() {
            return measurements.clone();
        }
    }

    static class MatrixException extends RuntimeException {
        MatrixException(String message) {
            super(message);
        }
    }

    static final class SymmetricMatrix {
        private final int dimension;
        private final double[][] data;

        SymmetricMatrix(double[][] input) {
            Objects.requireNonNull(input, "Matrix required.");

            dimension = input.length;

            if (dimension == 0) {
                throw new MatrixException("Empty matrix.");
            }

            data = new double[dimension][dimension];

            for (int i = 0; i < dimension; i++) {
                if (input[i] == null || input[i].length != dimension) {
                    throw new MatrixException("Matrix must be square.");
                }

                for (int j = 0; j < dimension; j++) {
                    if (!Double.isFinite(input[i][j])) {
                        throw new MatrixException("Non-finite matrix element.");
                    }
                    data[i][j] = input[i][j];
                }
            }

            if (!isSymmetric()) {
                throw new MatrixException("Matrix must be symmetric.");
            }
        }

        int dimension() {
            return dimension;
        }

        private boolean isSymmetric() {
            double scale = 1;

            for (double[] row : data) {
                for (double value : row) {
                    scale = Math.max(scale, Math.abs(value));
                }
            }

            for (int i = 0; i < dimension; i++) {
                for (int j = i + 1; j < dimension; j++) {
                    if (Math.abs(data[i][j] - data[j][i]) >
                        EPSILON * scale) {
                        return false;
                    }
                }
            }

            return true;
        }

        double quadraticForm(double[] vector) {
            if (vector == null || vector.length != dimension) {
                throw new MatrixException("Vector dimension mismatch.");
            }

            double result = 0;

            for (double value : vector) {
                if (!Double.isFinite(value)) {
                    throw new MatrixException("Invalid vector.");
                }
            }

            for (int i = 0; i < dimension; i++) {
                for (int j = 0; j < dimension; j++) {
                    result += vector[i] * data[i][j] * vector[j];
                }
            }

            return result;
        }

        double determinant() {
            double[][] a = copyData();
            double determinant = 1;

            for (int i = 0; i < dimension; i++) {
                int pivot = i;

                for (int r = i + 1; r < dimension; r++) {
                    if (Math.abs(a[r][i]) > Math.abs(a[pivot][i])) {
                        pivot = r;
                    }
                }

                if (Math.abs(a[pivot][i]) <= EPSILON) {
                    return 0;
                }

                if (pivot != i) {
                    double[] temporary = a[pivot];
                    a[pivot] = a[i];
                    a[i] = temporary;
                    determinant *= -1;
                }

                double diagonal = a[i][i];
                determinant *= diagonal;

                for (int r = i + 1; r < dimension; r++) {
                    double factor = a[r][i] / diagonal;

                    for (int c = i + 1; c < dimension; c++) {
                        a[r][c] -= factor * a[i][c];
                    }
                }
            }

            return determinant;
        }

        double[][] cholesky() {
            double[][] lower = new double[dimension][dimension];

            for (int i = 0; i < dimension; i++) {
                for (int j = 0; j <= i; j++) {
                    double value = data[i][j];

                    for (int k = 0; k < j; k++) {
                        value -= lower[i][k] * lower[j][k];
                    }

                    if (i == j) {
                        if (value <= EPSILON) {
                            throw new MatrixException(
                                "Matrix is not positive definite."
                            );
                        }
                        lower[i][j] = Math.sqrt(value);
                    } else {
                        lower[i][j] = value / lower[j][j];
                    }
                }
            }

            return lower;
        }

        double[] solve(double[] b) {
            if (b == null || b.length != dimension) {
                throw new MatrixException("Invalid right-hand side.");
            }

            for (double value : b) {
                if (!Double.isFinite(value)) {
                    throw new MatrixException("Non-finite right-hand side.");
                }
            }

            double[][] lower = cholesky();
            double[] y = new double[dimension];
            double[] x = new double[dimension];

            for (int i = 0; i < dimension; i++) {
                double value = b[i];

                for (int j = 0; j < i; j++) {
                    value -= lower[i][j] * y[j];
                }

                y[i] = value / lower[i][i];
            }

            for (int i = dimension - 1; i >= 0; i--) {
                double value = y[i];

                for (int j = i + 1; j < dimension; j++) {
                    value -= lower[j][i] * x[j];
                }

                x[i] = value / lower[i][i];
            }

            return x;
        }

        List<Double> eigenvalues() {
            double[][] a = copyData();

            for (int iteration = 0; iteration < 10000; iteration++) {
                int p = 0;
                int q = 0;
                double largest = 0;

                for (int i = 0; i < dimension; i++) {
                    for (int j = i + 1; j < dimension; j++) {
                        if (Math.abs(a[i][j]) > largest) {
                            largest = Math.abs(a[i][j]);
                            p = i;
                            q = j;
                        }
                    }
                }

                if (largest <= EPSILON) {
                    List<Double> result = new ArrayList<>();

                    for (int i = 0; i < dimension; i++) {
                        result.add(a[i][i]);
                    }

                    Collections.sort(result);
                    return List.copyOf(result);
                }

                double angle = 0.5 * Math.atan2(
                    2 * a[p][q], a[q][q] - a[p][p]
                );

                double c = Math.cos(angle);
                double s = Math.sin(angle);

                double app = a[p][p];
                double aqq = a[q][q];
                double apq = a[p][q];

                a[p][p] = c*c*app - 2*s*c*apq + s*s*aqq;
                a[q][q] = s*s*app + 2*s*c*apq + c*c*aqq;
                a[p][q] = a[q][p] = 0;

                for (int k = 0; k < dimension; k++) {
                    if (k != p && k != q) {
                        double x = a[k][p];
                        double y = a[k][q];

                        a[k][p] = a[p][k] = c*x - s*y;
                        a[k][q] = a[q][k] = s*x + c*y;
                    }
                }
            }

            throw new MatrixException("Eigenvalue algorithm did not converge.");
        }

        MatrixReport analyze() {
            List<Double> eigen = eigenvalues();

            double scale = 1;

            for (double value : eigen) {
                scale = Math.max(scale, Math.abs(value));
            }

            double threshold = EPSILON * scale;

            boolean positive = eigen.stream().allMatch(x -> x > threshold);
            boolean negative = eigen.stream().allMatch(x -> x < -threshold);
            boolean nonnegative = eigen.stream().allMatch(x -> x >= -threshold);
            boolean nonpositive = eigen.stream().allMatch(x -> x <= threshold);

            Definiteness classification;

            if (positive) classification = Definiteness.POSITIVE_DEFINITE;
            else if (negative) classification = Definiteness.NEGATIVE_DEFINITE;
            else if (nonnegative) classification = Definiteness.POSITIVE_SEMIDEFINITE;
            else if (nonpositive) classification = Definiteness.NEGATIVE_SEMIDEFINITE;
            else classification = Definiteness.INDEFINITE;

            boolean choleskyAvailable;

            try {
                cholesky();
                choleskyAvailable = true;
            } catch (MatrixException exception) {
                choleskyAvailable = false;
            }

            double trace = 0;

            for (int i = 0; i < dimension; i++) {
                trace += data[i][i];
            }

            return new MatrixReport(
                eigen,
                determinant(),
                trace,
                classification,
                choleskyAvailable
            );
        }

        private double[][] copyData() {
            double[][] copy = new double[dimension][dimension];

            for (int i = 0; i < dimension; i++) {
                copy[i] = data[i].clone();
            }

            return copy;
        }

        @Override
        public String toString() {
            return Arrays.deepToString(data);
        }
    }

    interface MatrixPolicy {
        boolean accepts(MatrixReport report);
    }

    static final class PositiveDefinitePolicy implements MatrixPolicy {
        @Override
        public boolean accepts(MatrixReport report) {
            return report.definiteness() == Definiteness.POSITIVE_DEFINITE
                && report.choleskyAvailable();
        }
    }

    static final class CovariancePolicy implements MatrixPolicy {
        @Override
        public boolean accepts(MatrixReport report) {
            return report.definiteness() == Definiteness.POSITIVE_DEFINITE
                || report.definiteness() == Definiteness.POSITIVE_SEMIDEFINITE;
        }
    }

    static final class AnalyticsService {
        private final Map<String, MatrixReport> reports = new TreeMap<>();

        MatrixReport register(String identifier, SymmetricMatrix matrix) {
            if (identifier == null || identifier.isBlank()) {
                throw new MatrixException("Identifier is required.");
            }

            if (reports.containsKey(identifier)) {
                throw new MatrixException("Duplicate matrix identifier.");
            }

            MatrixReport report = matrix.analyze();
            reports.put(identifier, report);
            return report;
        }

        MatrixReport get(String identifier) {
            return reports.get(identifier);
        }

        boolean evaluate(String identifier, MatrixPolicy policy) {
            MatrixReport report = reports.get(identifier);

            if (report == null) {
                throw new MatrixException("Unknown matrix identifier.");
            }

            return policy.accepts(report);
        }
    }

    static SymmetricMatrix covariance(List<Observation> observations) {
        if (observations == null || observations.size() < 2) {
            throw new MatrixException("At least two observations are required.");
        }

        int dimension = observations.get(0).measurements().length;
        int count = observations.size();

        double[] means = new double[dimension];

        for (Observation observation : observations) {
            double[] values = observation.measurements();

            if (values.length != dimension) {
                throw new MatrixException("Inconsistent observation dimensions.");
            }

            for (int j = 0; j < dimension; j++) {
                means[j] += values[j] / count;
            }
        }

        double[][] result = new double[dimension][dimension];

        for (Observation observation : observations) {
            double[] values = observation.measurements();

            for (int i = 0; i < dimension; i++) {
                for (int j = 0; j < dimension; j++) {
                    result[i][j] +=
                        (values[i] - means[i]) * (values[j] - means[j])
                        / (count - 1);
                }
            }
        }

        return new SymmetricMatrix(result);
    }

    public static void main(String[] args) {
        try {
            AnalyticsService service = new AnalyticsService();

            SymmetricMatrix positive =
                new SymmetricMatrix(new double[][]{{4, 1}, {1, 3}});

            SymmetricMatrix semidefinite =
                new SymmetricMatrix(new double[][]{{1, 1}, {1, 1}});

            SymmetricMatrix indefinite =
                new SymmetricMatrix(new double[][]{{1, 2}, {2, 1}});

            System.out.println("Positive definite: "
                + service.register("matrix-001", positive));

            System.out.println("Positive semidefinite: "
                + service.register("matrix-002", semidefinite));

            System.out.println("Indefinite: "
                + service.register("matrix-003", indefinite));

            System.out.println("Quadratic form: "
                + positive.quadraticForm(new double[]{2, 3}));

            System.out.println("Cholesky: "
                + Arrays.deepToString(positive.cholesky()));

            System.out.println("Linear solution: "
                + Arrays.toString(positive.solve(new double[]{1, 2})));

            MatrixPolicy covariancePolicy = new CovariancePolicy();
            MatrixPolicy strictPolicy = new PositiveDefinitePolicy();

            System.out.println("Covariance policy: "
                + service.evaluate("matrix-002", covariancePolicy));

            System.out.println("Strict positive definite policy: "
                + service.evaluate("matrix-002", strictPolicy));

            List<Observation> observations = List.of(
                new Observation(new double[]{10, 20}),
                new Observation(new double[]{12, 24}),
                new Observation(new double[]{14, 28}),
                new Observation(new double[]{16, 32}),
                new Observation(new double[]{18, 36})
            );

            SymmetricMatrix covariance = covariance(observations);

            System.out.println("Covariance matrix: " + covariance);

            System.out.println("Covariance report: "
                + covariance.analyze());

            try {
                new SymmetricMatrix(new double[][]{{1, 2}, {3, 4}});
            } catch (MatrixException exception) {
                System.out.println("Expected validation: " + exception.getMessage());
            }

            try {
                service.register("matrix-001", positive);
            } catch (MatrixException exception) {
                System.out.println("Expected duplicate: " + exception.getMessage());
            }

        } catch (Exception exception) {
            System.err.println("Execution failure: " + exception.getMessage());
            System.exit(1);
        }
    }
}
