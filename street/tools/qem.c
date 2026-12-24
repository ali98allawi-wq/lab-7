#include <stdlib.h>
#include <string.h>
#include <math.h>
typedef struct{double q[10];} Q;
typedef struct{double c;int a,b,sa,sb;float p[3];} H;
static H*hp;static int hn,hc;
static void push(H h){if(hn==hc){hc=hc?hc*2:1024;hp=realloc(hp,hc*sizeof(H));}int i=hn++;while(i>0){int p=(i-1)/2;if(hp[p].c<=h.c)break;hp[i]=hp[p];i=p;}hp[i]=h;}
static H pop(){H r=hp[0],l=hp[--hn];int i=0;for(;;){int c=2*i+1;if(c>=hn)break;if(c+1<hn&&hp[c+1].c<hp[c].c)c++;if(l.c<=hp[c].c)break;hp[i]=hp[c];i=c;}if(hn)hp[i]=l;return r;}
static void plane(Q*q,const double*n,double d,double w){double a=n[0],b=n[1],c=n[2];double t[10]={a*a,a*b,a*c,a*d,b*b,b*c,b*d,c*c,c*d,d*d};for(int i=0;i<10;i++)q->q[i]+=w*t[i];}
static double ev(const Q*q,const double*p){double x=p[0],y=p[1],z=p[2];const double*t=q->q;return t[0]*x*x+2*t[1]*x*y+2*t[2]*x*z+2*t[3]*x+t[4]*y*y+2*t[5]*y*z+2*t[6]*y+t[7]*z*z+2*t[8]*z+t[9];}
static double*V;static int*F,*M;static Q*QV;static int*st;static int**vf;static int*vn,*vc;static int KEEP;
static void addf(int v,int f){if(vn[v]==vc[v]){vc[v]=vc[v]?vc[v]*2:8;vf[v]=realloc(vf[v],vc[v]*sizeof(int));}vf[v][vn[v]++]=f;}
static void cross(const double*a,const double*b,const double*c,double*n){double u[3],w[3];for(int i=0;i<3;i++){u[i]=b[i]-a[i];w[i]=c[i]-a[i];}n[0]=u[1]*w[2]-u[2]*w[1];n[1]=u[2]*w[0]-u[0]*w[2];n[2]=u[0]*w[1]-u[1]*w[0];}
static void cand(int a,int b){Q q;for(int i=0;i<10;i++)q.q[i]=QV[a].q[i]+QV[b].q[i];double best=1e30,bp[3]={0};double c[4][3];int n=3;
 for(int i=0;i<3;i++){c[0][i]=V[3*a+i];c[1][i]=V[3*b+i];c[2][i]=(c[0][i]+c[1][i])/2;}
 if(KEEP)n=2;else{const double*t=q.q;double A=t[0],B=t[1],C=t[2],D=t[4],E=t[5],G=t[7];double det=A*(D*G-E*E)-B*(B*G-E*C)+C*(B*E-D*C);
  if(fabs(det)>1e-9){double x=-t[3],y=-t[6],z=-t[8];double p[3];p[0]=(x*(D*G-E*E)-B*(y*G-E*z)+C*(y*E-D*z))/det;p[1]=(A*(y*G-z*E)-x*(B*G-E*C)+C*(B*z-y*C))/det;p[2]=(A*(D*z-E*y)-B*(B*z-y*C)+x*(B*E-D*C))/det;
   double l=0,m=0;for(int i=0;i<3;i++){double e=c[0][i]-c[1][i];l+=e*e;e=p[i]-c[2][i];m+=e*e;}if(m<l){for(int i=0;i<3;i++)c[3][i]=p[i];n=4;}}}
 double l=0;for(int i=0;i<3;i++){double e=c[0][i]-c[1][i];l+=e*e;}
 for(int k=0;k<n;k++){double e=ev(&q,c[k]);if(e<0)e=0;if(e<best){best=e;memcpy(bp,c[k],24);}}
 H h;h.c=best+l*1e-6;h.a=a;h.b=b;h.sa=st[a];h.sb=st[b];for(int i=0;i<3;i++)h.p[i]=bp[i];push(h);}
