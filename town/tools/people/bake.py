# people.bin: أجسام وملابس وشعر من MakeHuman (CC0) على هيكل اللعبة
import json,gzip,numpy as np,sys
A='web/assets/'
T={'f':np.float32,'I':np.uint32,'h':np.int16,'H':np.uint16}
def raw(p):return gzip.open(A+p+'.bin.gz').read()
def un(b,L):
    o={}
    for k,l in L.items():
        off,n,t=l[:3];f=l[3] if len(l)>3 else None
        if f:
            u=np.frombuffer(b,np.uint8,n*2,off);v=(u[:n].astype(np.uint16)|(u[n:].astype(np.uint16)<<8)).view(T[t])
            if f=='xyz':v=v.reshape(3,-1).T.ravel()
            o[k]=v
        else:o[k]=np.frombuffer(b,T[t],n,off)
    return o
J=lambda p:json.load(open(A+p+'.json'))
BI=J('base');B=un(raw('base'),BI['layout']);MI=J('macros');M=un(raw('macros'),MI['layout']);M.update(un(gzip.open(A+MI['more']['file']+'.gz').read(),MI['more']['layout']))
RG=J('rig');SK=un(raw('skin'),RG['layout']);MO=J('modifiers');MM=un(raw('modifiers'),MO['layout'])
N=BI['vertexCount'];U=BI['unitsPerMeter'];REST=B['positions'].reshape(-1,3).astype(float)
JO=SK['joints'].reshape(-1,4);WE=SK['weights'].reshape(-1,4)
def tgt(d,n,q):
    i=np.cumsum(d[n+':g'].astype(int))-1+0;return i,d[n+':d'].reshape(-1,3)*q
def comp(k,v):
    o=[]
    for p in MI['macro']['macrotargets'][k]['parts']:
        if p['lowest']<v<p['highest']:
            t=(v-p['lowest'])/(p['highest']-p['lowest'])
            if p.get('low'):o.append((p['low'],1-t))
            if p.get('high'):o.append((p['high'],t))
    return o
def morph(g,age,mus,wt,race,face={}):
    P=REST.copy();G,Ag,Mu,We=[comp(k,v) for k,v in zip(('gender','age','muscle','weight'),(g,age,mus,wt))];S=[];s=sum(race.values())
    for r,w in race.items():
        for a,aw in Ag:
            for q,gw in G:S.append((f'{r}-{q}-{a}',w/s*gw*aw))
    for q,gw in G:
        for a,aw in Ag:
            for m,mw in Mu:
                for w,ww in We:S.append((f'universal-{q}-{a}-{m}-{w}',gw*aw*mw*ww))
    for n,w in S:
        if w>.01 and n+':g' in M:i,d=tgt(M,n,MI['quant']);P[i]+=d*w
    return P
CUBE=RG['cubes']
def point(P,e):
    if 'cube' in e:
        c=CUBE[e['cube']];return P[np.array(c)].mean(0) if not isinstance(c[0],list) else P[c[0][0]:c[0][1]].mean(0)
    return P[np.array(e['mean'])].mean(0)
def point(P,e):return P[np.array(CUBE[e['cube']] if e.get('cube') else e['mean'])].mean(0)
BN=[b['name'] for b in RG['bones']];BP=[b['parent'] for b in RG['bones']]
# هيكل اللعبة: 22 عظم + 6 أصابع
sys.path.insert(0,'/tmp/rg')
import struct,zlib
def m3dhead(p):
    b=open(p,'rb').read();h,z,r=struct.unpack('<3I',b[4:16]);return json.loads(b[16:16+h]),b[16+h:16+h+z],r
G0=m3dhead('/home/claude/repo/mazad/art/hum_m.m3d')[0]['bones'];GN=[b[0] for b in G0];GP=[b[1] for b in G0]
GN+=['fing0','tips0','thumb0','fing1','tips1','thumb1'];hl,hr=GN.index('hand_l'),GN.index('hand_r');GP+=[hl,22,hl,hr,25,hr]
low={n.lower():i for i,n in enumerate(GN)}
def gmap(n):
    if n in low:return low[n]
    if n=='Root':return 0
    if n.startswith('eye'):return low['head']
    s=n[-1];k=0 if s=='l' else 3
    if n.startswith('thumb'):return 22+k+2
    return 22+k+(0 if '_01' in n else 1)
