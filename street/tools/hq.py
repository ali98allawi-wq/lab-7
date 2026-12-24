"""الشخصية بجودة كاملة (Microsoft Rocketbox، MIT): صورة الملابس والوجه 1K، طيات القماش، واللمعة. وحركة الوگفة"""
import sys,os; sys.path.insert(0,'/home/claude/conv'); os.chdir('/home/claude/conv')
from rb import *; import pickle, pathlib, cv2, pack
O='/home/claude/repo/mazad/street/'; D='/home/claude/as/rb/av/Male_Adult_10.m024_'
a=avatar('Male_Adult_10',1024); T=np.asarray(a['T']).copy(); print(T.shape)
def inset(A):
    # حافة 16 نقطة مكررة حوالين كل قطعة، حتى لون القطعة الجيران ما يتسرب
    R=A.copy()
    for x0,w in ((0,1024),(1024,1024),(2048,512)):
        t=cv2.resize(A[:,x0:x0+w],(w-32,A.shape[0]),interpolation=cv2.INTER_AREA); R[:,x0:x0+w]=cv2.copyMakeBorder(t,0,0,16,16,cv2.BORDER_REPLICATE)
    return R
cv2.imwrite(O+'tex/hq_m5.png',inset(cv2.cvtColor(T,cv2.COLOR_RGBA2BGRA))); W=T.shape[1]; N=np.full((1024,W,3),(255,128,128),np.uint8); S=np.full((1024,W),40,np.uint8)
for i,k in enumerate(('body','head')):
    n=cv2.resize(cv2.imread(D+k+'_normal.tga') if cv2.imread(D+k+'_normal.tga') is not None else np.asarray(Image.open(D+k+'_normal.tga').convert('RGB'))[...,::-1].copy(),(1024,1024),interpolation=3); N[:,i*1024:i*1024+1024]=n
    S[:,i*1024:i*1024+1024]=cv2.resize(np.asarray(Image.open(D+k+'_specular.tga').convert('L')).copy(),(1024,1024),interpolation=3)
S[:,2048:]=6; print('spec',S[:,:1024].mean(),S[:,1024:2048].mean()); N=np.dstack([S,N[...,1],N[...,2]]) # أحمر=X أخضر=Y أزرق=لمعة
cv2.imwrite(O+'tex/hq_m5_x.png',inset(N))
for f in ('hq_m5.png','hq_m5_x.png'): pathlib.Path(O+'tex/'+f+'.import').write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=%s\ncompress/normal_map=2\nmipmaps/generate=true\nprocess/fix_alpha_border=true\ndetect_3d/compress_to=0\n'%('true'))
# الراس ملفوف بالصورة: نقسم القطعة من نصها حتى حافة ورا الراس ما تاخذ لون الوجه (الخط الي بالشعر)
u=a['uv'][:,:,0].mean(1)*2.5; a['ch']=a['ch']*2+((u>1.5)&(u<2)).astype(a['ch'].dtype)
a['T']=a['T'].resize((640,256)); save(a,'av_m5'); os.replace('out/av_m5.m3d',O+'av_m5.m3d')
_,R0,R1=pickle.load(open('clips.pkl','rb')); pk=pack.Pack(); H={}
for k,n,fps,sp in (('stop_m','m_run_stop',30,1.45),):
    Q,P,ln,v=clip(n,fps,True,R0); leg=R0[3]['thigh_l'][1]-R0[3]['foot_l'][1]; z=P[:,2]; s=np.convolve(np.pad(z,6,mode='reflect',reflect_type='odd'),np.hanning(15)[1:-1]/np.hanning(15).sum(),'valid'); s=s[:len(z)]; vz=np.gradient(s)*leg*(len(z)-1)/ln*sp; P=P.copy(); P[:,2]-=s; P[:,0]-=np.linspace(P[0,0],P[-1,0],len(P)); e=np.linspace(0,1,len(P)); 
    H[k]={'n':len(Q),'len':round(ln/sp,4),'o':len(pk.blob),'loop':False,'v':3.0,'vz':[round(float(max(0,x)),2) for x in vz]}; pk.blob+=np.round(Q,3).astype(np.float32).tobytes()+np.round(P,4).astype(np.float32).tobytes(); print(H[k])
