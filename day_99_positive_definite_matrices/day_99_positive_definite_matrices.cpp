
#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

class MatrixError : public runtime_error {
public:
    explicit MatrixError(const string& message) : runtime_error(message) {}
};

enum class Definiteness {
    PositiveDefinite,
    PositiveSemidefinite,
    NegativeDefinite,
    NegativeSemidefinite,
    Indefinite
};

string toString(Definiteness value) {
    switch (value) {
        case Definiteness::PositiveDefinite: return "Positive definite";
        case Definiteness::PositiveSemidefinite: return "Positive semidefinite";
        case Definiteness::NegativeDefinite: return "Negative definite";
        case Definiteness::NegativeSemidefinite: return "Negative semidefinite";
        default: return "Indefinite";
    }
}

class Matrix {
private:
    vector<vector<double>> values;
    size_t n;
    double tolerance;

    void validate() const {
        if (n == 0) throw MatrixError("Matrix cannot be empty.");

        for (const auto& row : values) {
            if (row.size() != n) {
                throw MatrixError("Matrix must be square.");
            }

            for (double value : row) {
                if (!isfinite(value)) {
                    throw MatrixError("Non-finite matrix element.");
                }
            }
        }
    }

public:
    Matrix(vector<vector<double>> data, double eps = 1e-10)
        : values(move(data)), n(values.size()), tolerance(eps) {
        if (!isfinite(eps) || eps <= 0) {
            throw MatrixError("Invalid tolerance.");
        }
        validate();
    }

    size_t dimension() const { return n; }

    const vector<vector<double>>& data() const { return values; }

    static Matrix identity(size_t n) {
        if (n == 0) throw MatrixError("Invalid dimension.");

        vector<vector<double>> result(n, vector<double>(n, 0));

        for (size_t i = 0; i < n; ++i) result[i][i] = 1;

        return Matrix(move(result));
    }

    bool isSymmetric() const {
        double scale = 1;

        for (const auto& row : values) {
            for (double value : row) scale = max(scale, abs(value));
        }

        for (size_t i = 0; i < n; ++i) {
            for (size_t j = i + 1; j < n; ++j) {
                if (abs(values[i][j] - values[j][i]) >
                    tolerance * scale) {
                    return false;
                }
            }
        }

        return true;
    }

    Matrix transpose() const {
        vector<vector<double>> result(n, vector<double>(n));

        for (size_t i = 0; i < n; ++i) {
            for (size_t j = 0; j < n; ++j) {
                result[i][j] = values[j][i];
            }
        }

        return Matrix(move(result));
    }

    Matrix multiply(const Matrix& other) const {
        if (n != other.n) throw MatrixError("Dimension mismatch.");

        vector<vector<double>> result(n, vector<double>(n, 0));

        for (size_t i = 0; i < n; ++i) {
            for (size_t k = 0; k < n; ++k) {
                for (size_t j = 0; j < n; ++j) {
                    result[i][j] += values[i][k] * other.values[k][j];
                }
            }
        }

        return Matrix(move(result));
    }

    double quadraticForm(const vector<double>& x) const {
        if (x.size() != n) throw MatrixError("Vector dimension mismatch.");

        for (double value : x) {
            if (!isfinite(value)) throw MatrixError("Invalid vector value.");
        }

        double result = 0;

        for (size_t i = 0; i < n; ++i) {
            for (size_t j = 0; j < n; ++j) {
                result += x[i] * values[i][j] * x[j];
            }
        }

        return result;
    }

    double determinant() const {
        auto a = values;
        double result = 1;

        for (size_t i = 0; i < n; ++i) {
            size_t pivot = i;

            for (size_t r = i + 1; r < n; ++r) {
                if (abs(a[r][i]) > abs(a[pivot][i])) pivot = r;
            }

            if (abs(a[pivot][i]) <= tolerance) return 0;

            if (pivot != i) {
                swap(a[pivot], a[i]);
                result = -result;
            }

            double diagonal = a[i][i];
            result *= diagonal;

            for (size_t r = i + 1; r < n; ++r) {
                double factor = a[r][i] / diagonal;

                for (size_t c = i + 1; c < n; ++c) {
                    a[r][c] -= factor * a[i][c];
                }
            }
        }

        return result;
    }

    Matrix cholesky() const {
        if (!isSymmetric()) {
            throw MatrixError("Cholesky requires symmetry.");
        }

        vector<vector<double>> lower(n, vector<double>(n, 0));

        for (size_t i = 0; i < n; ++i) {
            for (size_t j = 0; j <= i; ++j) {
                double value = values[i][j];

                for (size_t k = 0; k < j; ++k) {
                    value -= lower[i][k] * lower[j][k];
                }

                if (i == j) {
                    if (value <= tolerance) {
                        throw MatrixError("Matrix is not positive definite.");
                    }
                    lower[i][j] = sqrt(value);
                } else {
                    lower[i][j] = value / lower[j][j];
                }
            }
        }

        return Matrix(move(lower));
    }

