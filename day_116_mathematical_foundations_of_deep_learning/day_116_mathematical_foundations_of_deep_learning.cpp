/*
Day 116: Mathematical Foundations of Deep Learning
Tensor shapes, affine layers, sigmoid activation, computational graphs, chain rule, gradients and backpropagation.
C++17 standard-library implementation.
Build: g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_116_mathematical_foundations_of_deep_learning.cpp -o math_lab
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
double x[]={.6,-.2},w1[2][2]={{.4,-.3},{-.1,.2}},b1[]={.1,0},w2[]={.7,-.5},b2=.05,target=.8,a[2];for(int j=0;j<2;j++)a[j]=sigmoid(w1[j][0]*x[0]+w1[j][1]*x[1]+b1[j]);double out=sigmoid(w2[0]*a[0]+w2[1]*a[1]+b2),loss=std::pow(out-target,2),d2=2*(out-target)*out*(1-out),d1[2];for(int j=0;j<2;j++)d1[j]=d2*w2[j]*a[j]*(1-a[j]);std::cout<<"hidden=("<<a[0]<<","<<a[1]<<") output="<<out<<" loss="<<loss<<"\noutput gradients=("<<d2*a[0]<<","<<d2*a[1]<<") hidden deltas=("<<d1[0]<<","<<d1[1]<<")\n";
return 0;}catch(const std::exception&e){std::cerr<<"Calculation error: "<<e.what()<<'\n';return 2;}}
