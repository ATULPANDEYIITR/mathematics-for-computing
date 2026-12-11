#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

/*
 * Multivariable Calculus Engine using forward-mode automatic differentiation.
 *
 * Scalar field:
 * f(x,y,z) = x²y + 3yz² + sin(x)
 *
 * C++17, standard library only.
 *
 * Automatic differentiation calculates derivatives through the chain rule
 * without numerical finite-difference approximations.
 */

using Vector = std::vector<double>;

class CalculusException : public std::runtime_error {
public:
    explicit CalculusException(const std::string& message)
        : std::runtime_error(message) {}
};

struct Point {
    Vector coordinates;

    explicit Point(Vector values) : coordinates(std::move(values)) {
        if (coordinates.empty()) {
            throw CalculusException("Point cannot be empty.");
        }

        for (double value : coordinates) {
            if (!std::isfinite(value)) {
                throw CalculusException("Coordinates must be finite.");
            }
        }
    }
};

struct Dual {
    double value;
    Vector derivative;

    Dual(double v, Vector d)
        : value(v), derivative(std::move(d)) {}

    static Dual constant(double value, std::size_t dimension) {
        return Dual(value, Vector(dimension, 0.0));
    }

    static Dual variable(
        double value,
        std::size_t dimension,
        std::size_t index
    ) {
        if (index >= dimension) {
            throw CalculusException("Invalid variable index.");
        }

        Vector derivative(dimension, 0.0);
        derivative[index] = 1.0;

        return Dual(value, std::move(derivative));
    }
};

void validateDimensions(const Dual& a, const Dual& b) {
    if (a.derivative.size() != b.derivative.size()) {
        throw CalculusException("Dual dimensions do not match.");
    }
}

Dual operator+(const Dual& a, const Dual& b) {
    validateDimensions(a, b);

    Vector derivative(a.derivative.size());

    for (std::size_t i = 0; i < derivative.size(); ++i) {
        derivative[i] = a.derivative[i] + b.derivative[i];
    }

    return Dual(a.value + b.value, std::move(derivative));
}

Dual operator-(const Dual& a, const Dual& b) {
    validateDimensions(a, b);

    Vector derivative(a.derivative.size());

    for (std::size_t i = 0; i < derivative.size(); ++i) {
        derivative[i] = a.derivative[i] - b.derivative[i];
    }

    return Dual(a.value - b.value, std::move(derivative));
}

Dual operator*(const Dual& a, const Dual& b) {
    validateDimensions(a, b);

    Vector derivative(a.derivative.size());

    // Product rule: d(ab) = a(db) + b(da).
    for (std::size_t i = 0; i < derivative.size(); ++i) {
        derivative[i] =
            a.value * b.derivative[i] +
            b.value * a.derivative[i];
    }

    return Dual(a.value * b.value, std::move(derivative));
}

Dual operator/(const Dual& a, const Dual& b) {
    validateDimensions(a, b);

    if (b.value == 0.0) {
        throw CalculusException("Division by zero.");
    }

    Vector derivative(a.derivative.size());

    for (std::size_t i = 0; i < derivative.size(); ++i) {
        derivative[i] =
            (b.value * a.derivative[i] -
             a.value * b.derivative[i]) /
            (b.value * b.value);
    }

    return Dual(a.value / b.value, std::move(derivative));
}

Dual sin(const Dual& a) {
    const double cosine = std::cos(a.value);
    Vector derivative(a.derivative.size());

    for (std::size_t i = 0; i < derivative.size(); ++i) {
        derivative[i] = cosine * a.derivative[i];
    }

    return Dual(std::sin(a.value), std::move(derivative));
}

Dual cos(const Dual& a) {
    const double negativeSine = -std::sin(a.value);
    Vector derivative(a.derivative.size());

    for (std::size_t i = 0; i < derivative.size(); ++i) {
        derivative[i] = negativeSine * a.derivative[i];
    }

    return Dual(std::cos(a.value), std::move(derivative));
}

class CalculusEngine {
private:
    std::size_t dimension;

    static void validateFinite(const Dual& result) {
        if (!std::isfinite(result.value)) {
            throw CalculusException("Non-finite function result.");
        }

        for (double value : result.derivative) {
            if (!std::isfinite(value)) {
                throw CalculusException("Non-finite derivative.");
            }
        }
    }

public:
    explicit CalculusEngine(std::size_t dimensions)
        : dimension(dimensions) {
        if (dimension == 0) {
            throw CalculusException("Dimension must be positive.");
        }
    }

