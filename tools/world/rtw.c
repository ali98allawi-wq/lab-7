// متتبع أشعة صغير: صناديق + مثلثات، شمس + سما + ارتداد
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#include <omp.h>
typedef struct{float x,y,z;}V;
static inline V v(float a,float b,float c){V r={a,b,c};return r;}
static inline V add(V a,V b){return v(a.x+b.x,a.y+b.y,a.z+b.z);}
static inline V sub(V a,V b){return v(a.x-b.x,a.y-b.y,a.z-b.z);}
static inline V mul(V a,float s){return v(a.x*s,a.y*s,a.z*s);}
static inline V mm(V a,V b){return v(a.x*b.x,a.y*b.y,a.z*b.z);}
static inline float dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}
static inline V cross(V a,V b){return v(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x);}
static inline V nrm(V a){return mul(a,1/sqrtf(dot(a,a)+1e-20f));}
typedef struct{float a[6],cx,cz,c,s,mat;}Box;            //11
typedef struct{float p[9],n[9],c[9],uv[6],mat;}Tri;      //34
typedef struct{float t,r,g,b,p1,p2,p3,tex;}Mat;          //8
typedef struct{int w,h;unsigned char*d;}Tex;
static Box*B;static Tri*T;static Mat*M;static Tex X[64];static int nb,nt,nm,nx;
typedef struct{float lo[3],hi[3];int l,n;}Node;static Node*N;static int nn;static int*I;static float*BB;
static int cmpax;static int cmp(const void*a,const void*b){float x=BB[*(int*)a*6+cmpax]+BB[*(int*)a*6+3+cmpax],y=BB[*(int*)b*6+cmpax]+BB[*(int*)b*6+3+cmpax];return x<y?-1:x>y;}
static void build(int k,int s,int n){Node*q=&N[k];for(int i=0;i<3;i++){q->lo[i]=1e9;q->hi[i]=-1e9;}
 float cl[3]={1e9,1e9,1e9},ch[3]={-1e9,-1e9,-1e9};
 for(int j=s;j<s+n;j++)for(int i=0;i<3;i++){float*b=BB+I[j]*6;if(b[i]<q->lo[i])q->lo[i]=b[i];if(b[i+3]>q->hi[i])q->hi[i]=b[i+3];float c=b[i]+b[i+3];if(c<cl[i])cl[i]=c;if(c>ch[i])ch[i]=c;}
 if(n<=4){q->l=s;q->n=n;return;}
 int a=0;for(int i=1;i<3;i++)if(ch[i]-cl[i]>ch[a]-cl[a])a=i;cmpax=a;qsort(I+s,n,sizeof(int),cmp);
 int l=nn;nn+=2;q->l=l;q->n=0;build(l,s,n/2);build(l+1,s+n/2,n-n/2);}
typedef struct{float t;int id;V n;float u,w;V p,c;int face;}Hit;
static int archmask(float u,float w){ // u -1..1, w 0..1 ; قوس بالأعلى
 (void)u;(void)w;return 1;}
