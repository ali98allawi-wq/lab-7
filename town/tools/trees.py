from bake import *
from scipy.cluster.vq import kmeans2
from scipy.spatial import cKDTree
def tree(name,src,leafk,K,scale,ntr,want=None,nbr=0,seed=1,gain=1.,n=8,cell=256,trunkk=('bark','trunk'),flat=.55,keep=6,skip=(),big_=False):
    g=GL(F+src);L=[q for q in g.parts(want) if not any(s in q['m']['name'] for s in skip)];lv=[q for q in L if any(k in q['m']['name'] for k in leafk)];print(name,[(q['m']['name'],len(q['t']),q['m']['alpha']) for q in L][:12])
    allc=np.concatenate([q['p'][q['t']].mean(1) for q in lv]);rng=np.random.default_rng(seed);s=allc[rng.choice(len(allc),min(40000,len(allc)),False)];C,_=kmeans2(s,K,minit='++',seed=seed,iter=25);mid=allc.mean(0);kt=cKDTree(C)
    ps=[]
    for q in L:
        im=g.img(q['m']['t']);im=np.full((8,8,4),255,np.uint8) if im is None else im;own=kt.query(q['p'][q['t']].mean(1),workers=2)[1];ps.append((q,im,own))
    at=np.zeros((n*cell,n*cell,4),np.uint8);V=[];N=[];U=[];T=[];A=[];ti=0;Rm=np.linalg.norm(C-mid,axis=1).max()
    for k in range(K):
        o=C[k]-mid;o=o/(np.linalg.norm(o)+1e-6);f=o*np.array([1,flat,1])+np.array([0,.12,0]);f/=np.linalg.norm(f);up=np.array([0,1.,0]);x=np.cross(up,f);x/=np.linalg.norm(x)
        pts=np.concatenate([q['p'][q['t'][w==k]].reshape(-1,3) for q,im,w in ps if q in lv or any(q is z for z in lv)]) if 0 else np.concatenate([q['p'][q['t'][w==k]].reshape(-1,3) for q,im,w in ps if any(z is q for z in lv)])-C[k]
        for z in(f,x):
            x2=np.cross(up,z);x2/=np.linalg.norm(x2);y=np.cross(z,x2);h=max(np.percentile(np.abs(pts@x2),99.3),np.percentile(np.abs(pts@y),99.3))*1.03
            sub=[dict(p=q['p']-C[k],n=0,u=q['u'],t=q['t'][w==k],m=dict(raw=lin(q['m']['col'][:3]),two=True),im=im) for q,im,w in ps if (w==k).any()]
            # الوجهين: نقلب المثلثات الي ظهرها
            for q in sub:
                t=q['t'];fn=np.cross(q['p'][t[:,1]]-q['p'][t[:,0]],q['p'][t[:,2]]-q['p'][t[:,0]])@z;t=t.copy();t[fn<0]=t[fn<0][:,::-1];q['t']=t
            S=cell*2;c,m=ortho(sub,x2,y,z,(-h,h,-h,h),S,S,gain);mm=(m/255.)[...,None].astype(np.float32);c2=cv2.resize(c*mm,(cell,cell),interpolation=3).astype(np.float32);a2=cv2.resize(m.astype(np.float32),(cell,cell),interpolation=3);mean=(c*mm).sum((0,1))/max(mm.sum(),1);c3=np.where(a2[...,None]>8,c2/np.maximum(a2[...,None]/255,.03),mean)
            r,cc=ti//n*cell,ti%n*cell;at[r:r+cell,cc:cc+cell,:3]=np.clip(c3,0,255);at[r:r+cell,cc:cc+cell,3]=np.clip(a2*1.5,0,255);Z=n*cell;i=len(V);nn=o+np.array([0,.35,0]);nn/=np.linalg.norm(nn);R=np.linalg.norm(C[k]-mid)/Rm;li=.62+.38*R*(.6+.4*(o[1]*.5+.5))
            for a,b,uu,vv in((-1,-1,cc+1.5,r+cell-1.5),(1,-1,cc+cell-1.5,r+cell-1.5),(1,1,cc+cell-1.5,r+1.5),(-1,1,cc+1.5,r+1.5)):V.append(C[k]+x2*h*a+y*h*b);N.append(nn);U.append((uu/Z,vv/Z));A.append([int(li*255)]*3+[230,0,0,0,200])
            T+=[[i,i+1,i+2],[i,i+2,i+3]];ti+=1
    cv2.imwrite(f'out/t_{name}.png',at);open(f'out/t_{name}.png.import','w').write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\nmipmaps/generate=true\nprocess/fix_alpha_border=true\ndetect_3d/compress_to=0\n')
    V=np.array(V);tr=[q for q in L if not any(z is q for z in lv)];PP=[];NN=[];UU=[];AA=[];TT=[];o=0;tot=sum(len(q['t']) for q in tr)
    for q in tr:
        P=q['p'];t=q['t'];c=comps(P,t);X=P[t];ar=np.linalg.norm(np.cross(X[:,1]-X[:,0],X[:,2]-X[:,0]),axis=1);sz=np.bincount(c,ar);t=t[np.isin(c,np.argsort(-sz)[:keep])];im=g.img(q['m']['t']);la=layer('s',(src,q['m']['t']),im) if im is not None else 0;a=np.zeros((len(P),8),np.uint8);a[:,:3]=np.clip(lin(q['m']['col'][:3])*255,0,255);a[:,3]=235;a[:,4]=la
        t=simp(P,q['u'],a.astype(int)*0,t,max(60,ntr*len(q['t'])/tot),1.,True);PP.append(P);NN.append(q['n']);UU.append(q['u']);AA.append(a);TT.append(t+o);o+=len(P)
    P=np.concatenate(PP);T2=np.concatenate(TT);allp=np.concatenate([V,P[np.unique(T2)]]);lo=allp.min(0);hi=allp.max(0);b=P[np.unique(T2)];b=b[b[:,1]<b[:,1].min()+.1*(hi[1]-lo[1])].mean(0);off=np.array([b[0],P[np.unique(T2)][:,1].min(),b[2]]);r=.12*(hi[1]-lo[1])*0+.22
    k=len(blob);bx=[]
    X=np.zeros((0,3));put(name,{'@'+name:((V-off)*scale,np.array(N),np.array(U),np.array(A),np.array(T)),'s':((P-off)*scale,np.concatenate(NN),np.concatenate(UU),np.concatenate(AA),T2)},{'s':[simp(P,np.concatenate(UU)*0,np.concatenate(AA).astype(int)*0,T2,len(T2)*.3,1.,True)]},dict(e=[.05],z=[float(v) for v in (hi-lo)*scale],y0=0.,col=[k,0],r=r))
    print(name,'cards',len(T),'trunk',len(T2),'size',(hi-lo)*scale,flush=True)
tree('fir','x_fir_tree_01_1k.gltf/fir_tree_01_1k.gltf',('twig',),32,1.,500,lambda p:'_c_' in p,gain=1.15,flat=.35)
tree('isl','x_island_tree_02_1k.gltf/island_tree_02_1k.gltf',('leaves',),32,1.7,1100,gain=1.15,keep=40)
tree('dpalm','x_realistic_hd_date_palm_1378/scene.gltf',('dact','dac_stk','lft','eaf','rond','Canary','canar','rachis'),32,.75,700,gain=1.15,flat=.9)
tree('cpalm','x_realistic_hd_canary_island_date_palm_3140/scene.gltf',('dact','dac_stk','lft','eaf','rond','Canary','canar','rachis'),32,1.4,500,gain=1.1,flat=.9)
