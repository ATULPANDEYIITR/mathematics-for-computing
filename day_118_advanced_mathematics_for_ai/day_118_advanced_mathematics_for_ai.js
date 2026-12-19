"use strict";
/** Day 118: Advanced Mathematics for AI. Bayesian prior and posterior, conjugacy, entropy, matrix calculus, stochastic gradients and uncertainty calibration. */
function sigmoid(x){if(x>=0){const z=Math.exp(-x);return 1/(1+z);}const z=Math.exp(x);return z/(1+z);}
try{console.log("MATHEMATICS FOR COMPUTING | DAY 118: Advanced Mathematics for AI");console.log("=".repeat(78));
 const p=10/14,entropy=-(p*Math.log2(p)+(1-p)*Math.log2(1-p)),X=[[1,0],[1,1],[1,2]],y=[1,2,2.5],r=X.map((row,i)=>row[0]*0+row[1]*0-y[i]),g=[0,0],bg=[0,0];for(let j=0;j<2;j++){for(let i=0;i<3;i++)g[j]+=X[i][j]*r[i];for(const i of [0,2])bg[j]+=X[i][j]*r[i]/2;}console.log({posteriorBeta:[10,4],mean:p,entropyBits:entropy,fullGradient:g,minibatchGradient:bg,updated:[-.1*bg[0],-.1*bg[1]]});
}catch(error){console.error("Calculation error:",error.message);process.exitCode=2;}
