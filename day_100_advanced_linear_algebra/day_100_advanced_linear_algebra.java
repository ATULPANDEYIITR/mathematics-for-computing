import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Objects;
import java.util.stream.IntStream;

/**
 * Advanced Linear Algebra: Enterprise Spectral Analysis.
 *
 * Java 17 implementation of:
 * - Spectral theorem for real symmetric matrices.
 * - Jacobi eigendecomposition.
 * - Orthonormal basis construction.
 * - Orthogonal projections.
 * - Spectral reconstruction.
 * - Numerical validation and failure handling.
 */
public class AdvancedLinearAlgebra {

    private static final double EPSILON = 1e-10;
    private static final double VALIDATION_TOLERANCE = 1e-8;

    private AdvancedLinearAlgebra() {
    }

    public enum MatrixProperty {
        SYMMETRIC,
        POSITIVE_DEFINITE,
        POSITIVE_SEMIDEFINITE,
        ORTHOGONAL
    }

    public static final class AlgebraException extends RuntimeException {
        public AlgebraException(String message) {
            super(message);
        }
    }

    public record EigenPair(double eigenvalue, Vector eigenvector) {
        public EigenPair {
            if (!Double.isFinite(eigenvalue)) {
                throw new AlgebraException("Eigenvalue must be finite.");
            }

            Objects.requireNonNull(eigenvector);

            double length = eigenvector.norm();

            if (Math.abs(length - 1.0) > VALIDATION_TOLERANCE) {
                throw new AlgebraException("Eigenvector must be normalized.");
            }
        }
    }

    public record SpectralResult(
        List<EigenPair> eigenpairs,
        int iterations,
        double residual
    ) {
        public SpectralResult {
            eigenpairs = List.copyOf(eigenpairs);

            if (eigenpairs.isEmpty()) {
                throw new AlgebraException("Spectral result cannot be empty.");
            }

            if (iterations < 1 || residual < 0 || !Double.isFinite(residual)) {
                throw new AlgebraException("Invalid convergence metadata.");
            }
        }

        public List<Double> eigenvalues() {
            return eigenpairs.stream()
                .map(EigenPair::eigenvalue)
                .toList();
        }

        public Matrix eigenvectorMatrix() {
            int n = eigenpairs.size();
            double[][] q = new double[n][n];

            for (int j = 0; j < n; j++) {
                Vector v = eigenpairs.get(j).eigenvector();

                for (int i = 0; i < n; i++) {
                    q[i][j] = v.get(i);
                }
            }

            return new Matrix(q);
        }
    }

    public static final class Vector {
        private final double[] values;

        public Vector(double... values) {
            if (values == null || values.length == 0) {
                throw new AlgebraException("Vector cannot be empty.");
            }

            this.values = values.clone();

            for (double value : this.values) {
                if (!Double.isFinite(value)) {
                    throw new AlgebraException("Vector values must be finite.");
                }
            }
        }

        public int size() {
            return values.length;
        }

        public double get(int index) {
            return values[index];
        }

        public double[] toArray() {
            return values.clone();
        }

        public double dot(Vector other) {
            requireSameDimension(other);

            double result = 0;

            for (int i = 0; i < size(); i++) {
                result += values[i] * other.values[i];
            }

            return result;
        }

        public double norm() {
            return Math.sqrt(dot(this));
        }

        public Vector normalize() {
            double length = norm();

            if (length <= EPSILON) {
                throw new AlgebraException("Cannot normalize zero vector.");
            }

            return scale(1.0 / length);
        }

        public Vector scale(double scalar) {
            if (!Double.isFinite(scalar)) {
                throw new AlgebraException("Scalar must be finite.");
            }

            return new Vector(
                IntStream.range(0, size())
                    .mapToDouble(i -> values[i] * scalar)
                    .toArray()
            );
        }

        public Vector subtract(Vector other) {
            requireSameDimension(other);

            return new Vector(
                IntStream.range(0, size())
                    .mapToDouble(i -> values[i] - other.values[i])
                    .toArray()
            );
        }

