#!/usr/bin/env python3
"""Day 117: Advanced Mathematical Computing. Newton and quasi-Newton methods, distance geometry, tensor shapes, contractions, time complexity, memory complexity and numerical stability. Python standard-library implementation."""
import argparse, math, sys
def sigmoid(x):
    if x>=0:
        z=math.exp(-x);return 1/(1+z)
    z=math.exp(x);return z/(1+z)
def run_demo():
    g=[-6.,-4.];det=7.;print("Newton step:",[-(2*g[0]-g[1])/det,-(-g[0]+4*g[1])/det])
    A=[[1,2,3],[4,5,6]];B=[[1,0],[0,1],[1,1]]
    print("tensor contraction:",[[sum(A[i][k]*B[k][j] for k in range(3)) for j in range(2)] for i in range(2)])
    for n in (4,16,64,256):
     a=[math.sin(i+1) for i in range(n)];b=[math.cos(i+1) for i in range(n)]
     print(f"dimension={n} distance={math.dist(a,b):.6f} vector_bytes={n*8}")
    print("Dense matrix multiplication O(n^3); dense storage O(n^2).")
def main():
    argparse.ArgumentParser(description="Day 117: Advanced Mathematical Computing").parse_args()
    try:
        print("MATHEMATICS FOR COMPUTING | DAY 117: Advanced Mathematical Computing")
        print("="*78);run_demo();return 0
    except (ValueError,ArithmeticError,OverflowError,ZeroDivisionError) as exc:
        print("Calculation error:",exc,file=sys.stderr);return 2
if __name__=="__main__":raise SystemExit(main())
