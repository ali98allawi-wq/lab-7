from city2 import *
# ============ الأرض برّه المدينة ============
X0,Z0,X1,Z1=-960,-1056,960,736;RS=2.;IW=int((X1-X0)/RS);IH=int((Z1-Z0)/RS)
pix=lambda P:np.round((np.asarray(P,float)-[X0,Z0])/RS*8).astype(np.int32)
M=np.full((IH,IW),255,np.uint8);HR=np.zeros((IH,IW),np.float32)
outer=[f for f in TERR if f['a']<0][0];loop=[f for f in TERR if f['a']>0][0]
M[:]=0;cv2.fillPoly(M,[pix(outer['P'])],255,shift=3);cv2.fillPoly(M,[pix(loop['P'])],0,shift=3)
for e in E:
    if e['kind']=='hill':
        for p,y in zip(np.repeat(e['Q'],4,0)[:-3]+(np.tile(np.arange(4),len(e['Q']))[:-3,None]/4)*np.repeat(np.diff(e['Q'],axis=0,append=e['Q'][-1:]),4,0)[:-3],np.interp(np.arange(len(e['Q'])*4-3)/4,np.arange(len(e['Q'])),e['qy'])):cv2.circle(HR,tuple(pix(p).tolist()),int(9/RS*8),float(y),-1,shift=3)
d,lab=cv2.distanceTransformWithLabels(255-M,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL);d*=RS;zz=M>0;LH=np.zeros(lab.max()+1,np.float32);LH[lab[zz]]=HR[zz];NH=LH[lab]
def samp(I,x,z):
    u=np.clip((np.asarray(x)-X0)/RS-.5,0,IW-1.01);v=np.clip((np.asarray(z)-Z0)/RS-.5,0,IH-1.01);i=u.astype(int);j=v.astype(int);a=u-i;b=v-j;return (I[j,i]*(1-a)+I[j,i+1]*a)*(1-b)+(I[j+1,i]*(1-a)+I[j+1,i+1]*a)*b
near=lambda I,x,z:I[np.clip(((np.asarray(z)-Z0)/RS).astype(int),0,IH-1),np.clip(((np.asarray(x)-X0)/RS).astype(int),0,IW-1)]
NHs=cv2.GaussianBlur(NH,(0,0),3)
def ground(x,z):
    x=np.asarray(x,float);z=np.asarray(z,float);h=hill(x,z)+.0;uv=unwarp(np.stack([x,z],-1));u,v=uv[...,0],uv[...,1]
    h=h+.6*np.sin(x/23)*np.sin(z/19)*sm(20,80,samp(d,x,z))
    dd=samp(d,x,z);w=sm(46,10,dd);h=h*(1-w)+(samp(NHs,x,z)-.05)*w
    s=np.maximum(0,v-413);b=.05-.062*s-.0006*s*s;h=np.where(v>413,np.minimum(b,h),h);h=np.maximum(h,-9)
    # النهر
    c=np.where(v<-150,195+30*np.sin(z/130)*sm(-170,-420,v)-0*z,195);r=np.abs(np.where(v<-150,u,u)-c);rv=np.where(r<44,-5.,-5+(r-44)*.33);h=np.where((v<-138)|(v>405),np.minimum(h,np.maximum(rv,-5)),h);return h
# شبكة: 16م، و4م يم الطريق والحافات
C16=16;gx=np.arange(X0,X1,C16);gz=np.arange(Z0,Z1,C16);fine=np.zeros((len(gz),len(gx)),bool);skip=fine.copy()
for j,z in enumerate(gz):
    for i,x in enumerate(gx):
        q=d[int((z-Z0)/RS):int((z+C16-Z0)/RS),int((x-X0)/RS):int((x+C16-X0)/RS)];m=M[int((z-Z0)/RS):int((z+C16-Z0)/RS),int((x-X0)/RS):int((x+C16-X0)/RS)];fine[j,i]=q.min()<26
        uv=unwarp((x+8,z+8));fine[j,i]|=(uv[1]<-140 and abs(uv[0]-195)<72) or 405<uv[1]<450
        ci=cv2.pointPolygonTest(outer['P'].astype(np.float32).reshape(-1,1,2),(float(x+8),float(z+8)),True)
        skip[j,i]=(m>0).all() and ci>13
