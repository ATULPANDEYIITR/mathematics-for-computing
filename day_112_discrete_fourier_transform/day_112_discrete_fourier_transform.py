#!/usr/bin/env python3
"""Day 112: Discrete Fourier Transform. Sampling, complex coefficients, frequency bins, inverse DFT, circular convolution and FFT complexity. Python standard-library implementation."""
import argparse, math, sys
def sigmoid(x):
    if x>=0:
        z=math.exp(-x);return 1/(1+z)
    z=math.exp(x);return z/(1+z)
def run_demo():
    x=[1.,2.,0.,0.];h=[1.,1.,0.,0.];n=len(x)
    def dft(a):
     return [(sum(a[j]*math.cos(2*math.pi*k*j/n) for j in range(n)),-sum(a[j]*math.sin(2*math.pi*k*j/n) for j in range(n))) for k in range(n)]
    def idft(a):
     return [sum(re*math.cos(2*math.pi*k*j/n)-im*math.sin(2*math.pi*k*j/n) for k,(re,im) in enumerate(a))/n for j in range(n)]
    X,H=dft(x),dft(h);P=[(a*c-b*d,a*d+b*c) for (a,b),(c,d) in zip(X,H)]
    print("DFT:",X,"IDFT:",idft(X))
    print("Circular convolution via DFT:",idft(P))
    print("Direct circular convolution:",[sum(x[j]*h[(k-j)%n] for j in range(n)) for k in range(n)])
def main():
    argparse.ArgumentParser(description="Day 112: Discrete Fourier Transform").parse_args()
    try:
        print("MATHEMATICS FOR COMPUTING | DAY 112: Discrete Fourier Transform")
        print("="*78);run_demo();return 0
    except (ValueError,ArithmeticError,OverflowError,ZeroDivisionError) as exc:
        print("Calculation error:",exc,file=sys.stderr);return 2
if __name__=="__main__":raise SystemExit(main())
