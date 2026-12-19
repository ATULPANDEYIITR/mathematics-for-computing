# Day 108: Convex Optimization

## 1. Project overview

Convex sets and functions, global minima, Hessians, projected gradient, feasibility and convergence.

This project implements the mathematical idea independently in Python 3, JavaScript, C++17, Java 17 and PostgreSQL. Each implementation is self-contained and uses deterministic sample values so that results can be reproduced and compared.

## 2. Mathematical background

Convex sets contain the line segment joining any two feasible points. Convex functions have the property that every local minimum is global. A positive-semidefinite Hessian is a common sufficient condition for twice-differentiable convex objectives.

x(k+1)=Projection_C(x(k)-η∇f(x(k))).

### Core equation

```text
A two-variable convex quadratic is constrained by x>=0, y>=0 and x+y<=4. Projected gradient descent moves toward the unconstrained minimizer and projects each iterate back into the feasible triangle. The solution is the Euclidean projection of (4,3) onto x+y=4, namely (2.5,1.5).
```

### Computational procedure

The program begins at a feasible point, takes a gradient step and projects the result back into the triangle. It stops when successive iterates change by less than a tolerance.

## 3. Learning objectives and subtopics

1. **Convex sets and functions**: understand the definition, assumptions and role in the calculation.
2. **Global minima**: understand the definition, assumptions and role in the calculation.
3. **Hessians**: understand the definition, assumptions and role in the calculation.
4. **Projected gradient**: understand the definition, assumptions and role in the calculation.
5. **Feasibility and convergence.**: understand the definition, assumptions and role in the calculation.

## 4. Expected interpretation

The minimizer is expected near (2.5,1.5). The objective is 2.5, and the feasibility check should be true.

The result is meaningful only when the mathematical assumptions are respected. The numerical examples use double precision and may exhibit small rounding differences across languages.

## 5. Repository files

| File | Description |
|---|---|
| `day_108_convex_optimization.py` | Python 3 implementation with a runnable main function, helper calculations and error handling. |
| `day_108_convex_optimization.js` | Node.js implementation using standard language features. |
| `day_108_convex_optimization.cpp` | C++17 implementation using standard containers and math functions. |
| `day_108_convex_optimization.java` | Java 17 implementation using typed arrays and helper methods. |
| `day_108_convex_optimization.sql` | PostgreSQL schema, repeatable sample data, constraints or analytical queries. |
| `README.md` | Mathematical explanation, core equation, execution guide, expected results and experiments. |

## 6. Requirements

Python 3.10 or newer, Node.js 18 or newer, a C++17 compiler, JDK 17 or newer and PostgreSQL 14 or newer.

The source examples use standard libraries only. The roadmap lists CVXPY, NumPy as useful follow-on tools for larger or framework-based exercises. These packages are not required to run the five reference implementations.

## 7. Execution instructions

```bash
python day_108_convex_optimization.py
node day_108_convex_optimization.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_108_convex_optimization.cpp -o math_lab
./math_lab
javac day_108_convex_optimization.java
java Day108Lab
psql -v ON_ERROR_STOP=1 -d YOUR_DATABASE -f day_108_convex_optimization.sql
```

Replace `YOUR_DATABASE` with a development PostgreSQL database. The SQL creates only the dedicated schema `day_108_convex_optimization`; it does not drop existing objects.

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

The example is intentionally small and has a simple analytic projection. Realistic constrained models may need a general solver such as CVXPY, line searches, more robust stopping rules and explicit constraint qualification checks.

This implementation is a learning reference, not a universal algorithm for every input size or condition. For research work, document data provenance, precision, stopping rules, baseline methods and uncertainty.

## 11. Learning outcome

After Day 108, you should be able to explain the mathematics, interpret the governing equation, follow the calculation in five technologies, validate its result and identify how to extend the method to a larger computing problem.
