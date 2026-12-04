import java.util.ArrayList;
import java.util.Collections;
import java.util.HashSet;
import java.util.List;
import java.util.Objects;
import java.util.Set;

/**
 * Linear Transformation Enterprise Analysis System.
 *
 * Java 17 implementation featuring:
 * - Immutable domain objects
 * - Matrix transformations
 * - Kernel and image calculations
 * - Rank-nullity verification
 * - Transformation composition
 * - Validation and service-layer operations
 */

public class LinearTransformationSystem {

    private static final double EPSILON = 1e-10;

    public static class LinearAlgebraException extends RuntimeException {
        public LinearAlgebraException(String message) {
            super(message);
        }
    }

    public enum TransformationCategory {
        PROJECTION,
        ROTATION,
        SCALING,
        REFLECTION,
        GENERAL
    }

    public enum AnalysisStatus {
        VALID,
        INVALID_DIMENSIONS,
        NUMERICAL_FAILURE
    }

    public record Vector(List<Double> values) {

        public Vector {
            Objects.requireNonNull(values, "Vector values required.");

            if (values.isEmpty()) {
                throw new LinearAlgebraException(
                    "Vector cannot be empty."
                );
            }

            values = List.copyOf(values);

            for (double value : values) {
                if (!Double.isFinite(value)) {
                    throw new LinearAlgebraException(
                        "Vector values must be finite."
                    );
                }
            }
        }

        public static Vector of(double... values) {
            List<Double> list = new ArrayList<>();

            for (double value : values) {
                list.add(value);
            }

            return new Vector(list);
        }

        public int dimension() {
            return values.size();
        }
    }

    public static final class Matrix {

        private final double[][] data;
        private final int rows;
        private final int columns;

        public Matrix(double[][] input) {
            Objects.requireNonNull(input, "Matrix is required.");

            if (input.length == 0 || input[0].length == 0) {
                throw new LinearAlgebraException(
                    "Matrix dimensions must be positive."
                );
            }

            rows = input.length;
            columns = input[0].length;

            data = new double[rows][columns];

            for (int i = 0; i < rows; i++) {
                if (input[i].length != columns) {
                    throw new LinearAlgebraException(
                        "Matrix must be rectangular."
                    );
                }

                for (int j = 0; j < columns; j++) {
                    if (!Double.isFinite(input[i][j])) {
                        throw new LinearAlgebraException(
                            "Matrix entries must be finite."
                        );
                    }

                    data[i][j] = input[i][j];
                }
            }
        }

        public int rows() {
            return rows;
        }

        public int columns() {
            return columns;
        }

        public static Matrix identity(int n) {
            if (n <= 0) {
                throw new LinearAlgebraException(
                    "Identity dimension must be positive."
                );
            }

            double[][] result = new double[n][n];

            for (int i = 0; i < n; i++) {
                result[i][i] = 1.0;
            }

            return new Matrix(result);
        }

        public Vector apply(Vector vector) {
            if (vector.dimension() != columns) {
                throw new LinearAlgebraException(
                    "Input vector dimension is incompatible."
                );
            }

            List<Double> result = new ArrayList<>();

            for (int i = 0; i < rows; i++) {
                double sum = 0.0;

                for (int j = 0; j < columns; j++) {
                    sum += data[i][j] * vector.values().get(j);
                }

                result.add(sum);
            }

            return new Vector(result);
        }

        public Matrix multiply(Matrix other) {
            if (columns != other.rows) {
                throw new LinearAlgebraException(
                    "Incompatible matrix multiplication."
                );
            }

            double[][] result =
                new double[rows][other.columns];

            for (int i = 0; i < rows; i++) {
                for (int k = 0; k < columns; k++) {
                    for (int j = 0; j < other.columns; j++) {
                        result[i][j] += data[i][k] * other.data[k][j];
                    }
                }
            }

            return new Matrix(result);
        }

        public Matrix transpose() {
            double[][] result = new double[columns][rows];

            for (int i = 0; i < rows; i++) {
                for (int j = 0; j < columns; j++) {
                    result[j][i] = data[i][j];
                }
            }

            return new Matrix(result);
        }

