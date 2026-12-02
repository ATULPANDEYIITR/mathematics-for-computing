#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

/*
 * DETERMINANT AND REPOSITORY-FREE MATRIX GOVERNANCE ENGINE
 *
 * C++17 implementation of:
 * - Determinant computation
 * - Gaussian elimination
 * - Cofactor expansion
 * - Matrix transformations
 * - Geometric interpretation
 * - Invertibility classification
 * - Matrix inverse
 * - Determinant identities
 * - Linear-system solving
 *
 * Time complexity:
 * Determinant: O(n^3)
 * Inverse: O(n^3)
 * Cofactor expansion: O(n!)
 */

constexpr double EPSILON = 1e-10;

class MatrixError : public std::runtime_error {
public:
    explicit MatrixError(const std::string& message)
        : std::runtime_error(message) {}
};

enum class MatrixStatus {
    Invertible,
    Singular,
    NumericallySingular
};

class Matrix {
private:
    std::vector<std::vector<double>> values_;
    std::size_t rows_;
    std::size_t columns_;

public:
    explicit Matrix(
        const std::vector<std::vector<double>>& values
    )
        : values_(values),
          rows_(values.size()),
          columns_(values.empty() ? 0 : values[0].size()) {

        if (rows_ == 0 || columns_ == 0) {
            throw MatrixError("Matrix cannot be empty.");
        }

        for (const auto& row : values_) {
            if (row.size() != columns_) {
                throw MatrixError("Matrix must be rectangular.");
            }

            for (double value : row) {
                if (!std::isfinite(value)) {
                    throw MatrixError(
                        "Matrix entries must be finite."
                    );
                }
            }
        }
    }

    std::size_t rows() const {
        return rows_;
    }

    std::size_t columns() const {
        return columns_;
    }

    const std::vector<std::vector<double>>& data() const {
        return values_;
    }

    void requireSquare() const {
        if (rows_ != columns_) {
            throw MatrixError(
                "Determinants require square matrices."
            );
        }
    }

    void display() const {
        for (const auto& row : values_) {
            for (double value : row) {
                std::cout << std::setw(12)
                          << std::fixed
                          << std::setprecision(4)
                          << value;
            }
            std::cout << '\n';
        }
    }

    double determinant() const {
        requireSquare();

        auto a = values_;
        double result = 1.0;
        int sign = 1;

        for (std::size_t column = 0;
             column < rows_;
             ++column) {

            std::size_t pivot = column;

            for (std::size_t row = column + 1;
                 row < rows_;
                 ++row) {

                if (
                    std::abs(a[row][column]) >
                    std::abs(a[pivot][column])
                ) {
                    pivot = row;
                }
            }

            if (a[pivot][column] == 0.0) {
                return 0.0;
            }

            if (pivot != column) {
                std::swap(a[pivot], a[column]);
                sign *= -1;
            }

            const double pivotValue = a[column][column];
            result *= pivotValue;

            for (std::size_t row = column + 1;
                 row < rows_;
                 ++row) {

                const double factor =
                    a[row][column] / pivotValue;

                a[row][column] = 0.0;

                for (std::size_t j = column + 1;
                     j < columns_;
                     ++j) {

                    a[row][j] -= factor * a[column][j];
                }
            }
        }

        result *= sign;

        if (!std::isfinite(result)) {
            throw MatrixError(
                "Determinant exceeds floating-point range."
            );
        }

        return result;
    }

    double cofactorDeterminant() const {
        requireSquare();

        return cofactor(values_);
    }

private:
    static double cofactor(
        const std::vector<std::vector<double>>& a
    ) {
        const std::size_t n = a.size();

        if (n == 1) {
            return a[0][0];
        }

        if (n == 2) {
            return a[0][0] * a[1][1]
                 - a[0][1] * a[1][0];
        }

        double result = 0.0;

        for (std::size_t column = 0;
             column < n;
             ++column) {

            std::vector<std::vector<double>> minor;

            for (std::size_t i = 1; i < n; ++i) {
                std::vector<double> row;

                for (std::size_t j = 0; j < n; ++j) {
                    if (j != column) {
                        row.push_back(a[i][j]);
                    }
                }

                minor.push_back(row);
            }

            const double sign =
                column % 2 == 0 ? 1.0 : -1.0;

            result += sign * a[0][column] * cofactor(minor);
        }

        return result;
    }

public:
    Matrix transpose() const {
        std::vector<std::vector<double>> result(
            columns_,
            std::vector<double>(rows_)
        );

        for (std::size_t i = 0; i < rows_; ++i) {
            for (std::size_t j = 0; j < columns_; ++j) {
                result[j][i] = values_[i][j];
            }
        }

        return Matrix(result);
    }

