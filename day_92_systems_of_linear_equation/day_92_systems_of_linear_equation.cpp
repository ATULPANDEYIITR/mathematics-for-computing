#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <numeric>
#include <optional>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

/*
 * Systems of Linear Equations
 * Gaussian Elimination, Row Reduction, and Matrix Rank
 *
 * C++17
 *
 * Numerical engineering perspective:
 * - Partial pivoting
 * - Gauss-Jordan elimination
 * - Rank determination
 * - Rectangular systems
 * - Numerical residual verification
 * - Explicit domain modeling
 */

enum class Classification {
    Unique,
    Infinite,
    Inconsistent
};

string classificationName(Classification value) {
    switch (value) {
        case Classification::Unique:
            return "Unique solution";
        case Classification::Infinite:
            return "Infinitely many solutions";
        case Classification::Inconsistent:
            return "Inconsistent system";
    }

    throw logic_error("Unknown classification.");
}

struct Matrix {
    vector<vector<double>> values;
    size_t rows;
    size_t columns;

    explicit Matrix(vector<vector<double>> input)
        : values(move(input)),
          rows(values.size()),
          columns(values.empty() ? 0 : values[0].size()) {

        if (rows == 0 || columns == 0) {
            throw invalid_argument("Matrix cannot be empty.");
        }

        for (const auto& row : values) {
            if (row.size() != columns) {
                throw invalid_argument(
                    "Matrix rows must have equal dimensions."
                );
            }

            for (double value : row) {
                if (!isfinite(value)) {
                    throw invalid_argument(
                        "Matrix values must be finite."
                    );
                }
            }
        }
    }
};

struct LinearSystem {
    Matrix coefficients;
    vector<double> constants;

    LinearSystem(
        vector<vector<double>> a,
        vector<double> b
    )
        : coefficients(move(a)), constants(move(b)) {

        if (constants.size() != coefficients.rows) {
            throw invalid_argument(
                "Equation count must match constant count."
            );
        }

        for (double value : constants) {
            if (!isfinite(value)) {
                throw invalid_argument(
                    "Constants must be finite."
                );
            }
        }
    }
};

struct RowOperation {
    string operation;
    size_t row;
    optional<size_t> otherRow;
    double factor;
};

struct Solution {
    Classification classification;
    size_t coefficientRank;
    size_t augmentedRank;
    vector<double> values;
    vector<size_t> pivotColumns;
    vector<size_t> freeVariables;
    vector<vector<double>> rref;
    vector<RowOperation> operations;
};

class GaussianEliminationSolver {
private:
    double tolerance;

public:
    explicit GaussianEliminationSolver(double eps = 1e-10)
        : tolerance(eps) {

        if (!isfinite(eps) || eps <= 0) {
            throw invalid_argument(
                "Tolerance must be finite and positive."
            );
        }
    }

    Solution solve(const LinearSystem& system) const {
        const size_t m = system.coefficients.rows;
        const size_t n = system.coefficients.columns;

        vector<vector<double>> matrix(
            m,
            vector<double>(n + 1, 0.0)
        );

        for (size_t i = 0; i < m; ++i) {
            for (size_t j = 0; j < n; ++j) {
                matrix[i][j] =
                    system.coefficients.values[i][j];
            }

            matrix[i][n] = system.constants[i];
        }

        vector<size_t> pivots;
        vector<RowOperation> operations;

        size_t pivotRow = 0;

        for (size_t col = 0;
             col < n && pivotRow < m;
             ++col) {

            // Partial pivoting minimizes the immediate
            // amplification of floating-point errors.
            size_t selected = pivotRow;

            for (size_t row = pivotRow + 1; row < m; ++row) {
                if (abs(matrix[row][col]) >
                    abs(matrix[selected][col])) {
                    selected = row;
                }
            }

            if (abs(matrix[selected][col]) <= tolerance) {
                continue;
            }

            if (selected != pivotRow) {
                swap(matrix[selected], matrix[pivotRow]);

                operations.push_back({
                    "swap",
                    pivotRow,
                    selected,
                    0.0
                });
            }

            const double pivot = matrix[pivotRow][col];

            for (size_t j = 0; j <= n; ++j) {
                matrix[pivotRow][j] /= pivot;
            }

            operations.push_back({
                "normalize",
                pivotRow,
                nullopt,
                1.0 / pivot
            });

            // Eliminate pivot column in all other rows.
            for (size_t row = 0; row < m; ++row) {
                if (row == pivotRow) {
                    continue;
                }

                const double factor = matrix[row][col];

                if (abs(factor) <= tolerance) {
                    matrix[row][col] = 0.0;
                    continue;
                }

                for (size_t j = 0; j <= n; ++j) {
                    matrix[row][j] -=
                        factor * matrix[pivotRow][j];
                }

                operations.push_back({
                    "eliminate",
                    row,
                    pivotRow,
                    -factor
                });
            }

            pivots.push_back(col);
            ++pivotRow;
        }

        // Normalize negligible floating-point residues.
        for (auto& row : matrix) {
            for (double& value : row) {
                if (abs(value) <= tolerance) {
                    value = 0.0;
                }
            }
        }

        const size_t rankA = pivots.size();

        bool inconsistent = false;

        for (size_t row = 0; row < m; ++row) {
            bool zeroCoefficients = true;

            for (size_t col = 0; col < n; ++col) {
                if (abs(matrix[row][col]) > tolerance) {
                    zeroCoefficients = false;
                    break;
                }
            }

            if (zeroCoefficients &&
                abs(matrix[row][n]) > tolerance) {
                inconsistent = true;
                break;
            }
        }

        const size_t rankAugmented =
            rankA + (inconsistent ? 1 : 0);

        Classification classification;
        vector<double> solution(n, 0.0);

        if (inconsistent) {
            classification = Classification::Inconsistent;
            solution.clear();
        } else if (rankA == n) {
            classification = Classification::Unique;

            for (size_t row = 0; row < pivots.size(); ++row) {
                solution[pivots[row]] = matrix[row][n];
            }
        } else {
            classification = Classification::Infinite;
            solution.clear();
        }

        vector<bool> isPivot(n, false);

        for (size_t col : pivots) {
            isPivot[col] = true;
        }

        vector<size_t> freeVariables;

        for (size_t col = 0; col < n; ++col) {
            if (!isPivot[col]) {
                freeVariables.push_back(col);
            }
        }

        return {
            classification,
            rankA,
            rankAugmented,
            solution,
            pivots,
            freeVariables,
            matrix,
            operations
        };
    }

