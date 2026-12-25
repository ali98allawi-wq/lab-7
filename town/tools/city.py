"""مخطط المدينة: شوارع بمنحنيات، تقاطعات، أرصفة، بلوكات، بنايات، شجر، دوائر المحلات، خريطة"""
import numpy as np,json,struct,zlib,cv2,sys,collections
sys.path.insert(0,'/home/claude/c5')
rng=np.random.default_rng(7);KERB=.15;SEA=-1.7
XS=[-600,-480,-360,-240,-120,0,120,270,390,510,630];ZS=[-260,-150,-40,70,180,290,400]
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
def warp(p):
    p=np.asarray(p,float);u,v=p[...,0],p[...,1];return np.stack([u+16*np.sin(v/150+.6)+7*np.sin(u/130),v+17*np.sin(u/190+1.1)+6*np.sin(v/90)-26*sm(300,640,u)*sm(-50,400,v)],-1)
def unwarp(q):
    q=np.asarray(q,float);p=q.copy()
    for _ in range(12):p=p-(warp(p)-q)
    return p
def hill(x,z):
    """ارتفاع التل بالشمال"""
    x=np.asarray(x,float);z=np.asarray(z,float);k=sm(-285,-640,z);r=k*(62+20*np.sin(x/120+.5)+14*np.sin(x/57+z/90)+9*np.sin(z/47-x/140));r+=sm(-560,-980,z)*70
    r*=1-.92*np.exp(-((x-(195+30*np.sin(z/130)))/75)**2);e=sm(680,900,np.abs(x-10));return r+e*(10+7*np.sin(z/80)+5*np.sin(x/60+z/50))*sm(430,300,z)
# ---- الشبكة
N={};E=[]
def node(k,p,y=0.):N[k]=dict(p=np.array(p,float),y=y)
for i,x in enumerate(XS):
    for j,z in enumerate(ZS):node((i,j),warp((x,z)))
AV_C={3,5,6,7,9};AV_R={2,4,6}
def edge(a,b,uv,hw,walk=3.4,kind='st',ys=None,raw=False):
    P=np.array(uv,float);P=P if raw else warp(P);E.append(dict(a=a,b=b,P=P,hw=hw,walk=walk,kind=kind,ys=ys));return E[-1]
def lin(a,b,n):return np.linspace(a,b,n)
CUT={((4,3),(5,3)),((2,1),(2,2))}
RIV=6
for j in range(len(ZS)):
    for i in range(len(XS)-1):
        if ((i,j),(i+1,j)) in CUT:continue
        L=XS[i+1]-XS[i];n=max(6,int(L/6));uv=np.stack([lin(XS[i],XS[i+1],n+1),np.full(n+1,ZS[j])],1);hw=8. if j in AV_R else 5.5
        if i==RIV:
            if j not in(1,4,6):continue
            # الجسر: شارع عدل، بعده طلعة بميل ثابت، وظهر الجسر مستوي
            n=int(L/2.5);uv=np.stack([lin(XS[i],XS[i+1],n+1),np.full(n+1,ZS[j])],1);W_=warp(uv);s_=np.r_[0,np.cumsum(np.linalg.norm(np.diff(W_,axis=0),axis=1))];e_=np.minimum(s_,s_[-1]-s_);A_,B_,C_=20.,64.,9.;g_=np.clip(np.minimum((e_-A_)/C_,(B_-e_)/C_),0,1);fine=np.linspace(0,s_[-1]/2,2000);gf=np.clip(np.minimum((fine-A_)/C_,(B_-fine)/C_),0,1);hf=np.cumsum(gf);hf=hf/hf[-1]*3.8;ys=np.interp(e_,fine,hf);print('bridge',round(s_[-1]),'slope %.3f'%(np.gradient(ys,s_).max()));edge((i,j),(i+1,j),uv,8.,2.2,'bridge',ys)
        else:edge((i,j),(i+1,j),uv,hw)
for i in range(len(XS)):
    for j in range(len(ZS)-1):
        if ((i,j),(i,j+1)) in CUT:continue
        L=ZS[j+1]-ZS[j];n=int(L/6);edge((i,j),(i,j+1),np.stack([np.full(n+1,XS[i]),lin(ZS[j],ZS[j+1],n+1)],1),8. if i in AV_C else 5.5)
