# حركات المشي والركض والدرج والوگفة واللفة: القدم الي على الأرض تثبت مكانها (ما تزحلق) والحركات الناقصة نسويها هنا
exec(open('/home/claude/work/mixin.py').read())
A_={}
# نقيس على جسم اللعبة الحقيقي (m0) مو الهيكل القديم
import struct as _s
_f=open('/tmp/ch/ali.bin','rb').read(); _B=json.loads(_f[4:4+_s.unpack('<I',_f[:4])[0]])['b']; _J={b[0]:np.array(b[2:5]) for b in _B}
print('bones same order',[b[0] for b in _B[:len(nm)]]==nm)
at[:]=[_J[n] for n in nm]; OFF[:]=[at[i]-(at[PAR[i]] if PAR[i]>=0 else 0) for i in range(len(nm))]; LEG=at[ix['thigh_l']][1]-at[ix['foot_l']][1]
def ang(a): return Ro.from_euler('y',a)
def leg(q,d,s,T,foot=None,w=1.,pole=(0,0,1),own=1.):
    """قدم s: الكاحل يوصل لـ T، وفص الركبة لگدام. foot: دوران القدم بالعالم"""
    u,l,h=ix['thigh'+s],ix['calf'+s],ix['foot'+s]; q=q.copy(); q0=q.copy(); G,X=fk(q,d); S0=X[u]; a=np.linalg.norm(OFF[l]); b=np.linalg.norm(OFF[h])
    Rf=G[h] if foot is None else foot; v=np.asarray(T)-S0; r=min(np.linalg.norm(v),(a+b)*.998); v=v/np.linalg.norm(v); c=np.clip((a*a+r*r-b*b)/(2*a*r),-1,1)
    k0=X[l]-S0; p=own*(k0-v*(k0@v))+.02*np.asarray(pole,float); p-=v*(p@v); p/=np.linalg.norm(p); E=S0+v*a*c+p*a*np.sqrt(1-c*c); W=S0+v*r; dn=np.array([0,-1.,0])
    # نحافظ على لفة الفخذ: أقل دوران يوصل
    q[u]=(G[PAR[u]].inv()*(turn(G[u].apply(dn),(E-S0)/a)*G[u])).as_quat(); G,X=fk(q,d); q[l]=(G[PAR[l]].inv()*(turn(G[l].apply(dn),(W-X[l])/np.linalg.norm(W-X[l]))*G[l])).as_quat()
    G,X=fk(q,d); q[h]=(G[PAR[h]].inv()*Rf).as_quat()
    if w<1:
        for i in (u,l,h):
            z=q[i]*np.sign((q[i]*q0[i]).sum() or 1); m=q0[i]*(1-w)+z*w; q[i]=m/np.linalg.norm(m)
    return q
def mix(a,b,w):
    s=np.sign((a*b).sum(-1,keepdims=True)); s[s==0]=1; m=a*(1-w)+b*s*w; return m/np.linalg.norm(m,axis=-1,keepdims=True)
def src(fn,fps=30): 
    Q,P,l,hy=clip(fn,fps); return Q,P-np.array([P[0,0],hy,P[0,2]]),l
def foots(Q,D):
    F=[]
    for q,d in zip(Q,D):
        G,X=fk(q,d); F.append([[X[ix['foot'+s]],X[ix['ball'+s]]] for s in('_l','_r')])
    return np.array(F)
AN=at[ix['foot_l']][1]; BL=at[ix['ball_l']][1]
def floor(Q,D):
    """ننزل الجسم لحد ما أوطأ نقطة قدم تلمس الأرض (بمعدل الدورة)"""
    F=foots(Q,D); lo=np.minimum(F[:,:,0,1]-AN,F[:,:,1,1]-BL).min(1); D=D.copy(); D[:,1]-=np.percentile(lo,40); return D
