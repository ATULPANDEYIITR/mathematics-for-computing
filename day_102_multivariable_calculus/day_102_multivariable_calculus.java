import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.LinkedHashMap;
import java.util.Objects;
import java.util.concurrent.atomic.AtomicLong;
import java.util.stream.IntStream;

/*
 * Java 17 Multivariable Calculus Service.
 *
 * Scalar field:
 * f(x,y,z) = x²y + 3yz² + sin(x)
 *
 * Uses immutable domain records, forward-mode automatic differentiation,
 * service-layer validation, batch processing and calculation auditing.
 */

public class Main {

    enum DerivativeMethod {
        AUTOMATIC_DIFFERENTIATION
    }

    record Point(List<Double> coordinates) {
        Point {
            Objects.requireNonNull(coordinates, "Coordinates are required.");

            if (coordinates.isEmpty()) {
                throw new CalculusException("Point cannot be empty.");
            }

            coordinates = List.copyOf(coordinates);

            for (double value : coordinates) {
                if (!Double.isFinite(value)) {
                    throw new CalculusException(
                        "Coordinates must be finite."
                    );
                }
            }
        }

        int dimension() {
            return coordinates.size();
        }
    }

    record CalculationRequest(
        String requestId,
        Point point,
        List<Double> direction
    ) {
        CalculationRequest {
            if (requestId == null || requestId.isBlank()) {
                throw new CalculusException(
                    "Request identifier is required."
                );
            }

            Objects.requireNonNull(point);
            Objects.requireNonNull(direction);

            direction = List.copyOf(direction);
        }
    }

    record Gradient(
        Point point,
        List<Double> components,
        double magnitude,
        DerivativeMethod method
    ) {
        Gradient {
            components = List.copyOf(components);
        }
    }

    record CalculationResult(
        String requestId,
        double functionValue,
        Gradient gradient,
        List<Double> unitDirection,
        double directionalDerivative
    ) {
        CalculationResult {
            unitDirection = List.copyOf(unitDirection);
        }
    }

    static class CalculusException extends RuntimeException {
        CalculusException(String message) {
            super(message);
        }
    }

    static class DimensionException extends CalculusException {
        DimensionException(String message) {
            super(message);
        }
    }

    static class Dual {
        final double value;
        final List<Double> derivatives;

        Dual(double value, List<Double> derivatives) {
            if (!Double.isFinite(value)) {
                throw new CalculusException("Non-finite dual value.");
            }

            this.value = value;
            this.derivatives = List.copyOf(derivatives);
        }

        static Dual constant(double value, int dimension) {
            return new Dual(
                value,
                Collections.nCopies(dimension, 0.0)
            );
        }

        static Dual variable(double value, int dimension, int index) {
            List<Double> derivatives = new ArrayList<>(
                Collections.nCopies(dimension, 0.0)
            );

            derivatives.set(index, 1.0);

            return new Dual(value, derivatives);
        }

        private void validate(Dual other) {
            if (derivatives.size() != other.derivatives.size()) {
                throw new DimensionException(
                    "Dual derivative dimensions differ."
                );
            }
        }

        Dual add(Dual other) {
            validate(other);

            List<Double> derivatives = IntStream
                .range(0, derivatives.size())
                .mapToObj(i ->
                    derivatives.get(i) + other.derivatives.get(i)
                )
                .toList();

            return new Dual(value + other.value, derivatives);
        }

        Dual multiply(Dual other) {
            validate(other);

            List<Double> derivatives = IntStream
                .range(0, derivatives.size())
                .mapToObj(i ->
                    value * other.derivatives.get(i)
                    + other.value * derivatives.get(i)
                )
                .toList();

            return new Dual(value * other.value, derivatives);
        }

        Dual sin() {
            double coefficient = Math.cos(value);

            List<Double> derivatives = derivatives.stream()
                .map(d -> coefficient * d)
                .toList();

            return new Dual(Math.sin(value), derivatives);
        }
    }

    interface ScalarField {
        Dual evaluate(List<Dual> variables);
    }

    static final class ScientificScalarField implements ScalarField {

        @Override
        public Dual evaluate(List<Dual> variables) {
            if (variables.size() != 3) {
                throw new DimensionException(
                    "This scalar field requires three variables."
                );
            }

            Dual x = variables.get(0);
            Dual y = variables.get(1);
            Dual z = variables.get(2);

            Dual three = Dual.constant(3.0, variables.size());

            return x.multiply(x)
                .multiply(y)
                .add(
                    three.multiply(y).multiply(z).multiply(z)
                )
                .add(x.sin());
        }
    }

    static final class CalculusService {

        private final ScalarField scalarField;
        private final int dimension;
        private final AtomicLong calculationCount = new AtomicLong();

        CalculusService(ScalarField scalarField, int dimension) {
            this.scalarField = Objects.requireNonNull(scalarField);

            if (dimension < 1) {
                throw new CalculusException(
                    "Dimension must be positive."
                );
            }

            this.dimension = dimension;
        }

        private void validatePoint(Point point) {
            if (point.dimension() != dimension) {
                throw new DimensionException(
                    "Point dimension does not match service."
                );
            }
        }

