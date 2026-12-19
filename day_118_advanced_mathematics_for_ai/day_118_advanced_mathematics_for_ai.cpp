/*
Day 118: Advanced Mathematics for AI
Bayesian prior and posterior, conjugacy, entropy, matrix calculus, stochastic gradients and uncertainty calibration.
C++17 standard-library implementation.
Build: g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_118_advanced_mathematics_for_ai.cpp -o math_lab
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
double p=10./14,entropy=-(p*std::log2(p)+(1-p)*std::log2(1-p));double X[3][2]={{1,0},{1,1},{1,2}},y[]={1,2,2.5},r[]={-1,-2,-2.5},g[2]={},bg[2]={};for(int j=0;j<2;j++){for(int i=0;i<3;i++)g[j]+=X[i][j]*r[i];for(int i:{0,2})bg[j]+=X[i][j]*r[i]/2;}std::cout<<"Beta(10,4) posterior mean="<<p<<" entropy="<<entropy<<" bits\nfull gradient=("<<g[0]<<","<<g[1]<<") minibatch=("<<bg[0]<<","<<bg[1]<<")\n";
return 0;}catch(const std::exception&e){std::cerr<<"Calculation error: "<<e.what()<<'\n';return 2;}}
