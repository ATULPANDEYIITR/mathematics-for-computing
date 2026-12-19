import java.util.*;
/** Day 108: Convex Optimization. Convex sets and functions, global minima, Hessians, projected gradient, feasibility and convergence. Java 17 standard-library implementation. */
class Day108Lab {
 static double sigmoid(double x){if(x>=0){double z=Math.exp(-x);return 1/(1+z);}double z=Math.exp(x);return z/(1+z);}
 static double dot(double[]a,double[]b){double s=0;for(int i=0;i<a.length;i++)s+=a[i]*b[i];return s;}
 static double[] mv(double[][]a,double[]x){double[]o=new double[a.length];for(int i=0;i<a.length;i++)o[i]=dot(a[i],x);return o;}
 static double[][] dft(double[]a){int n=a.length;double[][]o=new double[n][2];for(int k=0;k<n;k++)for(int j=0;j<n;j++){double t=2*Math.PI*k*j/n;o[k][0]+=a[j]*Math.cos(t);o[k][1]-=a[j]*Math.sin(t);}return o;}
 static double[] idft(double[][]a){int n=a.length;double[]o=new double[n];for(int j=0;j<n;j++)for(int k=0;k<n;k++)o[j]+=(a[k][0]*Math.cos(2*Math.PI*k*j/n)-a[k][1]*Math.sin(2*Math.PI*k*j/n))/n;return o;}
 static double[] projectSimplex(double[]v){double[]u=v.clone();Arrays.sort(u);for(int i=0;i<u.length/2;i++){double t=u[i];u[i]=u[u.length-1-i];u[u.length-1-i]=t;}double s=0;int rho=0;for(int i=0;i<u.length;i++){s+=u[i];if(u[i]-(s-1)/(i+1)>0)rho=i+1;}s=0;for(int i=0;i<rho;i++)s+=u[i];double theta=(s-1)/rho;for(int i=0;i<v.length;i++)v[i]=Math.max(0,v[i]-theta);return v;}
 static void run(){
  double x=0,y=0;int it=0;for(it=1;it<=1000;it++){double nx=Math.max(0,x-.1*2*(x-4)),ny=Math.max(0,y-.1*2*(y-3));if(nx+ny>4){double s=(nx+ny-4)/2;nx=Math.max(0,nx-s);ny=Math.max(0,ny-s);if(nx+ny>4){if(nx>=ny){nx=4;ny=0;}else{nx=0;ny=4;}}}double delta=Math.hypot(nx-x,ny-y);x=nx;y=ny;if(delta<1e-12)break;}System.out.printf("optimum=(%.8f,%.8f) objective=%.8f iterations=%d%n",x,y,Math.pow(x-4,2)+Math.pow(y-3,2),it);
 }
 public static void main(String[]args){try{System.out.println("MATHEMATICS FOR COMPUTING | DAY 108: Convex Optimization");System.out.println("=".repeat(78));run();}catch(IllegalArgumentException|ArithmeticException e){System.err.println("Calculation error: "+e.getMessage());System.exit(2);}}
}
