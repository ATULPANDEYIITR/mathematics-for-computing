"use strict";
/** Day 110: Numerical Linear Algebra. Linear systems, SPD matrices, residuals, conjugate-gradient recurrence, stopping tolerance, conditioning and preconditioning. */
function sigmoid(x){if(x>=0){const z=Math.exp(-x);return 1/(1+z);}const z=Math.exp(x);return z/(1+z);}
try{console.log("MATHEMATICS FOR COMPUTING | DAY 110: Numerical Linear Algebra");console.log("=".repeat(78));
 const A=[[4,1],[1,3]],b=[1,2],dot=(u,v)=>u.reduce((s,x,i)=>s+x*v[i],0),mv=v=>A.map(r=>dot(r,v));let x=[0,0],r=b.slice(),p=r.slice(),rr=dot(r,r),it=0;for(it=1;it<=10;it++){const ap=mv(p),den=dot(p,ap);if(den<=0)throw Error("Matrix not SPD");const a=rr/den;x=x.map((v,i)=>v+a*p[i]);const nr=r.map((v,i)=>v-a*ap[i]),nr2=dot(nr,nr);r=nr;if(Math.sqrt(nr2)<1e-12)break;const beta=nr2/rr;p=r.map((v,i)=>v+beta*p[i]);rr=nr2;}const res=mv(x).map((v,i)=>v-b[i]);console.log({solution:x,iterations:it,residual:Math.sqrt(dot(res,res)),exact:[1/11,7/11]});
}catch(error){console.error("Calculation error:",error.message);process.exitCode=2;}
