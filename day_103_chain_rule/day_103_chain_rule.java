import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/**
 * Multivariable Chain Rule and Computational Graphs.
 * Java 17 reverse-mode automatic differentiation.
 *
 * f(x, y) = sin(x*y) + exp(x + y^2)
 */
public class Main {

    enum Operation {
        VARIABLE, CONSTANT, ADD, SUBTRACT, MULTIPLY,
        DIVIDE, SIN, COS, EXP, LOG, POWER
    }

    static final class Node {
        final Operation operation;
        final List<Node> parents;
        final double data;
        final String name;

        double value;
        double grad;

        Node(Operation operation, List<Node> parents,
             double data, String name) {

            this.operation = operation;
            this.parents = List.copyOf(parents);
            this.data = data;
            this.name = name;
            this.value = data;
            this.grad = 0.0;
        }
    }

    static final class ComputationalGraph {
        private final List<Node> nodes = new ArrayList<>();

        private static void validateNumber(double value) {
            if (!Double.isFinite(value)) {
                throw new ArithmeticException(
                    "Non-finite numeric value."
                );
            }
        }

        private void validateOperands(Node... operands) {
            for (Node operand : operands) {
                if (operand == null || !nodes.contains(operand)) {
                    throw new IllegalArgumentException(
                        "Operand does not belong to this graph."
                    );
                }
            }
        }

        private Node create(Operation operation,
                            List<Node> parents,
                            double data,
                            String name) {

            validateNumber(data);

            for (Node parent : parents) {
                validateOperands(parent);
            }

            Node node = new Node(operation, parents, data, name);
            nodes.add(node);
            return node;
        }

        Node variable(double value, String name) {
            return create(
                Operation.VARIABLE,
                Collections.emptyList(),
                value,
                name
            );
        }

        Node constant(double value) {
            return create(
                Operation.CONSTANT,
                Collections.emptyList(),
                value,
                ""
            );
        }

        Node add(Node a, Node b) {
            validateOperands(a, b);
            return create(Operation.ADD, List.of(a, b), 0, "");
        }

        Node subtract(Node a, Node b) {
            validateOperands(a, b);
            return create(Operation.SUBTRACT, List.of(a, b), 0, "");
        }

        Node multiply(Node a, Node b) {
            validateOperands(a, b);
            return create(Operation.MULTIPLY, List.of(a, b), 0, "");
        }

        Node divide(Node a, Node b) {
            validateOperands(a, b);
            return create(Operation.DIVIDE, List.of(a, b), 0, "");
        }

        Node sine(Node a) {
            validateOperands(a);
            return create(Operation.SIN, List.of(a), 0, "");
        }

        Node cosine(Node a) {
            validateOperands(a);
            return create(Operation.COS, List.of(a), 0, "");
        }

        Node exponential(Node a) {
            validateOperands(a);
            return create(Operation.EXP, List.of(a), 0, "");
        }

        Node logarithm(Node a) {
            validateOperands(a);
            return create(Operation.LOG, List.of(a), 0, "");
        }

        Node power(Node a, double exponent) {
            validateOperands(a);
            return create(
                Operation.POWER,
                List.of(a),
                exponent,
                ""
            );
        }

        void forward() {
            for (Node node : nodes) {
                double a = node.parents.isEmpty() ? 0 :
                           node.parents.get(0).value;

                double b = node.parents.size() < 2 ? 0 :
                           node.parents.get(1).value;

                switch (node.operation) {
                    case VARIABLE, CONSTANT:
                        node.value = node.data;
                        break;

                    case ADD:
                        node.value = a + b;
                        break;

                    case SUBTRACT:
                        node.value = a - b;
                        break;

                    case MULTIPLY:
                        node.value = a * b;
                        break;

                    case DIVIDE:
                        if (b == 0) {
                            throw new ArithmeticException(
                                "Division by zero."
                            );
                        }
                        node.value = a / b;
                        break;

                    case SIN:
                        node.value = Math.sin(a);
                        break;

                    case COS:
                        node.value = Math.cos(a);
                        break;

                    case EXP:
                        node.value = Math.exp(a);
                        break;

                    case LOG:
                        if (a <= 0) {
                            throw new ArithmeticException(
                                "Logarithm requires positive input."
                            );
                        }
                        node.value = Math.log(a);
                        break;

                    case POWER:
                        node.value = Math.pow(a, node.data);
                        break;
                }

                validateNumber(node.value);
            }
        }

