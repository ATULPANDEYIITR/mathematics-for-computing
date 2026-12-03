import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Objects;

/*
 * Vector Spaces: Enterprise Linear Algebra Model
 * Java 17
 *
 * Demonstrates immutable domain types, matrix elimination,
 * basis extraction, span membership and service-level validation.
 */

public class VectorSpaces {

    private static final double EPSILON = 1e-10;

    public static final class VectorException extends RuntimeException {
        public VectorException(String message) {
            super(message);
        }
    }

    public record Vector(List<Double> coordinates) {

        public Vector {
            Objects.requireNonNull(coordinates, "Coordinates required.");

            if (coordinates.isEmpty()) {
                throw new VectorException("Vector cannot be empty.");
            }

            coordinates = List.copyOf(coordinates);

            if (coordinates.stream().anyMatch(
                    value -> value == null || !Double.isFinite(value))) {
                throw new VectorException("Coordinates must be finite.");
            }
        }

        public int dimension() {
            return coordinates.size();
        }

        public void validateCompatible(Vector other) {
            if (other == null || dimension() != other.dimension()) {
                throw new VectorException("Vector dimensions differ.");
            }
        }

        public Vector add(Vector other) {
            validateCompatible(other);

            List<Double> result = new ArrayList<>();

            for (int i = 0; i < dimension(); i++) {
                result.add(coordinates.get(i) + other.coordinates.get(i));
            }

            return new Vector(result);
        }

        public Vector subtract(Vector other) {
            validateCompatible(other);

            List<Double> result = new ArrayList<>();

            for (int i = 0; i < dimension(); i++) {
                result.add(coordinates.get(i) - other.coordinates.get(i));
            }

            return new Vector(result);
        }

        public Vector scale(double scalar) {
            if (!Double.isFinite(scalar)) {
                throw new VectorException("Scalar must be finite.");
            }

            return new Vector(
                    coordinates.stream()
                            .map(value -> value * scalar)
                            .toList()
            );
        }

        public double dot(Vector other) {
            validateCompatible(other);

            double result = 0;

            for (int i = 0; i < dimension(); i++) {
                result += coordinates.get(i) * other.coordinates.get(i);
            }

            return result;
        }

        public boolean isZero() {
            return coordinates.stream()
                    .allMatch(value -> Math.abs(value) <= EPSILON);
        }

        @Override
        public String toString() {
            return coordinates.toString();
        }
    }

    public record EliminationResult(
            List<List<Double>> matrix,
            List<Integer> pivots
    ) {
        public EliminationResult {
            matrix = matrix.stream()
                    .map(List::copyOf)
                    .toList();

            pivots = List.copyOf(pivots);
        }
    }

    public static final class MatrixOperations {

        private MatrixOperations() {}

        public static List<List<Double>> fromColumns(
                List<Vector> vectors
        ) {
            if (vectors.isEmpty()) {
                return List.of();
            }

            int dimension = vectors.getFirst().dimension();

            if (vectors.stream().anyMatch(
                    vector -> vector.dimension() != dimension)) {
                throw new VectorException("Inconsistent dimensions.");
            }

            List<List<Double>> matrix = new ArrayList<>();

            for (int row = 0; row < dimension; row++) {
                List<Double> values = new ArrayList<>();

                for (Vector vector : vectors) {
                    values.add(vector.coordinates().get(row));
                }

                matrix.add(values);
            }

            return matrix;
        }

        public static EliminationResult rref(
                List<List<Double>> input
        ) {
            if (input.isEmpty()) {
                return new EliminationResult(List.of(), List.of());
            }

            List<List<Double>> matrix = new ArrayList<>();

            int width = input.getFirst().size();

            for (List<Double> row : input) {
                if (row.size() != width ||
                        row.stream().anyMatch(
                                value -> !Double.isFinite(value))) {
                    throw new VectorException("Invalid matrix.");
                }

                matrix.add(new ArrayList<>(row));
            }

            int pivotRow = 0;
            List<Integer> pivots = new ArrayList<>();

            for (int column = 0; column < width; column++) {
                int selected = pivotRow;

                for (int row = pivotRow; row < matrix.size(); row++) {
                    if (Math.abs(matrix.get(row).get(column)) >
                            Math.abs(matrix.get(selected).get(column))) {
                        selected = row;
                    }
                }

                if (pivotRow >= matrix.size() ||
                        Math.abs(matrix.get(selected).get(column)) <= EPSILON) {
                    continue;
                }

                Collections.swap(matrix, pivotRow, selected);

                double pivot = matrix.get(pivotRow).get(column);

                for (int c = 0; c < width; c++) {
                    matrix.get(pivotRow).set(
                            c,
                            matrix.get(pivotRow).get(c) / pivot
                    );
                }

                for (int row = 0; row < matrix.size(); row++) {
                    if (row == pivotRow) continue;

                    double factor = matrix.get(row).get(column);

                    for (int c = 0; c < width; c++) {
                        matrix.get(row).set(
                                c,
                                matrix.get(row).get(c) -
                                        factor * matrix.get(pivotRow).get(c)
                        );
                    }
                }

                pivots.add(column);
                pivotRow++;

                if (pivotRow == matrix.size()) break;
            }

            return new EliminationResult(matrix, pivots);
        }

