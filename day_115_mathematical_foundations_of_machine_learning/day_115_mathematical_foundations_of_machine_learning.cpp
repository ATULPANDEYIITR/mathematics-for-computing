/*
Day 115: Mathematical Foundations of Machine Learning
Features, parameterized models, empirical risk, loss gradients, gradient descent, regularization and generalization.
C++17 standard-library implementation.
Build: g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_115_mathematical_foundations_of_machine_learning.cpp -o math_lab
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
double x[]={1,2,3,4,5},y[]={3,5,7,9,11},w=0,b=0;int it=0;for(it=1;it<=5000;it++){double gw=.02*w,gb=0;for(int i=0;i<5;i++){double e=w*x[i]+b-y[i];gw+=2*x[i]*e/5;gb+=2*e/5;}w-=.03*gw;b-=.03*gb;if(std::hypot(gw,gb)<1e-10)break;}double mse=0;for(int i=0;i<5;i++)mse+=std::pow(w*x[i]+b-y[i],2)/5;std::cout<<"slope="<<w<<" intercept="<<b<<" MSE="<<mse<<" epochs="<<it<<'\n';
return 0;}catch(const std::exception&e){std::cerr<<"Calculation error: "<<e.what()<<'\n';return 2;}}
