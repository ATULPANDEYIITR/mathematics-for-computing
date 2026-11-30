#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <map>
#include <optional>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

constexpr double EPSILON = 1e-10;

class MatrixError : public runtime_error {
public:
    explicit MatrixError(const string& message)
        : runtime_error(message) {}
};

enum class MatrixProperty {
    Identity,
    Invertible,
    Diagonal,
    Symmetric,
    UpperTriangular,
    LowerTriangular,
    Sparse
};

string propertyName(MatrixProperty property) {
    switch (property) {
        case MatrixProperty::Identity: return "Identity";
        case MatrixProperty::Invertible: return "Invertible";
        case MatrixProperty::Diagonal: return "Diagonal";
        case MatrixProperty::Symmetric: return "Symmetric";
        case MatrixProperty::UpperTriangular: return "Upper triangular";
        case MatrixProperty::LowerTriangular: return "Lower triangular";
        case MatrixProperty::Sparse: return "Sparse";
    }

    throw MatrixError("Unknown matrix property.");
}

class Matrix {
private:
    vector<vector<double>> data_;
    size_t rows_;
    size_t columns_;

    void requireSquare() const {
        if (rows_ != columns_) {
            throw MatrixError("Operation requires a square matrix.");
        }
    }

    void requireSameShape(const Matrix& other) const {
        if (rows_ != other.rows_ || columns_ != other.columns_) {
            throw MatrixError("Matrix dimensions do not match.");
        }
    }

public:
    Matrix(const vector<vector<double>>& values) {
        if (values.empty() || values.front().empty()) {
            throw MatrixError("Matrix cannot be empty.");
        }

        rows_ = values.size();
        columns_ = values.front().size();

        for (const auto& row : values) {
            if (row.size() != columns_) {
                throw MatrixError("Matrix must be rectangular.");
            }

            for (double value : row) {
                if (!isfinite(value)) {
                    throw MatrixError("Matrix entries must be finite.");
                }
            }
        }

        data_ = values;
    }

    static Matrix zeros(size_t rows, size_t columns) {
        if (rows == 0 || columns == 0) {
            throw MatrixError("Dimensions must be positive.");
        }

        return Matrix(vector<vector<double>>(
            rows, vector<double>(columns, 0.0)
        ));
    }

    static Matrix identity(size_t size) {
        Matrix result = zeros(size, size);

        for (size_t i = 0; i < size; ++i) {
            result.data_[i][i] = 1.0;
        }

        return result;
    }

    static Matrix diagonal(const vector<double>& values) {
        if (values.empty()) {
            throw MatrixError("Diagonal values cannot be empty.");
        }

        Matrix result = zeros(values.size(), values.size());

        for (size_t i = 0; i < values.size(); ++i) {
            if (!isfinite(values[i])) {
                throw MatrixError("Diagonal values must be finite.");
            }
            result.data_[i][i] = values[i];
        }

        return result;
    }

    size_t rows() const { return rows_; }
    size_t columns() const { return columns_; }

    double at(size_t row, size_t column) const {
        if (row >= rows_ || column >= columns_) {
            throw MatrixError("Matrix index out of bounds.");
        }

        return data_[row][column];
    }

    Matrix add(const Matrix& other) const {
        requireSameShape(other);

        Matrix result = zeros(rows_, columns_);

        for (size_t i = 0; i < rows_; ++i) {
            for (size_t j = 0; j < columns_; ++j) {
                result.data_[i][j] = data_[i][j] + other.data_[i][j];
            }
        }

        return result;
    }

    Matrix multiply(const Matrix& other) const {
        if (columns_ != other.rows_) {
            throw MatrixError("Incompatible multiplication dimensions.");
        }

        Matrix result = zeros(rows_, other.columns_);

        // Skip zero values to reduce unnecessary arithmetic.
        for (size_t i = 0; i < rows_; ++i) {
            for (size_t k = 0; k < columns_; ++k) {
                double value = data_[i][k];

                if (abs(value) <= EPSILON) continue;

                for (size_t j = 0; j < other.columns_; ++j) {
                    result.data_[i][j] += value * other.data_[k][j];
                }
            }
        }

        return result;
    }

    Matrix transpose() const {
        Matrix result = zeros(columns_, rows_);

        for (size_t i = 0; i < rows_; ++i) {
            for (size_t j = 0; j < columns_; ++j) {
                result.data_[j][i] = data_[i][j];
            }
        }

        return result;
    }

    bool isIdentity() const {
        if (rows_ != columns_) return false;

        for (size_t i = 0; i < rows_; ++i) {
            for (size_t j = 0; j < columns_; ++j) {
                double expected = i == j ? 1.0 : 0.0;

                if (abs(data_[i][j] - expected) > EPSILON) {
                    return false;
                }
            }
        }

        return true;
    }

