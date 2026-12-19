#!/usr/bin/env python3
"""Day 120: Capstone: Mathematics for Computing. Data assumptions, expectation, covariance matrix, quadratic programming, simplex projection, portfolio risk, sensitivity and reproducibility. Python standard-library implementation."""
import argparse, math, sys
def sigmoid(x):
    if x>=0:
        z=math.exp(-x);return 1/(1+z)
    z=math.exp(x);return z/(1+z)
def run_demo():
    R=[[.010,.020,.015],[.030,.010,.025],[-.020,.005,.000],[.015,.025,.020],[.000,-.010,.010],[.020,.015,.030]]
    m,n=len(R),3;mu=[sum(r[j] for r in R)/m for j in range(n)]
    cov=[[sum((r[i]-mu[i])*(r[j]-mu[j]) for r in R)/(m-1) for j in range(n)] for i in range(n)]
    def project(v):
     u=sorted(v,reverse=True);cs=0.;rho=0
     for i,value in enumerate(u,1):
      cs+=value
      if value-(cs-1)/i>0:rho=i
     theta=(sum(u[:rho])-1)/rho
     return [max(value-theta,0.) for value in v]
    w=[1/n]*n;gamma,step=8.,.08
    for it in range(1,20001):
     grad=[sum(cov[i][j]*w[j] for j in range(n))-gamma*mu[i] for i in range(n)]
     nw=project([w[i]-step*grad[i] for i in range(n)]);change=math.sqrt(sum((nw[i]-w[i])**2 for i in range(n)));w=nw
     if change<1e-12:break
    ret=sum(w[i]*mu[i] for i in range(n));var=sum(w[i]*cov[i][j]*w[j] for i in range(n) for j in range(n))
    print("means:",mu,"weights:",w,"sum:",sum(w))
    print(f"return={ret:.6%} volatility={math.sqrt(max(0.,var)):.6%} objective={.5*var-gamma*ret:.8f} iterations={it}")
    print("feasible:",abs(sum(w)-1)<1e-8 and min(w)>=-1e-10)
def main():
    argparse.ArgumentParser(description="Day 120: Capstone: Mathematics for Computing").parse_args()
    try:
        print("MATHEMATICS FOR COMPUTING | DAY 120: Capstone: Mathematics for Computing")
        print("="*78);run_demo();return 0
    except (ValueError,ArithmeticError,OverflowError,ZeroDivisionError) as exc:
        print("Calculation error:",exc,file=sys.stderr);return 2
if __name__=="__main__":raise SystemExit(main())
