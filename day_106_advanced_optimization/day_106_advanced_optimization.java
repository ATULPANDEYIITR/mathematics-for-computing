import java.util.Arrays;

public class NewtonOptimization {

    private static final double DEFAULT_TOLERANCE = 1e-9;
    private static final int MAX_ITERATIONS = 100;

    private static final double[] REGULARIZATION_VALUES = {
        0.0, 1e-8, 1e-6, 1e-4, 1e-2, 1.0
    };

    private static class OptimizationError extends RuntimeException {
        OptimizationError(String message) {
            super(message);
        }
    }

    private record Result(
        double[] point,
        double value,
        int iterations,
        boolean converged,
        double gradientNorm,
        String message
    ) {}

    private static double objective(double[] x) {
        if (x.length != 2) {
            throw new IllegalArgumentException("Expected two variables.");
        }

        double a = x[0];
        double b = x[1];

        return Math.pow(a - 3.0, 2)
             + 2.0 * Math.pow(b + 2.0, 2)
             + a * b;
    }

    private static double[] gradient(double[] x) {
        double a = x[0];
        double b = x[1];

        return new double[] {
            2.0 * (a - 3.0) + b,
            4.0 * (b + 2.0) + a
        };
    }

    private static double[][] hessian() {
        return new double[][] {
            {2.0, 1.0},
            {1.0, 4.0}
        };
    }

    private static double dot(double[] a, double[] b) {
        if (a.length != b.length) {
            throw new IllegalArgumentException("Vector dimensions differ.");
        }

        double sum = 0.0;

        for (int i = 0; i < a.length; i++) {
            sum += a[i] * b[i];
        }

        return sum;
    }

    private static double norm(double[] vector) {
        return Math.sqrt(dot(vector, vector));
    }

    private static double[] solvePositiveDefinite(
        double[][] matrix,
        double[] vector
    ) {
        int n = vector.length;
        double[][] L = new double[n][n];

        // Cholesky decomposition.
        for (int i = 0; i < n; i++) {
            for (int j = 0; j <= i; j++) {
                double value = matrix[i][j];

                for (int k = 0; k < j; k++) {
                    value -= L[i][k] * L[j][k];
                }

                if (i == j) {
                    if (!(value > 1e-14) || !Double.isFinite(value)) {
                        throw new OptimizationError(
                            "Matrix is not positive definite."
                        );
                    }

                    L[i][j] = Math.sqrt(value);
                } else {
                    L[i][j] = value / L[j][j];
                }
            }
        }

        // Forward substitution.
        double[] y = new double[n];

        for (int i = 0; i < n; i++) {
            double value = vector[i];

            for (int j = 0; j < i; j++) {
                value -= L[i][j] * y[j];
            }

            y[i] = value / L[i][i];
        }

        // Backward substitution.
        double[] result = new double[n];

        for (int i = n - 1; i >= 0; i--) {
            double value = y[i];

            for (int j = i + 1; j < n; j++) {
                value -= L[j][i] * result[j];
            }

            result[i] = value / L[i][i];
        }

        return result;
    }

    private static Result newtonMethod(
        double[] initial,
        double tolerance,
        int maxIterations
    ) {
        if (initial == null || initial.length == 0) {
            throw new IllegalArgumentException("Initial point cannot be empty.");
        }

        if (!(tolerance > 0) || maxIterations <= 0) {
            throw new IllegalArgumentException("Invalid optimization parameters.");
        }

        double[] x = initial.clone();

        for (double value : x) {
            if (!Double.isFinite(value)) {
                throw new IllegalArgumentException("Initial values must be finite.");
            }
        }

        int n = x.length;

        for (int iteration = 0; iteration <= maxIterations; iteration++) {
            double value = objective(x);
            double[] g = gradient(x);
            double[][] H = hessian();

            double gradientNorm = norm(g);

            if (!Double.isFinite(value) ||
                !Double.isFinite(gradientNorm)) {
                throw new OptimizationError("Non-finite numerical result.");
            }

            if (gradientNorm <= tolerance) {
                return new Result(
                    x.clone(), value, iteration, true,
                    gradientNorm, "Gradient tolerance satisfied."
                );
            }

            if (iteration == maxIterations) {
                break;
            }

            double[] direction = null;

            // Regularize Hessian until Cholesky succeeds.
            for (double lambda : REGULARIZATION_VALUES) {
                double[][] regularized = new double[n][n];

                for (int i = 0; i < n; i++) {
                    if (H[i].length != n) {
                        throw new OptimizationError("Hessian is not square.");
                    }

                    for (int j = 0; j < n; j++) {
                        if (Math.abs(H[i][j] - H[j][i]) > 1e-9) {
                            throw new OptimizationError("Hessian is not symmetric.");
                        }

                        regularized[i][j] = H[i][j];
                    }

                    regularized[i][i] += lambda;
                }

                double[] negativeGradient = new double[n];

                for (int i = 0; i < n; i++) {
                    negativeGradient[i] = -g[i];
                }

                try {
                    direction = solvePositiveDefinite(
                        regularized,
                        negativeGradient
                    );
                    break;
                } catch (OptimizationError ignored) {
                    direction = null;
                }
            }

            if (direction == null) {
                throw new OptimizationError("Unable to solve Newton system.");
            }

            double slope = dot(g, direction);

            if (slope >= 0) {
                throw new OptimizationError("Direction is not a descent direction.");
            }

            // Armijo backtracking.
            double step = 1.0;
            boolean accepted = false;

            while (step >= 1e-12) {
                double[] candidate = new double[n];

                for (int i = 0; i < n; i++) {
                    candidate[i] = x[i] + step * direction[i];
                }

                double candidateValue = objective(candidate);

                if (
                    Double.isFinite(candidateValue) &&
                    candidateValue <= value + 1e-4 * step * slope
                ) {
                    x = candidate;
                    accepted = true;
                    break;
                }

                step *= 0.5;
            }

            if (!accepted) {
                return new Result(
                    x.clone(), value, iteration, false,
                    gradientNorm, "Line search failed."
                );
            }
        }

        return new Result(
            x.clone(),
            objective(x),
            maxIterations,
            false,
            norm(gradient(x)),
            "Maximum iterations reached."
        );
    }

    public static void main(String[] args) {
        try {
            Result result = newtonMethod(
                new double[] {0.0, 0.0},
                DEFAULT_TOLERANCE,
                MAX_ITERATIONS
            );

            System.out.println("NEWTON'S METHOD OPTIMIZATION");
            System.out.println("----------------------------");
            System.out.println(
                "Optimal point: " + Arrays.toString(result.point())
            );

            System.out.printf("Minimum value: %.12f%n", result.value());
            System.out.println("Iterations: " + result.iterations());
            System.out.printf(
                "Gradient norm: %.3e%n",
                result.gradientNorm()
            );

            System.out.println("Converged: " + result.converged());
            System.out.println("Status: " + result.message());

            if (result.converged()) {
                if (
                    Math.abs(result.point()[0] - 8.0 / 7.0) > 1e-7 ||
                    Math.abs(result.point()[1] + 9.0 / 7.0) > 1e-7
                ) {
                    throw new OptimizationError("Verification failed.");
                }
            }

        } catch (RuntimeException error) {
            System.err.println("Optimization error: " + error.getMessage());
            System.exit(1);
        }
    }
}