        public static int rank(List<Vector> vectors) {
            if (vectors.isEmpty()) return 0;

            return rref(fromColumns(vectors)).pivots().size();
        }
    }

    public static final class IndependencePolicy {

        public boolean evaluate(List<Vector> vectors) {
            return vectors.isEmpty() ||
                    MatrixOperations.rank(vectors) == vectors.size();
        }
    }

    public static final class SpanService {

        public boolean contains(
                List<Vector> generators,
                Vector target
        ) {
            Objects.requireNonNull(target);

            if (generators.isEmpty()) {
                return target.isZero();
            }

            int dimension = generators.getFirst().dimension();

            if (target.dimension() != dimension) {
                throw new VectorException("Target dimension mismatch.");
            }

            List<Vector> extended = new ArrayList<>(generators);
            extended.add(target);

            return MatrixOperations.rank(generators) ==
                    MatrixOperations.rank(extended);
        }

        public List<Vector> extractBasis(List<Vector> generators) {
            if (generators.isEmpty()) return List.of();

            List<Vector> basis = new ArrayList<>();
            int currentRank = 0;

            for (Vector candidate : generators) {
                List<Vector> extended = new ArrayList<>(basis);
                extended.add(candidate);

                int newRank = MatrixOperations.rank(extended);

                if (newRank > currentRank) {
                    basis.add(candidate);
                    currentRank = newRank;
                }
            }

            return List.copyOf(basis);
        }

        public Vector coordinates(
                List<Vector> basis,
                Vector target
        ) {
            IndependencePolicy policy = new IndependencePolicy();

            if (basis.isEmpty()) {
                if (target.isZero()) {
                    throw new VectorException(
                            "Zero vector has no nonempty coordinate tuple."
                    );
                }

                throw new VectorException("Empty basis cannot span target.");
            }

            if (!policy.evaluate(basis)) {
                throw new VectorException("Basis must be independent.");
            }

            if (!contains(basis, target)) {
                throw new VectorException("Target outside basis span.");
            }

            List<List<Double>> matrix =
                    MatrixOperations.fromColumns(basis);

            List<List<Double>> augmented = new ArrayList<>();

            for (int row = 0; row < matrix.size(); row++) {
                List<Double> values = new ArrayList<>(matrix.get(row));
                values.add(target.coordinates().get(row));
                augmented.add(values);
            }

            EliminationResult result = MatrixOperations.rref(augmented);

            List<Double> coefficients = new ArrayList<>(
                    Collections.nCopies(basis.size(), 0.0)
            );

            for (int row = 0; row < result.pivots().size(); row++) {
                int pivot = result.pivots().get(row);

                if (pivot < basis.size()) {
                    coefficients.set(
                            pivot,
                            result.matrix().get(row)
                                    .get(basis.size())
                    );
                }
            }

            return new Vector(coefficients);
        }
    }

    public record VectorSpace(
            String name,
            int ambientDimension,
            List<Vector> generators
    ) {

        public VectorSpace {
            if (name == null || name.isBlank()) {
                throw new VectorException("Space name is required.");
            }

            if (ambientDimension <= 0) {
                throw new VectorException("Invalid ambient dimension.");
            }

            generators = List.copyOf(generators);

            if (generators.stream().anyMatch(
                    vector -> vector.dimension() != ambientDimension)) {
                throw new VectorException("Generator dimension mismatch.");
            }
        }

        public int dimension() {
            return MatrixOperations.rank(generators);
        }

        public boolean isFullSpace() {
            return dimension() == ambientDimension;
        }
    }

    public static final class VectorSpaceService {

        private final SpanService spanService = new SpanService();
        private final IndependencePolicy independencePolicy =
                new IndependencePolicy();

        public void report(VectorSpace space) {
            List<Vector> basis = spanService.extractBasis(space.generators());

            System.out.println("\nSpace: " + space.name());
            System.out.println("Ambient dimension: " +
                    space.ambientDimension());
            System.out.println("Dimension: " + space.dimension());
            System.out.println("Basis: " + basis);
            System.out.println("Full space: " + space.isFullSpace());
            System.out.println("Generators independent: " +
                    independencePolicy.evaluate(space.generators()));
        }

