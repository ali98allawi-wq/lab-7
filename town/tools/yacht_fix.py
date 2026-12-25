"""السفينة: فتحة درج أطول، البلم المطاطي ينزاح، درابزين جديد، بوابة وسلم حبل على الجانبين. python3 yacht_fix.py <داخل> <طالع>"""
import sys,json,struct,zlib,numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
src,dst=sys.argv[1:3];f=open(src,'rb');a,b,c=struct.unpack('<3I',f.read(12));K=json.loads(f.read(a));D=bytearray(zlib.decompress(f.read(b)));q=K['yacht'];assert not q.get('fix')
s=q['s'][0];o=s['o'];n=s['nv'];g=lambda t,k,off:np.frombuffer(bytes(D[o+off*n:o+off*n+n*k*4]),t).reshape(n,k)
V,N,U=[x.astype(float) for x in(g('<f4',3,0),g('<f4',3,12),g('<f4',2,24))];A=np.frombuffer(bytes(D[o+32*n:o+40*n]),'u1').reshape(2,n,4);A=np.concatenate([A[0],A[1]],1).astype(int)
L=[np.frombuffer(bytes(D[i[0]:i[0]+i[1]*12]),'<i4').reshape(-1,3).copy() for i in s['i']]
X=np.concatenate([V,N,U],1);SH=np.array([-.6,0,5.])
# ---- البلم المطاطي وقواعده: القطع الي كلها فوگ السطح
def comp(P,T):
    w=np.unique(np.round(P*2e3).astype(int),axis=0,return_inverse=True)[1].reshape(-1)[T];m=w.max()+1;return connected_components(coo_matrix((np.ones(len(w)*2),(np.r_[w[:,0],w[:,1]],np.r_[w[:,1],w[:,2]])),(m,m)),directed=False)[1][w[:,0]]
def dinghy(P,T):
    c=comp(P,T);r=np.zeros(len(T),bool)
    for k in np.unique(c):
        m=c==k;t=P[T[m]].reshape(-1,3);lo,hi=t.min(0),t.max(0)
        if lo[2]>-15.6 and hi[2]<-13.1 and lo[1]>6.6 and abs(t[:,0]).max()<2.7:r|=m
    return r
mv=np.zeros(n,bool)
for T in L:r=dinghy(V,T);print('dinghy tris',r.sum());mv[np.unique(T[r])]=True
X[mv,:3]+=SH
# ---- طرح صندوق من المثلثات
def cutbox(X,T,A,lo,hi,sel):
    """يشيل من كل مثلث (sel) الجزء الي داخل الصندوق"""
    X=[X];cnt=[len(X[0])];A=[A];out=[];X0=X[0]
    for t in T:
        P=X0[t]
        if not sel(P) or (P[:,:3].max(0)<=lo+1e-6).any() or (P[:,:3].min(0)>=hi-1e-6).any():out.append(t);continue
        poly=[*P]
        for ax in range(3):
            for sg,v in((1,lo[ax]),(-1,hi[ax])):
                ins=[];ous=[];m=len(poly)
                for i in range(m):
                    p,r=poly[i],poly[(i+1)%m];dp,dr=sg*(p[ax]-v),sg*(r[ax]-v)
                    (ins if dp>=0 else ous).append(p)
                    if dp*dr<0:x=p+(r-p)*dp/(dp-dr);ins.append(x);ous.append(x)
                if len(ous)>2:
                    b=cnt[0];X.append(np.array(ous));cnt[0]+=len(ous);
                    if A[0] is not None:A.append(np.repeat(A[0][t[:1]],len(ous),0))
                    out+=[np.array([b,b+i,b+i+1]) for i in range(1,len(ous)-1)]
                poly=ins
                if len(poly)<3:break
            if len(poly)<3:break
    return np.concatenate(X),np.array(out),(np.concatenate(A) if A[0] is not None else None)
