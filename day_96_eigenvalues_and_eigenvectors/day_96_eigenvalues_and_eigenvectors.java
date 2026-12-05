import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.List;
import java.util.Objects;

/*
 * Eigenvalues and Eigenvectors
 * Enterprise-oriented Java 17 spectral analysis.
 *
 * Components:
 * - Immutable matrix domain model
 * - Records for eigenpairs and analysis results
 * - Spectral analysis service
 * - Characteristic polynomial service
 * - Jacobi numerical decomposition
 * - Eigenspace and multiplicity analysis
 * - Numerical validation policies
 * - Custom exceptions
 * - Unit-style verification
 */

public class EigenAnalysis {

    private static final double EPSILON = 1e-10;

    public enum MatrixClassification {
        SYMMETRIC,
        NON_SYMMETRIC
    }

    public enum AnalysisStatus {
        COMPLETED,
        FAILED
    }

    public static class MatrixValidationException
            extends IllegalArgumentException {

        public MatrixValidationException(String message) {
            super(message);
        }
    }

    public static class SpectralComputationException
            extends RuntimeException {

        public SpectralComputationException(String message) {
            super(message);
        }
    }

    public record EigenPair(
            double eigenvalue,
            List<Double> eigenvector,
            double residual
    ) {
        public EigenPair {
            eigenvector = List.copyOf(eigenvector);
        }
    }

    public record EigenvalueGroup(
            double representative,
            int algebraicMultiplicity,
            int geometricMultiplicity,
            List<List<Double>> basis
    ) {
        public EigenvalueGroup {
            basis = basis.stream()
                    .map(List::copyOf)
                    .toList();
        }
    }

    public record AnalysisResult(
            String analysisName,
            List<Double> characteristicCoefficients,
            List<Double> eigenvalues,
            List<EigenPair> eigenpairs,
            List<EigenvalueGroup> eigenspaces,
            int iterations,
            AnalysisStatus status
    ) {
        public AnalysisResult {
            characteristicCoefficients =
                    List.copyOf(characteristicCoefficients);

            eigenvalues = List.copyOf(eigenvalues);
            eigenpairs = List.copyOf(eigenpairs);
            eigenspaces = List.copyOf(eigenspaces);
        }
    }

    public static final class Matrix {

        private final double[][] values;
        private final int size;

        public Matrix(double[][] input) {
            Objects.requireNonNull(input, "Matrix cannot be null.");

            if (input.length == 0) {
                throw new MatrixValidationException(
                        "Matrix cannot be empty."
                );
            }

            size = input.length;
            values = new double[size][size];

            for (int i = 0; i < size; i++) {
                if (
                        input[i] == null ||
                        input[i].length != size
                ) {
                    throw new MatrixValidationException(
                            "Matrix must be square."
                    );
                }

                for (int j = 0; j < size; j++) {
                    if (!Double.isFinite(input[i][j])) {
                        throw new MatrixValidationException(
                                "Matrix entries must be finite."
                        );
                    }

                    values[i][j] = input[i][j];
                }
            }
        }

        public int size() {
            return size;
        }

        public double get(int row, int col) {
            return values[row][col];
        }

        public double[][] copyValues() {
            double[][] copy = new double[size][size];

            for (int i = 0; i < size; i++) {
                copy[i] = values[i].clone();
            }

            return copy;
        }

        public MatrixClassification classification() {
            for (int i = 0; i < size; i++) {
                for (int j = i + 1; j < size; j++) {
                    if (
                            Math.abs(
                                    values[i][j] - values[j][i]
                            ) > EPSILON
                    ) {
                        return MatrixClassification.NON_SYMMETRIC;
                    }
                }
            }

            return MatrixClassification.SYMMETRIC;
        }

        public List<Double> multiplyVector(List<Double> vector) {
            if (vector.size() != size) {
                throw new MatrixValidationException(
                        "Vector dimension mismatch."
                );
            }

            List<Double> result = new ArrayList<>();

            for (int i = 0; i < size; i++) {
                double sum = 0.0;

                for (int j = 0; j < size; j++) {
                    sum += values[i][j] * vector.get(j);
                }

                result.add(sum);
            }

            return result;
        }
    }

