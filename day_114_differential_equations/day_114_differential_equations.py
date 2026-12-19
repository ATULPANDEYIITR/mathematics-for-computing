#!/usr/bin/env python3
"""Day 114: Differential Equations. ODEs, initial conditions, separable equations, Euler integration, RK4, truncation error and stability. Python standard-library implementation."""
import argparse, math, sys
def sigmoid(x):
    if x>=0:
        z=math.exp(-x);return 1/(1+z)
    z=math.exp(x);return z/(1+z)
def run_demo():
    def f(t,y):return -2*y
    def rk4(t,y,h):
     k1=f(t,y);k2=f(t+h/2,y+h*k1/2);k3=f(t+h/2,y+h*k2/2);k4=f(t+h,y+h*k3)
     return y+h*(k1+2*k2+2*k3+k4)/6
    t,y=0.,1.
    for _ in range(10):y=rk4(t,y,.1);t+=.1
    print(f"RK4 y(1)={y:.12f}; exact={math.exp(-2):.12f}; error={abs(y-math.exp(-2)):.3e}")
def main():
    argparse.ArgumentParser(description="Day 114: Differential Equations").parse_args()
    try:
        print("MATHEMATICS FOR COMPUTING | DAY 114: Differential Equations")
        print("="*78);run_demo();return 0
    except (ValueError,ArithmeticError,OverflowError,ZeroDivisionError) as exc:
        print("Calculation error:",exc,file=sys.stderr);return 2
if __name__=="__main__":raise SystemExit(main())
