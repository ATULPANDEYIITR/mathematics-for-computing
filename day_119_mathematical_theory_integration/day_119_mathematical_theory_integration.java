import java.util.*;
/** Day 119: Mathematical Theory Integration. Discrete graph representation, empirical probability, mean, variance, covariance, eigenvalues, gradients and optimization. Java 17 standard-library implementation. */
class Day119Lab {
 static double sigmoid(double x){if(x>=0){double z=Math.exp(-x);return 1/(1+z);}double z=Math.exp(x);return z/(1+z);}
 static double dot(double[]a,double[]b){double s=0;for(int i=0;i<a.length;i++)s+=a[i]*b[i];return s;}
 static double[] mv(double[][]a,double[]x){double[]o=new double[a.length];for(int i=0;i<a.length;i++)o[i]=dot(a[i],x);return o;}
 static double[][] dft(double[]a){int n=a.length;double[][]o=new double[n][2];for(int k=0;k<n;k++)for(int j=0;j<n;j++){double t=2*Math.PI*k*j/n;o[k][0]+=a[j]*Math.cos(t);o[k][1]-=a[j]*Math.sin(t);}return o;}
 static double[] idft(double[][]a){int n=a.length;double[]o=new double[n];for(int j=0;j<n;j++)for(int k=0;k<n;k++)o[j]+=(a[k][0]*Math.cos(2*Math.PI*k*j/n)-a[k][1]*Math.sin(2*Math.PI*k*j/n))/n;return o;}
 static double[] projectSimplex(double[]v){double[]u=v.clone();Arrays.sort(u);for(int i=0;i<u.length/2;i++){double t=u[i];u[i]=u[u.length-1-i];u[u.length-1-i]=t;}double s=0;int rho=0;for(int i=0;i<u.length;i++){s+=u[i];if(u[i]-(s-1)/(i+1)>0)rho=i+1;}s=0;for(int i=0;i<rho;i++)s+=u[i];double theta=(s-1)/rho;for(int i=0;i<v.length;i++)v[i]=Math.max(0,v[i]-theta);return v;}
 static void run(){
  double[][]p={{1,2},{2,3},{3,5},{4,4},{5,7}};double mx=0,my=0;for(double[]r:p){mx+=r[0]/5;my+=r[1]/5;}double vx=0,vy=0,c=0;for(double[]r:p){vx+=Math.pow(r[0]-mx,2)/4;vy+=Math.pow(r[1]-my,2)/4;c+=(r[0]-mx)*(r[1]-my)/4;}double tr=vx+vy,det=vx*vy-c*c,disc=Math.sqrt(Math.max(0,tr*tr-4*det)),l1=(tr+disc)/2,l2=(tr-disc)/2,slope=c/vx;System.out.printf("mean=(%.4f,%.4f) variances=(%.4f,%.4f) covariance=%.4f%n",mx,my,vx,vy,c);System.out.printf("eigenvalues=(%.6f,%.6f) principalShare=%.4f regressionSlope=%.4f%n",l1,l2,l1/tr,slope);
 }
 public static void main(String[]args){try{System.out.println("MATHEMATICS FOR COMPUTING | DAY 119: Mathematical Theory Integration");System.out.println("=".repeat(78));run();}catch(IllegalArgumentException|ArithmeticException e){System.err.println("Calculation error: "+e.getMessage());System.exit(2);}}
}
