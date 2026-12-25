"""صور جاهزة بملف واحد: مصغرات الملابس، صور الغرف، والخريطة الجديدة -> data/pics.bin"""
import sys,io,json,struct,zlib,re;sys.path.insert(0,'/home/claude/c5/fit');from av import *
from PIL import Image
R='/home/claude/repo/mazad/town/';b=open(R+'data/fit.bin','rb').read();a,zl,rl=struct.unpack('<3I',b[:12]);H=json.loads(b[12:12+a]);BL=zlib.decompress(b[12+a:])
g=open(R+'goods.gd').read();OUTF=re.findall(r'\["(x\w+)", "([^"]+)", "(x\d+)", (\d+), (\d), "(\w*)", "(\w*)", (\d+)\]',g);print(len(OUTF),'outfits')
Z=256;out={};blob=bytearray()
def save(n,im,q=86):
    f=io.BytesIO();Image.fromarray(im[...,[2,1,0]+([3] if im.shape[2]==4 else [])]).save(f,'WEBP',quality=q,method=6);out[n]=[len(blob),f.tell()];blob.extend(f.getvalue())
def key(im,bg):
    # خلفية شفافة: نرسم على لونين ونحسب الشفافية
    return im
def render(ps,eye,at,fov,W=Z,H_=Z):
    s=3;A=shot(ps,lambda q:q['im'],W*s,H_*s,0,0,eye=eye,at=at,fov=fov,bg=(0,0,0)).astype(np.float32);B=shot(ps,lambda q:q['im'],W*s,H_*s,0,0,eye=eye,at=at,fov=fov,bg=(255,255,255)).astype(np.float32)
    al=1-(B-A).mean(-1)/255;al=np.clip(al,0,1);r=lambda x:cv2.resize(x,(W,H_),interpolation=cv2.INTER_AREA);C=r(A);al=r(al);rgb=np.clip(C/np.maximum(al[...,None],.02),0,255);return np.dstack([np.clip(rgb*1.12+6,0,255),al*255]).astype(np.uint8)
S={}
def smooth(p):return p
for i,n,k,pr,ra,top,bot,gem in OUTF:
    if k not in S:S[k]=split(k)
    a,lab,C=S[k];I=a['I'];V=a['V'].copy();c=comps(V,I);t=np.zeros(len(I),bool)
    # الإيدين نازلة شوية حتى تطلع الصورة مرتبة
    at=a['at']
    for s,j in((1,7),(-1,15)):
        w=a['W']*np.isin(a['B'],[j,j+1,j+2]);w=w.sum(1);th=-s*np.radians(62);p=V-at[j];q=p.copy();q[:,0]=p[:,0]*np.cos(th)-p[:,1]*np.sin(th);q[:,1]=p[:,0]*np.sin(th)+p[:,1]*np.cos(th);V=V+(q-p)*w[:,None]
    A2=dict(a);A2['V']=V
    ix=lambda n:np.frombuffer(BL,'<i4',H['k'][k]['l'][0][n][1],H['k'][k]['l'][0][n][0]).reshape(-1,3)[:,::-1].astype(np.int64)
    def dyed(im,col,lum):
        if not col:return im
        l=(im[...,:3].astype(np.float32)/255)**2.2@np.array([.0722,.7152,.2126],np.float32);d=(np.array([int(col[j:j+2],16)/255 for j in(4,2,0)])**2.2);z=im.copy();z[...,:3]=np.clip((d*np.clip((l/max(lum,.004))**.8,.25,2.)[...,None])**(1/2.2)*255,0,255);return z
    lu=H['k'][k]['lum'];p1=part(A2,None,ix('top'));p1['im']=dyed(a['im'],top,lu[0]);p2=part(A2,None,ix('bot'));p2['im']=dyed(a['im'],bot,lu[1]);sk=lab==2
    ps=[p1,p2]
    cy=.80;y=np.radians(18);save(i,render(ps,[np.sin(y)*3.35,cy+.25,np.cos(y)*3.35],[0,cy,0],30))
def thing(nm):
    q=H['a'][nm];P=np.frombuffer(BL,'<f4',q['nv']*3,q['o']).reshape(-1,3).astype(float);C=np.frombuffer(BL,'<f4',q['nv']*4,q['o']+q['nv']*24).reshape(-1,4);T_=np.frombuffer(BL,'<i4',q['ni'],q['o']+q['nv']*40).reshape(-1,3)[:,::-1]
    if q['m'] in('hat','helm'):P=P*([.086,.128,.112] if q['m']=='helm' else [.090,.082,.108])
    return [dict(p=P,n=P,u=P[:,:2],t=T_[(C[T_[:,0],:3]==cc).all(1)].astype(np.int64),m=dict(col=[1,1,1,1],raw=np.maximum(cc,.05),two=True),im=None) for cc in np.unique(C[:,:3],axis=0)],P,q['m']
for n in H['a']:
    if n.startswith(('strap','neck')):continue
    ps,P,m=thing(n);c=(P.min(0)+P.max(0))/2;r=np.linalg.norm(np.ptp(P,axis=0))/2;yaw=np.radians({'glass':25,'bag':155}.get(m,35));el={'hat':.25,'bag':.18}.get(m,.12);d=r/np.tan(np.radians(15))*.98
    save(n,render(ps,c+[np.sin(yaw)*d,el*d,np.cos(yaw)*d],c,30))