pk.save('anim2.m3d',H); os.replace('out/anim2.m3d',O+'anim2.m3d')
# ---- حركات Mixamo: تسلق كامل (قفزة ومسكة ثم سحب ووگفة)، نزلة، وركض
H0=H; a0=a; pk0=pk; sys.path.insert(0,O+'tools'); from mix import *; H=H0; a=a0; pk=pk0
JT=a['JT']; lg=JT['thigh_l'][1]-JT['foot_l'][1]; hip=JT['pelvis'][1]
def put(k,Q,P,ln,loop=False,**kw):
    H[k]={'n':len(Q),'len':round(float(ln),4),'o':len(pk.blob),'loop':loop,**kw}; pk.blob+=np.round(Q,3).astype(np.float32).tobytes()+np.round(P/.885,4).astype(np.float32).tobytes(); print(k,H[k]['n'],H[k]['len'])
SP=1.22; Qa,Pa,la,xa=mclip('Idle_To_Braced_Hang',30,.10,1.0); Qb,Pb,lb,xb=mclip('Braced_Hang_To_Crouch',30); K=lg/xa['leg']; print('scale',K,'leg',lg)
ya=(Pa[:,1]-2.44)*K; za=(Pa[:,2]-.62)*K; yb=(Pb[:,1]-1.73)*K; zb=(Pb[:,2]-.42)*K; print('join',ya[-1],yb[0],za[-1],zb[0])
m=5; e=np.linspace(0,1,m+2)[1:-1]; d=np.array([ya[-1]-yb[0],za[-1]-zb[0]]); fade=np.exp(-np.arange(len(yb))/4.); yb=yb+d[0]*fade; zb=zb+d[1]*fade
Qm=np.zeros((m,)+Qa.shape[1:])
for j in range(Qa.shape[1]):
    from scipy.spatial.transform import Slerp
    q1=Qb[0,j]*(1 if Qa[-1,j]@Qb[0,j]>0 else -1); Qm[:,j]=Slerp([0,1],Ro.from_quat([Qa[-1,j],q1]))(e).as_quat()
Q=np.concatenate([Qa,Qm,Qb]); y=np.r_[ya,np.interp(e,[0,1],[ya[-1],yb[0]]),yb]; z=np.r_[za,np.interp(e,[0,1],[za[-1],zb[0]]),zb]
for j in range(Q.shape[1]):
    for i in range(1,len(Q)):
        if Q[i,j]@Q[i-1,j]<0: Q[i,j]*=-1
