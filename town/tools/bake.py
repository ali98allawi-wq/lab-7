"""يخفف كل المجسمات ويجمع خاماتها بمصفوفات: kit.bin + arr_s / arr_c / arr_l"""
import sys;sys.path.insert(0,'/home/claude/c5')
from gl import *
import zlib,glob
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
F='/home/claude/in2/flat/'
Q=ctypes.CDLL('/tmp/qem.so');Q.simplify.argtypes=[D(np.float64),ctypes.c_int,D(np.int32),ctypes.c_int,D(np.int32),ctypes.c_double,ctypes.c_int,ctypes.c_double,ctypes.c_int]
LAY={'s':[np.full((512,512,3),255,np.uint8)],'c':[],'l':[]};KEY={};KIT={};blob=bytearray()
SZ={'s':512,'c':512,'l':1024}
def layer(arr,key,im):
    k=(arr,)+key
    if k not in KEY:
        z=SZ[arr];r=cv2.resize(im,(z,z),interpolation=cv2.INTER_AREA if im.shape[0]>z else cv2.INTER_LINEAR);KEY[k]=len(LAY[arr]);LAY[arr].append(r if arr=='c' else r[...,:3])
    return KEY[k]
def comps(P,T):
    w=np.unique(np.round(P*2e3).astype(np.int64),axis=0,return_inverse=True)[1].reshape(-1);f=w[T];n=w.max()+1
    c=connected_components(coo_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),(n,n)),directed=False)[1];return c[f[:,0]]
def csize(P,T,c):
    n=c.max()+1;lo=np.full((n,3),9e9);hi=np.full((n,3),-9e9);X=P[T]
    for k in range(3):np.minimum.at(lo,c,X[:,k]);np.maximum.at(hi,c,X[:,k])
    s=np.sort(hi-lo,axis=1);return s
def simp(P,U,A,T,target,bw=30.,weld=False):
    """يرجع مثلثات على نفس النقاط"""
    if len(T)<=target or len(T)<8:return T
    k=np.concatenate([np.round(P*2e3),np.round(U*2048)*(0 if weld else 1),A],1).astype(np.int64);_,a,b=np.unique(k,axis=0,return_index=True,return_inverse=True);b=b.reshape(-1)
    V=P[a].astype(np.float64).copy();G=b[T].astype(np.int32).copy();m=np.zeros(len(G),np.int32);Q.simplify(V,len(V),G,len(G),m,1e9,int(target),bw,1);G=G[m>=0];return a[G]
def put(name,surf,lods,extra=None):
    """surf: arr -> (P,N,U,A8x8,T)"""
    e=[]
    for arr,(P,N,U,A,T) in surf.items():
        us,ix=np.unique(T,return_inverse=True);P=P[us];N=N[us];U=U[us];A=A[us];T=ix.reshape(-1,3);L=[T]
        L+=[] if arr not in lods else [np.searchsorted(us,t) for t in lods[arr]]
        o=len(blob);blob.extend(P.astype('<f4').tobytes()+N.astype('<f4').tobytes()+U.astype('<f4').tobytes()+A.astype(np.uint8)[:,:4].tobytes()+A.astype(np.uint8)[:,4:].tobytes());ids=[]
        for t in L:ids.append([len(blob),len(t)]);blob.extend(t[:,::-1].astype('<i4').tobytes())
        e.append(dict(a=arr,o=o,nv=len(P),i=ids))
    KIT[name]=dict(s=e,**(extra or {}));return e
