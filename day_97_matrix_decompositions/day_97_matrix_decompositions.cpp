#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <limits>
#include <numeric>
#include <stdexcept>
#include <string>
#include <vector>

using Matrix = std::vector<std::vector<double>>;

constexpr double EPSILON = 1e-12;

class MatrixError : public std::runtime_error {
public:
    using std::runtime_error::runtime_error;
};

class DimensionError : public MatrixError {
public:
    using MatrixError::MatrixError;
};

class SingularMatrixError : public MatrixError {
public:
    using MatrixError::MatrixError;
};

class ConvergenceError : public MatrixError {
public:
    using MatrixError::MatrixError;
};

void validate(const Matrix& a) {
    if (a.empty() || a.front().empty()) {
        throw DimensionError("Matrix cannot be empty.");
    }

    const std::size_t columns = a.front().size();

    for (const auto& row : a) {
        if (row.size() != columns) {
            throw DimensionError("Matrix must be rectangular.");
        }

        for (double value : row) {
            if (!std::isfinite(value)) {
                throw MatrixError("Matrix elements must be finite.");
            }
        }
    }
}

Matrix identity(std::size_t n) {
    Matrix result(n, std::vector<double>(n, 0.0));

    for (std::size_t i = 0; i < n; ++i) {
        result[i][i] = 1.0;
    }

    return result;
}

Matrix transpose(const Matrix& a) {
    validate(a);

    Matrix result(a.front().size(), std::vector<double>(a.size()));

    for (std::size_t i = 0; i < a.size(); ++i) {
        for (std::size_t j = 0; j < a.front().size(); ++j) {
            result[j][i] = a[i][j];
        }
    }

    return result;
}