    Dual evaluate(const Point& point) const {
        if (point.coordinates.size() != dimension) {
            throw CalculusException("Point dimension mismatch.");
        }

        std::vector<Dual> variables;
        variables.reserve(dimension);

        for (std::size_t i = 0; i < dimension; ++i) {
            variables.push_back(
                Dual::variable(point.coordinates[i], dimension, i)
            );
        }

        const Dual& x = variables[0];
        const Dual& y = variables[1];
        const Dual& z = variables[2];

        // f(x,y,z) = x*x*y + 3*y*z*z + sin(x).
        Dual three = Dual::constant(3.0, dimension);

        Dual result =
            x * x * y +
            three * y * z * z +
            sin(x);

        validateFinite(result);

        return result;
    }

    static double dot(const Vector& a, const Vector& b) {
        if (a.size() != b.size()) {
            throw CalculusException("Vector dimension mismatch.");
        }

        double result = 0.0;

        for (std::size_t i = 0; i < a.size(); ++i) {
            result += a[i] * b[i];
        }

        return result;
    }

    static double norm(const Vector& vector) {
        double result = 0.0;

        for (double value : vector) {
            if (!std::isfinite(value)) {
                throw CalculusException("Vector contains invalid values.");
            }

            result = std::hypot(result, value);
        }

        return result;
    }

    static Vector normalize(const Vector& vector) {
        const double length = norm(vector);

        if (length == 0.0) {
            throw CalculusException("Zero vector cannot be normalized.");
        }

        Vector unit = vector;

        for (double& value : unit) {
            value /= length;
        }

        return unit;
    }

    double directionalDerivative(
        const Point& point,
        const Vector& direction
    ) const {
        if (direction.size() != dimension) {
            throw CalculusException("Direction dimension mismatch.");
        }

        const Vector unit = normalize(direction);
        const Dual result = evaluate(point);

        return dot(result.derivative, unit);
    }

    void display(const Point& point) const {
        const Dual result = evaluate(point);

        std::cout << "\nFunction value: " << result.value << '\n';

        std::cout << "\nPartial derivatives:\n";

        for (std::size_t i = 0; i < dimension; ++i) {
            std::cout << "df/d" << "xyz"[i]
                      << " = " << result.derivative[i] << '\n';
        }

        std::cout << "\nGradient magnitude: "
                  << norm(result.derivative) << '\n';

        std::cout << "Gradient direction: ";

        const Vector unitGradient = normalize(result.derivative);

        for (double value : unitGradient) {
            std::cout << value << ' ';
        }

        std::cout << '\n';
    }
};

int main() {
    try {
        std::cout << std::fixed << std::setprecision(10);

        std::cout << "MULTIVARIABLE CALCULUS ENGINE\n";
        std::cout << "f(x,y,z) = x^2*y + 3*y*z^2 + sin(x)\n";

        CalculusEngine engine(3);

        Point point({2.0, 3.0, 1.0});

        std::cout << "\nEvaluation point: (2, 3, 1)\n";

        engine.display(point);

        Vector direction = {1.0, 2.0, 2.0};

        std::cout << "\nDirectional derivative\n";

        std::cout << "Direction: ";

        for (double value : direction) {
            std::cout << value << ' ';
        }

        std::cout << '\n';

        const double directional =
            engine.directionalDerivative(point, direction);

        std::cout << "Directional derivative: "
                  << directional << '\n';

        std::cout << "\nValidation\n";

        const Dual result = engine.evaluate(point);

        const Vector expected = {
            2.0 * 2.0 * 3.0 + std::cos(2.0),
            2.0 * 2.0 + 3.0,
            6.0 * 3.0 * 1.0
        };

        for (std::size_t i = 0; i < expected.size(); ++i) {
            if (std::abs(
                result.derivative[i] - expected[i]
            ) > 1e-10) {
                throw CalculusException(
                    "Automatic differentiation verification failed."
                );
            }
        }

        std::cout << "Analytical gradient verified.\n";

        const Vector unit = CalculusEngine::normalize(direction);

        if (std::abs(CalculusEngine::norm(unit) - 1.0) > 1e-12) {
            throw CalculusException("Normalization test failed.");
        }

        std::cout << "Direction normalization verified.\n";

        try {
            CalculusEngine::normalize({0.0, 0.0, 0.0});
        } catch (const CalculusException& error) {
            std::cout << "Expected error: " << error.what() << '\n';
        }

        try {
            engine.evaluate(Point({1.0, 2.0}));
        } catch (const CalculusException& error) {
            std::cout << "Dimension validation: "
                      << error.what() << '\n';
        }

        std::cout << "\nComputational properties:\n";
        std::cout << "Forward-mode differentiation evaluates "
                     "the expression once.\n";
        std::cout << "For n variables, gradient storage is O(n).\n";
        std::cout << "Gradient computation uses O(n) arithmetic "
                     "operations for this expression.\n";

    } catch (const std::exception& error) {
        std::cerr << "Calculation failed: "
                  << error.what() << '\n';

        return 1;
    }

    return 0;
}