def lum(im):return im
def bake(name,src,near,scale=1.,yaw=0,want=None,skip=(),crop=None,base=None,big=False,glass=(),emit=(),mind=(0,.25,.8,2.2),rat=(.4,),err=(.03,),center=True,drop=None,tint=None,gain=1.,flat=False,cut=(),solid=(),far=True,col=900,split=None,keepmin=0.):
    g=src if isinstance(src,GL) else GL(F+src);parts=[q for q in g.parts(want) if not any(s in q['m']['name'] for s in skip)];G={}
    if yaw=='auto' or isinstance(yaw,tuple):
        X=np.concatenate([q['p'][:,[0,2]] for q in parts]).astype(np.float32);a=cv2.minAreaRect(X)[2];best=None
        for z in(a,a+90):
            r=np.radians(z);u=X@np.array([[np.cos(r),-np.sin(r)],[np.sin(r),np.cos(r)]]);e=np.ptp(u,axis=0)
            if best is None or e[1]>best[0]:best=(e[1],z)
        yaw=(best[1])+(yaw[1] if isinstance(yaw,tuple) else 0)
    R=np.radians(yaw);C=np.array([[np.cos(R),0,np.sin(R)],[0,1,0],[-np.sin(R),0,np.cos(R)]])
    for q in parts:
        M=q['m'];im=g.img(M['t']);nm=M['name'];P=q['p'];T=q['t']
        if crop is not None:
            cc=P[T].mean(1);ok=((cc>=crop[0])&(cc<=crop[1])).all(1);T=T[ok]
            if not len(T):continue
        if drop is not None:
            T=T[~drop(q,P[T].mean(1))]
            if not len(T):continue
        c=M['col'];gl_=any(s in nm for s in glass) or (M['alpha']=='BLEND' and c[3]<.95 and im is None);arr='l' if big else 's';fl=0;rough=M['rough'];metal=M['metal']
        r=g.img(M['rt'])
        if r is not None:rough*=r[...,1].mean()/255;metal*=r[...,0].mean()/255
        rgb=lin(c[:3])
        if im is not None and im[...,3].min()<120 and (M['alpha']!='OPAQUE' or any(s in nm for s in cut)) and not gl_:arr='c'
        if any(s in nm for s in solid):gl_=False;arr='s';im=im.copy();a_=im[...,3:].astype(np.float32)/255;im[...,:3]=im[...,:3]*a_+np.array([62,50,38])*(1-a_);im[...,3]=255
        if gl_:fl=1;L=0;arr='s';rgb=np.array([.16,.21,.25]);rough=.08;metal=.3
        elif im is not None:
            n=g.img(M['nt']);I=im.astype(np.float32)*gain
            if n is not None:
                n=cv2.resize(n,(im.shape[1],im.shape[0]),interpolation=cv2.INTER_AREA)[...,:3].astype(np.float32)/127.5-1;sh=.86+.30*(n[...,1]*.55+n[...,0]*.25+n[...,2]*.5-.36);I[...,:3]*=sh[...,None]
            I=np.clip(I,0,255).astype(np.uint8);L=layer(arr,(name if not isinstance(src,GL) else src.path,M['t'],gain),I)
        else:L=0;arr='s'
        if any(s in nm for s in emit) or (sum(M['em'])>.4 and im is None):fl=2
        if tint and nm in tint:rgb=np.array(tint[nm],float)
        A=np.zeros((len(P),8),np.uint8);A[:,:3]=np.clip(rgb*255,0,255);A[:,3]=np.clip(rough,0.02,1)*255;A[:,4]=L;A[:,5]=np.clip(metal,0,1)*255;A[:,6]=fl
        if q['c'] is not None and im is None:A[:,:3]=np.clip(lin(q['c'])*255,0,255)
        P=(P*scale)@C.T;N=q['n']@C.T;B=G.setdefault(arr,[[],[],[],[],[],0]);B[0].append(P);B[1].append(N);B[2].append(q['u']);B[3].append(A);B[4].append(T+B[5]);B[5]+=len(P)
    S={a:tuple(np.concatenate(b[i]) for i in range(5)) for a,b in G.items()};allp=np.concatenate([s[0][np.unique(s[4])] for s in S.values()]);lo=np.percentile(allp,.02,0);hi=np.percentile(allp,99.98,0)
    off=np.array([(lo[0]+hi[0])/2,lo[1] if base is None else base*scale,(lo[2]+hi[2])/2]) if center else np.zeros(3)
    tot=sum(len(s[4]) for s in S.values());surf={};lods={};cp=[]
    for a,(P,N,U,A,T) in S.items():
        P=P-off;cid=comps(P,T);sz=csize(P,T,cid)
        # خامة ملفوفة هواي: نرجعها قرب الصفر حتى تبقى الدقة
        if keepmin>0:T=T[sz[cid][:,2]>=keepmin];cid=comps(P,T);sz=csize(P,T,cid)
        mu,mi=np.unique(A[T[:,0]][:,[0,1,2,4,6]].astype(int),axis=0,return_inverse=True);mi=mi.reshape(-1);mc=np.bincount(mi);kp=mc[mi]<near*.06;t0=np.concatenate([T[kp],simp(P,U,A.astype(int),T[~kp],max(12,near*(~kp).sum()/tot))]);surf[a]=(P,N,U,A,t0);lods[a]=[];cur=t0
        for r,mn in zip(rat,mind[1:]):
            c2=comps(P,cur);s2=csize(P,cur,c2);cur=cur[s2[c2][:,2]>=mn] if len(cur) else cur
            cur=simp(P,U,A.astype(int),cur,max(4,near*r*len(T)/tot),bw=8.) if len(cur)>4 else cur;lods[a].append(cur)
        k=t0;c2=comps(P,k);s2=csize(P,k,c2);k=k[s2[c2][:,2]>.6];k=simp(P,U*0,A.astype(int)*0,k,col*max(.1,len(T)/tot),4.,True);cp.append(P[k].reshape(-1,3))
    mh=(hi-lo)/2;o=len(blob);X=np.concatenate(cp) if cp else np.zeros((0,3));blob.extend(X.astype('<f4').tobytes())
    put(name,surf,lods,dict(e=list(err),z=[float(round(v,3)) for v in (hi-lo)],y0=float(lo[1]-off[1]),col=[o,len(X)]))
    print(name,'tri',{a:len(s[4]) for a,s in surf.items()},'lod',[sum(len(lods[a][i]) for a in lods) for i in range(len(rat))],'col',len(X)//3,'size',np.round(hi-lo,1),flush=True)
    if far:impost(name)
def tex_parts(name,lod=0):
    q=KIT[name];ps=[]
    for s in q['s']:
        o=s['o'];n=s['nv'];P=np.frombuffer(blob,'<f4',n*3,o).reshape(-1,3).astype(float);U=np.frombuffer(blob,'<f4',n*2,o+24*n).reshape(-1,2).astype(float);A=np.concatenate([np.frombuffer(blob,np.uint8,n*4,o+32*n).reshape(-1,4),np.frombuffer(blob,np.uint8,n*4,o+36*n).reshape(-1,4)],1);i=s['i'][min(lod,len(s['i'])-1)];T=np.frombuffer(blob,'<i4',i[1]*3,i[0]).reshape(-1,3)[:,::-1]
        if not len(T):continue
        key=A[T[:,0]][:,[0,1,2,4]];u,ix=np.unique(key,axis=0,return_inverse=True);ix=ix.reshape(-1)
        for j,kk in enumerate(u):
            im=LAY[s['a']][kk[3]];im=cv2.cvtColor(im,cv2.COLOR_BGR2BGRA) if im.shape[2]==3 else im;ps.append(dict(p=P,n=P,u=U,t=T[ix==j].astype(np.int64),m=dict(col=[1,1,1,1],raw=kk[:3]/255.,two=s['a']=='c'),im=im))
    return ps
def ortho(ps,x,y,d,bx,W,H,lit=1.):
    out=np.zeros((H,W,3),np.uint8);zb=np.full((H,W),-1e9,np.float32);PP=[];UU=[];TT=[];MM=[];LL=[];tx=[];keep=[];o=0
    for q in ps:
        p=q['p'];t=q['t'];fn=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]);t=t[fn@d>0]
        if not len(t):continue
        im=np.ascontiguousarray(q['im']);
        # مصغرة حتى ما تطلع الخامة منقطة
        z=im.shape[0]
        while z>128:im=cv2.resize(im,(z//2,z//2),interpolation=cv2.INTER_AREA);z//=2
        im=np.ascontiguousarray(im);keep.append(im);cc=q['m']['raw']
        PP.append(np.stack([(p@x-bx[0])/(bx[1]-bx[0])*W,(bx[3]-p@y)/(bx[3]-bx[2])*H,p@d],1));UU.append(q['u']);TT.append(t+o);LL.append(np.full(len(t),lit));MM.append(np.full(len(t),len(tx)));o+=len(p);tx.append(Tx(im.ctypes.data,im.shape[1],im.shape[0],cc[2],cc[1],cc[0]))
    if not PP:return out,zb*0
    A=(Tx*len(tx))(*tx);T=np.ascontiguousarray(np.concatenate(TT).astype(np.int32));RN.rn(np.ascontiguousarray(np.concatenate(PP),np.float32),np.ascontiguousarray(np.concatenate(UU),np.float32),np.ascontiguousarray(np.concatenate(LL),np.float32),T,np.ascontiguousarray(np.concatenate(MM).astype(np.int32)),len(T),ctypes.addressof(A),out,zb,W,H);return out,(zb>-1e8).astype(np.uint8)*255
def impost(name):
    ps=tex_parts(name);P=np.concatenate([q['p'][np.unique(q['t'])] for q in ps]);lo=P.min(0);hi=P.max(0);S=1024;im=np.zeros((S,S,4),np.uint8);V=[];N=[];U=[];T=[];Y=np.array([0,1.,0])
    for k,(d,x,y) in enumerate([((0,0,1.),(1.,0,0),Y),((1.,0,0),(0,0,-1.),Y),((0,0,-1.),(-1.,0,0),Y),((-1.,0,0),(0,0,1.),Y),(Y,(1.,0,0),(0,0,-1.))]):
        d,x,y=map(np.array,(d,x,y));a=P@x;b=P@y;bx=(a.min(),a.max(),b.min(),b.max());w=S//3-8;h=S//2-8;c,m=ortho(ps,x,y,d,bx,w*2,h*2);c=cv2.resize(c,(w,h),interpolation=cv2.INTER_AREA);m=cv2.resize(m,(w,h),interpolation=cv2.INTER_AREA);X=k%3*(S//3)+4;Z=k//3*(S//2)+4
        mm=m[...,None]/255.;mean=(c*mm).sum((0,1))/max(mm.sum(),1);c=np.where(mm>.05,np.clip(c/np.maximum(mm,.3),0,255),mean);im[Z:Z+h,X:X+w,:3]=c;im[Z:Z+h,X:X+w,3]=m
        dep=(P@d).max() if k<4 else lo[1]+(hi[1]-lo[1])*.86;dep-=0. if k==4 else ((P@d).max()-(P@d).min())*.06;i=len(V)
        for u,v,uu,vv in((0,0,X,Z+h),(1,0,X+w,Z+h),(1,1,X+w,Z),(0,1,X,Z)):V.append(x*(bx[0]+(bx[1]-bx[0])*u)+y*(bx[2]+(bx[3]-bx[2])*v)+d*dep);N.append(d);U.append((uu/S,vv/S))
        T+=[[i,i+1,i+2],[i,i+2,i+3]]
    L=layer('c',('far',name),im);A=np.zeros((len(V),8),np.uint8);A[:,:3]=255;A[:,3]=200;A[:,4]=L;A[:,6]=3;put(name+'_far',{'c':(np.array(V),np.array(N),np.array(U),A,np.array(T))},{},dict(e=[],z=KIT[name]['z'],y0=0.,col=[0,0]))
def imp(path,arr,cols,rows):
    open(path+'.import','w').write('[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\ncompress/lossy_quality=0.7\ncompress/hdr_compression=1\ncompress/channel_pack=0\nmipmaps/generate=true\nmipmaps/limit=-1\nslices/horizontal=%d\nslices/vertical=%d\n'%(cols,rows))
def save(out='out'):
    for a,L in LAY.items():
        if not L:continue
        z=SZ[a];cols=8 if a!='l' else 4;rows=-(-len(L)//cols);ch=4 if a=='c' else 3;S=np.zeros((rows*z,cols*z,ch),np.uint8)
        for i,m in enumerate(L):S[i//cols*z:i//cols*z+z,i%cols*z:i%cols*z+z]=m
        p=f'{out}/arr_{a}.'+('png' if a=='c' else 'jpg');cv2.imwrite(p,S,[] if a=='c' else [1,93]);imp(p,a,cols,rows);print(p,len(L),os.path.getsize(p)//1024,'KB')
    j=json.dumps(KIT).encode();b=zlib.compress(bytes(blob),9);open(f'{out}/kit.bin','wb').write(struct.pack('<3I',len(j),len(b),len(blob))+j+b);print('kit',len(b)//1024,'KB',len(KIT))
def draw(name,lod=0,W=400,H=300,yaw=30,pitch=14,**k):
    ps=tex_parts(name,lod)
    return shot(ps,lambda q:q['im'],W,H,yaw,pitch,**k)
