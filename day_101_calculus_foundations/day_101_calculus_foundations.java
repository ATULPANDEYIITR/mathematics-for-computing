import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.LinkedHashMap;
import java.util.Objects;
import java.util.function.DoubleUnaryOperator;

/*
 * CALCULUS FOUNDATIONS
 *
 * Java 17 enterprise-oriented mathematical evaluation model.
 *
 * Topics:
 * - Limits
 * - Continuity
 * - Derivatives
 * - Derivative rules
 *
 * Compile:
 * javac CalculusFoundations.java
 *
 * Run:
 * java CalculusFoundations
 */

public class CalculusFoundations {

    private static final double EPSILON = 1e-10;

    private CalculusFoundations() {}

    enum ContinuityStatus {
        CONTINUOUS,
        DISCONTINUOUS,
        UNDEFINED,
        INCONCLUSIVE
    }

    enum DerivativeRule {
        CONSTANT,
        POWER,
        SUM,
        PRODUCT,
        CHAIN,
        SINE,
        COSINE,
        LOGARITHM
    }

    static class CalculusException extends RuntimeException {
        CalculusException(String message) {
            super(message);
        }
    }

    static class DomainException extends CalculusException {
        DomainException(String message) {
            super(message);
        }
    }

    static class ValidationException extends CalculusException {
        ValidationException(String message) {
            super(message);
        }
    }

    record LimitResult(
        Double leftLimit,
        Double rightLimit,
        Double value,
        boolean exists,
        String explanation
    ) {}

    record ContinuityResult(
        ContinuityStatus status,
        Double functionValue,
        Double limitValue,
        String explanation
    ) {}

    record DerivativeResult(
        double value,
        double errorEstimate,
        String method
    ) {}

    /*
     * Mathematical expressions are immutable domain objects.
     * Each expression owns its evaluation and differentiation rules.
     */

    interface Expression {
        double evaluate(double x);

        Expression derivative();

        DerivativeRule rule();
    }

    record Constant(double value) implements Expression {

        Constant {
            validateFinite(value, "Constant");
        }

        @Override
        public double evaluate(double x) {
            return value;
        }

        @Override
        public Expression derivative() {
            return new Constant(0);
        }

        @Override
        public DerivativeRule rule() {
            return DerivativeRule.CONSTANT;
        }
    }

    record Variable() implements Expression {

        @Override
        public double evaluate(double x) {
            validateFinite(x, "Variable input");
            return x;
        }

        @Override
        public Expression derivative() {
            return new Constant(1);
        }

        @Override
        public DerivativeRule rule() {
            return DerivativeRule.POWER;
        }
    }

    record Sum(
        Expression left,
        Expression right
    ) implements Expression {

        Sum {
            Objects.requireNonNull(left);
            Objects.requireNonNull(right);
        }

        @Override
        public double evaluate(double x) {
            return left.evaluate(x) + right.evaluate(x);
        }

        @Override
        public Expression derivative() {
            return new Sum(
                left.derivative(),
                right.derivative()
            );
        }

        @Override
        public DerivativeRule rule() {
            return DerivativeRule.SUM;
        }
    }

    record Product(
        Expression left,
        Expression right
    ) implements Expression {

        Product {
            Objects.requireNonNull(left);
            Objects.requireNonNull(right);
        }

        @Override
        public double evaluate(double x) {
            return left.evaluate(x) * right.evaluate(x);
        }

        @Override
        public Expression derivative() {
            return new Sum(
                new Product(left.derivative(), right),
                new Product(left, right.derivative())
            );
        }

        @Override
        public DerivativeRule rule() {
            return DerivativeRule.PRODUCT;
        }
    }

    record Power(
        Expression base,
        int exponent
    ) implements Expression {

        Power {
            Objects.requireNonNull(base);
        }

        @Override
        public double evaluate(double x) {
            double result = Math.pow(base.evaluate(x), exponent);

            if (!Double.isFinite(result)) {
                throw new DomainException("Power result is not finite.");
            }

            return result;
        }

        @Override
        public Expression derivative() {
            if (exponent == 0) {
                return new Constant(0);
            }

            return new Product(
                new Product(
                    new Constant(exponent),
                    new Power(base, exponent - 1)
                ),
                base.derivative()
            );
        }

        @Override
        public DerivativeRule rule() {
            return DerivativeRule.POWER;
        }
    }

    record Sine(Expression argument) implements Expression {

        Sine {
            Objects.requireNonNull(argument);
        }

        @Override
        public double evaluate(double x) {
            return Math.sin(argument.evaluate(x));
        }

