import java.util.*;
/** Day 110: Numerical Linear Algebra. Linear systems, SPD matrices, residuals, conjugate-gradient recurrence, stopping tolerance, conditioning and preconditioning. Java 17 standard-library implementation. */
class Day110Lab {
 static double sigmoid(double x){if(x>=0){double z=Math.exp(-x);return 1/(1+z);}double z=Math.exp(x);return z/(1+z);}
 static double dot(double[]a,double[]b){double s=0;for(int i=0;i<a.length;i++)s+=a[i]*b[i];return s;}
 static double[] mv(double[][]a,double[]x){double[]o=new double[a.length];for(int i=0;i<a.length;i++)o[i]=dot(a[i],x);return o;}
 static double[][] dft(double[]a){int n=a.length;double[][]o=new double[n][2];for(int k=0;k<n;k++)for(int j=0;j<n;j++){double t=2*Math.PI*k*j/n;o[k][0]+=a[j]*Math.cos(t);o[k][1]-=a[j]*Math.sin(t);}return o;}
 static double[] idft(double[][]a){int n=a.length;double[]o=new double[n];for(int j=0;j<n;j++)for(int k=0;k<n;k++)o[j]+=(a[k][0]*Math.cos(2*Math.PI*k*j/n)-a[k][1]*Math.sin(2*Math.PI*k*j/n))/n;return o;}
 static double[] projectSimplex(double[]v){double[]u=v.clone();Arrays.sort(u);for(int i=0;i<u.length/2;i++){double t=u[i];u[i]=u[u.length-1-i];u[u.length-1-i]=t;}double s=0;int rho=0;for(int i=0;i<u.length;i++){s+=u[i];if(u[i]-(s-1)/(i+1)>0)rho=i+1;}s=0;for(int i=0;i<rho;i++)s+=u[i];double theta=(s-1)/rho;for(int i=0;i<v.length;i++)v[i]=Math.max(0,v[i]-theta);return v;}
 static void run(){
  double[][]A={{4,1},{1,3}};double[]b={1,2},x={0,0},r={1,2},p={1,2};double rr=dot(r,r);int it=0;for(it=1;it<=10;it++){double[]ap=mv(A,p);double den=dot(p,ap);if(den<=0)throw new ArithmeticException("Matrix not SPD");double alpha=rr/den;for(int i=0;i<2;i++)x[i]+=alpha*p[i];double[]nr=new double[2];for(int i=0;i<2;i++)nr[i]=r[i]-alpha*ap[i];double nr2=dot(nr,nr);r=nr;if(Math.sqrt(nr2)<1e-12)break;double beta=nr2/rr;for(int i=0;i<2;i++)p[i]=r[i]+beta*p[i];rr=nr2;}double[]res=mv(A,x);for(int i=0;i<2;i++)res[i]-=b[i];System.out.println("solution="+Arrays.toString(x)+" iterations="+it+" residual="+Math.sqrt(dot(res,res)));
 }
 public static void main(String[]args){try{System.out.println("MATHEMATICS FOR COMPUTING | DAY 110: Numerical Linear Algebra");System.out.println("=".repeat(78));run();}catch(IllegalArgumentException|ArithmeticException e){System.err.println("Calculation error: "+e.getMessage());System.exit(2);}}
}