# طريق الجبل: يطلع بلفات من الشمال الغربي ويرجع من الوسط
def cat(P,st=5.):
    """منحني ناعم يمر بالنقاط"""
    P=np.array(P,float);P=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]);o=[]
    for i in range(1,len(P)-2):
        a,b,c,d=P[i-1:i+3];m=max(2,int(np.linalg.norm(c-b)/2))
        for t in np.linspace(0,1,m,endpoint=False):o.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    o.append(P[-2]);o=np.array(o);s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(o,axis=0),axis=1))];n=int(s[-1]/st);q=np.linspace(0,s[-1],n+1);return np.stack([np.interp(q,s,o[:,k]) for k in(0,1)],1)
A=N[(1,0)]['p'];Z=N[(5,0)]['p'];dirA=N[(1,0)]['p']-N[(1,1)]['p'];dirA/=np.linalg.norm(dirA);dirZ=Z-N[(5,1)]['p'];dirZ/=np.linalg.norm(dirZ)
top=np.array([-215,-690.]);node('top',top)
r1=cat([A,A+dirA*45,(-455,-385),(-520,-455),(-440,-520),(-330,-500),(-290,-560),(-370,-625),(-300,-690),top+[-14,0],top]);r2=cat([top,top+[14,0],(-130,-665),(-70,-600),(-150,-530),(-160,-450),(-60,-430),(-10,-370),Z+dirZ*45,Z])
def hy(P):
    y=hill(P[:,0],P[:,1]);s=y.copy();e=np.minimum(np.arange(len(P)),np.arange(len(P))[::-1])
    for _ in range(260):s[1:-1]=(s[:-2]+2*s[1:-1]+s[2:])/4;s[0]=0 if np.linalg.norm(P[0]-top)>1 else s[0];s[-1]=0 if np.linalg.norm(P[-1]-top)>1 else s[-1]
    return s
y1=hy(r1);y2=hy(r2);yt=(y1[-1]+y2[0])/2;w=sm(80,0,np.arange(len(y1))[::-1]*5.);y1=y1*(1-w)+yt*w;w=sm(80,0,np.arange(len(y2))*5.);y2=y2*(1-w)+yt*w;N['top']['y']=yt
edge((1,0),'top',r1,5.2,0.,'hill',y1,True);edge('top',(5,0),r2,5.2,0.,'hill',y2,True)
# ---- التقاطعات
R0=8.
G=collections.defaultdict(lambda:[[],[]]);COL=[[],0]
def chunk(c):return (int(np.floor(c[0]/96)),int(np.floor(c[2]/96)))
def tris(m,P,T,solid=True):
    P=np.asarray(P,float);T=np.asarray(T,int)
    if not len(T):return
    c=P[T].mean(1);K=np.floor(c[:,[0,2]]/96).astype(int);U,ix=np.unique(K,axis=0,return_inverse=True);ix=ix.reshape(-1)
    for q,k in enumerate(U):G[(int(k[0]),int(k[1]),m)][0].append(P[T[ix==q]].reshape(-1,3))
def up(P,T):
    P=np.asarray(P,float);T=np.asarray(T,int);n=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]])[:,1];T=T.copy();T[n<0]=T[n<0][:,::-1];return T
def strip(m,A,B,flat=True,face=None):
    A=np.asarray(A,float);B=np.asarray(B,float);n=len(A);P=np.concatenate([A,B]);T=[]
    for i in range(n-1):T+=[[i,i+1,n+i],[i+1,n+i+1,n+i]]
    T=np.array(T)
    if flat:T=up(P,T)
    elif face is not None:
        nn=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]);f=np.asarray(face);f=np.concatenate([f,f]) if f.ndim==2 else np.tile(f,(2*n,1));d=(nn*f[T[:,0]]).sum(1);T[d<0]=T[d<0][:,::-1]
    tris(m,P,T)
