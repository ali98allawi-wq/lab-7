"""حركات Mixamo على هيكلنا: نفس طريقة rb.clip بس بأسماء عظام ثانية"""
import sys,os,glob; sys.path.insert(0,'/home/claude/conv'); os.chdir('/home/claude/conv')
from rb import *; import pickle
MX={'pelvis':'Hips','spine_01':'Spine','spine_02':'Spine1','spine_03':'Spine2','neck_01':'Neck','Head':'Head'}
for s,q in (('_l','Left'),('_r','Right')): MX.update({a+s:q+b for a,b in (('clavicle','Shoulder'),('upperarm','Arm'),('lowerarm','ForeArm'),('hand','Hand'),('thigh','UpLeg'),('calf','Leg'),('foot','Foot'),('ball','ToeBase'))})
def mclip(n,fps=30,t0=0.,t1=None):
    p=glob.glob(f'/mnt/user-data/uploads/*-{n}.fbx')[0]; f=fbx.F(p); id={f.name(i).split(':')[-1]:i for i in f.mod}; LK=links(f); J={};R={}
    def wb(i):
        if i in LK: return LK[i]
        M=f.local(i)[0]; q=f.parent(i); return M if q is None else wb(q)@M
    for b in B: M=wb(id[MX[b]]); J[b]=M[:3,3]/100; R[b]=Ro.from_matrix(M[:3,:3]/np.linalg.norm(M[:3,:3],axis=0)).as_matrix()
    fg={s:np.mean([wb(id['%sHand%s1'%(q,k)])[:3,3]/100 for k in ('Index','Middle','Ring','Pinky')],0) for s,q in (('_l','Left'),('_r','Right'))}
    A={b:np.eye(3) for b in B}
    for s,x in (('_l',1.),('_r',-1.)):
        T=np.array([x,0,0]); D=np.array([0,-1.,0])
        A['upperarm'+s]=align(T,J['lowerarm'+s]-J['upperarm'+s]);A['lowerarm'+s]=align(T,J['hand'+s]-J['lowerarm'+s]);A['hand'+s]=align(T,fg[s]-J['hand'+s]);A['thigh'+s]=align(D,J['calf'+s]-J['thigh'+s]);A['calf'+s]=align(D,J['foot'+s]-J['calf'+s])
    cv=f.curves(); te=max(t[-1] for c in cv.values() for v in c.values() for t,_ in v.values()); t1=t1 or te; m=max(2,int(round((t1-t0)*fps))+1); t=np.linspace(t0,t1,m)
    W={b:f.world(id[MX[b]],cv,t) for b in B}; leg=np.linalg.norm(J['calf_l']-J['thigh_l'])+np.linalg.norm(J['foot_l']-J['calf_l']); P=W['pelvis'][:,:3,3]/100
    G={b:(W[b][:,:3,:3]/np.linalg.norm(W[b][:,:3,:3],axis=1,keepdims=True))@R[b].T@A[b] for b in B}; Q=np.zeros((m,len(B),4))
    for i,b in enumerate(B):
        r=G[b] if PAR[b] is None else np.transpose(G[PAR[b]],(0,2,1))@G[b]; q=Ro.from_matrix(r).as_quat()
        for a in range(1,m):
            if q[a]@q[a-1]<0: q[a]*=-1
        Q[:,i]=q
    return Q,P,t1-t0,dict(J=J,leg=leg,hl=W['hand_l'][:,:3,3]/100,hr=W['hand_r'][:,:3,3]/100,fl=W['foot_l'][:,:3,3]/100,fr=W['foot_r'][:,:3,3]/100)