static int ibox(Box*b,V o,V d,Hit*h){V ol=o,dl=d;
 if(b->s!=0){float x=o.x-b->cx,z=o.z-b->cz;ol.x=b->c*x-b->s*z+b->cx;ol.z=b->s*x+b->c*z+b->cz;dl.x=b->c*d.x-b->s*d.z;dl.z=b->s*d.x+b->c*d.z;}
 float t0=-1e9,t1=1e9;int a0=0;float*O=&ol.x,*D=&dl.x;
 for(int i=0;i<3;i++){float iv=1/(fabsf(D[i])<1e-9f?1e-9f:D[i]);float a=(b->a[i]-O[i])*iv,c=(b->a[i+3]-O[i])*iv;if(a>c){float q=a;a=c;c=q;}if(a>t0){t0=a;a0=i;}if(c<t1)t1=c;}
 if(t0>t1||t0<1e-3f||t0>=h->t)return 0;
 V p=add(ol,mul(dl,t0));Mat*m=&M[(int)b->mat];float u,w;
 if(a0==0){u=p.z;w=p.y;}else if(a0==1){u=p.x;w=p.z;}else{u=p.x;w=p.y;}
 if(m->p3>0&&m->p3<3){ // فتحة قوس: 1 نصف دائرة، 2 مدبب
  float cx=(b->a[0]+b->a[3])/2,r=(b->a[3]-b->a[0])/2,k=m->p3>1.5f?1.25f:1.f,ys=b->a[4]-r*k;float dx=(p.x-cx)/r,dy=(p.y-ys)/(r*k);
  if(dy>0){if(k>1){float q=fabsf(dx)*.75f+.25f;float lim=sqrtf(fmaxf(0,1-q*q))/.968f;if(dy>lim)return 0;}else if(dx*dx+dy*dy>1)return 0;}}
 if(m->p3==3){ // حلقة قوس حول فتحة (سماكة p2)
  float cx=(b->a[0]+b->a[3])/2,r=(b->a[3]-b->a[0])/2,ys=b->a[4]-r;float dx=p.x-cx,dy=p.y-ys;float q=dy>0?sqrtf(dx*dx+dy*dy):fabsf(dx);if(q>r||q<r-m->p2)return 0;}
 if(m->p3==4){ // جدار بيه فتحة قوس بالنص (عرض p1، ارتفاع p2 من الأسفل)
  float cx=(b->a[0]+b->a[3])/2,r=m->p1/2,ys=b->a[1]+m->p2-r;float dx=p.x-cx,dy=p.y-ys;float q=dy>0?sqrtf(dx*dx+dy*dy):fabsf(dx);
  if(q<r){ // يدخل للفتحة
   return 0;}}
 if(m->p3==5){ // شبك: قضبان عمودية كل p1
  float q=fmodf(fabsf(u),m->p1)/m->p1;if(q>.3f&&a0!=1)return 0;}
 if(m->p3==6){ // مشبك خشب (شناشيل)
  float q=fmodf(fabsf(u+w),.16f),z=fmodf(fabsf(u-w+100),.16f);if(q>.06f&&z>.06f)return 0;}
 h->t=t0;h->u=u;h->w=w;h->face=a0;h->p=p;V n=v(0,0,0);(&n.x)[a0]=D[a0]>0?-1:1;
 if(b->s!=0){float x=n.x,z=n.z;n.x=b->c*x+b->s*z;n.z=-b->s*x+b->c*z;}h->n=n;h->c=v((p.x-b->a[0])/(b->a[3]-b->a[0]),(p.y-b->a[1])/(b->a[4]-b->a[1]),(p.z-b->a[2])/(b->a[5]-b->a[2]));return 1;}
static int itri(Tri*t,V o,V d,Hit*h){V a=v(t->p[0],t->p[1],t->p[2]),e=sub(v(t->p[3],t->p[4],t->p[5]),a),f=sub(v(t->p[6],t->p[7],t->p[8]),a);
 V q=cross(d,f);float D=dot(e,q);if(fabsf(D)<1e-12f)return 0;D=1/D;V s=sub(o,a);float u=dot(s,q)*D;if(u<0||u>1)return 0;V r=cross(s,e);float w=dot(d,r)*D;if(w<0||u+w>1)return 0;float k=dot(f,r)*D;if(k<1e-3f||k>=h->t)return 0;
 h->t=k;float g=1-u-w;V n=v(t->n[0]*g+t->n[3]*u+t->n[6]*w,t->n[1]*g+t->n[4]*u+t->n[7]*w,t->n[2]*g+t->n[5]*u+t->n[8]*w);n=nrm(n);if(dot(n,d)>0)n=mul(n,-1);h->n=n;
 h->c=v(t->c[0]*g+t->c[3]*u+t->c[6]*w,t->c[1]*g+t->c[4]*u+t->c[7]*w,t->c[2]*g+t->c[5]*u+t->c[8]*w);h->u=t->uv[0]*g+t->uv[2]*u+t->uv[4]*w;h->w=t->uv[1]*g+t->uv[3]*u+t->uv[5]*w;h->face=3;return 1;}