t=np.arange(len(Q))/30.; ss=lambda a_,b_,v:(lambda u:u*u*(3-2*u))(np.clip((v-a_)/(b_-a_),0,1)); T=t[-1]
fl=lambda v:[round(float(q),3) for q in v]; hang=la
px=np.r_[Pa[:,0],np.zeros(m),Pb[:,0]]*K*0
put('climb_m',Q,np.zeros((len(Q),3)),T/SP,py=fl(y),pz=fl(z),up=fl(ss(.22,.62,t)),w0=fl(1-ss(.20,.36,t)),w1=fl(ss(T-.42,T-.02,t)),hip=round(hip,4),edge=round(2.44*K,3),grab=round(.55/T,3))
Ql,Pl,ll,_=mclip('Falling_To_Landing',30,.24,1.0); Pd=np.zeros_like(Pl); Pd[:,1]=(Pl[:,1]-.97)*K; put('land_m',Ql,Pd,ll/1.15)
Qr,Pr,lr,_=mclip('Running',30); s_=np.linspace(0,1,len(Pr))[:,None]; v=(Pr[-1,2]-Pr[0,2])/lr*K; Pd=(Pr-Pr[0]-(Pr[-1]-Pr[0])*s_)*K; Pd[:,1]=(Pr[:,1]-.97)*K; Pd[:,2]-=Pd[:,2].mean(); Pd[:,0]-=Pd[:,0].mean(); put('run_m',Qr,Pd,lr,True,v=round(float(v),2)); print('run v',v)
Qj,Pj,lj,_=mclip('Standard_Run',30); s_=np.linspace(0,1,len(Pj))[:,None]; vj=(Pj[-1,2]-Pj[0,2])/lj*K; Pk=(Pj-Pj[0]-(Pj[-1]-Pj[0])*s_)*K; Pk[:,1]=(Pj[:,1]-.97)*K; Pk[:,2]-=Pk[:,2].mean(); Pk[:,0]-=Pk[:,0].mean(); put('jog_m',Qj,Pk,lj,True,v=round(float(vj),2)); print('jog v',vj)
Qw,Pw,lw,_=mclip('Walking',30); s_=np.linspace(0,1,len(Pw))[:,None]; vw=(Pw[-1,2]-Pw[0,2])/lw*K; Pk=(Pw-Pw[0]-(Pw[-1]-Pw[0])*s_)*K; Pk[:,1]=(Pw[:,1]-1.0)*K; Pk[:,2]-=Pk[:,2].mean(); Pk[:,0]-=Pk[:,0].mean(); put('walk_m',Qw,Pk,lw,True,v=round(float(vw),2)); print('walk v',vw)
def car(k,n,t0,t1,sp,end,sit,**ev):
    # الحركة نسبة للكرسي: اللفة تطلع من الحوض وتنحط على الجسم كله، حتى يلزگ ويه الوگفة
    Q,P,l,x=mclip(n,30,t0,t1); yw=np.unwrap(Ro.from_quat(Q[:,0]).as_euler('yxz')[:,0]); w=np.hanning(11)[1:-1]; w/=w.sum(); yw=np.convolve(np.pad(yw,4,mode='edge'),w,'valid')
    if end: yw+=np.linspace(0,1,len(yw))*0
    Q=Q.copy(); Q[:,0]=(Ro.from_euler('y',-yw[:,None])*Ro.from_quat(Q[:,0])).as_quat()
    for i in range(1,len(Q)):
        if Q[i,0]@Q[i-1,0]<0: Q[i,0]*=-1
    i0=-1 if end else 0; D=(P-P[i0])*K; t=np.linspace(0,1,len(Q)); T=lambda v:round((v-t0)/(t1-t0),4)
    put(k,Q,np.zeros((len(Q),3)),l/sp,hx=fl(D[:,0]),hy=fl(P[:,1]*K),hz=fl(D[:,2]),yw=fl(yw),sit=[T(v) for v in sit],**{a_:[T(v) for v in b_] for a_,b_ in ev.items()}); print(k,'start',D[0],'end',D[-1],'yaw',yw[0],yw[-1])
car('enter_m','Entering_Car',.30,4.75,1.5,True,(2.5,3.35),open=(1.05,1.75),close=(3.5,4.15),hand=(.75,1.0,1.45,1.7))
car('exit_m','Exiting_Car',.45,5.3,1.6,False,(1.9,2.7),open=(1.0,1.6),close=(3.55,4.05),hand=(9.,9.5,10.,11.))
# ---- القفزة من الوگفة، العثرة، والگومة
from scipy.spatial.transform import Slerp
from rb import B,PAR
def rs(n,ts):
    # عينات بأوقات نختارها: نسرّع ونبطّئ أجزاء من الحركة
    Q,P,l,_=mclip(n,30); u=np.arange(len(Q))/30.; ts=np.clip(ts,0,u[-1]); q=np.stack([Slerp(u,Ro.from_quat(Q[:,j]))(ts).as_quat() for j in range(Q.shape[1])],1)
    return cont(q),np.stack([np.interp(ts,u,P[:,c]) for c in range(3)],1)*K
