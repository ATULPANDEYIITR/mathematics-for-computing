#include <algorithm>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <vector>

/*
 * Gradient-Based Optimization
 * C++17 implementation of gradient descent.
 *
 * Objective:
 * f(x,y) = (x-3)^2 + 2(y+2)^2
 *
 * Global minimum: (3,-2)
 */

struct Config {
    double learningRate = 0.1;
    double tolerance = 1e-8;
    int maxIterations = 10000;
    double gradientClip = 100.0;
    int patience = 5;
};

struct Iteration {
    int iteration;
    double x;
    double y;
    double objective;
    double gradientNorm;
};

struct Result {
    double x;
    double y;
    double functionValue;
    int iterations;
    bool converged;
    std::string reason;
    std::vector<Iteration> history;
};

class GradientDescent {
private:
    Config config;

    static double objective(double x, double y) {
        return std::pow(x - 3.0, 2)
             + 2.0 * std::pow(y + 2.0, 2);
    }

    static std::pair<double, double> gradient(double x, double y) {
        return {
            2.0 * (x - 3.0),
            4.0 * (y + 2.0)
        };
    }

    void validate() const {
        if (!std::isfinite(config.learningRate) ||
            config.learningRate <= 0.0) {
            throw std::invalid_argument(
                "Learning rate must be positive and finite."
            );
        }

        if (!std::isfinite(config.tolerance) ||
            config.tolerance <= 0.0) {
            throw std::invalid_argument(
                "Tolerance must be positive and finite."
            );
        }

        if (config.maxIterations <= 0) {
            throw std::invalid_argument(
                "Maximum iterations must be positive."
            );
        }

        if (!std::isfinite(config.gradientClip) ||
            config.gradientClip <= 0.0) {
            throw std::invalid_argument(
                "Gradient clipping threshold must be positive."
            );
        }

        if (config.patience <= 0) {
            throw std::invalid_argument(
                "Patience must be positive."
            );
        }
    }

public:
    explicit GradientDescent(const Config& configuration)
        : config(configuration) {
        validate();
    }

    Result optimize(double initialX, double initialY) const {
        if (!std::isfinite(initialX) || !std::isfinite(initialY)) {
            throw std::invalid_argument(
                "Initial coordinates must be finite."
            );
        }

        double x = initialX;
        double y = initialY;

        double previousValue = objective(x, y);
        int stableIterations = 0;

        bool converged = false;
        std::string reason = "Maximum iterations reached";

        std::vector<Iteration> history;

        for (int iteration = 0;
             iteration <= config.maxIterations;
             ++iteration) {

            double value = objective(x, y);
            auto [gx, gy] = gradient(x, y);

            double gradientNorm = std::hypot(gx, gy);

            history.push_back({
                iteration,
                x,
                y,
                value,
                gradientNorm
            });

            if (!std::isfinite(value) ||
                !std::isfinite(gradientNorm)) {
                reason = "Numerical instability detected";
                break;
            }

            if (gradientNorm <= config.tolerance) {
                converged = true;
                reason = "Gradient norm reached tolerance";
                break;
            }

            if (iteration == config.maxIterations) {
                break;
            }

            // Gradient clipping.
            if (gradientNorm > config.gradientClip) {
                double scale = config.gradientClip / gradientNorm;
                gx *= scale;
                gy *= scale;
            }

            double nextX = x - config.learningRate * gx;
            double nextY = y - config.learningRate * gy;

            if (!std::isfinite(nextX) || !std::isfinite(nextY)) {
                reason = "Numerical overflow detected";
                break;
            }

            double nextValue = objective(nextX, nextY);

            if (!std::isfinite(nextValue)) {
                reason = "Non-finite objective detected";
                break;
            }

            if (std::abs(previousValue - nextValue)
                <= config.tolerance) {
                ++stableIterations;
            } else {
                stableIterations = 0;
            }

            x = nextX;
            y = nextY;

            if (stableIterations >= config.patience) {
                converged = true;
                reason = "Objective improvement stabilized";
                break;
            }

            previousValue = nextValue;
        }

        return {
            x,
            y,
            objective(x, y),
            static_cast<int>(history.size()) - 1,
            converged,
            reason,
            std::move(history)
        };
    }
};

int main() {
    try {
        const std::vector<double> learningRates = {
            0.01, 0.05, 0.1, 0.2, 0.3
        };

        std::ofstream output(
            "optimization_results.csv",
            std::ios::out | std::ios::trunc
        );

        if (!output.is_open()) {
            throw std::runtime_error(
                "Unable to create output CSV file."
            );
        }

        output << "learning_rate,x,y,objective,iterations,converged,reason\n";

        std::cout << std::fixed << std::setprecision(10);

        std::cout << "GRADIENT-BASED OPTIMIZATION\n";
        std::cout << "Objective: f(x,y) = (x-3)^2 + 2(y+2)^2\n";
        std::cout << "Expected minimum: (3,-2)\n";
        std::cout << std::string(65, '=') << '\n';

        for (double rate : learningRates) {
            Config config;
            config.learningRate = rate;

            GradientDescent optimizer(config);
            Result result = optimizer.optimize(10.0, 8.0);

            std::cout << "Learning rate: " << rate << '\n';
            std::cout << "Minimum: ("
                      << result.x << ", "
                      << result.y << ")\n";

            std::cout << "Objective: "
                      << result.functionValue << '\n';

            std::cout << "Iterations: "
                      << result.iterations << '\n';

            std::cout << "Converged: "
                      << std::boolalpha << result.converged << '\n';

            std::cout << "Reason: " << result.reason << '\n';
            std::cout << std::string(65, '-') << '\n';

            // Escape CSV text fields.
            std::string escapedReason = result.reason;
            std::replace(
                escapedReason.begin(),
                escapedReason.end(),
                '"',
                '\''
            );

            output << rate << ','
                   << result.x << ','
                   << result.y << ','
                   << result.functionValue << ','
                   << result.iterations << ','
                   << (result.converged ? "true" : "false")
                   << ",\"" << escapedReason << "\"\n";
        }

        output.close();

        if (!output) {
            throw std::runtime_error(
                "Failed while writing output CSV file."
            );
        }

        std::cout << "Results saved to optimization_results.csv\n";

    } catch (const std::exception& error) {
        std::cerr << "Optimization failed: "
                  << error.what() << '\n';
        return 1;
    }

    return 0;
}