def lock(Q,D,loop,v=0.,l=1.,hgt=.028,spd=.55):
    """D بحركة العالم (الجذر يمشي). نلگى فترات التماس ونثبت القدم بيها"""
    n=len(Q); F=foots(Q,D); dt=l/(n-1); Q=Q.copy(); rep=[]
    for si,s in enumerate(('_l','_r')):
        b=F[:,si,1]; a=F[:,si,0]
        if loop: vb=np.array([(b[(i+1)%(n-1)]+(np.array([0,0,v*l]) if i+1>=n-1 else 0)-b[i]) for i in range(n-1)]+[b[1]-b[0]])/dt
        else: vb=np.gradient(b,dt,axis=0)
        h=b[:,1]-BL; c=(h<hgt)&(np.linalg.norm(vb[:,[0,2]],axis=1)<spd)
        slide=np.linalg.norm(vb[c][:,[0,2]],axis=1).mean() if c.any() else 0
        # أجزاء متصلة
        N=n-1 if loop else n; seg=[]; idx=[i for i in range(N) if c[i]]
        if not idx: rep.append((s,'no contact')); continue
        if loop and all(c[:N]): continue
        st=[i for i in idx if not c[(i-1)%N if loop else i-1] or (not loop and i==0)]
        for i in st:
            j=i; L=[]
            while (loop or j<N) and c[j%N]: L.append(j); j+=1
            if len(L)>=3: seg.append(L)
        off=np.zeros((n,3)); wt=np.zeros(n)
        for L in seg:
            pt=np.array([b[j%N]+(np.array([0,0,v*l]) if j>=N else 0) for j in L]); m=np.median(pt,axis=0); m[1]=BL
            for e in range(-4,len(L)+4):
                j=L[0]+e; w=1. if 0<=e<len(L) else (1-(-e)/5 if e<0 else 1-(e-len(L)+1)/5)
                if not loop and not 0<=j<n: continue
                jj=j%N; cur=b[jj]+(np.array([0,0,v*l]) if j>=N else (-np.array([0,0,v*l]) if j<0 else 0)); near=m if 0<=e<len(L) else m
                ref=pt[min(max(e,0),len(L)-1)]; o=(m-ref)*w
                if w>wt[jj]: off[jj]=o; wt[jj]=w
        if loop: off[n-1]=off[0]
        for i in range(n):
            t=a[i]+off[i]; hb=b[i,1]+off[i,1]
            if hb<BL: t=t+np.array([0,BL-hb,0])
            if t[1]<AN*.97: t=np.array([t[0],AN*.97,t[2]])
            Q[i]=leg(Q[i],D[i],s,t)
        rep.append((s,'slide before %.1f cm/s'%(slide*100),'contacts',[(L[0],L[-1]) for L in seg]))
    F2=foots(Q,D); print('   ',rep); return Q
def stats(k,Q,D,l,loop):
    F=foots(Q,D); n=len(Q); dt=l/(n-1); S=[]
    for si in (0,1):
        b=F[:,si,1]; vb=np.linalg.norm(np.gradient(b,dt,axis=0)[:,[0,2]],axis=1); c=(b[:,1]-BL)<.012; S.append(vb[c&(vb<.5)].mean()*100 if (c&(vb<.5)).any() else 0)
    print(k,'n',n,'len',round(l,2),'slide after cm/s',np.round(S,1),'min ball',round(F[:,:,1,1].min()-BL,3),'min ankle',round(F[:,:,0,1].min()-AN,3),'move',np.round(D[-1]-D[0],2))
def keep(k,Q,D,l,loop,**e): A_[k]=dict(Q=Q,D=D,l=l,loop=loop,**e); stats(k,Q,D,l,loop)
def cyc(k,fn,fps=30):
    """دورة مشي أو ركض: D بحركة العالم على خط مستقيم"""
    Q,P,l=src(fn,fps); n=len(P); mv=P[-1]-P[0]; v=mv[2]/l; P[:,0]-=np.linspace(0,1,n)*mv[0]; P[:,0]-=P[:,0].mean(); P[:,1]-=np.linspace(0,1,n)*mv[1]; P=floor(Q,P)
    Q[-1]=mix(Q[-1],Q[0],1.); Q=lock(Q,P,True,v,l); Q[-1]=Q[0]; keep(k,Q,P,l,True,v=v); return Q,P,l,v
W_=cyc('walk','Walking'); J_=cyc('jog','Jog_Forward'); R_=cyc('run','Slow_Run'); S_=cyc('sprint','Sprint')
Q,P,l=src('Breathing_Idle'); P=floor(Q,P-P.mean(0)*[1,0,1]); 
P[:,1]+=.020; F0=foots(Q,P); FM=np.median(F0[:,:,0],axis=0); GR=[[Ro.from_quat(q[0]) for q in Q[:1]]]
for i in range(len(Q)):
    for si,s in enumerate(('_l','_r')): Q[i]=leg(Q[i],P[i],s,np.array([FM[si][0],AN,FM[si][2]]),Ro.from_euler('Y',.12*(1 if s=='_l' else -1)),pole=(0,0,1),own=.3)
