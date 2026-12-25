from city import *
KZ=json.load(open('/home/claude/c5/sizes.json'));KB=0.15
INS=[];SPOT=[];PEDS=[];PARK=[];LAMPS=[];TREES=[];ROOMS=[];FOOT=collections.defaultdict(list);PLACE=[]
hull=lambda c,w,d,yw:np.array([c+np.array([np.cos(yw)*a*w/2+np.sin(yw)*b*d/2,-np.sin(yw)*a*w/2+np.cos(yw)*b*d/2]) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))])
def sat(A,B):
    for P,Q in((A,B),(B,A)):
        for i in range(len(P)):
            e=P[(i+1)%len(P)]-P[i];n=np.array([-e[1],e[0]]);a=P@n;b=Q@n
            if a.max()<=b.min()+1e-6 or b.max()<=a.min()+1e-6:return False
    return True
def inside(P,q,m=0.):return cv2.pointPolygonTest(P.astype(np.float32).reshape(-1,1,2),(float(q[0]),float(q[1])),True)>=m
CITY=[f for f in F if f['a']>0 and len(f['n'])>=4 and f['a']<45000 and not any(str(k)=='top' for k in f['n'])];TERR=[f for f in F if not any(f is g for g in CITY)]
print('city',len(CITY),'terr',[(round(f['a']),len(f['n'])) for f in TERR])
for f in CITY:c=unwarp(f['P'].mean(0));f['i']=int(np.searchsorted(XS,c[0])-1);f['j']=int(np.searchsorted(ZS,c[1])-1);f['c']=c
RES=['modern','hill','mac','tropic','vil_a','vil_b','vil_c']
def zone(i,j):
    if i<=2:return 'res'
    if i==6:return 'river'
    if i in(3,4,5):return 'down' if 1<=j<=4 else 'flat'
    return 'east' if j<4 else 'flat'
CELL={(4,2):'park',(3,3):'mosque'}
W=collections.defaultdict(list)
def want(c,*l):W[c]+=list(l)
want((3,1),'off_a','s_clinic','s_pharm');want((4,1),'tower','off_b','s_clothes');want((5,1),'corp','s_cafe','s_book');want((5,2),'office','s_clothes','s_food');want((3,2),'off_c','s_phone','s_market','s_jobs');want((5,3),'hotel','s_sweet','s_cafe');want((3,4),'s_food','off_a','s_clothes','s_gym','s_market');want((4,4),'off_b','s_clinic','s_pharm','s_book');want((5,4),'hotel2','off_c','s_phone','s_sweet')
want((2,3),'s_market','s_pharm');want((1,5),'s_cafe','s_market');want((0,1),'s_market','s_pharm');want((2,0),'s_food','s_jobs')
want((7,1),'s_cars','s_fix','s_jobs');want((7,2),'gas','s_tune','s_wash');want((8,2),'s_cars','s_fix','s_food');want((8,1),'gas','s_market','s_pharm');want((9,2),'s_tune','s_gym','s_wash');want((8,3),'s_clinic','s_market','s_clothes');want((9,3),'gas','s_fix');want((7,4),'s_food','s_cafe','s_jobs');want((3,5),'s_cafe','s_food','s_sweet');want((5,5),'hotel','s_cafe','s_food');want((8,5),'s_cafe','s_market','hotel')
want((4,5),'s_phone','s_clothes','s_market');want((2,5),'gas','s_wash')
SHOP={'s_market':'market','s_pharm':'pharm','s_clinic':'clinic','s_clothes':'clothes','s_food':'food','s_cafe':'food','s_sweet':'food','hotel':'hotel','s_cars':'cars','s_fix':'fix','s_tune':'tune','s_wash':'wash','gas':'gas','s_jobs':'jobs','s_book':'','s_phone':'','s_gym':''}
CAR_IN={'s_cars':0,'s_fix':1,'s_tune':1,'s_wash':1,'gas':1}
def quadm(m,P,y,s=None):
    P=np.asarray(P,float);T=ear(P);Q=np.stack([P[:,0],np.full(len(P),y),P[:,1]],1);tris(m,Q,up(Q,T))