        private void validateDirection(List<Double> direction) {
            if (direction.size() != dimension) {
                throw new DimensionException(
                    "Direction dimension does not match service."
                );
            }

            for (double value : direction) {
                if (!Double.isFinite(value)) {
                    throw new CalculusException(
                        "Direction must contain finite values."
                    );
                }
            }
        }

        private List<Dual> createVariables(Point point) {
            validatePoint(point);

            return IntStream.range(0, dimension)
                .mapToObj(i -> Dual.variable(
                    point.coordinates().get(i),
                    dimension,
                    i
                ))
                .toList();
        }

        private Dual evaluate(Point point) {
            Dual result = scalarField.evaluate(createVariables(point));

            if (result.derivatives.size() != dimension) {
                throw new DimensionException(
                    "Scalar field returned invalid derivative dimensions."
                );
            }

            return result;
        }

        private static double magnitude(List<Double> vector) {
            double result = 0.0;

            for (double value : vector) {
                result = Math.hypot(result, value);
            }

            return result;
        }

        private static List<Double> normalize(List<Double> vector) {
            double length = magnitude(vector);

            if (length == 0.0) {
                throw new CalculusException(
                    "Zero vector cannot be normalized."
                );
            }

            return vector.stream()
                .map(value -> value / length)
                .toList();
        }

        private static double dot(
            List<Double> first,
            List<Double> second
        ) {
            if (first.size() != second.size()) {
                throw new DimensionException(
                    "Dot product dimension mismatch."
                );
            }

            return IntStream.range(0, first.size())
                .mapToDouble(i ->
                    first.get(i) * second.get(i)
                )
                .sum();
        }

        public Gradient gradient(Point point) {
            Dual result = evaluate(point);

            return new Gradient(
                point,
                result.derivatives,
                magnitude(result.derivatives),
                DerivativeMethod.AUTOMATIC_DIFFERENTIATION
            );
        }

        public double partialDerivative(Point point, int index) {
            if (index < 0 || index >= dimension) {
                throw new IndexOutOfBoundsException(
                    "Invalid partial derivative index."
                );
            }

            return evaluate(point).derivatives.get(index);
        }

        public double directionalDerivative(
            Point point,
            List<Double> direction
        ) {
            validateDirection(direction);

            return dot(
                gradient(point).components(),
                normalize(direction)
            );
        }

        public CalculationResult calculate(
            CalculationRequest request
        ) {
            validatePoint(request.point());
            validateDirection(request.direction());

            Dual evaluated = evaluate(request.point());
            Gradient gradient = new Gradient(
                request.point(),
                evaluated.derivatives,
                magnitude(evaluated.derivatives),
                DerivativeMethod.AUTOMATIC_DIFFERENTIATION
            );

            List<Double> unitDirection = normalize(request.direction());

            double directional = dot(
                gradient.components(),
                unitDirection
            );

            calculationCount.incrementAndGet();

            return new CalculationResult(
                request.requestId(),
                evaluated.value,
                gradient,
                unitDirection,
                directional
            );
        }

        public List<CalculationResult> calculateBatch(
            List<CalculationRequest> requests
        ) {
            Objects.requireNonNull(requests);

            if (requests.size() > 10000) {
                throw new CalculusException(
                    "Batch exceeds the maximum of 10000 requests."
                );
            }

            return requests.stream()
                .map(this::calculate)
                .toList();
        }

        public long calculationCount() {
            return calculationCount.get();
        }
    }

    private static void printResult(CalculationResult result) {
        System.out.println("\nRequest: " + result.requestId());
        System.out.println("Function value: " + result.functionValue());

        System.out.println(
            "Partial derivatives: " +
            result.gradient().components()
        );

        System.out.println(
            "Gradient magnitude: " +
            result.gradient().magnitude()
        );

        System.out.println(
            "Unit direction: " +
            result.unitDirection()
        );

        System.out.println(
            "Directional derivative: " +
            result.directionalDerivative()
        );
    }

    public static void main(String[] args) {
        try {
            CalculusService service = new CalculusService(
                new ScientificScalarField(),
                3
            );

            Point point = new Point(List.of(2.0, 3.0, 1.0));

            CalculationRequest primary = new CalculationRequest(
                "CALC-001",
                point,
                List.of(1.0, 2.0, 2.0)
            );

            System.out.println("JAVA MULTIVARIABLE CALCULUS SERVICE");
            System.out.println("f(x,y,z) = x²y + 3yz² + sin(x)");

            CalculationResult result = service.calculate(primary);

            printResult(result);

            System.out.println("\nPARTIAL DERIVATIVE VALIDATION");

            for (int i = 0; i < 3; i++) {
                System.out.printf(
                    "Partial %d: %.10f%n",
                    i + 1,
                    service.partialDerivative(point, i)
                );
            }

            System.out.println("\nBATCH PROCESSING");

            List<CalculationRequest> requests = List.of(
                new CalculationRequest(
                    "CALC-002",
                    new Point(List.of(1.0, 1.0, 1