I_=(Q,P,l); keep('idle',Q,P,l,True)
def samp(c,t):
    """عينة من دورة بأي وقت (تتكرر): دوران + مكان محلي بدون التقدم"""
    Q,P,l=c[:3]; v=c[3] if len(c)>3 else 0.; n=len(Q); x=(t/l)%1.*(n-1); i=int(x); f=x-i; j=min(i+1,n-1); d=P[i]*(1-f)+P[j]*f; d=d-np.array([0,0,v*(t%l)]); return mix(Q[i],Q[j],f),d
def ease(x): x=np.clip(x,0,1); return x*x*(3-2*x)
def steps(k,l,up,root,foot,fps=30,loop=False,pelv=None,**e):
    """up(t)->(q) وضعية الجسم، root(t)->(مكان، زاوية)، foot(t,s)->(كاحل، زاوية القدم، ميل القدم)"""
    n=int(round(l*fps))+1; QQ=[];DD=[]; LL=(np.linalg.norm(OFF[ix['calf_l']])+np.linalg.norm(OFF[ix['foot_l']]))*.992; dr=np.zeros(n)
    # الحوض ينزل بس بگد ما تحتاج الرجل حتى توصل
    for f in range(n):
        t=l*f/(n-1); q,d0=up(t); p,yw=root(t); q[0]=(ang(yw)*Ro.from_quat(q[0])).as_quat(); d=ang(yw).apply(d0+at[0])-at[0]+p; G,X=fk(q,d)
        for s in('_l','_r'):
            T=np.asarray(foot(t,s)[0]); H=X[ix['thigh'+s]]; hz=np.hypot(*(H-T)[[0,2]]); dr[f]=max(dr[f],H[1]-T[1]-np.sqrt(max(1e-4,LL**2-hz**2)))
    from scipy.ndimage import gaussian_filter1d as gf, maximum_filter1d as mf
    md='wrap' if loop else 'nearest'; dr=gf(mf(dr,5,mode=md),1.6,mode=md)
    if loop: dr[-1]=dr[0]
    for f in range(n):
        t=l*f/(n-1); q,d0=up(t); p,yw=root(t); p=p-np.array([0,dr[f],0]); q=q.copy(); q[0]=(ang(yw)*Ro.from_quat(q[0])).as_quat(); d=ang(yw).apply(d0+at[0])-at[0]+p
        for s in('_l','_r'):
            T,fy,pi_=foot(t,s); q=leg(q,d,s,T,Ro.from_euler('YX',[fy,pi_]),pole=ang(yw).apply([.16*(1 if s=='_l' else -1),0,1]),own=0.)
        QQ.append(q);DD.append(d)
    keep(k,np.array(QQ),np.array(DD),l,loop,**e)
HX=abs(at[ix['foot_l']][0]); HZ=at[ix['foot_l']][2]
def swing(a,b,u,h=.10):
    """قدم تنتقل من a إلى b: ترتفع وتنزل بنعومة"""
    w=ease(u); p=np.asarray(a)*(1-w)+np.asarray(b)*w; p=p+np.array([0,h*np.sin(np.pi*np.clip(u,0,1))**1.2,0]); return p
# ------- بداية المشي: من الوگفة لثبات الدورة، ونهايتها. جزء من دورة المشي نفسها حتى تلتحم وياها
def startstop(k,cy,l,rev,ph):
    Qc,Pc,lc,v=cy; fps=30; n=int(round(l*fps))+1; T=np.linspace(0,l,n)
    # السرعة تصعد تدريجياً: المسافة = تكاملها، وطور الدورة يتبع المسافة
    sp=ease(T/(l*.8)) if not rev else 1-ease((T-l*.12)/(l*.80)); x=np.concatenate([[0],np.cumsum((sp[1:]+sp[:-1])/2*(l/(n-1)))])*v
    tp=np.concatenate([[0],np.cumsum(((sp[1:]+sp[:-1])/2*.62+.38*(((sp[1:]+sp[:-1])/2)>.02))*(l/(n-1)))])
    tp=ph-(tp[-1]-tp) if not rev else ph+tp   # ينتهي/يبدي بطور معروف
    QQ=[];DD=[]
    for i in range(n):
        q,d=samp(cy,tp[i]%lc); q1,d1=samp(I_,T[i]); w=ease(sp[i]*1.35); q=mix(q1,q,w); d=d1*(1-w)+d*w; d=d+np.array([0,0,x[i]]); QQ.append(q);DD.append(d)
    Q=np.array(QQ);D=np.array(DD); Q=lock(Q,D,False,l=l,hgt=.035,spd=.75)
    F=foots(Q,D); keep(k,Q,D,l,False,v=v,ph=float((tp[-1] if not rev else tp[0])%lc))
