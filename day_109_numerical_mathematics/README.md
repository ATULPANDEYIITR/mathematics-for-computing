# Day 109: Numerical Mathematics

## 1. Project overview

IEEE-754 floating point, machine epsilon, absolute and relative error, conditioning, cancellation, stable algorithms and compensated summation.

This project implements the mathematical idea independently in Python 3, JavaScript, C++17, Java 17 and PostgreSQL. Each implementation is self-contained and uses deterministic sample values so that results can be reproduced and compared.

## 2. Mathematical background

Finite-precision arithmetic stores rounded approximations to real values. Cancellation occurs when nearby values are subtracted. Conditioning describes sensitivity to input perturbations, while numerical stability describes how an algorithm's errors behave.

fl(a∘b)=(a∘b)(1+δ), where δ is bounded by machine precision under standard assumptions.

### Core equation

```text
The example sums a large positive value, many small values and a large negative value. Ordinary summation can lose the small contributions. Neumaier compensation tracks a correction term. The square-root difference is rationalized to avoid subtracting nearly equal numbers.
```

### Computational procedure

The input sequence is accumulated both naively and with a compensation term. A cancellation-prone square-root difference is rewritten by multiplying by its conjugate expression.

## 3. Learning objectives and subtopics

1. **IEEE-754 floating point**: understand the definition, assumptions and role in the calculation.
2. **Machine epsilon**: understand the definition, assumptions and role in the calculation.
3. **Absolute and relative error**: understand the definition, assumptions and role in the calculation.
4. **Conditioning**: understand the definition, assumptions and role in the calculation.
5. **Cancellation**: understand the definition, assumptions and role in the calculation.
6. **Stable algorithms and compensated summation.**: understand the definition, assumptions and role in the calculation.

## 4. Expected interpretation

The exact mathematical sum is 100. Naive floating-point summation can lose the small terms, while the compensated result should retain them. The rationalized square-root difference is more stable.

The result is meaningful only when the mathematical assumptions are respected. The numerical examples use double precision and may exhibit small rounding differences across languages.

## 5. Repository files

| File | Description |
|---|---|
| `day_109_numerical_mathematics.py` | Python 3 implementation with a runnable main function, helper calculations and error handling. |
| `day_109_numerical_mathematics.js` | Node.js implementation using standard language features. |
| `day_109_numerical_mathematics.cpp` | C++17 implementation using standard containers and math functions. |
| `day_109_numerical_mathematics.java` | Java 17 implementation using typed arrays and helper methods. |
| `day_109_numerical_mathematics.sql` | PostgreSQL schema, repeatable sample data, constraints or analytical queries. |
| `README.md` | Mathematical explanation, core equation, execution guide, expected results and experiments. |

## 6. Requirements

Python 3.10 or newer, Node.js 18 or newer, a C++17 compiler, JDK 17 or newer and PostgreSQL 14 or newer.

The source examples use standard libraries only. The roadmap lists NumPy as useful follow-on tools for larger or framework-based exercises. These packages are not required to run the five reference implementations.

## 7. Execution instructions

```bash
python day_109_numerical_mathematics.py
node day_109_numerical_mathematics.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_109_numerical_mathematics.cpp -o math_lab
./math_lab
javac day_109_numerical_mathematics.java
java Day109Lab
psql -v ON_ERROR_STOP=1 -d YOUR_DATABASE -f day_109_numerical_mathematics.sql
```

Replace `YOUR_DATABASE` with a development PostgreSQL database. The SQL creates only the dedicated schema `day_109_numerical_mathematics`; it does not drop existing objects.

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

Floating-point results depend on type, runtime, hardware and evaluation order. Compensation reduces some summation error but cannot fix ill-conditioned input data or make every calculation exact.

This implementation is a learning reference, not a universal algorithm for every input size or condition. For research work, document data provenance, precision, stopping rules, baseline methods and uncertainty.

## 11. Learning outcome

After Day 109, you should be able to explain the mathematics, interpret the governing equation, follow the calculation in five technologies, validate its result and identify how to extend the method to a larger computing problem.
