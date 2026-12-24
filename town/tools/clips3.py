"""حركات Mixamo الجديدة -> art/anim3.m3d"""
import sys,os;sys.path.insert(0,'/home/claude/conv');sys.path.insert(0,'/home/claude/repo/mazad/street/tools');os.chdir('/home/claude/conv')
import mix,pack,glob;from mix import *
S='/home/claude/in2/flat/';real=glob.glob
mix.glob.glob=lambda p:([S+p.split('*-')[1]] if '*-' in p and os.path.exists(S+p.split('*-')[1]) else real(p))
a=json.loads if 0 else None
import json,struct
b=open('/home/claude/repo/mazad/art/av_m5.m3d','rb').read();hl=struct.unpack('<I',b[4:8])[0];bn=json.loads(b[16:16+hl])['bones'];at={}
for i,(n,p,x,y,z) in enumerate(bn):at[n]=np.array([x,y,z])+(at[bn[p][0]] if p>=0 else 0)
lg=at['thigh_l'][1]-at['foot_l'][1];pk=pack.Pack();H={}
def put(k,n,loop,t0=0.,t1=None,sp=1.,root=False,cut=None):
    Q,P,l,x=mclip(n,30,t0,t1);K=lg/x['leg'];D=P.copy();
    if root:D=D-np.array([P[0,0],.97,P[0,2]])
    else:
        s=np.linspace(0,1,len(P))[:,None];D=D-(P[-1]-P[0])*s*np.array([1,0,1]) if loop else D;D=D-np.array([D[:,0].mean(),.97,D[:,2].mean()])
    D*=K
    if loop:
        # نهاية الحركة تلتقي ويه بدايتها
        m=min(8,len(Q)//4)
        for i in range(m):
            w=(i+1)/(m+1)*1.;j=len(Q)-m+i;q0=Q[0];q=Q[j]*(1-w)+np.where((Q[j]*q0).sum(-1,keepdims=True)<0,-q0,q0)*w;Q[j]=q/np.linalg.norm(q,axis=-1,keepdims=True);D[j]=D[j]*(1-w)+D[0]*w
    H[k]={'n':len(Q),'len':round(l/sp,4),'o':len(pk.blob),'loop':loop,'d':[round(float(v),3) for v in D[-1]-D[0]]};pk.blob+=np.round(Q,3).astype(np.float32).tobytes()+np.round(D/.885,4).astype(np.float32).tobytes();print(k,H[k]['n'],H[k]['len'],H[k]['d'],'y',D[:,1].min().round(2),D[:,1].max().round(2))
put('dn_hip','Hip Hop Dancing',True);put('dn_samba','Samba Dancing',True);put('dn_belly','Bellydancing',True);put('dn_silly','Silly Dancing',True)
put('swim_m','Swimming',True);put('tread_m','Treading Water',True);put('drink_m','Drinking',False);put('pick_m','Picking Up',False,sp=1.3);put('throw_m','Throw Object',False)
put('shake1','Shaking Hands 1',False);put('shake2','Shaking Hands 2',False)
put('sit_f','Stand To Sit',False,root=True);put('up_f','Sit To Stand',False,root=True);put('sit_m','Stand To Sit (1)',False,root=True);put('up_sm','Sit To Stand (1)',False,root=True);put('edge_m','Swimming To Edge',False,root=True)
pk.save('/tmp/anim3.m3d',H) if 0 else pk.save('anim3.m3d',H);os.replace('out/anim3.m3d','/home/claude/repo/mazad/town/art/anim3.m3d');print(os.path.getsize('/home/claude/repo/mazad/town/art/anim3.m3d')//1024,'KB')