Matrix multiply(const Matrix& a, const Matrix& b) {
    validate(a);
    validate(b);

    if (a.front().size() != b.size()) {
        throw DimensionError("Incompatible multiplication dimensions.");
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

double frobeniusNorm(const Matrix& a) {
    validate(a);

    double sum = 0.0;

    for (const auto& row : a) {
        for (double value : row) {
            sum += value * value;
        }
    }

    return std::sqrt(sum);
}

double differenceNorm(const Matrix& a, const Matrix& b) {
    validate(a);
    validate(b);

    if (a.size() != b.size() ||
        a.front().size() != b.front().size()) {
        throw DimensionError("Matrix dimensions must match.");
    }

    Matrix difference = a;

    for (std::size_t i = 0; i < a.size(); ++i) {
        for (std::size_t j = 0; j < a.front().size(); ++j) {
            difference[i][j] -= b[i][j];
        }
    }

    return frobeniusNorm(difference);
}

void printMatrix(const std::string& name, const Matrix& a) {
    std::cout << "\n" << name << ":\n";

    for (const auto& row : a) {
        for (double value : row) {
            std::cout << std::setw(12) << value << " ";
        }
        std::cout << '\n';
    }
}

struct LUResult {
    Matrix L;
    Matrix U;
    Matrix P;
    int swaps;

    double determinant() const {
        double result = swaps % 2 ? -1.0 : 1.0;

        for (std::size_t i = 0; i < U.size(); ++i) {
            result *= U[i][i];
        }

        return result;
    }
};

struct QRResult {
    Matrix Q;
    Matrix R;
};

struct EigenResult {
    std::vector<double> values;
    Matrix vectors;
    std::size_t iterations;
};

class DecompositionEngine {
private:
    double tolerance_;
    std::size_t maxIterations_;

public:
    explicit DecompositionEngine(
        double tolerance = 1e-10,
        std::size_t maxIterations = 10000
    ) : tolerance_(tolerance), maxIterations_(maxIterations) {
        if (!std::isfinite(tolerance_) || tolerance_ <= 0 ||
            maxIterations_ == 0) {
            throw std::invalid_argument("Invalid algorithm configuration.");
        }
    }

    LUResult lu(const Matrix& input) const {
        validate(input);

        const std::size_t n = input.size();

        if (input.front().size() != n) {
            throw DimensionError("LU requires a square matrix.");
        }

        Matrix U = input;
        Matrix L = identity(n);
        Matrix P = identity(n);

        double scale = 0.0;

        for (const auto& row : input) {
            for (double value : row) {
                scale = std::max(scale, std::abs(value));
            }
        }

        if (scale == 0.0) {
            throw SingularMatrixError("Zero matrix is singular.");
        }

        int swaps = 0;

        for (std::size_t k = 0; k < n; ++k) {
            std::size_t pivot = k;

            for (std::size_t i = k + 1; i < n; ++i) {
                if (std::abs(U[i][k]) > std::abs(U[pivot][k])) {
                    pivot = i;
                }
            }

            if (std::abs(U[pivot][k]) <= tolerance_ * scale) {
                throw SingularMatrixError("Numerically singular pivot.");
            }

            if (pivot != k) {
                std::swap(U[k], U[pivot]);
                std::swap(P[k], P[pivot]);

                for (std::size_t j = 0; j < k; ++j) {
                    std::swap(L[k][j], L[pivot][j]);
                }

                ++swaps;
            }

            for (std::size_t i = k + 1; i < n; ++i) {
                const double factor = U[i][k] / U[k][k];

                L[i][k] = factor;
                U[i][k] = 0.0;

                for (std::size_t j = k + 1; j < n; ++j) {
                    U[i][j] -= factor * U[k][j];
                }
            }
        }

        return {L, U, P, swaps};
    }

    std::vector<double> solve(
        const Matrix& input,
        const std::vector<double>& b
    ) const {
        const LUResult decomposition = lu(input);
        const std::size_t n = input.size();

        if (b.size() != n) {
            throw DimensionError("Right-hand side dimension mismatch.");
        }

        for (double value : b) {
            if (!std::isfinite(value)) {
                throw MatrixError("Right-hand side must be finite.");
            }
        }

        std::vector<double> pb(n, 0.0);

        for (std::size_t i = 0; i < n; ++i) {
            for (std::size_t j = 0; j < n; ++j) {
                pb[i] += decomposition.P[i][j] * b[j];
            }
        }

        std::vector<double> y(n, 0.0);
        std::vector<double> x(n, 0.0);

        for (std::size_t i = 0; i < n; ++i) {
            double value = pb[i];

            for (std::size_t j = 0; j < i; ++j) {
                value -= decomposition.L[i][j] * y[j];
            }

            y[i] = value / decomposition.L[i][i];
        }

        for (int i = static_cast<int>(n) - 1; i >= 0; --i) {
            double value = y[i];

            for (std::size_t j = i + 1; j < n; ++j) {
                value -= decomposition.U[i][j] * x[j];
            }

            x[i] = value / decomposition.U[i][i];
        }

        return x;
    }

    QRResult qr(const Matrix& input) const {
        validate(input);

        const std::size_t m = input.size();
        const std::size_t n = input.front().size();

        if (m < n) {
            throw DimensionError("QR requires rows >= columns.");
        }

        Matrix R = input;
        Matrix Q = identity(m);

        for (std::size_t k = 0; k < n; ++k) {
            std::vector<double> v(m - k, 0.0);

            double magnitude = 0.0;

            for (std::size_t i = k; i < m; ++i) {
                magnitude = std::hypot(magnitude, R[i][k]);
                v[i - k] = R[i][k];
            }

            if (magnitude <= EPSILON) {
                continue;
            }

            const double alpha =
                -std::copysign(magnitude, v[0] == 0 ? 1.0 : v[0]);

            v[0] -= alpha;

            double vNorm = 0.0;

            for (double value : v) {
                vNorm = std::hypot(vNorm, value);
            }

            if (vNorm <= EPSILON) {
                continue;
            }

            for (double& value : v) {
                value /= vNorm;
            }

            for (std::size_t j = k; j < n; ++j) {
                double projection = 0.0;

                for (std::size_t i = k; i < m; ++i) {
                    projection += v[i - k] * R[i][j];
                }

                for (std::size_t i = k; i < m; ++i) {
                    R[i][j] -= 2.0 * projection * v[i - k];
                }
            }

            for (std::size_t i = 0; i < m; ++i) {
                double projection = 0.0;

                for (std::size_t j = k; j < m; ++j) {
                    projection += Q[i][j] * v[j - k];
                }

                for (std::size_t j = k; j < m; ++j) {
                    Q[i][j] -= 2.0 * projection * v[j - k];
                }
            }
        }

        return {Q, R};
    }

    std::vector<double> leastSquares(
        const Matrix& input,
        const std::vector<double>& b
    ) const {
        validate(input);

        const std::size_t m = input.size();
        const std::size_t n = input.front().size();

        if (m < n || b.size() != m) {
            throw DimensionError("Invalid least-squares dimensions.");
        }

        const QRResult result = qr(input);

        std::vector<double> qtB(n, 0.0);

        for (std::size_t i = 0; i < n; ++i) {
            for (std::size_t j = 0; j < m; ++j) {
                qtB[i] += result.Q[j][i] * b[j];
            }
        }

        std::vector<double> x(n, 0.0);

        for (int i = static_cast<int>(n) - 1; i >= 0; --i) {
            if (std::abs(result.R[i][i]) <= EPSILON) {
                throw SingularMatrixError(
                    "Least-squares system is rank deficient."
                );
            }

            double value = qtB[i];

            for (std::size_t j = i + 1; j < n; ++j) {
                value -= result.R[i][j] * x[j];
            }

            x[i] = value / result.R[i][i];
        }

        return x;
    }

    EigenResult eigenSymmetric(const Matrix& input) const {
        validate(input);

        const std::size_t n = input.size();

        if (input.front().size() != n) {
            throw DimensionError("Eigen decomposition requires square input.");
        }

        Matrix A = input;
        Matrix V = identity(n);

        double scale = 1.0;

        for (const auto& row : A) {
            for (double value : row) {
                scale = std::max(scale, std::abs(value));
            }
        }

        for (std::size_t i = 0; i < n; ++i) {
            for (std::size_t j = i + 1; j < n; ++j) {
                if (std::abs(A[i][j] - A[j][i]) >
                    tolerance_ * scale) {
                    throw MatrixError("Matrix must be symmetric.");
                }
            }
        }

        if (n == 1) {
            return {{A[0][0]}, V, 0};
        }

        for (std::size_t iteration = 0;
             iteration < maxIterations_;
             ++iteration) {

            std::size_t p = 0;
            std::size_t q = 1;

            for (std::size_t i = 0; i < n; ++i) {
                for (std::size_t j = i + 1; j < n; ++j) {
                    if (std::abs(A[i][j]) > std::abs(A[p][q])) {
                        p = i;
                        q = j;
                    }
                }
            }

            if (std::abs(A[p][q]) <= tolerance_ * scale) {
                std::vector<std::size_t> order(n);
                std::iota(order.begin(), order.end(), 0);

                std::sort(order.begin(), order.end(),
                    [&](std::size_t i, std::size_t j) {
                        return A[i][i] > A[j][j];
                    }
                );

                std::vector<double> values(n);
                Matrix vectors(n, std::vector<double>(n));

                for (std::size_t j = 0; j < n; ++j) {
                    values[j] = A[order[j]][order[j]];

                    for (std::size_t i = 0; i < n; ++i) {
                        vectors[i][j] = V[i][order[j]];
                    }
                }

                return {values, vectors, iteration};
            }

            const double tau =
                (A[q][q] - A[p][p]) / (2.0 * A[p][q]);

            const double t = tau == 0.0 ? 1.0 :
                std::copysign(1.0, tau) /
                (std::abs(tau) + std::hypot(1.0, tau));

            const double c = 1.0 / std::hypot(1.0, t);
            const double s = t * c;

            const double app = A[p][p];
            const double aqq = A[q][q];
            const double apq = A[p][q];

            A[p][p] = app - t * apq;
            A[q][q] = aqq + t * apq;
            A[p][q] = A[q][p] = 0.0;

            for (std::size_t k = 0; k < n; ++k) {
                if (k != p && k != q) {
                    const double akp = A[k][p];
                    const double akq = A[k][q];

                    A[k][p] = A[p][k] = c * akp - s * akq;
                    A[k][q] = A[q][k] = s * akp + c * akq;
                }

                const double vkp = V[k][p];
                const double vkq = V[k][q];

                V[k][p] = c * vkp - s * vkq;
                V[k][q] = s * vkp + c * vkq;
            }
        }

        throw ConvergenceError("Jacobi iteration failed to converge.");
    }
};

void runTests(const DecompositionEngine& engine) {
    const Matrix a = {{4, 3}, {6, 3}};

    const auto lu = engine.lu(a);

    if (differenceNorm(
        multiply(lu.P, a),
        multiply(lu.L, lu.U)
    ) > 1e-8) {
        throw MatrixError("LU reconstruction failed.");
    }

    if (std::abs(lu.determinant() + 6.0) > 1e-8) {
        throw MatrixError("Determinant validation failed.");
    }

    const auto solution = engine.solve(a, {10, 12});

    if (std::abs(solution[0] - 1.0) > 1e-8 ||
        std::abs(solution[1] - 2.0) > 1e-8) {
        throw MatrixError("LU solution validation failed.");
    }

    const Matrix rectangular = {
        {1, 1},
        {1, 2},
        {1, 3}
    };

    const auto qr = engine.qr(rectangular);

    if (differenceNorm(
        rectangular,
        multiply(qr.Q, qr.R)
    ) > 1e-8) {
        throw MatrixError("QR reconstruction failed.");
    }

    if (differenceNorm(
        multiply(transpose(qr.Q), qr.Q),
        identity(3)
    ) > 1e-8) {
        throw MatrixError("Q orthogonality validation failed.");
    }

    const auto coefficients = engine.leastSquares(
        rectangular, {1, 2, 2}
    );

    if (std::abs(coefficients[0] - 2.0 / 3.0) > 1e-8 ||
        std::abs(coefficients[1] - 0.5) > 1e-8) {
        throw MatrixError("Least-squares validation failed.");
    }

    const Matrix symmetric = {
        {4, 1},
        {1, 3}
    };

    const auto eigen = engine.eigenSymmetric(symmetric);

    Matrix diagonal = {
        {eigen.values[0], 0},
        {0, eigen.values[1]}
    };

    if (differenceNorm(
        symmetric,
        multiply(
            multiply(eigen.vectors, diagonal),
            transpose(eigen.vectors)
        )
    ) > 1e-8) {
        throw MatrixError("Eigen reconstruction failed.");
    }

    std::cout << "All numerical tests passed.\n";
}

int main() {
    try {
        DecompositionEngine engine(1e-10, 10000);

        runTests(engine);

        const Matrix A = {
            {4, 3},
            {6, 3}
        };

        const auto lu = engine.lu(A);

        printMatrix("Permutation matrix P", lu.P);
        printMatrix("Lower triangular matrix L", lu.L);
        printMatrix("Upper triangular matrix U", lu.U);

        std::cout << "\nDeterminant: "
                  << lu.determinant() << '\n';

        const auto solution = engine.solve(A, {10, 12});

        std::cout << "Linear system solution: ";

        for (double value : solution) {
            std::cout << value << " ";
        }

        std::cout << '\n';

        const Matrix rectangular = {
            {1, 1},
            {1, 2},
            {1, 3}
        };

        const auto qr = engine.qr(rectangular);

        printMatrix("Orthogonal matrix Q", qr.Q);
        printMatrix("Upper triangular matrix R", qr.R);

        const auto leastSquares =
            engine.leastSquares(rectangular, {1, 2, 2});

        std::cout << "\nLeast-squares coefficients: ";

        for (double value : leastSquares) {
            std::cout << value << " ";
        }

        std::cout << '\n';

        const Matrix symmetric = {
            {4, 1},
            {1, 3}
        };

        const auto eigen = engine.eigenSymmetric(symmetric);

        std::cout << "\nEigenvalues:\n";

        for (double value : eigen.values) {
            std::cout << value << '\n';
        }

        printMatrix("Eigenvectors", eigen.vectors);

        std::cout << "Jacobi iterations: "
                  << eigen.iterations << '\n';

        std::cout << "\nAll decomposition operations completed.\n";

    } catch (const std::exception& error) {
        std::cerr << "Execution failed: "
                  << error.what() << '\n';

        return 1;
    }

    return 0;
}