        @Override
        public Expression derivative() {
            return new Product(
                new Cosine(argument),
                argument.derivative()
            );
        }

        @Override
        public DerivativeRule rule() {
            return DerivativeRule.SINE;
        }
    }

    record Cosine(Expression argument) implements Expression {

        Cosine {
            Objects.requireNonNull(argument);
        }

        @Override
        public double evaluate(double x) {
            return Math.cos(argument.evaluate(x));
        }

        @Override
        public Expression derivative() {
            return new Product(
                new Constant(-1),
                new Product(
                    new Sine(argument),
                    argument.derivative()
                )
            );
        }

        @Override
        public DerivativeRule rule() {
            return DerivativeRule.COSINE;
        }
    }

    record NaturalLog(Expression argument) implements Expression {

        NaturalLog {
            Objects.requireNonNull(argument);
        }

        @Override
        public double evaluate(double x) {
            double value = argument.evaluate(x);

            if (value <= 0) {
                throw new DomainException(
                    "Natural logarithm requires positive input."
                );
            }

            return Math.log(value);
        }

        @Override
        public Expression derivative() {
            return new Product(
                new Power(argument, -1),
                argument.derivative()
            );
        }

        @Override
        public DerivativeRule rule() {
            return DerivativeRule.LOGARITHM;
        }
    }

    /*
     * Immutable polynomial with ascending-order coefficients.
     * Example: [1, 2, 3] represents 1 + 2x + 3x^2.
     */

    record Polynomial(List<Double> coefficients) {

        Polynomial {
            Objects.requireNonNull(coefficients);

            if (coefficients.isEmpty()) {
                throw new ValidationException(
                    "Polynomial requires coefficients."
                );
            }

            List<Double> normalized = new ArrayList<>();

            for (Double coefficient : coefficients) {
                if (coefficient == null ||
                    !Double.isFinite(coefficient)) {
                    throw new ValidationException(
                        "Invalid polynomial coefficient."
                    );
                }

                normalized.add(coefficient);
            }

            while (
                normalized.size() > 1 &&
                Math.abs(normalized.get(normalized.size() - 1)) <= EPSILON
            ) {
                normalized.remove(normalized.size() - 1);
            }

            coefficients = Collections.unmodifiableList(normalized);
        }

        double evaluate(double x) {
            validateFinite(x, "Polynomial input");

            // Horner evaluation has linear complexity in polynomial degree.
            double result = 0;

            for (int i = coefficients.size() - 1; i >= 0; i--) {
                result = result * x + coefficients.get(i);
            }

            if (!Double.isFinite(result)) {
                throw new DomainException("Polynomial overflow.");
            }

            return result;
        }

        Polynomial derivative() {
            if (coefficients.size() == 1) {
                return new Polynomial(List.of(0.0));
            }

            List<Double> result = new ArrayList<>();

            for (int i = 1; i < coefficients.size(); i++) {
                result.add(coefficients.get(i) * i);
            }

            return new Polynomial(result);
        }

        Polynomial add(Polynomial other) {
            int size = Math.max(
                coefficients.size(),
                other.coefficients.size()
            );

            List<Double> result = new ArrayList<>();

            for (int i = 0; i < size; i++) {
                double a = i < coefficients.size()
                    ? coefficients.get(i) : 0;

                double b = i < other.coefficients.size()
                    ? other.coefficients.get(i) : 0;

                result.add(a + b);
            }

            return new Polynomial(result);
        }

        Polynomial multiply(Polynomial other) {
            List<Double> result = new ArrayList<>(
                Collections.nCopies(
                    coefficients.size() + other.coefficients.size() - 1,
                    0.0
                )
            );

            for (int i = 0; i < coefficients.size(); i++) {
                for (int j = 0; j < other.coefficients.size(); j++) {
                    int index = i + j;

                    result.set(
                        index,
                        result.get(index) +
                        coefficients.get(i) * other.coefficients.get(j)
                    );
                }
            }

            return new Polynomial(result);
        }
    }

    static class CalculusService {

        private final double tolerance;
        private final int iterations;

        CalculusService(double tolerance, int iterations) {
            if (
                !Double.isFinite(tolerance) ||
                tolerance <= 0 ||
                iterations < 3
            ) {
                throw new ValidationException(
                    "Invalid calculus service configuration."
                );
            }

            this.tolerance = tolerance;
            this.iterations = iterations;
        }