static int trace(V o,V d,Hit*h,int any){int st[64],sp=0;st[sp++]=0;int f=0;float iv[3]={1/(fabsf(d.x)<1e-9f?1e-9f:d.x),1/(fabsf(d.y)<1e-9f?1e-9f:d.y),1/(fabsf(d.z)<1e-9f?1e-9f:d.z)},O[3]={o.x,o.y,o.z};
 while(sp){Node*q=&N[st[--sp]];float a=0,b=h->t;for(int i=0;i<3;i++){float x=(q->lo[i]-O[i])*iv[i],y=(q->hi[i]-O[i])*iv[i];if(x>y){float z=x;x=y;y=z;}if(x>a)a=x;if(y<b)b=y;}if(a>b)continue;
  if(q->n){for(int j=q->l;j<q->l+q->n;j++){int id=I[j];int k=id<nb?ibox(B+id,o,d,h):itri(T+id-nb,o,d,h);if(k){h->id=id;f=1;if(any){int mt=(int)M[(int)(id<nb?B[id].mat:T[id-nb].mat)].t;(void)mt;return 1;}}}}
  else{st[sp++]=q->l;st[sp++]=q->l+1;}}return f;}
static float hs(int x,int y,int z){unsigned n=x*374761393u+y*668265263u+z*2147483647u;n=(n^(n>>13))*1274126177u;return ((n^(n>>16))&0xffffff)/16777216.f;}
static float ns(float x,float y,float z){int i=floorf(x),j=floorf(y),k=floorf(z);x-=i;y-=j;z-=k;x=x*x*(3-2*x);y=y*y*(3-2*y);z=z*z*(3-2*z);
#define L(a,b,t) ((a)+((b)-(a))*(t))
 return L(L(L(hs(i,j,k),hs(i+1,j,k),x),L(hs(i,j+1,k),hs(i+1,j+1,k),x),y),L(L(hs(i,j,k+1),hs(i+1,j,k+1),x),L(hs(i,j+1,k+1),hs(i+1,j+1,k+1),x),y),z);}
static float fb(V p,float s){return ns(p.x*s,p.y*s,p.z*s)*.5f+ns(p.x*s*2.1f,p.y*s*2.1f,p.z*s*2.1f)*.3f+ns(p.x*s*4.3f,p.y*s*4.3f,p.z*s*4.3f)*.2f;}
static V SUN,SC,ST,SH;
static V sky(V d,int withsun){float t=fmaxf(0,d.y);t=powf(t,.45f);V c=add(mul(SH,1-t),mul(ST,t));
 if(d.y>.02f){V q=v(d.x/(d.y+.12f)*1.3f,3.1f,d.z/(d.y+.12f)*1.3f);float n=fb(q,1.1f);n=fmaxf(0,(n-.52f)*3.2f);n=fminf(1,n)*fminf(1,d.y*5);c=add(mul(c,1-n*.75f),mul(v(1.05f,1.02f,1.f),n*.75f));}
 if(withsun){float s=dot(d,SUN);if(s>.9995f)c=add(c,mul(SC,4));}
 return c;}
