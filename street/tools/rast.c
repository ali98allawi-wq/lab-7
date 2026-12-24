#include <math.h>
#include <stdlib.h>
/* يرسم مثلثات بخامتها على مربع شفاف. P: مكان بالشاشة (x,y,عمق) */
void rast(const float*P,const float*U,const int*T,int n,const unsigned char*tex,int tw,int th,float gain,int cut,unsigned char*out,float*zb,int S){
 for(int i=0;i<n;i++){const float*a=P+3*T[3*i],*b=P+3*T[3*i+1],*c=P+3*T[3*i+2];const float*ua=U+2*T[3*i],*ub=U+2*T[3*i+1],*uc=U+2*T[3*i+2];
  float ar=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);if(fabsf(ar)<1e-6)continue;
  int x0=floorf(fminf(a[0],fminf(b[0],c[0]))),x1=ceilf(fmaxf(a[0],fmaxf(b[0],c[0]))),y0=floorf(fminf(a[1],fminf(b[1],c[1]))),y1=ceilf(fmaxf(a[1],fmaxf(b[1],c[1])));
  if(x0<0)x0=0;if(y0<0)y0=0;if(x1>=S)x1=S-1;if(y1>=S)y1=S-1;
  for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float px=x+.5f,py=y+.5f;float w1=((px-a[0])*(c[1]-a[1])-(py-a[1])*(c[0]-a[0]))/ar,w2=((b[0]-a[0])*(py-a[1])-(b[1]-a[1])*(px-a[0]))/ar,w0=1-w1-w2;if(w0<0||w1<0||w2<0)continue;
   float z=w0*a[2]+w1*b[2]+w2*c[2];int k=y*S+x;if(z<=zb[k])continue;float u=w0*ua[0]+w1*ub[0]+w2*uc[0],v=w0*ua[1]+w1*ub[1]+w2*uc[1];u-=floorf(u);v-=floorf(v);int tx=u*tw,ty=v*th;if(tx>=tw)tx=tw-1;if(ty>=th)ty=th-1;const unsigned char*q=tex+3*(ty*tw+tx);if(q[0]+q[1]+q[2]<cut)continue;zb[k]=z;
   for(int j=0;j<3;j++){float g=q[j]*gain;out[4*k+j]=g>255?255:g;}out[4*k+3]=255;}}}
