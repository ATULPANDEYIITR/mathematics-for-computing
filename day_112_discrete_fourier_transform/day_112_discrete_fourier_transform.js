"use strict";
/** Day 112: Discrete Fourier Transform. Sampling, complex coefficients, frequency bins, inverse DFT, circular convolution and FFT complexity. */
function sigmoid(x){if(x>=0){const z=Math.exp(-x);return 1/(1+z);}const z=Math.exp(x);return z/(1+z);}
try{console.log("MATHEMATICS FOR COMPUTING | DAY 112: Discrete Fourier Transform");console.log("=".repeat(78));
 const x=[1,2,0,0],h=[1,1,0,0],n=4;function dft(a){return Array.from({length:n},(_,k)=>{let re=0,im=0;for(let j=0;j<n;j++){const t=2*Math.PI*k*j/n;re+=a[j]*Math.cos(t);im-=a[j]*Math.sin(t);}return[re,im];});}function idft(a){return Array.from({length:n},(_,j)=>a.reduce((s,z,k)=>s+(z[0]*Math.cos(2*Math.PI*k*j/n)-z[1]*Math.sin(2*Math.PI*k*j/n))/n,0));}const X=dft(x),H=dft(h),P=X.map((z,i)=>[z[0]*H[i][0]-z[1]*H[i][1],z[0]*H[i][1]+z[1]*H[i][0]]),direct=Array.from({length:n},(_,k)=>x.reduce((s,v,j)=>s+v*h[(k-j+n)%n],0));console.log({spectrum:X,reconstruction:idft(X),viaDFT:idft(P),directCircular:direct});
}catch(error){console.error("Calculation error:",error.message);process.exitCode=2;}
