/*
Day 120: Capstone: Mathematics for Computing
Data assumptions, expectation, covariance matrix, quadratic programming, simplex projection, portfolio risk, sensitivity and reproducibility.
C++17 standard-library implementation.
Build: g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_120_capstone_mathematics_for_computing.cpp -o math_lab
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
double R[6][3]={{.010,.020,.015},{.030,.010,.025},{-.020,.005,.000},{.015,.025,.020},{.000,-.010,.010},{.020,.015,.030}},mu[3]={},cov[3][3]={};for(int i=0;i<6;i++)for(int j=0;j<3;j++)mu[j]+=R[i][j]/6;for(int i=0;i<3;i++)for(int j=0;j<3;j++)for(int k=0;k<6;k++)cov[i][j]+=(R[k][i]-mu[i])*(R[k][j]-mu[j])/5;auto project=[](std::array<double,3>v){auto u=v;std::sort(u.begin(),u.end(),std::greater<double>());double s=0;int rho=0;for(int i=0;i<3;i++){s+=u[i];if(u[i]-(s-1)/(i+1)>0)rho=i+1;}s=0;for(int i=0;i<rho;i++)s+=u[i];double th=(s-1)/rho;for(double&z:v)z=std::max(0.0,z-th);return v;};std::array<double,3>w{1./3,1./3,1./3};int it=0;for(it=1;it<=20000;it++){std::array<double,3>nw{};double delta=0;for(int i=0;i<3;i++){double g=-8*mu[i];for(int j=0;j<3;j++)g+=cov[i][j]*w[j];nw[i]=w[i]-.08*g;}nw=project(nw);for(int i=0;i<3;i++)delta+=std::pow(nw[i]-w[i],2);w=nw;if(std::sqrt(delta)<1e-12)break;}double ret=0,var=0,sum=0;for(int i=0;i<3;i++){ret+=w[i]*mu[i];sum+=w[i];for(int j=0;j<3;j++)var+=w[i]*cov[i][j]*w[j];}std::cout<<"means=("<<mu[0]<<","<<mu[1]<<","<<mu[2]<<") weights=("<<w[0]<<","<<w[1]<<","<<w[2]<<") sum="<<sum<<"\nreturn="<<ret<<" volatility="<<std::sqrt(std::max(0.0,var))<<" objective="<<.5*var-8*ret<<" iterations="<<it<<'\n';
return 0;}catch(const std::exception&e){std::cerr<<"Calculation error: "<<e.what()<<'\n';return 2;}}
