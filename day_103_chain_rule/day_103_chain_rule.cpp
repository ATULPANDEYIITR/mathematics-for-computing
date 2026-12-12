#include <cmath>
#include <iomanip>
#include <iostream>
#include <memory>
#include <stdexcept>
#include <string>
#include <unordered_set>
#include <vector>

using namespace std;

/*
 * Multivariable Chain Rule and Computational Graphs.
 * C++17 reverse-mode automatic differentiation.
 *
 * f(x, y) = sin(x*y) + exp(x + y^2)
 */

enum class Operation {
    Variable, Constant, Add, Subtract, Multiply, Divide,
    Sin, Cos, Exp, Log, Power
};

struct Node {
    Operation op;
    vector<Node*> parents;
    double data;
    double value;
    double grad;
    string name;

    Node(Operation operation, vector<Node*> inputs,
         double initial, string label)
        : op(operation), parents(move(inputs)),
          data(initial), value(initial), grad(0.0),
          name(move(label)) {}
};

class ComputationalGraph {
private:
    vector<unique_ptr<Node>> nodes;

    static void validateNumber(double value) {
        if (!isfinite(value)) {
            throw runtime_error("Non-finite numeric value.");
        }
    }

    void validateOperands(const vector<Node*>& operands) const {
        for (Node* operand : operands) {
            bool found = false;

            for (const auto& node : nodes) {
                if (node.get() == operand) {
                    found = true;
                    break;
                }
            }

            if (!found) {
                throw invalid_argument(
                    "Operand does not belong to this graph."
                );
            }
        }
    }

    Node* create(Operation op, vector<Node*> parents = {},
                 double data = 0.0, string name = "") {
        validateOperands(parents);
        validateNumber(data);

        nodes.push_back(make_unique<Node>(
            op, move(parents), data, move(name)
        ));

        return nodes.back().get();
    }

public:
    Node* variable(double value, const string& name) {
        return create(Operation::Variable, {}, value, name);
    }

    Node* constant(double value) {
        return create(Operation::Constant, {}, value);
    }

    Node* add(Node* a, Node* b) {
        return create(Operation::Add, {a, b});
    }

    Node* subtract(Node* a, Node* b) {
        return create(Operation::Subtract, {a, b});
    }

    Node* multiply(Node* a, Node* b) {
        return create(Operation::Multiply, {a, b});
    }

    Node* divide(Node* a, Node* b) {
        return create(Operation::Divide, {a, b});
    }

    Node* sine(Node* a) {
        return create(Operation::Sin, {a});
    }

    Node* cosine(Node* a) {
        return create(Operation::Cos, {a});
    }

    Node* exponential(Node* a) {
        return create(Operation::Exp, {a});
    }

    Node* logarithm(Node* a) {
        return create(Operation::Log, {a});
    }

    Node* power(Node* a, double exponent) {
        return create(Operation::Power, {a}, exponent);
    }

    void forward() {
        for (auto& pointer : nodes) {
            Node& n = *pointer;

            double a = n.parents.empty() ? 0.0 :
                       n.parents[0]->value;

            double b = n.parents.size() < 2 ? 0.0 :
                       n.parents[1]->value;

            switch (n.op) {
                case Operation::Variable:
                case Operation::Constant:
                    n.value = n.data;
                    break;

                case Operation::Add:
                    n.value = a + b;
                    break;

                case Operation::Subtract:
                    n.value = a - b;
                    break;

                case Operation::Multiply:
                    n.value = a * b;
                    break;

                case Operation::Divide:
                    if (b == 0.0)
                        throw domain_error("Division by zero.");
                    n.value = a / b;
                    break;

                case Operation::Sin:
                    n.value = sin(a);
                    break;

                case Operation::Cos:
                    n.value = cos(a);
                    break;

                case Operation::Exp:
                    n.value = exp(a);
                    break;

                case Operation::Log:
                    if (a <= 0.0)
                        throw domain_error(
                            "Logarithm requires positive input."
                        );
                    n.value = log(a);
                    break;

                case Operation::Power:
                    n.value = pow(a, n.data);
                    break;
            }

            validateNumber(n.value);
        }
    }

