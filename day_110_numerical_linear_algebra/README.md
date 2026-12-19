# Day 110: Numerical Linear Algebra

## 1. Project overview

Linear systems, SPD matrices, residuals, conjugate-gradient recurrence, stopping tolerance, conditioning and preconditioning.

This project implements the mathematical idea independently in Python 3, JavaScript, C++17, Java 17 and PostgreSQL. Each implementation is self-contained and uses deterministic sample values so that results can be reproduced and compared.

## 2. Mathematical background

Conjugate gradients build mutually A-conjugate search directions for an SPD matrix. It minimizes the quadratic energy associated with Ax=b and is attractive for large sparse systems because it primarily uses matrix-vector products.

αₖ=(rₖᵀrₖ)/(pₖᵀApₖ); xₖ₊₁=xₖ+αₖpₖ.

### Core equation

```text
Conjugate gradients solve Ax=b for a symmetric positive-definite matrix. Each iteration computes a step along a conjugate direction, updates the residual and forms a new search direction. The implementation verifies the residual norm after convergence.
```

### Computational procedure

Each iteration computes a step length, updates x and the residual, then forms a new search direction using the ratio of successive squared residual norms. The residual norm is the stopping measure.

## 3. Learning objectives and subtopics

1. **Linear systems**: understand the definition, assumptions and role in the calculation.
2. **SPD matrices**: understand the definition, assumptions and role in the calculation.
3. **Residuals**: understand the definition, assumptions and role in the calculation.
4. **Conjugate-gradient recurrence**: understand the definition, assumptions and role in the calculation.
5. **Stopping tolerance**: understand the definition, assumptions and role in the calculation.
6. **Conditioning and preconditioning.**: understand the definition, assumptions and role in the calculation.

## 4. Expected interpretation

The exact solution is (1/11,7/11). Conjugate gradients should reach a small residual in at most two exact-arithmetic iterations for this 2x2 SPD system.

The result is meaningful only when the mathematical assumptions are respected. The numerical examples use double precision and may exhibit small rounding differences across languages.

## 5. Repository files

| File | Description |
|---|---|
| `day_110_numerical_linear_algebra.py` | Python 3 implementation with a runnable main function, helper calculations and error handling. |
| `day_110_numerical_linear_algebra.js` | Node.js implementation using standard language features. |
| `day_110_numerical_linear_algebra.cpp` | C++17 implementation using standard containers and math functions. |
| `day_110_numerical_linear_algebra.java` | Java 17 implementation using typed arrays and helper methods. |
| `day_110_numerical_linear_algebra.sql` | PostgreSQL schema, repeatable sample data, constraints or analytical queries. |
| `README.md` | Mathematical explanation, core equation, execution guide, expected results and experiments. |

## 6. Requirements

Python 3.10 or newer, Node.js 18 or newer, a C++17 compiler, JDK 17 or newer and PostgreSQL 14 or newer.

The source examples use standard libraries only. The roadmap lists NumPy, SciPy as useful follow-on tools for larger or framework-based exercises. These packages are not required to run the five reference implementations.

## 7. Execution instructions

```bash
python day_110_numerical_linear_algebra.py
node day_110_numerical_linear_algebra.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_110_numerical_linear_algebra.cpp -o math_lab
./math_lab
javac day_110_numerical_linear_algebra.java
java Day110Lab
psql -v ON_ERROR_STOP=1 -d YOUR_DATABASE -f day_110_numerical_linear_algebra.sql
```

Replace `YOUR_DATABASE` with a development PostgreSQL database. The SQL creates only the dedicated schema `day_110_numerical_linear_algebra`; it does not drop existing objects.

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

The worked system is small and well-conditioned. Large sparse systems require efficient matrix-vector products and may benefit from preconditioning. A small residual does not always imply a small forward error when the matrix is poorly conditioned.

This implementation is a learning reference, not a universal algorithm for every input size or condition. For research work, document data provenance, precision, stopping rules, baseline methods and uncertainty.

## 11. Learning outcome

After Day 110, you should be able to explain the mathematics, interpret the governing equation, follow the calculation in five technologies, validate its result and identify how to extend the method to a larger computing problem.
