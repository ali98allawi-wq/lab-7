from bake import *
import cv2,os,subprocess,io,shutil
from PIL import Image
OUT='/home/claude/repo/mazad/town/data/people.bin'
TX=A+'textures/'
W4=1000.
blobs=[];H={'b':{},'p':{},'t':{},'bn':GN,'bp':GP};o=0
def put(b):
    global o
    z=zlib.compress(b,9);blobs.append(z);r=[o,len(z),len(b)];o+=len(z);return r
def fl(a,q):return (np.round(np.asarray(a),q)+0.).astype('<f4').tobytes()
SRC=B['source'].astype(int);BI_=B['indices'].reshape(-1,3).astype(int);BU=B['uv'].reshape(-1,2)
# عيون وأسنان مو من الجسم
Pb={};Mb={};Jb={};Sc={}
for k,g,ag,mu,we in BODY:
    P=morph(g,ag,mu,we,RACE if g else RF);M_,JT=rig(P);Pb[k]=P;Mb[k]=M_;Jb[k]=JT
HW=(WE*(JO==BN.index('head'))).sum(1)+(WE*((JO==BN.index('eye_l'))|(JO==BN.index('eye_r')))).sum(1)
HW=np.clip(HW*1.15,0,1)
TP={}
for k,g,*_ in BODY:
    V=skin(Pb[k],JO.astype(int),WE,Mb[k]);TP[k]=V
def sc_of(k):
    a=k[0]+'0';V=TP[a][SRC];return (1.80 if k[0]=='m' else 1.685)/(V[:,1].max()-V[:,1].min())
KS={'m':sc_of('m'),'f':sc_of('f')}
OFF={};T0={k:v.copy() for k,v in TP.items()}
for k,*_ in BODY:
    s=KS[k[0]];V=T0[k]*s;a=k[0]+'0';ref=T0[a]*s
    hj=lambda q:Jb[q][BN.index('head')]*s
    ref=ref+(hj(k)-hj(a));V=V*(1-HW[:,None])+ref*HW[:,None]
    y0=V[SRC][:,1].min();V[:,1]-=y0;TP[k]=V;j=gbones(Jb[k])*s;j[:,1]-=y0;Jb[k+'g']=j;OFF[k]=y0
ALL=[k for k,*_ in BODY]
LODQ={};LIDX={};shutil.rmtree('/tmp/lod',ignore_errors=True)
def lodreq(key,V,I,U,t):
    os.makedirs('/tmp/lod',exist_ok=True);V=V.astype('<f4');open(f'/tmp/lod/{key}.p','wb').write(V.tobytes());open(f'/tmp/lod/{key}.i','wb').write(I.astype('<u4').tobytes());open(f'/tmp/lod/{key}.u','wb').write(U.astype('<f4').tobytes());LODQ[key]={'t':t}
parts=[]
# الجسم
bi,bw=gw(JO.astype(int),WE);bod={'nv':len(SRC),'uv':np.c_[BU[:,0],1-BU[:,1]],'I':BI_,'bi':bi[SRC],'bw':bw[SRC],'pos':{k:TP[k][SRC] for k in ALL},'n':{g:normals(TP[g+'0'],SRC,BI_) if 0 else None for g in 'mf'}}
def nrm(V,src,I):
    n=np.zeros((src.max()+1,3));f=np.cross(V[I[:,1]]-V[I[:,0]],V[I[:,2]]-V[I[:,0]])
    for k in range(3):np.add.at(n,src[I[:,k]],f)
    n=n[src];return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
lodreq('skin',TP['m0'][SRC],BI_,BU,[6500,1300])
# تعابير الوجه: كل واحد فرق صغير على نقاط الراس
FACE={}
for m in MO['modifiers']:
    for sg,q in(('-','decr'),('+','incr')):
        d=np.zeros((N,3))
        for t in m.get(q) or []:i,x=tgt(MM,t,MO['quant']);d[i]+=x
        if np.abs(d).max()>0:FACE[m['id']+sg]=d