        private record Reduction(
            double[][] matrix,
            List<Integer> pivots
        ) {}

        private Reduction reduce() {
            double[][] a = new double[rows][columns];

            for (int i = 0; i < rows; i++) {
                a[i] = data[i].clone();
            }

            List<Integer> pivots = new ArrayList<>();
            int pivotRow = 0;

            for (int col = 0;
                 col < columns && pivotRow < rows;
                 col++) {

                int selected = pivotRow;

                for (int row = pivotRow + 1; row < rows; row++) {
                    if (Math.abs(a[row][col]) >
                        Math.abs(a[selected][col])) {
                        selected = row;
                    }
                }

                if (Math.abs(a[selected][col]) < EPSILON) {
                    continue;
                }

                double[] temp = a[pivotRow];
                a[pivotRow] = a[selected];
                a[selected] = temp;

                double pivot = a[pivotRow][col];

                for (int j = 0; j < columns; j++) {
                    a[pivotRow][j] /= pivot;
                }

                for (int row = 0; row < rows; row++) {
                    if (row == pivotRow) continue;

                    double factor = a[row][col];

                    for (int j = 0; j < columns; j++) {
                        a[row][j] -= factor * a[pivotRow][j];
                    }
                }

                for (int j = 0; j < columns; j++) {
                    if (Math.abs(a[pivotRow][j]) < EPSILON) {
                        a[pivotRow][j] = 0.0;
                    }
                }

                pivots.add(col);
                pivotRow++;
            }

            return new Reduction(a, List.copyOf(pivots));
        }

        public int rank() {
            return reduce().pivots().size();
        }

        public List<Vector> kernelBasis() {
            Reduction reduction = reduce();

            Set<Integer> pivotSet =
                new HashSet<>(reduction.pivots());

            List<Vector> basis = new ArrayList<>();

            for (int freeColumn = 0;
                 freeColumn < columns;
                 freeColumn++) {

                if (pivotSet.contains(freeColumn)) continue;

                double[] vector = new double[columns];
                vector[freeColumn] = 1.0;

                for (int row = 0;
                     row < reduction.pivots().size();
                     row++) {

                    int pivotColumn =
                        reduction.pivots().get(row);

                    vector[pivotColumn] =
                        -reduction.matrix()[row][freeColumn];
                }

                List<Double> values = new ArrayList<>();

                for (double value : vector) {
                    values.add(
                        Math.abs(value) < EPSILON ? 0.0 : value
                    );
                }

                basis.add(new Vector(values));
            }

            return List.copyOf(basis);
        }

        public List<Vector> imageBasis() {
            Reduction reduction = reduce();

            List<Vector> basis = new ArrayList<>();

            // Use original matrix columns corresponding to pivots.
            for (int pivot : reduction.pivots()) {
                List<Double> column = new ArrayList<>();

                for (int i = 0; i < rows; i++) {
                    column.add(data[i][pivot]);
                }

                basis.add(new Vector(column));
            }

            return List.copyOf(basis);
        }

        public double[][] toArray() {
            double[][] copy = new double[rows][columns];

            for (int i = 0; i < rows; i++) {
                copy[i] = data[i].clone();
            }

            return copy;
        }

        public void display() {
            for (double[] row : data) {
                System.out.print("[ ");

                for (double value : row) {
                    System.out.printf("%9.3f ", value);
                }

                System.out.println("]");
            }
        }
    }

    public record Transformation(
        String id,
        String name,
        String domain,
        String codomain,
        TransformationCategory category,
        Matrix matrix
    ) {
        public Transformation {
            if (id == null || id.isBlank() ||
                name == null || name.isBlank()) {
                throw new LinearAlgebraException(
                    "Transformation identity and name are required."
                );
            }

            Objects.requireNonNull(domain);
            Objects.requireNonNull(codomain);
            Objects.requireNonNull(category);
            Objects.requireNonNull(matrix);
        }
    }

