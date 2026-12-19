/*
Day 117: Advanced Mathematical Computing
Newton and quasi-Newton methods, distance geometry, tensor shapes, contractions, time complexity, memory complexity and numerical stability.
C++17 standard-library implementation.
Build: g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_117_advanced_mathematical_computing.cpp -o math_lab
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
double g1=-6,g2=-4;std::cout<<"Newton step=("<<-(2*g1-g2)/7<<","<<-(-g1+4*g2)/7<<")\n";double A[2][3]={{1,2,3},{4,5,6}},B[3][2]={{1,0},{0,1},{1,1}},C[2][2]{};for(int i=0;i<2;i++)for(int j=0;j<2;j++)for(int k=0;k<3;k++)C[i][j]+=A[i][k]*B[k][j];std::cout<<"contraction=[["<<C[0][0]<<","<<C[0][1]<<"],["<<C[1][0]<<","<<C[1][1]<<"]]\n";for(int n:{4,16,64,256}){double d=0;for(int i=0;i<n;i++)d+=std::pow(std::sin(i+1)-std::cos(i+1),2);std::cout<<"dimension="<<n<<" distance="<<std::sqrt(d)<<" bytes="<<n*8<<'\n';}
return 0;}catch(const std::exception&e){std::cerr<<"Calculation error: "<<e.what()<<'\n';return 2;}}
