#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

/*
 * Optimization Foundations
 *
 * Objective:
 *   f(x) = x^4 - 4x^2 + x
 *
 * Constraints:
 *   x >= -2
 *   x <= 1.8
 *
 * Identifies stationary points, local extrema,
 * global minimum and global maximum.
 */

class OptimizationProblem {
private:
    double lower;
    double upper;
    int steps;
    double tolerance;

public:
    struct Candidate {
        double x;
        double value;
        std::string classification;
    };

    OptimizationProblem(
        double lowerBound = -2.0,
        double upperBound = 1.8,
        int searchSteps = 2000,
        double precision = 1e-10
    ) :
        lower(lowerBound),
        upper(upperBound),
        steps(searchSteps),
        tolerance(precision) {

        if (!std::isfinite(lower) ||
            !std::isfinite(upper) ||
            lower >= upper) {
            throw std::invalid_argument("Invalid optimization bounds.");
        }

        if (steps < 100) {
            throw std::invalid_argument(
                "At least 100 search steps are required."
            );
        }

        if (!std::isfinite(tolerance) || tolerance <= 0.0) {
            throw std::invalid_argument(
                "Tolerance must be positive and finite."
            );
        }
    }

    static double objective(double x) {
        return std::pow(x, 4) - 4.0 * x * x + x;
    }

    static double derivative(double x) {
        return 4.0 * x * x * x - 8.0 * x + 1.0;
    }

    static double secondDerivative(double x) {
        return 12.0 * x * x - 8.0;
    }

    bool isFeasible(double x) const {
        return std::isfinite(x) &&
               x >= lower - tolerance &&
               x <= upper + tolerance;
    }

    double bisect(double left, double right) const {
        double fLeft = derivative(left);
        const double fRight = derivative(right);

        if (std::abs(fLeft) <= tolerance) {
            return left;
        }

        if (std::abs(fRight) <= tolerance) {
            return right;
        }

        if (fLeft * fRight > 0.0) {
            throw std::runtime_error(
                "Bisection interval has no sign change."
            );
        }

        for (int iteration = 0; iteration < 100; ++iteration) {
            const double middle = (left + right) / 2.0;
            const double fMiddle = derivative(middle);

            if (std::abs(fMiddle) <= tolerance ||
                std::abs(right - left) <= tolerance) {
                return middle;
            }

            if (fLeft * fMiddle < 0.0) {
                right = middle;
            } else {
                left = middle;
                fLeft = fMiddle;
            }
        }

        return (left + right) / 2.0;
    }

    std::vector<double> findStationaryPoints() const {
        std::vector<double> roots;

        const double width =
            (upper - lower) / static_cast<double>(steps);

        double left = lower;
        double fLeft = derivative(left);

        for (int i = 1; i <= steps; ++i) {
            const double right = lower + i * width;
            const double fRight = derivative(right);

            if (std::abs(fLeft) <= tolerance) {
                roots.push_back(left);
            }

            if (fLeft * fRight < 0.0) {
                roots.push_back(bisect(left, right));
            }

            left = right;
            fLeft = fRight;
        }

        if (std::abs(fLeft) <= tolerance) {
            roots.push_back(upper);
        }

        std::sort(roots.begin(), roots.end());

        std::vector<double> uniqueRoots;

        for (double root : roots) {
            if (isFeasible(root) &&
                (uniqueRoots.empty() ||
                 std::abs(root - uniqueRoots.back()) > 1e-7)) {
                uniqueRoots.push_back(root);
            }
        }

        return uniqueRoots;
    }

    std::string classify(double x) const {
        const double second = secondDerivative(x);

        if (second > tolerance) {
            return "Local Minimum";
        }

        if (second < -tolerance) {
            return "Local Maximum";
        }

        return "Inconclusive: Higher-order analysis required";
    }

    void optimize() const {
        std::vector<Candidate> candidates;

        candidates.push_back({
            lower,
            objective(lower),
            "Feasible Boundary"
        });

        candidates.push_back({
            upper,
            objective(upper),
            "Feasible Boundary"
        });

        for (double root : findStationaryPoints()) {
            candidates.push_back({
                root,
                objective(root),
                classify(root)
            });
        }

        if (candidates.empty()) {
            throw std::runtime_error("No feasible candidates found.");
        }

        const auto minimum = std::min_element(
            candidates.begin(),
            candidates.end(),
            [](const Candidate& a, const Candidate& b) {
                return a.value < b.value;
            }
        );

        const auto maximum = std::max_element(
            candidates.begin(),
            candidates.end(),
            [](const Candidate& a, const Candidate& b) {
                return a.value < b.value;
            }
        );

        std::cout << std::string(65, '=') << '\n';
        std::cout << "OPTIMIZATION FOUNDATIONS\n";
        std::cout << std::string(65, '=') << '\n';

        std::cout << "\nObjective Function:\n";
        std::cout << "f(x) = x^4 - 4x^2 + x\n";

        std::cout << "\nConstraints:\n";
        std::cout << "x >= " << lower << '\n';
        std::cout << "x <= " << upper << '\n';

        std::cout << "\nCandidate Solutions:\n";

        std::sort(
            candidates.begin(),
            candidates.end(),
            [](const Candidate& a, const Candidate& b) {
                return a.x < b.x;
            }
        );

        std::cout << std::fixed << std::setprecision(8);

        std::cout << std::setw(15) << "x"
                  << std::setw(20) << "f(x)"
                  << std::setw(30) << "Classification"
                  << '\n';

        for (const auto& candidate : candidates) {
            std::cout << std::setw(15) << candidate.x
                      << std::setw(20) << candidate.value
                      << std::setw(30) << candidate.classification
                      << '\n';
        }

        std::cout << "\nGLOBAL MINIMUM\n";
        std::cout << "x = " << std::setprecision(10)
                  << minimum->x << '\n';
        std::cout << "f(x) = " << minimum->value << '\n';

        std::cout << "\nGLOBAL MAXIMUM\n";
        std::cout << "x = " << maximum->x << '\n';
        std::cout << "f(x) = " << maximum->value << '\n';

        std::cout << "\nFeasibility Verification:\n";
        std::cout << "Minimum: "
                  << (isFeasible(minimum->x) ? "true" : "false")
                  << '\n';

        std::cout << "Maximum: "
                  << (isFeasible(maximum->x) ? "true" : "false")
                  << '\n';

        std::cout << "\nOptimization completed successfully.\n";
    }
};

int main() {
    try {
        const OptimizationProblem problem;
        problem.optimize();
        return 0;

    } catch (const std::exception& error) {
        std::cerr << "Optimization error: "
                  << error.what() << '\n';

        return 1;
    }
}
