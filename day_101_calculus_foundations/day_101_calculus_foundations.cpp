/*
 * CALCULUS FOUNDATIONS
 * C++17 implementation
 *
 * Topics:
 * - Limits
 * - Continuity
 * - Derivatives
 * - Derivative rules
 *
 * Compile:
 * g++ -std=c++17 -O2 -Wall -Wextra -pedantic calculus.cpp -o calculus
 */

#include <algorithm>
#include <cmath>
#include <functional>
#include <iomanip>
#include <iostream>
#include <limits>
#include <map>
#include <memory>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

using namespace std;

constexpr double EPSILON = 1e-10;

class CalculusException : public runtime_error {
public:
    using runtime_error::runtime_error;
};

class DomainException : public CalculusException {
public:
    using CalculusException::CalculusException;
};

class ValidationException : public CalculusException {
public:
    using CalculusException::CalculusException;
};

enum class ContinuityStatus {
    Continuous,
    Discontinuous,
    Undefined,
    Inconclusive
};

string statusName(ContinuityStatus status) {
    switch (status) {
        case ContinuityStatus::Continuous:
            return "Continuous";
        case ContinuityStatus::Discontinuous:
            return "Discontinuous";
        case ContinuityStatus::Undefined:
            return "Undefined";
        case ContinuityStatus::Inconclusive:
            return "Inconclusive";
    }

    return "Unknown";
}

struct NumericalResult {
    double value;
    double errorEstimate;
    string method;
};

struct LimitResult {
    double leftLimit;
    double rightLimit;
    double value;
    bool exists;
};

struct ContinuityResult {
    ContinuityStatus status;
    double functionValue;
    double limitValue;
};

class MathFunction {
private:
    string name;
    function<double(double)> evaluator;

public:
    MathFunction(
        string functionName,
        function<double(double)> functionEvaluator
    ) :
        name(move(functionName)),
        evaluator(move(functionEvaluator)) {

        if (name.empty() || !evaluator) {
            throw ValidationException("Invalid mathematical function.");
        }
    }

    double operator()(double x) const {
        if (!isfinite(x)) {
            throw ValidationException("Input must be finite.");
        }

        double result;

        try {
            result = evaluator(x);
        } catch (const exception& error) {
            throw DomainException(
                name + ": " + error.what()
            );
        }

        if (!isfinite(result)) {
            throw DomainException("Function result is not finite.");
        }

        return result;
    }

    const string& getName() const {
        return name;
    }
};

class CalculusEngine {
private:
    double tolerance;
    int maxIterations;

    static double averageLastThree(
        const vector<double>& values
    ) {
        if (values.size() < 3) {
            throw CalculusException("Insufficient numerical samples.");
        }

        const size_t n = values.size();

        return (
            values[n - 1] +
            values[n - 2] +
            values[n - 3]
        ) / 3.0;
    }

    static double spreadLastThree(
        const vector<double>& values
    ) {
        const size_t n = values.size();

        auto first = values.begin() + static_cast<long>(n - 3);

        auto bounds = minmax_element(first, values.end());

        return *bounds.second - *bounds.first;
    }

public:
    explicit CalculusEngine(
        double comparisonTolerance = 1e-5,
        int iterations = 30
    ) :
        tolerance(comparisonTolerance),
        maxIterations(iterations) {

        if (
            !isfinite(tolerance) ||
            tolerance <= 0 ||
            maxIterations < 3
        ) {
            throw ValidationException("Invalid engine configuration.");
        }
    }

    NumericalResult derivative(
        const MathFunction& f,
        double x
    ) const {
        if (!isfinite(x)) {
            throw ValidationException("Invalid differentiation point.");
        }

        const double h =
            pow(EPSILON, 0.25) * max(1.0, abs(x));

        auto centralDifference = [&](double step) {
            return (
                f(x + step) - f(x - step)
            ) / (2.0 * step);
        };

        const double coarse = centralDifference(h);
        const double fine = centralDifference(h / 2.0);

        const double improved =
            fine + (fine - coarse) / 3.0;

        return {
            improved,
            abs(improved - fine),
            "Richardson extrapolated central difference"
        };
    }

