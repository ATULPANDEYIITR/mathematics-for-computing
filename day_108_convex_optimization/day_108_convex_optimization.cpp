/*
Day 108: Convex Optimization
Convex sets and functions, global minima, Hessians, projected gradient, feasibility and convergence.
C++17 standard-library implementation.
Build: g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_108_convex_optimization.cpp -o math_lab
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
auto project=[](double x,double y){x=std::max(0.0,x);y=std::max(0.0,y);if(x+y<=4)return std::pair<double,double>{x,y};double s=(x+y-4)/2;x=std::max(0.0,x-s);y=std::max(0.0,y-s);if(x+y>4){if(x>=y){x=4;y=0;}else{x=0;y=4;}}return std::pair<double,double>{x,y};};double x=0,y=0;int it=0;for(it=1;it<=1000;it++){auto[nx,ny]=project(x-.1*2*(x-4),y-.1*2*(y-3));double change=std::hypot(nx-x,ny-y);x=nx;y=ny;if(change<1e-12)break;}std::cout<<"optimum=("<<x<<","<<y<<") objective="<<std::pow(x-4,2)+std::pow(y-3,2)<<" iterations="<<it<<'\n';
return 0;}catch(const std::exception&e){std::cerr<<"Calculation error: "<<e.what()<<'\n';return 2;}}