def cell(x,z,s,ed):
    n=int(C16/s);t=np.arange(n+1)*s;Xg,Zg=np.meshgrid(x+t,z+t);H=ground(Xg,Zg);dd=samp(d,Xg,Zg);low=dd<4.2;H=np.where(low,np.minimum(H,np.where(near(M,Xg,Zg)>0,near(HR,Xg,Zg),near(NH,Xg,Zg))-1.6),H)
    if n>1:
        k=np.linspace(0,1,n+1)
        if ed[0]:H[0]=H[0,0]*(1-k)+H[0,-1]*k
        if ed[1]:H[-1]=H[-1,0]*(1-k)+H[-1,-1]*k
        if ed[2]:H[:,0]=H[0,0]*(1-k)+H[-1,0]*k
        if ed[3]:H[:,-1]=H[0,-1]*(1-k)+H[-1,-1]*k
    P=np.stack([Xg,H,Zg],-1).reshape(-1,3);T=[]
    for j in range(n):
        for i in range(n):a=j*(n+1)+i;T+=[[a,a+n+1,a+1],[a+1,a+n+1,a+n+2]]
    return P,np.array(T)
co=lambda j,i:0<=j<len(gz) and 0<=i<len(gx) and not fine[j,i] and not skip[j,i]
for j,z in enumerate(gz):
    for i,x in enumerate(gx):
        if skip[j,i]:continue
        P,T=cell(x,z,4. if fine[j,i] else 16.,(co(j-1,i),co(j+1,i),co(j,i-1),co(j,i+1)));
        if (P[:,1]<-6.5).all():continue
        tris('terr',P,up(P,T))
# حافة ناعمة من الرصيف للأرض
for f in(outer,loop):
    P=f['P'];Y=f['Y'];sk=np.zeros(len(P),bool)
    for a,S,yy,ei in f['sides']:
        if E[ei]['kind']=='bridge':sk[a:a+len(S)]=True
    k=np.r_[True,np.linalg.norm(np.diff(P,axis=0),axis=1)>.05];P,Y,sk=P[k],Y[k],sk[k];Dn=np.roll(P,-1,0)-np.roll(P,1,0);Dn/=np.linalg.norm(Dn,axis=1,keepdims=True);n_=np.stack([Dn[:,1],-Dn[:,0]],1);mid=P+n_*2;ins=near(M,mid[:,0],mid[:,1]);n_=-n_ if (ins>0).mean()>.5 else n_
    rows=[(P,Y)]
    for o in(3.,7.,11.5):
        Q=P+n_*o;dd=samp(d,Q[:,0],Q[:,1]);g=ground(Q[:,0],Q[:,1]);w=sm(1.,11.,np.full(len(P),o));rows.append((Q,np.where(dd<o-2.2,Y-1.8,Y*(1-w)+(g-.03)*w)))
    for (A,a),(B,b) in zip(rows,rows[1:]):
        A3=np.stack([A[:,0],a,A[:,1]],1);B3=np.stack([B[:,0],b,B[:,1]],1);n=len(P)
        for i in range(n):
            j=(i+1)%n
            if sk[i] and sk[j]:continue
            q=np.array([A3[i],A3[j],B3[i],B3[j]]);tris('terr',q,up(q,[[0,1,2],[1,3,2]]))
# درابزين معدني للجسور والنهر والكورنيش وحواجز الجبل
cor=[];RP=[]
co_=[s for s in outer['sides'] if E[s[3]]['kind']=='st' and unwarp(s[1].mean(0))[1]>395]
def railing(L3,h=1.05,step=2.4,m='rail'):
    L3=np.asarray(L3,float);s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(L3,axis=0),axis=1))];q=np.arange(0,s[-1]+.01,step);R=np.stack([np.interp(q,s,L3[:,k]) for k in range(3)],1)
    for p in R:bbox(m,p[[0,2]],0.,-.035,.035,p[1],p[1]+h,-.035,.035)
    for y,t in((h,.05),(h*.62,.022),(h*.30,.022)):
        for a,b in zip(R,R[1:]):
            d_=b-a;l=np.linalg.norm(d_[[0,2]]);n=np.array([-d_[2],0,d_[0]])/l*t;u=np.array([0,t,0]);A=[a+[0,y,0]+n+u,a+[0,y,0]-n+u,a+[0,y,0]-n-u,a+[0,y,0]+n-u];B=[p+d_ for p in A];P=np.array(A+B);T=[]
            for i in range(4):j=(i+1)%4;T+=[[i,j,i+4],[j,j+4,i+4]]
            T=np.array(T);c=P.mean(0);nn=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]);dd=((P[T].mean(1)-c)*nn).sum(1);T[dd<0]=T[dd<0][:,::-1];tris(m,P,T)
    A=R;B=R+[0,h,0];n=len(A);T=[]
    for i in range(n-1):T+=[[i,i+1,n+i],[i+1,n+i+1,n+i]]
    tris('_wall',np.concatenate([A,B]),np.array(T))
