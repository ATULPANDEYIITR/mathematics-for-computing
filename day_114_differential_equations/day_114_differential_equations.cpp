/*
Day 114: Differential Equations
ODEs, initial conditions, separable equations, Euler integration, RK4, truncation error and stability.
C++17 standard-library implementation.
Build: g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_114_differential_equations.cpp -o math_lab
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
double y=1,t=0,h=.1;for(int i=0;i<10;i++){double k1=-2*y,k2=-2*(y+h*k1/2),k3=-2*(y+h*k2/2),k4=-2*(y+h*k3);y+=h*(k1+2*k2+2*k3+k4)/6;t+=h;}std::cout<<"RK4="<<y<<" exact="<<std::exp(-2)<<" error="<<std::abs(y-std::exp(-2))<<'\n';
return 0;}catch(const std::exception&e){std::cerr<<"Calculation error: "<<e.what()<<'\n';return 2;}}
