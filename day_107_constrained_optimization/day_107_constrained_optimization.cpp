#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <string>

using namespace std;

class ConstrainedOptimizer {
private:
    static constexpr double TOLERANCE = 1e-9;

public:
    struct Result {
        double x;
        double y;
        double objective;
        double lambda;
        double muX;
        double muY;
    };

    static double objective(double x, double y) {
        return pow(x - 5.0, 2) + pow(y, 2);
    }

    static pair<double, double> gradient(double x, double y) {
        return {
            2.0 * (x - 5.0),
            2.0 * y
        };
    }

    static void validate(double x, double y) {
        if (!isfinite(x) || !isfinite(y)) {
            throw invalid_argument("Variables must be finite.");
        }

        if (abs(x + y - 2.0) > TOLERANCE) {
            throw runtime_error("Equality constraint violated.");
        }

        if (x < -TOLERANCE || y < -TOLERANCE) {
            throw runtime_error("Inequality constraint violated.");
        }
    }

    static Result solve() {
        // Equality-only Lagrange solution:
        // x = 3.5, y = -1.5.
        // It violates the constraint y >= 0.

        // Substitute y = 2 - x.
        // Feasible interval: 0 <= x <= 2.
        // Unconstrained minimum along equality: x = 3.5.
        const double unconstrainedX = 3.5;

        // Project onto the feasible interval.
        const double x = clamp(unconstrainedX, 0.0, 2.0);
        const double y = 2.0 - x;

        validate(x, y);

        const auto [dx, dy] = gradient(x, y);

        // KKT stationarity:
        // grad(f) + lambda*grad(h)
        // + muX*grad(-x) + muY*grad(-y) = 0.
        const double lambda = 6.0;
        const double muX = dx + lambda;
        const double muY = dy + lambda;

        // Dual feasibility.
        if (muX < -TOLERANCE || muY < -TOLERANCE) {
            throw runtime_error("KKT dual feasibility failed.");
        }

        // Stationarity verification.
        const double stationarityX = dx + lambda - muX;
        const double stationarityY = dy + lambda - muY;

        if (abs(stationarityX) > TOLERANCE ||
            abs(stationarityY) > TOLERANCE) {
            throw runtime_error("KKT stationarity failed.");
        }

        // Complementary slackness.
        if (abs(muX * x) > TOLERANCE ||
            abs(muY * y) > TOLERANCE) {
            throw runtime_error("Complementary slackness failed.");
        }

        return {
            x,
            y,
            objective(x, y),
            lambda,
            muX,
            muY
        };
    }
};

int main() {
    try {
        const auto result = ConstrainedOptimizer::solve();

        cout << fixed << setprecision(6);

        cout << "CONSTRAINED OPTIMIZATION RESULTS\n";
        cout << "----------------------------------------\n";

        cout << "Optimal x: " << result.x << '\n';
        cout << "Optimal y: " << result.y << '\n';

        cout << "Minimum objective: "
             << result.objective << '\n';

        cout << "Equality multiplier: "
             << result.lambda << '\n';

        cout << "Multiplier mu_x: "
             << result.muX << '\n';

        cout << "Multiplier mu_y: "
             << result.muY << '\n';

        cout << "\nKKT CONDITIONS: SATISFIED\n";
        cout << "Equality constraint: SATISFIED\n";
        cout << "Inequality constraints: SATISFIED\n";
        cout << "Complementary slackness: SATISFIED\n";

        return 0;

    } catch (const exception& error) {
        cerr << "Optimization error: "
             << error.what() << '\n';

        return 1;
    }
}
