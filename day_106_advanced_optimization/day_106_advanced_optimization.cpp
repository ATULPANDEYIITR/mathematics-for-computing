#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

using Vector = std::vector<double>;
using Matrix = std::vector<Vector>;

struct OptimizationResult {
    Vector point;
    double value;
    int iterations;
    bool converged;
    double gradientNorm;
    std::string message;
};

class OptimizationError : public std::runtime_error {
public:
    using std::runtime_error::runtime_error;
};

double objective(const Vector& x) {
    if (x.size() != 2) {
        throw std::invalid_argument("Expected two variables.");
    }

    return std::pow(x[0] - 3.0, 2)
         + 2.0 * std::pow(x[1] + 2.0, 2)
         + x[0] * x[1];
}

Vector gradient(const Vector& x) {
    return {
        2.0 * (x[0] - 3.0) + x[1],
        4.0 * (x[1] + 2.0) + x[0]
    };
}

Matrix hessian() {
    return {
        {2.0, 1.0},
        {1.0, 4.0}
    };
}

double dot(const Vector& a, const Vector& b) {
    if (a.size() != b.size()) {
        throw std::invalid_argument("Vector dimensions differ.");
    }

    double result = 0.0;

    for (std::size_t i = 0; i < a.size(); ++i) {
        result += a[i] * b[i];
    }

    return result;
}

double vectorNorm(const Vector& v) {
    return std::sqrt(dot(v, v));
}

Vector solvePositiveDefinite(
    const Matrix& A,
    const Vector& b
) {
    const std::size_t n = b.size();
    Matrix L(n, Vector(n, 0.0));

    // Cholesky decomposition.
    for (std::size_t i = 0; i < n; ++i) {
        for (std::size_t j = 0; j <= i; ++j) {
            double value = A[i][j];

            for (std::size_t k = 0; k < j; ++k) {
                value -= L[i][k] * L[j][k];
            }

            if (i == j) {
                if (value <= 1e-14 || !std::isfinite(value)) {
                    throw OptimizationError(
                        "Matrix is not positive definite."
                    );
                }

                L[i][j] = std::sqrt(value);
            } else {
                L[i][j] = value / L[j][j];
            }
        }
    }

    Vector y(n, 0.0);

    // Forward substitution.
    for (std::size_t i = 0; i < n; ++i) {
        double value = b[i];

        for (std::size_t j = 0; j < i; ++j) {
            value -= L[i][j] * y[j];
        }

        y[i] = value / L[i][i];
    }

    Vector result(n, 0.0);

    // Backward substitution.
    for (int i = static_cast<int>(n) - 1; i >= 0; --i) {
        double value = y[i];

        for (std::size_t j = i + 1; j < n; ++j) {
            value -= L[j][i] * result[j];
        }

        result[i] = value / L[i][i];
    }

    return result;
}

OptimizationResult newtonMethod(
    const Vector& initial,
    double tolerance = 1e-9,
    int maxIterations = 100,
    double armijo = 1e-4,
    double backtracking = 0.5
) {
    if (initial.empty()) {
        throw std::invalid_argument("Initial point cannot be empty.");
    }

    for (double value : initial) {
        if (!std::isfinite(value)) {
            throw std::invalid_argument("Initial values must be finite.");
        }
    }

    if (tolerance <= 0 || maxIterations <= 0 ||
        armijo <= 0 || armijo >= 0.5 ||
        backtracking <= 0 || backtracking >= 1) {
        throw std::invalid_argument("Invalid optimization parameters.");
    }

    Vector x = initial;
    const std::size_t n = x.size();

    for (int iteration = 0; iteration <= maxIterations; ++iteration) {
        const double value = objective(x);
        const Vector g = gradient(x);
        const Matrix H = hessian();

        const double gNorm = vectorNorm(g);

        if (!std::isfinite(value) || !std::isfinite(gNorm)) {
            throw OptimizationError("Non-finite numerical result.");
        }

        if (g.size() != n || H.size() != n) {
            throw OptimizationError("Invalid matrix dimensions.");
        }

        if (gNorm <= tolerance) {
            return {
                x, value, iteration, true, gNorm,
                "Gradient tolerance satisfied."
            };
        }

        if (iteration == maxIterations) {
            break;
        }

        Matrix regularized;
        Vector direction;
        bool solved = false;

        for (double lambda :
             {0.0, 1e-8, 1e-6, 1e-4, 1e-2, 1.0}) {

            regularized = H;

            for (std::size_t i = 0; i < n; ++i) {
                if (H[i].size() != n) {
                    throw OptimizationError("Hessian is not square.");
                }

                for (std::size_t j = i + 1; j < n; ++j) {
                    if (std::abs(H[i][j] - H[j][i]) > 1e-9) {
                        throw OptimizationError("Hessian is not symmetric.");
                    }
                }

                regularized[i][i] += lambda;
            }

            try {
                Vector negativeGradient = g;

                for (double& v : negativeGradient) {
                    v = -v;
                }

                direction = solvePositiveDefinite(
                    regularized,
                    negativeGradient
                );

                solved = true;
                break;
            } catch (const OptimizationError&) {
                continue;
            }
        }

        if (!solved) {
            throw OptimizationError("Unable to solve Newton system.");
        }

        const double slope = dot(g, direction);

        if (slope >= 0) {
            throw OptimizationError("Direction is not a descent direction.");
        }

        double step = 1.0;
        bool accepted = false;

        while (step >= 1e-12) {
            Vector candidate(n);

            for (std::size_t i = 0; i < n; ++i) {
                candidate[i] = x[i] + step * direction[i];
            }

            const double candidateValue = objective(candidate);

            if (
                std::isfinite(candidateValue) &&
                candidateValue <= value + armijo * step * slope
            ) {
                x = candidate;
                accepted = true;
                break;
            }

            step *= backtracking;
        }

        if (!accepted) {
            return {
                x, value, iteration, false, gNorm,
                "Line search failed."
            };
        }
    }

    const double finalNorm = vectorNorm(gradient(x));

    return {
        x, objective(x), maxIterations, false, finalNorm,
        "Maximum iterations reached."
    };
}

int main() {
    try {
        const OptimizationResult result = newtonMethod({0.0, 0.0});

        std::cout << std::fixed << std::setprecision(12);

        std::cout << "NEWTON'S METHOD OPTIMIZATION\n";
        std::cout << "----------------------------\n";

        std::cout << "Optimal point: ("
                  << result.point[0] << ", "
                  << result.point[1] << ")\n";

        std::cout << "Minimum value: " << result.value << '\n';
        std::cout << "Iterations: " << result.iterations << '\n';
        std::cout << "Gradient norm: " << result.gradientNorm << '\n';
        std::cout << "Converged: "
                  << (result.converged ? "Yes" : "No") << '\n';
        std::cout << "Status: " << result.message << '\n';

        if (result.converged) {
            if (
                std::abs(result.point[0] - 8.0 / 7.0) > 1e-7 ||
                std::abs(result.point[1] + 9.0 / 7.0) > 1e-7
            ) {
                throw OptimizationError("Verification failed.");
            }
        }

        return result.converged ? 0 : 1;

    } catch (const std::exception& error) {
        std::cerr << "Error: " << error.what() << '\n';
        return 1;
    }
}