    bool verify(
        const LinearSystem& system,
        const vector<double>& solution,
        double eps = 1e-8
    ) const {
        if (solution.size() != system.coefficients.columns) {
            return false;
        }

        for (size_t i = 0; i < system.coefficients.rows; ++i) {
            double actual = 0.0;

            for (size_t j = 0; j < solution.size(); ++j) {
                actual +=
                    system.coefficients.values[i][j] * solution[j];
            }

            if (abs(actual - system.constants[i]) >
                eps * max(1.0, abs(system.constants[i]))) {
                return false;
            }
        }

        return true;
    }
};

void display(const string& name, const Solution& result) {
    cout << "\n========================================\n";
    cout << name << '\n';
    cout << "========================================\n";

    cout << "Coefficient rank: "
         << result.coefficientRank << '\n';

    cout << "Augmented rank: "
         << result.augmentedRank << '\n';

    cout << "Classification: "
         << classificationName(result.classification) << '\n';

    cout << "\nReduced Row Echelon Form:\n";

    for (const auto& row : result.rref) {
        for (double value : row) {
            cout << setw(12) << setprecision(6)
                 << value << ' ';
        }
        cout << '\n';
    }

    cout << "\nPivot columns: ";

    for (size_t col : result.pivotColumns) {
        cout << col << ' ';
    }

    cout << "\nFree variables: ";

    for (size_t col : result.freeVariables) {
        cout << col << ' ';
    }

    if (result.classification == Classification::Unique) {
        cout << "\nSolution: ";

        for (double value : result.values) {
            cout << value << ' ';
        }
    }

    cout << "\nRow operations: "
         << result.operations.size() << '\n';
}

int main() {
    try {
        GaussianEliminationSolver solver;

        vector<LinearSystem> examples;

        examples.emplace_back(
            vector<vector<double>>{
                {2, 1},
                {1, -1}
            },
            vector<double>{5, 1}
        );

        examples.emplace_back(
            vector<vector<double>>{
                {1, 2},
                {2, 4}
            },
            vector<double>{3, 6}
        );

        examples.emplace_back(
            vector<vector<double>>{
                {1, 2},
                {2, 4}
            },
            vector<double>{3, 7}
        );

        examples.emplace_back(
            vector<vector<double>>{
                {1, 1},
                {2, 1},
                {3, 2}
            },
            vector<double>{3, 4, 7}
        );

        const vector<string> names{
            "Unique solution",
            "Infinite solutions",
            "Inconsistent system",
            "Overdetermined system"
        };

        vector<Solution> results;

        for (size_t i = 0; i < examples.size(); ++i) {
            Solution result = solver.solve(examples[i]);

            display(names[i], result);
            results.push_back(move(result));
        }

        // Validate the unique solution against the original system.
        if (!solver.verify(examples[0], results[0].values)) {
            throw runtime_error("Solution verification failed.");
        }

        // Rank consistency conditions.
        if (results[0].coefficientRank !=
            results[0].augmentedRank) {
            throw runtime_error("Invalid unique-system ranks.");
        }

        if (results[1].coefficientRank != 1 ||
            results[1].augmentedRank != 1) {
            throw runtime_error("Invalid infinite-system ranks.");
        }

        if (results[2].coefficientRank >=
            results[2].augmentedRank) {
            throw runtime_error("Inconsistency was not detected.");
        }

        // Zero matrix with zero right-hand side.
        LinearSystem zeroSystem(
            {{0, 0}, {0, 0}},
            {0, 0}
        );

        Solution zeroResult = solver.solve(zeroSystem);

        if (zeroResult.classification != Classification::Infinite) {
            throw runtime_error("Zero system classification failed.");
        }

        // Invalid input handling.
        try {
            LinearSystem invalid(
                {{1, 2}, {3}},
                {4, 5}
            );

            throw runtime_error("Invalid matrix was accepted.");
        } catch (const invalid_argument&) {
            cout << "\nInvalid matrix correctly rejected.\n";
        }

        cout << "\nAll validation checks passed.\n";

    } catch (const exception& error) {
        cerr << "Error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
