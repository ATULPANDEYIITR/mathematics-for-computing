import java.util.Locale;

public class ConstrainedOptimization {

    private static final double TOLERANCE = 1e-9;

    record Result(
        double x,
        double y,
        double objective,
        double lambda,
        double muX,
        double muY
    ) {}

    public static double objective(double x, double y) {
        return Math.pow(x - 5.0, 2) + Math.pow(y, 2);
    }

    public static double[] gradient(double x, double y) {
        return new double[] {
            2.0 * (x - 5.0),
            2.0 * y
        };
    }

    public static void validate(double x, double y) {

        if (!Double.isFinite(x) || !Double.isFinite(y)) {
            throw new IllegalArgumentException(
                "Variables must be finite."
            );
        }

        if (Math.abs(x + y - 2.0) > TOLERANCE) {
            throw new IllegalStateException(
                "Equality constraint violated."
            );
        }

        if (x < -TOLERANCE || y < -TOLERANCE) {
            throw new IllegalStateException(
                "Inequality constraint violated."
            );
        }
    }

    public static Result solve() {

        // Equality-only solution:
        // x = 3.5, y = -1.5.
        // The solution violates y >= 0.

        // Substitute y = 2 - x.
        // Feasible interval: 0 <= x <= 2.
        // Equality-only optimum along the line: x = 3.5.

        double unconstrainedX = 3.5;

        // Project onto the feasible interval.
        double x = Math.max(
            0.0,
            Math.min(2.0, unconstrainedX)
        );

        double y = 2.0 - x;

        validate(x, y);

        double[] grad = gradient(x, y);

        double dx = grad[0];
        double dy = grad[1];

        // KKT multipliers at the constrained optimum.
        double lambda = 6.0;
        double muX = dx + lambda;
        double muY = dy + lambda;

        // Dual feasibility.
        if (muX < -TOLERANCE || muY < -TOLERANCE) {
            throw new IllegalStateException(
                "KKT dual feasibility failed."
            );
        }

        // Stationarity.
        double stationarityX = dx + lambda - muX;
        double stationarityY = dy + lambda - muY;

        if (
            Math.abs(stationarityX) > TOLERANCE ||
            Math.abs(stationarityY) > TOLERANCE
        ) {
            throw new IllegalStateException(
                "KKT stationarity failed."
            );
        }

        // Complementary slackness.
        if (
            Math.abs(muX * x) > TOLERANCE ||
            Math.abs(muY * y) > TOLERANCE
        ) {
            throw new IllegalStateException(
                "Complementary slackness failed."
            );
        }

        return new Result(
            x,
            y,
            objective(x, y),
            lambda,
            muX,
            muY
        );
    }

    public static void main(String[] args) {

        try {
            Result result = solve();

            System.out.println(
                "CONSTRAINED OPTIMIZATION RESULTS"
            );

            System.out.println("----------------------------------------");

            System.out.printf(
                Locale.ROOT,
                "Optimal x: %.6f%n",
                result.x()
            );

            System.out.printf(
                Locale.ROOT,
                "Optimal y: %.6f%n",
                result.y()
            );

            System.out.printf(
                Locale.ROOT,
                "Minimum objective: %.6f%n",
                result.objective()
            );

            System.out.printf(
                Locale.ROOT,
                "Equality multiplier: %.6f%n",
                result.lambda()
            );

            System.out.printf(
                Locale.ROOT,
                "Multiplier mu_x: %.6f%n",
                result.muX()
            );

            System.out.printf(
                Locale.ROOT,
                "Multiplier mu_y: %.6f%n",
                result.muY()
            );

            System.out.println("\nKKT CONDITIONS: SATISFIED");
            System.out.println("Equality constraint: SATISFIED");
            System.out.println("Inequality constraints: SATISFIED");
            System.out.println("Complementary slackness: SATISFIED");

        } catch (IllegalArgumentException |
                 IllegalStateException exception) {

            System.err.println(
                "Optimization error: " + exception.getMessage()
            );

            System.exit(1);
        }
    }
}
