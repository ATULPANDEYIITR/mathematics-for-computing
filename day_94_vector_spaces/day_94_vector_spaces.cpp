#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <numeric>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

constexpr double EPSILON = 1e-10;

class VectorError : public runtime_error {
public:
    explicit VectorError(const string& message)
        : runtime_error(message) {}
};

struct Vector {
    vector<double> coordinates;

    explicit Vector(vector<double> values)
        : coordinates(move(values)) {
        if (coordinates.empty()) {
            throw VectorError("A vector must have coordinates.");
        }

        for (double value : coordinates) {
            if (!isfinite(value)) {
                throw VectorError("Coordinates must be finite.");
            }
        }
    }

    size_t dimension() const {
        return coordinates.size();
    }

    void validate(const Vector& other) const {
        if (dimension() != other.dimension()) {
            throw VectorError("Vector dimension mismatch.");
        }
    }

    Vector operator+(const Vector& other) const {
        validate(other);
        vector<double> result(dimension());

        for (size_t i = 0; i < dimension(); ++i) {
            result[i] = coordinates[i] + other.coordinates[i];
        }

        return Vector(result);
    }

    Vector operator*(double scalar) const {
        if (!isfinite(scalar)) {
            throw VectorError("Scalar must be finite.");
        }

        vector<double> result;

        for (double value : coordinates) {
            result.push_back(value * scalar);
        }

        return Vector(result);
    }

    double dot(const Vector& other) const {
        validate(other);

        double result = 0;

        for (size_t i = 0; i < dimension(); ++i) {
            result += coordinates[i] * other.coordinates[i];
        }

        return result;
    }

    bool isZero() const {
        return all_of(
            coordinates.begin(),
            coordinates.end(),
            [](double x) { return abs(x) <= EPSILON; }
        );
    }

    void print() const {
        cout << "(";

        for (size_t i = 0; i < dimension(); ++i) {
            cout << fixed << setprecision(3) << coordinates[i];

            if (i + 1 < dimension()) cout << ", ";
        }

        cout << ")";
    }
};

using Matrix = vector<vector<double>>;

struct EliminationResult {
    Matrix matrix;
    vector<size_t> pivots;
};

EliminationResult rref(Matrix matrix) {
    if (matrix.empty()) return {matrix, {}};

    const size_t rows = matrix.size();
    const size_t columns = matrix.front().size();

    for (const auto& row : matrix) {
        if (row.size() != columns) {
            throw VectorError("Matrix must be rectangular.");
        }

        for (double value : row) {
            if (!isfinite(value)) {
                throw VectorError("Matrix contains non-finite values.");
            }
        }
    }

    size_t pivotRow = 0;
    vector<size_t> pivots;

    for (size_t column = 0; column < columns; ++column) {
        size_t selected = pivotRow;

        for (size_t r = pivotRow; r < rows; ++r) {
            if (abs(matrix[r][column]) >
                abs(matrix[selected][column])) {
                selected = r;
            }
        }

        if (pivotRow >= rows ||
            abs(matrix[selected][column]) <= EPSILON) {
            continue;
        }

        swap(matrix[pivotRow], matrix[selected]);

        double pivot = matrix[pivotRow][column];

        for (double& value : matrix[pivotRow]) {
            value /= pivot;
        }

        for (size_t r = 0; r < rows; ++r) {
            if (r == pivotRow) continue;

            double factor = matrix[r][column];

            for (size_t c = 0; c < columns; ++c) {
                matrix[r][c] -= factor * matrix[pivotRow][c];
            }
        }

        pivots.push_back(column);
        ++pivotRow;

        if (pivotRow == rows) break;
    }

    return {matrix, pivots};
}

Matrix columnMatrix(const vector<Vector>& vectors) {
    if (vectors.empty()) return {};

    size_t dimension = vectors.front().dimension();

    Matrix matrix(dimension, vector<double>(vectors.size()));

    for (const auto& v : vectors) {
        if (v.dimension() != dimension) {
            throw VectorError("Inconsistent vector dimensions.");
        }
    }

    for (size_t column = 0; column < vectors.size(); ++column) {
        for (size_t row = 0; row < dimension; ++row) {
            matrix[row][column] = vectors[column].coordinates[row];
        }
    }

    return matrix;
}

size_t matrixRank(const vector<Vector>& vectors) {
    if (vectors.empty()) return 0;

    return rref(columnMatrix(vectors)).pivots.size();
}

bool independent(const vector<Vector>& vectors) {
    if (vectors.empty()) return true;

    return matrixRank(vectors) == vectors.size();
}

bool belongsToSpan(
    const vector<Vector>& generators,
    const Vector& target
) {
    if (generators.empty()) return target.isZero();

    if (generators.front().dimension() != target.dimension()) {
        throw VectorError("Target dimension mismatch.");
    }

    return matrixRank(generators) ==
           matrixRank([&]() {
               vector<Vector> combined = generators;
               combined.push_back(target);
               return combined;
           }());
}

vector<Vector> extractBasis(const vector<Vector>& vectors) {
    vector<Vector> basis;
    size_t currentRank = 0;

    for (const auto& candidate : vectors) {
        vector<Vector> extended = basis;
        extended.push_back(candidate);

        size_t newRank = matrixRank(extended);

        if (newRank > currentRank) {
            basis.push_back(candidate);
            currentRank = newRank;
        }
    }

    return basis;
}