def bbox(m,c,yw,x0,x1,y0,y1,z0,z1):
    """صندوق بإحداثيات محلية"""
    X=np.array([np.cos(yw),-np.sin(yw)]);Z=np.array([np.sin(yw),np.cos(yw)]);f=lambda x,z:c+X*x+Z*z;C=[f(x0,z0),f(x1,z0),f(x1,z1),f(x0,z1)];b=np.array([[p[0],y0,p[1]] for p in C]+[[p[0],y1,p[1]] for p in C]);T=[[4,6,5],[4,7,6]]
    for i in range(4):j=(i+1)%4;T+=[[i,i+4,j],[j,i+4,j+4]]
    T=np.array(T);cc=b.mean(0);n=np.cross(b[T[:,1]]-b[T[:,0]],b[T[:,2]]-b[T[:,0]]);d=((b[T].mean(1)-cc)*n).sum(1);T[d<0]=T[d<0][:,::-1];tris(m,b,T)
def put(k,c,yw,y=KB,s=1.):INS.append([k,round(float(c[0]),2),round(float(y),3),round(float(c[1]),2),round(float(yw),3),s])
def try_place(f,kit,S,s0,setb,gap,pad=(0.,0.)):
    """يجرب يحط بناية على ضلع من بعد s0. يرجع نهاية المكان أو None"""
    z=KZ[kit];w=z['z'][0]+pad[0];d=z['z'][2]+pad[1];sg=np.r_[0,np.cumsum(np.linalg.norm(np.diff(S,axis=0),axis=1))]
    if s0+w>sg[-1]-.5:return None
    m=s0+w/2;p=np.array([np.interp(m,sg,S[:,0]),np.interp(m,sg,S[:,1])]);a=np.array([np.interp(m-3,sg,S[:,0]),np.interp(m-3,sg,S[:,1])]);b=np.array([np.interp(m+3,sg,S[:,0]),np.interp(m+3,sg,S[:,1])]);t=(b-a)/np.linalg.norm(b-a);n=np.array([-t[1],t[0]])
    if not inside(f['P'],p+n*3):n=-n
    c=p+n*(setb+d/2);yw=float(np.arctan2(-n[0],-n[1]));H=hull(c,w+gap,d,yw)
    for q in hull(c,w,d,yw):
        if not inside(f['P'],q,-.05):return False
    for B in f['foot']:
        if sat(H,B):return False
    return c,yw,H,n,p,s0+w+gap,t
def orient(c,yw,x,z):return c+np.array([np.cos(yw)*x+np.sin(yw)*z,-np.sin(yw)*x+np.cos(yw)*z])
def shop_at(kit,c,yw,n,front):
    k=SHOP.get(kit,'')
    if not k:return
    z=KZ[kit]['z'];r=1.4;q=orient(c,yw,0,front+2.2);e=dict(k=k,p=[float(q[0]),float(q[1])],r=r,b=kit,yaw=yw,c=[float(c[0]),float(c[1])])
    if kit in CAR_IN:
        g=orient(c,yw,(5. if kit!='gas' else 0.),front+(5.5 if kit!='gas' else -8.));e['p']=[float(g[0]),float(g[1])];e['r']=2.6
        if kit=='s_cars':e['r']=1.6;g=orient(c,yw,-3,front+3.);e['p']=[float(g[0]),float(g[1])]
    SPOT.append(e)
