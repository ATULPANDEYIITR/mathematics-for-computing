import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

/**
 * Optimization Foundations
 *
 * Objective:
 *   f(x) = x^4 - 4x^2 + x
 *
 * Constraints:
 *   x >= -2
 *   x <= 1.8
 *
 * Identifies stationary points, local extrema,
 * global minimum and global maximum.
 */
public class OptimizationFoundations {

    private final double lower;
    private final double upper;
    private final int steps;
    private final double tolerance;

    private static final int MAX_ITERATIONS = 100;

    public static class Candidate {
        final double x;
        final double value;
        final String classification;

        Candidate(double x, double value, String classification) {
            this.x = x;
            this.value = value;
            this.classification = classification;
        }
    }

    public OptimizationFoundations(
            double lower,
            double upper,
            int steps,
            double tolerance) {

        if (!Double.isFinite(lower) ||
            !Double.isFinite(upper) ||
            lower >= upper) {
            throw new IllegalArgumentException(
                "Invalid optimization bounds."
            );
        }

        if (steps < 100) {
            throw new IllegalArgumentException(
                "At least 100 search steps are required."
            );
        }

        if (!Double.isFinite(tolerance) || tolerance <= 0.0) {
            throw new IllegalArgumentException(
                "Tolerance must be positive and finite."
            );
        }

        this.lower = lower;
        this.upper = upper;
        this.steps = steps;
        this.tolerance = tolerance;
    }

    public OptimizationFoundations() {
        this(-2.0, 1.8, 2000, 1e-10);
    }

    public static double objective(double x) {
        return Math.pow(x, 4) - 4.0 * x * x + x;
    }

    public static double derivative(double x) {
        return 4.0 * x * x * x - 8.0 * x + 1.0;
    }

    public static double secondDerivative(double x) {
        return 12.0 * x * x - 8.0;
    }

    public boolean isFeasible(double x) {
        return Double.isFinite(x) &&
               x >= lower - tolerance &&
               x <= upper + tolerance;
    }

    private double bisect(double left, double right) {
        double fLeft = derivative(left);
        double fRight = derivative(right);

        if (Math.abs(fLeft) <= tolerance) {
            return left;
        }

        if (Math.abs(fRight) <= tolerance) {
            return right;
        }

        if (fLeft * fRight > 0.0) {
            throw new IllegalArgumentException(
                "Bisection interval has no sign change."
            );
        }

        for (int iteration = 0;
             iteration < MAX_ITERATIONS;
             iteration++) {

            double middle = (left + right) / 2.0;
            double fMiddle = derivative(middle);

            if (Math.abs(fMiddle) <= tolerance ||
                Math.abs(right - left) <= tolerance) {
                return middle;
            }

            if (fLeft * fMiddle < 0.0) {
                right = middle;
                fRight = fMiddle;
            } else {
                left = middle;
                fLeft = fMiddle;
            }
        }

        return (left + right) / 2.0;
    }

    public List<Double> findStationaryPoints() {
        List<Double> roots = new ArrayList<>();

        double width = (upper - lower) / steps;

        double left = lower;
        double fLeft = derivative(left);

        for (int i = 1; i <= steps; i++) {
            double right = lower + i * width;
            double fRight = derivative(right);

            if (Math.abs(fLeft) <= tolerance) {
                roots.add(left);
            }

            if (fLeft * fRight < 0.0) {
                roots.add(bisect(left, right));
            }

            left = right;
            fLeft = fRight;
        }

        if (Math.abs(fLeft) <= tolerance) {
            roots.add(upper);
        }

        roots.sort(Double::compareTo);

        List<Double> uniqueRoots = new ArrayList<>();

        for (double root : roots) {
            if (isFeasible(root) &&
                (uniqueRoots.isEmpty() ||
                 Math.abs(root -
                     uniqueRoots.get(uniqueRoots.size() - 1)) > 1e-7)) {

                uniqueRoots.add(root);
            }
        }

        return uniqueRoots;
    }

    private String classify(double x) {
        double second = secondDerivative(x);

        if (second > tolerance) {
            return "Local Minimum";
        }

        if (second < -tolerance) {
            return "Local Maximum";
        }

        return "Inconclusive: Higher-order analysis required";
    }

    public void optimize() {
        List<Candidate> candidates = new ArrayList<>();

        candidates.add(
            new Candidate(
                lower,
                objective(lower),
                "Feasible Boundary"
            )
        );

        candidates.add(
            new Candidate(
                upper,
                objective(upper),
                "Feasible Boundary"
            )
        );

        for (double root : findStationaryPoints()) {
            candidates.add(
                new Candidate(
                    root,
                    objective(root),
                    classify(root)
                )
            );
        }

        if (candidates.isEmpty()) {
            throw new IllegalStateException(
                "No feasible candidates found."
            );
        }

        candidates.sort(Comparator.comparingDouble(c -> c.x));

        Candidate minimum = candidates.stream()
            .min(Comparator.comparingDouble(c -> c.value))
            .orElseThrow();

        Candidate maximum = candidates.stream()
            .max(Comparator.comparingDouble(c -> c.value))
            .orElseThrow();

        System.out.println("=".repeat(65));
        System.out.println("OPTIMIZATION FOUNDATIONS");
        System.out.println("=".repeat(65));

        System.out.println("\nObjective Function:");
        System.out.println("f(x) = x^4 - 4x^2 + x");

        System.out.println("\nConstraints:");
        System.out.println("x >= " + lower);
        System.out.println("x <= " + upper);

        System.out.println("\nCandidate Solutions:");

        System.out.printf(
            "%15s %20s %30s%n",
            "x",
            "f(x)",
            "Classification"
        );

        for (Candidate candidate : candidates) {
            System.out.printf(
                "%15.8f %20.8f %30s%n",
                candidate.x,
                candidate.value,
                candidate.classification
            );
        }

        System.out.println("\nGLOBAL MINIMUM");
        System.out.printf("x = %.10f%n", minimum.x);
        System.out.printf("f(x) = %.10f%n", minimum.value);

        System.out.println("\nGLOBAL MAXIMUM");
        System.out.printf("x = %.10f%n", maximum.x);
        System.out.printf("f(x) = %.10f%n", maximum.value);

        System.out.println("\nFeasibility Verification:");
        System.out.println("Minimum: " + isFeasible(minimum.x));
        System.out.println("Maximum: " + isFeasible(maximum.x));

        System.out.println("\nOptimization completed successfully.");
    }

    public static void main(String[] args) {
        try {
            OptimizationFoundations problem =
                new OptimizationFoundations();

            problem.optimize();

        } catch (IllegalArgumentException |
                 IllegalStateException error) {

            System.err.println(
                "Optimization error: " + error.getMessage()
            );

            System.exit(1);
        }
    }
}