MAP=np.array([gmap(n) for n in BN])
def align(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c=a@b;K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+K+K@K/(1+c)
def rig(P):
    """مفاصل بوضع T: الإيد أفقية والرجل عمودية"""
    H=[point(P,b['head']) for b in RG['bones']];TL=[point(P,b['tail']) for b in RG['bones']];i=lambda n:BN.index(n)
    for s in 'lr':  # نهاية الكف: وسط أصل الصوابع
        TL[i('hand_'+s)]=np.mean([H[i(f'{f}_01_{s}')] for f in('index','middle','ring','pinky')],0)
    R=[np.eye(3)]*len(BN);t=[np.zeros(3)]*len(BN);X={}
    A={}
    for s,x in(('l',1.),('r',-1.)):
        for p in('upperarm','lowerarm','hand'):A[p+'_'+s]=np.array([x,0,0])
        for p in('thigh','calf'):A[p+'_'+s]=np.array([0,-1.,0])
    M=[None]*len(BN);order=sorted(range(len(BN)),key=lambda k:depth(k))
    for k in order:
        p=BP[k];Pm=M[p] if p>=0 else np.eye(4);Rl=np.eye(3)
        n=BN[k]
        # القدم والأصابع ترجع لاتجاهها الأصلي
        if n in A:
            Rw=align(TL[k]-H[k],A[n]);tw={'lowerarm':.35,'hand':.70}.get(n[:-2],0)*(1 if n[-1]=='l' else -1)
            if tw:c_,s_=np.cos(tw),np.sin(tw);Rw=np.array([[1,0,0],[0,c_,-s_],[0,s_,c_]])@Rw if n[-1]=='l' else np.array([[1,0,0],[0,c_,s_],[0,-s_,c_]])@Rw
        elif n.startswith('foot') or n.startswith('ball'):Rw=np.eye(3)
        else:Rw=Pm[:3,:3]
        h=Pm[:3,:3]@H[k]+Pm[:3,3];m=np.eye(4);m[:3,:3]=Rw;m[:3,3]=h-Rw@H[k];M[k]=m
    JT=np.array([M[k][:3,:3]@H[k]+M[k][:3,3] for k in range(len(BN))])
    return np.array(M),JT
def depth(k):
    d=0
    while BP[k]>=0:k=BP[k];d+=1
    return d
def skin(P,j,w,M):
    return np.einsum('vk,vkij,vj->vi',w,M[j][:,:,:3],np.c_[P,np.ones(len(P))])
def gbones(JT):
    """مفاصل اللعبة بالمتر"""
    o=np.zeros((28,3))
    for g,n in enumerate(GN[:22]):o[g]=JT[BN.index(n.lower())]
    for s,k in(('l',22),('r',25)):
        F=lambda q:np.mean([JT[BN.index(f'{f}_{q}_{s}')] for f in('index','middle','ring','pinky')],0)
        o[k]=F('01');o[k+1]=F('02');o[k+2]=JT[BN.index('thumb_01_'+s)]
    return o
def gw(j,w):
    """أوزان على عظام اللعبة: 4 عظام"""
    W=np.zeros((len(j),28))
    for k in range(4):np.add.at(W,(np.arange(len(j)),MAP[j[:,k]]),w[:,k])
    i=np.argsort(-W,1)[:,:4];q=np.take_along_axis(W,i,1);q/=np.maximum(q.sum(1,keepdims=True),1e-6);i[q==0]=0;return i,q
class Item:
    def __init__(s,id):
        s.id=id;s.i=json.load(open(A+f'items/{id}.json'));L=un(raw('items/'+id),s.i['layout']);s.src=L['source'].astype(int);s.uv=L['uv'].reshape(-1,2);s.I=L['indices'].reshape(-1,3).astype(int);s.ref=L['refs'].reshape(-1,3).astype(int);s.w=L['weights'].reshape(-1,3).astype(float);s.off=L['offsets'].reshape(-1,3).astype(float);s.hide=L['delete'].astype(int);n=len(s.ref)
        W=np.zeros((n,len(BN)))
        for r in range(3):
            for k in range(4):np.add.at(W,(np.arange(n),JO[s.ref[:,r],k]),WE[s.ref[:,r],k]*s.w[:,r])
        W[W<.001]=0;s.j=np.argsort(-W,1)[:,:4];s.we=np.take_along_axis(W,s.j,1);z=s.we.sum(1);s.we[z==0,0]=1;s.we/=s.we.sum(1,keepdims=True)
    def fit(s,P):
        """نقاط القطعة الأصلية (قبل تقسيم الصورة)"""
        sc=s.i['scale'];S=np.array([abs(P[sc[a][0],k]-P[sc[a][1],k])/sc[a][2] if sc.get(a) else 1. for k,a in enumerate('xyz')]);return np.einsum('vr,vrk->vk',s.w,P[s.ref])+s.off*S
    def delta(s,d):return np.einsum('vr,vrk->vk',s.w,d[s.ref])
def normals(V,src,I):
    n=np.zeros((src.max()+1,3));f=np.cross(V[I[:,1]]-V[I[:,0]],V[I[:,2]]-V[I[:,0]])
    for k in range(3):np.add.at(n,src[I[:,k]],f)
    n=n[src];return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
def merged(V):
    """نقاط بنفس المكان = نقطة وحدة"""
    _,i=np.unique(np.round(V,5),axis=0,return_inverse=True);return i.ravel()
def comps(I,src):
    from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components as cc
    a=src[I];n=src.max()+1;e=np.r_[a[:,[0,1]],a[:,[1,2]]];_,l=cc(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)),False);return l[a[:,0]]
RACE=dict(african=.12,asian=.1,caucasian=.78);RF=dict(african=.08,asian=.14,caucasian=.78)
BODY=[('m0',1,.45,.6,.5),('m1',1,.42,.45,.28),('m2',1,.45,.95,.55),('m3',1,.5,.4,.88),('f0',0,.42,.5,.45),('f1',0,.42,.45,.25),('f2',0,.45,.45,.78)]