    public record AnalysisReport(
        String transformationId,
        int domainDimension,
        int codomainDimension,
        int rank,
        int nullity,
        List<Vector> kernelBasis,
        List<Vector> imageBasis,
        AnalysisStatus status
    ) {
        public AnalysisReport {
            kernelBasis = List.copyOf(kernelBasis);
            imageBasis = List.copyOf(imageBasis);
        }

        public boolean rankNullityValid() {
            return rank + nullity == domainDimension;
        }

        public boolean injective() {
            return nullity == 0;
        }

        public boolean surjective() {
            return rank == codomainDimension;
        }
    }

    public static final class TransformationRegistry {

        private final java.util.Map<String, Transformation> records =
            new java.util.HashMap<>();

        public void register(Transformation transformation) {
            Objects.requireNonNull(transformation);

            if (records.containsKey(transformation.id())) {
                throw new LinearAlgebraException(
                    "Transformation ID already registered."
                );
            }

            records.put(transformation.id(), transformation);
        }

        public Transformation find(String id) {
            Transformation transformation = records.get(id);

            if (transformation == null) {
                throw new LinearAlgebraException(
                    "Transformation not found: " + id
                );
            }

            return transformation;
        }

        public List<Transformation> all() {
            return records.values().stream()
                .sorted(java.util.Comparator.comparing(
                    Transformation::id
                ))
                .toList();
        }
    }

    public static final class AnalysisService {

        public AnalysisReport analyze(Transformation transformation) {
            Matrix matrix = transformation.matrix();

            int rank = matrix.rank();
            List<Vector> kernel = matrix.kernelBasis();
            List<Vector> image = matrix.imageBasis();

            int nullity = kernel.size();

            AnalysisReport report = new AnalysisReport(
                transformation.id(),
                matrix.columns(),
                matrix.rows(),
                rank,
                nullity,
                kernel,
                image,
                AnalysisStatus.VALID
            );

            if (!report.rankNullityValid()) {
                throw new LinearAlgebraException(
                    "Rank-nullity invariant violated."
                );
            }

            return report;
        }

        public Vector execute(
            Transformation transformation,
            Vector input
        ) {
            return transformation.matrix().apply(input);
        }

        public Transformation compose(
            String id,
            String name,
            Transformation first,
            Transformation second
        ) {
            if (!first.codomain().equals(second.domain())) {
                throw new LinearAlgebraException(
                    "Transformation spaces do not match."
                );
            }

            // Applying first, then second gives M2 * M1.
            Matrix composed =
                second.matrix().multiply(first.matrix());

            return new Transformation(
                id,
                name,
                first.domain(),
                second.codomain(),
                TransformationCategory.GENERAL,
                composed
            );
        }
    }

    private static Transformation createProjection() {
        return new Transformation(
            "TRANS-001",
            "Projection onto XY plane",
            "R3",
            "R3",
            TransformationCategory.PROJECTION,
            new Matrix(new double[][] {
                {1, 0, 0},
                {0, 1, 0},
                {0, 0, 0}
            })
        );
    }

    private static void demonstrateProjection(
        AnalysisService service,
        Transformation transformation
    ) {
        System.out.println("\n=== 1. Projection ===");

        transformation.matrix().display();

        Vector input = Vector.of(3, 4, 5);

        System.out.println("Input: " + input);
        System.out.println(
            "Output: " + service.execute(transformation, input)
        );

        AnalysisReport report = service.analyze(transformation);

        System.out.println("Rank: " + report.rank());
        System.out.println("Nullity: " + report.nullity());
        System.out.println("Kernel: " + report.kernelBasis());
        System.out.println("Image: " + report.imageBasis());
        System.out.println(
            "Rank-nullity: " + report.rankNullityValid()
        );

        System.out.println("Injective: " + report.injective());
        System.out.println("Surjective: " + report.surjective());
    }