    void backward(Node* output) {
        validateOperands({output});

        for (auto& pointer : nodes) {
            pointer->grad = 0.0;
        }

        output->grad = 1.0;

        for (auto it = nodes.rbegin(); it != nodes.rend(); ++it) {
            Node& n = **it;

            if (n.parents.empty()) continue;

            Node* a = n.parents[0];
            Node* b = n.parents.size() > 1 ?
                      n.parents[1] : nullptr;

            double g = n.grad;

            switch (n.op) {
                case Operation::Variable:
                case Operation::Constant:
                    break;

                case Operation::Add:
                    a->grad += g;
                    b->grad += g;
                    break;

                case Operation::Subtract:
                    a->grad += g;
                    b->grad -= g;
                    break;

                case Operation::Multiply:
                    a->grad += g * b->value;
                    b->grad += g * a->value;
                    break;

                case Operation::Divide:
                    a->grad += g / b->value;
                    b->grad -= g * a->value /
                               (b->value * b->value);
                    break;

                case Operation::Sin:
                    a->grad += g * cos(a->value);
                    break;

                case Operation::Cos:
                    a->grad -= g * sin(a->value);
                    break;

                case Operation::Exp:
                    a->grad += g * n.value;
                    break;

                case Operation::Log:
                    a->grad += g / a->value;
                    break;

                case Operation::Power:
                    if (n.data != 0.0) {
                        a->grad += g * n.data *
                                   pow(a->value, n.data - 1.0);
                    }
                    break;
            }

            validateNumber(a->grad);

            if (b != nullptr) {
                validateNumber(b->grad);
            }
        }
    }
};

double function(double x, double y) {
    return sin(x * y) + exp(x + y * y);
}

pair<double, double> finiteDifference(
    double x, double y, double h = 1e-6
) {
    double dx = (function(x + h, y) -
                 function(x - h, y)) / (2.0 * h);

    double dy = (function(x, y + h) -
                 function(x, y - h)) / (2.0 * h);

    return {dx, dy};
}

int main() {
    try {
        const double xValue = 1.2;
        const double yValue = 0.7;

        ComputationalGraph graph;

        Node* x = graph.variable(xValue, "x");
        Node* y = graph.variable(yValue, "y");

        Node* xy = graph.multiply(x, y);
        Node* firstTerm = graph.sine(xy);

        Node* ySquared = graph.power(y, 2.0);
        Node* exponentArgument = graph.add(x, ySquared);
        Node* secondTerm = graph.exponential(exponentArgument);

        Node* output = graph.add(firstTerm, secondTerm);

        graph.forward();
        graph.backward(output);

        auto numerical = finiteDifference(xValue, yValue);

        cout << fixed << setprecision(10);

        cout << "MULTIVARIABLE CHAIN RULE\n";
        cout << "---------------------------------------------\n";
        cout << "f(x,y) = sin(x*y) + exp(x+y^2)\n";
        cout << "x = " << xValue << ", y = " << yValue << '\n';
        cout << "f(x,y) = " << output->value << '\n';
        cout << "df/dx = " << x->grad << '\n';
        cout << "df/dy = " << y->grad << '\n';

        cout << "\nFinite Difference Verification\n";
        cout << "Numerical df/dx = " << numerical.first << '\n';
        cout << "Numerical df/dy = " << numerical.second << '\n';

        const double tolerance = 1e-6;

        if (abs(x->grad - numerical.first) > tolerance ||
            abs(y->grad - numerical.second) > tolerance) {
            throw runtime_error("Gradient verification failed.");
        }

        cout << "\nGradient verification: PASSED\n";

        return 0;

    } catch (const exception& error) {
        cerr << "Error: " << error.what() << '\n';
        return 1;
    }
}