FD={}
for g in 'mf':
    P0=Pb[g+'0'];gn=1 if g=='m' else 0;R0=RACE if gn else RF
    for nm,(ag,rc) in dict(old=(.72,R0),afr=(.45,dict(african=.8,asian=.05,caucasian=.15)),asi=(.45,dict(african=.05,asian=.8,caucasian=.15))).items():
        Q=morph(gn,ag,.6 if gn else .5,.5 if gn else .45,rc);jq=point(Q,RG['bones'][BN.index('head')]['head']);j0=point(P0,RG['bones'][BN.index('head')]['head']);FD[g+nm]=((Q-jq)-(P0-j0))*HW[:,None]
def sparse(d,s):
    d=d*s;i=np.nonzero(np.abs(d).max(1)>.00025)[0];return i,d[i]
def deltas(fn,hw=None):
    """fn: من فروق الجسم إلى فروق القطعة"""
    r={}
    for g in 'mf':
        for k,d in list(FACE.items())+[(x[1:],y) for x,y in FD.items() if x[0]==g]:
            i,x=sparse(fn(d),KS[g])
            if len(i):r[g+k]=(i,x)
    return r
bod['d']=deltas(lambda d:d[SRC])
def tex(im,key,q=84):
    b=io.BytesIO();im.save(b,'WEBP',quality=q,method=6);H['t'][key]=put(b.getvalue())+[im.size[0]]
    return len(b.getvalue())
def lin(a):return (a/255.)**2.2
def meanlum(im,uv,I):
    a=np.asarray(im.convert('RGBA')).astype(float);h,w=a.shape[:2];m=np.zeros((h,w),np.uint8)
    for t in np.round(uv[I]*[w,h]).astype(np.int32):cv2.fillConvexPoly(m,t%max(h,w) if 0 else t,1)
    k=(m>0)&(a[...,3]>128)
    if not k.any():return .2
    return float((lin(a[...,:3][k])@[.2126,.7152,.0722]).mean())
