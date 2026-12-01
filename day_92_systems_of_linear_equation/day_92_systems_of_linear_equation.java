import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.TreeMap;
import java.util.stream.IntStream;

/*
 * Systems of Linear Equations
 * Gaussian Elimination, Row Reduction, and Matrix Rank
 *
 * Java 17
 *
 * Enterprise-oriented design:
 * - Immutable input models
 * - Explicit numerical policies
 * - Records for domain results
 * - Custom validation exceptions
 * - Dedicated solver service
 * - Rank-based classification
 * - Audit-friendly row-operation history
 * - Residual verification
 */

public class LinearSystemsEnterprise {

    enum Classification {
        UNIQUE,
        INFINITE,
        INCONSISTENT
    }

    enum OperationType {
        ROW_SWAP,
        ROW_NORMALIZATION,
        ROW_ELIMINATION
    }

    static final class MatrixValidationException
            extends IllegalArgumentException {

        MatrixValidationException(String message) {
            super(message);
        }
    }

    static final class NumericalPolicy {
        private final double tolerance;
        private final double verificationTolerance;

        NumericalPolicy(
                double tolerance,
                double verificationTolerance) {

            if (!Double.isFinite(tolerance) || tolerance <= 0) {
                throw new IllegalArgumentException(
                        "Tolerance must be finite and positive."
                );
            }

            if (!Double.isFinite(verificationTolerance) ||
                    verificationTolerance <= 0) {
                throw new IllegalArgumentException(
                        "Verification tolerance must be positive."
                );
            }

            this.tolerance = tolerance;
            this.verificationTolerance = verificationTolerance;
        }

        double tolerance() {
            return tolerance;
        }

        double verificationTolerance() {
            return verificationTolerance;
        }
    }

    static final class LinearSystem {
        private final String systemId;
        private final double[][] coefficients;
        private final double[] constants;

        LinearSystem(
                String systemId,
                double[][] coefficients,
                double[] constants) {

            this.systemId = Objects.requireNonNull(systemId);
            this.coefficients = deepCopy(coefficients);
            this.constants = constants.clone();

            validate();
        }

        private void validate() {
            if (systemId.isBlank()) {
                throw new MatrixValidationException(
                        "System identifier cannot be blank."
                );
            }

            if (coefficients.length == 0 ||
                    coefficients[0].length == 0) {
                throw new MatrixValidationException(
                        "Matrix must have at least one row and column."
                );
            }

            if (constants.length != coefficients.length) {
                throw new MatrixValidationException(
                        "Equation count and constant count differ."
                );
            }

            int columns = coefficients[0].length;

            for (double[] row : coefficients) {
                if (row.length != columns) {
                    throw new MatrixValidationException(
                            "Matrix is not rectangular."
                    );
                }

                for (double value : row) {
                    if (!Double.isFinite(value)) {
                        throw new MatrixValidationException(
                                "Matrix contains a non-finite value."
                        );
                    }
                }
            }

            for (double value : constants) {
                if (!Double.isFinite(value)) {
                    throw new MatrixValidationException(
                            "Constants contain a non-finite value."
                    );
                }
            }
        }

        String systemId() {
            return systemId;
        }

        int equationCount() {
            return coefficients.length;
        }

        int variableCount() {
            return coefficients[0].length;
        }

        double[][] coefficients() {
            return deepCopy(coefficients);
        }

        double[] constants() {
            return constants.clone();
        }

        private static double[][] deepCopy(double[][] input) {
            Objects.requireNonNull(input);

            return Arrays.stream(input)
                    .map(row -> row == null ? null : row.clone())
                    .toArray(double[][]::new);
        }
    }

    record RowOperation(
            OperationType type,
            int row,
            Integer otherRow,
            double factor) {
    }

    record SolverResult(
            String systemId,
            int coefficientRank,
            int augmentedRank,
            Classification classification,
            List<Double> solution,
            List<Integer> pivotColumns,
            List<Integer> freeVariables,
            List<List<Double>> rref,
            List<RowOperation> operationHistory) {

        SolverResult {
            solution = List.copyOf(solution);
            pivotColumns = List.copyOf(pivotColumns);
            freeVariables = List.copyOf(freeVariables);

            rref = rref.stream()
                    .map(List::copyOf)
                    .toList();

            operationHistory = List.copyOf(operationHistory);
        }
    }

    interface LinearSolver {
        SolverResult solve(LinearSystem system);
    }

    static final class GaussJordanSolver implements LinearSolver {

        private final NumericalPolicy policy;

        GaussJordanSolver(NumericalPolicy policy) {
            this.policy = Objects.requireNonNull(policy);
        }