    public static final class NumericalPolicy {

        private final double tolerance;
        private final int maximumIterations;

        public NumericalPolicy(
                double tolerance,
                int maximumIterations
        ) {
            if (
                    !Double.isFinite(tolerance) ||
                    tolerance <= 0
            ) {
                throw new MatrixValidationException(
                        "Tolerance must be positive and finite."
                );
            }

            if (maximumIterations < 0) {
                throw new MatrixValidationException(
                        "Iteration limit cannot be negative."
                );
            }

            this.tolerance = tolerance;
            this.maximumIterations = maximumIterations;
        }

        public double tolerance() {
            return tolerance;
        }

        public int maximumIterations() {
            return maximumIterations;
        }

        public static NumericalPolicy standard() {
            return new NumericalPolicy(1e-12, 10000);
        }
    }

    public static final class MatrixOperations {

        private MatrixOperations() {}

        public static double[][] identity(int n) {
            double[][] result = new double[n][n];

            for (int i = 0; i < n; i++) {
                result[i][i] = 1.0;
            }

            return result;
        }

        public static double[][] multiply(
                double[][] a,
                double[][] b
        ) {
            int n = a.length;
            double[][] result = new double[n][n];

            for (int i = 0; i < n; i++) {
                for (int k = 0; k < n; k++) {
                    for (int j = 0; j < n; j++) {
                        result[i][j] += a[i][k] * b[k][j];
                    }
                }
            }

            return result;
        }

        public static double norm(List<Double> vector) {
            double sum = 0.0;

            for (double value : vector) {
                sum += value * value;
            }

            return Math.sqrt(sum);
        }

        public static List<Double> normalize(
                List<Double> vector
        ) {
            double length = norm(vector);

            if (length < EPSILON) {
                throw new SpectralComputationException(
                        "Cannot normalize zero vector."
                );
            }

            return vector.stream()
                    .map(value -> value / length)
                    .toList();
        }

        public static double residual(
                Matrix matrix,
                double eigenvalue,
                List<Double> vector
        ) {
            List<Double> av = matrix.multiplyVector(vector);

            double sum = 0.0;

            for (int i = 0; i < vector.size(); i++) {
                double difference =
                        av.get(i) - eigenvalue * vector.get(i);

                sum += difference * difference;
            }

            return Math.sqrt(sum);
        }
    }

    public static final class CharacteristicPolynomialService {

        public List<Double> calculate(Matrix matrix) {
            int n = matrix.size();

            double[][] a = matrix.copyValues();
            double[][] b = MatrixOperations.identity(n);

            List<Double> coefficients = new ArrayList<>();
            coefficients.add(1.0);

            for (int k = 1; k <= n; k++) {
                double[][] product =
                        MatrixOperations.multiply(a, b);

                double trace = 0.0;

                for (int i = 0; i < n; i++) {
                    trace += product[i][i];
                }

                double coefficient = -trace / k;

                coefficients.add(coefficient);

                for (int i = 0; i < n; i++) {
                    product[i][i] += coefficient;
                }

                b = product;
            }

            return coefficients;
        }
    }

    public record Decomposition(
            List<Double> eigenvalues,
            double[][] eigenvectors,
            int iterations
    ) {}

    public static final class JacobiSolver {

