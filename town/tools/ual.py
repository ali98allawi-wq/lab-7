"""حركات الملاكمة والضربة من Quaternius Universal Animation Library (CC0) -> anim4.m3d"""
import json,numpy as np,sys,os,struct
from scipy.spatial.transform import Rotation as R,Slerp
D='/home/claude/ual/r/glTF/';g=json.load(open(D+'AnimationLibrary_Godot_Standard.gltf'));B=open(D+'AnimationLibrary_Godot_Standard.bin','rb').read();N=g['nodes'];nm={n.get('name'):i for i,n in enumerate(N)};par={c:i for i,n in enumerate(N) for c in n.get('children',[])}
def acc(i):
    a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];k={'SCALAR':1,'VEC3':3,'VEC4':4}[a['type']];return np.frombuffer(B,'<f4',a['count']*k,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],k)
MAP={'pelvis':'DEF-hips','spine_01':'DEF-spine.001','spine_02':'DEF-spine.002','spine_03':'DEF-spine.003','neck_01':'DEF-neck','Head':'DEF-head'}
for s,S in(('l','L'),('r','R')):
    for a,b in(('clavicle','shoulder'),('upperarm','upper_arm'),('lowerarm','forearm'),('hand','hand'),('thigh','thigh'),('calf','shin'),('foot','foot'),('ball','toe')):MAP[f'{a}_{s}']=f'DEF-{b}.{S}'
def world(name,t):
    a=next(x for x in g['animations'] if x['name']==name);ch={}
    for c in a['channels']:
        s=a['samplers'][c['sampler']];ch[(c['target']['node'],c['target']['path'])]=(acc(s['input'])[:,0],acc(s['output']))
    W={};P={}
    def go(i):
        if i in W:return
        n=N[i];k=(i,'rotation')
        if k in ch and len(ch[k][0])>1:T,q=ch[k];r=Slerp(T,R.from_quat(q))(np.clip(t,T[0],T[-1]))
        else:q=ch[k][1][0] if k in ch else n.get('rotation',[0,0,0,1]);r=R.from_quat(np.tile(q,(len(t),1)))
        k=(i,'translation');x=np.array([np.interp(t,ch[k][0],ch[k][1][:,j]) for j in range(3)]).T if k in ch else np.tile(n.get('translation',[0,0,0]),(len(t),1))
        if i in par:go(par[i]);P[i]=P[par[i]]+W[par[i]].apply(x);W[i]=W[par[i]]*r
        else:P[i]=x;W[i]=r
    for b in MAP.values():go(nm[b])
    return W,P,a
def dur(n):a=next(x for x in g['animations'] if x['name']==n);return max(acc(s['input'])[-1,0] for s in a['samplers'])
b=open('/home/claude/repo/mazad/art/av_m5.m3d','rb').read();hl=struct.unpack('<I',b[4:8])[0];bn=json.loads(b[16:16+hl])['bones']
W0,P0,_=world('A_TPose',np.zeros(1));leg=P0[nm['DEF-thigh.L']][0,1]-P0[nm['DEF-foot.L']][0,1];K=.7957/leg;hy=P0[nm['DEF-hips']][0,1]
def clip(n,fps=30,t0=0.,t1=None):
    t1=t1 or dur(n);t=np.linspace(t0,t1,int(round((t1-t0)*fps))+1);W,P,_=world(n,t);G=[];Q=[]
    for k,p,*_ in bn:
        i=nm[MAP[k]];w=W[i]*R.from_quat(np.tile(W0[i].as_quat()[0],(len(t),1))).inv();G.append(w);q=(G[p].inv()*w if p>=0 else w).as_quat()
        for f in range(1,len(q)):
            if q[f]@q[f-1]<0:q[f]*=-1
        Q.append(q)
    return np.stack(Q,1),(P[nm['DEF-hips']]-P0[nm['DEF-hips']][0])*K,t1-t0,(W,P)
if __name__=='__main__':
    for n in('Punch_Enter','Punch_Jab','Punch_Cross','Hit_Chest','Hit_Head','Idle_Loop','Death01'):
        Q,P,l,(W,X)=clip(n);h=[X[nm[f'DEF-hand.{s}']]*K for s in'LR'];print(n,round(float(l),2),'root',P[0].round(2),P[-1].round(2),'L z',h[0][::3,2].round(2),'R z',h[1][::3,2].round(2))
def build():
    sys.path.insert(0,'/home/claude/conv');os.chdir('/home/claude/conv');import pack
    pk=pack.Pack();H={}
    MI=[next(j for j,b in enumerate(bn) if b[0]==(n[:-2]+('_r' if n.endswith('_l') else '_l') if n[-2:] in('_l','_r') else n)) for n,*_ in bn]
    def put(k,n,t0,t1,sp,hit,mir=False,hold=0.):
        Q,P,l,_=clip(n,30,t0,t1);P=P.copy()
        if mir:Q=Q[:,MI]*[1,-1,-1,1];P=P*[-1,1,1]
        if hold:
            m=int(hold*30*sp);Q=np.concatenate([Q,np.repeat(Q[-1:],m,0)]);P=np.concatenate([P,np.repeat(P[-1:],m,0)]);l+=m/30
        H[k]={'n':len(Q),'len':round(float(l/sp),4),'o':len(pk.blob),'loop':False,'hit':round((hit-t0)/sp,3)};pk.blob+=np.round(Q,3).astype(np.float32).tobytes()+np.round(P/.885,4).astype(np.float32).tobytes();print(k,H[k])
    put('box_j','Punch_Jab',.0,.70,1.12,.20,hold=.28);put('box_c','Punch_Cross',.06,.86,1.15,.32,hold=.28);put('box_h','Punch_Cross',.06,.86,1.15,.32,True,hold=.28)
    put('hurt1','Hit_Head',0,.4167,.80,.1);put('hurt2','Hit_Chest',0,.3333,.70,.1)
    pk.save('anim4.m3d',H);os.replace('out/anim4.m3d','/home/claude/repo/mazad/town/art/anim4.m3d');print(os.path.getsize('/home/claude/repo/mazad/town/art/anim4.m3d'))
if __name__=='__main__':build()