def ear(P):
    """تثليث مضلع بسيط (x,z)"""
    P=np.asarray(P,float);n=len(P);a=.5*np.sum(P[:,0]*np.roll(P[:,1],-1)-np.roll(P[:,0],-1)*P[:,1]);I=list(range(n)) if a>0 else list(range(n))[::-1];T=[];g=0
    X=lambda o,a,b:(a[0]-o[0])*(b[1]-o[1])-(a[1]-o[1])*(b[0]-o[0])
    while len(I)>3 and g<20000:
        ok=False;m=len(I);best=None
        for k in range(m):
            i,j,l=I[k-1],I[k],I[(k+1)%m];a,b,c=P[i],P[j],P[l];s=X(a,b,c)
            if s<=1e-6:
                if abs(s)<=1e-6:I.pop(k);ok=True;break
                continue
            Q=P[[q for q in I if q not in(i,j,l)]];d1=(b[0]-a[0])*(Q[:,1]-a[1])-(b[1]-a[1])*(Q[:,0]-a[0]);d2=(c[0]-b[0])*(Q[:,1]-b[1])-(c[1]-b[1])*(Q[:,0]-b[0]);d3=(a[0]-c[0])*(Q[:,1]-c[1])-(a[1]-c[1])*(Q[:,0]-c[0])
            if ((d1>=1e-7)&(d2>=1e-7)&(d3>=1e-7)).any():continue
            L=np.linalg.norm(c-a)
            if best is None or L<best[0]:best=(L,k,(i,j,l))
        if ok:continue
        if best is None:
            m=len(I);k=min(range(m),key=lambda k:abs(X(P[I[k-1]],P[I[k]],P[I[(k+1)%m]])));best=(0,k,(I[k-1],I[k],I[(k+1)%m]))
        T.append(best[2]);I.pop(best[1]);g+=1
    if len(I)==3:T.append(tuple(I))
    return np.array(T)
def tang(P):
    d=np.gradient(P,axis=0);return d/np.maximum(np.linalg.norm(d,axis=1,keepdims=True),1e-9)
arms=collections.defaultdict(list)
for ei,e in enumerate(E):
    t=tang(e['P']);arms[e['a']].append(dict(e=ei,s=0,d=t[0]));arms[e['b']].append(dict(e=ei,s=1,d=-t[-1]))
perp=lambda d:np.array([-d[1],d[0]])  # يمين من يباوع باتجاه d (z لجوّه)
for k,L in arms.items():
    L.sort(key=lambda a:np.arctan2(a['d'][1],a['d'][0]));c=N[k]['p'];n=len(L)
    for a in L:a['hw']=E[a['e']]['hw'];a['w']=E[a['e']]['walk'];a['trim']=6.
    for i in range(n):
        a=L[i];b=L[(i+1)%n];ang=(np.arctan2(b['d'][1],b['d'][0])-np.arctan2(a['d'][1],a['d'][0]))%(2*np.pi)
        if n==1:ang=2*np.pi
        a['ang']=ang;pa=c+perp(a['d'])*a['hw'];pb=c-perp(b['d'])*b['hw'];M=np.array([a['d'],-b['d']]).T
        if n==1 or abs(ang-np.pi)<.12 or ang>np.pi:
            a['corner']=None
            continue
        t=np.linalg.solve(M,pb-pa);x=pa+a['d']*t[0];r=min(R0,60);T=r/np.tan(ang/2);T=min(T,14);r=T*np.tan(ang/2);a['corner']=(x,T,r,ang);a['trim']=max(a['trim'],t[0]+T);b['trim']=max(b['trim'],t[1]+T)
def cutline(e,ta,tb):
    P=e['P'];s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))];L=s[-1];q=np.r_[ta,s[(s>ta+1.5)&(s<L-tb-1.5)],L-tb];f=lambda v:np.interp(q,s,v);Q=np.stack([f(P[:,0]),f(P[:,1])],1);ys=e['ys'];y=np.zeros(len(q)) if ys is None else np.interp(q,s,ys);d=tang(P);D=np.stack([f(d[:,0]),f(d[:,1])],1);D/=np.linalg.norm(D,axis=1,keepdims=True);return Q,y,D,q
v3=lambda P,y:np.stack([P[:,0],np.broadcast_to(y,len(P)),P[:,1]],1)
def paint(P,y,D,off,w,m='paint_w',dash=None,q=None):
    """خط على طول الشارع"""
    n_=np.stack([-D[:,1],D[:,0]],1);s=q-q[0];L=s[-1];seg=[(0,L)] if dash is None else [(a,a+dash[0]) for a in np.arange(dash[1]*.5,L-dash[0],dash[0]+dash[1])]
    C=P+n_*off
    for a,b in seg:
        g=np.r_[a,s[(s>a+.3)&(s<b-.3)],b];f=lambda v:np.interp(g,s,v);A=np.stack([f(C[:,0]-n_[:,0]*w/2),f(y)+.014,f(C[:,1]-n_[:,1]*w/2)],1);B=np.stack([f(C[:,0]+n_[:,0]*w/2),f(y)+.014,f(C[:,1]+n_[:,1]*w/2)],1);strip(m,A,B)