        public Decomposition solve(
                Matrix matrix,
                NumericalPolicy policy
        ) {
            if (
                    matrix.classification() !=
                    MatrixClassification.SYMMETRIC
            ) {
                throw new MatrixValidationException(
                        "Jacobi solver requires a symmetric matrix."
                );
            }

            int n = matrix.size();

            double[][] a = matrix.copyValues();
            double[][] vectors = MatrixOperations.identity(n);

            if (n == 1) {
                return new Decomposition(
                        List.of(a[0][0]),
                        vectors,
                        0
                );
            }

            for (
                    int iteration = 0;
                    iteration <= policy.maximumIterations();
                    iteration++
            ) {
                int p = 0;
                int q = 1;
                double maximum = Math.abs(a[p][q]);

                for (int i = 0; i < n; i++) {
                    for (int j = i + 1; j < n; j++) {
                        double candidate = Math.abs(a[i][j]);

                        if (candidate > maximum) {
                            maximum = candidate;
                            p = i;
                            q = j;
                        }
                    }
                }

                if (maximum <= policy.tolerance()) {
                    List<Integer> order =
                            new ArrayList<>();

                    for (int i = 0; i < n; i++) {
                        order.add(i);
                    }

                    order.sort(
                            Comparator.comparingDouble(
                                    (Integer i) -> a[i][i]
                            ).reversed()
                    );

                    List<Double> eigenvalues =
                            order.stream()
                                    .map(i -> a[i][i])
                                    .toList();

                    double[][] sortedVectors =
                            new double[n][n];

                    for (int i = 0; i < n; i++) {
                        for (int j = 0; j < n; j++) {
                            sortedVectors[i][j] =
                                    vectors[i][order.get(j)];
                        }
                    }

                    return new Decomposition(
                            eigenvalues,
                            sortedVectors,
                            iteration
                    );
                }

                if (
                        iteration ==
                        policy.maximumIterations()
                ) {
                    break;
                }

                double tau =
                        (a[q][q] - a[p][p]) /
                        (2.0 * a[p][q]);

                double t =
                        Math.copySign(1.0, tau) /
                        (
                                Math.abs(tau) +
                                Math.sqrt(1.0 + tau * tau)
                        );

                double c = 1.0 / Math.sqrt(1.0 + t * t);
                double s = t * c;

                double app = a[p][p];
                double aqq = a[q][q];
                double apq = a[p][q];

                a[p][p] = app - t * apq;
                a[q][q] = aqq + t * apq;
                a[p][q] = 0.0;
                a[q][p] = 0.0;

                for (int k = 0; k < n; k++) {
                    if (k != p && k != q) {
                        double akp = a[k][p];
                        double akq = a[k][q];

                        a[k][p] = c * akp - s * akq;
                        a[p][k] = a[k][p];

                        a[k][q] = s * akp + c * akq;
                        a[q][k] = a[k][q];
                    }

                    double vkp = vectors[k][p];
                    double vkq = vectors[k][q];

                    vectors[k][p] = c * vkp - s * vkq;
                    vectors[k][q] = s * vkp + c * vkq;
                }
            }

            throw new SpectralComputationException(
                    "Jacobi solver did not converge."
            );
        }
    }

    public static final class EigenspaceService {

        public List<List<Double>> calculate(
                Matrix matrix,
                double eigenvalue
        ) {
            int n = matrix.size();

            double[][] shifted = matrix.copyValues();

            for (int i = 0; i < n; i++) {
                shifted[i][i] -= eigenvalue;
            }

            return nullspace(shifted);
        }

        private List<List<Double>> nullspace(double[][] input) {
            int rows = input.length;
            int cols = input[0].length;

            double[][] a = new double[rows][cols];

            for (int i = 0; i < rows; i++) {
                a[i] = input[i].clone();
            }

            List<Integer> pivots = new ArrayList<>();
            int pivotRow = 0;

            for (int col = 0; col < cols; col++) {
                if (pivotRow >= rows) {
                    break;
                }

                int selected = pivotRow;

                for (int r = pivotRow + 1; r < rows; r++) {
                    if (
                            Math.abs(a[r][col]) >
                            Math.abs(a[selected][col])
                    ) {
                        selected = r;
                    }
                }

                if (Math.abs(a[selected][col]) <= 1e-9) {
                    continue;
                }

                double[] temporary = a[pivotRow];
                a[pivotRow] = a[selected];
                a[selected] = temporary;

                double divisor = a[pivotRow][col];

                for (int j = 0; j < cols; j++) {
                    a[pivotRow][j] /= divisor;
                }

                for (int r = 0; r < rows; r++) {
                    if (r == pivotRow) {
                        continue;
                    }

                    double factor = a[r][col];

                    for (int j = 0; j < cols; j++) {
                        a[r][j] -= factor * a[pivotRow][j];
                    }
                }

                pivots.add(col);
                pivotRow++;
            }

            List<List<Double>> basis = new ArrayList<>();

            for (int free = 0; free < cols; free++) {
                if (pivots.contains(free)) {
                    continue;
                }

                double[] vector = new double[cols];
                vector[free] = 1.0;

                for (int row = 0; row < pivots.size(); row++) {
                    vector[pivots.get(row)] =
                            -a[row][free];
                }

                List<Double> values = Arrays.stream(vector)
                        .boxed()
                        .toList();

                basis.add(
                        MatrixOperations.normalize(values)
                );
            }

            return basis;
        }
    }