startstop('start',W_,1.15,False,0.); startstop('stop',W_,1.2,True,0.)
# ------- اللفة بالمكان: القدم القريبة تلف أول وبعدها الثانية تلحكها
def turnp(k,yaw,l):
    s1,s2=('_l','_r') if yaw>0 else ('_r','_l'); sx={'_l':1,'_r':-1}
    def root(t): 
        w=ease((t-.08)/(l-.30)); return np.array([.035*sx[s1]*-np.sin(np.pi*np.clip(t/(l*.45),0,1))+.035*sx[s2]*-np.sin(np.pi*np.clip((t-l*.45)/(l*.45),0,1)),-.018*np.sin(np.pi*np.clip(t/l,0,1)),0]),yaw*w
    def up(t):
        q,d=samp(I_,t); lead=yaw*(ease((t-0.)/(l-.45))-ease((t-.08)/(l-.30))); q=bend(q,'spine_02',0,lead*.35); q=bend(q,'Head',0,lead*.75); return q,d
    def foot(t,s):
        a=.10 if s==s1 else l*.46; b=l*.50 if s==s1 else l*.90; u=(t-a)/(b-a); w=ease(u); yo=yaw*w; h=.055 if 0<u<1 else 0
        F=ang(yaw).apply; p0=np.array([sx[s]*HX*1.05,AN,HZ]); p1=F(p0)
        # المسار قوس حول الجسم
        p=ang(yo).apply(p0*[1.0,1,1]); r=1+.10*np.sin(np.pi*np.clip(u,0,1)); p=p*[r,1,r]; p[1]=AN+h*np.sin(np.pi*np.clip(u,0,1)); return p,yo+sx[s]*.10,.18*np.sin(np.pi*np.clip(u,0,1))
    steps(k,l,up,root,foot,yaw=yaw)
