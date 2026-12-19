/*
Day 110: Numerical Linear Algebra
Linear systems, SPD matrices, residuals, conjugate-gradient recurrence, stopping tolerance, conditioning and preconditioning.
C++17 standard-library implementation.
Build: g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_110_numerical_linear_algebra.cpp -o math_lab
*/
#include <algorithm>
#include <array>
#include <cmath>
#include <functional>
#include <iomanip>
#include <iostream>
#include <limits>
#include <numeric>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>
#ifndef M_PI
#define M_PI 3.14159265358979323846
#endif
double sigmoid(double x){if(x>=0){double z=std::exp(-x);return 1/(1+z);}double z=std::exp(x);return z/(1+z);}
int main(){try{std::cout<<std::setprecision(12);
using V=std::array<double,2>;auto mv=[](V x){return V{4*x[0]+x[1],x[0]+3*x[1]};};auto dot=[](V a,V b){return a[0]*b[0]+a[1]*b[1];};V b{1,2},x{0,0},r=b,p=b;double rr=dot(r,r);int it=0;for(it=1;it<=10;it++){V ap=mv(p);double den=dot(p,ap);if(den<=0)throw std::runtime_error("matrix not SPD");double alpha=rr/den;for(int i=0;i<2;i++)x[i]+=alpha*p[i];V nr;for(int i=0;i<2;i++)nr[i]=r[i]-alpha*ap[i];double nr2=dot(nr,nr);r=nr;if(std::sqrt(nr2)<1e-12)break;double beta=nr2/rr;for(int i=0;i<2;i++)p[i]=r[i]+beta*p[i];rr=nr2;}V ax=mv(x),res{ax[0]-1,ax[1]-2};std::cout<<"solution=("<<x[0]<<","<<x[1]<<") iterations="<<it<<" residual="<<std::sqrt(dot(res,res))<<'\n';
return 0;}catch(const std::exception&e){std::cerr<<"Calculation error: "<<e.what()<<'\n';return 2;}}
