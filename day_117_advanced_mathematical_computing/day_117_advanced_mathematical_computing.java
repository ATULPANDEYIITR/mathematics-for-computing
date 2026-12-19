import java.util.*;
/** Day 117: Advanced Mathematical Computing. Newton and quasi-Newton methods, distance geometry, tensor shapes, contractions, time complexity, memory complexity and numerical stability. Java 17 standard-library implementation. */
class Day117Lab {
 static double sigmoid(double x){if(x>=0){double z=Math.exp(-x);return 1/(1+z);}double z=Math.exp(x);return z/(1+z);}
 static double dot(double[]a,double[]b){double s=0;for(int i=0;i<a.length;i++)s+=a[i]*b[i];return s;}
 static double[] mv(double[][]a,double[]x){double[]o=new double[a.length];for(int i=0;i<a.length;i++)o[i]=dot(a[i],x);return o;}
 static double[][] dft(double[]a){int n=a.length;double[][]o=new double[n][2];for(int k=0;k<n;k++)for(int j=0;j<n;j++){double t=2*Math.PI*k*j/n;o[k][0]+=a[j]*Math.cos(t);o[k][1]-=a[j]*Math.sin(t);}return o;}
 static double[] idft(double[][]a){int n=a.length;double[]o=new double[n];for(int j=0;j<n;j++)for(int k=0;k<n;k++)o[j]+=(a[k][0]*Math.cos(2*Math.PI*k*j/n)-a[k][1]*Math.sin(2*Math.PI*k*j/n))/n;return o;}
 static double[] projectSimplex(double[]v){double[]u=v.clone();Arrays.sort(u);for(int i=0;i<u.length/2;i++){double t=u[i];u[i]=u[u.length-1-i];u[u.length-1-i]=t;}double s=0;int rho=0;for(int i=0;i<u.length;i++){s+=u[i];if(u[i]-(s-1)/(i+1)>0)rho=i+1;}s=0;for(int i=0;i<rho;i++)s+=u[i];double theta=(s-1)/rho;for(int i=0;i<v.length;i++)v[i]=Math.max(0,v[i]-theta);return v;}
 static void run(){
  double[]g={-6,-4};System.out.println("Newton step="+Arrays.toString(new double[]{-(2*g[0]-g[1])/7,-(-g[0]+4*g[1])/7}));double[][]A={{1,2,3},{4,5,6}},B={{1,0},{0,1},{1,1}},C=new double[2][2];for(int i=0;i<2;i++)for(int j=0;j<2;j++)for(int k=0;k<3;k++)C[i][j]+=A[i][k]*B[k][j];System.out.println("contraction="+Arrays.deepToString(C));for(int n:new int[]{4,16,64,256}){double d=0;for(int i=0;i<n;i++)d+=Math.pow(Math.sin(i+1)-Math.cos(i+1),2);System.out.printf("dimension=%d distance=%.6f bytes=%d%n",n,Math.sqrt(d),n*8);}
 }
 public static void main(String[]args){try{System.out.println("MATHEMATICS FOR COMPUTING | DAY 117: Advanced Mathematical Computing");System.out.println("=".repeat(78));run();}catch(IllegalArgumentException|ArithmeticException e){System.err.println("Calculation error: "+e.getMessage());System.exit(2);}}
}