    Matrix multiply(const Matrix& other) const {
        if (columns_ != other.rows_) {
            throw MatrixError(
                "Incompatible multiplication dimensions."
            );
        }

        std::vector<std::vector<double>> result(
            rows_,
            std::vector<double>(other.columns_, 0.0)
        );

        for (std::size_t i = 0; i < rows_; ++i) {
            for (std::size_t k = 0; k < columns_; ++k) {
                for (std::size_t j = 0;
                     j < other.columns_;
                     ++j) {

                    result[i][j] +=
                        values_[i][k] * other.values_[k][j];
                }
            }
        }

        return Matrix(result);
    }

    Matrix scale(double scalar) const {
        if (!std::isfinite(scalar)) {
            throw MatrixError("Scalar must be finite.");
        }

        auto result = values_;

        for (auto& row : result) {
            for (double& value : row) {
                value *= scalar;
            }
        }

        return Matrix(result);
    }

    Matrix inverse() const {
        requireSquare();

        const std::size_t n = rows_;

        std::vector<std::vector<double>> a(
            n,
            std::vector<double>(2 * n, 0.0)
        );

        for (std::size_t i = 0; i < n; ++i) {
            for (std::size_t j = 0; j < n; ++j) {
                a[i][j] = values_[i][j];
            }

            a[i][n + i] = 1.0;
        }

        for (std::size_t column = 0;
             column < n;
             ++column) {

            std::size_t pivot = column;

            for (std::size_t row = column + 1;
                 row < n;
                 ++row) {

                if (
                    std::abs(a[row][column]) >
                    std::abs(a[pivot][column])
                ) {
                    pivot = row;
                }
            }

            if (std::abs(a[pivot][column]) <= EPSILON) {
                throw MatrixError(
                    "Matrix is singular or numerically singular."
                );
            }

            std::swap(a[pivot], a[column]);

            const double divisor = a[column][column];

            for (double& value : a[column]) {
                value /= divisor;
            }

            for (std::size_t row = 0; row < n; ++row) {
                if (row == column) {
                    continue;
                }

                const double factor = a[row][column];

                for (std::size_t j = 0; j < 2 * n; ++j) {
                    a[row][j] -= factor * a[column][j];
                }
            }
        }

        std::vector<std::vector<double>> result(
            n,
            std::vector<double>(n)
        );

        for (std::size_t i = 0; i < n; ++i) {
            for (std::size_t j = 0; j < n; ++j) {
                result[i][j] = a[i][n + j];
            }
        }

        return Matrix(result);
    }

    MatrixStatus classify() const {
        const double value = determinant();

        if (value == 0.0) {
            return MatrixStatus::Singular;
        }

        if (std::abs(value) <= EPSILON) {
            return MatrixStatus::NumericallySingular;
        }

        return MatrixStatus::Invertible;
    }
};

std::string statusName(MatrixStatus status) {
    switch (status) {
        case MatrixStatus::Invertible:
            return "INVERTIBLE";

        case MatrixStatus::Singular:
            return "SINGULAR";

        case MatrixStatus::NumericallySingular:
            return "NUMERICALLY SINGULAR";
    }

    return "UNKNOWN";
}

double areaScale(const Matrix& matrix) {
    if (matrix.rows() != 2 || matrix.columns() != 2) {
        throw MatrixError("Area scaling requires a 2x2 matrix.");
    }

    return std::abs(matrix.determinant());
}

double volumeScale(const Matrix& matrix) {
    if (matrix.rows() != 3 || matrix.columns() != 3) {
        throw MatrixError("Volume scaling requires a 3x3 matrix.");
    }

    return std::abs(matrix.determinant());
}

std::string orientation(const Matrix& matrix) {
    const double determinant = matrix.determinant();

    if (determinant > EPSILON) {
        return "Orientation preserved";
    }

    if (determinant < -EPSILON) {
        return "Orientation reversed";
    }

    return "Degenerate transformation";
}

