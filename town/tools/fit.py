"""يقسم الشخصيات: راس وشعر وملابس فوگانية وتحتانية وجلد، ويسوي الشفقات والنظارات والجنط -> data/fit.bin"""
import sys;sys.path.insert(0,'/home/claude/c5/fit');from av import *
OUT='/home/claude/repo/mazad/town/data/fit.bin';blob=bytearray();H={'k':{},'a':{}}
def put(I):o=len(blob);blob.extend(np.ascontiguousarray(I[:,::-1]).astype('<i4').tobytes());return [o,int(I.size)]
DIM={}
for k in KS:
    H['k'][k]={'l':[]}
    for lv in range(3):
        a,lab,C=split(k,lv);I=a['I'];V=a['V'];ny=a['at'][4][1];hj=a['at'][5];c=comps(V,I);Y=V[I][:,:,1];X=V[I][:,:,0];Z=V[I][:,:,2]
        if lv==0:
            m=lab==1;P=V[np.unique(I[m])];eyes=[]
            for q in np.unique(c[lab==3]):
                E=V[np.unique(I[c==q])];s=np.ptp(E,0)
                if s[1]<.05 and s[0]<.14 and abs(E[:,1].mean()-hj[1]-.10)<.05 and E[:,2].mean()>hj[2]+.04:eyes.append(E)
            E=np.concatenate(eyes) if eyes else P[(abs(P[:,1]-hj[1]-.1)<.02)&(P[:,2]>hj[2]+.07)]
            ey=float(np.median(E[:,1]));b=P[abs(P[:,1]-ey-.02)<.03];b2=b[abs(b[:,0])<.5]
            hw=float(np.percentile(abs(b2[:,0]),88));zf=float(b2[:,2].max());zb=float(b2[:,2].min());top=float(P[:,1].max());ez=float(np.percentile(E[:,2],95));al=V[np.unique(I[(lab==1)|(lab==3)])]
            DIM[k]=dict(eye=[ey,ez],hw=hw,zf=zf,zb=zb,top=top);H['k'][k]['d']=[round(v,4) for v in(ey,ez,hw,zf,zb,top)];print(k,H['k'][k]['d'])
        w=lab==1;cut=w&(Y.max(1)>ny-.055)&~((Y.mean(1)<ny+.035)&(np.hypot(X.mean(1),Z.mean(1)-a['at'][4][2])>np.where(Y.mean(1)<ny-.01,.070,.080)))
        hair=np.zeros(len(I),bool)
        for q in np.unique(c[lab==3]):
            m=c==q;P=V[I[m]].reshape(-1,3)
            if P[:,1].max()>hj[1]+.12 and np.ptp(P,0).max()>.03 and not (np.ptp(P,0)[1]<.04 and P[:,2].mean()>hj[2]+.04):hair|=m
        t=np.zeros(len(I),bool)
        for q in np.unique(c[lab==0]):
            m=c==q
            if Y[m].max()>1.12:t|=m
        sk=(lab==2)|(w&(Y.min(1)<ny+.03))
        g={'head':put(I[cut]),'full':put(I[w]),'face':put(I[(lab==3)&~hair]),'hair':put(I[hair]),'top':put(I[(lab==0)&t]),'bot':put(I[(lab==0)&~t]),'skin':put(I[sk]),'limb':put(I[lab==2]),'chest':put(I[w&(Y.min(1)<ny+.04)])}
        if k in('x9','x11'):
            u=np.zeros(len(I),bool)
            for q in np.unique(c[lab==3]):
                m=c==q;P=V[I[m]].reshape(-1,3);md=np.median(C[m],0)[:3]
                if k=='x9' and md[0]>120 and P[:,1].mean()<1.63 and P[:,1].max()<1.665:u|=m
                if k=='x11' and md.min()>50 and np.ptp(md)<12 and P[:,1].max()>1.64:u|=m
            g['acc']=put(I[u]);print(k,lv,'acc',u.sum())
        H['k'][k]['l'].append(g)
        if lv==0:
            fa=w&(Y.mean(1)>ny+.05)&(Y.mean(1)<ny+.12)&(Z.mean(1)>.02);tf=lin_(np.median(C[fa],0)[:3]);tb=tone(a,lab,C,2);tb=tf if tb is None else tb
            cl=lambda m:(lin_(np.median(C[m],0)[:3])@[.0722,.7152,.2126] if m.any() else .2)
            H['k'][k]['tone']=[[round(float(v),4) for v in tf[::-1]],[round(float(v),4) for v in tb[::-1]]];H['k'][k]['lum']=[round(float(cl((lab==0)&t)),4),round(float(cl((lab==0)&~t&(Y.mean(1)>.25))),4)]
