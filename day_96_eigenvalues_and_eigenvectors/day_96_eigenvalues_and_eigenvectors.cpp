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

/*
 * Eigenvalues and Eigenvectors
 * C++17 spectral analysis engine.
 *
 * Implements:
 * - Square matrix domain model
 * - Characteristic polynomial
 * - Faddeev-LeVerrier algorithm
 * - Jacobi eigendecomposition
 * - Eigenvector normalization
 * - Eigenspace calculation
 * - Gaussian elimination
 * - Algebraic and geometric multiplicities
 * - Residual verification
 */

using Matrix = std::vector<std::vector<double>>;
using Vector = std::vector<double>;

constexpr double EPS = 1e-10;

enum class MatrixType {
    Symmetric,
    NonSymmetric
};

struct EigenPair {
    double value;
    Vector vector;
    double residual;
};

struct EigenResult {
    Vector values;
    Matrix vectors;
    std::vector<double> characteristicCoefficients;
    std::vector<EigenPair> pairs;
    int iterations;
};

class MatrixError : public std::runtime_error {
public:
    explicit MatrixError(const std::string& message)
        : std::runtime_error(message) {}
};

class NumericalError : public std::runtime_error {
public:
    explicit NumericalError(const std::string& message)
        : std::runtime_error(message) {}
};

class SquareMatrix {
private:
    Matrix data;

public:
    explicit SquareMatrix(Matrix input) : data(std::move(input)) {
        if (data.empty()) {
            throw MatrixError("Matrix cannot be empty.");
        }

        const std::size_t n = data.size();

        for (const auto& row : data) {
            if (row.size() != n) {
                throw MatrixError("Matrix must be square.");
            }

            for (double value : row) {
                if (!std::isfinite(value)) {
                    throw MatrixError(
                        "Matrix contains a non-finite value."
                    );
                }
            }
        }
    }

    std::size_t size() const {
        return data.size();
    }

    const Matrix& values() const {
        return data;
    }

    MatrixType type() const {
        const std::size_t n = size();

        for (std::size_t i = 0; i < n; ++i) {
            for (std::size_t j = i + 1; j < n; ++j) {
                if (std::abs(data[i][j] - data[j][i]) > EPS) {
                    return MatrixType::NonSymmetric;
                }
            }
        }

        return MatrixType::Symmetric;
    }

    Vector multiplyVector(const Vector& vector) const {
        if (vector.size() != size()) {
            throw MatrixError("Vector dimension mismatch.");
        }

        Vector result(size(), 0.0);

        for (std::size_t i = 0; i < size(); ++i) {
            for (std::size_t j = 0; j < size(); ++j) {
                result[i] += data[i][j] * vector[j];
            }
        }

        return result;
    }
};

Matrix identity(std::size_t n) {
    Matrix result(n, Vector(n, 0.0));

    for (std::size_t i = 0; i < n; ++i) {
        result[i][i] = 1.0;
    }

    return result;
}

Matrix multiply(const Matrix& a, const Matrix& b) {
    const std::size_t n = a.size();

    if (b.empty() || b.size() != n) {
        throw MatrixError("Incompatible matrix dimensions.");
    }

    Matrix result(n, Vector(n, 0.0));

    for (std::size_t i = 0; i < n; ++i) {
        for (std::size_t k = 0; k < n; ++k) {
            for (std::size_t j = 0; j < n; ++j) {
                result[i][j] += a[i][k] * b[k][j];
            }
        }
    }

    return result;
}

double vectorNorm(const Vector& vector) {
    double sum = 0.0;

    for (double value : vector) {
        sum += value * value;
    }

    return std::sqrt(sum);
}

Vector normalize(const Vector& vector) {
    const double length = vectorNorm(vector);

    if (length < EPS) {
        throw NumericalError("Cannot normalize a zero vector.");
    }

    Vector result = vector;

    for (double& value : result) {
        value /= length;
    }

    return result;
}

double dotProduct(const Vector& a, const Vector& b) {
    if (a.size() != b.size()) {
        throw MatrixError("Vector dimension mismatch.");
    }

    return std::inner_product(
        a.begin(), a.end(), b.begin(), 0.0
    );
}