    private static void demonstrateComposition(
        AnalysisService service
    ) {
        System.out.println("\n=== 2. Composition ===");

        Transformation scaling = new Transformation(
            "TRANS-002",
            "Scaling",
            "R2",
            "R2",
            TransformationCategory.SCALING,
            new Matrix(new double[][] {
                {2, 0},
                {0, 3}
            })
        );

        Transformation rotation = new Transformation(
            "TRANS-003",
            "Quarter-turn rotation",
            "R2",
            "R2",
            TransformationCategory.ROTATION,
            new Matrix(new double[][] {
                {0, -1},
                {1, 0}
            })
        );

        Transformation composition = service.compose(
            "TRANS-004",
            "Scaling followed by rotation",
            scaling,
            rotation
        );

        Vector input = Vector.of(1, 2);

        System.out.println(
            "Sequential result: " +
            service.execute(
                rotation,
                service.execute(scaling, input)
            )
        );

        System.out.println(
            "Composed result: " +
            service.execute(composition, input)
        );
    }

    private static void demonstrateRectangularMatrix(
        AnalysisService service
    ) {
        System.out.println("\n=== 3. Rectangular Transformation ===");

        Transformation transformation = new Transformation(
            "TRANS-005",
            "Dependent-row transformation",
            "R3",
            "R2",
            TransformationCategory.GENERAL,
            new Matrix(new double[][] {
                {1, 2, 3},
                {2, 4, 6}
            })
        );

        AnalysisReport report = service.analyze(transformation);

        System.out.println("Rank: " + report.rank());
        System.out.println("Nullity: " + report.nullity());
        System.out.println("Kernel: " + report.kernelBasis());
        System.out.println("Image: " + report.imageBasis());
    }

    private static void demonstrateEdgeCases(
        AnalysisService service
    ) {
        System.out.println("\n=== 4. Edge Cases ===");

        Transformation zero = new Transformation(
            "TRANS-006",
            "Zero transformation",
            "R3",
            "R2",
            TransformationCategory.GENERAL,
            new Matrix(new double[][] {
                {0, 0, 0},
                {0, 0, 0}
            })
        );

        AnalysisReport zeroReport = service.analyze(zero);

        System.out.println("Zero rank: " + zeroReport.rank());
        System.out.println("Zero nullity: " + zeroReport.nullity());

        Transformation identity = new Transformation(
            "TRANS-007",
            "Identity transformation",
            "R2",
            "R2",
            TransformationCategory.GENERAL,
            Matrix.identity(2)
        );

        AnalysisReport identityReport = service.analyze(identity);

        System.out.println("Identity rank: " + identityReport.rank());
        System.out.println(
            "Identity nullity: " + identityReport.nullity()
        );

        try {
            service.execute(zero, Vector.of(1, 2));
        } catch (LinearAlgebraException exception) {
            System.out.println(
                "Expected validation failure: " + exception.getMessage()
            );
        }
    }

    private static void runTests(AnalysisService service) {
        Transformation transformation = createProjection();

        AnalysisReport report = service.analyze(transformation);

        assert report.rank() == 2;
        assert report.nullity() == 1;
        assert report.rankNullityValid();

        Matrix matrix = new Matrix(new double[][] {
            {1, 2, 3},
            {2, 4, 6}
        });

        assert matrix.rank() == 1;
        assert matrix.kernelBasis().size() == 2;

        assert Matrix.identity(4).rank() == 4;

        Matrix zero = new Matrix(new double[][] {
            {0, 0},
            {0, 0}
        });

        assert zero.rank() == 0;
        assert zero.kernelBasis().size() == 2;

        System.out.println("\nAll automated tests passed.");
    }

    public static void main(String[] args) {
        try {
            System.out.println(
                "LINEAR TRANSFORMATION ENTERPRISE SYSTEM"
            );

            TransformationRegistry registry =
                new TransformationRegistry();

            AnalysisService service = new AnalysisService();

            Transformation projection = createProjection();

            registry.register(projection);

            demonstrateProjection(service, projection);
            demonstrateComposition(service);
            demonstrateRectangularMatrix(service);
            demonstrateEdgeCases(service);

            System.out.println("\n=== 5. Registry ===");

            registry.all().forEach(item ->
                System.out.println(
                    item.id() + ": " + item.name()
                )
            );

            runTests(service);

        } catch (LinearAlgebraException exception) {
            System.err.println(
                "Domain failure: " + exception.getMessage()
            );

            System.exitCode = 1;
        }
    }
}
