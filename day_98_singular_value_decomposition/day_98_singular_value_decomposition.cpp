#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <limits>
#include <numeric>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

using Matrix = std::vector<std::vector<double>>;

class MatrixError : public std::runtime_error {
public:
    using std::runtime_error::runtime_error;
};

enum class ComputationStatus {
    Ready,
    Completed,
    Failed
};

struct SVDResult {
    Matrix U;
    std::vector<double> singularValues;
    Matrix VT;
    std::size_t rows = 0;
    std::size_t columns = 0;
    std::size_t rank = 0;
    double threshold = 0.0;

    Matrix reconstruct(std::size_t k) const {
        if (k > rank) {
            throw MatrixError("Approximation rank exceeds numerical rank.");
        }

        Matrix result(rows, std::vector<double>(columns, 0.0));

        for (std::size_t i = 0; i < rows; ++i) {
            for (std::size_t j = 0; j < columns; ++j) {
                for (std::size_t c = 0; c < k; ++c) {
                    result[i][j] +=
                        U[i][c] * singularValues[c] * VT[c][j];
                }
            }
        }

        return result;
    }

    std::vector<double> explainedVariance() const {
        std::vector<double> ratios;
        double total = 0.0;

        for (double value : singularValues) {
            total += value * value;
        }

        for (double value : singularValues) {
            ratios.push_back(
                total == 0.0 ? 0.0 : value * value / total
            );
        }

        return ratios;
    }

    std::size_t selectRank(double target) const {
        if (!(target > 0.0 && target <= 1.0)) {
            throw MatrixError("Variance target must be in (0, 1].");
        }

        double cumulative = 0.0;
        auto ratios = explainedVariance();

        for (std::size_t i = 0; i < ratios.size(); ++i) {
            cumulative += ratios[i];

            if (cumulative >= target) {
                return i + 1;
            }
        }

        return rank;
    }
};

class MatrixOperations {
public:
    static void validate(const Matrix& matrix) {
        if (matrix.empty() || matrix.front().empty()) {
            throw MatrixError("Matrix cannot be empty.");
        }

        const std::size_t columns = matrix.front().size();

        for (const auto& row : matrix) {
            if (row.size() != columns) {
                throw MatrixError("Matrix must be rectangular.");
            }

            for (double value : row) {
                if (!std::isfinite(value)) {
                    throw MatrixError("Matrix values must be finite.");
                }
            }
        }
    }

    static Matrix transpose(const Matrix& a) {
        Matrix result(
            a.front().size(),
            std::vector<double>(a.size())
        );

        for (std::size_t i = 0; i < a.size(); ++i) {
            for (std::size_t j = 0; j < a.front().size(); ++j) {
                result[j][i] = a[i][j];
            }
        }

        return result;
    }

    static Matrix multiply(const Matrix& a, const Matrix& b) {
        if (a.empty() || b.empty() ||
            a.front().size() != b.size()) {
            throw MatrixError("Incompatible matrix dimensions.");
        }

        Matrix result(
            a.size(),
            std::vector<double>(b.front().size(), 0.0)
        );

        for (std::size_t i = 0; i < a.size(); ++i) {
            for (std::size_t k = 0; k < b.size(); ++k) {
                for (std::size_t j = 0; j < b.front().size(); ++j) {
                    result[i][j] += a[i][k] * b[k][j];
                }
            }
        }

        return result;
    }

    static double frobeniusNorm(const Matrix& matrix) {
        double sum = 0.0;

        for (const auto& row : matrix) {
            for (double value : row) {
                sum += value * value;
            }
        }

        return std::sqrt(sum);
    }
};

struct EigenResult {
    std::vector<double> values;
    Matrix vectors;
};