a9=split('x9')
# ماسك
q=H['k']['x9']['l'][0]['acc'];I9=np.frombuffer(BL,'<i4',q[1],q[0]).reshape(-1,3)[:,::-1]
for n,col in(('mask_blue',''),('mask_black','17191d'),('mask_white','eceef0')):
    p=part(a9[0],None,I9);im=a9[0]['im']
    if col:
        l=(im[...,:3].astype(np.float32)/255)**2.2@np.array([.0722,.7152,.2126],np.float32);d=(np.array([int(col[j:j+2],16)/255 for j in(4,2,0)])**2.2);z=im.copy();z[...,:3]=np.clip((d*np.clip((l/.45)**.8,.25,2.)[...,None])**(1/2.2)*255,0,255);p['im']=z
    P=a9[0]['V'][np.unique(I9)];c=(P.min(0)+P.max(0))/2;y=np.radians(25);save(n,render([p],c+[np.sin(y)*.52,.04,np.cos(y)*.52],c,30))
# الوجوه
for k in KS:
    if k not in S:S[k]=split(k)
    a=S[k][0];ps=combo(S[k],S[k]);c=a['at'][5]+[0,.07,0];y=np.radians(15);save('face_'+k,render(ps,c+[np.sin(y)*.86,.05,np.cos(y)*.86],c,26))
# الغرف
def room(n):
    b=open(f'/home/claude/c5/room/room{n}.bin','rb').read();hl=struct.unpack('<I',b[:4])[0];h=json.loads(b[4:4+hl]);r=zlib.decompress(b[4+hl:4+hl+h['z']]);ims=[cv2.cvtColor(np.array(Image.open(io.BytesIO(r[o:o+l])).convert('RGBA')),cv2.COLOR_RGBA2BGRA) for o,l in h['img']];ps=[]
    for s in h['s']:
        o=s['o'];nv=s['nv'];P=np.frombuffer(r,'<f4',nv*3,o).reshape(-1,3).astype(float);U=np.frombuffer(r,'<f4',nv*2,o+24*nv).reshape(-1,2).astype(float);A0=np.frombuffer(r,np.uint8,nv*4,o+32*nv).reshape(-1,4);A1=np.frombuffer(r,np.uint8,nv*4,o+36*nv).reshape(-1,4);T_=np.frombuffer(r,'<i4',s['i'][1]*3,s['i'][0]).reshape(-1,3)[:,::-1];K=np.concatenate([A0[T_[:,0],:3],A1[T_[:,0],:1]],1);u,ix=np.unique(K,axis=0,return_inverse=True);ix=ix.reshape(-1)
        for j,kk in enumerate(u):ps.append(dict(p=P,n=P,u=U,t=T_[ix==j].astype(np.int64),m=dict(col=[1,1,1,1],raw=kk[:3]/255.,two=s['a']=='c'),im=ims[kk[3]]))
    return ps,h
for n in(1,2):
    ps,h=room(n);at=np.array(h['at'][:3]);f=h['at'][3];P=np.concatenate([q['p'][np.unique(q['t'])] for q in ps]);print('room',n,P.min(0).round(1),P.max(0).round(1),at,round(f,2))
    e=at+[0,1.55,0]-np.array([np.sin(f),0,np.cos(f)])*.35;t=e+np.array([np.sin(f+.12),-.22,np.cos(f+.12)]);im=shot(ps,lambda q:q['im'],1280,800,0,0,eye=e,at=t,fov=62,bg=(200,190,175));im=cv2.resize(im,(640,400),interpolation=cv2.INTER_AREA);save(f'room{n}',im,84);cv2.imwrite(f'/tmp/room{n}.jpg',im)
m=cv2.imread('/home/claude/c5/out/map.jpg');np.random.seed(0)
sys.path.insert(0,'/tmp');P1=np.array([-81.675,31.4316]);A_=np.array([-28.6,29.4])
mp=lambda p:np.round((np.asarray(p)-[-1000,-1100])*1.024*16).astype(int)
cv2.circle(m,tuple(mp(P1).tolist()),int(12*1.024*16),(142,196,150),-1,cv2.LINE_AA,4)
w=lambda a,b,c,t:cv2.line(m,tuple(mp(a).tolist()),tuple(mp(b).tolist()),c,t,cv2.LINE_AA,4)
def warp(p):
    p=np.asarray(p,float);u,v=p[...,0],p[...,1]
    return np.stack([u+16*np.sin(v/150+.6)+7*np.sin(u/130),v+17*np.sin(u/190+1.1)+6*np.sin(v/90)],-1)
L=warp(np.array([-104,-10.])*(1-np.linspace(0,1,14))[:,None]+np.array([-66,60.])*np.linspace(0,1,14)[:,None])
for a_,b_ in zip(L,L[1:]):w(a_,b_,(206,224,232),4)
w([-51,29.4],[-40,29.4],(206,224,232),3);cv2.circle(m,tuple(mp(A_).tolist()),int(11.5*1.024*16),(150,206,232),-1,cv2.LINE_AA,4);w([-70,145.3],[-49,145.3],(206,224,232),3)
save('map',m,82)
j=json.dumps(out).encode();open(R+'data/pics.bin','wb').write(struct.pack('<I',len(j))+j+bytes(blob));print(len(blob)//1024,'KB',len(out))
q=list(out);cols=10;big=np.full((-(-(len(q))//cols)*140,cols*140,3),60,np.uint8)
for i,n in enumerate(q):
    if n in('map','room1','room2'):continue
    im=np.array(Image.open(io.BytesIO(bytes(blob[out[n][0]:out[n][0]+out[n][1]]))).convert('RGBA').resize((136,136)));y,x=i//cols*140,i%cols*140;al=im[...,3:]/255.;big[y:y+136,x:x+136]=big[y:y+136,x:x+136]*(1-al)+im[...,[2,1,0]]*al;cv2.putText(big,n,(x+2,y+134),0,.38,(255,255,255),1)
cv2.imwrite('/tmp/pics.jpg',big);cv2.imwrite('/tmp/mapn.jpg',m[1000:1450,750:1200])