        public Vector add(Vector other) {
            requireSameDimension(other);

            return new Vector(
                IntStream.range(0, size())
                    .mapToDouble(i -> values[i] + other.values[i])
                    .toArray()
            );
        }

        private void requireSameDimension(Vector other) {
            Objects.requireNonNull(other);

            if (size() != other.size()) {
                throw new AlgebraException("Vector dimensions differ.");
            }
        }

        @Override
        public String toString() {
            return java.util.Arrays.toString(values);
        }
    }

    public static final class Matrix {
        private final double[][] values;
        private final int rows;
        private final int columns;

        public Matrix(double[][] input) {
            if (input == null || input.length == 0
                    || input[0] == null || input[0].length == 0) {
                throw new AlgebraException("Matrix cannot be empty.");
            }

            rows = input.length;
            columns = input[0].length;
            values = new double[rows][columns];

            for (int i = 0; i < rows; i++) {
                if (input[i] == null || input[i].length != columns) {
                    throw new AlgebraException("Matrix must be rectangular.");
                }

                for (int j = 0; j < columns; j++) {
                    if (!Double.isFinite(input[i][j])) {
                        throw new AlgebraException(
                            "Matrix values must be finite."
                        );
                    }

                    values[i][j] = input[i][j];
                }
            }
        }

        public int rows() {
            return rows;
        }

        public int columns() {
            return columns;
        }

        public boolean isSquare() {
            return rows == columns;
        }

        public double get(int i, int j) {
            return values[i][j];
        }

        public double[][] toArray() {
            double[][] copy = new double[rows][columns];

            for (int i = 0; i < rows; i++) {
                copy[i] = values[i].clone();
            }

            return copy;
        }

        public Matrix transpose() {
            double[][] result = new double[columns][rows];

            for (int i = 0; i < rows; i++) {
                for (int j = 0; j < columns; j++) {
                    result[j][i] = values[i][j];
                }
            }

            return new Matrix(result);
        }

        public Matrix multiply(Matrix other) {
            if (columns != other.rows) {
                throw new AlgebraException(
                    "Matrix multiplication dimensions are incompatible."
                );
            }

            double[][] result = new double[rows][other.columns];

            for (int i = 0; i < rows; i++) {
                for (int k = 0; k < columns; k++) {
                    for (int j = 0; j < other.columns; j++) {
                        result[i][j] += values[i][k] * other.values[k][j];
                    }
                }
            }

            return new Matrix(result);
        }

        public Vector multiply(Vector vector) {
            if (columns != vector.size()) {
                throw new AlgebraException(
                    "Matrix-vector dimensions are incompatible."
                );
            }

            double[] result = new double[rows];

            for (int i = 0; i < rows; i++) {
                for (int j = 0; j < columns; j++) {
                    result[i] += values[i][j] * vector.get(j);
                }
            }

            return new Vector(result);
        }

        public boolean isSymmetric(double tolerance) {
            if (!isSquare()) {
                return false;
            }

            for (int i = 0; i < rows; i++) {
                for (int j = i + 1; j < columns; j++) {
                    if (Math.abs(values[i][j] - values[j][i]) > tolerance) {
                        return false;
                    }
                }
            }

            return true;
        }

        public static Matrix identity(int n) {
            if (n <= 0) {
                throw new AlgebraException("Invalid identity dimension.");
            }

            double[][] result = new double[n][n];

            for (int i = 0; i < n; i++) {
                result[i][i] = 1;
            }

            return new Matrix(result);
        }

        @Override
        public String toString() {
            StringBuilder builder = new StringBuilder();

            for (double[] row : values) {
                builder.append(java.util.Arrays.toString(row))
                    .append(System.lineSeparator());
            }

            return builder.toString();
        }
    }

    public interface DecompositionService {
        SpectralResult decompose(Matrix matrix);
    }

    public record SolverPolicy(
        double tolerance,
        int maximumIterations,
        double orthogonalityTolerance
    ) {
        public SolverPolicy {
            if (!Double.isFinite(tolerance) || tolerance <= 0) {
                throw new AlgebraException("Tolerance must be positive.");
            }

            if (maximumIterations <= 0) {
                throw new AlgebraException("Iteration limit must be positive.");
            }

            if (!Double.isFinite(orthogonalityTolerance)
                    || orthogonalityTolerance <= 0) {
                throw new AlgebraException("Invalid orthogonality tolerance.");
            }
        }
    }

