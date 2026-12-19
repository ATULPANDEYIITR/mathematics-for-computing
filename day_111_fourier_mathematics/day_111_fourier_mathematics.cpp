/*
Day 111: Fourier Mathematics
Periodic functions, orthogonality, Fourier coefficients, harmonics, truncation, convergence and Gibbs phenomenon.
C++17 standard-library implementation.
Build: g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_111_fourier_mathematics.cpp -o math_lab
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
for(int n:{1,3,10,50}){double x=M_PI/4,s=0;for(int k=0;k<n;k++)s+=std::sin((2*k+1)*x)/(2*k+1);std::cout<<"harmonics="<<n<<" approximation="<<4/M_PI*s<<'\n';}std::cout<<"Target=1; Gibbs overshoot near jumps.\n";
return 0;}catch(const std::exception&e){std::cerr<<"Calculation error: "<<e.what()<<'\n';return 2;}}