double determinant(Matrix matrix) {
    const std::size_t n = matrix.size();
    double result = 1.0;

    for (std::size_t col = 0; col < n; ++col) {
        std::size_t pivot = col;

        for (std::size_t row = col + 1; row < n; ++row) {
            if (
                std::abs(matrix[row][col]) >
                std::abs(matrix[pivot][col])
            ) {
                pivot = row;
            }
        }

        if (std::abs(matrix[pivot][col]) < EPS) {
            return 0.0;
        }

        if (pivot != col) {
            std::swap(matrix[pivot], matrix[col]);
            result *= -1.0;
        }

        const double value = matrix[col][col];
        result *= value;

        for (std::size_t row = col + 1; row < n; ++row) {
            const double factor = matrix[row][col] / value;

            for (std::size_t j = col + 1; j < n; ++j) {
                matrix[row][j] -= factor * matrix[col][j];
            }
        }
    }

    return result;
}

std::vector<double> characteristicPolynomial(
    const SquareMatrix& matrix
) {
    const Matrix& a = matrix.values();
    const std::size_t n = matrix.size();

    Matrix b = identity(n);
    std::vector<double> coefficients = {1.0};

    for (std::size_t k = 1; k <= n; ++k) {
        Matrix product = multiply(a, b);

        double trace = 0.0;

        for (std::size_t i = 0; i < n; ++i) {
            trace += product[i][i];
        }

        const double coefficient =
            -trace / static_cast<double>(k);

        coefficients.push_back(coefficient);

        for (std::size_t i = 0; i < n; ++i) {
            product[i][i] += coefficient;
        }

        b = std::move(product);
    }

    return coefficients;
}

struct JacobiResult {
    Vector values;
    Matrix vectors;
    int iterations;
};

JacobiResult jacobi(
    const SquareMatrix& matrix,
    double tolerance = 1e-12,
    int maxIterations = 10000
) {
    if (matrix.type() != MatrixType::Symmetric) {
        throw MatrixError(
            "Jacobi decomposition requires a symmetric matrix."
        );
    }

    if (tolerance <= 0.0 || !std::isfinite(tolerance)) {
        throw MatrixError("Invalid numerical tolerance.");
    }

    if (maxIterations < 0) {
        throw MatrixError("Invalid iteration limit.");
    }

    Matrix a = matrix.values();
    const std::size_t n = matrix.size();

    Matrix vectors = identity(n);

    if (n == 1) {
        return {{a[0][0]}, vectors, 0};
    }

    for (int iteration = 0; iteration <= maxIterations; ++iteration) {
        std::size_t p = 0;
        std::size_t q = 1;
        double maximum = std::abs(a[p][q]);

        for (std::size_t i = 0; i < n; ++i) {
            for (std::size_t j = i + 1; j < n; ++j) {
                const double candidate = std::abs(a[i][j]);

                if (candidate > maximum) {
                    maximum = candidate;
                    p = i;
                    q = j;
                }
            }
        }

        if (maximum <= tolerance) {
            std::vector<std::size_t> order(n);
            std::iota(order.begin(), order.end(), 0);

            std::sort(
                order.begin(),
                order.end(),
                [&](std::size_t x, std::size_t y) {
                    return a[x][x] > a[y][y];
                }
            );

            Vector eigenvalues(n);
            Matrix sortedVectors(n, Vector(n));

            for (std::size_t i = 0; i < n; ++i) {
                eigenvalues[i] = a[order[i]][order[i]];

                for (std::size_t row = 0; row < n; ++row) {
                    sortedVectors[row][i] = vectors[row][order[i]];
                }
            }

            return {
                eigenvalues,
                sortedVectors,
                iteration
            };
        }

        if (iteration == maxIterations) {
            break;
        }

        const double tau =
            (a[q][q] - a[p][p]) / (2.0 * a[p][q]);

        const double t =
            std::copysign(1.0, tau) /
            (std::abs(tau) + std::sqrt(1.0 + tau * tau));

        const double c = 1.0 / std::sqrt(1.0 + t * t);
        const double s = t * c;

        const double app = a[p][p];
        const double aqq = a[q][q];
        const double apq = a[p][q];

        a[p][p] = app - t * apq;
        a[q][q] = aqq + t * apq;
        a[p][q] = 0.0;
        a[q][p] = 0.0;

        for (std::size_t k = 0; k < n; ++k) {
            if (k != p && k != q) {
                const double akp = a[k][p];
                const double akq = a[k][q];

                a[k][p] = c * akp - s * akq;
                a[p][k] = a[k][p];

                a[k][q] = s * akp + c * akq;
                a[q][k] = a[k][q];
            }

            const double vkp = vectors[k][p];
            const double vkq = vectors[k][q];

            vectors[k][p] = c * vkp - s * vkq;
            vectors[k][q] = s * vkp + c * vkq;
        }
    }

    throw NumericalError("Jacobi algorithm did not converge.");
}

