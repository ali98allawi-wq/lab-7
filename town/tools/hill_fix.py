import struct,zlib,json,numpy as np,sys
SRC,DST=sys.argv[1:3]
f=open(SRC,'rb').read()
a,al,b,c=struct.unpack('<4I',f[:16]);J=json.loads(zlib.decompress(f[16:16+a]));dat=bytearray(zlib.decompress(f[16+a:16+a+b]))
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
KB=.15;L=80.
arr=lambda o,n,k=3:np.frombuffer(dat,'<f4',n*k,o).reshape(-1,k).copy()
def put(o,v):
    b=v.astype('<f4').tobytes();dat[o:o+len(b)]=b
ends=[]
N=J['nav']['n']
for e in J['nav']['e']:
    if e['k']!='hill':continue
    p=np.array(e['p'])
    for q,n in((p,N[e['a']]),(p[::-1],N[e['b']])):
        if n[1]<5:ends.append((q.copy(),np.array(n),e['hw']))
def near(P,q):
    A=q[:-1][:,[0,2]];B=q[1:][:,[0,2]];AB=B-A;l=np.linalg.norm(AB,axis=1);s0=np.r_[0,np.cumsum(l)][:-1]
    best=np.full(len(P),1e9);S=np.zeros(len(P));raw=np.zeros(len(P))
    for i in range(len(A)):
        if s0[i]>L+40:break
        t=((P-A[i])@AB[i])/l[i]**2;tc=np.clip(t,0,1);d=np.linalg.norm(P-(A[i]+tc[:,None]*AB[i]),axis=1);m=d<best
        best=np.where(m,d,best);S=np.where(m,s0[i]+tc*l[i],S)
        if i==0:raw=t*l[0]
    return S,best,raw
RT=[];WK=[]
def cover(x,z):
    A,B,C=RT[:,0],RT[:,1],RT[:,2]
    f=lambda a,b:(b[:,0]-a[:,0])*(z-a[:,1])-(b[:,1]-a[:,1])*(x-a[:,0])
    u,v,w=f(A,B),f(B,C),f(C,A);e=1e-3
    return (((u>=-e)&(v>=-e)&(w>=-e))|((u<=e)&(v<=e)&(w<=e))).any()
def terr_cap(x,z,near):
    n=sum(cover(x+a,z+b) for a,b in((.12,0),(-.12,0),(0,.12),(0,-.12)))
    if n==4:return -.45
    if n and (len(WK)==0 or np.min(np.hypot(WK[:,0]-x,WK[:,1]-z))>1.2):return -.01
    return KB
def deform(V,kind,road=None,terr=None):
    V=V.copy()
    for q,n,hw in ends:
        y0=q[0][1];P=V[:,[0,2]];c=np.linalg.norm(P-q[0][[0,2]],axis=1);k=np.where(c<L+45)[0]
        if not len(k):continue
        S,D,raw=near(P[k],q);Y=V[k,1];back=(S<=1e-6)&(raw<.02)
        up=~back;Y2=Y.copy()
        lat=1-ss(10,30,D)
        Y2[up]=Y[up]-y0*(1-ss(0,L,S[up]))*lat[up]
        Y2[up]=np.maximum(Y2[up],np.minimum(Y[up],0.))
        w=1-ss(16,30,c[k])
        cap=np.where(road[k],0.,float(KB)) if road is not None else np.full(len(k),0. if kind=='hh' else KB)
        if kind=='paint':cap=np.full(len(k),.014)
        if terr is not None:
            for i in np.where(back&terr[k]&(c[k]<32)&(Y>-.45))[0]:cap[i]=terr_cap(P[k[i],0],P[k[i],1],None)
        b_=back&(Y>cap)&(Y<y0+.6)
        if road is not None and kind!='paint':b_|=back&road[k]&(abs(Y)<.3)
        Y2[b_]=Y[b_]*(1-w[b_])+cap[b_]*w[b_]
        V[k,1]=Y2
    return V
key=lambda V:[tuple(x) for x in np.round(V*200).astype(int)]
roads=set();G={}
for k,e in J['ch'].items():
    if 'g' in e:
        o,nv,ni=map(int,e['g'][:3]);v=arr(o,nv);l=np.frombuffer(dat,np.uint8,nv*4,o+nv*24).reshape(-1,4)[:,0].copy();G[k]=(o,nv,ni,v,l)
        c=np.min([np.linalg.norm(v[:,[0,2]]-q[0][[0,2]],axis=1) for q,_,_ in ends],0);m=(l==0)&(c<L+45);roads|=set(key(v[m]))
terrk=set()
for k,(o,nv,ni,v,l) in G.items():
    c=np.min([np.linalg.norm(v[:,[0,2]]-q[0][[0,2]],axis=1) for q,_,_ in ends],0)
    if c.min()>60:continue
    terrk|=set(key(v[(l==11)&(c<60)]));I=np.frombuffer(dat,'<i4',ni*3,o+nv*28).reshape(-1,3).copy();t=I[(l[I[:,0]]==0)&(c[I].min(1)<45)];RT+=list(v[t][:,:,[0,2]]);WK+=list(v[np.isin(l,[1,2,3])&(c<45)][:,[0,2]])
