"""يخفف مجسمات Poly Haven (CC0) ويجمعها بملف واحد. props.py <مجلد gltf> <مجلد tex> <props.bin>"""
import numpy as np, json, glob, ctypes, sys, cv2, zlib, struct, pathlib
from scipy.cluster.vq import kmeans2
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
SRC,TEX,OUT=sys.argv[1:4]
D=lambda t:np.ctypeslib.ndpointer(t,flags='C')
Q=ctypes.CDLL('/tmp/qem.so'); Q.simplify.argtypes=[D(np.float64),ctypes.c_int,D(np.int32),ctypes.c_int,D(np.int32),ctypes.c_double,ctypes.c_int,ctypes.c_double,ctypes.c_int]
RA=ctypes.CDLL('/tmp/rast.so'); RA.rast.argtypes=[D(np.float32),D(np.float32),D(np.int32),ctypes.c_int,D(np.uint8),ctypes.c_int,ctypes.c_int,ctypes.c_float,ctypes.c_int,D(np.uint8),D(np.float32),ctypes.c_int]
def qrot(q):
    x,y,z,w=q; return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def load(n,want=None,center=False):
    g=glob.glob(f'{SRC}/{n}/*.gltf')[0]; J=json.load(open(g)); B=[open(f'{SRC}/{n}/'+b['uri'],'rb').read() for b in J['buffers']]; out=[]
    def acc(i):
        a=J['accessors'][i]; v=J['bufferViews'][a['bufferView']]; t={5126:np.float32,5125:np.uint32,5123:np.uint16}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        o=v.get('byteOffset',0)+a.get('byteOffset',0); return np.frombuffer(B[v['buffer']],t,a['count']*k,o).reshape(-1,k)
    for q in J['nodes']:
        if 'mesh' not in q or (want and not want(q['name'])): continue
        R=qrot(q.get('rotation',[0,0,0,1])); T=np.array(q.get('translation',[0,0,0]))*(0 if center else 1)
        for p in J['meshes'][q['mesh']]['primitives']:
            A=p['attributes']; M=J['materials'][p['material']]; pb=M.get('pbrMetallicRoughness',{}); im=lambda t:None if t is None else J['images'][J['textures'][t['index']]['source']]['uri']
            out.append(dict(p=(acc(A['POSITION'])*np.array(q.get('scale',[1,1,1]))@R.T+T).astype(np.float32),n=(acc(A['NORMAL'])@R.T).astype(np.float32),u=acc(A['TEXCOORD_0']).astype(np.float32),t=acc(p['indices']).reshape(-1,3).astype(np.int32),m=M['name'],d=im(pb.get('baseColorTexture')),r=im(pb.get('metallicRoughnessTexture')),nm=im(M.get('normalTexture')),src=n))
    return out
def dec(q,target,bw=30.,weld=False):
    if len(q['t'])<=target: return q
    k=np.concatenate([np.round(q['p']*2e4),np.round(q['u']*4096)*(0 if weld else 1)],1).astype(np.int64); _,a,b=np.unique(k,axis=0,return_index=True,return_inverse=True); b=b.reshape(-1)
    V=q['p'][a].astype(np.float64).copy(); F=b[q['t']].astype(np.int32).copy(); m=np.zeros(len(F),np.int32); Q.simplify(V,len(V),F,len(F),m,1e3,target,bw,1); F=F[m>=0]
    us,F2=np.unique(F,return_inverse=True); r=dict(q); r.update(p=V[us].astype(np.float32),n=q['n'][a][us],u=q['u'][a][us],t=F2.reshape(-1,3).astype(np.int32)); return r
def big(q,keep):
    """أكبر القطع المتصلة بس"""
    w=np.unique(np.round(q['p']*5e3).astype(np.int64),axis=0,return_inverse=True)[1].reshape(-1); f=w[q['t']]; n=w.max()+1
    c=connected_components(coo_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),(n,n)),directed=False)[1]; fc=c[f[:,0]]
    P=q['p'][q['t']]; ar=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1); s=np.bincount(fc,ar); ids=np.argsort(-s)[:keep]; r=dict(q); r['t']=q['t'][np.isin(fc,ids)]; return r
res={}; blob=bytearray()
def put(name,l):
    e=[]
    for q in l:
        i=len(blob); blob.extend(q['p'].astype('<f4').tobytes()+q['n'].astype('<f4').tobytes()+q['u'].astype('<f4').tobytes()+(q['c'].astype('<f4').tobytes() if 'c' in q else b'')+q['t'][:,::-1].astype('<i4').tobytes())
        e.append(dict(o=i,nv=len(q['p']),nt=len(q['t']),m=q['m'],c='c' in q))
    res[name]=e; print(name,[(x['m'],x['nt']) for x in e])
mats={}
def tex(q,sz=512):
    for k,s in (('d',''),('nm','_n'),('r','_r')):
        if q[k] and not (q['m']+s) in mats:
            i=cv2.imread(f"{SRC}/{q['src']}/{q[k]}"); cv2.imwrite(f"{TEX}/p_{q['m']}{s}.jpg",cv2.resize(i,(sz,sz),interpolation=3),[1,90]); mats[q['m']+s]=1