for f in CITY:
    f['foot']=[];i,j=f['i'],f['j'];z=CELL.get((i,j),zone(i,j));f['z']=z;L=W[(i,j)][:];sides=sorted(f['sides'],key=lambda s:-E[s[3]]['hw'])
    f['g']={'res':'lawn','down':'plaza','flat':'plaza','east':'plaza','park':'lawn','mosque':'plaza','river':'plaza'}[z]
    if z=='river':continue
    if z=='mosque':
        c=f['P'].mean(0);S=sides[0][1];t=S[-1]-S[0];yw=float(np.arctan2(t[0],t[1]))+np.pi/2;put('mosque',c,yw);f['foot'].append(hull(c,48,34,yw));PLACE.append(['mosque',*map(float,c)]);continue
    if z=='park':continue
    # المحلات المطلوبة على الشوارع العريضة أول شي
    big=[k for k in L if not k.startswith('s_') and k!='gas'];L=[k for k in L if k in('gas',)]+big+[k for k in L if k.startswith('s_')]
    cur={id(s[1]):4.+rng.uniform(0,3) for s in sides}
    def go(kit,setb,gap,pad=(0,0),only=None):
        for s in sides:
            S=s[1]
            if only is not None and only is not s:continue
            for _ in range(60):
                r=try_place(f,kit,S,cur[id(S)],setb,gap,pad)
                if r is None:break
                if r is False:cur[id(S)]+=2.5;continue
                cur[id(S)]=r[5];return r
        return None
    def drop(kit,setb,gap,pad=(0,0),only=None,name=None):
        r=go(kit,setb,gap,pad,only)
        if not r:return None
        c,yw,H,n,p,_,t=r;f['foot'].append(H);cz=KZ[kit]['c'];d=KZ[kit]['z'][2];cc=orient(c,yw,-cz[0],-cz[1]) ;put(kit,cc,yw);shop_at(kit,c,yw,n,d/2-(0 if kit!='hotel' else 0));return r
    for k in L:
        kit='hotel' if k=='hotel2' else k;car=kit in CAR_IN;r=drop(kit,9. if car and kit!='gas' else(7. if kit in('tower','corp','off_c') else(3. if kit=='gas' else 1.2)),3. if not car else 6.)
        if not r:print('no room',(i,j),k)
        elif car:
            c,yw,H,n,p,_,t=r;w=KZ[kit]['z'][0]/2+2;d=KZ[kit]['z'][2]/2;q=[orient(c,yw,a,b) for a,b in((-w,-d if kit=='gas' else d-.2),(w,-d if kit=='gas' else d-.2),(w,d+(9. if kit!='gas' else 3.)),(-w,d+(9. if kit!='gas' else 3.)))];quadm('road',q,KB+.02)
    if z=='res':
        for s in sides:
            n0=0
            while True:
                k=RES[rng.integers(len(RES))]
                if rng.random()<.22 and cur[id(s[1])]<np.linalg.norm(np.diff(s[1],axis=0),axis=1).sum()-14:cur[id(s[1])]+=rng.uniform(7,13);continue
                r=drop(k,5.5,2.2,(3.,0),s)
                if not r:
                    r=drop('vil_'+'abc'[rng.integers(3)],5.5,2.2,(2.,0),s)
                    if not r:break
                c,yw,H,n,p,_,t=r;w=KZ[k]['z'][0]+5.2;w=np.linalg.norm(H[1]-H[0]);d=np.linalg.norm(H[2]-H[1]);fz=d/2+5.3
                gx=-w/2+3.6;bbox('fence',c,yw,-w/2,gx-1.6,KB,KB+1.15,fz-.1,fz+.1);bbox('fence',c,yw,gx+1.6,w/2,KB,KB+1.15,fz-.1,fz+.1);bbox('fence',c,yw,-w/2-.1,-w/2+.1,KB,KB+1.15,-d/2,fz);bbox('fence',c,yw,gx-1.75,gx-1.4,KB,KB+1.6,fz-.18,fz+.18);bbox('fence',c,yw,gx+1.4,gx+1.75,KB,KB+1.6,fz-.18,fz+.18)
                quadm('paver',[orient(c,yw,a,b) for a,b in((gx-1.4,d/2-1.),(gx+1.4,d/2-1.),(gx+1.4,fz+.3),(gx-1.4,fz+.3))],KB+.015)
                for _ in range(2):TREES.append([['isl','oak','jaca','dpalm','cpalm','isl'][rng.integers(6)],*orient(c,yw,rng.uniform(gx+3,w/2-1.2),fz-1.8-rng.uniform(0,.8)),rng.uniform(.62,.8)])
    else:
        pool=dict(down=['off_a','flat_b','flat_a','off_b','office','s_phone','s_book','flat_c'],flat=['flat_a','flat_b','flat_c','off_a','flat_a'],east=['flat_c','office','off_a','flat_b','s_gym','flat_a'])[z];last=None
        for s in sides:
            for _ in range(8):
                k=pool[rng.integers(len(pool))]
                if k==last:k=pool[rng.integers(len(pool))]
                
                if rng.random()<.34 and cur[id(s[1])]<np.linalg.norm(np.diff(s[1],axis=0),axis=1).sum()-14:cur[id(s[1])]+=rng.uniform(9,16);continue
                r=drop(k,2.2,4.,(0,0),s);last=k
                if not r:
                    if cur[id(s[1])]>np.linalg.norm(np.diff(s[1],axis=0),axis=1).sum()-12:break
                    r=drop('s_book' if rng.random()<.5 else 's_phone',1.2,3.,(0,0),s)
                    if not r:break
