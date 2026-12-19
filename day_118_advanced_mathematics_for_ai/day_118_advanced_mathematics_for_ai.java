import java.util.*;
/** Day 118: Advanced Mathematics for AI. Bayesian prior and posterior, conjugacy, entropy, matrix calculus, stochastic gradients and uncertainty calibration. Java 17 standard-library implementation. */
class Day118Lab {
 static double sigmoid(double x){if(x>=0){double z=Math.exp(-x);return 1/(1+z);}double z=Math.exp(x);return z/(1+z);}
 static double dot(double[]a,double[]b){double s=0;for(int i=0;i<a.length;i++)s+=a[i]*b[i];return s;}
 static double[] mv(double[][]a,double[]x){double[]o=new double[a.length];for(int i=0;i<a.length;i++)o[i]=dot(a[i],x);return o;}
 static double[][] dft(double[]a){int n=a.length;double[][]o=new double[n][2];for(int k=0;k<n;k++)for(int j=0;j<n;j++){double t=2*Math.PI*k*j/n;o[k][0]+=a[j]*Math.cos(t);o[k][1]-=a[j]*Math.sin(t);}return o;}
 static double[] idft(double[][]a){int n=a.length;double[]o=new double[n];for(int j=0;j<n;j++)for(int k=0;k<n;k++)o[j]+=(a[k][0]*Math.cos(2*Math.PI*k*j/n)-a[k][1]*Math.sin(2*Math.PI*k*j/n))/n;return o;}
 static double[] projectSimplex(double[]v){double[]u=v.clone();Arrays.sort(u);for(int i=0;i<u.length/2;i++){double t=u[i];u[i]=u[u.length-1-i];u[u.length-1-i]=t;}double s=0;int rho=0;for(int i=0;i<u.length;i++){s+=u[i];if(u[i]-(s-1)/(i+1)>0)rho=i+1;}s=0;for(int i=0;i<rho;i++)s+=u[i];double theta=(s-1)/rho;for(int i=0;i<v.length;i++)v[i]=Math.max(0,v[i]-theta);return v;}
 static void run(){
  double p=10./14,entropy=-(p*Math.log(p)/Math.log(2)+(1-p)*Math.log(1-p)/Math.log(2));double[][]X={{1,0},{1,1},{1,2}};double[]r={-1,-2,-2.5},g={0,0},bg={0,0};for(int j=0;j<2;j++){for(int i=0;i<3;i++)g[j]+=X[i][j]*r[i];for(int i:new int[]{0,2})bg[j]+=X[i][j]*r[i]/2;}System.out.printf("Beta(10,4) posterior mean=%.6f entropy=%.6f bits%n",p,entropy);System.out.println("full gradient="+Arrays.toString(g)+" minibatch="+Arrays.toString(bg));
 }
 public static void main(String[]args){try{System.out.println("MATHEMATICS FOR COMPUTING | DAY 118: Advanced Mathematics for AI");System.out.println("=".repeat(78));run();}catch(IllegalArgumentException|ArithmeticException e){System.err.println("Calculation error: "+e.getMessage());System.exit(2);}}
}