std::vector<double> cramerRule(
    const Matrix& matrix,
    const std::vector<double>& constants
) {
    matrix.requireSquare();

    const std::size_t n = matrix.rows();

    if (constants.size() != n) {
        throw MatrixError("Invalid constant vector.");
    }

    for (double value : constants) {
        if (!std::isfinite(value)) {
            throw MatrixError("Constants must be finite.");
        }
    }

    const double determinant = matrix.determinant();

    if (std::abs(determinant) <= EPSILON) {
        throw MatrixError(
            "Cramer's rule requires an invertible matrix."
        );
    }

    std::vector<double> solution(n);

    for (std::size_t column = 0; column < n; ++column) {
        auto replaced = matrix.data();

        for (std::size_t row = 0; row < n; ++row) {
            replaced[row][column] = constants[row];
        }

        solution[column] =
            Matrix(replaced).determinant() / determinant;
    }

    return solution;
}

void verifyProperties() {
    const Matrix a({{2, 1}, {3, 4}});
    const Matrix b({{1, 2}, {0, 3}});

    auto close = [](double x, double y) {
        return std::abs(x - y) < 1e-8;
    };

    if (!close(
        a.determinant(),
        a.transpose().determinant()
    )) {
        throw MatrixError("Transpose property failed.");
    }

    if (!close(
        a.multiply(b).determinant(),
        a.determinant() * b.determinant()
    )) {
        throw MatrixError("Product property failed.");
    }

    if (!close(
        a.scale(3).determinant(),
        9 * a.determinant()
    )) {
        throw MatrixError("Scaling property failed.");
    }

    if (!close(
        a.determinant(),
        a.cofactorDeterminant()
    )) {
        throw MatrixError("Cofactor property failed.");
    }

    const Matrix singular({{1, 2}, {2, 4}});

    if (singular.determinant() != 0.0) {
        throw MatrixError("Singularity verification failed.");
    }

    const Matrix identity = a.multiply(a.inverse());

    for (std::size_t i = 0; i < 2; ++i) {
        for (std::size_t j = 0; j < 2; ++j) {
            const double expected = i == j ? 1.0 : 0.0;

            if (!close(identity.data()[i][j], expected)) {
                throw MatrixError("Inverse verification failed.");
            }
        }
    }

    std::cout << "All property tests passed.\n";
}

int main() {
    try {
        std::cout << "DETERMINANT ANALYSIS ENGINE\n";
        std::cout << "===========================\n\n";

        const Matrix a({
            {2, 1, 3},
            {1, 0, 2},
            {4, 1, 8}
        });

        std::cout << "Three-dimensional matrix:\n";
        a.display();

        std::cout << "Determinant: "
                  << a.determinant() << '\n';

        std::cout << "Classification: "
                  << statusName(a.classify()) << "\n\n";

        const Matrix transformation({
            {2, 1},
            {1, 3}
        });

        std::cout << "Two-dimensional transformation:\n";
        transformation.display();

        std::cout << "Determinant: "
                  << transformation.determinant() << '\n';

        std::cout << "Area scaling: "
                  << areaScale(transformation) << '\n';

        std::cout << "Orientation: "
                  << orientation(transformation) << "\n\n";

        const Matrix reflection({
            {-1, 0},
            {0, 1}
        });

        std::cout << "Reflection determinant: "
                  << reflection.determinant() << '\n';

        std::cout << orientation(reflection) << "\n\n";

        const Matrix coefficients({
            {2, 1},
            {1, -1}
        });

        const auto solution = cramerRule(
            coefficients,
            {5, 1}
        );

        std::cout << "Cramer's rule solution:\n";

        for (double value : solution) {
            std::cout << value << ' ';
        }

        std::cout << "\n\nInverse matrix:\n";
        coefficients.inverse().display();

        std::cout << '\n';

        verifyProperties();

        const Matrix singular({
            {1, 2},
            {2, 4}
        });

        std::cout << "\nSingular matrix classification: "
                  << statusName(singular.classify())
                  << '\n';

        try {
            singular.inverse();
        } catch (const MatrixError& error) {
            std::cout << "Expected inverse failure: "
                      << error.what() << '\n';
        }

    } catch (const std::exception& error) {
        std::cerr << "Execution error: "
                  << error.what() << '\n';

        return 1;
    }

    return 0;
}
