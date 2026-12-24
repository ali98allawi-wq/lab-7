import numpy as np,cv2,pickle,math,struct,zlib,json
from scipy import ndimage as nd
from PIL import Image
from mb import MB,pack
import plan
from plan import P as PP
from net import S,PX0
g=pickle.load(open('g.pkl','rb'));E=g['E'];N=g['N'];G=g['G'];D=g['D'];GX0,GZ0=g['X0'],g['Z0'];SEA=-1.6
def gy(x,z):
    return nd.map_coordinates(G,[[(z-GZ0)/D],[(x-GX0)/D]],order=1,mode='nearest')[0]
CH=280.
class World:
    def __init__(s):s.c={}
    def __getitem__(s,k):return s.c.setdefault(k,MB())
def ck(x,z):return (int(math.floor(x/CH)),int(math.floor(z/CH)))
W=World();LN=World() # صلب، خطوط الشارع
OBB=[] # عوائق: مركز، نص، دوران، من-إلى
DECK=[]
# ================= SDF
R=2;ox,oz=-140,-420;nw,nh=(3920+140)//R,(3360+420)//R
F=4 # نص متر للرسم
def rast(cls,skip=True):
    m=np.zeros((nh*F,nw*F),np.uint8)
    for e in E:
        if e['c'] not in cls:continue
        q=e['q'];s=e['s'];t=np.linspace(0,s[-1],max(2,int(s[-1]/2)+1));pts=np.stack([np.interp(t,s,q[:,0]),np.interp(t,s,q[:,1])],1);k=np.ones(len(t),bool)
        for a,b,ty in e['decks']:
            pad=4 if ty=='b' else 0;k&=~((t>a+pad)&(t<b-pad))
        i=0
        while i<len(t):
            if not k[i]:i+=1;continue
            j=i
            while j<len(t) and k[j]:j+=1
            if j-i>1:cv2.polylines(m,[np.int32(np.round((pts[i:j]-[ox,oz])/R*F*16))],False,255,int(round(e['w']/R*F)),cv2.LINE_8,4)
            i=j
    return m
m=rast((1,2,3));k=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(25,25));m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,k)
def sdf(m):
    a=cv2.distanceTransform(255-m,cv2.DIST_L2,5);b=cv2.distanceTransform(m,cv2.DIST_L2,5);d=(a-b)*R/F;return d
