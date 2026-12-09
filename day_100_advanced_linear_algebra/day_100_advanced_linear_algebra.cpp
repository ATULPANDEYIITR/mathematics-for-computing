#include <algorithm>
#include <cassert>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <limits>
#include <numeric>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

namespace linalg {

using Vector = std::vector<double>;
using Matrix = std::vector<Vector>;

constexpr double EPSILON = 1e-10;

class AlgebraError : public std::runtime_error {
public:
    explicit AlgebraError(const std::string& message)
        : std::runtime_error(message) {}
};

void validateVector(const Vector& v) {
    if (v.empty()) {
        throw AlgebraError("Vector cannot be empty.");
    }

    for (double x : v) {
        if (!std::isfinite(x)) {
            throw AlgebraError("Vector contains non-finite values.");
        }
    }
}

std::pair<std::size_t, std::size_t> dimensions(const Matrix& a) {
    if (a.empty() || a.front().empty()) {
        throw AlgebraError("Matrix cannot be empty.");
    }

    const std::size_t columns = a.front().size();

    for (const auto& row : a) {
        if (row.size() != columns) {
            throw AlgebraError("Matrix must be rectangular.");
        }

        for (double x : row) {
            if (!std::isfinite(x)) {
                throw AlgebraError("Matrix contains non-finite values.");
            }
        }
    }

    return {a.size(), columns};
}

void validateSquare(const Matrix& a) {
    auto [rows, columns] = dimensions(a);

    if (rows != columns) {
        throw AlgebraError("Matrix must be square.");
    }
}

Matrix identity(std::size_t n) {
    if (n == 0) {
        throw AlgebraError("Identity dimension must be positive.");
    }

    Matrix result(n, Vector(n, 0.0));

    for (std::size_t i = 0; i < n; ++i) {
        result[i][i] = 1.0;
    }

    return result;
}

Matrix transpose(const Matrix& a) {
    auto [rows, columns] = dimensions(a);

    Matrix result(columns, Vector(rows));

    for (std::size_t i = 0; i < rows; ++i) {
        for (std::size_t j = 0; j < columns; ++j) {
            result[j][i] = a[i][j];
        }
    }

    return result;
}

double dot(const Vector& a, const Vector& b) {
    validateVector(a);
    validateVector(b);

    if (a.size() != b.size()) {
        throw AlgebraError("Vector dimensions differ.");
    }

    return std::inner_product(a.begin(), a.end(), b.begin(), 0.0);
}

double norm(const Vector& v) {
    return std::sqrt(dot(v, v));
}

Vector scale(const Vector& v, double scalar) {
    if (!std::isfinite(scalar)) {
        throw AlgebraError("Scalar must be finite.");
    }

    Vector result = v;

    for (double& x : result) {
        x *= scalar;
    }

    return result;
}

Vector subtract(const Vector& a, const Vector& b) {
    if (a.size() != b.size()) {
        throw AlgebraError("Vector dimensions differ.");
    }

    Vector result(a.size());

    for (std::size_t i = 0; i < a.size(); ++i) {
        result[i] = a[i] - b[i];
    }

    return result;
}

Vector multiply(const Matrix& a, const Vector& v) {
    auto [rows, columns] = dimensions(a);
    validateVector(v);

    if (columns != v.size()) {
        throw AlgebraError("Incompatible matrix-vector dimensions.");
    }

    Vector result(rows);

    for (std::size_t i = 0; i < rows; ++i) {
        result[i] = dot(a[i], v);
    }

    return result;
}

Matrix multiply(const Matrix& a, const Matrix& b) {
    auto [ar, ac] = dimensions(a);
    auto [br, bc] = dimensions(b);

    if (ac != br) {
        throw AlgebraError("Incompatible matrix dimensions.");
    }

    Matrix result(ar, Vector(bc, 0.0));

    for (std::size_t i = 0; i < ar; ++i) {
        for (std::size_t k = 0; k < ac; ++k) {
            for (std::size_t j = 0; j < bc; ++j) {
                result[i][j] += a[i][k] * b[k][j];
            }
        }
    }

    return result;
}

bool symmetric(const Matrix& a, double tolerance = EPSILON) {
    validateSquare(a);

    if (!std::isfinite(tolerance) || tolerance < 0) {
        throw AlgebraError("Invalid tolerance.");
    }

    const std::size_t n = a.size();

    for (std::size_t i = 0; i < n; ++i) {
        for (std::size_t j = i + 1; j < n; ++j) {
            if (std::abs(a[i][j] - a[j][i]) > tolerance) {
                return false;
            }
        }
    }

    return true;
}

double orthogonalityError(const Matrix& q) {
    Matrix gram = multiply(transpose(q), q);
    double error = 0.0;

    for (std::size_t i = 0; i < gram.size(); ++i) {
        for (std::size_t j = 0; j < gram.size(); ++j) {
            double expected = i == j ? 1.0 : 0.0;
            error = std::max(error, std::abs(gram[i][j] - expected));
        }
    }

    return error;
}

Matrix orthonormalize(const std::vector<Vector>& vectors) {
    if (vectors.empty()) {
        throw AlgebraError("At least one vector is required.");
    }

    const std::size_t dimension = vectors.front().size();
    std::vector<Vector> basis;

    for (const auto& original : vectors) {
        validateVector(original);

        if (original.size() != dimension) {
            throw AlgebraError("Inconsistent vector dimensions.");
        }

        Vector residual = original;

        // Modified Gram-Schmidt with reorthogonalization.
        for (int pass = 0; pass < 2; ++pass) {
            for (const auto& q : basis) {
                residual = subtract(
                    residual,
                    scale(q, dot(q, residual))
                );
            }
        }

        double length = norm(residual);

        if (length <= EPSILON) {
            throw AlgebraError("Linearly dependent basis vectors.");
        }

        basis.push_back(scale(residual, 1.0 / length));
    }

    return transpose(basis);
}

Vector project(const Vector& vector, const Matrix& q) {
    validateVector(vector);

    if (q.size() != vector.size()) {
        throw AlgebraError("Projection dimensions differ.");
    }

    if (orthogonalityError(q) > 1e-8) {
        throw AlgebraError("Projection basis is not orthonormal.");
    }

    Vector coefficients = multiply(transpose(q), vector);
    return multiply(q, coefficients);
}

Matrix projectionMatrix(const Matrix& q) {
    if (orthogonalityError(q) > 1e-8) {
        throw AlgebraError("Projection basis must be orthonormal.");
    }

    return multiply(q, transpose(q));
}

struct EigenPair {
    double value;
    Vector vector;
};

struct SpectralResult {
    std::vector<EigenPair> eigenpairs;
    std::size_t iterations;
    double residual;
};

class SpectralSolver {
private:
    double tolerance_;
    std::size_t maxIterations_;

public:
    explicit SpectralSolver(
        double tolerance = 1e-12,
        std::size_t maxIterations = 100000
    ) : tolerance_(tolerance), maxIterations_(maxIterations) {
        if (!std::isfinite(tolerance_) || tolerance_ <= 0) {
            throw AlgebraError("Tolerance must be positive and finite.");
        }

        if (maxIterations_ == 0) {
            throw AlgebraError("Iteration limit must be positive.");
        }
    }

