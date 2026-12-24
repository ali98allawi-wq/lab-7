# معاينة بدون گودو: نفس المجسمات بمتتبع الأشعة
import numpy as np,pickle,struct,subprocess,sys,math,cv2
from PIL import Image
import mb
from mb import MB
sys.path.insert(0,'.')
g=pickle.load(open('g.pkl','rb'));w1=pickle.load(open('w1.pkl','rb'));p=pickle.load(open('p.pkl','rb'));kit=pickle.load(open('kit.pkl','rb'))
try:w2=pickle.load(open('w2.pkl','rb'))
except Exception:w2={}
SC=dict(plain=1,brick=2,stone=2.5,plaster=4,wood=2,metal=2,tile=2,asphalt=6,concrete=4,glass=3,grass=5,lattice=1,sign=1,roof=5,glow=1,leaf=2)
L=sorted(mb.LY,key=mb.LY.get);surf=np.asarray(Image.open('surf.webp').convert('RGB'))
TX=[surf[i*256:(i+1)*256] for i in range(16)]
try:TX[12]=np.asarray(Image.open('signs.webp').convert('RGB'))
except Exception:pass
sdf=np.asarray(Image.open('sdf.webp').convert('RGB'));ox,oz=-140,-420
MT=[[16,1,1,1,.04 if n=='glass' else 0,0,0,i] for i,n in enumerate(L)]
def mats():
    m=[]
    for i,n in enumerate(L):
        if n=='glass':m.append([16,1,1,1,0,0,9,i])
        elif n in('glow',):m.append([16,1,1,1,1.0,0,0,i])
        else:m.append([16,1,1,1,0,0,0,i])
    return m
sc=np.array([SC[n] for n in L],'f4')
def tris(v,i,M=None,tint=(1,1,1),var=None):
    v=v[i.reshape(-1,3)[:,[0,2,1]].ravel()].copy()
    if var is not None:k=v[:,13].reshape(-1,3)[:,0];k=(k<1.5)|(np.abs(k-2-var)<.5);v=v.reshape(-1,3,14)[k].reshape(-1,14)
    if M is not None:
        x,y,z,a,s=M;c,k=math.cos(a),math.sin(a);q=v[:,:3]*s;v[:,0]=q[:,0]*c+q[:,2]*k+x;v[:,1]=q[:,1]+y;v[:,2]=-q[:,0]*k+q[:,2]*c+z;n=v[:,3:6].copy();v[:,3]=n[:,0]*c+n[:,2]*k;v[:,5]=-n[:,0]*k+n[:,2]*c
    col=v[:,6:9]*np.where((v[:,13:14]>.5)&(v[:,13:14]<1.5),np.array(tint)[None],1.);col=np.clip(col,0,1)**2.2
    ly=v[:,12].astype(int);uv=v[:,10:12]/sc[ly][:,None];sg=ly==12;uv[sg]=v[sg,10:12]
    v=v.reshape(-1,3,14);n=len(v);return np.concatenate([v[:,:,:3].reshape(n,9),v[:,:,3:6].reshape(n,9),col.reshape(n,9),uv.reshape(n,6),ly.reshape(n,3)[:,:1]],1).astype('f4')
def ground(cx,cz,r):
    G,D,X0,Z0=g['G'],g['D'],g['X0'],g['Z0'];i0,i1=int((cx-r-X0)//D),int((cx+r-X0)//D);j0,j1=int((cz-r-Z0)//D),int((cz+r-Z0)//D);i0,j0=max(0,i0),max(0,j0);i1,j1=min(G.shape[1]-2,i1),min(G.shape[0]-2,j1);T=[]
    gy_,gx_=np.gradient(G/D);N=np.stack([-gx_,np.ones_like(G),-gy_],-1);N/=np.linalg.norm(N,axis=-1,keepdims=True)
    jj,ii=np.mgrid[j0:j1,i0:i1];jj,ii=jj.ravel(),ii.ravel()
    P=lambda a,b:np.stack([X0+b*D,G[a,b]-.02,Z0+a*D],1)
    a=(jj,ii);b=(jj,ii+1);c=(jj+1,ii+1);d=(jj+1,ii)
    for t in((a,c,b),(a,d,c)):
        q=[P(*k) for k in t];n=[N[k] for k in t];T.append(np.concatenate([*q,*n,np.ones((len(ii),9)),np.zeros((len(ii),6)),np.full((len(ii),1),16)],1))
    return np.concatenate(T).astype('f4')
lamp=pickle.load(open("props.pkl","rb")) if __import__('os').path.exists('props.pkl') else {}
def scene(eye,at,fov,out,W=1500,H=700,spp=10,r=700,near=160,sun=(-.55,.75,.55)):
    cx,cz=(eye[0]+at[0])/2,(eye[2]+at[2])/2;cx+= (at[0]-eye[0])*.5;cz+=(at[2]-eye[2])*.5;T=[ground(cx,cz,r)]
    for dic in(w1['W'],w1['LN'],w2.get('W',{})):
        for (i,j),o in dic.items():
            if abs(i*280+140-cx)<r+140 and abs(j*280+140-cz)<r+140 and len(o.p):v,ix=o.arrays();T.append(tris(v,ix))
    for q in p['INST']:
        d=math.hypot(q['x']-eye[0],q['z']-eye[2])
        if abs(q['x']-cx)>r or abs(q['z']-cz)>r:continue
        K=kit[q['k']];v,ix=K['near'] if d<near else K['far'];h=K['tints'][q['ti']];T.append(tris(v,ix,(q['x'],q['y'],q['z'],q['a'],1),[int(h[k:k+2],16)/255 for k in(0,2,4)],q['v']))
    for nm,key in(('LAMP','lamp'),('PALM','palm'),('TREE','tree')):
        if key in lamp:
            for q in p[nm]:
                if abs(q[0]-cx)<r*.8 and abs(q[2]-cz)<r*.8:v,ix=lamp[key];T.append(tris(v,ix,(q[0],q[1],q[2],q[3] if nm=='LAMP' else q[0]*7,1 if nm=='LAMP' else q[3])))
    T=np.concatenate(T);M=mats()+[[17,1,1,1,0,0,0,16],[11,.02,.13,.17,0,0,0,0]]
    e=3000.;y=-1.6;wt=[]
    for tri in(((-e,y,-e),(e+4000,y,e+4000),(e+4000,y,-e)),((-e,y,-e),(-e,y,e+4000),(e+4000,y,e+4000))):wt.append([*tri[0],*tri[1],*tri[2],0,1,0,0,1,0,0,1,0,*([1]*9),*([0]*6),17])
    T=np.concatenate([T,np.array(wt,'f4')]);tx=TX+[sdf]
    with open('/tmp/w.bin','wb') as f:
        f.write(struct.pack('<4i',0,len(T),len(M),len(tx)));f.write(np.array([*eye,*at,fov,*sun,3.1,2.8,2.35,.22,.42,.78,.74,.83,.93,.56,0,0,0,0],'f4').tobytes());f.write(T.tobytes());f.write(np.array(M,'f4').tobytes())
        for t in tx:f.write(struct.pack('<2i',t.shape[1],t.shape[0]));f.write(t.tobytes())
    print(len(T),flush=True);subprocess.run(['./rtw','/tmp/w.bin','/tmp/w.raw',str(W),str(H),str(spp)],check=True)
    a=(np.clip(np.fromfile('/tmp/w.raw','f').reshape(H,W,3),0,1)*255).astype(np.uint8)
    if spp>=8:a=cv2.fastNlMeansDenoisingColored(a,None,3,4,5,13)
    Image.fromarray(a).save(out,quality=90)
