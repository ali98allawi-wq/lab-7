import json,struct,numpy as np,cv2,ctypes,os
from urllib.parse import unquote
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32};NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def mat(n):
    if 'matrix' in n: return np.array(n['matrix'],float).reshape(4,4).T
    m=np.eye(4);x,y,z,w=n.get('rotation',[0,0,0,1]);s=n.get('scale',[1,1,1])
    m[:3,:3]=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])*np.array(s)
    m[:3,3]=n.get('translation',[0,0,0]);return m
class GL:
    def __init__(s,p):
        s.path=p;b=open(p,'rb').read();s.dir=os.path.dirname(p);s.bin=None
        if b[:4]==b'glTF':
            n=struct.unpack('<I',b[12:16])[0];s.J=json.loads(b[20:20+n]);o=20+n;l=struct.unpack('<I',b[o:o+4])[0];s.bin=b[o+8:o+8+l]
        else:s.J=json.loads(b)
        s.B=[s.bin if 'uri' not in q else open(os.path.join(s.dir,unquote(q['uri'])),'rb').read() for q in s.J.get('buffers',[])];s.ic={}
    def acc(s,i):
        a=s.J['accessors'][i];k=NC[a['type']];t=CT[a['componentType']]
        if 'bufferView' not in a:return np.zeros((a['count'],k),np.float32)
        v=s.J['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);st=v.get('byteStride',0);sz=np.dtype(t).itemsize*k
        if st and st!=sz:
            r=np.frombuffer(s.B[v['buffer']],np.uint8,st*(a['count']-1)+sz,o);r=np.lib.stride_tricks.as_strided(r,(a['count'],sz),(st,1)).copy().view(t).reshape(-1,k)
        else:r=np.frombuffer(s.B[v['buffer']],t,a['count']*k,o).reshape(-1,k)
        if a.get('normalized'):r=r.astype(np.float32)/np.iinfo(t).max
        return r
    def img(s,ti):
        """BGRA لصورة الخامة"""
        if ti is None:return None
        T=s.J['textures'][ti];i=T.get('source');i=T.get('extensions',{}).get('EXT_texture_webp',{}).get('source',i)
        if i in s.ic:return s.ic[i]
        q=s.J['images'][i];b=open(os.path.join(s.dir,unquote(q['uri'])),'rb').read() if 'uri' in q else (lambda v:s.B[v['buffer']][v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']])(s.J['bufferViews'][q['bufferView']])
        m=cv2.imdecode(np.frombuffer(b,np.uint8),cv2.IMREAD_UNCHANGED)
        if m.dtype==np.uint16:m=(m>>8).astype(np.uint8)
        if m.ndim==2:m=cv2.cvtColor(m,cv2.COLOR_GRAY2BGR)
        if m.shape[2]==3:m=cv2.cvtColor(m,cv2.COLOR_BGR2BGRA)
        s.ic[i]=m;return m
    def material(s,i):
        if i is None:return dict(name='none',col=np.array([.8,.8,.8,1]),t=None,nt=None,rt=None,rough=.8,metal=0.,alpha='OPAQUE',em=[0,0,0],et=None,two=False)
        M=s.J['materials'][i];p=M.get('pbrMetallicRoughness',{});x=lambda d:None if d is None else d['index'];sg=M.get('extensions',{}).get('KHR_materials_pbrSpecularGlossiness')
        r=dict(name=M.get('name',str(i)),col=np.array(p.get('baseColorFactor',[1,1,1,1]),float),t=x(p.get('baseColorTexture')),rt=x(p.get('metallicRoughnessTexture')),rough=p.get('roughnessFactor',1.),metal=p.get('metallicFactor',1.),nt=x(M.get('normalTexture')),alpha=M.get('alphaMode','OPAQUE'),em=M.get('emissiveFactor',[0,0,0]),et=x(M.get('emissiveTexture')),two=M.get('doubleSided',False),tt=p.get('baseColorTexture',{}).get('extensions',{}).get('KHR_texture_transform'))
        if sg:r.update(col=np.array(sg.get('diffuseFactor',[1,1,1,1]),float),t=x(sg.get('diffuseTexture')),rough=1-sg.get('glossinessFactor',.3)*.5,metal=0.,rt=None)
        return r
    def parts(s,want=None,skip=None):
        out=[];N=s.J['nodes'];sc=s.J['scenes'][s.J.get('scene',0)]['nodes']
        def go(i,m,path):
            n=N[i];m=m@mat(n);path=path+'/'+n.get('name','')
            if 'mesh' in n and (want is None or want(path)) and not(skip and skip(path)):
                for p in s.J['meshes'][n['mesh']]['primitives']:
                    if p.get('mode',4)!=4:continue
                    A=p['attributes'];P=s.acc(A['POSITION']).astype(np.float64);V=P@m[:3,:3].T+m[:3,3];ix=s.acc(p['indices']).reshape(-1).astype(np.int64) if 'indices' in p else np.arange(len(P));F=ix[:len(ix)//3*3].reshape(-1,3).copy()
                    im=np.linalg.inv(m[:3,:3]).T if abs(np.linalg.det(m[:3,:3]))>1e-14 else np.eye(3)
                    if 'NORMAL' in A:nn=s.acc(A['NORMAL']).astype(np.float64)@im.T
                    else:
                        nn=np.zeros_like(V);fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]);[np.add.at(nn,F[:,k],fn) for k in range(3)]
                    nn/=np.maximum(np.linalg.norm(nn,axis=1,keepdims=True),1e-12)
                    if np.linalg.det(m[:3,:3])<0:F=F[:,::-1]
                    M=s.material(p.get('material'));u=s.acc(A['TEXCOORD_0']).astype(np.float64) if 'TEXCOORD_0' in A else np.zeros((len(V),2))
                    tt=M.get('tt')
                    if tt:u=u*np.array(tt.get('scale',[1,1]))+np.array(tt.get('offset',[0,0]))
                    c=s.acc(A['COLOR_0'])[:,:3].astype(np.float64) if 'COLOR_0' in A else None
                    out.append(dict(p=V,n=nn,u=u,t=F,m=M,mi=p.get('material'),path=path,c=c))
            for k in n.get('children',[]):go(k,m,path)
        for i in sc:go(i,np.eye(4),'')
        return out
class Tx(ctypes.Structure):_fields_=[('d',ctypes.c_void_p),('w',ctypes.c_int),('h',ctypes.c_int),('r',ctypes.c_float),('g',ctypes.c_float),('b',ctypes.c_float)]
RN=ctypes.CDLL('/home/claude/c5/rn.so');D=lambda t:np.ctypeslib.ndpointer(t,flags='C')
RN.rn.argtypes=[D(np.float32),D(np.float32),D(np.float32),D(np.int32),D(np.int32),ctypes.c_int,ctypes.c_void_p,D(np.uint8),D(np.float32),ctypes.c_int,ctypes.c_int]
lin=lambda c:np.clip(np.asarray(c,float),0,1)**(1/2.2)
def shot(parts,texf,W=420,H=320,yaw=35,pitch=18,box=None,persp=True,bg=(225,205,190),eye=None,at=None,fov=50):
    """parts: [{p,n,u,t,m}], texf(m)->BGRA أو None"""
    P=np.concatenate([q['p'] for q in parts]);
    if box is None:box=(np.percentile(P,.2,axis=0),np.percentile(P,99.8,axis=0))
    c=(box[0]+box[1])/2;r=np.linalg.norm(box[1]-box[0])/2+1e-6
    y,x=np.radians(yaw),np.radians(pitch);d=np.array([np.sin(y)*np.cos(x),np.sin(x),np.cos(y)*np.cos(x)])
    f=1/np.tan(np.radians(fov)/2)
    if eye is None:eye=c+d*r*2.05;at=c
    else:eye=np.array(eye,float);at=np.array(at,float);d=(eye-at)/np.linalg.norm(eye-at)
    rt=np.cross([0,1,0],d);rt/=np.linalg.norm(rt);up=np.cross(d,rt)
    out=np.empty((H,W,3),np.uint8);out[:]=bg;zb=np.full((H,W),-1e9,np.float32);sun=np.array([.45,.75,.5]);sun/=np.linalg.norm(sun)
    PP=[];UU=[];TT=[];MM=[];LL=[];tx=[];keep=[];o=0
    for q in parts:
        v=q['p']-eye;z=-(v@d);X=(v@rt)/np.maximum(z,.05)*f*H/2+W/2;Y=H/2-(v@up)/np.maximum(z,.05)*f*H/2;g=(z[q['t']]>.1).all(1);t=q['t'][g]
        if not len(t):continue
        fn=np.cross(q['p'][t[:,1]]-q['p'][t[:,0]],q['p'][t[:,2]]-q['p'][t[:,0]]);fn/=np.maximum(np.linalg.norm(fn,axis=1,keepdims=True),1e-12);cen=q['p'][t].mean(1);bk=((eye-cen)*fn).sum(1)<0;two=q['m'].get('two')
        if not two:t=t[~bk];fn=fn[~bk]
        else:fn[bk]*=-1
        L=.45+.65*np.clip(fn@sun,0,1)+.1*fn[:,1]
        PP.append(np.stack([X,Y,1/np.maximum(z,.05)],1));UU.append(q['u']);TT.append(t+o);LL.append(L);MM.append(np.full(len(t),len(tx)));o+=len(X)
        im=texf(q);keep.append(im);cc=lin(q['m']['col'][:3]) if q['m'].get('raw') is None else q['m']['raw'];
        if im is not None:im=np.ascontiguousarray(im);keep.append(im)
        tx.append(Tx(im.ctypes.data if im is not None else None,im.shape[1] if im is not None else 0,im.shape[0] if im is not None else 0,cc[2],cc[1],cc[0]))
    if not PP:return out
    A=(Tx*len(tx))(*tx);T=np.concatenate(TT).astype(np.int32);T=np.ascontiguousarray(T)
    RN.rn(np.ascontiguousarray(np.concatenate(PP),np.float32),np.ascontiguousarray(np.concatenate(UU),np.float32),np.ascontiguousarray(np.concatenate(LL),np.float32),T,np.ascontiguousarray(np.concatenate(MM).astype(np.int32)),len(T),ctypes.addressof(A),out,zb,W,H);return out
def sheet(ims,cols,path,labels=None):
    h,w=ims[0].shape[:2];R=[]
    for i in range(0,len(ims),cols):
        r=[]
        for j in range(cols):
            k=i+j;m=ims[k].copy() if k<len(ims) else np.zeros((h,w,3),np.uint8)
            if labels and k<len(ims):cv2.putText(m,labels[k],(6,18),0,.5,(0,0,0),3);cv2.putText(m,labels[k],(6,18),0,.5,(255,255,255),1)
            r.append(m)
        R.append(np.hstack(r))
    cv2.imwrite(path,np.vstack(R),[1,85])
