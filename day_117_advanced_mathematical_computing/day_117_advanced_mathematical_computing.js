"use strict";
/** Day 117: Advanced Mathematical Computing. Newton and quasi-Newton methods, distance geometry, tensor shapes, contractions, time complexity, memory complexity and numerical stability. */
function sigmoid(x){if(x>=0){const z=Math.exp(-x);return 1/(1+z);}const z=Math.exp(x);return z/(1+z);}
try{console.log("MATHEMATICS FOR COMPUTING | DAY 117: Advanced Mathematical Computing");console.log("=".repeat(78));
 const g=[-6,-4],det=7;console.log("Newton step",[-(2*g[0]-g[1])/det,-(-g[0]+4*g[1])/det]);const A=[[1,2,3],[4,5,6]],B=[[1,0],[0,1],[1,1]],C=A.map(r=>[0,1].map(j=>r.reduce((s,v,k)=>s+v*B[k][j],0)));console.log("tensor contraction",C);for(const n of [4,16,64,256]){let d=0;for(let i=0;i<n;i++)d+=(Math.sin(i+1)-Math.cos(i+1))**2;console.log({dimension:n,distance:Math.sqrt(d),bytes:n*8});}console.log("dense multiplication O(n^3); storage O(n^2).");
}catch(error){console.error("Calculation error:",error.message);process.exitCode=2;}