    SpectralResult solve(const Matrix& input) const {
        validateSquare(input);

        if (!symmetric(input)) {
            throw AlgebraError("Spectral theorem requires a symmetric matrix.");
        }

        Matrix a = input;
        const std::size_t n = a.size();
        Matrix q = identity(n);

        double residual = 0.0;
        std::size_t iteration = 0;

        for (iteration = 1; iteration <= maxIterations_; ++iteration) {
            std::size_t p = 0;
            std::size_t r = 0;
            double largest = 0.0;

            for (std::size_t i = 0; i < n; ++i) {
                for (std::size_t j = i + 1; j < n; ++j) {
                    if (std::abs(a[i][j]) > largest) {
                        largest = std::abs(a[i][j]);
                        p = i;
                        r = j;
                    }
                }
            }

            residual = largest;

            if (largest <= tolerance_) {
                break;
            }

            double tau = (a[r][r] - a[p][p]) / (2.0 * a[p][r]);

            double t = tau == 0.0
                ? 1.0
                : std::copysign(1.0, tau)
                    / (std::abs(tau) + std::sqrt(1.0 + tau * tau));

            double c = 1.0 / std::sqrt(1.0 + t * t);
            double s = t * c;

            double app = a[p][p];
            double arr = a[r][r];
            double apr = a[p][r];

            a[p][p] = app - t * apr;
            a[r][r] = arr + t * apr;
            a[p][r] = 0.0;
            a[r][p] = 0.0;

            for (std::size_t k = 0; k < n; ++k) {
                if (k != p && k != r) {
                    double kp = a[k][p];
                    double kr = a[k][r];

                    a[k][p] = c * kp - s * kr;
                    a[p][k] = a[k][p];

                    a[k][r] = s * kp + c * kr;
                    a[r][k] = a[k][r];
                }

                double qp = q[k][p];
                double qr = q[k][r];

                q[k][p] = c * qp - s * qr;
                q[k][r] = s * qp + c * qr;
            }
        }

        if (iteration > maxIterations_) {
            throw AlgebraError("Jacobi algorithm failed to converge.");
        }

        std::vector<EigenPair> pairs;

        for (std::size_t i = 0; i < n; ++i) {
            Vector eigenvector(n);

            for (std::size_t j = 0; j < n; ++j) {
                eigenvector[j] = q[j][i];
            }

            pairs.push_back({
                a[i][i],
                scale(eigenvector, 1.0 / norm(eigenvector))
            });
        }

        std::sort(
            pairs.begin(),
            pairs.end(),
            [](const EigenPair& x, const EigenPair& y) {
                return x.value > y.value;
            }
        );

        Matrix eigenvectors(n, Vector(n));

        for (std::size_t j = 0; j < n; ++j) {
            for (std::size_t i = 0; i < n; ++i) {
                eigenvectors[i][j] = pairs[j].vector[i];
            }
        }

        if (orthogonalityError(eigenvectors) > 1e-8) {
            throw AlgebraError("Eigenvector orthogonality validation failed.");
        }

        return {pairs, iteration, residual};
    }
};

Matrix reconstruct(const SpectralResult& result) {
    if (result.eigenpairs.empty()) {
        throw AlgebraError("No eigenpairs available.");
    }

    const std::size_t n = result.eigenpairs.size();
    Matrix a(n, Vector(n, 0.0));

    for (const auto& pair : result.eigenpairs) {
        for (std::size_t i = 0; i < n; ++i) {
            for (std::size_t j = 0; j < n; ++j) {
                a[i][j] += pair.value * pair.vector[i] * pair.vector[j];
            }
        }
    }

    return a;
}

double frobeniusError(const Matrix& a, const Matrix& b) {
    auto [ar, ac] = dimensions(a);
    auto [br, bc] = dimensions(b);

    if (ar != br || ac != bc) {
        throw AlgebraError("Matrix dimensions differ.");
    }

    double sum = 0.0;

    for (std::size_t i = 0; i < ar; ++i) {
        for (std::size_t j = 0; j < ac; ++j) {
            double difference = a[i][j] - b[i][j];
            sum += difference * difference;
        }
    }

    return std::sqrt(sum);
}

double quadraticForm(const Matrix& a, const Vector& x) {
    return dot(x, multiply(a, x));
}

void printMatrix(const std::string& name, const Matrix& a) {
    std::cout << "\n" << name << "\n";

    for (const auto& row : a) {
        for (double value : row) {
            std::cout << std::setw(14) << std::fixed
                      << std::setprecision(8) << value;
        }

        std::cout << '\n';
    }
}

void runTests() {
    SpectralSolver solver;

    Matrix a = {
        {4, 1, 1},
        {1, 3, 0},
        {1, 0, 2}
    };

    SpectralResult result = solver.solve(a);

    assert(frobeniusError(a, reconstruct(result)) < 1e-8);

    Matrix q(3, Vector(3));

    for (std::size_t j = 0; j < 3; ++j) {
        for (std::size_t i = 0; i < 3; ++i) {
            q[i][j] = result.eigenpairs[j].vector[i];
        }
    }

    assert(orthogonalityError(q) < 1e-8);

    for (const auto& pair : result.eigenpairs) {
        Vector av = multiply(a, pair.vector);
        Vector lv = scale(pair.vector, pair.value);

        assert(norm(subtract(av, lv)) < 1e-8);
    }

    Matrix basis = orthonormalize({
        {1, 0, 0},
        {0, 1, 0}
    });

    Vector projected = project({3, 4, 5}, basis);

    assert(std::abs(projected[0] - 3.0) < 1e-8);
    assert(std::abs(projected[1] - 4.0) < 1e-8);
    assert(std::abs(projected[2]) < 1e-8);

    Matrix p = projectionMatrix(basis);

    assert(frobeniusError(p, multiply(p, p)) < 1e-8);
    assert(frobeniusError(p, transpose(p)) < 1e-8);

    bool rejected = false;

    try {
        solver.solve({{1, 2}, {0, 1}});
    } catch (const AlgebraError&) {
        rejected = true;
    }

    assert(rejected);

    rejected = false;

    try {
        orthonormalize({{1, 2}, {2, 4}});
    } catch (const AlgebraError&) {
        rejected = true;
    }

    assert(rejected);

    std::cout << "\nAll C++17 validation tests passed.\n";
}

} // namespace linalg

