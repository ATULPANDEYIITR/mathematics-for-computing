# Multivariable Chain Rule and Computational Graphs

## 1. Project Overview

This project implements the multivariable chain rule using computational graphs and automatic differentiation.

It demonstrates how derivatives propagate through a sequence of mathematical operations and how complex functions can be differentiated efficiently using reverse-mode automatic differentiation.

Six independent implementations are provided:

1. Python 3
2. JavaScript
3. C++17
4. Java 17
5. PostgreSQL
6. README documentation

All implementations solve the same mathematical problem.

## 2. Mathematical Problem

Consider the multivariable function:

\[
f(x,y)=\sin(xy)+e^{x+y^2}
\]

Calculate:

\[
\frac{\partial f}{\partial x}
\]

and

\[
\frac{\partial f}{\partial y}
\]

For this example:

\[
x=1.2,\qquad y=0.7
\]

### Analytical differentiation

Using the multivariable chain rule:

\[
\frac{\partial f}{\partial x}
=
y\cos(xy)+e^{x+y^2}
\]

Similarly:

\[
\frac{\partial f}{\partial y}
=
x\cos(xy)+2ye^{x+y^2}
\]

These expressions provide the reference derivatives for validating the implementations.

## 3. Understanding the Chain Rule

The chain rule explains how to differentiate composite functions.

For a single-variable composition:

\[
y=f(g(x))
\]

The derivative is:

\[
\frac{dy}{dx}
=
\frac{df}{dg}
\frac{dg}{dx}
\]

For multivariable functions:

\[
z=f(u,v)
\]

where:

\[
u=g(x,y)
\]

\[
v=h(x,y)
\]

The partial derivatives are:

\[
\frac{\partial z}{\partial x}
=
\frac{\partial f}{\partial u}
\frac{\partial u}{\partial x}
+
\frac{\partial f}{\partial v}
\frac{\partial v}{\partial x}
\]

\[
\frac{\partial z}{\partial y}
=
\frac{\partial f}{\partial u}
\frac{\partial u}{\partial y}
+
\frac{\partial f}{\partial v}
\frac{\partial v}{\partial y}
\]

This principle is fundamental to neural networks, deep learning, optimization, and scientific computing.

## 4. Computational Graph

A computational graph represents a mathematical expression as a directed acyclic graph (DAG).

Each node represents:

- An input variable.
- A constant.
- An arithmetic operation.
- A mathematical function.
- An intermediate result.

The computational graph for the example is:

    x ─────┬───────────────┐
           │               │
    y ─────┘               │
           │               │
          MUL              │
           │               │
          SIN              │
           │               │
           │               │
    y ─── POW(2)           │
           │               │
    x ─── ADD              │
           │               │
          EXP              │
           │               │
           └──── ADD ──────┘
                  │
                OUTPUT

The graph contains two computational branches that converge at the final addition operation.

## 5. Implementation Approach

### 5.1 Forward propagation

Forward propagation calculates the numerical value of every node.

For example:

\[
u=xy
\]

\[
v=\sin(u)
\]

\[
w=y^2
\]

\[
q=x+w
\]

\[
r=e^q
\]

\[
f=v+r
\]

Every node is evaluated in topological order, ensuring its input values are available before execution.

### 5.2 Reverse propagation

Reverse propagation calculates derivatives starting from the output.

Initialize:

\[
\frac{\partial f}{\partial f}=1
\]

Then propagate gradients backward through the graph.

For multiplication:

\[
z=ab
\]

The local derivatives are:

\[
\frac{\partial z}{\partial a}=b
\]

\[
\frac{\partial z}{\partial b}=a
\]

For addition:

\[
z=a+b
\]

Both local derivatives equal 1.

For the exponential operation:

\[
z=e^a
\]

\[
\frac{\partial z}{\partial a}=e^a
\]

For sine:

\[
z=\sin(a)
\]

\[
\frac{\partial z}{\partial a}=\cos(a)
\]

Each node accumulates contributions from all downstream paths.

This accumulation is essential when a computational graph contains shared intermediate nodes.

