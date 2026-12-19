"use strict";
/** Day 115: Mathematical Foundations of Machine Learning. Features, parameterized models, empirical risk, loss gradients, gradient descent, regularization and generalization. */
function sigmoid(x){if(x>=0){const z=Math.exp(-x);return 1/(1+z);}const z=Math.exp(x);return z/(1+z);}
try{console.log("MATHEMATICS FOR COMPUTING | DAY 115: Mathematical Foundations of Machine Learning");console.log("=".repeat(78));
 const x=[1,2,3,4,5],y=[3,5,7,9,11];let w=0,b=0,it=0;for(it=1;it<=5000;it++){let gw=.02*w,gb=0;for(let i=0;i<5;i++){const e=w*x[i]+b-y[i];gw+=2*x[i]*e/5;gb+=2*e/5;}w-=.03*gw;b-=.03*gb;if(Math.hypot(gw,gb)<1e-10)break;}const mse=x.reduce((s,v,i)=>s+(w*v+b-y[i])**2,0)/5;console.log({slope:w,intercept:b,mse,l2:.01*w*w,iterations:it});
}catch(error){console.error("Calculation error:",error.message);process.exitCode=2;}