int main() {
    using namespace linalg;

    try {
        std::cout << "ADVANCED LINEAR ALGEBRA\n";
        std::cout << "=======================\n";

        Matrix a = {
            {4, 1, 1},
            {1, 3, 0},
            {1, 0, 2}
        };

        printMatrix("Original symmetric matrix:", a);

        SpectralSolver solver;
        SpectralResult result = solver.solve(a);

        std::cout << "\nEigenvalues and eigenvectors:\n";

        for (std::size_t i = 0; i < result.eigenpairs.size(); ++i) {
            const auto& pair = result.eigenpairs[i];

            std::cout << "lambda_" << i + 1
                      << " = " << std::setprecision(12)
                      << pair.value << "\n";

            std::cout << "Eigenvector: ";

            for (double x : pair.vector) {
                std::cout << x << " ";
            }

            std::cout << "\n";
        }

        std::cout << "\nIterations: " << result.iterations;
        std::cout << "\nResidual: " << result.residual;

        Matrix rebuilt = reconstruct(result);

        printMatrix("Reconstructed Q Lambda Q^T:", rebuilt);

        std::cout << "\nReconstruction error: "
                  << frobeniusError(a, rebuilt) << "\n";

        Matrix basis = orthonormalize({
            {1, 0, 0},
            {0, 1, 0}
        });

        Vector x = {3, 4, 5};
        Vector projected = project(x, basis);

        std::cout << "\nProjection of (3, 4, 5): ";

        for (double value : projected) {
            std::cout << value << " ";
        }

        std::cout << "\n";

        printMatrix("Orthogonal projection matrix:", projectionMatrix(basis));

        std::cout << "\nQuadratic form x^T A x: "
                  << quadraticForm(a, x) << "\n";

        runTests();

    } catch (const std::exception& error) {
        std::cerr << "Execution error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