flat=lambda P:np.ptp(P[:,1])<.05
HOLE=(np.array([1.08,6.3,-14.45]),np.array([2.09,6.9,-12.9]))
G=[(np.array([3.30,4.02,-13.95]),np.array([3.80,5.05,-12.95])),(np.array([-3.80,4.02,-13.95]),np.array([-3.30,5.05,-12.95]))]
def allcut(X,L,A):
    R=[]
    for T in L:
        X,T,A=cutbox(X,T,A,*HOLE,flat)
        for lo,hi in G:X,T,A=cutbox(X,T,A,lo,hi,lambda P:True)
        R.append(T)
    return X,R,A
X,L,A=allcut(X,L,A)
# ---- قطع جديدة
NX=[];NA=[];NT=[];nb=[len(X)];CT=[]
def quad(p,nn,uv,at):
    NX.append(np.concatenate([p,np.repeat([nn],4,0),uv],1));NA.append(np.repeat([at],4,0));NT.extend([[nb[0],nb[0]+1,nb[0]+2],[nb[0],nb[0]+2,nb[0]+3]]);nb[0]+=4
def beam(p0,p1,w,h,at,uvs=2.,up=(0,1,0)):
    p0,p1=np.array(p0,float),np.array(p1,float);d=p1-p0;l=np.linalg.norm(d);d/=l;up=np.array(up,float);x=np.cross(up,d)
    if np.linalg.norm(x)<.1:x=np.cross([1,0,0],d)
    x/=np.linalg.norm(x);y=np.cross(d,x);k=[(-1,-1),(1,-1),(1,1),(-1,1)];r=[x*i*w/2+y*j*h/2 for i,j in k]
    for i in range(4):
        j=(i+1)%4;m=(r[i]+r[j]);m/=np.linalg.norm(m);quad(np.array([p0+r[i],p0+r[j],p1+r[j],p1+r[i]]),m,np.array([[0,0],[.12,0],[.12,l*uvs],[0,l*uvs]]),at)
    for e,sg in((p0,-1),(p1,1)):quad(np.array([e+z for z in r]),d*sg,np.array([[0,0],[.1,0],[.1,.1],[0,.1]]),at)
def tube(p0,p1,r,at,k=6):
    p0,p1=np.array(p0,float),np.array(p1,float);d=p1-p0;l=np.linalg.norm(d);d/=l;x=np.cross(d,[0,0,1.] if abs(d[2])<.9 else [1.,0,0]);x/=np.linalg.norm(x);y=np.cross(d,x)
    c=[x*np.cos(t)+y*np.sin(t) for t in np.arange(k)*2*np.pi/k]
    for i in range(k):
        j=(i+1)%k;b=nb[0];NX.append(np.array([[*(e+c[z]*r),*c[z],u,v] for e,z,u,v in((p0,i,0,0),(p0,j,.15,0),(p1,j,.15,l*3),(p1,i,0,l*3))]));NA.append(np.repeat([at],4,0));NT.extend([[b,b+1,b+2],[b,b+2,b+3]]);nb[0]+=4
def cbox(lo,hi):
    x0,y0,z0=lo;x1,y1,z1=hi;p=np.array([[x,y,z] for x in(x0,x1) for y in(y0,y1) for z in(z0,z1)]);
    for i in((0,1,3),(0,3,2),(4,7,5),(4,6,7),(0,5,1),(0,4,5),(2,3,7),(2,7,6),(0,2,6),(0,6,4),(1,5,7),(1,7,3)):CT.append(p[list(i)])
ST=[255,255,255,237,181,0,0,0];WOOD=[255,236,205,237,188,0,0,0];ROPE=[214,186,132,237,186,0,0,0];EDGE=[235,232,222,237,186,0,0,0]
# حواف الفتحة
x0,x1,z0,z1=1.08,2.09,-14.45,-13.05
for p,nn in(([[x0,6.43,z0],[x0,6.43,z1],[x0,6.72,z1],[x0,6.72,z0]],(1,0,0)),([[x1,6.43,z0],[x1,6.43,z1],[x1,6.72,z1],[x1,6.72,z0]],(-1,0,0)),([[x0,6.43,z0],[x1,6.43,z0],[x1,6.72,z0],[x0,6.72,z0]],(0,0,1))):quad(np.array(p,float),nn,np.array([[0,0],[1,0],[1,.2],[0,.2]]),EDGE)
# درابزين الفتحة: جانبين وورا، ومفتوح من جهة الطلعة
rx0,rx1,rz=1.0,2.17,-14.53
for h in(7.18,7.62):
    for x in(rx0,rx1):beam([x,h,rz],[x,h,-11.95],.045,.045,ST)
    beam([rx0,h,rz],[rx1,h,rz],.045,.045,ST)