print('buildings',len(INS),'shops',collections.Counter(s['k'] for s in SPOT))
# ---- المتنزه: ممرات ونافورة وملعب
f=[f for f in CITY if f['z']=='park'][0];uvp=lambda u,v:warp((u,v));c=uvp(-60,70)
def ring_(m,c,r0,r1,y,n=32):
    t=np.linspace(0,2*np.pi,n+1);a=np.stack([c[0]+r0*np.cos(t),np.full(n+1,y),c[1]+r0*np.sin(t)],1);b=np.stack([c[0]+r1*np.cos(t),np.full(n+1,y),c[1]+r1*np.sin(t)],1);strip(m,a,b)
ring_('paver',c,0.,17.,KB+.02,40);put('fount',c,0.,KB+.02,1.9);PLACE+=[['park',*map(float,c)]]
for a,b in(((-60,-22),(-60,53)),((-60,87),(-60,162)),((-104,70),(-77,70)),((-43,70),(-16,70)),((-104,-10),(-66,60)),((-16,150),(-54,80))):
    q=np.linspace(0,1,14)[:,None];P=warp(np.array(a)*(1-q)+np.array(b)*q);D=tang(P);n_=np.stack([-D[:,1],D[:,0]],1);strip('paver',v3(P-n_*1.7,KB+.018),v3(P+n_*1.7,KB+.018))
    for k in range(2,12,3):
        for s in(-1,1):q_=P[k]+n_[k]*s*2.5;put('wbench',q_,float(np.arctan2(-n_[k][0]*s,-n_[k][1]*s)));LAMPS.append([float(P[k+1][0]+n_[k+1][0]*s*2.4),float(P[k+1][1]+n_[k+1][1]*s*2.4),1]) if s>0 else None
p1=uvp(-88,20);put('play_a',p1,.3);ring_('sand_',p1,0,11.5,KB+.012);p2=uvp(-32,118);put('play_b',p2,.2,KB-.02);put('coffee',uvp(-42,78),1.);put('board',uvp(-60,-20),np.pi)
for k in range(8):t=k*np.pi/4+.39;put('ptable' if k%2 else 'pbench',c+13.5*np.array([np.cos(t),np.sin(t)]),-t)
for _ in range(400):
    q=uvp(rng.uniform(-112,-8),rng.uniform(-30,168))
    if not inside(f['P'],q,3) or np.linalg.norm(q-c)<19 or np.linalg.norm(q-p1)<14 or np.linalg.norm(q-p2)<9:continue
    u=unwarp(q)
    if abs(u[0]+60)<4 or abs(u[1]-70)<4 or min([9]+[np.hypot(t[1]-q[0],t[2]-q[1]) for t in TREES])<7:continue
    a_=u-np.array([-104,-10]);b_=u-np.array([-16,150]);d1=abs(38*a_[1]-70*a_[0])/79.6;d2=abs(-38*b_[1]+70*b_[0])/79.6
    if min(d1,d2)<4:continue
    TREES.append([['oak','jaca','isl','oak','dpalm'][rng.integers(5)],float(q[0]),float(q[1]),rng.uniform(.85,1.15)])
# ---- النهر: ضفاف مبلطة وجدار ودرابزين
def clipu(P,u0,keep):
    U=unwarp(P);o=[];n=len(P)
    for i in range(n):
        a,b=P[i],P[(i+1)%n];ua,ub=U[i][0]-u0,U[(i+1)%n][0]-u0
        if ua*keep>=0:o.append(a)
        if ua*ub<0:t=ua/(ua-ub);o.append(a+(b-a)*t)
    return np.array(o)
BL,BR=154.,236.
for f in CITY:
    if f['z']!='river':continue
    f['parts']=[clipu(f['P'],BL,-1),clipu(f['P'],BR,1)]
