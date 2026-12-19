#!/usr/bin/env python3
"""Day 115: Mathematical Foundations of Machine Learning. Features, parameterized models, empirical risk, loss gradients, gradient descent, regularization and generalization. Python standard-library implementation."""
import argparse, math, sys
def sigmoid(x):
    if x>=0:
        z=math.exp(-x);return 1/(1+z)
    z=math.exp(x);return z/(1+z)
def run_demo():
    x=[1.,2.,3.,4.,5.];y=[3.,5.,7.,9.,11.];w=b=0.;lr=.03;lam=.01
    for epoch in range(1,5001):
     e=[w*xi+b-yi for xi,yi in zip(x,y)];gw=2*sum(xi*v for xi,v in zip(x,e))/len(x)+2*lam*w;gb=2*sum(e)/len(x);w-=lr*gw;b-=lr*gb
     if math.hypot(gw,gb)<1e-10:break
    mse=sum((w*xi+b-yi)**2 for xi,yi in zip(x,y))/len(x)
    print(f"y={w:.6f}x+{b:.6f}; MSE={mse:.8f}; L2={lam*w*w:.8f}; epochs={epoch}")
def main():
    argparse.ArgumentParser(description="Day 115: Mathematical Foundations of Machine Learning").parse_args()
    try:
        print("MATHEMATICS FOR COMPUTING | DAY 115: Mathematical Foundations of Machine Learning")
        print("="*78);run_demo();return 0
    except (ValueError,ArithmeticError,OverflowError,ZeroDivisionError) as exc:
        print("Calculation error:",exc,file=sys.stderr);return 2
if __name__=="__main__":raise SystemExit(main())