for L3,k in RAIL:railing(L3)
for e in E:
    if e['kind']=='hill':
        P,D,y=e['Q'],e['D'],e['qy'];n_=np.stack([-D[:,1],D[:,0]],1)
        for sd in(-1,1):
            Q=P+n_*sd*(e['hw']+.45);far=P+n_*sd*24;drop=y-ground(far[:,0],far[:,1])>3.2;i=0
            while i<len(P):
                if drop[i]:
                    j=i
                    while j+1<len(P) and drop[j+1]:j+=1
                    if j-i>=3:
                        L3=np.stack([Q[i:j+1,0],y[i:j+1]-.02,Q[i:j+1,1]],1);s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(L3,axis=0),axis=1))]
                        for q in np.arange(0,s[-1],4.):p=[np.interp(q,s,L3[:,k]) for k in range(3)];bbox('conc',np.array([p[0],p[2]]),0.,-.07,.07,p[1],p[1]+.78,-.07,.07)
                        t3=n_[i:j+1]*sd;a=L3+np.stack([-t3[:,0]*.09,np.full(len(L3),.38),-t3[:,1]*.09],1);b=a+[0,.36,0];i3=np.stack([-t3[:,0],0*t3[:,0],-t3[:,1]],1);strip('steel',a,b,False,i3);strip('steel',a+np.stack([t3[:,0]*.05,0*t3[:,0],t3[:,1]*.05],1),b+np.stack([t3[:,0]*.05,0*t3[:,0],t3[:,1]*.05],1),False,-i3);A=L3;B=L3+[0,.8,0];n=len(A);T=[]
                        for q in range(n-1):T+=[[q,q+1,n+q],[q+1,n+q+1,n+q]]
                        tris('_wall',np.concatenate([A,B]),np.array(T))
                    i=j+1
                else:i+=1
# شجر التل والبحر
top=N['top']['p'];n=0
for _ in range(5200):
    x,z=rng.uniform(-640,420),rng.uniform(-900,-275);dd=float(samp(d,x,z))
    if dd<9 or dd>150 or np.hypot(x-top[0],z-top[1])<26:continue
    h=float(ground(x,z))
    if h<1 or rng.random()>.5-.28*sm(60,150,dd):continue
    TREES.append(['fir' if rng.random()<.74 else 'isl' if rng.random()<.6 else 'boulder',x,z,rng.uniform(.75,1.3),h-.1]);n+=1
    if n>900:break
for a,s in((-1,14.),(1,9.)):
    for v in np.arange(-590,620,s):
        if 118<v<272:continue
        q=warp((v+rng.uniform(-2,2),413+ (a>0)*rng.uniform(8,14)));
        if a<0:TREES.append(['dpalm',float(q[0]),float(q[1]),rng.uniform(.95,1.2),float(ground(*q))-.05])
        elif rng.random()<.28:TREES.append(['cpalm' if rng.random()<.6 else 'boulder',float(q[0]),float(q[1]),rng.uniform(.8,1.3),float(ground(*q))-.05])
# رصيف خشب باليخت والقوارب
pq=warp((40,452));pd=warp((40,470))-pq;pd/=np.linalg.norm(pd);pyw=float(np.arctan2(pd[0],pd[1]))
for k in range(3):
    c=warp((40,428))+pd*(8+k*18.6);INS.append(['pier',round(float(c[0]),2),-6.0+0,round(float(c[1]),2),round(pyw,3),1.])
BOATS=[]
for k,(u,w_) in enumerate([(12,34),(-10,30),(66,38)]):
    c=warp((40,428))+pd*w_+np.array([pd[1],-pd[0]])*(u-40);BOATS.append([float(c[0]),float(c[1]),pyw+.4*k])