    bool isDiagonal() const {
        if (rows_ != columns_) return false;

        for (size_t i = 0; i < rows_; ++i) {
            for (size_t j = 0; j < columns_; ++j) {
                if (i != j && abs(data_[i][j]) > EPSILON) {
                    return false;
                }
            }
        }

        return true;
    }

    bool isSymmetric() const {
        if (rows_ != columns_) return false;

        for (size_t i = 0; i < rows_; ++i) {
            for (size_t j = i + 1; j < columns_; ++j) {
                if (abs(data_[i][j] - data_[j][i]) > EPSILON) {
                    return false;
                }
            }
        }

        return true;
    }

    bool isUpperTriangular() const {
        if (rows_ != columns_) return false;

        for (size_t i = 0; i < rows_; ++i) {
            for (size_t j = 0; j < i; ++j) {
                if (abs(data_[i][j]) > EPSILON) return false;
            }
        }

        return true;
    }

    bool isLowerTriangular() const {
        if (rows_ != columns_) return false;

        for (size_t i = 0; i < rows_; ++i) {
            for (size_t j = i + 1; j < columns_; ++j) {
                if (abs(data_[i][j]) > EPSILON) return false;
            }
        }

        return true;
    }

    size_t nonzeroCount() const {
        size_t count = 0;

        for (const auto& row : data_) {
            count += count_if(
                row.begin(), row.end(),
                [](double value) { return abs(value) > EPSILON; }
            );
        }

        return count;
    }

    double sparsity() const {
        return 1.0 - static_cast<double>(nonzeroCount()) /
            static_cast<double>(rows_ * columns_);
    }

    bool isSparse(double threshold = 0.5) const {
        if (threshold < 0 || threshold > 1) {
            throw MatrixError("Invalid sparsity threshold.");
        }

        return sparsity() >= threshold;
    }

    double trace() const {
        requireSquare();

        double result = 0;

        for (size_t i = 0; i < rows_; ++i) {
            result += data_[i][i];
        }

        return result;
    }

    double determinant() const {
        requireSquare();

        auto work = data_;
        double result = 1.0;

        for (size_t column = 0; column < rows_; ++column) {
            size_t pivot = column;

            for (size_t row = column + 1; row < rows_; ++row) {
                if (abs(work[row][column]) >
                    abs(work[pivot][column])) {
                    pivot = row;
                }
            }

            if (abs(work[pivot][column]) <= EPSILON) return 0.0;

            if (pivot != column) {
                swap(work[pivot], work[column]);
                result *= -1.0;
            }

            double pivotValue = work[column][column];
            result *= pivotValue;

            for (size_t row = column + 1; row < rows_; ++row) {
                double factor = work[row][column] / pivotValue;

                for (size_t j = column + 1; j < columns_; ++j) {
                    work[row][j] -= factor * work[column][j];
                }
            }
        }

        return result;
    }

    Matrix inverse() const {
        requireSquare();

        size_t n = rows_;
        auto left = data_;
        auto right = identity(n).data_;

        for (size_t column = 0; column < n; ++column) {
            size_t pivot = column;

            for (size_t row = column + 1; row < n; ++row) {
                if (abs(left[row][column]) >
                    abs(left[pivot][column])) {
                    pivot = row;
                }
            }

            if (abs(left[pivot][column]) <= EPSILON) {
                throw MatrixError("Singular matrix has no inverse.");
            }

            swap(left[pivot], left[column]);
            swap(right[pivot], right[column]);

            double divisor = left[column][column];

            for (size_t j = 0; j < n; ++j) {
                left[column][j] /= divisor;
                right[column][j] /= divisor;
            }

            for (size_t row = 0; row < n; ++row) {
                if (row == column) continue;

                double factor = left[row][column];

                for (size_t j = 0; j < n; ++j) {
                    left[row][j] -= factor * left[column][j];
                    right[row][j] -= factor * right[column][j];
                }
            }
        }

        return Matrix(right);
    }

    vector<MatrixProperty> analyze() const {
        vector<MatrixProperty> result;

        if (isIdentity()) result.push_back(MatrixProperty::Identity);
        if (isDiagonal()) result.push_back(MatrixProperty::Diagonal);
        if (isSymmetric()) result.push_back(MatrixProperty::Symmetric);

        if (isUpperTriangular()) {
            result.push_back(MatrixProperty::UpperTriangular);
        }

        if (isLowerTriangular()) {
            result.push_back(MatrixProperty::LowerTriangular);
        }

        if (isSparse()) result.push_back(MatrixProperty::Sparse);

        if (rows_ == columns_ && abs(determinant()) > EPSILON) {
            result.push_back(MatrixProperty::Invertible);
        }

        return result;
    }

    void print() const {
        for (const auto& row : data_) {
            cout << "[ ";

            for (double value : row) {
                cout << setw(9) << value << " ";
            }

            cout << "]\n";
        }
    }
};

