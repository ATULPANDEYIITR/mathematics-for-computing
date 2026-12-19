/*
Day 109: Numerical Mathematics
IEEE-754 floating point, machine epsilon, absolute/relative error, conditioning, cancellation, stable algorithms and compensated summation.
C++17 standard-library implementation.
Build: g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_109_numerical_mathematics.cpp -o math_lab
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
std::vector<double>v{1e16};for(int i=0;i<100;i++)v.push_back(1);v.push_back(-1e16);double naive=0,s=0,c=0;for(double x:v)naive+=x;s=0;for(double x:v){double t=s+x;if(std::abs(s)>=std::abs(x))c+=(s-t)+x;else c+=(x-t)+s;s=t;}double a=1e16;std::cout<<"naive="<<naive<<" compensated="<<s+c<<" exact=100\ndirect="<<std::sqrt(a+1)-std::sqrt(a)<<" stable="<<1/(std::sqrt(a+1)+std::sqrt(a))<<" epsilon="<<std::numeric_limits<double>::epsilon()<<'\n';
return 0;}catch(const std::exception&e){std::cerr<<"Calculation error: "<<e.what()<<'\n';return 2;}}