SIDE={}  # (edge,side) -> خط حافة الرصيف الخارجية
RAIL=[]
for ei,e in enumerate(E):
    ta=[a for a in arms[e['a']] if a['e']==ei and a['s']==0][0]['trim'];tb=[a for a in arms[e['b']] if a['e']==ei and a['s']==1][0]['trim'];P,y,D,q=cutline(e,ta,tb);e.update(Q=P,qy=y,D=D,s=q);n_=np.stack([-D[:,1],D[:,0]],1);hw=e['hw'];w=e['walk'];
    strip('road',v3(P-n_*hw,y),v3(P,y));strip('road',v3(P,y),v3(P+n_*hw,y))
    for sd in(-1,1):
        a=P+n_*hw*sd;i3=np.stack([-n_[:,0]*sd,np.zeros(len(P)),-n_[:,1]*sd],1)
        if w>0:
            b=P+n_*(hw+.22)*sd;c=P+n_*(hw+w)*sd;strip('curb',v3(a,y),v3(a,y+KERB),False,i3);strip('curb',v3(a,y+KERB),v3(b,y+KERB));strip('walk',v3(b,y+KERB),v3(c,y+KERB));SIDE[(ei,sd)]=(c,y+KERB)
        else:SIDE[(ei,sd)]=(a,y)
        if e['kind']=='bridge':
            c=P+n_*(hw+w)*sd;o3=-i3;strip('conc',v3(c,y+KERB),v3(c,y-1.3),False,o3);RAIL.append((v3(P+n_*(hw+w-.12)*sd,y+KERB),'b'))
    if e['kind']=='bridge':
        c0=P-n_*(hw+w);c1=P+n_*(hw+w);T=v3(c0,y-1.3);T2=v3(c1,y-1.3);n=len(T);tt=[]
        for i in range(n-1):tt+=[[i,i+1,n+i],[i+1,n+i+1,n+i]]
        PP=np.concatenate([T,T2]);tt=up(PP,np.array(tt))[:,::-1];tris('conc',PP,tt)
    if e['kind']=='st' or e['kind']=='bridge':
        cr=4.4 if e['kind']=='st' else 0;m=(q>q[0]+cr)&(q<q[-1]-cr);g=np.r_[q[0]+cr,q[m],q[-1]-cr];f=lambda v:np.interp(g,q,v);P2=np.stack([f(P[:,0]),f(P[:,1])],1);D2=np.stack([f(D[:,0]),f(D[:,1])],1);y2_=f(y)
        if hw>7:
            paint(P2,y2_,D2,-.14,.12,'paint_y',None,g);paint(P2,y2_,D2,.14,.12,'paint_y',None,g)
            for o in(-1,1):paint(P2,y2_,D2,o*3.9,.13,'paint_w',(3.,5.),g)
        else:paint(P2,y2_,D2,0,.12,'paint_y',(3.,4.5),g)
        if cr:
            for end in(0,-1):
                p=P[end];d=D[end]*(1 if end==0 else -1);nn=perp(d);k=int(hw*2/1.1)
                for i in range(k):
                    o=-hw+.55+i*(2*hw-1.1)/(k-1);A_=p+d*.6+nn*(o-.27);strip('paint_w',np.array([[A_[0],.014,A_[1]],[A_[0]+d[0]*2.8,.014,A_[1]+d[1]*2.8]]),np.array([[A_[0]+nn[0]*.54,.014,A_[1]+nn[1]*.54],[A_[0]+nn[0]*.54+d[0]*2.8,.014,A_[1]+nn[1]*.54+d[1]*2.8]]))
                sg=1 if end==0 else 1;A_=p+d*4.1;strip('paint_w',np.array([[A_[0],.014,A_[1]],[A_[0]-nn[0]*hw*.96*1,.014,A_[1]-nn[1]*hw*.96]]),np.array([[A_[0]+d[0]*.35,.014,A_[1]+d[1]*.35],[A_[0]-nn[0]*hw*.96+d[0]*.35,.014,A_[1]-nn[1]*hw*.96+d[1]*.35]]))
    if e['kind']=='hill':
        paint(P,y,D,-.12,.1,'paint_y',None,q);paint(P,y,D,.12,.1,'paint_y',None,q);paint(P,y,D,hw-.35,.12,'paint_w',None,q);paint(P,y,D,-hw+.35,.12,'paint_w',None,q)
