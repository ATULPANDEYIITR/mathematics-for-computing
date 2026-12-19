import java.util.*;
/** Day 109: Numerical Mathematics. IEEE-754 floating point, machine epsilon, absolute/relative error, conditioning, cancellation, stable algorithms and compensated summation. Java 17 standard-library implementation. */
class Day109Lab {
 static double sigmoid(double x){if(x>=0){double z=Math.exp(-x);return 1/(1+z);}double z=Math.exp(x);return z/(1+z);}
 static double dot(double[]a,double[]b){double s=0;for(int i=0;i<a.length;i++)s+=a[i]*b[i];return s;}
 static double[] mv(double[][]a,double[]x){double[]o=new double[a.length];for(int i=0;i<a.length;i++)o[i]=dot(a[i],x);return o;}
 static double[][] dft(double[]a){int n=a.length;double[][]o=new double[n][2];for(int k=0;k<n;k++)for(int j=0;j<n;j++){double t=2*Math.PI*k*j/n;o[k][0]+=a[j]*Math.cos(t);o[k][1]-=a[j]*Math.sin(t);}return o;}
 static double[] idft(double[][]a){int n=a.length;double[]o=new double[n];for(int j=0;j<n;j++)for(int k=0;k<n;k++)o[j]+=(a[k][0]*Math.cos(2*Math.PI*k*j/n)-a[k][1]*Math.sin(2*Math.PI*k*j/n))/n;return o;}
 static double[] projectSimplex(double[]v){double[]u=v.clone();Arrays.sort(u);for(int i=0;i<u.length/2;i++){double t=u[i];u[i]=u[u.length-1-i];u[u.length-1-i]=t;}double s=0;int rho=0;for(int i=0;i<u.length;i++){s+=u[i];if(u[i]-(s-1)/(i+1)>0)rho=i+1;}s=0;for(int i=0;i<rho;i++)s+=u[i];double theta=(s-1)/rho;for(int i=0;i<v.length;i++)v[i]=Math.max(0,v[i]-theta);return v;}
 static void run(){
  double[]v=new double[102];v[0]=1e16;Arrays.fill(v,1,101,1.);v[101]=-1e16;double naive=0;for(double z:v)naive+=z;double s=0,c=0;for(double z:v){double t=s+z;if(Math.abs(s)>=Math.abs(z))c+=(s-t)+z;else c+=(z-t)+s;s=t;}double a=1e16;System.out.printf("naive=%.1f compensated=%.1f exact=100%ndirect=%.17g stable=%.17g epsilon=%.17g%n",naive,s+c,Math.sqrt(a+1)-Math.sqrt(a),1/(Math.sqrt(a+1)+Math.sqrt(a)),Math.ulp(1.));
 }
 public static void main(String[]args){try{System.out.println("MATHEMATICS FOR COMPUTING | DAY 109: Numerical Mathematics");System.out.println("=".repeat(78));run();}catch(IllegalArgumentException|ArithmeticException e){System.err.println("Calculation error: "+e.getMessage());System.exit(2);}}
}
