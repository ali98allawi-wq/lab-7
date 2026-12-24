from lib import *
h,b=load('truck');SY=.915
def fz(z):
    return np.interp(z,[-3.4,-2.65,-1.65,-1.25,3],[-1.25-.10-1.0-.42,-1.25-.10-1.0,-1.25-.10,-1.25,3])
def quad(L,p,n,c,uv,flip=False):
    v,N,C,U,I=L;k=len(v);v+=p;N+=[n]*4;C+=[c]*4;U+=[uv]*4;I+=[[k,k+1,k+2],[k,k+2,k+3]] if not flip else [[k,k+2,k+1],[k,k+3,k+2]]
def canopy(cap=True):
    S=([],[],[],[],[]);G=([],[],[],[],[]);PA=(.5,.5,.5,.125);BL=(.045,.05,.055,0.);UP=(.2,.35);UB=(.6,0.)
    # مقاطع: z، ارتفاع السقف، نص عرض السقف، نص عرض الحافة
    zr=-1.05;z1=-2.42;z2=-2.70;yb=1.155*SY;yt=2.0*SY;xb=.965;xt=.80;xm=.885;ym=1.86*SY
    def orient(L,p,n):
        a,b_,c=map(np.array,p[:3]);nn=np.cross(c-a,b_-a);quad(L,p,tuple(n),*(L is G and (GL,(.05,0.)) or (cur[0],cur[1])),flip=float(np.dot(nn,n))<0)
    cur=[PA,UP];GL=(.03,.04,.05,0.)
    for s in(1,-1):
        P=lambda x,y,z:(s*x,y,z)
        sl=np.array([s*(ym-yb),xb-xt*1.0,0.]);sl/=np.linalg.norm(sl)
        xa=lambda y:np.interp(y,[yb,ym,yt],[xb,xt+.05,xt-.10])
        orient(S,[P(xa(yb),yb,zr),P(xa(ym),ym,zr),P(xa(ym),ym,z1),P(xa(yb),yb,z2)],sl)
        orient(S,[P(xa(ym),ym,zr),P(xt-.10,yt,zr),P(xt-.10,yt,z1+.04),P(xa(ym),ym,z1)],np.array([s*.7,.7,0]))
        # شباك الجنب
        y0,y1=yb+.075,ym-.075;e=.012
        orient(G,[P(xa(y0)+e,y0,zr-.16),P(xa(y1)+e,y1,zr-.16),P(xa(y1)+e,y1,z1+.12),P(xa(y0)+e,y0,z2+.20)],sl)
        cur[:]=[BL,UB];e=.006;m=.028
        orient(S,[P(xa(y0-m)+e,y0-m,zr-.16+m),P(xa(y1+m)+e,y1+m,zr-.16+m),P(xa(y1+m)+e,y1+m,z1+.12-m),P(xa(y0-m)+e,y0-m,z2+.20-m)],sl)
        # سكة السقف
        for q in():
            x0,x1=q[0]-.02,q[0]+.02;Y=q[1]
            orient(S,[P(x0,Y,.2),P(x1,Y,.2),P(x1,Y,z1+.1),P(x0,Y,z1+.1)],(0,1,0));orient(S,[P(x1,Y,.2),P(x1,Y-.04,.2),P(x1,Y-.04,z1+.1),P(x1,Y,z1+.1)],(s,0,0));orient(S,[P(x0,Y,.2),P(x0,Y-.04,.2),P(x0,Y-.04,z1+.1),P(x0,Y,z1+.1)],(-s,0,0))
        cur[:]=[PA,UP]
    X=xt-.10;orient(S,[(-X,yt,zr+.25),(X,yt,zr+.25),(X,yt,z1+.04),(-X,yt,z1+.04)],(0,1,0))
    # الباب الوراني
    xa=lambda y:np.interp(y,[yb,ym,yt],[xb,xt+.05,xt-.10]);za=lambda y:np.interp(y,[yb,ym,yt],[z2,z1,z1+.04])
    n=np.array([0,.3,-1.]);n/=np.linalg.norm(n)
    orient(S,[(-xa(yb),yb,z2),(xa(yb),yb,z2),(xa(ym),ym,z1),(-xa(ym),ym,z1)],n);orient(S,[(-xa(ym),ym,z1),(xa(ym),ym,z1),(xt-.10,yt,z1+.04),(-xt+.10,yt,z1+.04)],(0,.5,-.85))
    y0,y1=yb+.10,ym-.05
    for L,e,m,cu in((S,.006,.028,[BL,UB]),(G,.014,0,None)):
        if cu:cur[:]=cu
        a,c=y0-m,y1+m;orient(L,[(-xa(a)+.13-m,a,za(a)-e),(xa(a)-.13+m,a,za(a)-e),(xa(c)-.12+m,c,za(c)-e),(-xa(c)+.12-m,c,za(c)-e)],n)
    # سبويلر فوگ الشباك
    cur[:]=[PA,UP];orient(S,[(-X,yt+.005,z1+.1),(X,yt+.005,z1+.1),(X-.04,yt-.03,z1-.14),(-X+.04,yt-.03,z1-.14)],(0,1,0));orient(S,[(-X,yt-.05,z1+.05),(X,yt-.05,z1+.05),(X-.04,yt-.06,z1-.14),(-X+.04,yt-.06,z1-.14)],(0,-1,0));orient(S,[(-X+.04,yt-.03,z1-.14),(X-.04,yt-.03,z1-.14),(X-.04,yt-.06,z1-.14),(-X+.04,yt-.06,z1-.14)],(0,0,-1))
    return [tuple(np.array(q,'i4' if i==4 else 'f4') for i,q in enumerate(L)) for L in(S,G)]
