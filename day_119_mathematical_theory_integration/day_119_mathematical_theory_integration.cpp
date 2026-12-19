/*
Day 119: Mathematical Theory Integration
Discrete graph representation, empirical probability, mean, variance, covariance, eigenvalues, gradients and optimization.
C++17 standard-library implementation.
Build: g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_119_mathematical_theory_integration.cpp -o math_lab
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
double p[5][2]={{1,2},{2,3},{3,5},{4,4},{5,7}},mx=0,my=0;for(auto&r:p){mx+=r[0]/5;my+=r[1]/5;}double vx=0,vy=0,c=0;for(auto&r:p){vx+=std::pow(r[0]-mx,2)/4;vy+=std::pow(r[1]-my,2)/4;c+=(r[0]-mx)*(r[1]-my)/4;}double tr=vx+vy,det=vx*vy-c*c,disc=std::sqrt(std::max(0.0,tr*tr-4*det)),l1=(tr+disc)/2,l2=(tr-disc)/2,slope=c/vx;std::cout<<"mean=("<<mx<<","<<my<<") variance=("<<vx<<","<<vy<<") covariance="<<c<<"\neigenvalues=("<<l1<<","<<l2<<") share="<<l1/tr<<"\nregression slope="<<slope<<" intercept="<<my-slope*mx<<'\n';
return 0;}catch(const std::exception&e){std::cerr<<"Calculation error: "<<e.what()<<'\n';return 2;}}
