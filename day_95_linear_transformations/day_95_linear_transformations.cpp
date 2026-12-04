#include <algorithm>
#include <cassert>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

constexpr double EPSILON = 1e-10;

class LinearAlgebraError : public runtime_error {
public:
    explicit LinearAlgebraError(const string& message)
        : runtime_error(message) {}
};

struct Vector {
    vector<double> values;

    explicit Vector(vector<double> v) : values(move(v)) {
        if (values.empty()) {
            throw LinearAlgebraError("Vector cannot be empty.");
        }

        for (double x : values) {
            if (!isfinite(x)) {
                throw LinearAlgebraError("Vector values must be finite.");
            }
        }
    }

    size_t dimension() const {
        return values.size();
    }

    void display() const {
        cout << "[";
        for (size_t i = 0; i < values.size(); ++i) {
            cout << fixed << setprecision(3) << values[i];
            if (i + 1 < values.size()) cout << ", ";
        }
        cout << "]\n";
    }
};

struct RREFResult {
    vector<vector<double>> matrix;
    vector<size_t> pivots;
};

class Matrix {
private:
    vector<vector<double>> data;
    size_t rows;
    size_t cols;

public:
    explicit Matrix(vector<vector<double>> input)
        : data(move(input)) {

        if (data.empty() || data[0].empty()) {
            throw LinearAlgebraError("Matrix dimensions must be positive.");
        }

        rows = data.size();
        cols = data[0].size();

        for (const auto& row : data) {
            if (row.size() != cols) {
                throw LinearAlgebraError("Matrix must be rectangular.");
            }

            for (double value : row) {
                if (!isfinite(value)) {
                    throw LinearAlgebraError(
                        "Matrix entries must be finite."
                    );
                }
            }
        }
    }

    size_t rowCount() const {
        return rows;
    }

    size_t columnCount() const {
        return cols;
    }

    static Matrix identity(size_t n) {
        if (n == 0) {
            throw LinearAlgebraError("Identity dimension must be positive.");
        }

        vector<vector<double>> result(
            n, vector<double>(n, 0.0)
        );

        for (size_t i = 0; i < n; ++i) {
            result[i][i] = 1.0;
        }

        return Matrix(result);
    }

    void display() const {
        for (const auto& row : data) {
            cout << "[ ";
            for (double value : row) {
                cout << fixed << setprecision(3) << setw(9)
                     << value << " ";
            }
            cout << "]\n";
        }
    }

    Vector apply(const Vector& vector) const {
        if (vector.dimension() != cols) {
            throw LinearAlgebraError(
                "Vector dimension does not match matrix columns."
            );
        }

        vector<double> result(rows, 0.0);

        for (size_t i = 0; i < rows; ++i) {
            for (size_t j = 0; j < cols; ++j) {
                result[i] += data[i][j] * vector.values[j];
            }
        }

        return Vector(result);
    }

    Matrix multiply(const Matrix& other) const {
        if (cols != other.rows) {
            throw LinearAlgebraError(
                "Incompatible dimensions for multiplication."
            );
        }

        vector<vector<double>> result(
            rows, vector<double>(other.cols, 0.0)
        );

        for (size_t i = 0; i < rows; ++i) {
            for (size_t k = 0; k < cols; ++k) {
                for (size_t j = 0; j < other.cols; ++j) {
                    result[i][j] += data[i][k] * other.data[k][j];
                }
            }
        }

        return Matrix(result);
    }

    Matrix transpose() const {
        vector<vector<double>> result(
            cols, vector<double>(rows)
        );

        for (size_t i = 0; i < rows; ++i) {
            for (size_t j = 0; j < cols; ++j) {
                result[j][i] = data[i][j];
            }
        }

        return Matrix(result);
    }

    RREFResult rref() const {
        vector<vector<double>> a = data;
        vector<size_t> pivots;

        size_t pivotRow = 0;

        for (size_t col = 0; col < cols && pivotRow < rows; ++col) {
            size_t selected = pivotRow;

            for (size_t r = pivotRow + 1; r < rows; ++r) {
                if (abs(a[r][col]) > abs(a[selected][col])) {
                    selected = r;
                }
            }

            if (abs(a[selected][col]) < EPSILON) {
                continue;
            }

            swap(a[pivotRow], a[selected]);

            double pivot = a[pivotRow][col];

            for (size_t j = 0; j < cols; ++j) {
                a[pivotRow][j] /= pivot;
            }

            for (size_t r = 0; r < rows; ++r) {
                if (r == pivotRow) continue;

                double factor = a[r][col];

                for (size_t j = 0; j < cols; ++j) {
                    a[r][j] -= factor * a[pivotRow][j];
                }
            }

            for (double& value : a[pivotRow]) {
                if (abs(value) < EPSILON) value = 0.0;
            }

            pivots.push_back(col);
            ++pivotRow;
        }

        return {a, pivots};
    }

    size_t rank() const {
        return rref().pivots.size();
    }

    vector<Vector> kernelBasis() const {
        RREFResult reduced = rref();

        vector<bool> isPivot(cols, false);

        for (size_t pivot : reduced.pivots) {
            isPivot[pivot] = true;
        }

        vector<Vector> basis;

        for (size_t freeCol = 0; freeCol < cols; ++freeCol) {
            if (isPivot[freeCol]) continue;

            vector<double> v(cols, 0.0);
            v[freeCol] = 1.0;

            for (size_t row = 0;
                 row < reduced.pivots.size(); ++row) {

                size_t pivotCol = reduced.pivots[row];

                v[pivotCol] = -reduced.matrix[row][freeCol];
            }

            for (double& value : v) {
                if (abs(value) < EPSILON) value = 0.0;
            }

            basis.emplace_back(v);
        }

        return basis;
    }