Y_=warp((-60,505));INS.append(['yacht',float(Y_[0]),SEA-1.6,float(Y_[1]),1.25,1.]);Y_=warp((330,520));INS.append(['yacht',float(Y_[0]),SEA-1.6,float(Y_[1]),-1.9,1.])
view=ground(*top)
# ============ الملاحة ============
nodes=[k for k in N];ni={k:i for i,k in enumerate(nodes)}
NAV=dict(n=[[round(float(N[k]['p'][0]),2),round(float(N[k]['y']),2),round(float(N[k]['p'][1]),2)] for k in nodes],e=[dict(a=ni[e['a']],b=ni[e['b']],hw=e['hw'],k=e['kind'],p=[[round(float(p[0]),2),round(float(y),2),round(float(p[1]),2)] for p,y in zip(e['Q'][::2] if (len(e['Q'])%2) else np.vstack([e['Q'][:-1:2],e['Q'][-1:]]),e['qy'][::2] if (len(e['Q'])%2) else np.r_[e['qy'][:-1:2],e['qy'][-1]])]) for e in E])
# ============ الخريطة ============
MS=2048;mx0,mz0,msc=-1000.,-1100.,MS/2000.
def mp(P):return np.round((np.asarray(P,float)[:,[0,-1]]-[mx0,mz0])*msc*16).astype(np.int32)
im=np.zeros((MS,MS,3),np.uint8);yy,xx=np.mgrid[0:MS:4,0:MS:4];gxw=mx0+xx/msc;gzw=mz0+yy/msc;Hm=ground(gxw,gzw);hl=np.gradient(Hm,4/msc,axis=1)*.7+np.gradient(Hm,4/msc,axis=0)*.7;k=np.clip(Hm/75,0,1)[...,None];col=np.array([128,176,150.])*(1-k)+np.array([112,146,150.])*k;col*=np.clip(1-hl*.55,.72,1.25)[...,None]
uv=unwarp(np.stack([gxw,gzw],-1));beach=(uv[...,1]>413)&(Hm>SEA);col[beach]=[176,212,232];deep=sm(0,9,SEA-Hm)[...,None];sea=np.array([214,186,120.])*(1-deep)+np.array([190,142,70.])*deep;col=np.where((Hm<SEA)[...,None],sea,col);im=cv2.resize(np.clip(col,0,255).astype(np.uint8),(MS,MS),interpolation=cv2.INTER_LINEAR)
def draw(m,c):
    for k,g in G.items():
        if k[2]!=m:continue
        P=np.concatenate(g[0]).reshape(-1,3,3)
        for t in P:cv2.fillPoly(im,[mp(t)],c,cv2.LINE_AA,4)
msk=np.zeros((MS,MS),np.uint8);cv2.fillPoly(msk,[mp(outer['P'])],255,cv2.LINE_8,4);cv2.fillPoly(msk,[mp(loop['P'])],0,cv2.LINE_8,4);im[msk>0]=(206,176,110)
for f in CITY:
    for P in f.get('parts',[f['P']]):cv2.fillPoly(im,[mp(P)],{'res':(176,205,184),'park':(142,196,150),'mosque':(200,214,222),'river':(196,206,210)}.get(f['z'],(214,222,226)),cv2.LINE_AA,4)
draw('paver',(206,224,232));draw('sand_',(150,206,232))
for e in E:
    c=e['Q'];w=(e['hw']*2+3.0)*msc;cv2.polylines(im,[mp(c)],False,(150,158,164),int(round(w+3)),cv2.LINE_AA,4)
for k in N:cv2.circle(im,tuple(mp(np.array([N[k]['p']]))[0].tolist()),int(10*16*msc),(250,250,250),-1,cv2.LINE_AA,4)
for e in E:
    P=np.vstack([N[e['a']]['p'],e['Q'],N[e['b']]['p']]);cv2.polylines(im,[mp(P)],False,(250,250,250) if e['hw']<7 else (150,214,252),int(round(e['hw']*2*msc)),cv2.LINE_AA,4)
for k,x,y,z,yw,s in INS:
    if k.endswith('!') or k in('pier',):continue
    q=KZ[k]['z']
    if min(q[0],q[2])<5 and k not in('yacht',):continue
    cz=KZ[k]['c'];c=orient(np.array([x,z]),yw,cz[0],cz[1]);H=hull(c,q[0],q[2],yw);h=q[1];cv2.fillPoly(im,[mp(H+np.array([1.5,2.2])*min(3,h/12))],(150,160,168),cv2.LINE_AA,4);cc=np.array([168,184,196.]) if k in RES else np.array([186,194,200.]);cc=cc*(1.0 if h<14 else .93 if h<40 else .84);cv2.fillPoly(im,[mp(H)],cc.tolist(),cv2.LINE_AA,4);cv2.polylines(im,[mp(H)],True,(cc*.8).tolist(),1,cv2.LINE_AA,4)
for t in TREES:
    if t[0].endswith('!'):continue
    cv2.circle(im,tuple(mp(np.array([[t[1],t[2]]]))[0].tolist()),int(2.3*16*msc),(96,150,104),-1,cv2.LINE_AA,4)