# ---- الماسك مفصّل على كل وجه: كل نقطة تنطلع برّه الجلد
def rayr(P,T,o,d):
    A,B,C=P[T[:,0]],P[T[:,1]],P[T[:,2]];e1=B-A;e2=C-A;h=np.cross(d,e2);a=(e1*h).sum(1);ok=abs(a)>1e-12;f=np.where(ok,1/np.where(ok,a,1),0);s_=o-A;u=f*(s_*h).sum(1);q=np.cross(s_,e1);v=f*(q@d);t=f*(e2*q).sum(1);m=ok&(u>=-.01)&(v>=-.01)&(u+v<=1.02)&(t>0);return t[m].max() if m.any() else 0.
for lv in(0,1):
    a9,l9,_=split('x9',lv);q=H['k']['x9']['l'][lv]['acc'];ix=np.frombuffer(bytes(blob),'<i4',q[1],q[0]);_,fi=np.unique(ix,return_index=True);U=ix[np.sort(fi)];P9=a9['V'][U];mp={v:i for i,v in enumerate(U)};TT=np.array([mp[v] for v in ix]).reshape(-1,3);w=np.unique(np.round(P9*4e3).astype(int),axis=0,return_inverse=True)[1].reshape(-1);d9=DIM['x9'];E=np.concatenate([w[TT[:,[0,1]]],w[TT[:,[1,2]]],w[TT[:,[2,0]]]]);E=np.concatenate([E,E[:,::-1]]);nw=w.max()+1
    for k in KS:
        a,lab,C=split(k,lv);d=DIM[k];g=H['k'][k]['l'][lv];rd=lambda n:np.frombuffer(bytes(blob),'<i4',g[n][1],g[n][0]).reshape(-1,3)
        T_=np.concatenate([rd('head')]+([rd('face')] if k!='x9' else []));P=P9.copy();P[:,1]+=d['eye'][0]-d9['eye'][0];P[:,2]+=d['eye'][1]-d9['eye'][1];P[:,0]*=max(1,d['hw']/d9['hw'])
        zc=(d['zf']+d['zb'])/2;Q=np.zeros((nw,3));Q[w]=P;up=np.zeros(nw);r0=np.zeros(nw);D=np.zeros((nw,3))
        for i in range(nw):
            v=Q[i]-[0,Q[i,1],zc];r=np.linalg.norm(v);D[i]=v/max(r,1e-6);r0[i]=r;hit=rayr(a['V'],T_,np.array([0,Q[i,1],zc]),D[i]);up[i]=max(0,(hit if hit<r+.05 else 0)+.0065-r)
        z=up.copy();cn=np.maximum(np.bincount(E[:,0],minlength=nw),1)
        for _ in range(4):z=np.maximum(up,.5*z+.5*np.bincount(E[:,0],z[E[:,1]],minlength=nw)/cn)
        Q+=D*z[:,None];F=Q[w];o=len(blob);blob.extend(F.astype('<f4').tobytes());g['mask']=[o,len(F)]
        if lv==0:print(k,'mask lift',up.max().round(3),z.mean().round(3))
