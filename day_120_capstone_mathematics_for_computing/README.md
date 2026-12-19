# Day 120: Capstone: Mathematics for Computing

## 1. Project overview

Data assumptions, expectation, covariance matrix, quadratic programming, simplex projection, portfolio risk, sensitivity and reproducibility.

This project implements the mathematical idea independently in Python 3, JavaScript, C++17, Java 17 and PostgreSQL. Each implementation is self-contained and uses deterministic sample values so that results can be reproduced and compared.

## 2. Mathematical background

The capstone combines statistical estimation with a constrained convex optimization problem. The allocation vector lies on the probability simplex: all weights are non-negative and their sum is one. Covariance measures joint variation and determines portfolio variance.

Minimize ½wᵀΣw−γμᵀw subject to Σwᵢ=1 and wᵢ≥0.

### Core equation

```text
The capstone estimates expected returns and covariance from six synthetic scenarios for three assets. Projected gradient descent minimizes a convex quadratic risk-return objective subject to non-negative weights that sum to one. It reports expected return, volatility, objective and feasibility.
```

### Computational procedure

The program builds the mean vector and covariance matrix from scenario returns. It minimizes one-half w transpose Sigma w minus gamma times expected return using projected gradient descent. The projection maintains non-negative weights summing to one.

## 3. Learning objectives and subtopics

1. **Data assumptions**: understand the definition, assumptions and role in the calculation.
2. **Expectation**: understand the definition, assumptions and role in the calculation.
3. **Covariance matrix**: understand the definition, assumptions and role in the calculation.
4. **Quadratic programming**: understand the definition, assumptions and role in the calculation.
5. **Simplex projection**: understand the definition, assumptions and role in the calculation.
6. **Portfolio risk**: understand the definition, assumptions and role in the calculation.
7. **Sensitivity and reproducibility.**: understand the definition, assumptions and role in the calculation.

## 4. Expected interpretation

The final weights should be non-negative and sum to one within tolerance. Expected return and volatility are computed from the synthetic scenarios and estimated covariance matrix.

The result is meaningful only when the mathematical assumptions are respected. The numerical examples use double precision and may exhibit small rounding differences across languages.

## 5. Repository files

| File | Description |
|---|---|
| `day_120_capstone_mathematics_for_computing.py` | Python 3 implementation with a runnable main function, helper calculations and error handling. |
| `day_120_capstone_mathematics_for_computing.js` | Node.js implementation using standard language features. |
| `day_120_capstone_mathematics_for_computing.cpp` | C++17 implementation using standard containers and math functions. |
| `day_120_capstone_mathematics_for_computing.java` | Java 17 implementation using typed arrays and helper methods. |
| `day_120_capstone_mathematics_for_computing.sql` | PostgreSQL schema, repeatable sample data, constraints or analytical queries. |
| `README.md` | Mathematical explanation, core equation, execution guide, expected results and experiments. |

## 6. Requirements

Python 3.10 or newer, Node.js 18 or newer, a C++17 compiler, JDK 17 or newer and PostgreSQL 14 or newer.

The source examples use standard libraries only. The roadmap lists NumPy, SciPy, SymPy, Matplotlib, NetworkX, PyTorch as useful follow-on tools for larger or framework-based exercises. These packages are not required to run the five reference implementations.

## 7. Execution instructions

```bash
python day_120_capstone_mathematics_for_computing.py
node day_120_capstone_mathematics_for_computing.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_120_capstone_mathematics_for_computing.cpp -o math_lab
./math_lab
javac day_120_capstone_mathematics_for_computing.java
java Day120Lab
psql -v ON_ERROR_STOP=1 -d YOUR_DATABASE -f day_120_capstone_mathematics_for_computing.sql
```

Replace `YOUR_DATABASE` with a development PostgreSQL database. The SQL creates only the dedicated schema `day_120_capstone_mathematics_for_computing`; it does not drop existing objects.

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

The data are synthetic and the model omits transaction costs, taxes, liquidity, estimation error, turnover and changing market regimes. This is a mathematical computing exercise, not investment advice or a market forecast.

This implementation is a learning reference, not a universal algorithm for every input size or condition. For research work, document data provenance, precision, stopping rules, baseline methods and uncertainty.

## 11. Learning outcome

After Day 120, you should be able to explain the mathematics, interpret the governing equation, follow the calculation in five technologies, validate its result and identify how to extend the method to a larger computing problem.