for u0,s in((BL,1),(BR,-1)):
    v=np.arange(-160,412,4.);P=warp(np.stack([np.full(len(v),u0),v],1));D=tang(P);n_=np.stack([-D[:,1],D[:,0]],1);n_*=np.sign((n_@np.array([s,0]))[:,None]);strip('conc',v3(P,KB),v3(P,-4.),False,np.stack([n_[:,0],0*v,n_[:,1]],1));strip('conc',v3(P,KB+.02),v3(P-n_*.6,KB+.02));
    # السياج يوگف عند الجسور حتى ما يقطع الشارع
    for v0,v1 in((-139.4,169.4),(190.6,389.4)):
        v=np.r_[np.arange(v0,v1-1.,4.),v1];P=warp(np.stack([np.full(len(v),u0),v],1));D=tang(P);n_=np.stack([-D[:,1],D[:,0]],1);n_*=np.sign((n_@np.array([s,0]))[:,None]);RAIL.append((v3(P-n_*.3,KB),'r'))
    for vb in(-150,180,400):
        a,b=(134,u0) if s>0 else (u0,257);quadm('conc',warp(np.array([[a,vb-13],[b,vb-13],[b,vb+13],[a,vb+13]])),-.10)
    for v_ in np.arange(-130,385,16.):
        if min(abs(v_-q) for q in(-150,180,400))<14:continue
        q=warp((u0-s*3.2,v_));TREES.append(['dpalm',float(q[0]),float(q[1]),rng.uniform(.9,1.1)]);
        q=warp((u0-s*1.8,v_+8));put('pbench',q,float(np.arctan2(s*1.,0)));
        if int(v_)%32<16:q=warp((u0-s*1.2,v_+4));LAMPS.append([float(q[0]),float(q[1]),1])
far_ok0=lambda q,r:min(np.hypot(s['p'][0]-q[0],s['p'][1]-q[1]) for s in SPOT)>r
# ---- أرضية البلوكات
for f in CITY:
    for P in f.get('parts',[f['P']]):
        k=np.r_[True,np.linalg.norm(np.diff(P,axis=0),axis=1)>.02];P=P[k];quadm(f['g'],P,KB)
for f in CITY:
    if f['z'] in('river','park','mosque'):continue
    c=f['P'].mean(0);k=.42;Q=c+(f['P']-c)*k;fr=lambda q,r:all(cv2.pointPolygonTest(B.astype(np.float32).reshape(-1,1,2),(float(q[0]),float(q[1])),True)<-r for B in f['foot'])
    if f['z']!='res' and all(not sat(Q[::max(1,len(Q)//16)],B) for B in []):
        kk=np.r_[True,np.linalg.norm(np.diff(Q,axis=0),axis=1)>.02];quadm('lawn',Q[kk],KB+.02)
    n=0
    for _ in range(90):
        q=c+(f['P'][rng.integers(len(f['P']))]-c)*np.sqrt(rng.random())*(.5 if f['z']!='res' else .8)
        if fr(q,2.6) and min([9]+[np.hypot(t[1]-q[0],t[2]-q[1]) for t in TREES[-40:]])>6 and far_ok0(q,7):
            TREES.append([['oak','isl','jaca','dpalm'][rng.integers(4)],float(q[0]),float(q[1]),rng.uniform(.75,1.05)]);n+=1
        if n>=(9 if f['z']!='res' else 7):break
# ---- المشاة: خط على نص الرصيف
for f in CITY:
    P=f['P'];k=np.r_[True,np.linalg.norm(np.diff(P,axis=0),axis=1)>.05];P=P[k];D=np.roll(P,-1,0)-np.roll(P,1,0);D/=np.linalg.norm(D,axis=1,keepdims=True);n_=np.stack([D[:,1],-D[:,0]],1);
    if f['z']=='river':continue
    Q=P+n_*1.25;s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.vstack([Q,Q[:1]]),axis=0),axis=1))];q=np.arange(0,s[-1],5.);R=np.vstack([Q,Q[:1]]);PEDS.append([[round(float(np.interp(v,s,R[:,0])),1),round(float(np.interp(v,s,R[:,1])),1)] for v in q])
