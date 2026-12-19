#!/usr/bin/env python3
"""Day 109: Numerical Mathematics. IEEE-754 floating point, machine epsilon, absolute/relative error, conditioning, cancellation, stable algorithms and compensated summation. Python standard-library implementation."""
import argparse, math, sys
def sigmoid(x):
    if x>=0:
        z=math.exp(-x);return 1/(1+z)
    z=math.exp(x);return z/(1+z)
def run_demo():
    v=[1e16]+[1.]*100+[-1e16];naive=sum(v);s=c=0.
    for x in v:
     t=s+x
     if abs(s)>=abs(x):c+=(s-t)+x
     else:c+=(x-t)+s
     s=t
    a=1e16
    print(f"naive sum={naive}; compensated sum={s+c}; exact=100")
    print(f"direct sqrt difference={math.sqrt(a+1)-math.sqrt(a):.17g}; stable={1/(math.sqrt(a+1)+math.sqrt(a)):.17g}")
    print("machine epsilon:",sys.float_info.epsilon)
def main():
    argparse.ArgumentParser(description="Day 109: Numerical Mathematics").parse_args()
    try:
        print("MATHEMATICS FOR COMPUTING | DAY 109: Numerical Mathematics")
        print("="*78);run_demo();return 0
    except (ValueError,ArithmeticError,OverflowError,ZeroDivisionError) as exc:
        print("Calculation error:",exc,file=sys.stderr);return 2
if __name__=="__main__":raise SystemExit(main())