// Sparse representation stores only nonzero values.
class SparseMatrix {
private:
    size_t rows_;
    size_t columns_;
    map<pair<size_t, size_t>, double> entries_;

public:
    SparseMatrix(size_t rows, size_t columns)
        : rows_(rows), columns_(columns) {
        if (rows == 0 || columns == 0) {
            throw MatrixError("Sparse dimensions must be positive.");
        }
    }

    void set(size_t row, size_t column, double value) {
        if (row >= rows_ || column >= columns_) {
            throw MatrixError("Sparse index out of bounds.");
        }

        if (!isfinite(value)) {
            throw MatrixError("Sparse values must be finite.");
        }

        auto key = make_pair(row, column);

        if (abs(value) <= EPSILON) {
            entries_.erase(key);
        } else {
            entries_[key] = value;
        }
    }

    double get(size_t row, size_t column) const {
        if (row >= rows_ || column >= columns_) {
            throw MatrixError("Sparse index out of bounds.");
        }

        auto iterator = entries_.find({row, column});

        return iterator == entries_.end() ? 0.0 : iterator->second;
    }

    vector<double> multiplyVector(const vector<double>& input) const {
        if (input.size() != columns_) {
            throw MatrixError("Vector dimension mismatch.");
        }

        for (double value : input) {
            if (!isfinite(value)) {
                throw MatrixError("Vector values must be finite.");
            }
        }

        vector<double> result(rows_, 0.0);

        for (const auto& [position, value] : entries_) {
            result[position.first] += value * input[position.second];
        }

        return result;
    }

    size_t storedElements() const {
        return entries_.size();
    }

    double sparsity() const {
        return 1.0 - static_cast<double>(entries_.size()) /
            static_cast<double>(rows_ * columns_);
    }
};

void printProperties(const Matrix& matrix) {
    for (MatrixProperty property : matrix.analyze()) {
        cout << "  - " << propertyName(property) << '\n';
    }
}

int main() {
    try {
        map<string, Matrix> examples;

        examples.emplace("Identity", Matrix::identity(3));

        examples.emplace(
            "Diagonal",
            Matrix::diagonal({2, 4, 8})
        );

        examples.emplace(
            "Symmetric",
            Matrix({
                {4, 2, 1},
                {2, 5, 3},
                {1, 3, 6}
            })
        );

        examples.emplace(
            "Upper triangular",
            Matrix({
                {2, 3, 4},
                {0, 5, 6},
                {0, 0, 7}
            })
        );

        examples.emplace(
            "Lower triangular",
            Matrix({
                {2, 0, 0},
                {3, 5, 0},
                {4, 6, 7}
            })
        );

        examples.emplace(
            "Sparse",
            Matrix({
                {1, 0, 0},
                {0, 0, 2},
                {0, 0, 0}
            })
        );

        cout << "MATRIX PROPERTY ANALYSIS\n";

        for (const auto& [name, matrix] : examples) {
            cout << "\n" << name << "\n";
            matrix.print();
            printProperties(matrix);

            cout << "Nonzero entries: " << matrix.nonzeroCount() << '\n';
            cout << "Sparsity: " << matrix.sparsity() << '\n';
        }

        Matrix original({
            {4, 7},
            {2, 6}
        });

        Matrix inverse = original.inverse();
        Matrix verification = original.multiply(inverse);

        cout << "\nINVERSE\n";
        inverse.print();

        cout << "Verification is identity: "
             << boolalpha << verification.isIdentity() << '\n';

        if (!verification.isIdentity()) {
            throw MatrixError("Inverse verification failed.");
        }

        cout << "\nDETERMINANT AND TRACE\n";
        cout << "Determinant: " << original.determinant() << '\n';
        cout << "Trace: " << original.trace() << '\n';

        cout << "\nSPARSE MATRIX STORAGE\n";

        SparseMatrix sparse(1000, 1000);
        sparse.set(0, 0, 5);
        sparse.set(500, 700, 9);
        sparse.set(999, 999, 3);

        vector<double> input(1000, 1.0);
        auto output = sparse.multiplyVector(input);

        cout << "Stored elements: " << sparse.storedElements() << '\n';
        cout << "Sparsity: " << sparse.sparsity() << '\n';
        cout << "Output at row 500: " << output[500] << '\n';

        cout << "\nEDGE CASE VALIDATION\n";

        try {
            Matrix singular({
                {1, 2},
                {2, 4}
            });

            singular.inverse();
        } catch (const MatrixError& error) {
            cout << "Singular matrix rejected: "
                 << error.what() << '\n';
        }

        try {
            Matrix rectangular({
                {1, 2, 3},
                {4, 5, 6}
            });

            rectangular.determinant();
        } catch (const MatrixError& error) {
            cout << "Rectangular determinant rejected: "
                 << error.what() << '\n';
        }

        cout << "\nAll matrix operations completed successfully.\n";

    } catch (const exception& error) {
        cerr << "Fatal error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