# ---- قطع مرسومة: نقاط، اتجاه، لون، خشونة، عظم
class M:
    def __init__(s):s.P=[];s.N=[];s.C=[];s.R=[];s.T=[];s.n=0
    def add(s,P,T,col,r=.6,N=None):
        P=np.asarray(P,float);T=np.asarray(T,int)
        if N is None:
            N=np.zeros_like(P);f=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]])
            for i in range(3):np.add.at(N,T[:,i],f)
            N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12)
        s.P.append(P);s.N.append(N);s.C.append(np.tile(np.array(col,float),(len(P),1)));s.R.append(np.full(len(P),r));s.T.append(T+s.n);s.n+=len(P)
    def grid(s,F,nu,nv,col,r=.6,flip=False):
        u=np.linspace(0,1,nu+1);v=np.linspace(0,1,nv+1);P=np.array([F(a,b) for b in v for a in u]);T=[]
        for j in range(nv):
            for i in range(nu):q=j*(nu+1)+i;T+=[[q,q+1,q+nu+1],[q+1,q+nu+2,q+nu+1]]
        T=np.array(T);T=T[:,::-1] if flip else T;s.add(P,T,col,r)
    def tube(s,L,rad,col,r=.4,k=8,closed=False):
        L=np.asarray(L,float);n=len(L);D=(np.roll(L,-1,0)-np.roll(L,1,0)) if closed else np.gradient(L,axis=0);D/=np.linalg.norm(D,axis=1,keepdims=True);P=[];rad=np.broadcast_to(rad,(2,)) if np.ndim(rad) else np.array([rad,rad])
        for p,d in zip(L,D):
            a=np.cross(d,[0,1,0]) if abs(d[1])<.9 else np.cross(d,[1,0,0]);a/=np.linalg.norm(a);b=np.cross(d,a)
            for i in range(k):t=2*np.pi*i/k;P.append(p+a*np.cos(t)*rad[0]+b*np.sin(t)*rad[1])
        T=[];m=n if closed else n-1
        for j in range(m):
            for i in range(k):q=j*k+i;w=j*k+(i+1)%k;e=((j+1)%n)*k+i;z=((j+1)%n)*k+(i+1)%k;T+=[[q,w,e],[w,z,e]]
        s.add(P,T,col,r)
    def out(s):return np.concatenate(s.P),np.concatenate(s.N),np.concatenate(s.C),np.concatenate(s.R),np.concatenate(s.T)
def emit(nm,m,mode,extra=None):
    P,N,C,R,T=m.out();o=len(blob);blob.extend(P.astype('<f4').tobytes()+N.astype('<f4').tobytes()+np.concatenate([np.clip(C,0,1),R[:,None]],1).astype('<f4').tobytes()+np.ascontiguousarray(T[:,::-1]).astype('<i4').tobytes());H['a'][nm]=dict(o=o,nv=len(P),ni=int(T.size),m=mode,**(extra or {}));return m
def neck(k):
    a,lab,C=split(k);ny=a['at'][4];P=a['V'][np.unique(a['I'][lab==1])]-ny;b=P[(P[:,1]>.03)&(P[:,1]<.06)];cz=(np.percentile(b[:,2],95)+np.percentile(b[:,2],5))/2;rx=np.percentile(abs(b[:,0]),95);rz=(np.percentile(b[:,2],95)-np.percentile(b[:,2],5))/2;print(k,'neck',rx.round(3),rz.round(3),cz.round(3));rx=min(rx,.058);rz=min(rz,.056);cz=min(cz,.012);m=M();col=np.clip(np.array(H['k'][k]['tone'][0])*.92,0,1)**(1/2.2)
    f=lambda t:1-.12*max(0,-t)/.05
    m.grid(lambda u,v:(lambda t:np.array([np.sin(u*2*np.pi)*(rx-.006)*f(t),t,cz-.014*(1-v)+np.cos(u*2*np.pi)*(rz-.006)*f(t)]))(-.045+.095*v),20,6,col,.8);return m