static inline float rnd(unsigned*s){*s^=*s<<13;*s^=*s>>17;*s^=*s<<5;return (*s&0xffffff)/16777216.f;}
static V tex(int k,float u,float w){Tex*t=&X[k];u-=floorf(u);w-=floorf(w);int x=(int)(u*(t->w-1)),y=(int)(w*(t->h-1));unsigned char*p=t->d+(y*t->w+x)*3;return v(powf(p[0]/255.f,2.2f),powf(p[1]/255.f,2.2f),powf(p[2]/255.f,2.2f));}
static _Thread_local float g_ny;
static V shade(Hit*h,V*n,float*refl,float*em){g_ny=n->y;Mat*m=&M[(int)(h->id<nb?B[h->id].mat:T[h->id-nb].mat)];V c=v(m->r,m->g,m->b),p=h->p;int t=m->t;*refl=0;*em=0;float u=h->u,w=h->w;
 float dirt=fb(p,.35f),fine=ns(p.x*9,p.y*9,p.z*9);
 switch(t){
 case 0:c=mul(c,.86f+.2f*dirt+.06f*(fine-.5f));if(h->face!=1&&h->face!=3)c=mul(c,1-.14f*fmaxf(0,1-p.y/.8f)*dirt*1.6f);break;
 case 1:case 2:{float bw=m->p1,bh=m->p2;if(h->face==1)break;float r=floorf(w/bh);float uu=u/bw+((int)r&1)*.5f;float cc=floorf(uu);float fu=(uu-cc)*bw,fw=w-r*bh;float g=t==1?.011f:.012f;float k=hs((int)cc,(int)r,h->face*7);
   if(fu<g||fw<g){c=t==1?add(mul(c,.35f),v(.33f,.30f,.26f)):mul(c,.62f);}else{c=mul(c,(t==1?.72f:.88f)+(t==1?.5f:.2f)*k);c=mul(c,.92f+.16f*fine);n->y+=(k-.5f)*.10f;if(h->face==2)n->x+=(hs((int)cc,(int)r,3)-.5f)*.10f;else n->z+=(hs((int)cc,(int)r,3)-.5f)*.10f;*n=nrm(*n);}
   c=mul(c,.88f+.22f*dirt);break;}
 case 3:*refl=.10f;break;
 case 4:{float q=(h->face==0?p.z:p.x);if(h->face==1)q=p.x;q=q/m->p1;q-=floorf(q);float s=sinf(q*6.2832f);c=mul(c,.86f+.14f*s);c=mul(c,.85f+.25f*dirt);if(h->face==2)n->x+=cosf(q*6.2832f)*.5f;else if(h->face==0)n->z+=cosf(q*6.2832f)*.5f;*n=nrm(*n);break;}
 case 5:{float a=fb(p,1.2f),b=ns(p.x*22,p.y*5,p.z*22);c=mul(c,.55f+.5f*a+.35f*b);n->x+=(b-.5f)*.7f;n->z+=(fine-.5f)*.7f;*n=nrm(*n);break;}
 case 6:{float b=ns(p.x*38,1,p.z*38);c=mul(c,.75f+.3f*dirt+.25f*(b-.3f));break;}
 case 7:{float s=m->p1;float a=(h->face==1?p.x:u)/s,b=(h->face==1?p.z:w)/s;float i=floorf(a),j=floorf(b);if(a-i<.02f||b-j<.02f)c=mul(c,.6f);else c=mul(c,.9f+.14f*hs((int)i,(int)j,5));c=mul(c,.85f+.25f*dirt);break;}
 case 8:{float s=m->p1;float q=(h->face==1?p.z:(m->p2>0?w:u))/s;float i=floorf(q);if(q-i<.05f)c=mul(c,.45f);else c=mul(c,.75f+.35f*hs((int)i,3,h->face)+.25f*(ns((m->p2>0?u:w)*3,i*7,(q-i)*4)-.5f));break;}
 case 9:{c=tex(m->tex,n->z<0?1-h->c.x:h->c.x,1-h->c.y);*em=m->p1;if(h->face!=2)c=v(.05f,.05f,.05f);break;}
 case 10:*em=m->p1;break;
 case 11:{float a=fb(v(p.x*.5f,0,p.z),.9f),b=fb(v(p.x*.5f+.05f,0,p.z),.9f),e=fb(v(p.x*.5f,0,p.z+.05f),.9f);n->x-=(b-a)*2.2f;n->z-=(e-a)*2.2f;*n=nrm(*n);*refl=.06f;break;}
 case 12:{float a=ns(p.x*7,p.y*7,p.z*7),b=ns(p.x*17,p.y*17,p.z*17);c=mul(c,.45f+.6f*a+.4f*b);n->x+=(a-.5f)*1.5f;n->y+=(b-.5f)*1.2f;n->z+=(ns(p.z*7,p.x*7,p.y*7)-.5f)*1.5f;*n=nrm(*n);break;}
 case 13:c=tex(m->tex,h->u,h->w);break;
 case 16:c=mm(h->c,tex((int)m->tex,h->u,h->w));if(m->p3==9){*refl=.10f;}*em=m->p1;break;
 case 17:{float x=(p.x+140)/2-.5f,z=(p.z+420)/2-.5f;int i=floorf(x),j=floorf(z);Tex*t=&X[(int)m->tex];if(i<0||j<0||i>=t->w-1||j>=t->h-1){c=v(.10f,.15f,.05f);break;}float fx=x-i,fz=z-j;float q[3];for(int k=0;k<3;k++){
#define TX_(a,b) t->d[((b)*t->w+(a))*3+k]
q[k]=(TX_(i,j)*(1-fx)+TX_(i+1,j)*fx)*(1-fz)+(TX_(i,j+1)*(1-fx)+TX_(i+1,j+1)*fx)*fz;}float a=(q[0]-128)/8,b=(q[1]-128)/8;float n=ns(p.x*3,1,p.z*3),n2=ns(p.x*.3f,1,p.z*.3f);V gr=mul(v(.11f,.17f,.045f),.6f+.5f*n+.5f*n2),co=mul(v(.30f,.28f,.24f),.8f+.2f*n+.2f*n2),sa=mul(v(.62f,.50f,.30f),.9f+.15f*n);float k=q[2]/85;c=k<1?add(mul(co,1-k),mul(gr,k)):k<2?add(mul(gr,2-k),mul(sa,k-1)):sa;
 if(p.y>95){float s=fminf(1,(p.y-95)/30);c=add(mul(c,1-s),mul(mul(v(.30f,.27f,.23f),.7f+.5f*n2),s));}float st=fminf(1,fmaxf(0,(.80f-g_ny)*6));c=add(mul(c,1-st),mul(v(.24f,.20f,.15f),st));
 if(b<0)c=mul(v(.30f,.21f,.13f),.8f+.4f*n);if(a<0)c=mul(v(.075f,.082f,.088f),.8f+.3f*n);break;}
 case 14:c=h->c;*refl=m->p1;break;
 case 15:c=mul(c,.95f+.1f*dirt);*refl=.045f;break;
 }return c;}