        DerivativeResult derivative(
            DoubleUnaryOperator function,
            double x
        ) {
            Objects.requireNonNull(function);
            validateFinite(x, "Differentiation point");

            double h = Math.pow(EPSILON, 0.25) *
                Math.max(1, Math.abs(x));

            double coarse = centralDifference(function, x, h);
            double fine = centralDifference(function, x, h / 2);

            double improved = fine + (fine - coarse) / 3;

            return new DerivativeResult(
                improved,
                Math.abs(improved - fine),
                "Richardson extrapolated central difference"
            );
        }

        private double centralDifference(
            DoubleUnaryOperator function,
            double x,
            double h
        ) {
            double first = checkedEvaluation(function, x + h);
            double second = checkedEvaluation(function, x - h);

            return (first - second) / (2 * h);
        }

        LimitResult limit(
            DoubleUnaryOperator function,
            double point
        ) {
            Objects.requireNonNull(function);
            validateFinite(point, "Limit point");

            List<Double> left = new ArrayList<>();
            List<Double> right = new ArrayList<>();

            for (int i = 0; i < iterations; i++) {
                double h = 0.1 / Math.pow(2, i);

                if (h < 1e-12) break;

                try {
                    left.add(checkedEvaluation(function, point - h));
                    right.add(checkedEvaluation(function, point + h));
                } catch (DomainException ignored) {
                    // Invalid samples are excluded from the estimate.
                }
            }

            if (left.size() < 3 || right.size() < 3) {
                return new LimitResult(
                    null, null, null, false,
                    "Insufficient valid samples."
                );
            }

            double leftValue = averageLastThree(left);
            double rightValue = averageLastThree(right);

            boolean stable =
                spreadLastThree(left) <= tolerance &&
                spreadLastThree(right) <= tolerance;

            boolean equal =
                Math.abs(leftValue - rightValue) <= tolerance;

            boolean exists = stable && equal;

            return new LimitResult(
                leftValue,
                rightValue,
                exists ? (leftValue + rightValue) / 2 : null,
                exists,
                exists
                    ? "One-sided limits agree."
                    : "Limit not established."
            );
        }

        ContinuityResult continuity(
            DoubleUnaryOperator function,
            double point
        ) {
            double value;

            try {
                value = checkedEvaluation(function, point);
            } catch (DomainException exception) {
                return new ContinuityResult(
                    ContinuityStatus.UNDEFINED,
                    null,
                    null,
                    exception.getMessage()
                );
            }

            LimitResult limit = limit(function, point);

            if (!limit.exists()) {
                return new ContinuityResult(
                    ContinuityStatus.DISCONTINUOUS,
                    value,
                    null,
                    "A finite two-sided limit was not established."
                );
            }

            boolean continuous =
                Math.abs(value - limit.value()) <= tolerance;

            return new ContinuityResult(
                continuous
                    ? ContinuityStatus.CONTINUOUS
                    : ContinuityStatus.DISCONTINUOUS,
                value,
                limit.value(),
                continuous
                    ? "Function value equals its limit."
                    : "Function value differs from its limit."
            );
        }

        double oneSidedDerivative(
            DoubleUnaryOperator function,
            double x,
            boolean right,
            double h
        ) {
            validateFinite(x, "Differentiation point");

            if (!Double.isFinite(h) || h <= 0) {
                throw new ValidationException("Invalid step size.");
            }

            double value = checkedEvaluation(function, x);

            if (right) {
                return (
                    checkedEvaluation(function, x + h) - value
                ) / h;
            }

            return (
                value - checkedEvaluation(function, x - h)
            ) / h;
        }

        private double checkedEvaluation(
            DoubleUnaryOperator function,
            double x
        ) {
            double value;

            try {
                value = function.applyAsDouble(x);
            } catch (ArithmeticException exception) {
                throw new DomainException(exception.getMessage());
            }

            if (!Double.isFinite(value)) {
                throw new DomainException(
                    "Function produced a non-finite value."
                );
            }

            return value;
        }

        private double averageLastThree(List<Double> values) {
            int n = values.size();

            return (
                values.get(n - 1) +
                values.get(n - 2) +
                values.get(n - 3)
            ) / 3;
        }

        private double spreadLastThree(List<Double> values) {
            int n = values.size();

            double minimum = Math.min(
                values.get(n - 1),
                Math.min(values.get(n - 2), values.get(n - 3))
            );

            double maximum = Math.max(
                values.get(n - 1),
                Math.max(values.get(n - 2), values.get(n - 3))
            );

            return maximum - minimum;
        }
    }

    private static void validateFinite(double value, String name) {
        if (!Double.isFinite(value)) {
            throw new ValidationException(
                name + " must be finite."
            );
        }
    }

