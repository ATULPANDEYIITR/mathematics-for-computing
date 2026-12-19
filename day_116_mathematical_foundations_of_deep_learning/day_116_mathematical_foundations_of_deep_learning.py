#!/usr/bin/env python3
"""Day 116: Mathematical Foundations of Deep Learning. Tensor shapes, affine layers, sigmoid activation, computational graphs, chain rule, gradients and backpropagation. Python standard-library implementation."""
import argparse, math, sys
def sigmoid(x):
    if x>=0:
        z=math.exp(-x);return 1/(1+z)
    z=math.exp(x);return z/(1+z)
def run_demo():
    x=[.6,-.2];target=.8;w1=[[.4,-.3],[-.1,.2]];b1=[.1,0.];w2=[.7,-.5];b2=.05;lr=.1
    z1=[sum(w1[j][i]*x[i] for i in range(2))+b1[j] for j in range(2)];a=[sigmoid(v) for v in z1]
    out=sigmoid(sum(w2[j]*a[j] for j in range(2))+b2);loss=(out-target)**2;d2=2*(out-target)*out*(1-out)
    gw2=[d2*v for v in a];d1=[d2*w2[j]*a[j]*(1-a[j]) for j in range(2)];gw1=[[d1[j]*x[i] for i in range(2)] for j in range(2)]
    print("hidden=",a,"output=",out,"target=",target,"loss=",loss,"output gradients=",gw2,"hidden gradients=",gw1)
    w2=[w2[j]-lr*gw2[j] for j in range(2)]
    for j in range(2):w1[j]=[w1[j][i]-lr*gw1[j][i] for i in range(2)];b1[j]-=lr*d1[j]
    b2-=lr*d2;print("updated output weights:",w2)
def main():
    argparse.ArgumentParser(description="Day 116: Mathematical Foundations of Deep Learning").parse_args()
    try:
        print("MATHEMATICS FOR COMPUTING | DAY 116: Mathematical Foundations of Deep Learning")
        print("="*78);run_demo();return 0
    except (ValueError,ArithmeticError,OverflowError,ZeroDivisionError) as exc:
        print("Calculation error:",exc,file=sys.stderr);return 2
if __name__=="__main__":raise SystemExit(main())