hexc=lambda h:np.array([int(h[i:i+2],16)/255 for i in(0,2,4)])
for k in KS:emit('neck_'+k,neck(k),'neck')
S3=lambda a,b:np.array([np.cos(b)*np.sin(a),np.sin(b),np.cos(b)*np.cos(a)])
# الشفقة: بوحدات الراس (كرة نصف قطرها 1 حوالين مركز الجمجمة)
def cap(col,brim,btn=True):
    m=M();c=hexc(col);b0=.06
    m.grid(lambda u,v:S3(u*2*np.pi,b0+(np.pi/2-b0)*v)*[1.,1.0,1.],36,12,c,.85)
    for i in range(6):
        a=i*np.pi/3;m.tube([S3(a,b0+(np.pi/2-b0-.03)*t)*1.004 for t in np.linspace(0,1,12)],.012,c*.75,.9,5)
    m.tube([S3(t,b0)*1.005 for t in np.linspace(0,2*np.pi,40,endpoint=False)],(.02,.045),c*.8,.9,6,True)
    # الحافة لگدام
    f=lambda u,v:(lambda a:np.array([np.sin(a)*(.93+.10*v),b0-.02-.30*v*v*(.35+.65*abs(np.sin(a)))-.05*v,np.cos(a)*.96+v*(.86*np.cos(a*1.05)**.6 if abs(a)<1.45 else 0)]))((u-.5)*2.3)
    m.grid(f,24,8,hexc(brim),.8);g=lambda u,v:f(u,v)-np.array([0,.035,0]);m.grid(g,24,8,hexc(brim)*.6,.9,True)
    if btn:m.grid(lambda u,v:np.array([0,1.,0])+S3(u*2*np.pi,(v-.2)*np.pi/2)*.06,10,4,c*.7,.8)
    return m
def beanie(col,band):
    m=M();c=hexc(col)
    for i in range(1):m.grid(lambda u,v:S3(u*2*np.pi,-.05+(np.pi/2+.05)*v)*[1.03,1.10,1.03]*(1+.012*np.sin(u*2*np.pi*36)),144,14,c,.95)
    m.grid(lambda u,v:S3(u*2*np.pi,0)*[1.09,0,1.09]*(1+.012*np.sin(u*2*np.pi*36))*(1+.03*np.sin(v*np.pi))+[0,-.12+.36*v,0],144,6,hexc(band),.95);return m
def helmet(col,st):
    m=M();c=hexc(col)
    def F(u,v):
        a=u*2*np.pi;b=-1.05+(np.pi/2+1.05)*v;p=S3(a,b)*[1.20,1.22,1.26];return p
    # قشرة ويه فتحة الوجه
    u=np.linspace(0,1,73);v=np.linspace(0,1,37);P=np.array([F(a,b) for b in v for a in u]);T=[]
    for j in range(36):
        for i in range(72):
            q=j*73+i;p=(P[q]+P[q+1]+P[q+73]+P[q+74])/4
            if p[2]>.25 and abs(p[0])<1.02 and -.42<p[1]<.36:continue
            T+=[[q,q+1,q+73],[q+1,q+74,q+73]]
    m.add(P,np.array(T),c,.18)
    for s_ in(-.18,.18):m.tube([S3(a,b)*[1.205,1.225,1.265]+[s_,0,0] for a,b in [(0,t) for t in np.linspace(.42,np.pi/2,14)]+[(np.pi,t) for t in np.linspace(np.pi/2,-.3,18)]],(.075,.012),hexc(st),.25,6)
    m.grid(lambda a,b:S3((a-.5)*2.3,-.40+.76*b)*[1.225,1.18,1.285],28,8,np.array([.015,.02,.03]),.04)
    m.grid(lambda a,b:S3((a-.5)*2*np.pi,-1.06+.14*b)*[1.21,1.23,1.27],40,2,np.array([.03,.03,.035]),.7);return m