def simple(name,src,tg,want=None,sz=512,center=False,fix=None):
    l=load(src,want,center); tot=sum(len(q['t']) for q in l); g={}
    for q in l:
        k=q['m'] 
        if k in g: h=g[k]; o=len(h['p']); h['t']=np.r_[h['t'],q['t']+o]; [h.__setitem__(z,np.r_[h[z],q[z]]) for z in 'pnu']
        else: g[k]=dict(q)
    l=[dec(q,max(60,int(tg*len(q['t'])/tot))) for q in g.values()]
    P=np.concatenate([q['p'] for q in l]); c=(P.min(0)+P.max(0))/2; c[1]=P.min(0)[1]
    for q in l: q['p']=q['p']-c.astype(np.float32); tex(q,sz)
    put(name,l)
simple('lamp','street_lamp_01',2600); simple('hydrant','fire_hydrant',2400,lambda n:n.endswith('aged')); simple('barrel','barrel_02',900)
simple('box','cardboard_box_01',900); simple('crate','plastic_crate_02',1500); simple('truck','hand_truck',1800); simple('shelf','steel_frame_shelves_03',2200)
simple('table','wooden_picnic_table',2200,sz=1024); simple('gas','propane_tank',1300); simple('can','metal_jerrycan',1300); simple('comp','old_military_compressor',4500,sz=1024)
simple('stump','tree_stump_02',1500); simple('bags','compost_bags',2200); simple('gnome','garden_gnome',1500)
simple('flood','flood_lights',4000,lambda n:'stand' in n or 'tripod' in n or 'floor_double_a' in n,sz=1024)
for k in ('door','window_02'):
    for g in ('','_graffiti'):
        simple('sh_'+k[:4]+g[:2],'rollershutter_'+k,900,lambda n,g=g,k=k:n.strip()=='rollershutter_'+k+g,sz=1024)
simple('escape','modular_fire_escape',4500,sz=1024)
# ---- الشجر: كل مجموعة أوراق تنرسم من المجسم الأصلي على بطاقة
def tree(name,src,K,scale,trunk,ntr,branch,nbr,gain,seed=1,bloom=False):
    l=load(src); lv=[q for q in l if 'leaves' in q['m']][0]; rng=np.random.default_rng(seed); parts=[(q,cv2.imread(f"{SRC}/{src}/{q['d']}")[...,::-1].copy()) for q in l if 'trunk' not in q['m']]
    cen=[q['p'][q['t']].mean(1) for q,_ in parts]; lc=cen[[i for i,(q,_) in enumerate(parts) if q is lv][0]]
    s=lc[rng.choice(len(lc),min(60000,len(lc)),False)].astype(np.float64); C,_=kmeans2(s,K,minit='++',seed=seed,iter=25); mid=lc.mean(0)
    from scipy.spatial import cKDTree
    own=[cKDTree(C).query(c,workers=2)[1] for c in cen]; S=512; n=8; atlas=np.zeros((2048,2048,4),np.uint8); out=dict(p=[],n=[],u=[],c=[],t=[]); ti=0
    for k in range(K):
        o=C[k]-mid; o=o/ (np.linalg.norm(o)+1e-6); f=o*np.array([1,.55,1])+np.array([0,.12,0]); f/=np.linalg.norm(f)
        for turn in range(2):
            up=np.array([0,1.,0]); x=np.cross(up,f); x/=np.linalg.norm(x)
            z=f if turn==0 else x; x2=np.cross(up,z); x2/=np.linalg.norm(x2); y=np.cross(z,x2)
            img=np.zeros((S,S,4),np.uint8); zb=np.full((S,S),-1e9,np.float32); pts=lv['p'][lv['t'][own[[i for i,(q,_) in enumerate(parts) if q is lv][0]]==k]].reshape(-1,3)-C[k]
            a=pts@x2; b=pts@y; h=max(np.percentile(np.abs(a),99.5),np.percentile(np.abs(b),99.5))*1.03
            for (q,t),w in zip(parts,own):
                tr=q['t'][w==k]
                if not len(tr): continue
                us,ix=np.unique(tr,return_inverse=True); p=q['p'][us]-C[k]; P=np.stack([(p@x2/h*.5+.5)*S,(.5-p@y/h*.5)*S,p@z],1).astype(np.float32); RA.rast(np.ascontiguousarray(P),np.ascontiguousarray(q['u'][us]),np.ascontiguousarray(ix.reshape(-1,3).astype(np.int32)),len(tr),t,t.shape[1],t.shape[0],gain,60 if q is lv else 0,img,zb,S)
            # لون بدون حافة سودة
            m=img[...,3:]/255.; rgb=img[...,:3].astype(np.float32); sm=cv2.resize(rgb*m,(256,256),interpolation=3); al=cv2.resize(img[...,3].astype(np.float32),(256,256),interpolation=3); mean=(rgb*m).sum((0,1))/max(m.sum(),1); c=np.where(al[...,None]>8,sm/np.maximum(al[...,None]/255,.03),mean)
            if bloom and k%4: L=c.mean(-1,keepdims=True)*1.35; gm=((c[...,1:2]>c[...,2:3]*1.02)).astype(np.float32); c=c*(1-gm)+np.clip(L*np.array([1.0,.80,1.22])+np.array([30,20,40]),0,255)*gm
            r0,c0=ti//n*256,ti%n*256; atlas[r0:r0+256,c0:c0+256,:3]=np.clip(c,0,255); atlas[r0:r0+256,c0:c0+256,3]=np.clip(al*1.5,0,255); e=1.5/2048
            i=len(out['p']); q4=[C[k]-x2*h-y*h,C[k]+x2*h-y*h,C[k]+x2*h+y*h,C[k]-x2*h+y*h]; uv=[(c0/2048+e,(r0+256)/2048-e),((c0+256)/2048-e,(r0+256)/2048-e),((c0+256)/2048-e,r0/2048+e),(c0/2048+e,r0/2048+e)]
            nn=o+np.array([0,.35,0]); nn/=np.linalg.norm(nn); R=np.linalg.norm(C[k]-mid)/np.linalg.norm(C-mid,axis=1).max(); li=.62+.38*R*(.6+.4*(o[1]*.5+.5))
            for a4,b4 in zip(q4,uv): out['p'].append(a4); out['n'].append(nn); out['u'].append(b4); out['c'].append((li,li,li,.8))
            out['t']+=[[i,i+1,i+2],[i,i+2,i+3]]; ti+=1
    cv2.imwrite(f'{TEX}/{name}.png',cv2.cvtColor(atlas,cv2.COLOR_RGBA2BGRA)); q={k:np.array(v,np.float32) for k,v in out.items()}; q['t']=q['t'].astype(np.int32); q['m']='@'+name; q['p']*=scale
    r=[q]
    for z in l:
        if z is lv: continue
        w=dec(big(z,trunk if 'trunk' in z['m'] else branch),ntr if 'trunk' in z['m'] else nbr,1.,True); w['p']=w['p']*np.float32(scale); tex(w); r.append(w)
    b=r[-1]['p'][:,1].min(); put(name,r)
