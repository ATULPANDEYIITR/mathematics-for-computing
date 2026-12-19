"use strict";
/** Day 116: Mathematical Foundations of Deep Learning. Tensor shapes, affine layers, sigmoid activation, computational graphs, chain rule, gradients and backpropagation. */
function sigmoid(x){if(x>=0){const z=Math.exp(-x);return 1/(1+z);}const z=Math.exp(x);return z/(1+z);}
try{console.log("MATHEMATICS FOR COMPUTING | DAY 116: Mathematical Foundations of Deep Learning");console.log("=".repeat(78));
 const sig=x=>1/(1+Math.exp(-x)),x=[.6,-.2],target=.8,w1=[[.4,-.3],[-.1,.2]],b1=[.1,0],w2=[.7,-.5];let b2=.05;const a=w1.map((r,j)=>sig(r.reduce((s,v,i)=>s+v*x[i],b1[j]))),out=sig(w2.reduce((s,v,i)=>s+v*a[i],b2)),loss=(out-target)**2,d2=2*(out-target)*out*(1-out),gw2=a.map(v=>d2*v),d1=w2.map((v,j)=>d2*v*a[j]*(1-a[j])),gw1=w1.map((r,j)=>r.map((v,i)=>d1[j]*x[i]));console.log({hidden:a,output:out,target,loss,outputGradients:gw2,hiddenGradients:gw1});
}catch(error){console.error("Calculation error:",error.message);process.exitCode=2;}
