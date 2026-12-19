"use strict";
/** Day 108: Convex Optimization. Convex sets and functions, global minima, Hessians, projected gradient, feasibility and convergence. */
function sigmoid(x){if(x>=0){const z=Math.exp(-x);return 1/(1+z);}const z=Math.exp(x);return z/(1+z);}
try{console.log("MATHEMATICS FOR COMPUTING | DAY 108: Convex Optimization");console.log("=".repeat(78));
 function project(x,y){x=Math.max(0,x);y=Math.max(0,y);if(x+y<=4)return[x,y];const s=(x+y-4)/2;x=Math.max(0,x-s);y=Math.max(0,y-s);if(x+y>4){if(x>=y)[x,y]=[4,0];else[x,y]=[0,4];}return[x,y];}let[x,y]=[0,0],it=0;for(it=1;it<=1000;it++){const[nx,ny]=project(x-.1*2*(x-4),y-.1*2*(y-3)),d=Math.hypot(nx-x,ny-y);[x,y]=[nx,ny];if(d<1e-12)break;}console.log({x,y,objective:(x-4)**2+(y-3)**2,iterations:it,feasible:x>=0&&y>=0&&x+y<=4+1e-10});
}catch(error){console.error("Calculation error:",error.message);process.exitCode=2;}