    private static void demonstrateNumericalCalculus() {
        CalculusService service = new CalculusService(1e-5, 30);

        DoubleUnaryOperator quadratic = x -> x * x;

        DoubleUnaryOperator absolute = Math::abs;

        DoubleUnaryOperator removable = x -> {
            if (Math.abs(x - 1) < 1e-14) {
                throw new DomainException("Division by zero.");
            }

            return (x * x - 1) / (x - 1);
        };

        System.out.println("NUMERICAL CALCULUS");

        System.out.println(
            "\nLimit of x^2 at 2: " +
            service.limit(quadratic, 2)
        );

        System.out.println(
            "\nContinuity of x^2 at 2: " +
            service.continuity(quadratic, 2)
        );

        System.out.println(
            "\nDerivative of x^2 at 3: " +
            service.derivative(quadratic, 3)
        );

        System.out.println(
            "\nLimit of removable function at 1: " +
            service.limit(removable, 1)
        );

        System.out.println(
            "\nContinuity of removable function at 1: " +
            service.continuity(removable, 1)
        );

        System.out.println(
            "\nLeft derivative of |x| at zero: " +
            service.oneSidedDerivative(
                absolute, 0, false, 1e-5
            )
        );

        System.out.println(
            "Right derivative of |x| at zero: " +
            service.oneSidedDerivative(
                absolute, 0, true, 1e-5
            )
        );
    }

    private static void demonstrateSymbolicRules() {
        Expression x = new Variable();

        Map<String, Expression> expressions = new LinkedHashMap<>();

        expressions.put(
            "Power rule: x^3",
            new Power(x, 3)
        );

        expressions.put(
            "Sum rule: x^2+x^3",
            new Sum(
                new Power(x, 2),
                new Power(x, 3)
            )
        );

        expressions.put(
            "Product rule: x^2*x^3",
            new Product(
                new Power(x, 2),
                new Power(x, 3)
            )
        );

        expressions.put(
            "Chain rule: sin(x^2)",
            new Sine(new Power(x, 2))
        );

        expressions.put(
            "Logarithm rule: ln(x)",
            new NaturalLog(x)
        );

        System.out.println("\nSYMBOLIC DERIVATIVE RULES");

        expressions.forEach((name, expression) -> {
            System.out.println(
                name + " derivative at x=2: " +
                expression.derivative().evaluate(2)
            );
        });
    }

    private static void demonstratePolynomialOperations() {
        Polynomial x2 = new Polynomial(
            List.of(0.0, 0.0, 1.0)
        );

        Polynomial x3 = new Polynomial(
            List.of(0.0, 0.0, 0.0, 1.0)
        );

        Polynomial product = x2.multiply(x3);

        System.out.println("\nPOLYNOMIAL OPERATIONS");

        System.out.println(
            "x^2 + x^3 derivative at 2: " +
            x2.add(x3).derivative().evaluate(2)
        );

        System.out.println(
            "x^2 * x^3 derivative at 2: " +
            product.derivative().evaluate(2)
        );
    }

    private static void runTests() {
        Expression x = new Variable();

        if (
            Math.abs(
                new Power(x, 3).derivative().evaluate(2) - 12
            ) > 1e-9
        ) {
            throw new AssertionError("Power rule failed.");
        }

        Expression product = new Product(
            new Power(x, 2),
            new Power(x, 3)
        );

        if (
            Math.abs(product.derivative().evaluate(2) - 80) > 1e-9
        ) {
            throw new AssertionError("Product rule failed.");
        }

        if (
            Math.abs(
                new NaturalLog(x).derivative().evaluate(2) - 0.5
            ) > 1e-9
        ) {
            throw new AssertionError("Logarithm rule failed.");
        }

        CalculusService service = new CalculusService(1e-5, 30);

        if (
            service.continuity(value -> value * value, 2).status()
                != ContinuityStatus.CONTINUOUS
        ) {
            throw new AssertionError("Continuity test failed.");
        }

        if (
            Math.abs(
                service.derivative(value -> value * value, 3).value() - 6
            ) > 1e-5
        ) {
            throw new AssertionError("Numerical derivative failed.");
        }

        System.out.println("\nAll Java 17 validation tests passed.");
    }

    public static void main(String[] args) {
        try {
            demonstrateNumericalCalculus();
            demonstrateSymbolicRules();
            demonstratePolynomialOperations();
            runTests();
        } catch (CalculusException exception) {
            System.err.println(
                "Calculus execution error: " + exception.getMessage()
            );
            System.exit(1);
        }
    }
}
