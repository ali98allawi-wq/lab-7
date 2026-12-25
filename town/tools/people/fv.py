import os,sys;os.chdir('/tmp/rg');sys.path.insert(0,'/tmp/rg')
import struct,json,zlib,numpy as np,cv2
from gl import *
F=open('/home/claude/repo/mazad/town/data/people.bin','rb').read();hl=struct.unpack('<I',F[:4])[0];H=json.loads(F[4:4+hl]);O=4+hl
def g(r,t,k=1):a=np.frombuffer(zlib.decompress(F[O+r[0]:O+r[0]+r[1]]),t);return a.reshape(-1,k) if k>1 else a
IM={}
def im(k):
    if k=='':return np.full((8,8,4),255,np.uint8)
    if k not in IM:
        m=cv2.imdecode(np.frombuffer(zlib.decompress(F[O+H['t'][k][0]:O+H['t'][k][0]+H['t'][k][1]]),np.uint8),-1);IM[k]=m if m.shape[2]==4 else cv2.cvtColor(m,cv2.COLOR_BGR2BGRA)
    return IM[k]
def md(p):b=open(p,'rb').read();a,z,r=struct.unpack('<3I',b[4:16]);return json.loads(b[16:16+a]),zlib.decompress(b[16+a:16+a+z])
RP='/home/claude/repo/mazad/'
AN={};HB=md(RP+'art/hum_m.m3d')[0]['bones']
for p in('art/anim.m3d','street/anim2.m3d','town/art/anim3.m3d'):
    if os.path.exists(RP+p):
        h,b=md(RP+p)
        for k,q in h.items():AN[k]=(q,b)
def qm(q):x,y,z,w=q/np.linalg.norm(q);return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def mats(b,clip,t,curl=(.42,.4,.1)):
    BN=H['b'][b];R=[np.eye(3)]*28;pos=np.array([x[2:] for x in BN],float);at=[]
    for i,x in enumerate(BN):at.append(pos[i]+(at[x[1]] if x[1]>=0 else 0))
    if clip:
        q,bl=AN[clip];n=int(q['n']);f=int(t*(n-1));r=np.frombuffer(bl,'<f4',n*22*4,int(q['o'])).reshape(n,22,4);p=np.frombuffer(bl,'<f4',n*3,int(q['o'])+n*22*16).reshape(n,3)
        for i in range(22):R[i]=qm(r[f,i])
        pos[0]=pos[0]+p[f]*.885
        for i in(0,1):
            for k in range(3):a=curl[k]*(-1 if i==0 else 1);c,s=np.cos(a),np.sin(a);R[22+i*3+k]=np.array([[c,-s,0],[s,c,0],[0,0,1]])
    W=[]
    for i,x in enumerate(BN):
        m=np.eye(4);m[:3,:3]=R[i];m[:3,3]=pos[i];W.append(W[x[1]]@m if x[1]>=0 else m)
    o=[]
    for i in range(28):m=np.eye(4);m[:3,3]=-at[i];o.append(W[i]@m)
    return np.array(o)
def dye(m,lum,c):
    c=np.array([int(c[i:i+2],16) for i in(4,2,0)])/255.;a=(m[...,:3]/255.)**2.2;l=a@[.0722,.7152,.2126];d=(c**2.2)*np.clip((l/max(lum,.004))**.8,.25,2.)[...,None];r=m.copy();r[...,:3]=np.clip(d,0,1)**(1/2.2)*255;return r
def man(w,clip=None,t=0.,lv=0,at=(0,0,0),yaw=0):
    """w: {b,skin,parts:[(مفتاح,لون)],face:{},beard,hair}"""
    b=w['b'];sx=b[0];bn=H['b'][b];jy=lambda q:np.cumsum([0]) ;out=[];M=mats(b,clip,t)
    def J(k,i):
        o=np.zeros(3)
        while i>=0:o+=H['b'][k][i][2:];i=H['b'][k][i][1]
        return o
    dh=J(b,5)-J(sx+'0',5);hid=np.zeros(H['p']['skin']['nv'],bool)
    for k,_ in w['parts']:
        p=H['p'][k]
        if 'h' in p:hid|=g(p['h'],np.uint8)>0
    for k,c in [('skin',None)]+list(w['parts']):
        p=H['p'][k];V=g(p['v'].get(b,p['v'].get(sx+'0')),'<f4',3).astype(float).copy();n=g(p['n'].get(sx,p['n'].get('')),'<f4',3).astype(float);
        for fk,s in (w.get('face') or {}).items():
            q=(p.get('d') or {}).get(sx+fk)
            if q:
                r=zlib.decompress(F[O+q[1]:O+q[1]+q[2]]);i=np.frombuffer(r,'<i4',q[0]);V[i]+=np.frombuffer(r,'<f4',q[0]*3,q[0]*4).reshape(-1,3)*s
        if b not in p['v']:V+=dh
        bi=g(p['bi'],'<i4',4);bw=g(p['bw'],'<f4',4).astype(float);bw=bw/bw.sum(1,keepdims=True);X=np.einsum('vk,vkij->vij',bw,M[bi]);V=np.einsum('vij,vj->vi',X,np.c_[V,np.ones(len(V))])[:,:3];n=np.einsum('vij,vj->vi',X[:,:3,:3],n)
        I=g(p['i'][lv],'<i4',3)[:,::-1]
        if k=='skin':I=I[hid[I].sum(1)<(1 if lv==0 else 2)]
        T_=im(w['skin'] if k=='skin' else(w.get('eyes','eye_brown') if p['slot']=='eyes' else p['tx']))
        if k=='skin' and w.get('beard'):
            a=cv2.resize(im('beard')[...,0],(2048,2048)).astype(float)[...,None]/255*w['beard'];hc=np.array([int(w['hc'][i:i+2],16) for i in(4,2,0)]);T_=T_.copy();T_[...,:3]=T_[...,:3]*(1-a)+hc*a
        if c:T_=dye(T_,p['lum'],c)
        cy,sy=np.cos(yaw),np.sin(yaw);Ry=np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]]);out.append(dict(p=V@Ry.T+at,n=n@Ry.T,u=g(p['uv'],'<f4',2).astype(float),t=I.astype(np.int64),m=dict(col=[1,1,1,1],raw=np.ones(3),two=True),im=T_))
    return out
T=lambda q:q['im']