SD=sdf(m);DR=sdf(rast((0,)))
sd=cv2.resize(SD,(nw,nh),interpolation=cv2.INTER_AREA);dr=cv2.resize(DR,(nw,nh),interpolation=cv2.INTER_AREA)
gx,gz=np.meshgrid(ox+(np.arange(nw)+.5)*R,oz+(np.arange(nh)+.5)*R)
def smp(a):return nd.map_coordinates(a.astype('f4'),[(gz-GZ0)/g['R']-.5,(gx-GX0)/g['R']-.5],order=1,mode='nearest')
hill=smp(g['hill']);din=smp(g['din']);Lm=smp(g['L'])
# حضرية: داخل المدينة (رصيف)
near=cv2.distanceTransform((sd>14).astype(np.uint8),cv2.DIST_L2,5)*R
city=np.clip(1-hill/.06,0,1)
air=np.zeros((nh,nw),np.uint8);cv2.fillPoly(air,[np.int32([((PP(*p)[0]-ox)/R,(PP(*p)[1]-oz)/R) for p in plan.AIR])],255)
# الشواطئ: رمل من صورة الخريطة
cb=cv2.imread('/home/claude/refs/plan4/clean_base.png');cb=cv2.resize(cb,(1227,800),interpolation=cv2.INTER_AREA)
ph=cv2.remap(cb,(gx/S+PX0).astype('f4'),(gz/S).astype('f4'),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE).astype('f4')
b_,g_,r_=ph[...,0],ph[...,1],ph[...,2];sand=((r_>150)&(r_-b_>38)&(r_>g_)).astype('f4');sand=cv2.morphologyEx(sand,cv2.MORPH_OPEN,np.ones((5,5)));sand=cv2.dilate(sand,np.ones((9,9)));sand=cv2.GaussianBlur(sand,(0,0),4);sand[(din>190)|(Lm<.1)&False]=0
green=((g_>r_*1.02)&(g_>b_*1.18)).astype('f4');green=cv2.GaussianBlur(cv2.medianBlur(green,5),(0,0),3)
green=np.maximum(green*.9,np.clip(hill*8,0,1))
q8=lambda d:np.clip(np.round(d*8+128),0,255).astype(np.uint8)
kind=np.zeros((nh,nw,3),np.uint8);kind[...,0]=q8(sd);kind[...,1]=q8(dr)
# B: 0..84 مدينة/حصو، 85..169 عشب، 170..255 رمل
prt=np.zeros((nh,nw),np.uint8)
for py_ in(((452,512),(545,512),(560,566),(520,570),(452,600)),((528,712),(618,708),(618,745),(528,745)),((545,572),(600,575),(655,640),(660,668),(610,712),(600,660),(548,600)),((800,150),(930,140),(930,178),(905,205),(858,205),(800,205)),((935,372),(962,372),(962,440),(935,440))):cv2.fillPoly(prt,[np.int32([((PP(*p)[0]-ox)/R,(PP(*p)[1]-oz)/R) for p in py_])],255)
B=np.where(prt>0,6,np.where(sand>.45,np.clip(170+sand*85,170,255),np.where(air>0,10,np.clip(np.maximum(green*85,np.where((city>.5)&(sd>15),58,0)),0,85))));kind[...,2]=cv2.GaussianBlur(B.astype('f4'),(0,0),1).astype(np.uint8)
Image.fromarray(kind).save('sdf.webp',lossless=True,method=6)
# لون الأرض البعيد من الصورة
c2=cv2.resize(ph,(nw//3,nh//3),interpolation=cv2.INTER_AREA);out=smp(g['wat']);c2=cv2.GaussianBlur(c2,(0,0),1.2)
Image.fromarray(np.clip(c2[...,::-1],0,255).astype(np.uint8)).save('far.webp',quality=62,method=6)
import os;print('sdf',kind.shape,os.path.getsize('sdf.webp'),'far',os.path.getsize('far.webp'))
np.savez_compressed('sd.npz',sd=sd.astype('f4'),dr=dr.astype('f4'),city=city.astype('f4'),ox=ox,oz=oz,R=R,sand=sand.astype('f4'),din=din.astype('f4'),hill=hill.astype('f4'))
# ================= الرصيف المرفوع
def SDat(x,z,a=sd):return nd.map_coordinates(a,[[(z-oz)/R-.5],[(x-ox)/R-.5]],order=1,mode='nearest')[0]
SDb=cv2.GaussianBlur(SD,(0,0),1.5);nwalk=0
CURB=.15;WLK=3.0
cnt,_=cv2.findContours((SDb<0).astype(np.uint8),cv2.RETR_CCOMP,cv2.CHAIN_APPROX_NONE)
fine=R/F
def grad(p):
    x,y=(p[0]-ox)/fine,(p[1]-oz)/fine;x0=int(np.clip(x,4,SDb.shape[1]-5));y0=int(np.clip(y,4,SDb.shape[0]-5));v=np.array((float(SDb[y0,x0+3]-SDb[y0,x0-3]),float(SDb[y0+3,x0]-SDb[y0-3,x0])));n=np.linalg.norm(v);return v/n if n>1e-6 else v
yard=[] # مداخل الساحات بدون رصيف عالي؟ يبقى واطي
for c in cnt:
    if len(c)<30:continue
    a=cv2.approxPolyDP(c,1.1,True)[:,0].astype(float)*fine+[ox+fine/2,oz+fine/2]
    # نقسم الطويل
    pts=[]
    for i in range(len(a)):
        p,q=a[i],a[(i+1)%len(a)];n=max(1,int(np.linalg.norm(q-p)//40)+1)
        for k in range(n):pts.append(p+(q-p)*k/n)
    pts=np.array(pts);n=len(pts)
    ok=[SDat(*p,city)>.6 and SDat(*p,Lm)>.5 for p in pts];gr=[grad(p) for p in pts];s=np.r_[0,np.cumsum(np.hypot(*(np.roll(pts,-1,0)-pts).T))]
    # المناصف: نعومة الناظم
    gr=[(gr[i-1]+2*gr[i]+gr[(i+1)%n]) for i in range(n)];gr=[v/max(1e-6,np.linalg.norm(v)) for v in gr]
    for i in range(n):
        j=(i+1)%n
        if not(ok[i] and ok[j]):continue
        p,q,u,v=pts[i],pts[j],gr[i],gr[j]
        # الداخل لازم يبقى برّه الشارع الثاني
        w=min(WLK,max(.4,SDat(*(p+u*WLK))),max(.4,SDat(*(q+v*WLK))))
        yp,yq=max(0,gy(*p)),max(0,gy(*q));o=W[ck(*((p+q)/2))]
        A,Bq=(p[0],yp-.2,p[1]),(q[0],yq-.2,q[1]);A1,B1=(p[0],yp+CURB,p[1]),(q[0],yq+CURB,q[1])
        pi,qi=p+u*.22,q+v*.22;pw,qw=p+u*w,q+v*w;A2,B2=(pi[0],yp+CURB,pi[1]),(qi[0],yq+CURB,qi[1]);A3,B3=(pw[0],yp+CURB,pw[1]),(qw[0],yq+CURB,qw[1])
        # الاتجاه: الناظم يطلع للشارع
        UP=(0,1,0);rd=(-u[0],0,-u[1]);inn=(u[0],0,u[1])
        def Q(a_,b_,c_,d_,co,ly,uv,want=UP):o.oq(a_,b_,c_,d_,want,co,ly,uv)
        Q(A,Bq,B1,A1,'9a9d9d','concrete',((s[i],0),(s[i+1],0),(s[i+1],-.35),(s[i],-.35)),rd)
        Q(A1,B1,B2,A2,'c9c9c4','concrete',((s[i],0),(s[i+1],0),(s[i+1],.22),(s[i],.22)))
        Q(A2,B2,B3,A3,'b9b5aa','tile',((p[0],p[1]),(q[0],q[1]),(qw[0],qw[1]),(pw[0],pw[1])))
        A4,B4=(pw[0],yp-.1,pw[1]),(qw[0],yq-.1,qw[1]);Q(A3,B3,B4,A4,'a5a198','concrete',((s[i],0),(s[i+1],0),(s[i+1],.25),(s[i],.25)),inn);nwalk+=1
print('رصيف',nwalk)
# ================= خطوط الشارع
def along(e,t):
    q=e['q'];s=e['s'];x=np.interp(t,s,q[:,0]);z=np.interp(t,s,q[:,1]);y=np.interp(t,s,e['y']);i=min(max(1,np.searchsorted(s,t)),len(s)-1);d=q[i]-q[i-1];d=d/np.linalg.norm(d);return np.array((x,y,z)),np.array((d[0],d[1]))
deg=g['deg'];wmax={}
for e in E:
    for k in'ab':wmax[e[k]]=max(wmax.get(e[k],0),e['w'])
def strip(o,e,t0,t1,off,wd,co,lift=.03):
    a,d=along(e,t0);b,d2=along(e,t1);n,n2=np.array((-d[1],d[0])),np.array((-d2[1],d2[0]))
    f=lambda p,n_,k:(p[0]+n_[0]*k,p[1]+lift,p[2]+n_[1]*k)
    o.oq(f(a,n,off+wd/2),f(b,n2,off+wd/2),f(b,n2,off-wd/2),f(a,n,off-wd/2),(0,1,0),co)
for e in E:
    if e['c']==0:continue
    Lg=e['s'][-1];pa=wmax[e['a']]/2+4.5 if deg[e['a']]>2 else 2;pb=wmax[e['b']]/2+4.5 if deg[e['b']]>2 else 2
    t=pa+3
    while t+3<Lg-pb-3:
        p,_=along(e,t);o=LN[ck(p[0],p[2])]
        if e['c']>=2:
            for q in(-.18,.18):strip(o,e,t,min(t+6,Lg-pb),q,.12,'e8b83a')
            if e['w']>18 and int(t/6)%2==0:
                for q in(-e['w']/4,e['w']/4):strip(o,e,t,t+3.2,q,.13,'e9ebea')
            t+=6
        else:strip(o,e,t,t+3,0,.13,'e9ebea');t+=7.5
    # عبور المشاة
    for nd_,tt in((e['a'],pa),(e['b'],Lg-pb)):
        if deg[nd_]>2 and Lg>42:
            p,d=along(e,tt)
            if SDat(p[0],p[2],city)<.6 or any(a-8<tt<b+8 for a,b,_ in e['decks']):continue
            n=int((e['w']-1.6)/1.1);o=LN[ck(p[0],p[2])]
            for k in range(n):strip(o,e,tt-1.3,tt+1.3,-e['w']/2+1.3+k*1.1,.5,'eceeed')
# ================= الجسور والنفق
def deck(e,a,b,ty):
    n=max(2,int((b-a)/7)+1);ts=np.linspace(a,b,n);fr=[along(e,t) for t in ts];hw=e['w']/2;ln=[]
    # نعومة الاتجاه
    dr_=[fr[i][1] for i in range(n)];nm=[]
    for i in range(n):v=dr_[max(0,i-1)]+dr_[i]+dr_[min(n-1,i+1)];v/=np.linalg.norm(v);nm.append(np.array((-v[1],v[0])))
    pt=lambda i,k,h:(fr[i][0][0]+nm[i][0]*k,fr[i][0][1]+h,fr[i][0][2]+nm[i][1]*k)
    sid=hw+1.7 if ty!='t' else hw+1.2
    DECK.append(dict(w=sid,ty=ty,p=[[float(v) for v in fr[i][0]] for i in range(n)]))
    for i in range(n-1):
        j=i+1;o=W[ck(fr[i][0][0],fr[i][0][2])];s0,s1=ts[i],ts[j]
        o.oq(pt(i,hw,.0),pt(j,hw,.0),pt(j,-hw,.0),pt(i,-hw,.0),(0,1,0),'5a6065','asphalt',((s0,hw),(s1,hw),(s1,-hw),(s0,-hw)))
        for k in(1,-1):
            sdv=(nm[i][0]*k,0,nm[i][1]*k);inv=(-sdv[0],0,-sdv[2]);UV=((s0,0),(s1,0),(s1,1),(s0,1))
            if ty=='t':
                # حايط ثم قوس السقف
                R_=sid;H_=[(R_,0),(R_,3.4)]+[(R_*math.cos(x),3.4+3.6*math.sin(x)) for x in(math.pi/8,math.pi/4,math.pi*3/8,math.pi/2)]
                o.oq(pt(i,k*R_,.15),pt(j,k*R_,.15),pt(j,k*hw,.15),pt(i,k*hw,.15),(0,1,0),'a9a69c','concrete',UV)
                o.oq(pt(i,k*hw,0),pt(j,k*hw,0),pt(j,k*hw,.15),pt(i,k*hw,.15),inv,'9a9d9d','concrete')
                for q in range(len(H_)-1):
                    (r0,h0),(r1,h1)=H_[q],H_[q+1];o.oq(pt(j,k*r0,h0),pt(i,k*r0,h0),pt(i,k*r1,h1),pt(j,k*r1,h1),(inv[0],-.6 if q else 0,inv[2]),'d9d2c0' if q==0 else 'a8a59c','tile' if q==0 else 'concrete',((s1,h0),(s0,h0),(s0,h1),(s1,h1)))
                if i%2==0:
                    o.oq(pt(j,k*2.4,6.4),pt(i,k*2.4,6.4),pt(i,k*1.8,6.45),pt(j,k*1.8,6.45),(0,-1,0),'fff0c8','glow',glow=1)
                continue
            # رصيف وسياج
            o.oq(pt(i,k*sid,.18),pt(j,k*sid,.18),pt(j,k*hw,.18),pt(i,k*hw,.18),(0,1,0),'b9b5aa','tile',((s0,0),(s1,0),(s1,1.7),(s0,1.7)))
            o.oq(pt(j,k*hw,0),pt(i,k*hw,0),pt(i,k*hw,.18),pt(j,k*hw,.18),inv,'9a9d9d','concrete')
            dp=-1.1 if ty=='b' else -max(1.0,fr[i][0][1]+.3) if fr[i][0][1]<2.6 else -1.1
            dq=-1.1 if ty=='b' else -max(1.0,fr[j][0][1]+.3) if fr[j][0][1]<2.6 else -1.1
            o.oq(pt(i,k*sid,dp),pt(j,k*sid,dq),pt(j,k*sid,.18),pt(i,k*sid,.18),sdv,'cfc9ba','concrete',UV)
            for h in(.55,1.05):o.bar(pt(i,k*(sid-.12),h),pt(j,k*(sid-.12),h),.07,'e6e2d6')
            for q in range(3):
                t_=q/3;A=np.array(pt(i,k*(sid-.12),.18));Bz=np.array(pt(j,k*(sid-.12),.18));C_=A+(Bz-A)*t_;o.box(C_[0]-.05,C_[0]+.05,C_[1],C_[1]+.92,C_[2]-.05,C_[2]+.05,'e6e2d6',faces='frlb')
            A,Bz=np.array(pt(i,k*(sid+.05),0)),np.array(pt(j,k*(sid+.05),0));ce=(A+Bz)/2;ln_=np.hypot(Bz[0]-A[0],Bz[2]-A[2]);an=math.atan2(-(Bz[2]-A[2]),Bz[0]-A[0]);OBB.append((ce[0],ce[2],ln_/2,.12,an,min(A[1],Bz[1])-1,max(A[1],Bz[1])+1.05,1))
        if ty!='t':o.oq(pt(i,-sid,-1.1),pt(j,-sid,-1.1),pt(j,sid,-1.1),pt(i,sid,-1.1),(0,-1,0),'a39d8e','concrete')
        if ty=='t':
            for k in(1,-1):
                A,Bz=np.array(pt(i,k*sid,0)),np.array(pt(j,k*sid,0));ce=(A+Bz)/2;OBB.append((ce[0],ce[2],np.hypot(Bz[0]-A[0],Bz[2]-A[2])/2,.3,math.atan2(-(Bz[2]-A[2]),Bz[0]-A[0]),min(A[1],Bz[1])-1,max(A[1],Bz[1])+4,1))
    Lg=b-a
    if ty in'bf':
        st=3 if ty=='b' else 3
        for i in range(2,n-2,st):
            x,y,z=fr[i][0];gr=-6.5 if ty=='b' else 0
            if ty=='f' and (y<3.0 or SDat(x+nm[i][0]*0,z)<0 and False):continue
            for k in(-.62,.62):
                q=pt(i,k*hw,0);o=W[ck(q[0],q[2])]
                if ty=='f' and SDat(q[0],q[2])<.5:continue
                o.cyl(q[0],gr,q[2],.75,.75,y-1.0-gr,8,'b8b2a3','concrete',False)
                if ty=='f':OBB.append((q[0],q[2],.6,.6,0,0,y-1,1))
    if ty=='b' and Lg>120 and e['w']>=17:
        # قوسين حديد وحبال
        for k in(1,-1):
            pr=None
            for i in range(2,n-2):
                f=(i-2)/(n-5);h=1.+15*4*f*(1-f)*(1 if Lg>150 else .8);q=pt(i,k*(sid+.35),h);o=W[ck(q[0],q[2])]
                if pr is not None:o.bar(pr,q,.75,'c65a3a','plain')
                if h>2.5:o.bar(q,pt(i,k*(sid+.35),.1),.10,'d8d4ca')
                pr=q
        for i in range(5,n-5,3):
            f=(i-2)/(n-5);h=1.+15*4*f*(1-f)
            if h>7.5:q,q2=pt(i,sid+.35,h),pt(i,-sid-.35,h);W[ck(q[0],q[2])].bar(q,q2,.45,'c65a3a')
    if ty=='t':
        for i,sg in((0,1),(n-1,-1)):
            # واجهة البوابة
            x,y,z=fr[i][0];d=dr_[i]*sg;an=math.atan2(-d[0],-d[1]);o=W[ck(x,z)];o.xf(x,y,z,an);Hh=13.5;WW=24
            ar=[(sid,0),(sid,3.4)]+[(sid*math.cos(x_),3.4+3.6*math.sin(x_)) for x_ in np.linspace(math.pi/10,math.pi/2,5)]
            for k in(1,-1):
                for q in range(len(ar)-1):
                    (r0,h0),(r1,h1)=ar[q],ar[q+1];v=((k*r0,h0,0),(k*WW,h0,0),(k*WW,h1,0),(k*r1,h1,0));o.oq(*v,(0,0,1),'c9b994','stone',tuple((a_[0],-a_[1]) for a_ in v))
                    v=((k*r0,h0,.02),(k*(r0+.8),h0,.02),(k*(r1+.8 if q<len(ar)-2 else .0),h1+(.0 if q<len(ar)-2 else .8),.02),(k*r1,h1,.02));o.oq(*v,(0,0,1),'f0e6cf','concrete')
            o.box(-WW,WW,7.0,Hh,-1.2,0,'c9b994','stone','ftrl');o.box(-WW-.3,WW+.3,Hh,Hh+.6,-1.4,.3,'e9dcc0','concrete')
            o.xf()
for e in E:
    for a,b,ty in e['decks']:deck(e,a,b,ty)
TUN=[(d['p'][0],d['p'][-1],d['w']) for d in DECK if d['ty']=='t']
pickle.dump(dict(W=W.c,LN=LN.c,OBB=OBB,DECK=DECK,TUN=TUN),open('w1.pkl','wb'))
print('جسور',[(d['ty'],len(d['p'])) for d in DECK]);print('مثلثات',sum(len(o.p) for o in W.c.values())//3,sum(len(o.p) for o in LN.c.values())//3)