    public static final class JacobiSolver implements DecompositionService {
        private final SolverPolicy policy;

        public JacobiSolver(SolverPolicy policy) {
            this.policy = Objects.requireNonNull(policy);
        }

        @Override
        public SpectralResult decompose(Matrix input) {
            Objects.requireNonNull(input);

            if (!input.isSquare()) {
                throw new AlgebraException("A square matrix is required.");
            }

            if (!input.isSymmetric(policy.tolerance())) {
                throw new AlgebraException(
                    "Spectral theorem requires a symmetric matrix."
                );
            }

            int n = input.rows();
            double[][] a = input.toArray();
            double[][] q = Matrix.identity(n).toArray();

            double residual = 0;
            int iteration = 0;

            for (iteration = 1;
                    iteration <= policy.maximumIterations();
                    iteration++) {

                int p = 0;
                int r = 0;
                double largest = 0;

                for (int i = 0; i < n; i++) {
                    for (int j = i + 1; j < n; j++) {
                        if (Math.abs(a[i][j]) > largest) {
                            largest = Math.abs(a[i][j]);
                            p = i;
                            r = j;
                        }
                    }
                }

                residual = largest;

                if (largest <= policy.tolerance()) {
                    break;
                }

                double tau = (a[r][r] - a[p][p])
                    / (2.0 * a[p][r]);

                double t = tau == 0
                    ? 1.0
                    : Math.copySign(1.0, tau)
                        / (Math.abs(tau) + Math.sqrt(1.0 + tau * tau));

                double c = 1.0 / Math.sqrt(1.0 + t * t);
                double s = t * c;

                double app = a[p][p];
                double arr = a[r][r];
                double apr = a[p][r];

                a[p][p] = app - t * apr;
                a[r][r] = arr + t * apr;
                a[p][r] = 0;
                a[r][p] = 0;

                for (int k = 0; k < n; k++) {
                    if (k != p && k != r) {
                        double kp = a[k][p];
                        double kr = a[k][r];

                        a[k][p] = c * kp - s * kr;
                        a[p][k] = a[k][p];

                        a[k][r] = s * kp + c * kr;
                        a[r][k] = a[k][r];
                    }

                    double qp = q[k][p];
                    double qr = q[k][r];

                    q[k][p] = c * qp - s * qr;
                    q[k][r] = s * qp + c * qr;
                }
            }

            if (iteration > policy.maximumIterations()) {
                throw new AlgebraException("Jacobi solver did not converge.");
            }

            List<EigenPair> pairs = new ArrayList<>();

            for (int i = 0; i < n; i++) {
                double[] eigenvector = new double[n];

                for (int j = 0; j < n; j++) {
                    eigenvector[j] = q[j][i];
                }

                pairs.add(
                    new EigenPair(
                        a[i][i],
                        new Vector(eigenvector).normalize()
                    )
                );
            }

            pairs.sort(
                Comparator.comparingDouble(EigenPair::eigenvalue).reversed()
            );

            SpectralResult result = new SpectralResult(
                pairs,
                iteration,
                residual
            );

            if (orthogonalityError(result.eigenvectorMatrix())
                    > policy.orthogonalityTolerance()) {
                throw new AlgebraException(
                    "Eigenvector orthogonality validation failed."
                );
            }

            return result;
        }
    }

    public static final class SpectralService {

        public Matrix reconstruct(SpectralResult result) {
            int n = result.eigenpairs().size();
            double[][] reconstructed = new double[n][n];

            for (EigenPair pair : result.eigenpairs()) {
                Vector v = pair.eigenvector();

                for (int i = 0; i < n; i++) {
                    for (int j = 0; j < n; j++) {
                        reconstructed[i][j] += pair.eigenvalue()
                            * v.get(i) * v.get(j);
                    }
                }
            }

            return new Matrix(reconstructed);
        }