    LimitResult limit(
        const MathFunction& f,
        double point
    ) const {
        if (!isfinite(point)) {
            throw ValidationException("Invalid limit point.");
        }

        vector<double> left;
        vector<double> right;

        for (int i = 0; i < maxIterations; ++i) {
            const double h = 0.1 / pow(2.0, i);

            if (h < 1e-12) {
                break;
            }

            try {
                left.push_back(f(point - h));
                right.push_back(f(point + h));
            } catch (const DomainException&) {
                continue;
            }
        }

        if (left.size() < 3 || right.size() < 3) {
            return {
                numeric_limits<double>::quiet_NaN(),
                numeric_limits<double>::quiet_NaN(),
                numeric_limits<double>::quiet_NaN(),
                false
            };
        }

        const double leftValue = averageLastThree(left);
        const double rightValue = averageLastThree(right);

        const bool stable =
            spreadLastThree(left) <= tolerance &&
            spreadLastThree(right) <= tolerance;

        const bool equal =
            abs(leftValue - rightValue) <= tolerance;

        return {
            leftValue,
            rightValue,
            stable && equal
                ? (leftValue + rightValue) / 2.0
                : numeric_limits<double>::quiet_NaN(),
            stable && equal
        };
    }

    ContinuityResult continuity(
        const MathFunction& f,
        double point
    ) const {
        double functionValue;

        try {
            functionValue = f(point);
        } catch (const DomainException&) {
            return {
                ContinuityStatus::Undefined,
                numeric_limits<double>::quiet_NaN(),
                numeric_limits<double>::quiet_NaN()
            };
        }

        const auto limitResult = limit(f, point);

        if (!limitResult.exists) {
            return {
                ContinuityStatus::Discontinuous,
                functionValue,
                numeric_limits<double>::quiet_NaN()
            };
        }

        const bool continuous =
            abs(functionValue - limitResult.value) <= tolerance;

        return {
            continuous
                ? ContinuityStatus::Continuous
                : ContinuityStatus::Discontinuous,
            functionValue,
            limitResult.value
        };
    }

    double leftDerivative(
        const MathFunction& f,
        double x,
        double h = 1e-5
    ) const {
        if (!isfinite(h) || h <= 0) {
            throw ValidationException("Invalid step size.");
        }

        return (f(x) - f(x - h)) / h;
    }

    double rightDerivative(
        const MathFunction& f,
        double x,
        double h = 1e-5
    ) const {
        if (!isfinite(h) || h <= 0) {
            throw ValidationException("Invalid step size.");
        }

        return (f(x + h) - f(x)) / h;
    }
};

/*
 * Polynomial uses coefficients in ascending order:
 * [a0, a1, a2] represents a0 + a1*x + a2*x^2.
 *
 * Symbolic differentiation is exact for polynomial coefficients.
 */

class Polynomial {
private:
    vector<double> coefficients;

    void normalize() {
        while (
            coefficients.size() > 1 &&
            abs(coefficients.back()) <= EPSILON
        ) {
            coefficients.pop_back();
        }
    }

public:
    explicit Polynomial(vector<double> values) :
        coefficients(move(values)) {

        if (coefficients.empty()) {
            throw ValidationException(
                "Polynomial requires at least one coefficient."
            );
        }

        for (double value : coefficients) {
            if (!isfinite(value)) {
                throw ValidationException(
                    "Polynomial coefficients must be finite."
                );
            }
        }

        normalize();
    }

    double evaluate(double x) const {
        if (!isfinite(x)) {
            throw ValidationException("Invalid polynomial input.");
        }

        // Horner's method reduces multiplication operations.
        double result = 0;

        for (auto it = coefficients.rbegin();
             it != coefficients.rend(); ++it) {
            result = result * x + *it;
        }

        if (!isfinite(result)) {
            throw DomainException("Polynomial overflow.");
        }

        return result;
    }

    Polynomial derivative() const {
        if (coefficients.size() == 1) {
            return Polynomial({0});
        }

        vector<double> derived;

        for (size_t i = 1; i < coefficients.size(); ++i) {
            derived.push_back(
                coefficients[i] * static_cast<double>(i)
            );
        }

        return Polynomial(move(derived));
    }

    Polynomial add(const Polynomial& other) const {
        vector<double> result(
            max(coefficients.size(), other.coefficients.size()),
            0.0
        );

        for (size_t i = 0; i < coefficients.size(); ++i) {
            result[i] += coefficients[i];
        }

        for (size_t i = 0; i < other.coefficients.size(); ++i) {
            result[i] += other.coefficients[i];
        }

        return Polynomial(move(result));
    }

    Polynomial multiply(const Polynomial& other) const {
        vector<double> result(
            coefficients.size() + other.coefficients.size() - 1,
            0.0
        );

        for (size_t i = 0; i < coefficients.size(); ++i) {
            for (size_t j = 0; j < other.coefficients.size(); ++j) {
                result[i + j] += coefficients[i] * other.coefficients[j];
            }
        }

        return Polynomial(move(result));
    }

