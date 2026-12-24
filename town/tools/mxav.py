"""شخصيات Mixamo (ويه الجلد) إلى هيكلنا: نفس صيغة av_*. الصورة تطلع ملف منفصل مضغوط"""
from rb import *
import cv2,glob,sys,pathlib
MX={'pelvis':'Hips','spine_01':'Spine','spine_02':'Spine1','spine_03':'Spine2','neck_01':'Neck','Head':'Head'}
for s,q in (('_l','Left'),('_r','Right')): MX.update({a+s:q+b for a,b in (('clavicle','Shoulder'),('upperarm','Arm'),('lowerarm','ForeArm'),('hand','Hand'),('thigh','UpLeg'),('calf','Leg'),('foot','Foot'),('ball','ToeBase'))})
MI_={v:k for k,v in MX.items()};OUT='/home/claude/repo/mazad/town/'
def vid(f,mat,key):
    """صورة الخامة: مادة -> خامة -> فيديو"""
    for c,k in f.ch.get(mat,[]):
        if key in k and f.ob[c].n=='Texture':
            for v,_ in f.ch.get(c,[]):
                x=f.ob[v].get('Content')
                if x is not None and x.p and len(x.p[0])>100:return cv2.imdecode(np.frombuffer(x.p[0],np.uint8),cv2.IMREAD_UNCHANGED)
            fn=f.ob[c].get('RelativeFilename') or f.ob[c].get('FileName');b=(fn.p[0] if fn else '').replace('\\','/').split('/')[-1]
            for i,x in f.ob.items():
                if x.n=='Video':
                    y=x.get('Content');r=(x.get('RelativeFilename') or x.get('Filename'))
                    if y is not None and y.p and len(y.p[0])>100 and r and r.p[0].replace('\\','/').split('/')[-1]==b:return cv2.imdecode(np.frombuffer(y.p[0],np.uint8),cv2.IMREAD_UNCHANGED)
    return None
def bga(i,s):
    if i is None:return None
    if i.dtype!=np.uint8:i=(i>>8).astype(np.uint8)
    if i.ndim==2:i=cv2.cvtColor(i,cv2.COLOR_GRAY2BGRA)
    if i.shape[2]==3:i=cv2.cvtColor(i,cv2.COLOR_BGR2BGRA)
    return cv2.resize(i,(s,s),interpolation=cv2.INTER_AREA)