        @Override
        public SolverResult solve(LinearSystem system) {
            Objects.requireNonNull(system);

            int m = system.equationCount();
            int n = system.variableCount();

            double[][] a = system.coefficients();
            double[] b = system.constants();

            double[][] augmented = new double[m][n + 1];

            for (int i = 0; i < m; i++) {
                System.arraycopy(a[i], 0, augmented[i], 0, n);
                augmented[i][n] = b[i];
            }

            List<Integer> pivots = new ArrayList<>();
            List<RowOperation> history = new ArrayList<>();

            int pivotRow = 0;
            double eps = policy.tolerance();

            for (int col = 0; col < n && pivotRow < m; col++) {

                int selected = pivotRow;

                for (int row = pivotRow + 1; row < m; row++) {
                    if (Math.abs(augmented[row][col]) >
                            Math.abs(augmented[selected][col])) {
                        selected = row;
                    }
                }

                if (Math.abs(augmented[selected][col]) <= eps) {
                    continue;
                }

                if (selected != pivotRow) {
                    double[] temp = augmented[selected];
                    augmented[selected] = augmented[pivotRow];
                    augmented[pivotRow] = temp;

                    history.add(new RowOperation(
                            OperationType.ROW_SWAP,
                            pivotRow,
                            selected,
                            0.0
                    ));
                }

                double pivot = augmented[pivotRow][col];

                for (int j = 0; j <= n; j++) {
                    augmented[pivotRow][j] /= pivot;
                }

                history.add(new RowOperation(
                        OperationType.ROW_NORMALIZATION,
                        pivotRow,
                        null,
                        1.0 / pivot
                ));

                for (int row = 0; row < m; row++) {
                    if (row == pivotRow) {
                        continue;
                    }

                    double factor = augmented[row][col];

                    if (Math.abs(factor) <= eps) {
                        augmented[row][col] = 0.0;
                        continue;
                    }

                    for (int j = 0; j <= n; j++) {
                        augmented[row][j] -=
                                factor * augmented[pivotRow][j];
                    }

                    history.add(new RowOperation(
                            OperationType.ROW_ELIMINATION,
                            row,
                            pivotRow,
                            -factor
                    ));
                }

                pivots.add(col);
                pivotRow++;
            }

            // Suppress floating-point residues.
            for (double[] row : augmented) {
                for (int j = 0; j <= n; j++) {
                    if (Math.abs(row[j]) <= eps) {
                        row[j] = 0.0;
                    }
                }
            }

            int rankA = pivots.size();

            boolean inconsistent = false;

            for (double[] row : augmented) {
                boolean zeroCoefficients = true;

                for (int j = 0; j < n; j++) {
                    if (Math.abs(row[j]) > eps) {
                        zeroCoefficients = false;
                        break;
                    }
                }

                if (zeroCoefficients &&
                        Math.abs(row[n]) > eps) {
                    inconsistent = true;
                    break;
                }
            }

            int rankAugmented =
                    rankA + (inconsistent ? 1 : 0);

            Classification classification;
            List<Double> solution = new ArrayList<>();

            if (inconsistent) {
                classification = Classification.INCONSISTENT;
            } else if (rankA == n) {
                classification = Classification.UNIQUE;

                double[] values = new double[n];

                for (int row = 0; row < pivots.size(); row++) {
                    values[pivots.get(row)] = augmented[row][n];
                }

                for (double value : values) {
                    solution.add(value);
                }
            } else {
                classification = Classification.INFINITE;
            }

            List<Integer> freeVariables = IntStream.range(0, n)
                    .filter(col -> !pivots.contains(col))
                    .boxed()
                    .toList();

            List<List<Double>> rref = new ArrayList<>();

            for (double[] row : augmented) {
                List<Double> values = new ArrayList<>();

                for (double value : row) {
                    values.add(value);
                }

                rref.add(values);
            }

            return new SolverResult(
                    system.systemId(),
                    rankA,
                    rankAugmented,
                    classification,
                    solution,
                    pivots,
                    freeVariables,
                    rref,
                    history
            );
        }
    }

    static final class VerificationService {

        private final NumericalPolicy policy;

        VerificationService(NumericalPolicy policy) {
            this.policy = policy;
        }

        boolean verify(
                LinearSystem system,
                SolverResult result) {

            if (result.classification() != Classification.UNIQUE) {
                return false;
            }

            double[][] a = system.coefficients();
            double[] b = system.constants();

            List<Double> x = result.solution();

            if (x.size() != system.variableCount()) {
                return false;
            }

            for (int i = 0; i < a.length; i++) {
                double actual = 0.0;

                for (int j = 0; j < x.size(); j++) {
                    actual += a[i][j] * x.get(j);
                }

                double limit = policy.verificationTolerance()
                        * Math.max(1.0, Math.abs(b[i]));

                if (Math.abs(actual - b[i]) > limit) {
                    return false;
                }
            }

            return true;
        }
    }