tree('oak','tree_small_02',32,1.35,6,900,60,900,1.25); tree('jaca','jacaranda_tree',32,.55,6,1500,50,1000,1.4,bloom=True)
# ---- الحشيش: كل باقة صورة
l=load('grass_medium_01'); at=np.zeros((1024,1024,4),np.uint8); T=cv2.imread(f"{SRC}/grass_medium_01/{l[0]['d']}")[...,::-1].copy(); l=sorted(l,key=lambda q:-len(q['t'])); hs=[]
for i in range(4):
    img=np.zeros((1024,1024,4),np.uint8); zb=np.full((1024,1024),-1e9,np.float32); ps=[l[(i*2+j)%len(l)] for j in range(3)]; ps=[(q['p']-q['p'].mean(0)*[1,0,1]+[(j-1)*.09,0,j*.02]) for j,q in enumerate(ps)]; h=max(p[:,1].max() for p in ps)*.52
    for j,p in enumerate(ps):
        q=l[(i*2+j)%len(l)]; P=np.stack([(p[:,0]/h*.5+.5)*1024,1024-(p[:,1]/h*.5)*1024,p[:,2]],1).astype(np.float32); RA.rast(np.ascontiguousarray(P),np.ascontiguousarray(q['u']),np.ascontiguousarray(q['t']),len(q['t']),T,1024,1024,1.5,90,img,zb,1024)
    m=img[...,3:]/255.; rgb=img[...,:3].astype(np.float32); sm=cv2.resize(rgb*m,(512,512),interpolation=3); al=cv2.resize(img[...,3].astype(np.float32),(512,512),interpolation=3); mean=(rgb*m).sum((0,1))/m.sum(); c=np.where(al[...,None]>8,sm/np.maximum(al[...,None]/255,.03),mean)
    r,c0=i//2*512,i%2*512; at[r:r+512,c0:c0+512,:3]=np.clip(c,0,255); at[r:r+512,c0:c0+512,3]=np.clip(al*1.8,0,255)
cv2.imwrite(f'{TEX}/grass4.png',cv2.cvtColor(at,cv2.COLOR_RGBA2BGRA))
j=json.dumps(res).encode(); b=zlib.compress(bytes(blob),9); open(OUT,'wb').write(struct.pack('<3I',len(j),len(b),len(blob))+j+b); print(OUT,len(b)//1024,'KB')
for p in glob.glob(f'{TEX}/p_*.jpg')+[f'{TEX}/{k}.png' for k in ('oak','jaca','grass4')]:
    pathlib.Path(p+'.import').write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\ncompress/normal_map=%d\nmipmaps/generate=true\nprocess/fix_alpha_border=true\ndetect_3d/compress_to=0\n'%(1 if '_n.' in p else 2))