double calculateResidual(
    const SquareMatrix& matrix,
    double eigenvalue,
    const Vector& eigenvector
) {
    Vector av = matrix.multiplyVector(eigenvector);

    for (std::size_t i = 0; i < av.size(); ++i) {
        av[i] -= eigenvalue * eigenvector[i];
    }

    return vectorNorm(av);
}

Matrix nullspace(
    Matrix a,
    double tolerance = 1e-9
) {
    if (a.empty() || a[0].empty()) {
        throw MatrixError("Nullspace matrix cannot be empty.");
    }

    const std::size_t rows = a.size();
    const std::size_t cols = a[0].size();

    for (const auto& row : a) {
        if (row.size() != cols) {
            throw MatrixError("Inconsistent matrix dimensions.");
        }

        for (double value : row) {
            if (!std::isfinite(value)) {
                throw MatrixError("Non-finite matrix entry.");
            }
        }
    }

    std::vector<std::size_t> pivots;
    std::size_t pivotRow = 0;

    for (std::size_t col = 0; col < cols; ++col) {
        if (pivotRow >= rows) {
            break;
        }

        std::size_t selected = pivotRow;

        for (std::size_t row = pivotRow + 1; row < rows; ++row) {
            if (
                std::abs(a[row][col]) >
                std::abs(a[selected][col])
            ) {
                selected = row;
            }
        }

        if (std::abs(a[selected][col]) <= tolerance) {
            continue;
        }

        std::swap(a[pivotRow], a[selected]);

        const double divisor = a[pivotRow][col];

        for (double& value : a[pivotRow]) {
            value /= divisor;
        }

        for (std::size_t row = 0; row < rows; ++row) {
            if (row == pivotRow) {
                continue;
            }

            const double factor = a[row][col];

            for (std::size_t j = 0; j < cols; ++j) {
                a[row][j] -= factor * a[pivotRow][j];
            }
        }

        pivots.push_back(col);
        ++pivotRow;
    }

    std::vector<bool> isPivot(cols, false);

    for (std::size_t col : pivots) {
        isPivot[col] = true;
    }

    Matrix basis;

    for (std::size_t freeCol = 0; freeCol < cols; ++freeCol) {
        if (isPivot[freeCol]) {
            continue;
        }

        Vector vector(cols, 0.0);
        vector[freeCol] = 1.0;

        for (std::size_t row = 0; row < pivots.size(); ++row) {
            vector[pivots[row]] = -a[row][freeCol];
        }

        basis.push_back(normalize(vector));
    }

    return basis;
}

Matrix calculateEigenspace(
    const SquareMatrix& matrix,
    double eigenvalue
) {
    const std::size_t n = matrix.size();

    Matrix shifted = matrix.values();

    for (std::size_t i = 0; i < n; ++i) {
        shifted[i][i] -= eigenvalue;
    }

    return nullspace(std::move(shifted));
}

class SpectralEngine {
public:
    EigenResult analyze(const SquareMatrix& matrix) const {
        if (matrix.type() != MatrixType::Symmetric) {
            throw MatrixError(
                "Spectral engine requires symmetric input."
            );
        }

        auto coefficients = characteristicPolynomial(matrix);
        auto decomposition = jacobi(matrix);

        EigenResult result{
            decomposition.values,
            decomposition.vectors,
            coefficients,
            {},
            decomposition.iterations
        };

        const std::size_t n = matrix.size();

        for (std::size_t col = 0; col < n; ++col) {
            Vector vector(n);

            for (std::size_t row = 0; row < n; ++row) {
                vector[row] = decomposition.vectors[row][col];
            }

            vector = normalize(vector);

            const double error = calculateResidual(
                matrix,
                decomposition.values[col],
                vector
            );

            result.pairs.push_back({
                decomposition.values[col],
                vector,
                error
            });
        }

        return result;
    }
};

