/*
Day 113: Complex Analysis for Computing
Cartesian/polar forms, conjugates, modulus, Euler formula, roots of unity, complex differentiability and Cauchy-Riemann equations.
C++17 standard-library implementation.
Build: g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_113_complex_analysis_for_computing.cpp -o math_lab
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
double x=1,y=2,ux=2*x,uy=-2*y,vx=2*y,vy=2*x;std::cout<<"z^2=("<<x*x-y*y<<","<<2*x*y<<") modulus="<<std::hypot(x,y)<<"\nEuler residual="<<std::cos(M_PI)+1<<","<<std::sin(M_PI)<<"\nCauchy-Riemann="<<(std::abs(ux-vy)<1e-12&&std::abs(uy+vx)<1e-12)<<" derivative=(2,4)\n";
return 0;}catch(const std::exception&e){std::cerr<<"Calculation error: "<<e.what()<<'\n';return 2;}}