for x in(rx0,rx1):
    for z in(rz,-13.25,-11.95):beam([x,6.70,z],[x,7.64,z],.05,.05,ST)
cbox([rx0-.03,6.72,rz],[rx0+.03,7.64,-11.95]);cbox([rx1-.03,6.72,rz],[rx1+.03,7.64,-11.95]);cbox([rx0,6.72,rz-.03],[rx1,7.64,rz+.03])
# بوابة الجانب وسلم الحبل
for sd in(1,-1):
    for z in(-13.95,-12.95):beam([sd*3.55,3.9,z],[sd*3.55,4.98,z],.07,.07,ST)
    lx=sd*3.93
    for z in(-13.70,-13.20):
        tube([sd*3.55,4.55,z-.25*np.sign(z+13.45)*-1],[sd*3.80,4.02,z],.019,ROPE);tube([sd*3.80,4.02,z],[lx,3.86,z],.019,ROPE);tube([lx,3.86,z],[lx,.45,z],.019,ROPE)
        for k in range(2,13):tube([lx,.3*k-.035,z],[lx,.3*k+.035,z],.034,ROPE)
    for k in range(2,13):tube([lx,.3*k,-13.76],[lx,.3*k,-13.14],.026,WOOD,8)
X=np.concatenate([X]+NX);A=np.concatenate([A]+NA);NT=np.array(NT);L=[np.concatenate([T,NT]) for T in L]
# ---- التصادم
co,cn=q['col'];C=np.frombuffer(bytes(D[co:co+cn*12]),'<f4').reshape(-1,3).astype(float);C=C[:-6] # الميل القديم
CI=np.arange(len(C)).reshape(-1,3);r=dinghy(C,CI);print('col dinghy',r.sum());C[CI[r].reshape(-1)]+=SH
t=C[CI];ce=t.mean(1);st=(ce[:,0]>.95)&(ce[:,0]<2.25)&(ce[:,2]>-15.0)&(ce[:,2]<-11.5)&(t[:,:,1].max(1)>3.8)&(np.abs(t[:,:,0]).max(1)<2.3)&(t[:,:,0].min(1)>.9)&(t[:,:,2].min(1)>-15.0)&(t[:,:,2].max(1)<-11.45);print('stair col removed',st.sum());CI=CI[~st&~r|r]
CX,CL,_=allcut(C,[CI],None);C=CX[CL[0]].reshape(-1,3)
# ميل الدرج: يبدي من الأرضية ويوصل للسطح
r_=np.array([[1.08,3.66,-14.80],[2.09,3.66,-14.80],[2.09,6.72,-11.72],[1.08,6.72,-11.72],[2.09,6.72,-11.3],[1.08,6.72,-11.3]])
C=np.concatenate([C,r_[[0,2,1]],r_[[0,3,2]],r_[[3,4,2]],r_[[3,5,4]],np.array(CT).reshape(-1,3)])
def app(x):
    while len(D)%4:D.append(0)
    p=len(D);D.extend(x);return p
n=len(X);s['o']=app(X[:,:3].astype('<f4').tobytes()+X[:,3:6].astype('<f4').tobytes()+X[:,6:].astype('<f4').tobytes()+A[:,:4].astype('u1').tobytes()+A[:,4:].astype('u1').tobytes());s['nv']=n;s['i']=[[app(T.astype('<i4').tobytes()),len(T)] for T in L];q['col']=[app(C.astype('<f4').tobytes()),len(C)];q['fix']=1
j=json.dumps(K,separators=(',',':')).encode();z=zlib.compress(bytes(D),9);open(dst,'wb').write(struct.pack('<3I',len(j),len(z),len(D))+j+z);print('ok',n,[len(T) for T in L],len(C)//3,len(z)//1024,'KB')