class JacobiEigenSolver {
public:
    static EigenResult solve(
        const Matrix& input,
        double tolerance = 1e-12,
        std::size_t maxIterations = 10000
    ) {
        const std::size_t n = input.size();

        if (n == 0) {
            throw MatrixError("Eigenvalue matrix cannot be empty.");
        }

        Matrix a = input;
        Matrix vectors(n, std::vector<double>(n, 0.0));

        for (std::size_t i = 0; i < n; ++i) {
            vectors[i][i] = 1.0;

            if (a[i].size() != n) {
                throw MatrixError("Expected a square matrix.");
            }

            for (std::size_t j = i + 1; j < n; ++j) {
                if (std::abs(a[i][j] - a[j][i]) >
                    tolerance * std::max({
                        1.0,
                        std::abs(a[i][j]),
                        std::abs(a[j][i])
                    })) {
                    throw MatrixError("Matrix must be symmetric.");
                }

                a[i][j] = a[j][i] =
                    (a[i][j] + a[j][i]) / 2.0;
            }
        }

        double scale = 0.0;

        for (const auto& row : a) {
            for (double value : row) {
                scale = std::max(scale, std::abs(value));
            }
        }

        if (scale == 0.0) {
            return {
                std::vector<double>(n, 0.0),
                vectors
            };
        }

        for (std::size_t iteration = 0;
             iteration < maxIterations;
             ++iteration) {

            std::size_t p = 0;
            std::size_t q = 0;
            double maximum = 0.0;

            for (std::size_t i = 0; i < n; ++i) {
                for (std::size_t j = i + 1; j < n; ++j) {
                    if (std::abs(a[i][j]) > maximum) {
                        maximum = std::abs(a[i][j]);
                        p = i;
                        q = j;
                    }
                }
            }

            if (maximum <= tolerance * scale) {
                std::vector<std::size_t> order(n);
                std::iota(order.begin(), order.end(), 0);

                std::sort(order.begin(), order.end(),
                    [&](std::size_t x, std::size_t y) {
                        return a[x][x] > a[y][y];
                    });

                EigenResult result;
                result.values.resize(n);
                result.vectors.assign(n, std::vector<double>(n));

                for (std::size_t j = 0; j < n; ++j) {
                    result.values[j] = a[order[j]][order[j]];

                    for (std::size_t i = 0; i < n; ++i) {
                        result.vectors[i][j] = vectors[i][order[j]];
                    }
                }

                return result;
            }

            const double app = a[p][p];
            const double aqq = a[q][q];
            const double apq = a[p][q];

            const double tau = (aqq - app) / (2.0 * apq);

            const double t =
                std::copysign(
                    1.0 / (std::abs(tau) + std::hypot(1.0, tau)),
                    tau
                );

            const double c = 1.0 / std::hypot(1.0, t);
            const double s = t * c;

            a[p][p] = app - t * apq;
            a[q][q] = aqq + t * apq;
            a[p][q] = a[q][p] = 0.0;

            for (std::size_t k = 0; k < n; ++k) {
                if (k != p && k != q) {
                    const double kp = a[k][p];
                    const double kq = a[k][q];

                    a[k][p] = a[p][k] = c * kp - s * kq;
                    a[k][q] = a[q][k] = s * kp + c * kq;
                }

                const double vp = vectors[k][p];
                const double vq = vectors[k][q];

                vectors[k][p] = c * vp - s * vq;
                vectors[k][q] = s * vp + c * vq;
            }
        }

        throw MatrixError("Jacobi eigenvalue solver did not converge.");
    }
};

class SVDEngine {
private:
    ComputationStatus status = ComputationStatus::Ready;

public:
    SVDResult decompose(
        const Matrix& input,
        double relativeTolerance = 1e-10
    ) {
        if (relativeTolerance <= 0.0 ||
            !std::isfinite(relativeTolerance)) {
            throw MatrixError("Tolerance must be positive and finite.");
        }

        status = ComputationStatus::Ready;

        try {
            MatrixOperations::validate(input);

            const std::size_t m = input.size();
            const std::size_t n = input.front().size();

            Matrix gram = MatrixOperations::multiply(
                MatrixOperations::transpose(input),
                input
            );

            EigenResult eigen = JacobiEigenSolver::solve(gram);

            double largest = 0.0;

            for (double value : eigen.values) {
                largest = std::max(
                    largest,
                    std::sqrt(std::max(0.0, value))
                );
            }

            const double threshold = relativeTolerance * largest;

            SVDResult result;
            result.rows = m;
            result.columns = n;
            result.threshold = threshold;

            std::vector<std::vector<double>> uColumns;
            std::vector<std::vector<double>> vColumns;

            for (std::size_t component = 0; component < n; ++component) {
                const double sigma = std::sqrt(
                    std::max(0.0, eigen.values[component])
                );

                if (sigma <= threshold) {
                    continue;
                }

                std::vector<double> v(n);

                for (std::size_t j = 0; j < n; ++j) {
                    v[j] = eigen.vectors[j][component];
                }

                auto pivot = std::max_element(
                    v.begin(), v.end(),
                    [](double x, double y) {
                        return std::abs(x) < std::abs(y);
                    }
                );

                if (*pivot < 0.0) {
                    for (double& value : v) {
                        value = -value;
                    }
                }

                std::vector<double> u(m, 0.0);

                for (std::size_t i = 0; i < m; ++i) {
                    for (std::size_t j = 0; j < n; ++j) {
                        u[i] += input[i][j] * v[j];
                    }

                    u[i] /= sigma;
                }

                result.singularValues.push_back(sigma);
                uColumns.push_back(std::move(u));
                vColumns.push_back(std::move(v));
            }

            result.rank = result.singularValues.size();

            result.U.assign(
                m,
                std::vector<double>(result.rank, 0.0)
            );

            result.VT.assign(
                result.rank,
                std::vector<double>(n, 0.0)
            );

            for (std::size_t component = 0;
                 component < result.rank;
                 ++component) {

                for (std::size_t i = 0; i < m; ++i) {
                    result.U[i][component] = uColumns[component][i];
                }

                for (std::size_t j = 0; j < n; ++j) {
                    result.VT[component][j] = vColumns[component][j];
                }
            }

            status = ComputationStatus::Completed;
            return result;

        } catch (...) {
            status = ComputationStatus::Failed;
            throw;
        }
    }

