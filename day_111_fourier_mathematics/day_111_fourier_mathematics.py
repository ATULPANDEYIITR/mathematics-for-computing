#!/usr/bin/env python3
"""Day 111: Fourier Mathematics. Periodic functions, orthogonality, Fourier coefficients, harmonics, truncation, convergence and Gibbs phenomenon. Python standard-library implementation."""
import argparse, math, sys
def sigmoid(x):
    if x>=0:
        z=math.exp(-x);return 1/(1+z)
    z=math.exp(x);return z/(1+z)
def run_demo():
    x=math.pi/4
    for n in (1,3,10,50):
     print(f"harmonics={n:2d} approximation={4/math.pi*sum(math.sin((2*k+1)*x)/(2*k+1) for k in range(n)):.10f}")
    print("Square-wave target at pi/4 is 1. Gibbs overshoot occurs near jumps.")
def main():
    argparse.ArgumentParser(description="Day 111: Fourier Mathematics").parse_args()
    try:
        print("MATHEMATICS FOR COMPUTING | DAY 111: Fourier Mathematics")
        print("="*78);run_demo();return 0
    except (ValueError,ArithmeticError,OverflowError,ZeroDivisionError) as exc:
        print("Calculation error:",exc,file=sys.stderr);return 2
if __name__=="__main__":raise SystemExit(main())