def item(id,slot,gs,key=None,size=1024,keep=None,imgf=None):
    """gs: 'm','f' أو الاثنين. القطع الي على الراس تنخزن مرة لكل جنس"""
    it=Item(id);head=slot in HEADS;res=[];im=Image.open(TX+it.i['texture']);uv=np.c_[it.uv[:,0],1-it.uv[:,1]];src=it.src;I=it.I
    F={k:it.fit(Pb[k]) for k in ALL if k[0] in gs}
    T={}
    for k in F:
        if head and k[1]!='0':continue
        V=skin(F[k],it.j,it.we,Mb[k])*KS[k[0]];V[:,1]-=OFF[k]
        if id=='toigo_basic_tucked_t-shirt':
            lo_=V[np.unique(src)][:,1].min();t=np.clip((lo_+.13-V[:,1])/.13,0,1);V[:,1]-=.105*t;SB=TP[k][np.unique(SRC)];zc_=float(SB[np.abs(SB[:,1]-lo_)<.02][:,2].mean());ang=np.arctan2(V[:,0],V[:,2]-zc_);sa=np.arctan2(SB[:,0],SB[:,2]-zc_);sr=np.hypot(SB[:,0],SB[:,2]-zc_);arm_=np.abs(SB[:,0])<.26
            for vi_ in np.nonzero(t>0)[0]:
                q=arm_&(np.abs(SB[:,1]-V[vi_,1])<.02)&(np.abs((sa-ang[vi_]+np.pi)%(2*np.pi)-np.pi)<.16)
                if q.any():rr_=np.hypot(V[vi_,0],V[vi_,2]-zc_);k_=max(1.,(sr[q].max()+.010)/max(rr_,.01));V[vi_,0]*=k_;V[vi_,2]=zc_+(V[vi_,2]-zc_)*k_
        T[k]=V[src]
    c=comps(I,src) if slot=='suit' else np.zeros(len(I),int);y0=T[list(T)[0]];hip=Jb[list(T)[0]+'g'][0,1]
    grp={}
    for z in np.unique(c):
        q=y0[I[c==z]][...,1];md=(q.min()+q.max())/2;s='top' if md>hip+.13 or (slot=='suit' and id=='male_worksuit01' and (c==z).sum()<100) else 'bot'
        if id in('male_casualsuit01',):s='suit'
        grp.setdefault(s if slot=='suit' else slot,[]).append(z)
    if id=='male_worksuit01':grp={'suit':list(np.unique(c))}
    key=key or id;im=im.convert('RGBA' if it.i['cutout'] else 'RGB')
    if im.size[0]>size:im=im.resize((size,size),Image.LANCZOS)
    if imgf:im=imgf(im)
    tex(im,key);bi,bw=gw(it.j.astype(int),it.we);bi=bi[src];bw=bw[src]
    hidev=np.zeros(N,bool);hidev[it.hide]=True
    for s,zs in grp.items():
        J_=I[np.isin(c,zs)];u,inv=np.unique(J_,return_inverse=True);Ii=inv.reshape(-1,3);pk=f'{key}' if len(grp)==1 else f'{key}_{s}'
        p={'slot':s,'g':gs,'tx':key,'uv':uv[u],'I':Ii,'bi':bi[u],'bw':bw[u],'pos':{k:T[k][u] for k in T},'cut':it.i['cutout'],'src':src[u],'lum':meanlum(im,uv,J_)}
        k0=list(T)[0];p['n']=nrm(p['pos'][k0],src[u],Ii)
        # الجلد الي تغطيه القطعة
        h=hidev.copy()
        if slot=='suit' and len(grp)>1:
            yy=TP[k0][:,1];lo,hi=p['pos'][k0][:,1].min(),p['pos'][k0][:,1].max();h&=(yy>lo+.03) if s=='top' else (yy<hi-.03)
        if not head:
            # جلد قريب من القماش وبعيد عن حافته: ما نحتاجه، ويطلع منه أحياناً
            from scipy.spatial import cKDTree
            su=p['src'];ed=np.sort(np.concatenate([su[Ii][:,[0,1]],su[Ii][:,[1,2]],su[Ii][:,[2,0]]]),1);ue,cn=np.unique(ed,axis=0,return_counts=True);bv=np.isin(su,np.unique(ue[cn==1]))
            for k in p['pos']:
                Q=p['pos'][k];SV=TP[k];d,_=cKDTree(Q).query(SV);db,_=cKDTree(Q[bv]).query(SV) if bv.any() else (np.full(len(SV),9.),0);h=h|((d<.022)&(db>.035))
        p['hide']=h[SRC] if not head or slot in('hat','helm') else None
        if head:p['d']=deltas(lambda d:it.delta(d)[src[u]])
        nt=len(Ii);lodreq(pk.replace('/','_'),p['pos'][k0],Ii,p['uv'],[max(60,int(nt*.3)),max(24,int(nt*.08))]);p['key']=pk;parts.append(p);res.append((pk,s,nt,round(p['lum'],3)))
    print(id,res,flush=True)