    vector<Vector> imageBasis() const {
        RREFResult reduced = rref();

        vector<Vector> basis;

        // The original matrix columns at pivot positions form
        // a basis for the column space.
        for (size_t pivot : reduced.pivots) {
            vector<double> column(rows);

            for (size_t i = 0; i < rows; ++i) {
                column[i] = data[i][pivot];
            }

            basis.emplace_back(column);
        }

        return basis;
    }

    bool verifiesRankNullity() const {
        return rank() + kernelBasis().size() == cols;
    }
};

enum class TransformationType {
    Projection,
    Rotation,
    Scaling,
    General
};

struct Transformation {
    string name;
    string domain;
    string codomain;
    TransformationType type;
    Matrix matrix;

    Transformation(
        string n,
        string d,
        string c,
        TransformationType t,
        Matrix m
    ) : name(move(n)),
        domain(move(d)),
        codomain(move(c)),
        type(t),
        matrix(move(m)) {}

    void analyze() const {
        size_t r = matrix.rank();
        size_t nullity = matrix.kernelBasis().size();

        cout << "\nTransformation: " << name << "\n";
        cout << "Domain: " << domain << "\n";
        cout << "Codomain: " << codomain << "\n";
        cout << "Rank: " << r << "\n";
        cout << "Nullity: " << nullity << "\n";
        cout << "Rank-nullity verified: "
             << boolalpha << (r + nullity == matrix.columnCount())
             << "\n";

        cout << "Kernel basis:\n";

        for (const auto& v : matrix.kernelBasis()) {
            v.display();
        }

        cout << "Image basis:\n";

        for (const auto& v : matrix.imageBasis()) {
            v.display();
        }
    }
};

void demonstrateProjection() {
    cout << "\n=== 1. Projection onto XY Plane ===\n";

    Matrix projection({
        {1, 0, 0},
        {0, 1, 0},
        {0, 0, 0}
    });

    Transformation transform(
        "XY Projection",
        "R3",
        "R3",
        TransformationType::Projection,
        projection
    );

    projection.display();

    Vector input({3, 4, 5});

    cout << "Input: ";
    input.display();

    cout << "Output: ";
    projection.apply(input).display();

    transform.analyze();
}

void demonstrateRotation() {
    cout << "\n=== 2. Rotation ===\n";

    double angle = acos(-1.0) / 2.0;

    Matrix rotation({
        {cos(angle), -sin(angle)},
        {sin(angle), cos(angle)}
    });

    rotation.display();

    Vector input({1, 0});

    cout << "Rotated vector: ";
    rotation.apply(input).display();

    cout << "Rank: " << rotation.rank() << "\n";
}

void demonstrateRectangularMatrix() {
    cout << "\n=== 3. Rectangular Matrix ===\n";

    Matrix matrix({
        {1, 2, 3},
        {2, 4, 6}
    });

    matrix.display();

    cout << "Rank: " << matrix.rank() << "\n";

    cout << "Kernel basis:\n";

    for (const auto& v : matrix.kernelBasis()) {
        v.display();
    }

    cout << "Image basis:\n";

    for (const auto& v : matrix.imageBasis()) {
        v.display();
    }

    assert(matrix.verifiesRankNullity());
}

void demonstrateComposition() {
    cout << "\n=== 4. Composition ===\n";

    Matrix scaling({
        {2, 0},
        {0, 3}
    });

    Matrix rotation({
        {0, -1},
        {1, 0}
    });

    Matrix composition = rotation.multiply(scaling);

    Vector input({1, 2});

    Vector first = rotation.apply(scaling.apply(input));
    Vector second = composition.apply(input);

    cout << "Sequential application: ";
    first.display();

    cout << "Composed application: ";
    second.display();

    for (size_t i = 0; i < first.dimension(); ++i) {
        assert(abs(first.values[i] - second.values[i]) < EPSILON);
    }
}

void demonstrateEdgeCases() {
    cout << "\n=== 5. Edge Cases ===\n";

    Matrix zero({
        {0, 0, 0},
        {0, 0, 0}
    });

    cout << "Zero matrix rank: " << zero.rank() << "\n";
    cout << "Zero matrix nullity: "
         << zero.kernelBasis().size() << "\n";

    Matrix identity = Matrix::identity(3);

    cout << "Identity rank: " << identity.rank() << "\n";
    cout << "Identity nullity: "
         << identity.kernelBasis().size() << "\n";

    try {
        zero.apply(Vector({1, 2}));
    } catch (const LinearAlgebraError& error) {
        cout << "Expected error: " << error.what() << "\n";
    }
}

void runTests() {
    Matrix matrix({
        {1, 2, 3},
        {2, 4, 6}
    });

    assert(matrix.rank() == 1);
    assert(matrix.kernelBasis().size() == 2);
    assert(matrix.verifiesRankNullity());

    Matrix identity = Matrix::identity(4);
    assert(identity.rank() == 4);

    Matrix zero({
        {0, 0},
        {0, 0}
    });

    assert(zero.rank() == 0);
    assert(zero.kernelBasis().size() == 2);

    cout << "\nAll automated tests passed.\n";
}

int main() {
    try {
        cout << "LINEAR TRANSFORMATION ENGINE\n";
        cout << "============================\n";

        demonstrateProjection();
        demonstrateRotation();
        demonstrateRectangularMatrix();
        demonstrateComposition();
        demonstrateEdgeCases();
        runTests();

    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << "\n";
        return 1;
    }

    return 0;
}
