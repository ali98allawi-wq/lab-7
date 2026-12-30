# فحص الحركات بالأرقام: النعل ويه الأرض، التزحلق الحقيقي للنعل، ودخول الإيدين بالجسم
import pickle,json,struct,numpy as np,sys; sys.path.insert(0,'/home/claude/work')
from scipy.spatial.transform import Rotation as Ro
from scipy.spatial import cKDTree
P=pickle.load(open('/tmp/ch/anim6.pkl','rb')); A=P['A']; BN=P['bones']; at=np.array(P['at'])
f=open('/tmp/ch/ali.bin','rb').read(); h=struct.unpack('<I',f[:4])[0]; J=json.loads(f[4:4+h]); p=4+h; S={}
for q in J['s']:
    n,ni,k=q[3],q[4],q[8]; v=np.frombuffer(f,'<f4',n*3,p).reshape(-1,3); p+=n*20; bi=np.frombuffer(f,'<i4',n*k,p).reshape(-1,k); p+=n*k*4; bw=np.frombuffer(f,'<f4',n*k,p).reshape(-1,k); p+=n*k*4; ix=np.frombuffer(f,'<i4',ni,p).reshape(-1,3); p+=ni*4; S[q[5]]=(v,bi,bw,ix)
B=J['b']; par=[b[1] for b in B]; jt=np.array([b[2:5] for b in B])
def skin(s,q,d):
    M=[]
    for i in range(len(B)):
        r=Ro.from_quat(q[i]).as_matrix() if i<len(q) else np.eye(3); o=jt[i]-(jt[par[i]] if par[i]>=0 else 0)
        if par[i]<0: M.append((r,o+d))
        else: R,T=M[par[i]]; M.append((R@r,T+R@o))
    R=np.array([m[0] for m in M]); T=np.array([m[1]-m[0]@jt[i] for i,m in enumerate(M)]); v,bi,bw,_=s
    return ((np.einsum('nkij,nj->nki',R[bi],v)+T[bi])*bw[:,:,None]).sum(1)
sh=S['shoes']; lf=sh[0][:,0]>0; rest=sh[0][:,1].min(); print('sole rest y',rest.round(4))
def nrm(v,ix):
    n=np.zeros_like(v); c=np.cross(v[ix[:,1]]-v[ix[:,0]],v[ix[:,2]]-v[ix[:,0]]); [np.add.at(n,ix[:,j],c) for j in range(3)]; return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
for k,a in A.items():
    if k=='idle': continue
    Q,D=a['Q'],a['D']; V=[skin(sh,q,d) for q,d in zip(Q,D)]; dt=a['l']/(len(Q)-1); lo=[];sl=[]
    def gy(v):
        if not k.startswith('st_'): return np.zeros(len(v))+rest
        f_=lambda z:np.floor((z-.03+.145)/.29); i=np.minimum(f_(v[:,2]+.02),f_(v[:,2]-.02)) if k=='st_up' else np.maximum(f_(v[:,2]+.02),f_(v[:,2]-.02)); return (1 if k=='st_up' else -1)*.17*i+rest
    for i,v in enumerate(V):
        for side in(lf,~lf): w=v[side]; g=np.maximum(gy(w+[0,0,.0]) if 1 else 0,-9); lo.append(np.sort(w[:,1]-g)[3])
    for side in (lf,~lf):
        for i in range(len(V)-1):
            m=side&((V[i][:,1]-gy(V[i]))<.007)&((V[i+1][:,1]-gy(V[i+1]))<.007)
            if m.sum()>15: sl.append(np.median(np.linalg.norm((V[i+1][m]-V[i][m])[:,[0,2]],axis=1))/dt*100)
    # الإيدين ويه الجسم
    sk=S['skin']; hm=np.isin(sk[1][np.arange(len(sk[1])),sk[2].argmax(1)],[9,17]+list(range(28,58))); pen=0
    for i in range(0,len(Q),3):
        H=skin(sk,Q[i],D[i])[hm]
        for part in('top','bot'):
            v=skin(S[part],Q[i],D[i]); n=nrm(v,S[part][3]); t=cKDTree(v); d,j=t.query(H); s=((H-v[j])*n[j]).sum(1); pen=max(pen,(s[d<.05]).max(initial=0))
    print(f"{k:8s} deepest under floor {min(lo)*100:5.1f} cm  swing height {max(lo)*100:5.1f} cm  sole slide cm/s mean {np.mean(sl) if sl else 0:5.1f} max {np.max(sl) if sl else 0:5.1f} hand-in-body {pen*100:.1f} cm")