def mx(p,name,fem):
    f=fbx.F(p);nm=lambda i:f.name(i).split(':')[-1].replace('mixamorig','').lstrip('0123456789');id={nm(i):i for i in f.mod};LK=links(f);J={};R={}
    def wb(i):
        if i in LK:return LK[i]
        M=f.local(i)[0];q=f.parent(i);return M if q is None else wb(q)@M
    H0=wb(id['Head'])[1,3];sc=100. if H0>20 else 1.
    for b in B:M=wb(id[MX[b]]);J[b]=M[:3,3]/sc;R[b]=Ro.from_matrix(M[:3,:3]/np.linalg.norm(M[:3,:3],axis=0)).as_matrix()
    fg={}
    for s,q in (('_l','Left'),('_r','Right')):
        l=[wb(id['%sHand%s1'%(q,k)])[:3,3]/sc for k in ('Index','Middle','Ring','Pinky') if '%sHand%s1'%(q,k) in id];fg[s]=np.mean(l,0) if l else J['hand'+s]+(J['hand'+s]-J['lowerarm'+s])*.3
    A={b:np.eye(3) for b in B}
    for s,x in (('_l',1.),('_r',-1.)):
        T=np.array([x,0,0]);D=np.array([0,-1.,0]);A['upperarm'+s]=align(T,J['lowerarm'+s]-J['upperarm'+s]);A['lowerarm'+s]=align(T,J['hand'+s]-J['lowerarm'+s]);A['hand'+s]=align(T,fg[s]-J['hand'+s]);A['thigh'+s]=align(D,J['calf'+s]-J['thigh'+s]);A['calf'+s]=align(D,J['foot'+s]-J['calf'+s])
    JT={}
    for b in B:q=PAR[b];JT[b]=J[b].copy() if q is None else JT[q]+A[q].T@(J[b]-J[q])
    def mapb(i):
        while i is not None:
            if nm(i) in MI_:return MI_[nm(i)]
            i=f.parent(i)
        return 'pelvis'
    VV=[];II=[];UU=[];WW=[];MM=[];o=0;mats=[]
    for m in f.mod:
        if f.mod[m].p[2]!='Mesh':continue
        g=next((c for c,_ in f.ch[m] if f.ob[c].n=='Geometry'),None)
        if g is None:continue
        ml=[c for c,_ in f.ch[m] if f.ob[c].n=='Material'];x=f.ob[g];V=np.array(x.get('Vertices').p[0],float).reshape(-1,3);pi=np.array(x.get('PolygonVertexIndex').p[0]);pg=f.props(m);V=V@fbx.rot(np.array(pg.get('GeometricRotation',[0]*3)[:3],float)).T+np.array(pg.get('GeometricTranslation',[0]*3)[:3],float);M=f.world(m)[0];V=(V@M[:3,:3].T+M[:3,3])/sc
        u=x.get('LayerElementUV');UV=np.array(u.get('UV').p[0]).reshape(-1,2);ui=u.get('UVIndex');ui=np.array(ui.p[0]) if ui is not None else np.arange(len(pi));mt=x.get('LayerElementMaterial');mi=np.array(mt.get('Materials').p[0]) if mt is not None else np.zeros(1,int);end=np.where(pi<0)[0];st=np.r_[0,end[:-1]+1];I=[];U=[];MI=[]
        for k,(s,e) in enumerate(zip(st,end)):
            v=pi[s:e+1].copy();v[-1]=~v[-1];w=ui[s:e+1]
            for q in range(1,len(v)-1):I.append((v[0],v[q],v[q+1]));U.append((w[0],w[q],w[q+1]));MI.append(mi[k] if len(mi)>1 else mi[0])
        W=np.zeros((len(V),len(B)));sk=next((c for c,_ in f.ch[g] if f.ob[c].n=='Deformer' and f.ob[c].p[2]=='Skin'),None)
        for c,_ in f.ch.get(sk,[]):
            cl=f.ob[c]
            if cl.n!='Deformer':continue
            ix=cl.get('Indexes')
            if ix is None:continue
            bn=next(z for z,_ in f.ch[c] if z in f.mod);np.add.at(W,(np.asarray(ix.p[0]),B.index(mapb(bn))),np.asarray(cl.get('Weights').p[0]))
        z=W.sum(1)==0;W[z,B.index('Head')]=1;W/=W.sum(1)[:,None];gi=[]
        for c in ml:
            if c not in mats:mats.append(c)
            gi.append(mats.index(c))
        VV.append(V);II.append(np.array(I)+o);UU.append(UV[np.array(U)]);WW.append(W);MM.append(np.array(gi)[np.minimum(np.array(MI),len(gi)-1)]);o+=len(V)
    V=np.concatenate(VV);I=np.concatenate(II);uv=np.concatenate(UU);W=np.concatenate(WW);MI=np.concatenate(MM)
    lash=np.array(['lash' in f.name(m).lower() for m in mats])
    k=~lash[MI];I=I[k];uv=uv[k];MI=MI[k]
    X=np.zeros((len(B),3,4))
    for i,b in enumerate(B):X[i,:,:3]=A[b].T;X[i,:,3]=JT[b]-A[b].T@J[b]
    V=np.einsum('vb,bij,vj->vi',W,X,np.c_[V,np.ones(len(V))])
    hh=V[:,1].max()
    if hh>2.1 or hh<1.5:
        k=1.80/hh;V=V*k;JT={b:JT[b]*k for b in JT};J={b:J[b]*k for b in J}
    # الأطلس: كل مادة مربع. الأكبر 1024
    use=[m for m in range(len(mats)) if (MI==m).any()];ar=[(np.linalg.norm(np.cross(V[I[MI==m]][:,1]-V[I[MI==m]][:,0],V[I[MI==m]][:,2]-V[I[MI==m]][:,0]),axis=1).sum(),m) for m in use];ar.sort(reverse=True);S=1024;pos={}
    if len(ar)<=2:
        TW=1536;pos[ar[0][1]]=(0,0,1024)
        if len(ar)>1:pos[ar[1][1]]=(1024,0,512)
    else:
        TW=1536
        for q,(a_,m) in zip([(0,0,512),(512,0,512),(0,512,512),(512,512,512),(1024,0,512),(1024,512,512)],ar):pos[m]=q
    T=np.zeros((S,TW,4),np.uint8);T[...,3]=255;Nn=np.zeros((S,TW,3),np.uint8);Nn[:]=(40,128,128)
    for m,(x0,y0,z) in pos.items():
        d=bga(vid(f,mats[m],'DiffuseColor'),z);n=bga(vid(f,mats[m],'NormalMap'),z) ;n=n if n is not None else bga(vid(f,mats[m],'Bump'),z);op=bga(vid(f,mats[m],'Transparen'),z);s=bga(vid(f,mats[m],'Specular'),z)
        if d is None:print('no tex',name,f.name(mats[m]),[k for _,k in f.ch.get(mats[m],[])]);c=f.props(mats[m]).get('DiffuseColor',[.5]*3);d=np.zeros((z,z,4),np.uint8);d[...,:3]=np.clip(np.array(c[:3])[::-1]*255,0,255);d[...,3]=255
        if op is not None:d[...,3]=np.minimum(d[...,3],op[...,3] if op[...,3].min()<250 else op[...,0])
        a_=d[...,3:].astype(np.float32)/255;q=d[...,:3].astype(np.float32)
        if a_.min()<.9:
            for r in(3,9,31):
                bl=cv2.blur(np.dstack([q*a_,a_]),(r,r));fil=bl[...,:3]/np.maximum(bl[...,3:],1e-3);q=np.where(a_>.4 if r==3 else a_>.02,q,fil);a_=np.maximum(a_,(bl[...,3:]>.01)*1.)
        T[y0:y0+z,x0:x0+z,:3]=q;T[y0:y0+z,x0:x0+z,3]=d[...,3]
        if n is not None:Nn[y0:y0+z,x0:x0+z,1]=n[...,1];Nn[y0:y0+z,x0:x0+z,2]=n[...,2]
        if s is not None:Nn[y0:y0+z,x0:x0+z,0]=np.clip(s[...,:3].mean(-1)*.55,0,255)
    c=uv.copy();c[...,1]=1-c[...,1];e=.8/1024
    for m,(x0,y0,z) in pos.items():
        q=MI==m;t=c[q];t-=np.floor(t.mean(1,keepdims=True));t=np.clip(t,e,1-e);t[...,0]=(x0+t[...,0]*z)/TW;t[...,1]=(y0+t[...,1]*z)/S;c[q]=t
    ch=charts(I)*8+MI
    # نمد ألوان كل قطعة برّه حدودها حتى ما يبين خط بمكان الخياطة
    mk=np.zeros((S,TW),np.uint8);cv2.fillPoly
    for t in np.round(c*[TW,S]*8).astype(np.int32):cv2.fillConvexPoly(mk,t,255,cv2.LINE_8,3)
    mk=cv2.erode(mk,np.ones((3,3),np.uint8));_,lb=cv2.distanceTransformWithLabels(255-mk,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL);ds=cv2.distanceTransform(255-mk,cv2.DIST_L2,5);yy,xx=np.nonzero(mk);LU=np.zeros((lb.max()+1,2),int);LU[lb[yy,xx]]=np.stack([yy,xx],1);q=LU[lb];fl=(mk==0)&(ds<14);T[fl]=T[q[fl][:,0],q[fl][:,1]];Nn[fl]=Nn[q[fl][:,0],q[fl][:,1]]
    # الطول: نوحّد على المتوسط مالتنا
    h=V[:,1].max();print(name,'h %.2f'%h,'tri',len(I),'mats',[f.name(mats[m]) for m in use],'uv ok',flush=True)
    av=dict(name=name,V=V,I=I,uv=c,ch=ch,W=W,T=Image.fromarray(cv2.cvtColor(cv2.resize(T,(384,256),interpolation=3),cv2.COLOR_BGRA2RGBA)),J=J,R=R,A=A,JT=JT,f=fem,op=np.zeros(len(I),bool));av['full']=T
    d=OUT+'data/'
    for k_,im in((f'pp_{name}.png',T),(f'pp_{name}_x.png',Nn[...,::1] if 0 else cv2.resize(Nn,(768,512),interpolation=3))):
        # البرنامج يقرا أحمر=X أخضر=Y أزرق=لمعة، والصورة BGR
        cv2.imwrite(d+k_,im);pathlib.Path(d+k_+'.import').write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\ncompress/normal_map=2\nmipmaps/generate=true\nprocess/fix_alpha_border=true\ndetect_3d/compress_to=0\n')
    return av
