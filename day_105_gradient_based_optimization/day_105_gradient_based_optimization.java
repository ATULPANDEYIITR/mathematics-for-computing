import java.io.BufferedWriter;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

/*
 * Gradient-Based Optimization
 * Java 17 implementation of gradient descent.
 *
 * Objective:
 * f(x,y) = (x-3)^2 + 2(y+2)^2
 *
 * Global minimum: (3,-2)
 */

public class GradientDescent {

    record Config(
        double learningRate,
        double tolerance,
        int maxIterations,
        double gradientClip,
        int patience
    ) {
        Config {
            if (!Double.isFinite(learningRate) || learningRate <= 0) {
                throw new IllegalArgumentException(
                    "Learning rate must be positive and finite."
                );
            }

            if (!Double.isFinite(tolerance) || tolerance <= 0) {
                throw new IllegalArgumentException(
                    "Tolerance must be positive and finite."
                );
            }

            if (maxIterations <= 0) {
                throw new IllegalArgumentException(
                    "Maximum iterations must be positive."
                );
            }

            if (!Double.isFinite(gradientClip) || gradientClip <= 0) {
                throw new IllegalArgumentException(
                    "Gradient clipping threshold must be positive."
                );
            }

            if (patience <= 0) {
                throw new IllegalArgumentException(
                    "Patience must be positive."
                );
            }
        }
    }

    record Iteration(
        int iteration,
        double x,
        double y,
        double objective,
        double gradientNorm
    ) {}

    record Result(
        double x,
        double y,
        double functionValue,
        int iterations,
        boolean converged,
        String reason,
        List<Iteration> history
    ) {}

    private final Config config;

    public GradientDescent(Config config) {
        this.config = config;
    }

    private static double objective(double x, double y) {
        return Math.pow(x - 3.0, 2)
             + 2.0 * Math.pow(y + 2.0, 2);
    }

    private static double[] gradient(double x, double y) {
        return new double[] {
            2.0 * (x - 3.0),
            4.0 * (y + 2.0)
        };
    }

    public Result optimize(double initialX, double initialY) {
        if (!Double.isFinite(initialX) ||
            !Double.isFinite(initialY)) {
            throw new IllegalArgumentException(
                "Initial coordinates must be finite."
            );
        }

        double x = initialX;
        double y = initialY;

        double previousValue = objective(x, y);

        int stableIterations = 0;
        boolean converged = false;
        String reason = "Maximum iterations reached";

        List<Iteration> history = new ArrayList<>();

        for (int iteration = 0;
             iteration <= config.maxIterations();
             iteration++) {

            double value = objective(x, y);
            double[] gradients = gradient(x, y);

            double gx = gradients[0];
            double gy = gradients[1];

            double gradientNorm = Math.hypot(gx, gy);

            history.add(new Iteration(
                iteration,
                x,
                y,
                value,
                gradientNorm
            ));

            if (!Double.isFinite(value) ||
                !Double.isFinite(gradientNorm)) {
                reason = "Numerical instability detected";
                break;
            }

            if (gradientNorm <= config.tolerance()) {
                converged = true;
                reason = "Gradient norm reached tolerance";
                break;
            }

            if (iteration == config.maxIterations()) {
                break;
            }

            // Gradient clipping.
            if (gradientNorm > config.gradientClip()) {
                double scale = config.gradientClip() / gradientNorm;
                gx *= scale;
                gy *= scale;
            }

            double nextX = x - config.learningRate() * gx;
            double nextY = y - config.learningRate() * gy;

            if (!Double.isFinite(nextX) ||
                !Double.isFinite(nextY)) {
                reason = "Numerical overflow detected";
                break;
            }

            double nextValue = objective(nextX, nextY);

            if (!Double.isFinite(nextValue)) {
                reason = "Non-finite objective detected";
                break;
            }

            if (Math.abs(previousValue - nextValue)
                <= config.tolerance()) {
                stableIterations++;
            } else {
                stableIterations = 0;
            }

            x = nextX;
            y = nextY;

            if (stableIterations >= config.patience()) {
                converged = true;
                reason = "Objective improvement stabilized";
                break;
            }

            previousValue = nextValue;
        }

        return new Result(
            x,
            y,
            objective(x, y),
            history.size() - 1,
            converged,
            reason,
            List.copyOf(history)
        );
    }

    private static void saveResults(
        List<String> rows,
        Path outputPath
    ) throws IOException {

        try (BufferedWriter writer = Files.newBufferedWriter(
            outputPath,
            StandardCharsets.UTF_8,
            StandardOpenOption.CREATE,
            StandardOpenOption.TRUNCATE_EXISTING,
            StandardOpenOption.WRITE
        )) {
            writer.write(
                "learning_rate,x,y,objective,iterations,converged,reason"
            );
            writer.newLine();

            for (String row : rows) {
                writer.write(row);
                writer.newLine();
            }
        }
    }

    public static void main(String[] args) {
        try {
            double[] learningRates = {
                0.01, 0.05, 0.1, 0.2, 0.3
            };

            List<String> rows = new ArrayList<>();

            System.out.println("GRADIENT-BASED OPTIMIZATION");
            System.out.println(
                "Objective: f(x,y) = (x-3)^2 + 2(y+2)^2"
            );
            System.out.println("Expected minimum: (3,-2)");
            System.out.println("=".repeat(65));

            for (double rate : learningRates) {
                Config config = new Config(
                    rate,
                    1e-8,
                    10000,
                    100.0,
                    5
                );

                GradientDescent optimizer =
                    new GradientDescent(config);

                Result result = optimizer.optimize(10.0, 8.0);

                System.out.printf(
                    Locale.ROOT,
                    "Learning rate: %.4f%n",
                    rate
                );

                System.out.printf(
                    Locale.ROOT,
                    "Minimum: (%.10f, %.10f)%n",
                    result.x(),
                    result.y()
                );

                System.out.printf(
                    Locale.ROOT,
                    "Objective: %.12f%n",
                    result.functionValue()
                );

                System.out.println(
                    "Iterations: " + result.iterations()
                );

                System.out.println(
                    "Converged: " + result.converged()
                );

                System.out.println(
                    "Reason: " + result.reason()
                );

                System.out.println("-".repeat(65));

                String safeReason = result.reason().replace("\"", "'");

                rows.add(String.format(
                    Locale.ROOT,
                    "%.10f,%.12f,%.12f,%.12f,%d,%s,\"%s\"",
                    rate,
                    result.x(),
                    result.y(),
                    result.functionValue(),
                    result.iterations(),
                    result.converged(),
                    safeReason
                ));
            }

            saveResults(rows, Path.of("optimization_results.csv"));

            System.out.println(
                "Results saved to optimization_results.csv"
            );

        } catch (IOException | IllegalArgumentException error) {
            System.err.println(
                "Optimization failed: " + error.getMessage()
            );
            System.exitCode = 1;
        }
    }
}