# النظارة: بالمتر حوالين نص العينين
def glasses(kind,fr,ln,rl=.12):
    m=M();c=hexc(fr);g=hexc(ln);hw=.0245 if kind!='av' else .027;hh={'sq':.0165,'rd':.0215,'av':.0225,'sp':.0155}[kind];cx=.0335 if kind!='sp' else .031
    def ring(t):
        x,y=np.cos(t),np.sin(t);e={'sq':.38,'rd':1.,'av':.72,'sp':.55}[kind];X=np.sign(x)*abs(x)**e*hw;Y=np.sign(y)*abs(y)**e*hh
        if kind=='av':Y*=1.12 if y<0 else .8;X*=1-.14*(y<0)*abs(y)
        return X,Y
    for s in(-1,1):
        th=np.linspace(0,2*np.pi,36,endpoint=False);L=[]
        for t in th:X,Y=ring(t);L.append([s*cx+X,Y,-.55*(s*(s*cx+X))**2*3.2])
        L=np.array(L);m.tube(L,.0016 if kind in('rd','av') else .0027,c,.3,7,True);P=np.vstack([L.mean(0),L]);T=np.array([[0,i+1,(i+1)%36+1] for i in range(36)]);m.add(P,T if s else T,g,rl)
        ox=s*(cx+hw);z0=-.55*ox*ox*3.2;m.tube([[ox,.004,z0],[s*.071,.004,z0-.012],[s*.076,.003,-.055],[s*.077,-.001,-.095],[s*.074,-.018,-.116]],(.0018,.0032),c,.35,6)
    m.tube([[-(cx-hw)+.001,.004,-.001],[-.004,.007,.0025],[.004,.007,.0025],[(cx-hw)-.001,.004,-.001]],.0018,c,.3,7);return m
def bag(col,pk,big=1.):
    m=M();c=hexc(col);k=hexc(pk)
    def B(C,Z,col,r,n=5.,nu=36,nv=20):
        def F(u,v):
            a=u*2*np.pi;b=(v-.5)*np.pi;p=S3(a,b);q=np.sign(p)*abs(p)**(2/n);return np.array(C)+q*Z
        m.grid(F,nu,nv,col,r)
    B([0,0,-.085],np.array([.145,.215,.075])*big,c,.8);B([0,-.075,-.165*big],np.array([.115,.095,.035]),k,.8);B([0,.10,-.158*big],np.array([.10,.045,.02]),k,.8)
    m.tube([[-.03,.215*big,-.06],[-.028,.245*big,-.06],[.028,.245*big,-.06],[.03,.215*big,-.06]],.007,c*.5,.8,6)
    for y in(-.02,.055):m.tube([[-.10,y,-.166*big-.012*(y>0)],[.10,y,-.166*big-.012*(y>0)]],.0035,np.array([.75,.75,.78]),.25,5)
    return m
A=[('cap_black','141619','141619'),('cap_red','a51a20','141619'),('cap_white','e9eaec','24435f'),('cap_blue','1f4f8f','1f4f8f'),('cap_green','35563d','c8b48a')]
for n,a,b in A:emit(n,cap(a,b),'hat')
emit('bean_gray',beanie('5b6068','4b5058'),'hat');emit('bean_wine',beanie('5a1722','4a121c'),'hat')
emit('helm_black',helmet('0d0f12','c9ced2'),'helm');emit('helm_red',helmet('b0151b','f2f3f5'),'helm');emit('helm_white',helmet('f0f1f3','1f6fd1'),'helm')
emit('gl_black',glasses('sq','101215','0a0c10',.06),'glass');emit('gl_gold',glasses('av','c79a3a','3a2a12',.05),'glass');emit('gl_round',glasses('rd','8d9299','10131a',.05),'glass');emit('gl_blue',glasses('sp','16181c','123a6b',.05),'glass')
emit('bag_black',bag('1b1e23','282c33'),'bag');emit('bag_red',bag('9a1f22','c9ced2'),'bag');emit('bag_army',bag('4a5238','3a4130'),'bag');emit('bag_blue',bag('234a78','1a3658',1.08),'bag')
for k in KS:
    # حمالات الجنطة على قياس صدر كل جسم
    a=load(k);V=a['V'];b=a['at'][3]+np.array([0,.03,-.075]);Pm=V[abs(abs(V[:,0])-.10)<.02];top=float(Pm[Pm[:,1]<a['at'][4][1]+.05][:,1].max()-b[1])
    zf_=lambda y:float((Pm[abs(Pm[:,1]-b[1]-y)<.028][:,2].max() if (abs(Pm[:,1]-b[1]-y)<.028).any() else b[2]+.15)-b[2])
    m=M()
    for s in(-1,1):m.tube([[s*.075,top-.03,-.045],[s*.09,top+.004,.0],[s*.097,top+.014,.05],[s*.10,top+.004,.095],[s*.10,.12,max(zf_(.12),.13)+.010],[s*.10,.08,zf_(.09)+.012],[s*.102,.02,zf_(.02)+.010],[s*.108,-.04,zf_(-.04)+.008],[s*.122,-.10,zf_(-.10)-.004],[s*.15,-.14,.12],[s*.15,-.155,.03],[s*.12,-.16,-.04]],(.0045,.021),hexc('17191d'),.85,8)
    emit('strap_'+k,m,'bag')