static int flip(int a,int b,const double*p){for(int k=0;k<vn[a];k++){int f=vf[a][k];if(M[f]<0)continue;int*t=F+3*f;if(t[0]==b||t[1]==b||t[2]==b)continue;double o[3],n[3];double*q[3],*r[3];for(int i=0;i<3;i++){q[i]=V+3*t[i];r[i]=t[i]==a?(double*)p:q[i];}cross(q[0],q[1],q[2],o);cross(r[0],r[1],r[2],n);double lo=sqrt(o[0]*o[0]+o[1]*o[1]+o[2]*o[2]),ln=sqrt(n[0]*n[0]+n[1]*n[1]+n[2]*n[2]);if(lo<1e-12)continue;if(ln<1e-12)return 1;if((o[0]*n[0]+o[1]*n[1]+o[2]*n[2])<0.35*lo*ln)return 1;}return 0;}
typedef struct{int a,b,f;}Ed;static int ec(const void*x,const void*y){const Ed*a=x,*b=y;if(a->a!=b->a)return a->a-b->a;if(a->b!=b->b)return a->b-b->b;return a->f-b->f;}
/* mat[f]=-1 for removed faces. keep: vertices stay on originals; map[v] gives survivor */
int simplify(double*v,int nv,int*f,int nf,int*mat,double tol,int target,double bw,int keep){
 V=v;F=f;M=mat;KEEP=keep;hn=0;QV=calloc(nv,sizeof(Q));st=calloc(nv,4);vf=calloc(nv,sizeof(int*));vn=calloc(nv,4);vc=calloc(nv,4);int live=0;
 Ed*e=malloc(sizeof(Ed)*3*nf);int en=0;double*N=malloc(24*nf);
 for(int i=0;i<nf;i++){int*t=f+3*i;if(mat[i]<0)continue;if(t[0]==t[1]||t[1]==t[2]||t[0]==t[2]){mat[i]=-1;continue;}double n[3];cross(v+3*t[0],v+3*t[1],v+3*t[2],n);double l=sqrt(n[0]*n[0]+n[1]*n[1]+n[2]*n[2]);if(l<1e-14){mat[i]=-1;continue;}for(int k=0;k<3;k++)N[3*i+k]=n[k]/=l;double d=-(n[0]*v[3*t[0]]+n[1]*v[3*t[0]+1]+n[2]*v[3*t[0]+2]);live++;
  for(int k=0;k<3;k++){plane(QV+t[k],n,d,1);addf(t[k],i);int a=t[k],b=t[(k+1)%3];e[en].a=a<b?a:b;e[en].b=a<b?b:a;e[en++].f=i;}}
 qsort(e,en,sizeof(Ed),ec);
 for(int i=0;i<en;){int j=i;while(j<en&&e[j].a==e[i].a&&e[j].b==e[i].b)j++;int bd=(j-i==1);for(int k=i+1;k<j;k++)if(mat[e[k].f]!=mat[e[i].f])bd=1;
  if(bd)for(int k=i;k<j;k++){double*a=v+3*e[k].a,*b=v+3*e[k].b,*n=N+3*e[k].f;double u[3]={b[0]-a[0],b[1]-a[1],b[2]-a[2]};double p[3]={u[1]*n[2]-u[2]*n[1],u[2]*n[0]-u[0]*n[2],u[0]*n[1]-u[1]*n[0]};double l=sqrt(p[0]*p[0]+p[1]*p[1]+p[2]*p[2]);if(l>1e-12){for(int q=0;q<3;q++)p[q]/=l;double d=-(p[0]*a[0]+p[1]*a[1]+p[2]*a[2]);plane(QV+e[k].a,p,d,bw);plane(QV+e[k].b,p,d,bw);}}
  i=j;}
 for(int i=0;i<en;i++)if(i==0||e[i].a!=e[i-1].a||e[i].b!=e[i-1].b)cand(e[i].a,e[i].b);
 double lim=tol*tol;
 while(hn&&live>target){H h=pop();if(h.sa!=st[h.a]||h.sb!=st[h.b]||st[h.a]<0||st[h.b]<0)continue;if(h.c>lim)break;int a=h.a,b=h.b;double p[3]={h.p[0],h.p[1],h.p[2]};
  if(keep){/* survivor is the exact endpoint */double da=0,db=0;for(int i=0;i<3;i++){da+=fabs(p[i]-V[3*a+i]);db+=fabs(p[i]-V[3*b+i]);}if(db<da){int t=a;a=b;b=t;}for(int i=0;i<3;i++)p[i]=V[3*a+i];}
  if(flip(a,b,p)||flip(b,a,p))continue;
  memcpy(V+3*a,p,24);for(int i=0;i<10;i++)QV[a].q[i]+=QV[b].q[i];
  for(int k=0;k<vn[b];k++){int g=vf[b][k];if(M[g]<0)continue;int*t=F+3*g;if(t[0]==a||t[1]==a||t[2]==a){M[g]=-1;live--;continue;}for(int i=0;i<3;i++)if(t[i]==b)t[i]=a;addf(a,g);}
  int m=0;for(int k=0;k<vn[a];k++)if(M[vf[a][k]]>=0)vf[a][m++]=vf[a][k];vn[a]=m;
  st[b]=-1;st[a]++;
  for(int k=0;k<vn[a];k++){int*t=F+3*vf[a][k];for(int i=0;i<3;i++)if(t[i]!=a){int o=t[i],dup=0;for(int q=0;q<k&&!dup;q++){int*u=F+3*vf[a][q];for(int z=0;z<3;z++)if(u[z]==o)dup=1;}if(!dup)cand(a,o);}}
 }
 for(int i=0;i<nv;i++)free(vf[i]);free(vf);free(vn);free(vc);free(st);free(QV);free(e);free(N);return live;}