    const vector<double>& getCoefficients() const {
        return coefficients;
    }

    string describe() const {
        ostringstream output;

        for (size_t i = 0; i < coefficients.size(); ++i) {
            if (i > 0) output << " + ";

            output << coefficients[i];

            if (i == 1) output << "x";
            if (i > 1) output << "x^" << i;
        }

        return output.str();
    }
};

void demonstrateNumericalCalculus() {
    CalculusEngine engine;

    MathFunction quadratic(
        "x^2",
        [](double x) { return x * x; }
    );

    MathFunction absolute(
        "|x|",
        [](double x) { return abs(x); }
    );

    MathFunction removable(
        "(x^2-1)/(x-1)",
        [](double x) {
            if (abs(x - 1.0) < 1e-14) {
                throw DomainException("Division by zero.");
            }

            return (x * x - 1.0) / (x - 1.0);
        }
    );

    cout << "NUMERICAL CALCULUS\n";

    const auto limitResult = engine.limit(quadratic, 2);

    cout << "\nLimit of x^2 at x=2: "
         << limitResult.value << '\n';

    const auto continuity =
        engine.continuity(quadratic, 2);

    cout << "Continuity: "
         << statusName(continuity.status) << '\n';

    const auto derivative =
        engine.derivative(quadratic, 3);

    cout << "Derivative of x^2 at x=3: "
         << derivative.value << '\n';

    cout << "Estimated error: "
         << derivative.errorEstimate << '\n';

    cout << "\nRemovable discontinuity at x=1\n";

    const auto removableLimit =
        engine.limit(removable, 1);

    cout << "Two-sided limit: "
         << removableLimit.value << '\n';

    cout << "Continuity: "
         << statusName(engine.continuity(
             removable, 1
         ).status) << '\n';

    cout << "\nOne-sided derivatives of |x| at zero\n";

    cout << "Left: "
         << engine.leftDerivative(absolute, 0) << '\n';

    cout << "Right: "
         << engine.rightDerivative(absolute, 0) << '\n';
}

void demonstratePolynomialRules() {
    cout << "\nSYMBOLIC POLYNOMIAL RULES\n";

    Polynomial x({0, 1});
    Polynomial x2({0, 0, 1});
    Polynomial x3({0, 0, 0, 1});

    Polynomial sum = x2.add(x3);
    Polynomial product = x2.multiply(x3);

    vector<pair<string, Polynomial>> examples = {
        {"Power rule: x^3", x3},
        {"Sum rule: x^2+x^3", sum},
        {"Product rule: x^2*x^3", product}
    };

    for (const auto& example : examples) {
        Polynomial derived = example.second.derivative();

        cout << "\n" << example.first << '\n';
        cout << "Expression: "
             << example.second.describe() << '\n';

        cout << "Derivative: "
             << derived.describe() << '\n';

        cout << "Value of derivative at x=2: "
             << derived.evaluate(2) << '\n';
    }

    Polynomial constant({7});
    cout << "\nConstant derivative: "
         << constant.derivative().evaluate(10) << '\n';
}

void runTests() {
    Polynomial x3({0, 0, 0, 1});

    if (abs(x3.derivative().evaluate(2) - 12) > 1e-9) {
        throw CalculusException("Power rule test failed.");
    }

    Polynomial product =
        Polynomial({0, 0, 1}).multiply(x3);

    if (abs(product.derivative().evaluate(2) - 80) > 1e-9) {
        throw CalculusException("Product rule test failed.");
    }

    Polynomial sum =
        Polynomial({0, 0, 1}).add(x3);

    if (abs(sum.derivative().evaluate(2) - 16) > 1e-9) {
        throw CalculusException("Sum rule test failed.");
    }

    CalculusEngine engine;

    MathFunction quadratic(
        "x^2",
        [](double x) { return x * x; }
    );

    if (
        abs(engine.derivative(quadratic, 3).value - 6) > 1e-5
    ) {
        throw CalculusException("Numerical derivative test failed.");
    }

    if (
        engine.continuity(
            quadratic, 2
        ).status != ContinuityStatus::Continuous
    ) {
        throw CalculusException("Continuity test failed.");
    }

    cout << "\nAll C++17 validation tests passed.\n";
}

int main() {
    cout << fixed << setprecision(8);

    try {
        demonstrateNumericalCalculus();
        demonstratePolynomialRules();
        runTests();
    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