RT=np.array(RT);WK=np.array(WK);print('near road tris',len(RT),'walk pts',len(WK))
terrk-=roads
# corners before deform
tri=[]
for q,n,hw in ends:
    Q=q[0];R=[]
    for k,(o,nv,ni,v,l) in G.items():
        r=np.linalg.norm(v[:,[0,2]]-Q[[0,2]],axis=1);m=(l==0)&(abs(r-hw)<.06)&(abs(v[:,1]-Q[1])<.05);R+=list(v[m])
    R=np.unique(np.round(np.array(R),3),axis=0);print('corners',Q.round(2),R.round(2).tolist())
    d=(q[1]-q[0])[[0,2]];d/=np.linalg.norm(d);sd=(R[:,0]-Q[0])*-d[1]+(R[:,2]-Q[2])*d[0]
    for s in(-1,1):
        g=R[np.sign(sd)==s]
        i,j=max(((i,j) for i in range(len(g)) for j in range(len(g))),key=lambda t:np.linalg.norm(g[t[0]]-g[t[1]]))
        print(' side',s,'gap %.2f m'%np.linalg.norm(g[i]-g[j]))
        T=np.array([Q,g[i],g[j]]);T[:,1]=0.
        nn=np.cross(T[1]-T[0],T[2]-T[0]);
        if nn[1]<0:T=T[[0,2,1]]
        tri.append(T)
for k,e in J['ch'].items():
    for t in('g','p','r','f'):
        if t not in e:continue
        o,nv=map(int,e[t][:2])
        if t=='f':
            v=arr(o,nv)
        else:v=arr(o,nv)
        c=np.min([np.linalg.norm(v[:,[0,2]]-q[0][[0,2]],axis=1) for q,_,_ in ends],0) if len(v) else np.array([9e9])
        if c.min()>L+45:continue
        ky=key(v);rd=np.array([x in roads for x in ky]);te=np.array([x in terrk for x in ky])
        put(o,deform(v,'paint' if t=='p' else t,rd,te if t in'gf' else None))
    # hh below
h=J['h'];n_=h[1]*h[2];hh=arr(h[0],n_,1).reshape(h[2],h[1])
X,Z=np.meshgrid(h[3]+np.arange(h[1])*4.,h[4]+np.arange(h[2])*4.);V=np.stack([X.ravel(),hh.ravel(),Z.ravel()],1);put(h[0],deform(V,'hh')[:,1].reshape(h[2],h[1]))
for e in J['nav']['e']:
    if e['k']=='hill':e['p']=deform(np.array(e['p'],float),'p',np.ones(len(e['p']),bool)).round(3).tolist()
for i in J['ins']:
    v=deform(np.array([[i[1],i[2],i[3]]],float),'ins')[0,1]
    if abs(v-i[2])>.01:print('ins',i,v);i[2]=round(float(v),3)
tn=0
for t in J['trees']:
    if len(t)>4:
        v=deform(np.array([[t[1],t[4],t[2]]],float),'hh')[0,1]
        if abs(v-t[4])>.005:t[4]=round(float(v),3);tn+=1
print('trees moved',tn)
def ck(p):return f"{int(np.floor(p[0]/96))},{int(np.floor(p[2]/96))}"
def add(o_b):
    while len(dat)%4:dat.append(0)
    o=len(dat);dat.extend(o_b);return o
for T in tri:
    k=ck(T.mean(0));e=J['ch'][k];o,nv,ni=map(int,e['g'][:3])
    P=np.vstack([arr(o,nv),T]);NN=np.vstack([arr(o+nv*12,nv),[[0,1,0]]*3]);C=bytes(dat[o+nv*24:o+nv*28])
    rl=[i for i in range(nv) if dat[o+nv*24+i*4]==0][0];C+=C[rl*4:rl*4+4]*3
    I=np.frombuffer(dat,'<i4',ni*3,o+nv*28).tolist()
    # Godot front faces are clockwise: copy the winding of an existing flat road triangle
    t0=next(t for t in np.array(I).reshape(-1,3) if C[t[0]*4]==0 and np.ptp(P[t][:,1])<.2)
    w=np.cross(P[t0[1]]-P[t0[0]],P[t0[2]]-P[t0[0]])[1]
    I+=[nv,nv+1,nv+2] if w>0 else [nv,nv+2,nv+1]
    e['g'][0]=add(P.astype('<f4').tobytes()+NN.astype('<f4').tobytes()+C+np.array(I,'<i4').tobytes());e['g'][1]=nv+3;e['g'][2]=ni+1
    fo,fn=map(int,e['f'][:2]);F=arr(fo,fn);w=np.cross(F[1::3]-F[0::3],F[2::3]-F[0::3])[:,1];U=T if (w>0).sum()>(w<0).sum() else T[[0,2,1]]
    e['f'][0]=add(np.vstack([F,U]).astype('<f4').tobytes());e['f'][1]=fn+3
j=json.dumps(J,separators=(',',':'),ensure_ascii=False).encode();jz=zlib.compress(j,9);dz=zlib.compress(bytes(dat),9)
open(DST,'wb').write(struct.pack('<4I',len(jz),len(j),len(dz),len(dat))+jz+dz);print('ok',len(jz)+len(dz))
