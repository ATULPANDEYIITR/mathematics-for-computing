import java.util.*;
/** Day 116: Mathematical Foundations of Deep Learning. Tensor shapes, affine layers, sigmoid activation, computational graphs, chain rule, gradients and backpropagation. Java 17 standard-library implementation. */
class Day116Lab {
 static double sigmoid(double x){if(x>=0){double z=Math.exp(-x);return 1/(1+z);}double z=Math.exp(x);return z/(1+z);}
 static double dot(double[]a,double[]b){double s=0;for(int i=0;i<a.length;i++)s+=a[i]*b[i];return s;}
 static double[] mv(double[][]a,double[]x){double[]o=new double[a.length];for(int i=0;i<a.length;i++)o[i]=dot(a[i],x);return o;}
 static double[][] dft(double[]a){int n=a.length;double[][]o=new double[n][2];for(int k=0;k<n;k++)for(int j=0;j<n;j++){double t=2*Math.PI*k*j/n;o[k][0]+=a[j]*Math.cos(t);o[k][1]-=a[j]*Math.sin(t);}return o;}
 static double[] idft(double[][]a){int n=a.length;double[]o=new double[n];for(int j=0;j<n;j++)for(int k=0;k<n;k++)o[j]+=(a[k][0]*Math.cos(2*Math.PI*k*j/n)-a[k][1]*Math.sin(2*Math.PI*k*j/n))/n;return o;}
 static double[] projectSimplex(double[]v){double[]u=v.clone();Arrays.sort(u);for(int i=0;i<u.length/2;i++){double t=u[i];u[i]=u[u.length-1-i];u[u.length-1-i]=t;}double s=0;int rho=0;for(int i=0;i<u.length;i++){s+=u[i];if(u[i]-(s-1)/(i+1)>0)rho=i+1;}s=0;for(int i=0;i<rho;i++)s+=u[i];double theta=(s-1)/rho;for(int i=0;i<v.length;i++)v[i]=Math.max(0,v[i]-theta);return v;}
 static void run(){
  double[]x={.6,-.2},w2={.7,-.5},b1={.1,0};double[][]w1={{.4,-.3},{-.1,.2}};double b2=.05,target=.8,a[]=new double[2];for(int j=0;j<2;j++)a[j]=sigmoid(w1[j][0]*x[0]+w1[j][1]*x[1]+b1[j]);double out=sigmoid(w2[0]*a[0]+w2[1]*a[1]+b2),loss=Math.pow(out-target,2),d2=2*(out-target)*out*(1-out),d1[]=new double[2];for(int j=0;j<2;j++)d1[j]=d2*w2[j]*a[j]*(1-a[j]);System.out.println("hidden="+Arrays.toString(a)+" output="+out+" loss="+loss+" outputGradients="+Arrays.toString(new double[]{d2*a[0],d2*a[1]})+" hiddenDeltas="+Arrays.toString(d1));
 }
 public static void main(String[]args){try{System.out.println("MATHEMATICS FOR COMPUTING | DAY 116: Mathematical Foundations of Deep Learning");System.out.println("=".repeat(78));run();}catch(IllegalArgumentException|ArithmeticException e){System.err.println("Calculation error: "+e.getMessage());System.exit(2);}}
}