j=json.dumps(H,separators=(',',':')).encode();z=zlib.compress(bytes(blob),9);open(OUT,'wb').write(struct.pack('<3I',len(j),len(z),len(blob))+j+z);print(len(z)//1024,'KB')
# معاينة
def acc(nm,k,A):
    q=H['a'][nm];P=np.frombuffer(bytes(blob),'<f4',q['nv']*3,q['o']).reshape(-1,3).astype(float);C=np.frombuffer(bytes(blob),'<f4',q['nv']*4,q['o']+q['nv']*24).reshape(-1,4);T_=np.frombuffer(bytes(blob),'<i4',q['ni'],q['o']+q['nv']*40).reshape(-1,3)[:,::-1];ey,ez,hw,zf,zb,top=H['k'][k]['d'];at=A['at']
    if q['m'] in('hat','helm'):h_=q['m']=='helm';c=np.array([0,ey+(-.022 if h_ else .040),(zf+zb)/2-.004+(.012 if h_ else 0)]);P=c+P*([hw*1.13,.128,(zf-zb)/2*1.10] if h_ else [hw*1.06+.008,top-c[1]+.012,(zf-zb)/2*1.03+.009])
    elif q['m']=='glass':P=np.array([0,ey+.002,ez+.016])+P*[max(1.,(hw+.004)/.077),1,1]
    else:P=at[3]+np.array([0,.03,-.075])+P
    o=[]
    for cc in np.unique(C[:,:3],axis=0):
        m=(C[T_[:,0],:3]==cc).all(1);o.append(dict(p=P,n=P,u=P[:,:2],t=T_[m].astype(np.int64),m=dict(col=[1,1,1,1],raw=cc**(1/2.2)*0+cc,two=True),im=None))
    return o
I_=[];L_=[]
for k,l in(('x12',['cap_black','gl_gold']),('x7',['cap_red','gl_black']),('x10',['bean_gray','gl_round']),('x12',['helm_red']),('x7',['bag_red','strap_x7','gl_blue']),('x3',['cap_white','gl_gold'])):
    s=split(k);A=s[0];ps=combo(s,s)
    ey=H['k'][k]['d'][0]
    if l[0][:3] in('cap','bea','hel'):
        hi=[i for i in range(len(ps))];I=ps[0]['t'];y=ps[0]['p'][I][:,:,1].mean(1);cpt=comps(ps[0]['p'],I);hr=s[1][(s[1]==1)|(s[1]==3)]==3;ps[0]['t']=I[~(hr&(y>ey+.035))] if l[0][:3]!='hel' else I[~hr|(y<ey-.05)]
    for n in l:ps+=acc(n,k,A)
    c=A['at'][5]+[0,.05 if 'bag' not in l[0] else -.25,0]
    for yaw in(20,75 if 'bag' not in l[0] else 160):
        y=np.radians(yaw);d=.62 if 'bag' not in l[0] else 1.3;I_.append(shot(ps,lambda q:q['im'],320,320,yaw,8,eye=c+[np.sin(y)*d,.08,np.cos(y)*d],at=c,fov=40));L_.append(k+' '+' '.join(l))
sheet(I_,4,'/tmp/f1.jpg',L_)
