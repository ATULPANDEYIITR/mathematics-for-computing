/*
Day 112: Discrete Fourier Transform
Sampling, complex coefficients, frequency bins, inverse DFT, circular convolution and FFT complexity.
C++17 standard-library implementation.
Build: g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_112_discrete_fourier_transform.cpp -o math_lab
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
struct C{double r=0,i=0;};auto transform=[](std::vector<double>a){int n=a.size();std::vector<C>o(n);for(int k=0;k<n;k++)for(int j=0;j<n;j++){double t=2*M_PI*k*j/n;o[k].r+=a[j]*std::cos(t);o[k].i-=a[j]*std::sin(t);}return o;};auto inverse=[](std::vector<C>a){int n=a.size();std::vector<double>o(n);for(int j=0;j<n;j++)for(int k=0;k<n;k++)o[j]+=(a[k].r*std::cos(2*M_PI*k*j/n)-a[k].i*std::sin(2*M_PI*k*j/n))/n;return o;};std::vector<double>x{1,2,0,0},h{1,1,0,0};auto X=transform(x),H=transform(h);std::vector<C>P(4);for(int i=0;i<4;i++)P[i]={X[i].r*H[i].r-X[i].i*H[i].i,X[i].r*H[i].i+X[i].i*H[i].r};auto z=inverse(P);std::cout<<"DFT: ";for(auto a:X)std::cout<<"("<<a.r<<","<<a.i<<") ";std::cout<<"\nconvolution: ";for(double a:z)std::cout<<a<<" ";std::cout<<'\n';
return 0;}catch(const std::exception&e){std::cerr<<"Calculation error: "<<e.what()<<'\n';return 2;}}