    public static final class SpectralAnalysisService {

        private final CharacteristicPolynomialService polynomialService;
        private final JacobiSolver solver;
        private final EigenspaceService eigenspaceService;
        private final NumericalPolicy policy;

        public SpectralAnalysisService(
                NumericalPolicy policy
        ) {
            this.policy = Objects.requireNonNull(policy);

            polynomialService =
                    new CharacteristicPolynomialService();

            solver = new JacobiSolver();
            eigenspaceService = new EigenspaceService();
        }

        public AnalysisResult analyze(
                String name,
                Matrix matrix
        ) {
            if (name == null || name.isBlank()) {
                throw new MatrixValidationException(
                        "Analysis name is required."
                );
            }

            if (
                    matrix.classification() !=
                    MatrixClassification.SYMMETRIC
            ) {
                throw new MatrixValidationException(
                        "Only symmetric matrices are supported."
                );
            }

            List<Double> coefficients =
                    polynomialService.calculate(matrix);

            Decomposition decomposition =
                    solver.solve(matrix, policy);

            List<EigenPair> pairs = new ArrayList<>();

            for (int col = 0;
                 col < matrix.size();
                 col++) {

                List<Double> vector = new ArrayList<>();

                for (int row = 0;
                     row < matrix.size();
                     row++) {

                    vector.add(
                            decomposition.eigenvectors()[row][col]
                    );
                }

                vector = MatrixOperations.normalize(vector);

                double error = MatrixOperations.residual(
                        matrix,
                        decomposition.eigenvalues().get(col),
                        vector
                );

                pairs.add(
                        new EigenPair(
                                decomposition.eigenvalues().get(col),
                                vector,
                                error
                        )
                );
            }

            List<EigenvalueGroup> groups = new ArrayList<>();

            for (double eigenvalue : decomposition.eigenvalues()) {
                boolean exists = groups.stream().anyMatch(
                        group ->
                                Math.abs(
                                        group.representative() -
                                        eigenvalue
                                ) <= 1e-8
                );

                if (exists) {
                    continue;
                }

                int algebraicMultiplicity = (int)
                        decomposition.eigenvalues()
                                .stream()
                                .filter(
                                        value ->
                                                Math.abs(
                                                        value - eigenvalue
                                                ) <= 1e-8
                                )
                                .count();

                List<List<Double>> basis =
                        eigenspaceService.calculate(
                                matrix,
                                eigenvalue
                        );

                groups.add(
                        new EigenvalueGroup(
                                eigenvalue,
                                algebraicMultiplicity,
                                basis.size(),
                                basis
                        )
                );
            }

            return new AnalysisResult(
                    name,
                    coefficients,
                    decomposition.eigenvalues(),
                    pairs,
                    groups,
                    decomposition.iterations(),
                    AnalysisStatus.COMPLETED
            );
        }
    }

    private static void printResult(AnalysisResult result) {
        System.out.println("\n==================================");
        System.out.println(result.analysisName());
        System.out.println("==================================");

        System.out.println(
                "Characteristic coefficients: " +
                result.characteristicCoefficients()
        );

        System.out.println("\nEigenpairs:");

        for (EigenPair pair : result.eigenpairs()) {
            System.out.println(
                    "Eigenvalue: " + pair.eigenvalue()
            );

            System.out.println(
                    "Eigenvector: " + pair.eigenvector()
            );

            System.out.println(
                    "Residual: " + pair.residual()
            );
        }

        System.out.println("\nEigenspaces:");

        for (EigenvalueGroup group : result.eigenspaces()) {
            System.out.println(
                    "Eigenvalue: " + group.representative()
            );

            System.out.println(
                    "Algebraic multiplicity: " +
                    group.algebraicMultiplicity()
            );

            System.out.println(
                    "Geometric multiplicity: " +
                    group.geometricMultiplicity()
            );

            System.out.println("Basis: " + group.basis());
        }

        System.out.println(
                "Iterations: " + result.iterations()
        );

        System.out.println("Status: " + result.status());
    }