def save2(av,name,q=80):
    pk=pack.Pack(); J=av['JT']; H={'bones':[[n,B.index(PAR[n]) if PAR[n] else -1]+[round(float(x),4) for x in (J[n]-(J[PAR[n]] if PAR[n] else 0))] for n in B],'g':'f' if av['f'] else 'm','lod':[]}; av['L']=[]
    for t,tol in ((9500,.004),(3000,.02),(900,.06)):
        l=lod(av,t,tol); av['L'].append(l); w=np.argsort(-l['W'],1)[:,:4]; ww=np.take_along_axis(l['W'],w,1); ww/=ww.sum(1)[:,None]; H['lod'].append({'nv':len(l['P']),'ni':len(l['I'])*3,'o':len(pk.blob)})
        for a,ty in ((np.round(l['P'],4),'f4'),(np.round(l['N'],2),'f4'),(np.round(l['U'],4),'f4'),(w,'i4'),(np.round(ww,2),'f4'),(l['I'][:,::-1],'i4')): pk.blob+=np.ascontiguousarray(a.astype(ty)).tobytes()
    b=io.BytesIO(); av['T'].save(b,'WEBP',quality=q,method=6); H['tex']=[len(pk.blob),len(b.getvalue())]; pk.blob+=b.getvalue(); z=pk.save(name+'.m3d',H); print(name,av['name'],'KB',z//1024,'tex',len(b.getvalue())//1024,av['T'].size,[len(l['I']) for l in av['L']],'bad',[l['bad'] for l in av['L']]); return av
U='/mnt/user-data/uploads/'
if __name__=='__main__':
    P=sorted(glob.glob(U+'*Sit_To_Stand__*.fbx'),key=lambda p:int(p.split('__')[1].split('_')[0]))+[glob.glob(U+'*Sit_To_Stand_6.fbx')[0]]
    ims=[];C,R0,R1=pickle.load(open('clips.pkl','rb'))
    for i,p in enumerate(P):
        n='x%d'%(i+1);v=mx(p,n,i<5);sv=v['T'];save2(v,'av_'+n);v['T']=Image.fromarray(cv2.cvtColor(v['full'],cv2.COLOR_BGRA2RGBA))
        ims.append(view(pose(v,C['m_walk_neutral'],.3,0),.7,.05,4.4,(0,.92,0),300,500,fov=26));ims.append(view(pose(v,C['m_idle_neutral_01'],.0,0),.3,.03,1.15,(0,1.62,.02),300,300,fov=26))
    s=Image.new('RGB',(300*len(P),800))
    for i in range(len(P)):s.paste(ims[i*2],(i*300,0));s.paste(ims[i*2+1],(i*300,500))
    s.resize((1900,int(800*1900/(300*len(P))))).save('/home/claude/z.jpg',quality=90)
