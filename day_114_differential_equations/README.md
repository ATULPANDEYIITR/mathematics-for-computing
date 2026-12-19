# Day 114: Differential Equations

## 1. Project overview

Ordinary differential equations, initial-value problems, first-order equations, Euler integration, RK4, truncation error and stability.

This project implements the mathematical idea independently in Python 3, JavaScript, C++17, Java 17 and PostgreSQL. Each implementation is self-contained and uses deterministic sample values so that results can be reproduced and compared.

## 2. Mathematical background

An ODE relates an unknown function to its derivatives. An initial-value problem specifies the starting state. Numerical integration advances an approximate solution over small steps; RK4 uses four evaluations to obtain a fourth-order method.

y′=−2y, y(0)=1; RK4 has global error O(h⁴).

### Core equation

```text
The initial-value problem y'=-2y with y(0)=1 has exact solution exp(-2t). RK4 estimates the next value from four slope evaluations and combines them with weights 1,2,2,1. The final numerical value is compared with the exact solution.
```

### Computational procedure

Each step evaluates four slopes k1 to k4 at the start, midpoint and end of the interval. The weighted slope advances y, and the result is compared with exp(-2).

## 3. Learning objectives and subtopics

1. **Ordinary differential equations**: understand the definition, assumptions and role in the calculation.
2. **Initial-value problems**: understand the definition, assumptions and role in the calculation.
3. **First-order equations**: understand the definition, assumptions and role in the calculation.
4. **Euler integration**: understand the definition, assumptions and role in the calculation.
5. **RK4**: understand the definition, assumptions and role in the calculation.
6. **Truncation error and stability.**: understand the definition, assumptions and role in the calculation.

## 4. Expected interpretation

The computed RK4 value should be close to exp(-2), with a small error for a step size of 0.1.

The result is meaningful only when the mathematical assumptions are respected. The numerical examples use double precision and may exhibit small rounding differences across languages.

## 5. Repository files

| File | Description |
|---|---|
| `day_114_differential_equations.py` | Python 3 implementation with a runnable main function, helper calculations and error handling. |
| `day_114_differential_equations.js` | Node.js implementation using standard language features. |
| `day_114_differential_equations.cpp` | C++17 implementation using standard containers and math functions. |
| `day_114_differential_equations.java` | Java 17 implementation using typed arrays and helper methods. |
| `day_114_differential_equations.sql` | PostgreSQL schema, repeatable sample data, constraints or analytical queries. |
| `README.md` | Mathematical explanation, core equation, execution guide, expected results and experiments. |

## 6. Requirements

Python 3.10 or newer, Node.js 18 or newer, a C++17 compiler, JDK 17 or newer and PostgreSQL 14 or newer.

The source examples use standard libraries only. The roadmap lists SciPy as useful follow-on tools for larger or framework-based exercises. These packages are not required to run the five reference implementations.

## 7. Execution instructions

```bash
python day_114_differential_equations.py
node day_114_differential_equations.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_114_differential_equations.cpp -o math_lab
./math_lab
javac day_114_differential_equations.java
java Day114Lab
psql -v ON_ERROR_STOP=1 -d YOUR_DATABASE -f day_114_differential_equations.sql
```

Replace `YOUR_DATABASE` with a development PostgreSQL database. The SQL creates only the dedicated schema `day_114_differential_equations`; it does not drop existing objects.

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

The scalar equation is non-stiff and has a known closed form. Stiff systems, sharp transients and coupled equations can require adaptive step sizes, error control or implicit solvers.

This implementation is a learning reference, not a universal algorithm for every input size or condition. For research work, document data provenance, precision, stopping rules, baseline methods and uncertainty.

## 11. Learning outcome

After Day 114, you should be able to explain the mathematics, interpret the governing equation, follow the calculation in five technologies, validate its result and identify how to extend the method to a larger computing problem.