        void backward(Node output) {
            validateOperands(output);

            for (Node node : nodes) {
                node.grad = 0;
            }

            output.grad = 1.0;

            for (int i = nodes.size() - 1; i >= 0; i--) {
                Node node = nodes.get(i);

                if (node.parents.isEmpty()) {
                    continue;
                }

                Node a = node.parents.get(0);
                Node b = node.parents.size() > 1 ?
                         node.parents.get(1) : null;

                double g = node.grad;

                switch (node.operation) {
                    case VARIABLE, CONSTANT:
                        break;

                    case ADD:
                        a.grad += g;
                        b.grad += g;
                        break;

                    case SUBTRACT:
                        a.grad += g;
                        b.grad -= g;
                        break;

                    case MULTIPLY:
                        a.grad += g * b.value;
                        b.grad += g * a.value;
                        break;

                    case DIVIDE:
                        a.grad += g / b.value;
                        b.grad -= g * a.value /
                                  (b.value * b.value);
                        break;

                    case SIN:
                        a.grad += g * Math.cos(a.value);
                        break;

                    case COS:
                        a.grad -= g * Math.sin(a.value);
                        break;

                    case EXP:
                        a.grad += g * node.value;
                        break;

                    case LOG:
                        a.grad += g / a.value;
                        break;

                    case POWER:
                        if (node.data != 0) {
                            a.grad += g * node.data *
                                Math.pow(a.value, node.data - 1);
                        }
                        break;
                }

                validateNumber(a.grad);

                if (b != null) {
                    validateNumber(b.grad);
                }
            }
        }
    }

    static double function(double x, double y) {
        return Math.sin(x * y) + Math.exp(x + y * y);
    }

    static double[] finiteDifference(double x, double y) {
        double h = 1e-6;

        double dx = (
            function(x + h, y) - function(x - h, y)
        ) / (2 * h);

        double dy = (
            function(x, y + h) - function(x, y - h)
        ) / (2 * h);

        return new double[]{dx, dy};
    }

    public static void main(String[] args) {
        try {
            double xValue = 1.2;
            double yValue = 0.7;

            ComputationalGraph graph = new ComputationalGraph();

            Node x = graph.variable(xValue, "x");
            Node y = graph.variable(yValue, "y");

            Node xy = graph.multiply(x, y);
            Node firstTerm = graph.sine(xy);

            Node ySquared = graph.power(y, 2);
            Node exponentArgument = graph.add(x, ySquared);
            Node secondTerm = graph.exponential(exponentArgument);

            Node output = graph.add(firstTerm, secondTerm);

            graph.forward();
            graph.backward(output);

            double[] numerical = finiteDifference(xValue, yValue);

            System.out.println("MULTIVARIABLE CHAIN RULE");
            System.out.println("---------------------------------------------");
            System.out.println("f(x,y) = sin(x*y) + exp(x+y^2)");
            System.out.printf("x = %.4f, y = %.4f%n", xValue, yValue);
            System.out.printf("f(x,y) = %.10f%n", output.value);
            System.out.printf("df/dx = %.10f%n", x.grad);
            System.out.printf("df/dy = %.10f%n", y.grad);

            System.out.println("\nFinite Difference Verification");
            System.out.printf("Numerical df/dx = %.10f%n", numerical[0]);
            System.out.printf("Numerical df/dy = %.10f%n", numerical[1]);

            double tolerance = 1e-6;

            if (Math.abs(x.grad - numerical[0]) > tolerance ||
                Math.abs(y.grad - numerical[1]) > tolerance) {
                throw new ArithmeticException(
                    "Gradient verification failed."
                );
            }

            System.out.println("\nGradient verification: PASSED");

        } catch (RuntimeException exception) {
            System.err.println("Error: " + exception.getMessage());
            System.exit(1);
        }
    }
}
