#!/usr/bin/env python3
"""Day 110: Numerical Linear Algebra. Linear systems, SPD matrices, residuals, conjugate-gradient recurrence, stopping tolerance, conditioning and preconditioning. Python standard-library implementation."""
import argparse, math, sys
def sigmoid(x):
    if x>=0:
        z=math.exp(-x);return 1/(1+z)
    z=math.exp(x);return z/(1+z)
def run_demo():
    A=[[4.,1.],[1.,3.]];b=[1.,2.]
    def mv(v):return [sum(A[i][j]*v[j] for j in range(2)) for i in range(2)]
    def dot(a,b):return sum(x*y for x,y in zip(a,b))
    x=[0.,0.];r=b[:];p=r[:];rr=dot(r,r)
    for it in range(1,10):
     ap=mv(p);den=dot(p,ap)
     if den<=0:raise ArithmeticError("Matrix is not positive definite")
     alpha=rr/den;x=[x[i]+alpha*p[i] for i in range(2)];nr=[r[i]-alpha*ap[i] for i in range(2)];nr2=dot(nr,nr)
     if math.sqrt(nr2)<1e-12:r=nr;break
     beta=nr2/rr;p=[nr[i]+beta*p[i] for i in range(2)];r,rr=nr,nr2
    res=[mv(x)[i]-b[i] for i in range(2)]
    print("solution:",x,"iterations:",it,"residual norm:",math.sqrt(dot(res,res)),"exact=(1/11,7/11)")
def main():
    argparse.ArgumentParser(description="Day 110: Numerical Linear Algebra").parse_args()
    try:
        print("MATHEMATICS FOR COMPUTING | DAY 110: Numerical Linear Algebra")
        print("="*78);run_demo();return 0
    except (ValueError,ArithmeticError,OverflowError,ZeroDivisionError) as exc:
        print("Calculation error:",exc,file=sys.stderr);return 2
if __name__=="__main__":raise SystemExit(main())