# ---- أعمدة ضوا وشجر رصيف وأغراض
spots=np.array([s['p'] for s in SPOT]);far_ok=lambda q,r:np.min(np.linalg.norm(spots-q,axis=1))>r
for ei,e in enumerate(E):
    if e['kind']!='st':
        if e['kind']=='hill':continue
    P,D,q,hw=e['Q'],e['D'],e['s'],e['hw'];L=q[-1]-q[0];n_=np.stack([-D[:,1],D[:,0]],1);f_=lambda s,v:np.interp(s+q[0],q,v)
    at=lambda s,o:(np.array([f_(s,P[:,0]+n_[:,0]*o),f_(s,P[:,1]+n_[:,1]*o)]),float(f_(s,e['qy'])),np.array([f_(s,n_[:,0]),f_(s,n_[:,1])]))
    br=e['kind']=='bridge'
    for k,s in enumerate(np.arange(8,L-6,22. if hw>7 else 26.)):
        sd=1 if k%2 else -1;p,y,n=at(s,sd*(hw+.75));
        if far_ok(p,3.) :LAMPS.append([float(p[0]),float(p[1]),0 if hw>7 else 2,float(np.arctan2(-n[0]*sd,-n[1]*sd)),y])
    if br:continue
    for sd in(-1,1):
        kind=['oak','isl','oak','dpalm','oak','jaca','isl','oak'][(ei*3+(sd>0))%8] if hw<7 else 'dpalm'
        for s in np.arange(14 if sd>0 else 19,L-8,13. if hw>7 else 15.):
            p,y,n=at(s,sd*(hw+1.0))
            if far_ok(p,4.5) and rng.random()<.86:TREES.append([kind,float(p[0]),float(p[1]),rng.uniform(.85,1.05) if kind=='dpalm' else rng.uniform(.7,.9)])
        for s in np.arange(26,L-15,31.):
            p,y,n=at(s+rng.uniform(-4,4),sd*(hw+.95));yw=float(np.arctan2(-n[0]*sd,-n[1]*sd))
            if not far_ok(p,3.5) or min([9]+[np.hypot(t[1]-p[0],t[2]-p[1]) for t in TREES[-60:]])<1.6:continue
            r=rng.random();put('bin' if r<.3 else 'pbench' if r<.45 else 'ubox' if r<.55 else 'hydrant!' if r<.68 else 'pot' if r<.8 else 'info' if r<.84 and hw>7 else 'phone!' if r<.0 else 'planter',p,yw,y+KB)
    if hw>7 and L>70:
        s=L*.62;p,y,n=at(s,hw+2.0)
        if far_ok(p,6):put('busstop',p,float(np.arctan2(-n[0],-n[1]))+np.pi/2 if 0 else float(np.arctan2(n[1],-n[0])),y+KB)
    if hw<7 and rng.random()<.8:
        for sd in(-1,1):
            for s in np.arange(16,L-16,9.):
                if rng.random()<.16:p,y,n=at(s,sd*(hw-1.15));put(['covered','v_van','v_taxi','covered'][rng.integers(4)],p,float(np.arctan2(D[len(D)//2][0]*-sd,D[len(D)//2][1]*-sd)),y)
    p,y,n=at(3.,-(hw+.7));put('s_stop' if hw<7 else 's_nop',p,float(np.arctan2(-D[0][0],-D[0][1])) if 0 else float(np.arctan2(D[0][0],D[0][1])),y+KB)
# ---- السيارة القديمة الوصخة: للشوف بس
nw=0
for f in CITY:
    if (f['i'],f['j']) not in((7,1),(9,2),(1,1),(8,3),(2,4)):continue
    c=f['P'].mean(0)
    for _ in range(300):
        q=c+(f['P'][rng.integers(len(f['P']))]-c)*rng.uniform(.2,.85);yw=rng.uniform(0,6.28);H=hull(q,2.6,5.2,yw)
        if all(inside(f['P'],h,1.) for h in H) and not any(sat(H,B) for B in f['foot']) and far_ok0(q,8) and min(np.hypot(t[1]-q[0],t[2]-q[1]) for t in TREES)>3.2:put('wreck',q,yw,KB+.01);nw+=1;break
print('wreck',nw)
# ---- مواقف P
for f in CITY:
    if f['z'] in('river',) or (f['i']+f['j'])%2:continue
    s=max(f['sides'],key=lambda s:len(s[1]));S=s[1];m=len(S)//3;t=S[m+1]-S[m-1];t/=np.linalg.norm(t);n=np.array([-t[1],t[0]]);n=-n if inside(f['P'],S[m]+n*3) else n;e=E[s[3]];p=S[m]+n*1.7
    if far_ok(p,6):PARK.append(dict(p=[float(p[0]),float(p[1])],car=[float(p[0]+n[0]*3.2),float(p[1]+n[1]*3.2)],yaw=float(np.arctan2(t[0],t[1]))))
# شغل بالبناء والميناء
pier=warp((40,440));PLACE.append(['pier',*map(float,pier)])
print('ins',len(INS),'trees',len(TREES),'lamps',len(LAMPS),'peds',len(PEDS),'park',len(PARK))
