#!/usr/bin/env python3
"""Day 119: Mathematical Theory Integration. Discrete graph representation, empirical probability, mean, variance, covariance, eigenvalues, gradients and optimization. Python standard-library implementation."""
import argparse, math, sys
def sigmoid(x):
    if x>=0:
        z=math.exp(-x);return 1/(1+z)
    z=math.exp(x);return z/(1+z)
def run_demo():
    p=[(1.,2.),(2.,3.),(3.,5.),(4.,4.),(5.,7.)];n=len(p)
    mx=sum(x for x,y in p)/n;my=sum(y for x,y in p)/n
    vx=sum((x-mx)**2 for x,y in p)/(n-1);vy=sum((y-my)**2 for x,y in p)/(n-1);cov=sum((x-mx)*(y-my) for x,y in p)/(n-1)
    tr=vx+vy;det=vx*vy-cov*cov;disc=math.sqrt(max(0.,tr*tr-4*det));e=((tr+disc)/2,(tr-disc)/2)
    slope=cov/vx;intercept=my-slope*mx
    print("means:",(mx,my),"variances:",(vx,vy),"covariance:",cov)
    print("covariance eigenvalues:",e,"principal share:",e[0]/tr)
    print(f"least-squares y={slope:.4f}x+{intercept:.4f}; graph edges={(0,1),(1,2),(0,2),(2,3)}")
def main():
    argparse.ArgumentParser(description="Day 119: Mathematical Theory Integration").parse_args()
    try:
        print("MATHEMATICS FOR COMPUTING | DAY 119: Mathematical Theory Integration")
        print("="*78);run_demo();return 0
    except (ValueError,ArithmeticError,OverflowError,ZeroDivisionError) as exc:
        print("Calculation error:",exc,file=sys.stderr);return 2
if __name__=="__main__":raise SystemExit(main())
