import java.util.*;
/** Day 120: Capstone: Mathematics for Computing. Data assumptions, expectation, covariance matrix, quadratic programming, simplex projection, portfolio risk, sensitivity and reproducibility. Java 17 standard-library implementation. */
class Day120Lab {
 static double sigmoid(double x){if(x>=0){double z=Math.exp(-x);return 1/(1+z);}double z=Math.exp(x);return z/(1+z);}
 static double dot(double[]a,double[]b){double s=0;for(int i=0;i<a.length;i++)s+=a[i]*b[i];return s;}
 static double[] mv(double[][]a,double[]x){double[]o=new double[a.length];for(int i=0;i<a.length;i++)o[i]=dot(a[i],x);return o;}
 static double[][] dft(double[]a){int n=a.length;double[][]o=new double[n][2];for(int k=0;k<n;k++)for(int j=0;j<n;j++){double t=2*Math.PI*k*j/n;o[k][0]+=a[j]*Math.cos(t);o[k][1]-=a[j]*Math.sin(t);}return o;}
 static double[] idft(double[][]a){int n=a.length;double[]o=new double[n];for(int j=0;j<n;j++)for(int k=0;k<n;k++)o[j]+=(a[k][0]*Math.cos(2*Math.PI*k*j/n)-a[k][1]*Math.sin(2*Math.PI*k*j/n))/n;return o;}
 static double[] projectSimplex(double[]v){double[]u=v.clone();Arrays.sort(u);for(int i=0;i<u.length/2;i++){double t=u[i];u[i]=u[u.length-1-i];u[u.length-1-i]=t;}double s=0;int rho=0;for(int i=0;i<u.length;i++){s+=u[i];if(u[i]-(s-1)/(i+1)>0)rho=i+1;}s=0;for(int i=0;i<rho;i++)s+=u[i];double theta=(s-1)/rho;for(int i=0;i<v.length;i++)v[i]=Math.max(0,v[i]-theta);return v;}
 static void run(){
  double[][]R={{.010,.020,.015},{.030,.010,.025},{-.020,.005,.000},{.015,.025,.020},{.000,-.010,.010},{.020,.015,.030}};double[]mu=new double[3];for(double[]r:R)for(int j=0;j<3;j++)mu[j]+=r[j]/6;double[][]cov=new double[3][3];for(int i=0;i<3;i++)for(int j=0;j<3;j++)for(double[]r:R)cov[i][j]+=(r[i]-mu[i])*(r[j]-mu[j])/5;double[]w={1./3,1./3,1./3};int it=0;for(it=1;it<=20000;it++){double[]nw=new double[3];for(int i=0;i<3;i++){double g=-8*mu[i];for(int j=0;j<3;j++)g+=cov[i][j]*w[j];nw[i]=w[i]-.08*g;}nw=projectSimplex(nw);double d=0;for(int i=0;i<3;i++)d+=Math.pow(nw[i]-w[i],2);w=nw;if(Math.sqrt(d)<1e-12)break;}double ret=0,var=0,sum=0;for(int i=0;i<3;i++){ret+=w[i]*mu[i];sum+=w[i];for(int j=0;j<3;j++)var+=w[i]*cov[i][j]*w[j];}System.out.println("means="+Arrays.toString(mu)+" weights="+Arrays.toString(w)+" sum="+sum);System.out.printf("return=%.6f volatility=%.6f objective=%.8f iterations=%d%n",ret,Math.sqrt(Math.max(0,var)),.5*var-8*ret,it);
 }
 public static void main(String[]args){try{System.out.println("MATHEMATICS FOR COMPUTING | DAY 120: Capstone: Mathematics for Computing");System.out.println("=".repeat(78));run();}catch(IllegalArgumentException|ArithmeticException e){System.err.println("Calculation error: "+e.getMessage());System.exit(2);}}
}
