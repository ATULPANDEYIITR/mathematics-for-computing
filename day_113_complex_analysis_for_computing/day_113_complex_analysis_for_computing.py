#!/usr/bin/env python3
"""Day 113: Complex Analysis for Computing. Cartesian/polar forms, conjugates, modulus, Euler formula, roots of unity, complex differentiability and Cauchy-Riemann equations. Python standard-library implementation."""
import argparse, math, sys
def sigmoid(x):
    if x>=0:
        z=math.exp(-x);return 1/(1+z)
    z=math.exp(x);return z/(1+z)
def run_demo():
    x,y=1.,2.;z=complex(x,y);ux,uy,vx,vy=2*x,-2*y,2*y,2*x
    print("z=",z,"z^2=",z*z,"modulus=",abs(z),"conjugate=",z.conjugate())
    print("Euler residual e^(i*pi)+1:",complex(math.cos(math.pi),math.sin(math.pi))+1)
    print("Cauchy-Riemann:",ux==vy,uy==-vx,"f'(z)=",2*z)
def main():
    argparse.ArgumentParser(description="Day 113: Complex Analysis for Computing").parse_args()
    try:
        print("MATHEMATICS FOR COMPUTING | DAY 113: Complex Analysis for Computing")
        print("="*78);run_demo();return 0
    except (ValueError,ArithmeticError,OverflowError,ZeroDivisionError) as exc:
        print("Calculation error:",exc,file=sys.stderr);return 2
if __name__=="__main__":raise SystemExit(main())