## 6. Implementation Details

### Python

The Python implementation uses:

- Classes and dataclasses.
- Object references to represent graph connections.
- Lists for topological ordering.
- Reverse iteration for gradient propagation.
- Python's math library.
- Numerical finite-difference verification.

### JavaScript

The JavaScript implementation uses:

- ES6 classes.
- Arrays for graph storage.
- Object references for computational dependencies.
- Switch statements for operation evaluation.
- Number.isFinite() for numerical validation.
- Object.fromEntries() for gradient reporting.

It runs directly using Node.js without external packages.

### C++17

The C++ implementation uses:

- Strongly typed enumerations.
- Structures for computational nodes.
- unique_ptr for node ownership.
- Raw non-owning pointers for graph connections.
- Vectors for graph traversal.
- Exception handling for invalid operations.

The implementation uses standard C++17 features and does not require third-party libraries.

### Java 17

The Java implementation uses:

- Enumerations for mathematical operations.
- Immutable parent lists.
- ArrayList for graph storage.
- Object references for graph connections.
- Math library functions.
- Runtime exception handling.

The program uses Java 17 language features.

### PostgreSQL

The SQL implementation uses:

- Relational tables for computational nodes.
- Foreign keys for graph dependencies.
- PL/pgSQL for forward propagation.
- PL/pgSQL for reverse propagation.
- SQL UPDATE statements for gradient accumulation.
- Transactions for consistent execution.
- Numeric validation and graph-structure checks.

The database implementation uses node IDs to maintain topological ordering.

## 7. Execution Instructions

### Python 3

Save the first implementation as:

    chain_rule.py

Execute:

    python chain_rule.py

No third-party packages are required.

### JavaScript

Save the second implementation as:

    chain_rule.js

Execute:

    node chain_rule.js

Node.js is required.

### C++17

Save the third implementation as:

    chain_rule.cpp

Compile:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic chain_rule.cpp -o chain_rule

Execute:

    ./chain_rule

On Windows PowerShell:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic chain_rule.cpp -o chain_rule.exe
    .\chain_rule.exe

### Java 17

Save the fourth implementation as:

    Main.java

Compile:

    javac Main.java

Execute:

    java Main

Java Development Kit 17 or later is required.

### PostgreSQL

Save the fifth implementation as:

    chain_rule.sql

Execute using psql:

    psql -U postgres -d postgres -f chain_rule.sql

The executing database user must have permission to create schemas, tables, and functions.

The script creates a dedicated schema named chain_rule and replaces that schema if it already exists.

## 8. Expected Output

All implementations calculate the same function value and partial derivatives for the supplied inputs.

The approximate results are:

| Parameter | Expected value |
|---|---:|
| x | 1.2 |
| y | 0.7 |
| f(x,y) | 6.5823 |
| df/dx | 6.9020 |
| df/dy | 9.0092 |

The displayed output uses ten decimal places.

The numerical results are calculated at runtime rather than hardcoded.

## 9. Validation and Error Handling

The implementations incorporate the following checks:

| Validation | Purpose |
|---|---|
| Numeric validation | Reject non-finite input values |
| Graph membership | Prevent invalid graph references |
| Division validation | Prevent division by zero |
| Logarithm validation | Require positive input |
| Operation validation | Reject unsupported operations |
| Graph ordering | Ensure dependencies are evaluated first |
| Gradient validation | Detect non-finite derivatives |
| Numerical verification | Compare automatic differentiation against finite differences |

### Finite Difference Verification

The implementations use central finite differences:

\[
\frac{\partial f}{\partial x}
\approx
\frac{f(x+h,y)-f(x-h,y)}{2h}
\]

Similarly:

\[
\frac{\partial f}{\partial y}
\approx
\frac{f(x,y+h)-f(x,y-h)}{2h}
\]

where:

\[
h=10^{-6}
\]

The numerical derivatives are compared against the automatic differentiation results using a tolerance of:

\[
10^{-6}
\]

Finite differences are useful for testing derivative implementations, although they are approximate and can suffer from floating-point cancellation and truncation errors.

