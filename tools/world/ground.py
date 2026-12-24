import numpy as np,cv2,pickle,math
from scipy import ndimage as nd, sparse as sp
from scipy.sparse.linalg import spsolve
from scipy.spatial import cKDTree
import net
from net import S,PX0
SEA=-1.6
# ---- يابسة (صورة الخريطة) بدقة 2م، من z=-700
X0,Z0,X1,Z1=-420,-700,4200,3640
R=2;NXr,NZr=(X1-X0)//R,(Z1-Z0)//R
land=np.load('land.npy').astype(np.uint8);h,w=land.shape
cv2.polylines(land,[np.int32([(722,413),(735,419),(748,432),(762,462),(776,492),(800,530),(822,556)])],False,0,13)
cv2.line(land,(432,595),(440,615),1,6);cv2.line(land,(440,615),(454,630),1,5)
big=cv2.resize(land*255,None,fx=8,fy=8,interpolation=cv2.INTER_CUBIC);big=cv2.GaussianBlur(big,(0,0),6)
def samp(img,fx,X,Z,bv):
    return cv2.remap(img,((X/S+PX0+.5)*fx-.5).astype(np.float32),((Z/S+.5)*fx-.5).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_CONSTANT,borderValue=bv)
gx,gz=np.meshgrid(X0+(np.arange(NXr)+.5)*R,Z0+(np.arange(NZr)+.5)*R)
L=samp(big,8,gx,gz,0)>127
# الشمال: ورا حدود الصورة جبال تكمل
top=np.array([(128,6),(110,-40),(130,-110),(300,-150),(660,-150),(900,-150),(1010,-110),(1012,-40),(1002,6)],float);tp=np.int32(np.stack([((top[:,0]-PX0)*S-X0)/R,(top[:,1]*S-Z0)/R],1))
LL=L.astype(np.uint8);cv2.fillPoly(LL,[tp],1);L=LL>0
lab,n=nd.label(~L);k=lab[int((92*S-Z0)/R),int(((565-PX0)*S-X0)/R)];lk=lab==k;L=L|lk
din=cv2.distanceTransform(L.astype(np.uint8),cv2.DIST_L2,5)*R;dout=cv2.distanceTransform((~L).astype(np.uint8),cv2.DIST_L2,5)*R
# ---- خط بداية التلال (نقاط الصورة): شماله جبال
line=[(60,250),(230,252),(262,262),(300,262),(318,268),(330,262),(350,268),(392,284),(402,258),(440,250),(500,250),(520,242),(610,242),(630,258),(668,262),(676,268),(700,244),(735,236),(742,205),(745,172),(772,150),(800,166),(830,140),(838,118),(920,116),(945,130),(965,128),(985,110),(1100,60)]
poly=np.array([(60,-300)]+line+[(1100,-300)],float);m=np.zeros((NZr,NXr),np.uint8);cv2.fillPoly(m,[np.int32(np.stack([((poly[:,0]-PX0)*S-X0)/R,(poly[:,1]*S-Z0)/R],1))],1)
hd=cv2.distanceTransform(m,cv2.DIST_L2,5)*R
hill=np.clip(hd/260,0,1);hill=hill*hill*(3-2*hill)
PK=[(255,48,60,165),(300,40,55,205),(215,75,38,95),(300,130,30,110),(285,205,20,45),(345,40,45,145),(420,30,45,85),(500,60,40,55),(440,160,33,78),(400,185,28,66),(560,120,40,52),(590,30,40,55),(660,60,45,72),(680,150,38,88),(720,110,30,66),(710,215,30,52),(540,175,40,42),(600,190,40,36),(860,30,60,225),(905,55,50,185),(840,85,42,120),(930,85,33,95),(820,115,28,66),(945,20,40,115),(700,20,40,60),(400,-60,60,120),(520,-70,60,150),(650,-65,55,170),(780,-70,60,160),(900,-60,60,190),(250,-60,70,160)]
rng=np.random.default_rng(4)
def noise(cell,seed):
    r=np.random.default_rng(seed).standard_normal((NZr*R//cell+3,NXr*R//cell+3)).astype(np.float32);return cv2.resize(r,(NXr,NZr),interpolation=cv2.INTER_CUBIC)
rid=1-np.abs(noise(230,1));rid=rid+.5*(1-np.abs(noise(110,2)))+.22*(1-np.abs(noise(52,3)));rid=(rid-rid.min())/(np.percentile(rid,99.5)-rid.min())
px,pz=gx/S+PX0,gz/S
H=np.zeros((NZr,NXr),np.float32)
for x,y,r,z in PK:
    q=((px-x)**2+(pz-y)**2)/(r*r);H+=(z*(np.exp(-q/1.5)+.12*np.exp(-q/3.5)))**3.
H=H**(1/3.);H=(H+8)*(.42+.85*np.clip(rid,0,1.2))*hill
for x,y,r,z in((925,640,24,34),(945,612,14,16),(465,728,17,9)):H=np.maximum(H,z*np.exp(-((px-x)**2+(pz-y)**2)/(1.5*r*r))*(.6+.5*rid))
H*=np.clip(din/70,0,1);H=np.where(H>150,150+(H-150)*.45,H)
# الساحل: ينزل للبحر، وتحت الماي عمق
edge=np.where(L,np.clip((din-26)/26,-1,0)*2.0*1,-2.0-np.clip(dout/9,0,1)*4.5)
soft=np.clip(din/34,0,1)
RAW=np.where(L,H+edge*(1-np.clip(H/6,0,1)),edge)
# البحيرة: ماي بمستوى أعلى
L=L&~lk
ring=nd.binary_dilation(lk,iterations=8)&~lk;LAKE=float(np.percentile(H[ring],20))
dlk=cv2.distanceTransform((~lk).astype(np.uint8),cv2.DIST_L2,5)*R
RAW=np.where(lk,LAKE-3.0,RAW);t=np.clip(dlk/70,0,1);t=t*t*(3-2*t);RAW=np.where((dlk<70)&~lk,(LAKE+.7)*(1-t)+np.maximum(RAW,LAKE+.7)*t,RAW)
wat=(~L)&~lk
print('أعلى',RAW.max(),'بحيرة',LAKE)
def at(img,P):return nd.map_coordinates(img.astype(np.float32),[(P[:,1]-Z0)/R-.5,(P[:,0]-X0)/R-.5],order=1,mode='nearest')
# ---- ارتفاعات الشوارع
N,E,deg=net.make()
idx=len(N);var=[];pos=[*N]
for e in E:
    q=e['q'];ids=[e['a']]+list(range(idx,idx+len(q)-2))+[e['b']];idx+=len(q)-2;pos+=list(q[1:-1]);e['ids']=ids
pos=np.array(pos);M=len(pos);raw=at(RAW,pos);iw=at(wat,pos)>.5
hilly=at(hill,pos);flat=(hilly<.02);base=np.where(flat|iw,0.,np.maximum(raw,.0))
FLYz=net.FLY
I,J,Vv=[],[],[];wt=np.where(flat,30.,1.);tgt=base.copy()
for e in E:
    ids=e['ids'];q=e['q'];s=np.r_[0,np.cumsum(np.hypot(*np.diff(q,axis=0).T))];e['s']=s
    # الجسور
    k=0;W_=iw[ids];e['deck']=[]
    while k<len(ids):
        if not W_[k]:k+=1;continue
        j=k
        while j+1<len(ids) and W_[j+1]:j+=1
        a,b=s[max(k-1,0)],s[min(j+1,len(ids)-1)];Lw=b-a;rise=9.5 if Lw>130 else 4.0 if Lw>30 else 1.6;e['deck'].append([a,b,rise]);k=j+1
        for t in range(len(ids)):
            if a-1<=s[t]<=b+1:tgt[ids[t]]=max(tgt[ids[t]],rise*math.sin(math.pi*min(1,max(0,.18+.64*(s[t]-a)/max(Lw,1))))**.8);wt[ids[t]]=8
            elif a-150<s[t]<b+150:wt[ids[t]]=min(wt[ids[t]],.25)
    if e['fly']:
        for t in range(len(ids)):
            z=q[t][1]
            if FLYz[0]<z<FLYz[1]:
                f=(z-FLYz[0])/(FLYz[1]-FLYz[0]);hh=7.2*min(1,max(0,min(f,1-f)/.36))
                hh=7.2*(lambda u:u*u*(3-2*u))(hh/7.2);tgt[ids[t]]=hh;wt[ids[t]]=60
    if e['tun']:
        for t in ids:tgt[t]=np.nan
    c=2600. if e['c']>=2 else 1500. if e['c']==1 else 500.
    for t in range(1,len(ids)-1):
        d0,d1=s[t]-s[t-1],s[t+1]-s[t];k_=c/((d0+d1)/2)**2*.5
        for a,va in((t-1,-d1/(d0+d1)*2),(t,2.),(t+1,-d0/(d0+d1)*2)):
            for b,vb in((t-1,-d1/(d0+d1)*2),(t,2.),(t+1,-d0/(d0+d1)*2)):I.append(ids[a]);J.append(ids[b]);Vv.append(k_*va*vb*.5)
    for t in range(1,len(ids)):
        k_=(14. if not flat[ids[t]] else 3.)*(10/(s[t]-s[t-1]))
        for a,b,v in((t,t,1),(t-1,t-1,1),(t,t-1,-1),(t-1,t,-1)):I.append(ids[a]);J.append(ids[b]);Vv.append(k_*v*.5)
wt=np.where(np.isnan(tgt),0.,wt);tgt=np.nan_to_num(tgt)
wt=wt+1e-6
gi=[];gj=[];gl=[];gm=[]
for e in E:
    s_=e['s']
    for t in range(1,len(s_)):gi.append(e['ids'][t]);gj.append(e['ids'][t-1]);gl.append(s_[t]-s_[t-1]);gm.append(.075 if e['c']>=2 else .10 if e['c']==1 else .17)
gi,gj,gl,gm=map(np.array,(gi,gj,gl,gm));gw=np.zeros(len(gi));gd=np.zeros(len(gi))
B=sp.csr_matrix((Vv,(I,J)),shape=(M,M))
for it in range(60):
    A=B+sp.diags(wt)+sp.csr_matrix((np.r_[gw,gw,-gw,-gw],(np.r_[gi,gj,gi,gj],np.r_[gi,gj,gj,gi])),shape=(M,M))
    rhs=wt*tgt+np.bincount(gi,gw*gd,M)-np.bincount(gj,gw*gd,M)
    Y=spsolve(A.tocsc(),rhs);d=Y[gi]-Y[gj];lim=gm*gl*.9;bad=np.abs(d)>gm*gl
    if not bad.any():break
    gw=np.where(bad,np.minimum(np.maximum(gw*2,4.),4000),gw);gd=np.where(bad|(gw>0),np.clip(d,-lim,lim),0)
print('دورات',it)
Y=np.where(np.abs(Y)<.04,0,Y)
sl=[]
for e in E:
    e['y']=Y[e['ids']];g=np.abs(np.diff(e['y']))/np.diff(e['s']);sl.append(g.max())
    e['g']=g.max()
print('أقصى ميل %',np.round(np.sort(sl)[-12:]*100,1))
# ---- نقش الشوارع بالأرض
def dense(e,st=2.):
    n=max(2,int(e['s'][-1]/st)+1);t=np.linspace(0,e['s'][-1],n);return np.stack([np.interp(t,e['s'],e['q'][:,0]),np.interp(t,e['s'],e['q'][:,1]),np.interp(t,e['s'],e['y'])],1),t
Ps=[]
for e in E:
    p,t=dense(e);k=np.ones(len(p),bool)
    e['decks']=[]
    for a,b,_ in e['deck']:
        a2,b2=max(0,a-6),min(e['s'][-1],b+6);k&=~((t>a2+5)&(t<b2-5));e['decks'].append((a2,b2,'b'))
    if e['fly']:
        hh=p[:,2];on=np.where((hh>.25)&(p[:,1]>FLYz[0])&(p[:,1]<FLYz[1]))[0]
        if len(on):k[on]=False;e['decks'].append((t[on[0]],t[on[-1]],'f'))
    if e['tun']:
        a2,b2=95.,e['s'][-1]-95.;k&=~((t>a2)&(t<b2));e['decks'].append((a2-3,b2+3,'t'))
    Ps.append(np.c_[p[k],np.full(k.sum(),e['w']/2),np.full(k.sum(),e['c'])])
P=np.concatenate(Ps)
D=7;nx,nz=(X1-X0)//D+1,(Z1-Z0)//D+1
vx,vz=np.meshgrid(X0+np.arange(nx)*D,Z0+np.arange(nz)*D);vp=np.stack([vx.ravel(),vz.ravel()],1).astype(float)
G=at(cv2.GaussianBlur(RAW.astype(np.float32),(0,0),1.2),vp)
best=np.full(len(vp),1e9);yr=np.zeros(len(vp));clas=np.full(len(vp),-1)
for hw_ in np.unique(P[:,3]):
    s_=P[P[:,3]==hw_];d,i=cKDTree(s_[:,:2]).query(vp,distance_upper_bound=160);ok=np.isfinite(d);dd=np.where(ok,d-hw_,1e9);b=dd<best;best=np.where(b,dd,best);yr=np.where(b&ok,s_[np.minimum(i,len(s_)-1),2],yr)
sh=5.5;dy=np.abs(G-yr);reach=np.maximum(14,dy*1.55)
# على البحر ما نرفع الأرض
f=np.clip((best-sh)/reach,0,1);f=f*f*(3-2*f)
GG=np.where(best<150,yr*(1-f)+G*f,G);inw=at(wat,vp)>.5;GG=np.where(inw&(best>4),np.minimum(GG,G+np.maximum(0,(9-best))*.0),GG)
GG=GG.reshape(nz,nx)
print('شبكة',GG.shape,GG.min(),GG.max())
pickle.dump(dict(N=N,E=E,G=GG,D=D,X0=X0,Z0=Z0,LAKE=LAKE,Y=Y,pos=pos,L=L,lk=lk,wat=wat,din=din,dout=dout,hill=hill,R=R,RAW=RAW,deg=dict(deg)),open('g.pkl','wb'))
# صورة للفحص
gy,gxx=np.gradient(GG/D);shd=np.clip(1-(gxx+gy)*1.1,.4,1.6);c=np.zeros((nz,nx,3));c[:]=(90,140,110);c[GG<.3]=(170,170,170);c[GG>110]=(130,140,150);c[GG<SEA]=(140,90,30);im=np.clip(c*shd[...,None],0,255).astype(np.uint8);im=cv2.resize(im,None,fx=2.6,fy=2.6)
for e in E:
    q=np.int32((e['q']-[X0,Z0])/D*2.6)
    for a,b,y0,y1 in zip(q,q[1:],e['y'],e['y'][1:]):
        v=min(1,abs(y1-y0)/max(1,np.hypot(*(b-a))*D/2.6)/.14);cv2.line(im,tuple(int(k) for k in a),tuple(int(k) for k in b),(0,int(255*(1-v)),int(255*v)) ,2,16)
cv2.imwrite('g.jpg',im)
