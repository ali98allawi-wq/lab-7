#include <math.h>
#include <string.h>
// P: screen x,y,z ; U uv; N light 0..1 ; per-tri mat texture pointer table
typedef struct{const unsigned char*d;int w,h;float r,g,b;}Tx;
void rn(const float*P,const float*U,const float*L,const int*T,const int*M,int n,const Tx*tx,unsigned char*out,float*zb,int W,int H){
 for(int i=0;i<n;i++){const float*a=P+3*T[3*i],*b=P+3*T[3*i+1],*c=P+3*T[3*i+2];const float*ua=U+2*T[3*i],*ub=U+2*T[3*i+1],*uc=U+2*T[3*i+2];
  float ar=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);if(fabsf(ar)<1e-7)continue;const Tx*t=tx+M[i];
  int x0=fmaxf(0,floorf(fminf(a[0],fminf(b[0],c[0])))),x1=fminf(W-1,ceilf(fmaxf(a[0],fmaxf(b[0],c[0])))),y0=fmaxf(0,floorf(fminf(a[1],fminf(b[1],c[1])))),y1=fminf(H-1,ceilf(fmaxf(a[1],fmaxf(b[1],c[1]))));
  for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float px=x+.5f,py=y+.5f;float w1=((px-a[0])*(c[1]-a[1])-(py-a[1])*(c[0]-a[0]))/ar,w2=((b[0]-a[0])*(py-a[1])-(b[1]-a[1])*(px-a[0]))/ar,w0=1-w1-w2;if(w0<0||w1<0||w2<0)continue;
   float z=w0*a[2]+w1*b[2]+w2*c[2];int k=y*W+x;if(z<=zb[k])continue;float r=200,g=200,bb=200;
   if(t->d){float u=w0*ua[0]+w1*ub[0]+w2*uc[0],v=w0*ua[1]+w1*ub[1]+w2*uc[1];u-=floorf(u);v-=floorf(v);int X=u*t->w,Y=v*t->h;if(X>=t->w)X=t->w-1;if(Y>=t->h)Y=t->h-1;const unsigned char*q=t->d+4*(Y*t->w+X);if(q[3]<100)continue;r=q[0]*t->r;g=q[1]*t->g;bb=q[2]*t->b;}else{r=255*t->r;g=255*t->g;bb=255*t->b;}
   zb[k]=z;float l=L[i];out[3*k]=fminf(255,r*l);out[3*k+1]=fminf(255,g*l);out[3*k+2]=fminf(255,bb*l);}}}
