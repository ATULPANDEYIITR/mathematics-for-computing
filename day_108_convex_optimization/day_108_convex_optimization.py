#!/usr/bin/env python3
"""Day 108: Convex Optimization. Convex sets and functions, global minima, Hessians, projected gradient, feasibility and convergence. Python standard-library implementation."""
import argparse, math, sys
def sigmoid(x):
    if x>=0:
        z=math.exp(-x);return 1/(1+z)
    z=math.exp(x);return z/(1+z)
def run_demo():
    def project(x,y,budget=4.):
     x,y=max(0.,x),max(0.,y)
     if x+y<=budget:return x,y
     shift=(x+y-budget)/2;x,y=max(0.,x-shift),max(0.,y-shift)
     if x+y>budget:
      if x>=y:x,y=budget,0.
      else:x,y=0.,budget
     return x,y
    x=y=0.
    for it in range(1,1001):
     nx,ny=project(x-.1*2*(x-4),y-.1*2*(y-3));change=math.hypot(nx-x,ny-y);x,y=nx,ny
     if change<1e-12:break
    print(f"optimum=({x:.8f},{y:.8f}) objective={(x-4)**2+(y-3)**2:.8f} iterations={it} feasible={x>=0 and y>=0 and x+y<=4+1e-10}")
def main():
    argparse.ArgumentParser(description="Day 108: Convex Optimization").parse_args()
    try:
        print("MATHEMATICS FOR COMPUTING | DAY 108: Convex Optimization")
        print("="*78);run_demo();return 0
    except (ValueError,ArithmeticError,OverflowError,ZeroDivisionError) as exc:
        print("Calculation error:",exc,file=sys.stderr);return 2
if __name__=="__main__":raise SystemExit(main())
