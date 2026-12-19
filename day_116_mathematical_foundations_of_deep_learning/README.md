# Day 116: Mathematical Foundations of Deep Learning

## 1. Project overview

Tensor shapes, affine layers, sigmoid activation, computational graphs, chain rule, gradients and backpropagation.

This project implements the mathematical idea independently in Python 3, JavaScript, C++17, Java 17 and PostgreSQL. Each implementation is self-contained and uses deterministic sample values so that results can be reproduced and compared.

## 2. Mathematical background

Deep learning composes differentiable functions into layers. The chain rule computes how a loss changes with intermediate activations and weights. Backpropagation efficiently reuses these derivatives from the output layer toward the input.

δˡ=((Wˡ⁺¹)ᵀδˡ⁺¹)⊙σ′(zˡ); ∂L/∂Wˡ=δˡ(aˡ⁻¹)ᵀ.

### Core equation

```text
A two-input, two-hidden-unit, one-output network performs a forward pass. The squared-error derivative is propagated backward through the output sigmoid and hidden sigmoid units. Weight gradients are formed from the layer deltas and preceding activations.
```

### Computational procedure

The forward pass computes hidden pre-activations, sigmoid activations and the output. The backward pass applies the chain rule to derive output and hidden deltas, then updates parameters.

## 3. Learning objectives and subtopics

1. **Tensor shapes**: understand the definition, assumptions and role in the calculation.
2. **Affine layers**: understand the definition, assumptions and role in the calculation.
3. **Sigmoid activation**: understand the definition, assumptions and role in the calculation.
4. **Computational graphs**: understand the definition, assumptions and role in the calculation.
5. **Chain rule**: understand the definition, assumptions and role in the calculation.
6. **Gradients and backpropagation.**: understand the definition, assumptions and role in the calculation.

## 4. Expected interpretation

The program reports the hidden activations, output, squared error and explicit gradients. One gradient update changes the output and hidden weights.

The result is meaningful only when the mathematical assumptions are respected. The numerical examples use double precision and may exhibit small rounding differences across languages.

## 5. Repository files

| File | Description |
|---|---|
| `day_116_mathematical_foundations_of_deep_learning.py` | Python 3 implementation with a runnable main function, helper calculations and error handling. |
| `day_116_mathematical_foundations_of_deep_learning.js` | Node.js implementation using standard language features. |
| `day_116_mathematical_foundations_of_deep_learning.cpp` | C++17 implementation using standard containers and math functions. |
| `day_116_mathematical_foundations_of_deep_learning.java` | Java 17 implementation using typed arrays and helper methods. |
| `day_116_mathematical_foundations_of_deep_learning.sql` | PostgreSQL schema, repeatable sample data, constraints or analytical queries. |
| `README.md` | Mathematical explanation, core equation, execution guide, expected results and experiments. |

## 6. Requirements

Python 3.10 or newer, Node.js 18 or newer, a C++17 compiler, JDK 17 or newer and PostgreSQL 14 or newer.

The source examples use standard libraries only. The roadmap lists NumPy, PyTorch as useful follow-on tools for larger or framework-based exercises. These packages are not required to run the five reference implementations.

## 7. Execution instructions

```bash
python day_116_mathematical_foundations_of_deep_learning.py
node day_116_mathematical_foundations_of_deep_learning.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_116_mathematical_foundations_of_deep_learning.cpp -o math_lab
./math_lab
javac day_116_mathematical_foundations_of_deep_learning.java
java Day116Lab
psql -v ON_ERROR_STOP=1 -d YOUR_DATABASE -f day_116_mathematical_foundations_of_deep_learning.sql
```

Replace `YOUR_DATABASE` with a development PostgreSQL database. The SQL creates only the dedicated schema `day_116_mathematical_foundations_of_deep_learning`; it does not drop existing objects.

## 8. Validation steps

1. Run each language implementation and compare the central numerical result.
2. Confirm that the feasibility, residual, approximation or error check has the expected value.
3. Execute the SQL script and inspect the query output.
4. Change one parameter, such as a tolerance, harmonic count, learning rate or regularization strength.
5. Explain why the output changes and whether the modified result still meets the model assumptions.

## 9. Further experiments

1. Test a boundary or degenerate case, such as a zero vector, singular matrix, empty input or very small step size.
2. Compare the transparent reference algorithm with a trusted numerical library and explain any differences.
3. Track runtime, iteration count or memory use as the input size increases.
4. Record one mathematical limitation and one improvement needed for a larger real-world problem.

## 10. Assumptions and limitations

The hand-calculated network is intentionally tiny. Large networks need automatic differentiation, batching, stable loss functions, gradient checks and careful tensor shape management. Sigmoid activations can saturate and produce small gradients.

This implementation is a learning reference, not a universal algorithm for every input size or condition. For research work, document data provenance, precision, stopping rules, baseline methods and uncertainty.

## 11. Learning outcome

After Day 116, you should be able to explain the mathematics, interpret the governing equation, follow the calculation in five technologies, validate its result and identify how to extend the method to a larger computing problem.