Vector coordinatesInBasis(
    const vector<Vector>& basis,
    const Vector& target
) {
    if (basis.empty()) {
        if (target.isZero()) return Vector({0});
        throw VectorError("Empty basis cannot represent target.");
    }

    if (!independent(basis)) {
        throw VectorError("Basis vectors must be independent.");
    }

    if (!belongsToSpan(basis, target)) {
        throw VectorError("Target is outside the basis span.");
    }

    Matrix matrix = columnMatrix(basis);

    for (size_t row = 0; row < matrix.size(); ++row) {
        matrix[row].push_back(target.coordinates[row]);
    }

    auto result = rref(matrix);

    vector<double> coefficients(basis.size(), 0);

    for (size_t row = 0; row < result.pivots.size(); ++row) {
        size_t pivot = result.pivots[row];

        if (pivot < basis.size()) {
            coefficients[pivot] = result.matrix[row].back();
        }
    }

    return Vector(coefficients);
}

class VectorSpace {
private:
    string name;
    size_t ambientDimension;
    vector<Vector> generators;

public:
    VectorSpace(
        string spaceName,
        size_t dimension,
        vector<Vector> values
    )
        : name(move(spaceName)),
          ambientDimension(dimension),
          generators(move(values)) {

        if (name.empty() || dimension == 0) {
            throw VectorError("Invalid vector space definition.");
        }

        for (const auto& vector : generators) {
            if (vector.dimension() != ambientDimension) {
                throw VectorError("Generator dimension mismatch.");
            }
        }
    }

    size_t dimension() const {
        return matrixRank(generators);
    }

    vector<Vector> basis() const {
        return extractBasis(generators);
    }

    bool contains(const Vector& target) const {
        if (target.dimension() != ambientDimension) return false;
        return belongsToSpan(generators, target);
    }

    void report() const {
        cout << "\nVector space: " << name << "\n";
        cout << "Ambient dimension: " << ambientDimension << "\n";
        cout << "Dimension: " << dimension() << "\n";
        cout << "Basis: ";

        for (const auto& vector : basis()) {
            vector.print();
            cout << " ";
        }

        cout << "\n";
    }
};

int main() {
    try {
        cout << "VECTOR SPACES AND LINEAR ALGEBRA\n";
        cout << "================================\n";

        Vector e1({1, 0, 0});
        Vector e2({0, 1, 0});
        Vector e3({0, 0, 1});

        vector<Vector> standardBasis = {e1, e2, e3};

        cout << "\n1. Standard basis of R3\n";
        cout << "Independent: "
             << boolalpha << independent(standardBasis) << "\n";
        cout << "Dimension: " << matrixRank(standardBasis) << "\n";

        cout << "\n2. Dependent vectors\n";

        vector<Vector> dependent = {
            Vector({1, 2, 3}),
            Vector({2, 4, 6}),
            Vector({3, 6, 9})
        };

        cout << "Independent: " << independent(dependent) << "\n";
        cout << "Rank: " << matrixRank(dependent) << "\n";

        cout << "\n3. Span membership\n";

        vector<Vector> planeGenerators = {
            Vector({1, 0, 1}),
            Vector({0, 1, 1})
        };

        Vector inside({3, 4, 7});
        Vector outside({1, 1, 0});

        cout << "Inside: "
             << belongsToSpan(planeGenerators, inside) << "\n";

        cout << "Outside: "
             << belongsToSpan(planeGenerators, outside) << "\n";

        cout << "\n4. Basis extraction\n";

        vector<Vector> candidates = {
            e1,
            e2,
            Vector({1, 1, 0}),
            e3
        };

        auto basis = extractBasis(candidates);

        for (const auto& vector : basis) {
            vector.print();
            cout << "\n";
        }

        cout << "Basis dimension: " << basis.size() << "\n";

        cout << "\n5. Coordinates relative to a basis\n";

        vector<Vector> customBasis = {
            Vector({1, 1, 0}),
            Vector({0, 1, 1}),
            Vector({1, 0, 1})
        };

        Vector target({4, 5, 3});
        Vector coefficients = coordinatesInBasis(customBasis, target);

        cout << "Coordinates: ";
        coefficients.print();
        cout << "\n";

        cout << "\n6. Vector space domain model\n";

        VectorSpace plane(
            "Plane in R3",
            3,
            {
                Vector({1, 0, 1}),
                Vector({0, 1, 1}),
                Vector({1, 1, 2})
            }
        );

        plane.report();

        cout << "Contains (2,3,5): "
             << plane.contains(Vector({2, 3, 5})) << "\n";

        cout << "\n7. Vector arithmetic\n";

        Vector a({2, 3, 4});
        Vector b({1, 2, 1});

        Vector sum = a + b;

        cout << "a + b = ";
        sum.print();
        cout << "\nDot product = " << a.dot(b) << "\n";

        cout << "\n8. Edge cases\n";

        cout << "Empty collection rank: "
             << matrixRank({}) << "\n";

        cout << "Zero vector independent: "
             << independent({Vector({0, 0})}) << "\n";

        cout << "Zero vector belongs to empty span: "
             << belongsToSpan({}, Vector({0, 0})) << "\n";

        try {
            Vector invalid({1, 2});
            invalid + Vector({1, 2, 3});
        } catch (const VectorError& error) {
            cout << "Expected error: " << error.what() << "\n";
        }

        cout << "\nAll computations completed.\n";

    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << "\n";
        return 1;
    }

    return 0;
}