/* software raster: verts already in screen space (x,y,depth), per-face rgb */
void raster(const float*p,const unsigned char*c,const float*al,int nf,float*z,unsigned char*im,int W,int Hh){
 for(int f=0;f<nf;f++){const float*a=p+9*f,*b=a+3,*d=a+6;float ar=(b[0]-a[0])*(d[1]-a[1])-(b[1]-a[1])*(d[0]-a[0]);if(fabsf(ar)<1e-9)continue;
  int x0=floorf(fminf(a[0],fminf(b[0],d[0]))),x1=ceilf(fmaxf(a[0],fmaxf(b[0],d[0]))),y0=floorf(fminf(a[1],fminf(b[1],d[1]))),y1=ceilf(fmaxf(a[1],fmaxf(b[1],d[1])));
  if(x0<0)x0=0;if(y0<0)y0=0;if(x1>=W)x1=W-1;if(y1>=Hh)y1=Hh-1;
  for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float X=x+.5f,Y=y+.5f;float w0=((b[0]-X)*(d[1]-Y)-(b[1]-Y)*(d[0]-X))/ar,w1=((d[0]-X)*(a[1]-Y)-(d[1]-Y)*(a[0]-X))/ar,w2=1-w0-w1;if(w0<0||w1<0||w2<0)continue;
   float dz=w0*a[2]+w1*b[2]+w2*d[2];int i=y*W+x;if(dz<z[i]){if(al[f]>=1)z[i]=dz;for(int k=0;k<3;k++){float v=w0*c[9*f+k]+w1*c[9*f+3+k]+w2*c[9*f+6+k];im[3*i+k]=im[3*i+k]*(1-al[f])+v*al[f];}}}}}