        public Matrix integerPower(SpectralResult result, int exponent) {
            int n = result.eigenpairs().size();
            double[][] reconstructed = new double[n][n];

            for (EigenPair pair : result.eigenpairs()) {
                double lambda = pair.eigenvalue();

                if (exponent < 0 && Math.abs(lambda) <= EPSILON) {
                    throw new AlgebraException(
                        "Negative powers require invertibility."
                    );
                }

                double transformed = Math.pow(lambda, exponent);
                Vector v = pair.eigenvector();

                for (int i = 0; i < n; i++) {
                    for (int j = 0; j < n; j++) {
                        reconstructed[i][j] += transformed
                            * v.get(i) * v.get(j);
                    }
                }
            }

            return new Matrix(reconstructed);
        }

        public double reconstructionError(Matrix a, Matrix b) {
            if (a.rows() != b.rows() || a.columns() != b.columns()) {
                throw new AlgebraException("Matrix dimensions differ.");
            }

            double sum = 0;

            for (int i = 0; i < a.rows(); i++) {
                for (int j = 0; j < a.columns(); j++) {
                    double difference = a.get(i, j) - b.get(i, j);
                    sum += difference * difference;
                }
            }

            return Math.sqrt(sum);
        }
    }

    public static final class ProjectionService {

        public Matrix orthonormalize(List<Vector> vectors) {
            if (vectors == null || vectors.isEmpty()) {
                throw new AlgebraException("Basis cannot be empty.");
            }

            int dimension = vectors.get(0).size();
            List<Vector> basis = new ArrayList<>();

            for (Vector original : vectors) {
                if (original.size() != dimension) {
                    throw new AlgebraException(
                        "Basis vector dimensions differ."
                    );
                }

                Vector residual = original;

                for (int pass = 0; pass < 2; pass++) {
                    for (Vector q : basis) {
                        residual = residual.subtract(
                            q.scale(q.dot(residual))
                        );
                    }
                }

                if (residual.norm() <= EPSILON) {
                    throw new AlgebraException(
                        "Linearly dependent basis vectors."
                    );
                }

                basis.add(residual.normalize());
            }

            double[][] q = new double[dimension][basis.size()];

            for (int j = 0; j < basis.size(); j++) {
                for (int i = 0; i < dimension; i++) {
                    q[i][j] = basis.get(j).get(i);
                }
            }

            return new Matrix(q);
        }

        public Vector project(Vector vector, Matrix q) {
            if (q.rows() != vector.size()) {
                throw new AlgebraException(
                    "Projection dimensions are incompatible."
                );
            }

            if (orthogonalityError(q) > VALIDATION_TOLERANCE) {
                throw new AlgebraException(
                    "Projection basis must be orthonormal."
                );
            }

            return q.multiply(q.transpose().multiply(vector));
        }

        public Matrix projector(Matrix q) {
            if (orthogonalityError(q) > VALIDATION_TOLERANCE) {
                throw new AlgebraException("Basis is not orthonormal.");
            }

            return q.multiply(q.transpose());
        }
    }

    public static double orthogonalityError(Matrix q) {
        Matrix gram = q.transpose().multiply(q);
        double error = 0;

        for (int i = 0; i < gram.rows(); i++) {
            for (int j = 0; j < gram.columns(); j++) {
                double expected = i == j ? 1.0 : 0.0;
                error = Math.max(
                    error,
                    Math.abs(gram.get(i, j) - expected)
                );
            }
        }

        return error;
    }

    private static void require(boolean condition, String message) {
        if (!condition) {
            throw new AlgebraException(message);
        }
    }