turnp('turn_l',np.pi/2,1.05); turnp('turn_r',-np.pi/2,1.05); 
a=A_['turn_l']; Q2=a['Q'].copy(); D2=a['D'].copy(); r=ang(np.pi/2)
for i in range(len(Q2)): Q2[i,0]=(r*Ro.from_quat(Q2[i,0])).as_quat(); D2[i]=r.apply(D2[i]+at[0])-at[0]
m=6; Q3=np.concatenate([a['Q'][:-m],[mix(a['Q'][len(a['Q'])-m+i],Q2[i],ease((i+1)/(m+1))) for i in range(m)],Q2[m:]]); D3=np.concatenate([a['D'][:-m],[a['D'][len(a['D'])-m+i]*(1-ease((i+1)/(m+1)))+D2[i]*ease((i+1)/(m+1)) for i in range(m)],D2[m:]]); keep('turn_b',Q3,D3,(len(Q3)-1)/36,False,yaw=np.pi)
# ------- الدرج: درجة 17 سم × 29 سم، كل دورة درجتين
RI,GO=.17,.29
def stairs(k,dn,l):
    sg=-1 if dn else 1; sx={'_l':1,'_r':-1}; N=3
    def tread(i): return np.array([0,sg*RI*i,GO*i])   # درجة i
    def foot(t,s):
        u=t/l; o=0 if s=='_l' else .5; c=np.floor(u+o); f=(u+o)-c; i=2*c-(0 if s=='_l' else 1)   # القدم على درجة i، تطفر لـ i+2
        sw=.42 if dn else .44; x=sx[s]*HX*.85; fz=HZ-.02 if dn else HZ-.045; a=tread(i)+[x,AN,fz]; b=tread(i+2)+[x,AN,fz]
        if dn:
            if f<1-sw: # واقفة، وبالأخير الكعب يرتفع
                r=ease((f-.30)/(1-sw-.30)); return a+[0,.075*r,.05*r],0,.62*r
            q_=(f-(1-sw))/sw; w=ease(q_); s0=a+[0,.075,.05]; s1_=b+[0,.045,.0]; p=s0*(1-w)+s1_*w; p[1]=s0[1]+(s1_[1]-s0[1])*q_**1.6+.035*np.sin(np.pi*q_); p[2]=s0[2]+(s1_[2]-s0[2])*ease(q_*1.05)
            pt=.62*(1-ease(q_*1.6))+.30*ease((q_-.5)/.5); 
            return p,0,pt
        if f<1-sw:
            r=ease((f-.36)/(1-sw-.36)); return a+[0,.085*r,.045*r],0,.65*r
        q_=(f-(1-sw))/sw; s0=a+[0,.085,.045]; w=ease(q_); p=s0*(1-w)+b*w; p[1]=s0[1]+(b[1]-s0[1])*ease(q_*1.45)+.085*np.sin(np.pi*min(1,q_*1.05)); p[2]=s0[2]+(b[2]-s0[2])*ease((q_-.12)/.88); return p,0,.65*(1-ease(q_*1.7))-.10*np.sin(np.pi*q_)
    def foot2(t,s):
        T,y,p=foot(t,s)
        if dn:  # بعد النزول على المشط، الكعب يحط
            u=t/l; o=0 if s=='_l' else .5; f=(u+o)%1
            if f<.12: r=1-ease(f/.12); T=T+np.array([0,.045*r,0]); p=.30*r
        return T,y,p
    def root(t):
        u=t/l; b=.020*np.sin(u*4*np.pi+(1.2 if dn else -.6)); return np.array([.022*np.sin(u*2*np.pi+(.3 if dn else .3)),sg*2*RI*u+b-(.02 if dn else .185),2*GO*u+(-.13 if dn else -.17)]),0
    def up(t):
        q,d=samp(W_,(t/l+.5*0+.02)*W_[2]); q1,_=samp(I_,0.); 
        for b_ in range(len(nm)):
            if any(z in nm[b_] for z in('arm','hand','clav')): q[b_]=mix(q[b_],q1[b_],.35)
        q[0]=mix(q[0],q1[0],.4); q=bend(q,'spine_01',.05 if dn else .15); q=bend(q,'Head',.22 if dn else -.02); return q,np.zeros(3)
    steps(k,l,up,root,foot2,loop=True,v=2*GO/l,vy=sg*2*RI/l)
stairs('st_up',False,1.16); stairs('st_dn',True,1.04)

# ------- السلام العراقي: إيد على الصدر وانحناءة خفيفة
CZ=.222
def salam(k,l):
    QQ=[];DD=[]; n=int(l*30)+1
    for f in range(n):
        t=f/30; q,d=samp(I_,t); w=key(t,[(0,0),(.55,1),(l-.75,1),(l,0)]); b=key(t,[(0,0),(.35,.1),(.9,1),(1.7,.25),(l,0)])
        q=bend(q,'spine_01',.10*b); q=bend(q,'spine_02',.10*b); q=bend(q,'Head',.24*b)
        G,X=fk(q,d); c=X[ix['spine_03']]; R=G[ix['spine_03']]
        q=reach(q,d,'_r',c+R.apply([-.05,.13,CZ]),[-1,-.35,.05],(R.apply([.86,.42,.10]),R.apply([.05,-.12,-1])),w); QQ.append(q);DD.append(d)
    keep(k,np.array(QQ),np.array(DD),l,False,yaw=0.)
salam('salam',2.9)

for k,w_ in (('walk',.085),('start',.085),('stop',.085),('st_up',.11),('st_dn',.11),('sprint',.05)):
    a=A_[k]; n=len(a['Q'])
    for i in range(n): w=w_*(1 if k not in('start','stop') else ease(i/8 if k=='start' else (n-1-i)/8)); a['Q'][i]=bend(bend(a['Q'][i],'upperarm_l',z=w),'upperarm_r',z=-w)