def cont(q):
    q=q.copy()
    for i in range(1,len(q)): q[i]*=np.where((q[i]*q[i-1]).sum(-1,keepdims=True)<0,-1,1)
    return q
def warp(k): # k: [وقت الحركة، السرعة لحد هالوقت]
    o=[k[0][0]]
    for i in range(1,len(k)):
        while o[-1]<k[i][0]-1e-6: o.append(o[-1]+k[i][1]/30.)
    return np.array(o)
def headdir(q,p): # اتجاه الراس عالگاع
    G={}
    for i,b in enumerate(B): R=Ro.from_quat(q[i]).as_matrix(); pr=PAR[b]; G[b]=(R,np.zeros(3)) if pr is None else (G[pr][0]@R,G[pr][1]+G[pr][0]@(JT[b]-JT[pr]))
    v=G['neck_01'][1]; return float(np.arctan2(v[0],v[2]))
TO,LD=.50,1.09; ts=warp([[.10],[TO,1.5],[LD,1.],[1.66,1.2]]); Q,P=rs('Jumping',ts); tt=np.arange(len(ts))/30.; t0=float(np.interp(TO,ts,tt)); t1=float(np.interp(LD,ts,tt)); air=t1-t0; v0=12.5*air/2
u=np.clip(tt-t0,0,air); Pd=np.zeros_like(P); Pd[:,1]=P[:,1]-.97*K-(v0*u-6.25*u*u); print('jump rest y',Pd[:,1].round(2)); put('jump_m',Q,Pd,tt[-1],up=round(t0,3),down=round(t1,3),vy=round(v0,3))
# القفزة وهو يركض: نسختين، وحدة برجل اليسار گدام والثانية معكوسة
TO,LD=.055,.625; ts=warp([[.02],[LD,1.],[.90,1.3]]); Q,P=rs('Running_Jump',ts); tt=np.arange(len(ts))/30.; t0=TO-.02; t1=float(np.interp(LD,ts,tt)); air=t1-t0; v0=12.5*air/2
u=np.clip(tt-t0,0,air); Pd=np.zeros_like(P); Pd[:,1]=P[:,1]-.97*K-(v0*u-6.25*u*u); print('leap rest y',Pd[:,1].round(2)); ev=dict(up=round(t0,3),down=round(t1,3),vy=round(v0,3)); put('leap_m',Q,Pd,tt[-1],**ev)
sw=[B.index(b[:-2]+('_r' if b.endswith('_l') else '_l')) if b[-2:] in ('_l','_r') else i for i,b in enumerate(B)]; put('leapr_m',cont((Q*np.array([1.,-1,-1,1]))[:,sw]),Pd,tt[-1],**ev)
# صعود من باب الراكب: نفس الحركة معكوسة
e_=H['enter_m']; n_=e_['n']; Qe=np.frombuffer(pk.blob,np.float32,n_*len(B)*4,e_['o']).reshape(n_,-1,4).copy(); put('enterr_m',cont((Qe*np.array([1.,-1,-1,1]))[:,sw]),np.zeros((n_,3)),e_['len'],**{**{k:v for k,v in e_.items() if k not in ('n','len','o','loop')},'hx':fl(-np.array(e_['hx'])),'yw':fl(-np.array(e_['yw']))})
# طلعة خفيفة على شي واطي: رجل فوگه ويدفع بالثانية
ts=warp([[.12],[1.36,1.25]]); Q,P=rs('Jumping_1',ts); s_=ss(.45,1.05,ts); h0=.61*K; Pd=np.zeros_like(P); Pd[:,1]=P[:,1]-.98*K-h0*s_; print('box rest y',Pd[:,1].round(2)[::4]); put('box_m',Q,Pd,(len(ts)-1)/30.,s=fl(s_),z=fl((P[:,2]-P[0,2])/(P[-1,2]-P[0,2])),fw=fl(ss(.36,.62,ts)),h0=round(h0,3))
def fallclip(k,Q,P,y0,y1,turn):
    e=np.linspace(0,1,len(Q)); t=np.arange(len(Q))/30.; a_,b_=turn; w=np.clip((t-a_)/(b_-a_),0,1); w=w*w*(3-2*w); yw=y0+(y1-y0)*w
    Q=Q.copy(); Q[:,0]=(Ro.from_euler('y',-yw[:,None])*Ro.from_quat(Q[:,0])).as_quat(); Q=cont(Q); Pd=np.zeros_like(P); Pd[:,1]=P[:,1]-hip
    put(k,Q,Pd,t[-1],hx=fl(P[:,0]-P[0,0]),hz=fl(P[:,2]-P[0,2]),yw=fl(yw),dir=round(headdir(Q[0],0),3)); return Q,Pd