        public boolean contains(VectorSpace space, Vector target) {
            return spanService.contains(space.generators(), target);
        }
    }

    public static void main(String[] args) {
        try {
            Vector e1 = new Vector(List.of(1.0, 0.0, 0.0));
            Vector e2 = new Vector(List.of(0.0, 1.0, 0.0));
            Vector e3 = new Vector(List.of(0.0, 0.0, 1.0));

            List<Vector> standardBasis = List.of(e1, e2, e3);

            System.out.println("VECTOR SPACES AND LINEAR ALGEBRA");
            System.out.println("================================");

            IndependencePolicy policy = new IndependencePolicy();

            System.out.println("\n1. Standard basis");
            System.out.println("Independent: " +
                    policy.evaluate(standardBasis));
            System.out.println("Dimension: " +
                    MatrixOperations.rank(standardBasis));

            List<Vector> dependent = List.of(
                    new Vector(List.of(1.0, 2.0, 3.0)),
                    new Vector(List.of(2.0, 4.0, 6.0)),
                    new Vector(List.of(3.0, 6.0, 9.0))
            );

            System.out.println("\n2. Dependent vectors");
            System.out.println("Independent: " +
                    policy.evaluate(dependent));
            System.out.println("Rank: " +
                    MatrixOperations.rank(dependent));

            SpanService span = new SpanService();

            List<Vector> planeGenerators = List.of(
                    new Vector(List.of(1.0, 0.0, 1.0)),
                    new Vector(List.of(0.0, 1.0, 1.0))
            );

            System.out.println("\n3. Span membership");

            System.out.println("Inside span: " +
                    span.contains(
                            planeGenerators,
                            new Vector(List.of(3.0, 4.0, 7.0))
                    ));

            System.out.println("Outside span: " +
                    span.contains(
                            planeGenerators,
                            new Vector(List.of(1.0, 1.0, 0.0))
                    ));

            System.out.println("\n4. Basis extraction");

            List<Vector> candidates = List.of(
                    e1,
                    e2,
                    new Vector(List.of(1.0, 1.0, 0.0)),
                    e3
            );

            List<Vector> basis = span.extractBasis(candidates);

            System.out.println("Extracted basis: " + basis);
            System.out.println("Basis size: " + basis.size());

            System.out.println("\n5. Basis coordinates");

            List<Vector> customBasis = List.of(
                    new Vector(List.of(1.0, 1.0, 0.0)),
                    new Vector(List.of(0.0, 1.0, 1.0)),
                    new Vector(List.of(1.0, 0.0, 1.0))
            );

            Vector target = new Vector(List.of(4.0, 5.0, 3.0));

            System.out.println("Coordinates: " +
                    span.coordinates(customBasis, target));

            System.out.println("\n6. Enterprise vector space service");

            VectorSpace plane = new VectorSpace(
                    "Plane in R3",
                    3,
                    List.of(
                            new Vector(List.of(1.0, 0.0, 1.0)),
                            new Vector(List.of(0.0, 1.0, 1.0)),
                            new Vector(List.of(1.0, 1.0, 2.0))
                    )
            );

            VectorSpaceService service = new VectorSpaceService();

            service.report(plane);

            System.out.println("Contains (2,3,5): " +
                    service.contains(
                            plane,
                            new Vector(List.of(2.0, 3.0, 5.0))
                    ));

            System.out.println("\n7. Vector operations");

            Vector a = new Vector(List.of(2.0, 3.0, 4.0));
            Vector b = new Vector(List.of(1.0, 2.0, 1.0));

            System.out.println("Addition: " + a.add(b));
            System.out.println("Dot product: " + a.dot(b));
            System.out.println("Scalar multiplication: " + a.scale(3));

            System.out.println("\n8. Edge cases");

            System.out.println("Empty rank: " +
                    MatrixOperations.rank(List.of()));

            System.out.println("Zero vector independent: " +
                    policy.evaluate(List.of(
                            new Vector(List.of(0.0, 0.0))
                    )));

            System.out.println("Zero belongs to empty span: " +
                    span.contains(
                            List.of(),
                            new Vector(List.of(0.0, 0.0))
                    ));

            try {
                e1.add(new Vector(List.of(1.0, 2.0)));
            } catch (VectorException error) {
                System.out.println("Expected validation: " +
                        error.getMessage());
            }

            System.out.println("\nExecution completed.");

        } catch (VectorException error) {
            System.err.println("Domain error: " + error.getMessage());
            System.exit(1);
        }
    }
}