    private static void runTests() {
        Matrix a = new Matrix(new double[][] {
            {4, 1, 1},
            {1, 3, 0},
            {1, 0, 2}
        });

        SolverPolicy policy = new SolverPolicy(
            1e-12,
            100000,
            1e-8
        );

        DecompositionService solver = new JacobiSolver(policy);
        SpectralResult result = solver.decompose(a);

        SpectralService spectral = new SpectralService();
        Matrix reconstructed = spectral.reconstruct(result);

        require(
            spectral.reconstructionError(a, reconstructed) < 1e-8,
            "Spectral reconstruction failed."
        );

        require(
            orthogonalityError(result.eigenvectorMatrix()) < 1e-8,
            "Orthogonality test failed."
        );

        for (EigenPair pair : result.eigenpairs()) {
            Vector av = a.multiply(pair.eigenvector());
            Vector lv = pair.eigenvector().scale(pair.eigenvalue());

            require(
                av.subtract(lv).norm() < 1e-8,
                "Eigenvalue equation failed."
            );
        }

        ProjectionService projection = new ProjectionService();

        Matrix basis = projection.orthonormalize(List.of(
            new Vector(1, 0, 0),
            new Vector(0, 1, 0)
        ));

        Vector projected = projection.project(
            new Vector(3, 4, 5),
            basis
        );

        require(Math.abs(projected.get(0) - 3) < 1e-8,
            "Projection coordinate 1 failed.");

        require(Math.abs(projected.get(1) - 4) < 1e-8,
            "Projection coordinate 2 failed.");

        require(Math.abs(projected.get(2)) < 1e-8,
            "Projection coordinate 3 failed.");

        Matrix p = projection.projector(basis);

        require(
            spectral.reconstructionError(p, p.multiply(p)) < 1e-8,
            "Idempotence property failed."
        );

        require(
            spectral.reconstructionError(p, p.transpose()) < 1e-8,
            "Symmetry property failed."
        );

        boolean rejected = false;

        try {
            solver.decompose(new Matrix(new double[][] {
                {1, 2},
                {0, 1}
            }));
        } catch (AlgebraException exception) {
            rejected = true;
        }

        require(rejected, "Non-symmetric matrix was not rejected.");

        rejected = false;

        try {
            projection.orthonormalize(List.of(
                new Vector(1, 2),
                new Vector(2, 4)
            ));
        } catch (AlgebraException exception) {
            rejected = true;
        }

        require(rejected, "Dependent vectors were not rejected.");

        System.out.println("All Java 17 validation tests passed.");
    }

    public static void main(String[] args) {
        try {
            System.out.println("ADVANCED LINEAR ALGEBRA");
            System.out.println("=======================");

            Matrix a = new Matrix(new double[][] {
                {4, 1, 1},
                {1, 3, 0},
                {1, 0, 2}
            });

            System.out.println("\nOriginal matrix:");
            System.out.println(a);

            SolverPolicy policy = new SolverPolicy(
                1e-12,
                100000,
                1e-8
            );

            DecompositionService solver = new JacobiSolver(policy);
            SpectralResult result = solver.decompose(a);

            System.out.println("Eigenvalues:");

            for (EigenPair pair : result.eigenpairs()) {
                System.out.printf(
                    "lambda = %.10f, eigenvector = %s%n",
                    pair.eigenvalue(),
                    pair.eigenvector()
                );
            }

            System.out.println("\nIterations: " + result.iterations());
            System.out.println("Residual: " + result.residual());

            SpectralService spectral = new SpectralService();

            Matrix reconstructed = spectral.reconstruct(result);

            System.out.println("\nSpectral reconstruction:");
            System.out.println(reconstructed);

            System.out.printf(
                "Reconstruction error: %.3e%n",
                spectral.reconstructionError(a, reconstructed)
            );

            ProjectionService projection = new ProjectionService();

            Matrix basis = projection.orthonormalize(List.of(
                new Vector(1, 0, 0),
                new Vector(0, 1, 0)
            ));

            Vector x = new Vector(3, 4, 5);
            Vector projected = projection.project(x, basis);

            System.out.println("\nOriginal vector: " + x);
            System.out.println("Projection: " + projected);
            System.out.println("Projection matrix:");
            System.out.println(projection.projector(basis));

            System.out.println("Matrix square:");
            System.out.println(spectral.integerPower(result, 2));

            System.out.println("\nRunning validation tests...");
            runTests();

        } catch (RuntimeException exception) {
            System.err.println(
                "Linear algebra failure: " + exception.getMessage()
            );
            System.exit(1);
        }
    }
}