    ComputationStatus getStatus() const {
        return status;
    }
};

void printMatrix(const Matrix& matrix) {
    for (const auto& row : matrix) {
        std::cout << "[ ";

        for (double value : row) {
            std::cout << std::setw(10) << value << " ";
        }

        std::cout << "]\n";
    }
}

void runTests() {
    SVDEngine engine;

    Matrix a = {
        {1.0, 0.0},
        {0.0, 2.0},
        {0.0, 0.0}
    };

    SVDResult result = engine.decompose(a);

    if (result.rank != 2 ||
        std::abs(result.singularValues[0] - 2.0) > 1e-8 ||
        std::abs(result.singularValues[1] - 1.0) > 1e-8) {
        throw MatrixError("SVD test failed.");
    }

    Matrix reconstructed = result.reconstruct(2);

    Matrix difference = a;

    for (std::size_t i = 0; i < a.size(); ++i) {
        for (std::size_t j = 0; j < a[0].size(); ++j) {
            difference[i][j] -= reconstructed[i][j];
        }
    }

    if (MatrixOperations::frobeniusNorm(difference) > 1e-8) {
        throw MatrixError("Reconstruction test failed.");
    }

    Matrix zero = {{0.0, 0.0}, {0.0, 0.0}};

    if (engine.decompose(zero).rank != 0) {
        throw MatrixError("Zero matrix test failed.");
    }

    Matrix dependent = {{1.0, 2.0}, {2.0, 4.0}};

    if (engine.decompose(dependent).rank != 1) {
        throw MatrixError("Rank-deficient matrix test failed.");
    }

    std::cout << "All tests passed.\n";
}

int main(int argc, char* argv[]) {
    try {
        if (argc > 1 && std::string(argv[1]) == "--test") {
            runTests();
            return 0;
        }

        Matrix data = {
            {4.0, 0.0, 0.0},
            {0.0, 3.0, 0.0},
            {0.0, 0.0, 1.0},
            {4.0, 0.0, 0.0}
        };

        SVDEngine engine;
        SVDResult result = engine.decompose(data);

        std::size_t k = 2;

        if (argc > 1) {
            const std::string argument = argv[1];

            if (argument == "--rank" && argc > 2) {
                k = static_cast<std::size_t>(std::stoul(argv[2]));
            }
        }

        if (k > result.rank) {
            throw MatrixError("Requested rank exceeds numerical rank.");
        }

        std::cout << std::fixed << std::setprecision(6);

        std::cout << "Original dimensions: "
                  << result.rows << " x " << result.columns << "\n";

        std::cout << "Numerical rank: " << result.rank << "\n";

        std::cout << "\nSingular values:\n";

        for (double value : result.singularValues) {
            std::cout << value << " ";
        }

        std::cout << "\n\nExplained variance ratios:\n";

        for (double value : result.explainedVariance()) {
            std::cout << value << " ";
        }

        std::cout << "\nSelected rank for 95% variance: "
                  << result.selectRank(0.95) << "\n";

        std::cout << "\nU matrix:\n";
        printMatrix(result.U);

        std::cout << "\nV transpose:\n";
        printMatrix(result.VT);

        std::cout << "\nRank-" << k << " approximation:\n";
        printMatrix(result.reconstruct(k));

        std::cout << "\nComputation status: "
                  << (engine.getStatus() == ComputationStatus::Completed
                      ? "COMPLETED" : "FAILED")
                  << "\n";

    } catch (const std::exception& error) {
        std::cerr << "Error: " << error.what() << "\n";
        return 1;
    }

    return 0;
}