## 10. Complexity Analysis

Let:

- \(V\) = Number of computational graph nodes.
- \(E\) = Number of dependency edges.

### Forward propagation

Every node is evaluated once.

\[
T(V,E)=O(V+E)
\]

### Reverse propagation

Every computational node and dependency is processed a constant number of times.

\[
T(V,E)=O(V+E)
\]

### Space complexity

The computational graph stores nodes, dependencies, intermediate values, and gradients.

\[
S(V,E)=O(V+E)
\]

For a fixed-size graph with a bounded number of inputs, the computation is linear in the number of operations.

Reverse-mode automatic differentiation is particularly efficient when a function has many input variables and relatively few output variables.

## 11. Technical Considerations

### Automatic Differentiation vs Numerical Differentiation

Automatic differentiation applies the chain rule directly to elementary computational operations.

It does not approximate derivatives using small input perturbations.

Numerical differentiation estimates derivatives using finite differences and can introduce approximation errors.

Symbolic differentiation manipulates mathematical expressions algebraically and can generate increasingly complex expressions for large computational graphs.

### Reverse-Mode Automatic Differentiation

Reverse-mode automatic differentiation is widely used in machine learning.

For a scalar output:

\[
f:\mathbb{R}^n\rightarrow\mathbb{R}
\]

one reverse pass calculates the gradient with respect to all input variables.

This makes it especially suitable for training neural networks.

### Gradient Accumulation

A computational graph can contain multiple paths from an input variable to the final output.

The derivative contributions from every path must be accumulated.

The implementations use additive gradient updates to preserve all contributions.

### Floating-Point Precision

Floating-point calculations have finite precision.

Very large exponential values can overflow, while very small values can underflow.

The implementations detect non-finite intermediate values and gradients.

### Graph Ordering

The implementations construct computational nodes in topological order.

This ensures that forward propagation can process nodes sequentially and reverse propagation can process them in reverse order.

The PostgreSQL implementation explicitly validates this ordering.

### Domain Restrictions

Some mathematical operations have restricted domains.

For example:

\[
\ln(x),\quad x>0
\]

\[
\frac{a}{b},\quad b\neq0
\]

Fractional powers of negative real numbers can also produce invalid real-valued results.

These restrictions must be considered when extending the computational graph.

## 12. Applications

The multivariable chain rule and computational graphs are important in:

1. Artificial Intelligence.
2. Machine Learning.
3. Deep Neural Networks.
4. Backpropagation.
5. Gradient Descent.
6. Scientific Computing.
7. Mathematical Optimization.
8. Physics Simulations.
9. Computational Finance.
10. Differentiable Programming.

### Neural Network Application

For a neural network:

\[
z=Wx+b
\]

\[
a=\sigma(z)
\]

\[
L=L(a,y)
\]

The chain rule calculates:

\[
\frac{\partial L}{\partial W}
\]

\[
\frac{\partial L}{\partial b}
\]

These gradients are used to update network parameters during training.

The computational graph approach used in this project provides the mathematical foundation for this process.

## 13. Learning Outcomes

After studying and executing this project, the learner should be able to:

- Understand the multivariable chain rule.
- Differentiate composite mathematical functions.
- Represent mathematical expressions as computational DAGs.
- Implement forward propagation.
- Implement reverse-mode automatic differentiation.
- Calculate gradients of multiple input variables.
- Understand gradient accumulation.
- Validate derivatives using finite differences.
- Compare implementations across five programming and database environments.
- Understand the mathematical foundation of neural-network backpropagation.

## 14. Final Project Scope

This project implements scalar-valued computational graphs with the following operations:

- Variables and constants.
- Addition and subtraction.
- Multiplication and division.
- Sine and cosine.
- Exponential and logarithm.
- Constant-exponent powers.

The implementations are educational, executable demonstrations of reverse-mode automatic differentiation.

They are not intended to replace production automatic differentiation frameworks such as PyTorch, TensorFlow, or JAX, which provide tensor operations, vectorization, higher-order differentiation, and extensive numerical optimizations.