    static final class LinearSystemService {

        private final LinearSolver solver;
        private final VerificationService verifier;

        LinearSystemService(
                LinearSolver solver,
                VerificationService verifier) {

            this.solver = solver;
            this.verifier = verifier;
        }

        SolverResult process(LinearSystem system) {
            SolverResult result = solver.solve(system);

            if (result.classification() == Classification.UNIQUE &&
                    !verifier.verify(system, result)) {
                throw new ArithmeticException(
                        "Solution failed residual verification."
                );
            }

            if (result.coefficientRank() > result.augmentedRank()) {
                throw new IllegalStateException("Invalid rank relationship.");
            }

            return result;
        }

        List<SolverResult> processBatch(
                List<LinearSystem> systems) {

            return systems.stream()
                    .map(this::process)
                    .toList();
        }
    }

    static void display(SolverResult result) {
        System.out.println("\n========================================");
        System.out.println("System: " + result.systemId());
        System.out.println("========================================");

        System.out.println(
                "Coefficient rank: " + result.coefficientRank()
        );

        System.out.println(
                "Augmented rank: " + result.augmentedRank()
        );

        System.out.println(
                "Classification: " + result.classification()
        );

        System.out.println("RREF:");

        result.rref().forEach(System.out::println);

        System.out.println(
                "Pivot columns: " + result.pivotColumns()
        );

        System.out.println(
                "Free variables: " + result.freeVariables()
        );

        if (!result.solution().isEmpty()) {
            System.out.println("Solution: " + result.solution());
        }

        System.out.println(
                "Recorded operations: " + result.operationHistory().size()
        );
    }

    public static void main(String[] args) {

        try {
            NumericalPolicy policy =
                    new NumericalPolicy(1e-10, 1e-8);

            LinearSolver solver = new GaussJordanSolver(policy);

            VerificationService verifier =
                    new VerificationService(policy);

            LinearSystemService service =
                    new LinearSystemService(solver, verifier);

            List<LinearSystem> systems = List.of(

                    new LinearSystem(
                            "SYS-001-UNIQUE",
                            new double[][]{
                                    {2, 1},
                                    {1, -1}
                            },
                            new double[]{5, 1}
                    ),

                    new LinearSystem(
                            "SYS-002-INFINITE",
                            new double[][]{
                                    {1, 2},
                                    {2, 4}
                            },
                            new double[]{3, 6}
                    ),

                    new LinearSystem(
                            "SYS-003-INCONSISTENT",
                            new double[][]{
                                    {1, 2},
                                    {2, 4}
                            },
                            new double[]{3, 7}
                    ),

                    new LinearSystem(
                            "SYS-004-OVERDETERMINED",
                            new double[][]{
                                    {1, 1},
                                    {2, 1},
                                    {3, 2}
                            },
                            new double[]{3, 4, 7}
                    )
            );

            List<SolverResult> results =
                    service.processBatch(systems);

            results.forEach(LinearSystemsEnterprise::display);

            // Verify the mathematical classification rules.
            if (results.get(0).classification() !=
                    Classification.UNIQUE) {
                throw new AssertionError("Unique classification failed.");
            }

            if (results.get(1).classification() !=
                    Classification.INFINITE) {
                throw new AssertionError("Infinite classification failed.");
            }

            if (results.get(2).classification() !=
                    Classification.INCONSISTENT) {
                throw new AssertionError("Inconsistent classification failed.");
            }

            if (results.get(2).coefficientRank() >=
                    results.get(2).augmentedRank()) {
                throw new AssertionError("Inconsistent ranks are invalid.");
            }

            // Zero matrix and zero constants.
            LinearSystem zeroSystem = new LinearSystem(
                    "SYS-005-ZERO",
                    new double[][]{
                            {0, 0},
                            {0, 0}
                    },
                    new double[]{0, 0}
            );

            SolverResult zeroResult = service.process(zeroSystem);

            if (zeroResult.classification() != Classification.INFINITE) {
                throw new AssertionError("Zero system test failed.");
            }

            // The input is immutable from the caller's perspective.
            double[][] original = systems.get(0).coefficients();
            original[0][0] = 999;

            if (systems.get(0).coefficients()[0][0] != 2) {
                throw new AssertionError("Input isolation failed.");
            }

            System.out.println("\nAll enterprise validation checks passed.");

        } catch (Exception exception) {
            System.err.println(
                    "Processing failed: " + exception.getMessage()
            );
            System.exit(1);
        }
    }
}