    private static void runTests(
            SpectralAnalysisService service
    ) {
        Matrix matrix = new Matrix(new double[][]{
                {4, 1},
                {1, 3}
        });

        AnalysisResult result = service.analyze(
                "Two-dimensional validation",
                matrix
        );

        if (result.eigenpairs().size() != 2) {
            throw new AssertionError("Eigenpair count failed.");
        }

        double sum = result.eigenvalues()
                .stream()
                .mapToDouble(Double::doubleValue)
                .sum();

        double product = result.eigenvalues().stream()
                .reduce(1.0, (a, b) -> a * b);

        if (Math.abs(sum - 7.0) > 1e-8) {
            throw new AssertionError("Trace validation failed.");
        }

        if (Math.abs(product - 11.0) > 1e-8) {
            throw new AssertionError(
                    "Determinant validation failed."
            );
        }

        for (EigenPair pair : result.eigenpairs()) {
            if (pair.residual() > 1e-8) {
                throw new AssertionError(
                        "Residual validation failed."
                );
            }
        }

        Matrix repeated = new Matrix(new double[][]{
                {5, 0, 0},
                {0, 5, 0},
                {0, 0, 2}
        });

        AnalysisResult repeatedResult = service.analyze(
                "Repeated eigenvalues",
                repeated
        );

        EigenvalueGroup group = repeatedResult.eigenspaces()
                .stream()
                .filter(g -> Math.abs(g.representative() - 5) < 1e-8)
                .findFirst()
                .orElseThrow();

        if (
                group.algebraicMultiplicity() != 2 ||
                group.geometricMultiplicity() != 2
        ) {
            throw new AssertionError(
                    "Multiplicity validation failed."
            );
        }

        boolean invalidRejected = false;

        try {
            new Matrix(new double[][]{
                    {1, 2},
                    {3}
            });
        } catch (MatrixValidationException exception) {
            invalidRejected = true;
        }

        if (!invalidRejected) {
            throw new AssertionError(
                    "Invalid matrix was accepted."
            );
        }

        boolean nonsymmetricRejected = false;

        try {
            service.analyze(
                    "Invalid symmetry",
                    new Matrix(new double[][]{
                            {1, 2},
                            {3, 4}
                    })
            );
        } catch (MatrixValidationException exception) {
            nonsymmetricRejected = true;
        }

        if (!nonsymmetricRejected) {
            throw new AssertionError(
                    "Non-symmetric matrix was accepted."
            );
        }

        System.out.println("\nAll Java 17 tests passed.");
    }

    public static void main(String[] args) {
        try {
            SpectralAnalysisService service =
                    new SpectralAnalysisService(
                            NumericalPolicy.standard()
                    );

            List<Matrix> matrices = List.of(
                    new Matrix(new double[][]{
                            {4, 1},
                            {1, 3}
                    }),
                    new Matrix(new double[][]{
                            {5, 0, 0},
                            {0, 5, 0},
                            {0, 0, 2}
                    }),
                    new Matrix(new double[][]{
                            {4, 1, 0},
                            {1, 3, 1},
                            {0, 1, 2}
                    }),
                    new Matrix(new double[][]{
                            {1, 0, 0},
                            {0, 1, 0},
                            {0, 0, 1}
                    })
            );

            List<String> names = List.of(
                    "Two-dimensional matrix",
                    "Repeated eigenvalue matrix",
                    "Three-dimensional matrix",
                    "Identity matrix"
            );

            for (int i = 0; i < matrices.size(); i++) {
                printResult(
                        service.analyze(
                                names.get(i),
                                matrices.get(i)
                        )
                );
            }

            runTests(service);

        } catch (RuntimeException exception) {
            System.err.println(
                    "Analysis failed: " + exception.getMessage()
            );

            System.exit(1);
        }
    }
}