HEADS=('hair','brow','lash','eyes','beard','must','glass','hat','helm')
SUITS_M=['male_casualsuit0%d'%i for i in range(1,7)]+['male_elegantsuit01','male_worksuit01'];SUITS_F=['female_casualsuit01','female_casualsuit02','female_sportsuit01','female_elegantsuit01']
SH={k:k for k in ()}
if __name__=='__main__':
    for i in SUITS_M:item(i,'suit','m')
    for i in SUITS_F:item(i,'suit','f')
    for i in('namuhekam_male_polo_shirt',):item(i,'top','m')
    for i in('toigo_fisherman_sweater','toigo_basic_tucked_t-shirt'):item(i,'top','f')
    item('toigo_wool_pants','bot','mf');item('cortu_cargo_pants','bot','m')
    for i in('toigo_long_full_skirt',):item(i,'bot','f')
    for i in('toigo_shift_dress','toigo_halter_dress_midi'):item(i,'dress','f')
    for i in('shoes01','shoes02','shoes03','shoes04','shoes05','shoes06'):item(i,'shoes','mf',size=512)
    item('toigo_ankle_boots_male','shoes','m',size=512);item('toigo_ankle_boots_female','shoes','f',size=512)
    for i in('short01','short02','short03','short04','culturalibre_hair_05','cortu_short_messy_hair','afro01','cortu_strawberry_cloud_hair'):item(i,'hair','mf')
    for i in('long01','ponytail01','braid01','bob01','bob02','toigo_curled_under_bob_with_bangs','cortu_straight_bangs','faydaen_hair_1'):item(i,'hair','f')
    for i in(1,2,3,4,8,9,10,12):item('eyebrow%03d'%i,'brow','mf',size=512)
    item('eyelashes01','lash','mf',size=512);item('low-poly','eyes','mf',size=512)
    for i in('beard_goatee','beard_short'):item(i,'beard','m',size=512)
    item('rehmanpolanski_moustache_viking','must','m',size=512)
    for i in('spamrakuen_tbm_glasses_frames_01','spamrakuen_sagerfrogs_glasses_01','spamrakuen_sagerfrogs_glasses_02','spamrakuen_sagerfrogs_glasses_04'):item(i,'glass','mf',size=256)
    item('fedora01','hat','mf',size=512);item('culturalibre_motorcycle_helmet','helm','mf',size=512)
    # الماسك: سطح ناعم فوگ الخشم والحلگ
    res={'slot':'mask','g':'mf','tx':'','cut':False,'lum':1.,'pos':{},'hide':None};D_={};from scipy.spatial import cKDTree
    az=np.radians(np.linspace(-98,98,37));rw=np.linspace(0,1,13)
    for g in 'mf':
        Vb=TP[g+'0'];hv=np.nonzero(HW>.9)[0];hv=hv[np.isin(hv,SRC)];P_=Vb[hv];ey=Vb[np.unique(Item('low-poly').ref)][:,1].mean();zc=P_[np.abs(P_[:,1]-ey+.05)<.02][:,2].mean();aa=np.arctan2(P_[:,0],P_[:,2]-zc);rr=np.hypot(P_[:,0],P_[:,2]-zc)
        chin=P_[(np.abs(P_[:,0])<.01)&(P_[:,2]>zc+.62*(P_[np.abs(P_[:,0])<.015][:,2].max()-zc))][:,1].min();R_=np.zeros((13,37));Y_=np.zeros((13,37))
        for i,a in enumerate(az):
            f=abs(a)/np.radians(98);top=ey-.020-.012*f;bot=chin+.006+.030*f*f;md=(top+bot)/2+.012*f;h=(top-bot)/2;k=np.clip((f-.62)/.22,0,1);h=h*(1-k)+.0035*k
            for j,t in enumerate(rw):
                y=md+h*(1-2*t);Y_[j,i]=y;d=np.abs((aa-a+np.pi)%(2*np.pi)-np.pi)*.075;w=(d<.012)&(np.abs(P_[:,1]-y)<.012);R_[j,i]=rr[w].max() if w.any() else np.nan
        for j in range(13):
            q=np.isfinite(R_[j]);R_[j]=np.interp(np.arange(37),np.nonzero(q)[0],R_[j][q])
        S_=cv2.GaussianBlur(R_,(0,0),1.3);S_=np.maximum(S_,R_-.002)+.0055;S_=cv2.GaussianBlur(S_,(0,0),.6)
        V=np.stack([np.sin(az)[None]*S_,Y_,np.cos(az)[None]*S_+zc],-1).reshape(-1,3);res['pos'][g+'0']=V;D_[g]=hv[cKDTree(P_).query(V)[1]]
    I=[];
    for j in range(12):
        for i in range(36):a=j*37+i;I+=[(a,a+37,a+1),(a+1,a+37,a+38)]
    I=np.array(I);n_=normals(res['pos']['m0'],np.arange(13*37),I)
    if (n_*(res['pos']['m0']-res['pos']['m0'].mean(0)))[:,2].sum()<0:I=I[:,::-1];n_=-n_
    dd={}
    for g in 'mf':
        for k,(i,x) in deltas(lambda d:d[D_[g]]).items():
            if k[0]==g:dd[k]=(i,x)
    res.update(uv=np.stack(np.meshgrid(np.linspace(0,1,37),rw),-1).reshape(-1,2),I=I,n=n_,d=dd,bi=np.tile([5,0,0,0],(481,1)),bw=np.tile([1.,0,0,0],(481,1)),key='mask');lodreq('mask',res['pos']['m0'],I,res['uv'],[400,120]);parts.append(res)
    # ملابس عراقية
    import robe
    M=robe.Maker(TP,{k:Jb[k+'g'] for k in ALL},SRC,BI_,bi,bw,HW,FACE,deltas,ALL,nrm);M.GN=GN;ev=np.unique(Item('low-poly').ref);M.eye={g:float(TP[g+'0'][ev][:,1].mean()) for g in 'mf'}
    def add(key,slot,g,r,tx,hd=False,cut=(.35,.10)):
        v,F,U,i,w,W,cov=r;ti=TI.get(tx);lum=float((lin(np.asarray(ti).astype(float))@[.2126,.7152,.0722]).mean()) if ti is not None else 1.
        p=M.part(key,slot,g,v,F,U,i,w,W,cov,lum,tx,hd);nt=len(F);lodreq(key,v,F,U,[int(nt*cut[0]),int(nt*cut[1])]);parts.append(p);print(key,nt,round(lum,3),flush=True)
    TI={'dish':robe.t_robe('dish'),'abaya':robe.t_robe('abaya'),'shem_r':robe.t_shem((168,30,34)),'shem_b':robe.t_shem((26,26,28)),'plain':robe.t_plain()}
    for k,i in TI.items():tex(i,k,82)
    add('dish','top','m',M.robe('m','dish',5200,flare=26.),'dish');add('abaya','top','f',M.robe('f','abaya',5600,tor=.020,cuff=.052,flare=16.,hem=.030,fold=.014,wrist=.004),'abaya')
    add('hijab','hat','f',M.head('f','hijab',3200),'plain',True)
    r=M.head('m','shemagh',3600)
    for k in('shem_r','shem_b'):add(k,'hat','m',r,k,True)
    add('ghutra','hat','m',r,'plain',True);add('egal','egal','m',M.egal(),'',True,(.5,.25))
    json.dump(LODQ,open('/tmp/lod/in.json','w'));r=json.loads(subprocess.check_output(['node','lod.mjs']))
    # عيون: ألوان
    for e in('brown','brownlight','green','blue','grey'):
        tex(Image.open(TX+f'eye_{e}.jpg').convert('RGB').resize((512,512),Image.LANCZOS),'eye_'+e)
    # جلد: خمس درجات لكل جنس، وواحد كبير بالعمر
    def soft(b,s):return np.where(s<=.5,b-(1-2*s)*b*(1-b),b+(2*s-1)*((np.where(b<=.25,((16*b-12)*b+4)*b,np.sqrt(b)))-b))
    wm=np.array([0xc0,0x75,0x48])/255.
    for g,nm in(('m','male'),('f','female')):
        for ag in('young','middleage'):
            a,b=[np.asarray(Image.open(TX+f'skin_{ag}_{r_}_{nm}.jpg').convert('RGB').resize((2048,2048),Image.LANCZOS)).astype(np.float32)/255 for r_ in('caucasian','african')]
            for i,t in enumerate((.10,.28,.42,.60,.85)):
                if ag!='young' and i not in(1,2):continue
                c=a*(1-t)+b*t;w=np.sin(np.pi*t)*.45;c=c*(1-w)+soft(c,wm)*w
                n=tex(Image.fromarray((np.clip(c,0,1)*255).astype(np.uint8)),f'skin_{g}{i}'+('' if ag=='young' else 'o'),82);print(g,ag,i,n//1024,'KB',flush=True)
    m=Image.open(A+'masks/mask_beard.png');print('mask',m.mode,m.size);m=m.convert('RGBA').split()[3] if m.mode in('RGBA','LA') else m.convert('L');tex(Image.merge('RGB',[m.resize((1024,1024),Image.LANCZOS)]*3),'beard')
    m=Image.open(A+'masks/mask_lips.png');m=m.convert('RGBA').split()[3] if m.mode in('RGBA','LA') else m.convert('L');tex(Image.merge('RGB',[m.resize((512,512),Image.LANCZOS)]*3),'lips')
    for k in ALL:
        j=Jb[k+'g'];H['b'][k]=[[GN[i],GP[i]]+[round(float(x),4) for x in (j[i]-(j[GP[i]] if GP[i]>=0 else 0))] for i in range(28)]
    def lodi(k,n):return np.fromfile(f'/tmp/lod/{k}.{n}','<u4')
    def w16(b):return b
    def emit(p,key):
        e={'nv':len(p['uv']),'slot':p.get('slot','skin'),'g':p.get('g','mf'),'tx':p.get('tx',''),'cut':p.get('cut',False),'lum':round(p.get('lum',.2),4)}
        e['uv']=put(fl(p['uv'],4));e['bi']=put(p['bi'].astype('<i4').tobytes());w_=np.round(p['bw'],3);w_[:,0]+=1-w_.sum(1);e['bw']=put(w_.astype('<f4').tobytes())
        e['n']={g:put(fl(x,2)) for g,x in p['n'].items()} if isinstance(p['n'],dict) else {'':put(fl(p['n'],2))}
        e['v']={k:put(fl(x,4)) for k,x in p['pos'].items()}
        I0=p['I'][:,::-1].ravel().astype('<i4');e['i']=[put(I0.tobytes())]+[put(lodi(key,n).reshape(-1,3)[:,::-1].ravel().astype('<i4').tobytes()) for n in(1,2)]
        if p.get('hide') is not None:e['h']=put(p['hide'].astype(np.uint8).tobytes())
        if key in('hijab','shem_r','shem_b','ghutra'):e['hh']=1
        if p.get('d'):
            e['d']={}
            for k,(i,x) in p['d'].items():e['d'][k]=[len(i)]+put(i.astype('<i4').tobytes()+fl(x,4))
        H['p'][key]=e
    bod['n']={g:nrm(TP[g+'0'][SRC],SRC,BI_) for g in 'mf'};emit(bod,'skin')
    for p in parts:emit(p,p['key'])
    # قياسات الراس للشفقات القديمة: عين، گدام العين، نص العرض، گدام، ورا، فوگ
    ey=np.unique(Item('low-poly').ref)
    H['hd']={}
    for g in 'mf':
        V=TP[g+'0'];j=Jb[g+'0g'][5];e=V[ey];hv=V[SRC[HW[SRC]>.9]];ex=float(e[:,1].mean());top=hv[hv[:,1]>ex+.02];H['hd'][g]=[round(float(x),4) for x in(ex-j[1],e[:,2].max()-j[2],np.abs(top[:,0]).max(),top[:,2].max()-j[2],top[:,2].min()-j[2],hv[:,1].max()-j[1])]
    hb=json.dumps(H,separators=(',',':')).encode();open(OUT,'wb').write(struct.pack('<I',len(hb))+hb+b''.join(blobs));print('MB',os.path.getsize(OUT)/1e6,'json',len(hb),'geo',{k:v for k,v in list(r.items())[:6]},H['hd']);print({k:H['b'][k][0][3] for k in ALL})
    print('tex MB',sum(v[1] for v in H['t'].values())/1e6)
