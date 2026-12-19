# Day 117: Advanced Mathematical Computing

## 1. Project overview

Newton and quasi-Newton methods, distance geometry, tensor shapes, contractions, time complexity, memory complexity and numerical stability.

This project implements the mathematical idea independently in Python 3, JavaScript, C++17, Java 17 and PostgreSQL. Each implementation is self-contained and uses deterministic sample values so that results can be reproduced and compared.

## 2. Mathematical background

Numerical optimization chooses parameter values that improve an objective. Geometry in high dimensions can behave differently from low dimensions. Tensor contractions generalize matrix operations, while complexity analysis predicts resource growth.

Newton: xₖ₊₁=xₖ−H(xₖ)⁻¹∇f(xₖ); dense matrix multiplication O(n³).

### Core equation

```text
The example computes a Newton step for a quadratic with positive-definite Hessian, contracts two small matrices and measures distances between deterministic vectors as dimension increases. It also records how dense matrix work and storage scale with n.
```

### Computational procedure

The Newton calculation solves a two-dimensional Hessian system. A separate contraction multiplies a 2x3 matrix by a 3x2 matrix. Deterministic vectors are compared at multiple dimensions.

## 3. Learning objectives and subtopics

1. **Newton and quasi-Newton methods**: understand the definition, assumptions and role in the calculation.
2. **Distance geometry**: understand the definition, assumptions and role in the calculation.
3. **Tensor shapes**: understand the definition, assumptions and role in the calculation.
4. **Contractions**: understand the definition, assumptions and role in the calculation.
5. **Time complexity**: understand the definition, assumptions and role in the calculation.
6. **Memory complexity and numerical stability.**: understand the definition, assumptions and role in the calculation.

## 4. Expected interpretation

The Newton step reaches the stationary point of the positive-definite quadratic. The matrix contraction result is [[4,5],[10,11]].

The result is meaningful only when the mathematical assumptions are respected. The numerical examples use double precision and may exhibit small rounding differences across languages.

## 5. Repository files

| File | Description |
|---|---|
| `day_117_advanced_mathematical_computing.py` | Python 3 implementation with a runnable main function, helper calculations and error handling. |
| `day_117_advanced_mathematical_computing.js` | Node.js implementation using standard language features. |
| `day_117_advanced_mathematical_computing.cpp` | C++17 implementation using standard containers and math functions. |
| `day_117_advanced_mathematical_computing.java` | Java 17 implementation using typed arrays and helper methods. |
| `day_117_advanced_mathematical_computing.sql` | PostgreSQL schema, repeatable sample data, constraints or analytical queries. |
| `README.md` | Mathematical explanation, core equation, execution guide, expected results and experiments. |

## 6. Requirements

Python 3.10 or newer, Node.js 18 or newer, a C++17 compiler, JDK 17 or newer and PostgreSQL 14 or newer.

The source examples use standard libraries only. The roadmap lists NumPy, SciPy as useful follow-on tools for larger or framework-based exercises. These packages are not required to run the five reference implementations.

## 7. Execution instructions

```bash
python day_117_advanced_mathematical_computing.py
node day_117_advanced_mathematical_computing.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_117_advanced_mathematical_computing.cpp -o math_lab
./math_lab
javac day_117_advanced_mathematical_computing.java
java Day117Lab
psql -v ON_ERROR_STOP=1 -d YOUR_DATABASE -f day_117_advanced_mathematical_computing.sql
```

Replace `YOUR_DATABASE` with a development PostgreSQL database. The SQL creates only the dedicated schema `day_117_advanced_mathematical_computing`; it does not drop existing objects.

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

A Newton step is only appropriate when the Hessian system is well-defined and the local model is useful. Large workloads need conditioning checks, sparse structure, profiling and memory-aware implementations.

This implementation is a learning reference, not a universal algorithm for every input size or condition. For research work, document data provenance, precision, stopping rules, baseline methods and uncertainty.

## 11. Learning outcome

After Day 117, you should be able to explain the mathematics, interpret the governing equation, follow the calculation in five technologies, validate its result and identify how to extend the method to a larger computing problem.