    vector<double> eigenvalues(size_t maxIterations = 10000) const {
        if (!isSymmetric()) {
            throw MatrixError("Eigenvalues require symmetry.");
        }

        auto a = values;

        for (size_t iteration = 0; iteration < maxIterations; ++iteration) {
            size_t p = 0, q = 0;
            double largest = 0;

            for (size_t i = 0; i < n; ++i) {
                for (size_t j = i + 1; j < n; ++j) {
                    if (abs(a[i][j]) > largest) {
                        largest = abs(a[i][j]);
                        p = i;
                        q = j;
                    }
                }
            }

            if (largest <= tolerance) {
                vector<double> result(n);

                for (size_t i = 0; i < n; ++i) result[i] = a[i][i];

                sort(result.begin(), result.end());
                return result;
            }

            double angle = 0.5 * atan2(
                2 * a[p][q], a[q][q] - a[p][p]
            );

            double c = cos(angle);
            double s = sin(angle);

            double app = a[p][p];
            double aqq = a[q][q];
            double apq = a[p][q];

            a[p][p] = c*c*app - 2*s*c*apq + s*s*aqq;
            a[q][q] = s*s*app + 2*s*c*apq + c*c*aqq;
            a[p][q] = a[q][p] = 0;

            for (size_t k = 0; k < n; ++k) {
                if (k != p && k != q) {
                    double x = a[k][p];
                    double y = a[k][q];

                    a[k][p] = a[p][k] = c*x - s*y;
                    a[k][q] = a[q][k] = s*x + c*y;
                }
            }
        }

        throw MatrixError("Jacobi algorithm did not converge.");
    }

    Definiteness classify() const {
        auto eigen = eigenvalues();

        double scale = 1;

        for (double value : eigen) scale = max(scale, abs(value));

        double eps = tolerance * scale;

        bool positive = all_of(eigen.begin(), eigen.end(),
            [eps](double x) { return x > eps; });

        bool negative = all_of(eigen.begin(), eigen.end(),
            [eps](double x) { return x < -eps; });

        bool nonnegative = all_of(eigen.begin(), eigen.end(),
            [eps](double x) { return x >= -eps; });

        bool nonpositive = all_of(eigen.begin(), eigen.end(),
            [eps](double x) { return x <= eps; });

        if (positive) return Definiteness::PositiveDefinite;
        if (negative) return Definiteness::NegativeDefinite;
        if (nonnegative) return Definiteness::PositiveSemidefinite;
        if (nonpositive) return Definiteness::NegativeSemidefinite;

        return Definiteness::Indefinite;
    }
};

Matrix covariance(const vector<vector<double>>& observations) {
    if (observations.size() < 2) {
        throw MatrixError("At least two observations are required.");
    }

    size_t dimension = observations[0].size();

    if (dimension == 0) throw MatrixError("Observations cannot be empty.");

    for (const auto& row : observations) {
        if (row.size() != dimension) {
            throw MatrixError("Inconsistent observation dimensions.");
        }

        for (double value : row) {
            if (!isfinite(value)) {
                throw MatrixError("Non-finite observation.");
            }
        }
    }

    size_t count = observations.size();

    vector<double> means(dimension, 0);

    for (const auto& row : observations) {
        for (size_t j = 0; j < dimension; ++j) {
            means[j] += row[j] / count;
        }
    }

    vector<vector<double>> result(
        dimension, vector<double>(dimension, 0)
    );

    for (size_t i = 0; i < dimension; ++i) {
        for (size_t j = 0; j < dimension; ++j) {
            for (const auto& row : observations) {
                result[i][j] +=
                    (row[i] - means[i]) * (row[j] - means[j]) /
                    (count - 1);
            }
        }
    }

    return Matrix(move(result));
}

void display(const Matrix& matrix) {
    cout << fixed << setprecision(4);

    for (const auto& row : matrix.data()) {
        for (double value : row) {
            cout << setw(12) << value;
        }
        cout << '\n';
    }
}

int main() {
    try {
        vector<pair<string, Matrix>> examples;

        examples.emplace_back(
            "Positive definite",
            Matrix({{4, 1}, {1, 3}})
        );

        examples.emplace_back(
            "Positive semidefinite",
            Matrix({{1, 1}, {1, 1}})
        );

        examples.emplace_back(
            "Indefinite",
            Matrix({{1, 2}, {2, 1}})
        );

        examples.emplace_back(
            "Negative definite",
            Matrix({{-4, 0}, {0, -2}})
        );

        for (const auto& example : examples) {
            cout << "\n" << example.first << '\n';
            display(example.second);
            cout << "Classification: "
                 << toString(example.second.classify()) << '\n';
            cout << "Determinant: "
                 << example.second.determinant() << '\n';
        }

        Matrix positive({{4, 1}, {1, 3}});

        cout << "\nQuadratic form x^T A x: "
             << positive.quadraticForm({2, 3}) << '\n';

        cout << "\nCholesky decomposition:\n";
        display(positive.cholesky());

        vector<vector<double>> observations = {
            {10, 20},
            {12, 24},
            {14, 28},
            {16, 32},
            {18, 36}
        };

        Matrix cov = covariance(observations);

        cout << "\nSample covariance matrix:\n";
        display(cov);

        cout << "Covariance classification: "
             << toString(cov.classify()) << '\n';

        if (positive.classify() != Definiteness::PositiveDefinite) {
            throw MatrixError("Positive definite assertion failed.");
        }

        if (cov.classify() != Definiteness::PositiveSemidefinite) {
            throw MatrixError("Covariance assertion failed.");
        }

        try {
            Matrix({{1, 2}, {3, 4}}).classify();
        } catch (const MatrixError& error) {
            cout << "\nExpected error: " << error.what() << '\n';
        }

        try {
            Matrix({{1, 0}, {0, -1}}).cholesky();
        } catch (const MatrixError& error) {
            cout << "Expected Cholesky failure: "
                 << error.what() << '\n';
        }

    } catch (const exception& error) {
        cerr << "Execution failed: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