int main(int ac,char**av){ // scene.bin out.raw W H spp
 FILE*f=fopen(av[1],"rb");int H[4];if(!f||fread(H,4,4,f)!=4)return 1;nb=H[0];nt=H[1];nm=H[2];nx=H[3];float C[24];if(fread(C,4,24,f)!=24)return 1;
 B=malloc(nb*sizeof(Box)+1);T=malloc(nt*sizeof(Tri)+1);M=malloc(nm*sizeof(Mat));size_t r=fread(B,sizeof(Box),nb,f);r+=fread(T,sizeof(Tri),nt,f);r+=fread(M,sizeof(Mat),nm,f);
 for(int i=0;i<nx;i++){int q[2];r+=fread(q,4,2,f);X[i].w=q[0];X[i].h=q[1];X[i].d=malloc(q[0]*q[1]*3);r+=fread(X[i].d,3,q[0]*q[1],f);}
 int W=atoi(av[3]),Hh=atoi(av[4]),S=atoi(av[5]);int n=nb+nt;BB=malloc(n*24);I=malloc(n*4);N=malloc(sizeof(Node)*(2*n+2));
 for(int i=0;i<n;i++){I[i]=i;float*b=BB+i*6;if(i<nb){Box*q=B+i;if(q->s==0){for(int k=0;k<6;k++)b[k]=q->a[k];}else{float x0=1e9,x1=-1e9,z0=1e9,z1=-1e9;for(int k=0;k<4;k++){float x=q->a[k&1?3:0]-q->cx,z=q->a[k&2?5:2]-q->cz;float X_=q->c*x+q->s*z+q->cx,Z=-q->s*x+q->c*z+q->cz;x0=fminf(x0,X_);x1=fmaxf(x1,X_);z0=fminf(z0,Z);z1=fmaxf(z1,Z);}b[0]=x0;b[1]=q->a[1];b[2]=z0;b[3]=x1;b[4]=q->a[4];b[5]=z1;}}
  else{Tri*q=T+i-nb;for(int k=0;k<3;k++){b[k]=fminf(q->p[k],fminf(q->p[3+k],q->p[6+k]))-1e-4f;b[k+3]=fmaxf(q->p[k],fmaxf(q->p[3+k],q->p[6+k]))+1e-4f;}}}
 nn=1;build(0,0,n);
 V eye=v(C[0],C[1],C[2]),at=v(C[3],C[4],C[5]);float fov=C[6];SUN=nrm(v(C[7],C[8],C[9]));SC=v(C[10],C[11],C[12]);ST=v(C[13],C[14],C[15]);SH=v(C[16],C[17],C[18]);float ex=C[19];
 V F=nrm(sub(at,eye)),R=nrm(cross(F,v(0,1,0))),U=cross(R,F);float tf=tanf(fov*.0087266f);float*out=malloc(W*Hh*12);
 #pragma omp parallel for schedule(dynamic,4)
 for(int y=0;y<Hh;y++)for(int x=0;x<W;x++){V acc=v(0,0,0);unsigned s=(x*1973+y*9277)*26699u|1;for(int i=0;i<8;i++)rnd(&s);
  for(int k=0;k<S;k++){float px=((x+rnd(&s))/W*2-1)*tf*W/Hh,py=(1-(y+rnd(&s))/Hh*2)*tf;V o=eye,d=nrm(add(F,add(mul(R,px),mul(U,py))));V th=v(1,1,1),L=v(0,0,0);
   for(int b=0;b<4;b++){Hit h;h.t=1e8;if(!trace(o,d,&h,0)){V c=sky(d,b==0);L=add(L,mm(th,c));break;}
    V p=add(o,mul(d,h.t));if(h.id>=nb)h.p=p;V g=h.n,nn_=h.n;float rf,em;V c=shade(&h,&nn_,&rf,&em);
    if(em>0){L=add(L,mm(th,mul(c,em)));}
    if(b==0&&h.t>120){float q=1-expf(-(h.t-120)*.0012f);L=add(L,mul(SH,q*.9f));th=mul(th,1-q);}
    if(rf>0){float cs=fmaxf(0,-dot(d,nn_));float fr=rf+(1-rf)*powf(1-cs,5);if(rnd(&s)<fr){d=sub(d,mul(nn_,2*dot(d,nn_)));d=nrm(d);o=add(p,mul(g,2e-3f));continue;}}
    if(b==3)break;
    th=mm(th,c);V sd=nrm(add(SUN,mul(v(rnd(&s)-.5f,rnd(&s)-.5f,rnd(&s)-.5f),.022f)));float nl=dot(nn_,sd);
    V op=add(p,mul(g,2e-3f));if(nl>0&&dot(g,sd)>0){Hit q;q.t=1e8;if(!trace(op,sd,&q,1))L=add(L,mm(th,mul(SC,nl)));}
    float a=6.2832f*rnd(&s),z=2*rnd(&s)-1,q=sqrtf(1-z*z);d=nrm(add(nn_,v(q*cosf(a)*.999f,z*.999f,q*sinf(a)*.999f)));if(dot(d,g)<0)d=sub(d,mul(g,2*dot(d,g)));o=op;}
   float mx=fmaxf(L.x,fmaxf(L.y,L.z));if(mx>12)L=mul(L,12/mx);acc=add(acc,L);}
  acc=mul(acc,ex/S);float*q=out+(y*W+x)*3;for(int i=0;i<3;i++){float a=(&acc.x)[i];a=(a*(2.51f*a+.03f))/(a*(2.43f*a+.59f)+.14f);q[i]=powf(fminf(1,fmaxf(0,a)),1/2.2f);}}
 FILE*g=fopen(av[2],"wb");fwrite(out,12,W*Hh,g);fclose(g);return 0;}