# ------- النعل الحقيقي: ما يدخل بالأرض ولا بحافة الدرجة، والقدم الواقفة ما تتحرك
exec(open('/home/claude/work/audit.py').read().split("def nrm")[0].split("P=pickle")[0]+"\n"+"f=open"+open('/home/claude/work/audit.py').read().split("f=open",1)[1].split("sh=S['shoes']")[0].replace("at=np","at_=np").replace("ix=np","ix_=np").replace("bw,ix)","bw,ix_)"))
SV=S['shoes']; sm=SV[0][:,1]<.055; SOLE=(SV[0][sm],SV[1][sm],SV[2][sm],None); R0y=SV[0][:,1].min(); sl=SOLE[0][:,0]>0
def clear(k):
    from scipy.ndimage import gaussian_filter1d as gf, maximum_filter1d as mf
    a=A_[k]; Q,D=a['Q'].copy(),a['D']; n=len(Q); lp=a['loop']; dt=a['l']/(n-1); st=k.startswith('st_'); sg=1 if k=='st_up' else -1; ft=[ix['foot_l'],ix['foot_r']]
    def step(z): return sg*.17*np.floor((z-.03+.145)/.29)
    def sole(i): 
        v=skin(SOLE,Q[i],D[i]); return v[sl],v[~sl]
    V=[sole(i) for i in range(n)]; AK=np.array([[fk(Q[i],D[i])[1][f] for f in ft] for i in range(n)]); per=np.array([0,a.get('vy',0)*a['l'],a.get('v',0)*a['l']]) if lp else 0
    base=np.zeros((n,2)); con=np.zeros((n,2),bool); spv=np.zeros((n,2))
    for e in (0,1):
        for i in range(n):
            base[i,e]=(step(AK[i,e,2]+.05) if st else 0)+R0y
            lo=V[i][e][:,1].min()-base[i,e]; j=i+1 if i<n-1 else i-1; m=V[i][e][:,1]<V[i][e][:,1].min()+.012; spd=np.median(np.linalg.norm((V[j][e][m]-V[i][e][m])[:,[0,2]],axis=1))/dt
            spv[i,e]=spd; con[i,e]=lo<(.05 if st else .022) and lo>-.04 and spd<.6
    sh=np.zeros((n,2))
    for e in (0,1):
        need=np.zeros(n)
        for i in range(n):
            v=V[i][e]
            if con[i,e]: sh[i,e]=base[i,e]-v[:,1].min(); continue
            g=(np.maximum(step(v[:,2]+.022),step(v[:,2]-.022)) if st else 0)+R0y; need[i]=max(0,(g-v[:,1]).max()+(.010 if spv[i,e]>1.5 else .002))
        c=con[:,e]; md='wrap' if lp else 'nearest'; w=need.copy()
        if need.max()>0:
            x=need[:-1] if lp else need; y=gf(mf(x,7,mode=md),1.8,mode=md) if st else np.maximum(gf(mf(x,3,mode=md),.9,mode=md),x); w=np.concatenate([y,y[:1]]) if lp else y
        sh[~c,e]=w[~c]
    D=D.copy(); D[:,1]-=.007; a['D']=D
    for i in range(n):
        for e,s in enumerate(('_l','_r')):
            if 1: Q[i]=leg(Q[i],D[i],s,AK[i,e]+[0,sh[i,e],0])
    if lp: Q[-1]=Q[0]
    a['Q']=Q; print('clear',k,'shift cm',(sh.min()*100).round(1),(sh.max()*100).round(1),'stance frames',con.sum(0))
for k in list(A_):
    if k!='idle': clear(k); clear(k)

def calm(k,sg=1.3):
    from scipy.ndimage import gaussian_filter1d as gf
    a=A_[k]; Q=a['Q']; n=len(Q)-1; V=[skin(SOLE,Q[i],a['D'][i]) for i in range(n)]
    for e,s in enumerate(('_l','_r')):
        m=sl if e==0 else ~sl; b=np.array([v[m].mean(0) for v in V]); per=np.array([0,a['vy']*a['l'],a['v']*a['l']]); sp=np.linalg.norm(np.concatenate([b[1:],b[:1]+per])-b,axis=1)*30; w=gf((sp>.35).astype(float),.8,mode='wrap')[:,None]
        for j in ('thigh','calf','foot'):
            q=Q[:n,ix[j+s]].copy()
            for i in range(1,n): q[i]*=np.sign((q[i]*q[i-1]).sum()) or 1
            z=gf(q,sg,axis=0,mode='wrap') if (q[0]*q[-1]).sum()>0 else q; r=q*(1-w)+z*w; Q[:n,ix[j+s]]=r/np.linalg.norm(r,axis=1,keepdims=True)
    Q[-1]=Q[0]
calm('st_up'); calm('st_dn'); calm('st_up'); calm('st_dn')
import pickle; pickle.dump({'A':A_,'bones':BN,'at':[a.tolist() for a in at]},open('/tmp/ch/anim6.pkl','wb'))
