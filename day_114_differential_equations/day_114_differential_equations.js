"use strict";
/** Day 114: Differential Equations. ODEs, initial conditions, separable equations, Euler integration, RK4, truncation error and stability. */
function sigmoid(x){if(x>=0){const z=Math.exp(-x);return 1/(1+z);}const z=Math.exp(x);return z/(1+z);}
try{console.log("MATHEMATICS FOR COMPUTING | DAY 114: Differential Equations");console.log("=".repeat(78));
 const f=(t,y)=>-2*y,rk4=(t,y,h)=>{const k1=f(t,y),k2=f(t+h/2,y+h*k1/2),k3=f(t+h/2,y+h*k2/2),k4=f(t+h,y+h*k3);return y+h*(k1+2*k2+2*k3+k4)/6;};let t=0,y=1;for(let i=0;i<10;i++){y=rk4(t,y,.1);t+=.1;}console.log({rk4:y,exact:Math.exp(-2),error:Math.abs(y-Math.exp(-2))});
}catch(error){console.error("Calculation error:",error.message);process.exitCode=2;}