void printResult(
    const SquareMatrix& matrix,
    const std::string& name,
    const SpectralEngine& engine
) {
    EigenResult result = engine.analyze(matrix);

    std::cout << "\n========================================\n";
    std::cout << name << "\n";
    std::cout << "========================================\n";

    std::cout << "\nCharacteristic polynomial:\n";

    const int n = static_cast<int>(
        result.characteristicCoefficients.size()
    ) - 1;

    for (std::size_t i = 0;
         i < result.characteristicCoefficients.size();
         ++i) {
        const int power = n - static_cast<int>(i);

        std::cout << std::showpos
                  << result.characteristicCoefficients[i];

        if (power > 0) {
            std::cout << " * lambda";

            if (power > 1) {
                std::cout << "^" << power;
            }
        }

        std::cout << " ";
    }

    std::cout << "= 0\n";

    std::cout << "\nEigenpairs:\n";

    for (std::size_t i = 0; i < result.pairs.size(); ++i) {
        const auto& pair = result.pairs[i];

        std::cout << std::noshowpos;
        std::cout << "\nEigenvalue: "
                  << std::setprecision(10)
                  << pair.value << "\n";

        std::cout << "Eigenvector: ";

        for (double value : pair.vector) {
            std::cout << value << " ";
        }

        std::cout << "\nResidual: " << pair.residual << "\n";
    }

    std::cout << "\nEigenspaces:\n";

    for (double value : result.values) {
        const Matrix basis = calculateEigenspace(matrix, value);

        std::cout << "lambda = " << value
                  << ", geometric multiplicity = "
                  << basis.size() << "\n";

        for (const auto& vector : basis) {
            std::cout << "  ";

            for (double component : vector) {
                std::cout << component << " ";
            }

            std::cout << "\n";
        }
    }

    std::cout << "Jacobi iterations: "
              << result.iterations << "\n";
}

void runTests(const SpectralEngine& engine) {
    SquareMatrix a({
        {4, 1},
        {1, 3}
    });

    const EigenResult result = engine.analyze(a);

    if (result.pairs.size() != 2) {
        throw NumericalError("Eigenpair count test failed.");
    }

    const double sum =
        result.values[0] + result.values[1];

    const double product =
        result.values[0] * result.values[1];

    if (std::abs(sum - 7.0) > 1e-8) {
        throw NumericalError("Trace verification failed.");
    }

    if (std::abs(product - 11.0) > 1e-8) {
        throw NumericalError("Determinant verification failed.");
    }

    for (const auto& pair : result.pairs) {
        if (pair.residual > 1e-8) {
            throw NumericalError("Residual verification failed.");
        }

        if (std::abs(vectorNorm(pair.vector) - 1.0) > 1e-8) {
            throw NumericalError("Normalization test failed.");
        }
    }

    SquareMatrix repeated({
        {5, 0, 0},
        {0, 5, 0},
        {0, 0, 2}
    });

    Matrix repeatedSpace = calculateEigenspace(repeated, 5.0);

    if (repeatedSpace.size() != 2) {
        throw NumericalError("Repeated eigenspace test failed.");
    }

    SquareMatrix identityMatrix({
        {1, 0},
        {0, 1}
    });

    if (
        calculateEigenspace(identityMatrix, 1.0).size() != 2
    ) {
        throw NumericalError("Identity eigenspace test failed.");
    }

    if (std::abs(determinant(a.values()) - 11.0) > 1e-9) {
        throw NumericalError("Determinant test failed.");
    }

    bool invalidRejected = false;

    try {
        SquareMatrix invalid({
            {1, 2},
            {3}
        });
    } catch (const MatrixError&) {
        invalidRejected = true;
    }

    if (!invalidRejected) {
        throw NumericalError("Invalid matrix was accepted.");
    }

    bool nonsymmetricRejected = false;

    try {
        SquareMatrix nonsymmetric({
            {1, 2},
            {3, 4}
        });

        engine.analyze(nonsymmetric);
    } catch (const MatrixError&) {
        nonsymmetricRejected = true;
    }

    if (!nonsymmetricRejected) {
        throw NumericalError("Non-symmetric matrix was accepted.");
    }

    std::cout << "\nAll C++17 tests passed.\n";
}

int main() {
    try {
        const SpectralEngine engine;

        printResult(
            SquareMatrix({
                {4, 1},
                {1, 3}
            }),
            "Two-dimensional matrix",
            engine
        );

        printResult(
            SquareMatrix({
                {5, 0, 0},
                {0, 5, 0},
                {0, 0, 2}
            }),
            "Repeated eigenvalue matrix",
            engine
        );

        printResult(
            SquareMatrix({
                {4, 1, 0},
                {1, 3, 1},
                {0, 1, 2}
            }),
            "Three-dimensional matrix",
            engine
        );

        runTests(engine);
    } catch (const std::exception& error) {
        std::cerr << "Execution failed: "
                  << error.what() << "\n";

        return 1;
    }

    return 0;
}