Qu,Pu=rs('Standing_Up',warp([[.13],[1.667,1.12]])); hu=headdir(Qu[0],0); FU=fallclip('up_m',Qu,Pu,0.,0.,(.1,1.))
Qt,Pt=rs('Tripping',warp([[.62],[1.25,1.5],[2.05,1.15]])); ht=headdir(Qt[-1],0); tn=float(np.angle(np.exp(1j*(ht-hu)))); print('head trip',ht,'up',hu,'turn',tn)
Rt=Ro.from_euler('y',tn); Q2=Qu.copy(); Q2[:,0]=(Rt*Ro.from_quat(Qu[:,0])).as_quat(); P2=Rt.apply(Pu-Pu[0]); P2[:,1]=Pu[:,1]; P2[:,[0,2]]+=Pt[-1,[0,2]]
m=11; e=np.linspace(0,1,m+2)[1:-1]; e=e*e*(3-2*e); Qm=np.stack([Slerp([0,1],Ro.from_quat([Qt[-1,j],Q2[0,j]*(1 if Q2[0,j]@Qt[-1,j]>0 else -1)]))(e).as_quat() for j in range(Qt.shape[1])],1); Pm=Pt[-1]+(P2[0]-Pt[-1])*e[:,None]
h=5; Qh=Qt[-1:].repeat(h,0); Ph=Pt[-1:].repeat(h,0); T0=(len(Qt)+h)/30.
FT=fallclip('trip_m',cont(np.concatenate([Qt,Qh,Qm,Q2])),np.concatenate([Pt,Ph,Pm,P2]),0.,tn,(T0+.2,T0+1.5)); H['trip_m']['down']=round(len(Qt)/30.,3)
pk.save('anim2.m3d',H); os.replace('out/anim2.m3d',O+'anim2.m3d')
if len(sys.argv)>1:
    ims=[]; a['T']=a['T'].convert('RGBA')
    for i in np.linspace(0,len(Q)-1,14).astype(int): ims.append(view(pose(a,(Q,np.c_[np.zeros(len(Q)),y,z]*1/lg,1,0),i/(len(Q)-1),1),1.35,.05,6.,(0,-.1+hip,0),260,420,fov=38))
    for i in np.linspace(0,len(Ql)-1,7).astype(int): ims.append(view(pose(a,(Ql,np.c_[np.zeros(len(Pl)),(Pl[:,1]-.97)*K,np.zeros(len(Pl))]/lg,1,0),i/(len(Ql)-1),1),.9,.05,5.,(0,.9,0),260,420,fov=38))
    for i in np.linspace(0,len(Qr)-1,7).astype(int): ims.append(view(pose(a,(Qr,Pd/lg,1,0),i/(len(Qr)-1),1),1.2,.05,5.,(0,.9,0),260,420,fov=38))
    s=Image.new('RGB',(260*7,420*4)); [s.paste(im,((i%7)*260,(i//7)*420)) for i,im in enumerate(ims)]; s.save('/tmp/mx.jpg')