cv2.imwrite('out/map.jpg',im,[1,90])
# ============ الكتابة ============
LAYR=['road','walk','curb','conc','paver','lawn','plaza','sand_','fence','steel','rail','terr'];blob=bytearray();CH={};tot=collections.Counter()
def weld(P):
    U,ix=np.unique(np.round(P*200).astype(np.int64),axis=0,return_inverse=True);return U/200.,ix.reshape(-1)
def clean(g):
    t=np.concatenate(g[0]).reshape(-1,3,3);n=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]);l=np.linalg.norm(n,axis=1);k=l>1e-6;return t[k],n[k]/l[k][:,None]
# نواعم الأرض تنحسب على كل الخريطة حتى ما تبين حدود القطع
A=[clean(g) for (cx,cz,m),g in G.items() if m=='terr'];At=np.concatenate([a[0] for a in A]).reshape(-1,3);An=np.repeat(np.concatenate([a[1] for a in A]),3,0);key,ix=np.unique(np.round(At*50).astype(np.int64),axis=0,return_inverse=True);ix=ix.reshape(-1);SN=np.zeros((len(key),3));np.add.at(SN,ix,An);SN/=np.maximum(np.linalg.norm(SN,axis=1,keepdims=True),1e-9);SN=SN[ix];o_=0;TN={}
for (cx,cz,m),g in G.items():
    if m=='terr':n=len(clean(g)[0])*3;TN[(cx,cz)]=SN[o_:o_+n];o_+=n
cells=collections.defaultdict(dict)
for (cx,cz,m),g in G.items():cells[(cx,cz)][m]=clean(g)
def emit(V,N_,C,I):
    o=len(blob);blob.extend(V.astype('<f4').tobytes()+N_.astype('<f4').tobytes()+C.astype(np.uint8).tobytes()+I[:,::-1].astype('<i4').tobytes());return [o,len(V),len(I)]
for ck,ms in cells.items():
    e={};S={'g':[],'p':[],'r':[]};F_=[]
    for m,(t,n) in ms.items():
        if not len(t):continue
        if m=='_wall':F_+=[t,t[:,::-1]];continue
        P=t.reshape(-1,3);NN=TN[ck] if m=='terr' else np.repeat(n,3,0);tot[m]+=len(t)
        if m.startswith('paint'):c=np.array([255,255,255,0]) if m=='paint_w' else np.array([245,185,40,0]);q='p'
        else:c=np.array([LAYR.index(m),0,0,0]);q='r' if m=='rail' else 'g'
        S[q].append((P,NN,np.tile(c,(len(P),1))))
        if q=='g':F_.append(t)
    for q,l in S.items():
        if not l:continue
        P=np.concatenate([a[0] for a in l]);NN=np.concatenate([a[1] for a in l]);C=np.concatenate([a[2] for a in l]);K=np.concatenate([np.round(P*200),np.round(NN*(25 if q!='r' else 3)),C],1).astype(np.int64);_,a,ix=np.unique(K,axis=0,return_index=True,return_inverse=True);e[q]=emit(P[a],NN[a],C[a],ix.reshape(-1,3))
    if F_:X=np.concatenate(F_)[:,::-1].reshape(-1,3);o=len(blob);blob.extend(X.astype('<f4').tobytes());e['f']=[o,len(X)]
    CH[f'{ck[0]},{ck[1]}']=e
hg=np.arange(X0,X1,4.);hz=np.arange(Z0,Z1,4.);Hh=ground(*np.meshgrid(hg,hz)).astype(np.float32);HO=len(blob);blob.extend(Hh.astype('<f4').tobytes())
r3=lambda l:[round(float(v),3) if isinstance(v,(float,np.floating)) else v for v in l]
J=dict(ch=CH,ins=[r3(l) for l in INS],spot=SPOT,peds=PEDS,park=PARK,lamps=[r3(l) for l in LAMPS],trees=[[t[0]]+r3(t[1:]) for t in TREES],nav=NAV,place=PLACE,boats=BOATS,h=[HO,len(hg),len(hz),X0,Z0,4],map=[mx0,mz0,2000.],pier=[float(pq[0]),float(pq[1])],top=[float(top[0]),float(N['top']['y']),float(top[1])])
j=zlib.compress(json.dumps(J,separators=(',',':'),default=float).encode(),9);jl=len(json.dumps(J,separators=(',',':'),default=float).encode());b=zlib.compress(bytes(blob),9);open('out/city.bin','wb').write(struct.pack('<4I',len(j),jl,len(b),len(blob))+j+b);print('city.bin',len(b)//1024,'KB raw',len(blob)//1024,dict(tot),'chunks',len(CH))
cv2.imwrite('/tmp/map.jpg',cv2.resize(im,(900,900),interpolation=cv2.INTER_AREA))