CAN=canopy()
out=bytearray();H=json.loads(json.dumps(h))
def put(r,v,N,C,U,I):
    r['o']=len(out);r['nv']=len(v);r['ni']=I.size
    for a,t in((v,'<f4'),(N,'<f4'),(C,'<f4'),(U,'<f4'),(I,'<i4')):out.extend(np.asarray(a,t).tobytes())
def merge(m,c):
    k=len(m[0]);return [np.concatenate([m[i],c[i]+(k if i==4 else 0)]) for i in range(5)]
def bend(v):
    v=v.copy();v[:,2]=fz(v[:,2]);v[:,1]=v[:,1]*SY;return v
def spare(m):
    # الاحتياط الي بالحوض ينشال
    v,N,C,U,I=m;c=v[I].mean(1);k=~((c[:,2]<-1.35)&(c[:,2]>-3.05)&(abs(c[:,0])<.72)&(c[:,1]>.46)&(c[:,1]<1.12));return [v,N,C,U,I[k]]
for i,p in enumerate(H['parts']):
    t=np.array(p['t'],float);w=p['n'].startswith('Wheel')
    for lv,l in enumerate(p['l']):
        for r in l:
            m=list(arr(b,r))
            if not w and p['n']!='Steering_Wheel':
                if i==0:m=spare(m)
                q=m[0]+t;q=bend(q);nt=t*[1,SY,1];nt[2]=fz(t[2]);m[0]=q-nt
                if i==0:m=merge(m,CAN[1 if r['g']==1 else 0])
            put(r,*m)
    if w:p['t']=[t[0],t[1],float(fz(t[2]))]
    else:p['t']=[float(t[0]),float(t[1]*SY),float(fz(t[2]))]
for r in H['far']:
    m=spare(list(arr(b,r)));m[0]=bend(m[0]);put(r,*merge(m,CAN[1 if r['g']==1 else 0]))
for q in H['plate']:q[1]*=SY;q[2]=float(fz(q[2]))
H['lo']=[-1.147,.005,float(fz(-3.317))];H['hi']=[1.148,2.0*SY+.04,2.394]
hb=json.dumps(H,separators=(',',':')).encode();z=zlib.compress(bytes(out),9)
open(A+'suv.m3d','wb').write(b'M3D1'+struct.pack('<3I',len(hb),len(z),len(out))+hb+z);print(H['lo'],H['hi'],[ (p['n'],np.round(p['t'],2)) for p in H['parts']],len(z))
