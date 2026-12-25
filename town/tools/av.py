import sys,os;os.chdir('/tmp/rg');sys.path.insert(0,'/tmp/rg')
import struct,json,zlib,numpy as np,cv2
from gl import *
D0='/home/claude/repo/mazad/town/'
def load(k,lv=0):
    b=open(f'{D0}art/av_{k}.m3d','rb').read();hl,zl,rl=struct.unpack('<3I',b[4:16]);h=json.loads(b[16:16+hl]);r=zlib.decompress(b[16+hl:16+hl+zl]);q=h['lod'][lv];n=q['nv'];o=q['o'];g=lambda c,t:None
    V=np.frombuffer(r,'<f4',n*3,o).reshape(-1,3).astype(float);o+=n*12;N=np.frombuffer(r,'<f4',n*3,o).reshape(-1,3).astype(float);o+=n*12;U=np.frombuffer(r,'<f4',n*2,o).reshape(-1,2).astype(float);o+=n*8;B=np.frombuffer(r,'<i4',n*4,o).reshape(-1,4);o+=n*16;W=np.frombuffer(r,'<f4',n*4,o).reshape(-1,4);o+=n*16;I=np.frombuffer(r,'<i4',q['ni'],o).reshape(-1,3)[:,::-1]
    at=[]
    for nm,p,x,y,z in h['bones']:at.append(np.array([x,y,z])+(at[p] if p>=0 else 0))
    im=cv2.imread(f'{D0}data/pp_{k}.png',-1);im=im if im.shape[2]==4 else cv2.cvtColor(im,cv2.COLOR_BGR2BGRA)
    return dict(V=V,N=N,U=U,B=B,W=W,I=I,at=np.array(at),im=im,names=[x[0] for x in h['bones']],h=h)
def part(a,sh=None,I=None):
    return dict(p=a['V']+(0 if sh is None else sh),n=a['N'],u=a['U'],t=(a['I'] if I is None else I).astype(np.int64),m=dict(col=[1,1,1,1],raw=np.ones(3),two=True),im=a['im'])
T=lambda q:q['im']
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
def comps(V,I):
    w=np.unique(np.round(V*4e3).astype(np.int64),axis=0,return_inverse=True)[1].reshape(-1);f=w[I];n=w.max()+1
    c=connected_components(coo_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),(n,n)),directed=False)[1];return c[f[:,0]]
def tricol(a):
    uv=a['U'][a['I']].mean(1);h,w=a['im'].shape[:2];x=np.clip((uv[:,0]%1*w).astype(int),0,w-1);y=np.clip((uv[:,1]%1*h).astype(int),0,h-1);return a['im'][y,x]
KS=['x6','x7','x9','x10','x11','x12','x1','x2','x3','x4','x5']
def isskin(c):b,g,r=[float(x) for x in c[:3]];return r>g*1.08 and r>b*1.12 and g>=b*.86 and r>75
def split(k,lv=0):
    a=load(k,lv);I=a['I'];c=comps(a['V'],I);C=tricol(a);ny=a['at'][4][1];lab=np.zeros(len(I),int) # 0 ملابس 1 راس 2 جلد أطراف 3 شعر/عيون 4 لبسة راس
    u,n=np.unique(c,return_counts=True);hc=None
    for q in u[np.argsort(-n)]:
        m=c==q;P=a['V'][I[m]].reshape(-1,3);lo,hi=P[:,1].min(),P[:,1].max();md=np.median(C[m],0)
        if hc is None and hi>ny+.13 and lo<ny+.06 and isskin(md):lab[m]=1;hc=q
        elif lo>ny+.02:lab[m]=3
        elif isskin(md) and m.sum()>20 and ((abs(P[:,0]).min()>.26) or hi<.62):lab[m]=2
    return a,lab,C
lin_=lambda c:(np.asarray(c,float)/255)**2.2
def tone(a,lab,C,w):
    m=lab==w
    if not m.any():return None
    y=a['V'][a['I']].mean(1);ok=m&(C[:,2]>60);return lin_(np.median(C[ok],0)[:3])
def combo(A,B):
    a,la,Ca=A;b,lb,Cb=B;na=a['at'][4];nb=b['at'][4];sh=b['at'][4]-a['at'][4]
    ya=a['V'][a['I']];same=a is b
    keep=(la==1)&((ya[:,:,1].max(1)>na[1]-.025) if not same else True)|(la==3)
    yb=b['V'][b['I']][:,:,1]
    bod=(lb==0);chest=(lb==1)&(yb.min(1)<nb[1]+.0);limb=(lb==2)|chest
    # الوجه: لون الخد
    fa=(la==1)&(ya[:,:,1].mean(1)>na[1]+.05)&(ya[:,:,1].mean(1)<na[1]+.12)&(ya[:,:,2].mean(1)>.02);tf=lin_(np.median(Ca[fa],0)[:3])
    fb=(lb==1)&(yb.mean(1)>nb[1]+.0)&(yb.mean(1)<nb[1]+.12);tb=tone(b,lb,Cb,2)
    if tb is None:tb=lin_(np.median(Cb[fb],0)[:3])
    r=np.clip(tf/tb,.35,2.4)**(1/2.2);im=b['im'].copy();im[...,:3]=np.clip(im[...,:3]*r,0,255)
    ps=[part(a,sh,a['I'][keep]),part(b,None,b['I'][bod])]
    if limb.any():q=part(b,None,b['I'][limb]);q['im']=im if not same else b['im'];ps.append(q)
    return ps
