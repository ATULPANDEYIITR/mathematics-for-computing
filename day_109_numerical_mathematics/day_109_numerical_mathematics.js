"use strict";
/** Day 109: Numerical Mathematics. IEEE-754 floating point, machine epsilon, absolute/relative error, conditioning, cancellation, stable algorithms and compensated summation. */
function sigmoid(x){if(x>=0){const z=Math.exp(-x);return 1/(1+z);}const z=Math.exp(x);return z/(1+z);}
try{console.log("MATHEMATICS FOR COMPUTING | DAY 109: Numerical Mathematics");console.log("=".repeat(78));
 const v=[1e16,...Array(100).fill(1),-1e16],naive=v.reduce((a,b)=>a+b,0);let s=0,c=0;for(const x of v){const t=s+x;if(Math.abs(s)>=Math.abs(x))c+=(s-t)+x;else c+=(x-t)+s;s=t;}const a=1e16;console.log({naive,compensated:s+c,exact:100,direct:Math.sqrt(a+1)-Math.sqrt(a),stable:1/(Math.sqrt(a+1)+Math.sqrt(a)),epsilon:Number.EPSILON});
}catch(error){console.error("Calculation error:",error.message);process.exitCode=2;}
