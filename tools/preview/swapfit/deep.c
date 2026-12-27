#include <math.h>
double deep(const double*P,int n,const double*c,const double*r,const double*h){
 double R2=h[0]*h[0]+h[1]*h[1]+h[2]*h[2],b=0;
 for(int i=0;i<n;i++){double x=P[3*i]-c[0],y=P[3*i+1]-c[1],z=P[3*i+2]-c[2];
  if(x*x+y*y+z*z>R2)continue;
  double m=1e9;for(int k=0;k<3;k++){double q=h[k]-fabs(x*r[k]+y*r[3+k]+z*r[6+k]);if(q<m)m=q;if(m<=b)break;}
  if(m>b)b=m;}
 return b;}