CORN={}
for k,L in arms.items():
    n=len(L);yb=N[k]['y'];c=N[k]['p'];ring=[]
    def endp(a):
        e=E[a['e']];i=0 if a['s']==0 else -1;return e['Q'][i],a['d'],e['qy'][i]
    for i in range(n):
        a=L[i];b=L[(i+1)%n];pa,da,ya=endp(a);pb,db,y_b=endp(b);A0=pa+perp(da)*a['hw'];B0=pb-perp(db)*b['hw'];wa,wb=a['w'],b['w']
        if a['corner']:
            x,T,r,ang=a['corner'];sa=x+a['d']*T;sb=x+b['d']*T;cen=sa+perp(a['d'])*r;m=9;a0=np.arctan2(*(sa-cen)[::-1]);a1=np.arctan2(*(sb-cen)[::-1]);dd=(a1-a0+np.pi)%(2*np.pi)-np.pi;th=a0+dd*np.linspace(0,1,m);inn=np.stack([cen[0]+r*np.cos(th),cen[1]+r*np.sin(th)],1);nn=np.stack([-np.cos(th),-np.sin(th)],1)*1.
            I=np.vstack([A0,inn,B0]);NN=np.vstack([perp(a['d']),-nn*-1 if 0 else nn*1,-perp(b['d'])])
            W=np.r_[wa,np.linspace(wa,wb,m),wb]
        else:
            m=5 if n>1 else 13
            if n==1:
                th=np.arctan2(da[1],da[0])+np.pi/2+np.pi*np.linspace(0,1,m);rr=a['hw'];I=np.stack([c[0]+rr*np.cos(th),c[1]+rr*np.sin(th)],1);I=np.vstack([A0,I,B0]);NN=np.vstack([perp(da),np.stack([np.cos(th),np.sin(th)],1),-perp(db)])
            else:
                t=np.linspace(0,1,m)[:,None];M=c+(perp(da)*a['hw']-perp(db)*b['hw'])/2;I=(1-t)**2*A0+2*t*(1-t)*M+t*t*B0;NN=(1-t)*perp(da)-t*perp(db);NN/=np.linalg.norm(NN,axis=1,keepdims=True)
            W=np.linspace(wa,wb,len(I))
        yy=np.full(len(I),yb);yy[0]=ya;yy[-1]=y_b;out=I+NN*W[:,None]
        if max(wa,wb)>0:
            I3=np.stack([-NN[:,0],np.zeros(len(I)),-NN[:,1]],1);h=np.where(W>.3,KERB,0.);strip('curb',v3(I,yy),v3(I,yy+h),False,I3);J=I+NN*np.minimum(.22,W)[:,None];strip('curb',v3(I,yy+h),v3(J,yy+h));strip('walk',v3(J,yy+h),v3(out,yy+h));CORN[(k,i)]=(out,yy+h)
        else:CORN[(k,i)]=(out,yy)
        ring+=list(zip(I[:,0],yy,I[:,1]))
    ring=np.array(ring);C=np.vstack([[c[0],yb,c[1]],ring]);m=len(ring);T=np.array([[0,i+1,(i+1)%m+1] for i in range(m)]);tris('road',C,up(C,T))
# ---- الوجوه: نمشي حوالين كل بلوك
def faces():
    used=set();F=[]
    for k,L in arms.items():
        for i in range(len(L)):
            if (k,i) in used:continue
            poly=[];hts=[];sides=[];kk,ii=k,i;ks=[]
            while (kk,ii) not in used:
                used.add((kk,ii));o,y=CORN[(kk,ii)];b=arms[kk][(ii+1)%len(arms[kk])];poly.append(o);hts.append(y);ks.append(kk)
                # نمشي على الذراع b مبتعدين، والبلوك على يساره (جهة -perp)
                e=E[b['e']];sd=(-1 if b['s']==0 else 1);S,yy=SIDE[(b['e'],sd)]
                if b['s']==1:S=S[::-1];yy=yy[::-1]
                sides.append((len(np.concatenate(poly)),S,yy,b['e']));poly.append(S);hts.append(yy);nk=e['b'] if b['s']==0 else e['a'];q=[j for j,a in enumerate(arms[nk]) if a['e']==b['e'] and a['s']!=b['s']][0];kk,ii=nk,q
            P=np.concatenate(poly);Y=np.concatenate(hts);a=.5*np.sum(P[:,0]*np.roll(P[:,1],-1)-np.roll(P[:,0],-1)*P[:,1]);F.append(dict(P=P,Y=Y,a=-a,sides=sides,n=ks))
    return F
F=faces()
