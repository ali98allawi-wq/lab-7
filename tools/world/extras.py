import numpy as np,pickle,math,random
from kit import KB,tree,plant,bloom,win,facade,body,stairs
from mb import MB
import plan
from plan import P as PP
from net import S,PX0
W={};OBB=[];SURF=[];TR=[];PL=[]
R=random.Random(4)
def ck(x,z):return (int(math.floor(x/280)),int(math.floor(z/280)))
def at(x,z):return W.setdefault(ck(x,z),KB())
def col(cx,cz,hx,hz,an,y0,y1,k=0):OBB.append((cx,cz,hx,hz,an,y0,y1,k))
def surf(cx,cz,hx,hz,an,y,y2=None):SURF.append((cx,cz,hx,hz,an,y,y if y2 is None else y2))
def bench(o,x,z,an):
    M=o.M;o.xf(x,.16,z,an);o.box(-1.3,1.3,.38,.46,-.3,.3,'8a5430','wood','frltbB');o.box(-1.3,1.3,.6,1.0,-.34,-.28,'8a5430','wood');[o.box(e-.05,e+.05,0,.4,-.3,.28,'4b555b') for e in(-1,1)];o.M=M;col(x,z,1.3,.35,an,0,.6)
def fountain(o,x,z,r):
    o.cyl(x,.1,z,r+.5,r+.4,.75,20,'e2d6be','stone',False);o.cyl(x,.1,z,r,r,.62,20,'4fb0c4','glass');o.cyl(x,.7,z,.9,.5,1.1,10,'e2d6be','stone');o.cyl(x,1.8,z,1.7,1.9,.3,14,'e2d6be','stone');o.cyl(x,2.1,z,.35,.25,.9,8,'e2d6be','stone');col(x,z,r*.9,r*.9,0,0,.9)
# ---- متنزهات
def park(x0,z0,x1,z1,i):
    cx,cz=(x0+x1)/2,(z0+z1)/2;o=at(cx,cz);w,d=x1-x0,z1-z0;pw=3.2
    o.box(x0,x1,-.3,.10,z0,z1,'c9c2b2','tile','frltb');surf(cx,cz,w/2,d/2,0,.12)
    nx=2 if w>45 else 1;nz=max(1,int(round(d/45)));gw=(w-pw*(nx+1))/nx;gd=(d-pw*(nz+1))/nz
    for a in range(nx):
        for b in range(nz):
            X=x0+pw+a*(gw+pw);Z=z0+pw+b*(gd+pw);o.box(X,X+gw,.0,.2,Z,Z+gd,'74a052','grass','frltb')
            for q in range(max(3,int(gw*gd/130))):
                px,pz=R.uniform(X+2,X+gw-2),R.uniform(Z+2,Z+gd-2)
                if math.hypot(px-cx,pz-cz)>9:(PL if R.random()<.3 else TR).append((px,.15,pz,R.uniform(.85,1.35)))
            bloom(o,X+1,X+min(gw-1,7),Z+.8,Z+2,['d8364a','f2c230','ffffff'],14);bench(o,X+gw/2,Z-.9 if b else Z+gd+.9,0 if not b else math.pi)
    if min(w,d)>50:o.box(cx-9,cx+9,.1,.22,cz-9,cz+9,'d8cfba','tile','frltb');fountain(o,cx,cz,4.5)
for i,p in enumerate(plan.PARKS):
    a,b=PP(p[0],p[1]),PP(p[2],p[3]);park(a[0],a[1],b[0],b[1],i)
rx,rz=PP(*plan.ROUND[:2]);o=at(rx,rz);RR=plan.ROUND[2]*S
def disc(o,x,z,r,y,c,ly,k=40,r0=0):
    for i in range(k):
        a,b=2*math.pi*i/k,2*math.pi*(i+1)/k;q=((x+math.sin(a)*r,y,z+math.cos(a)*r),(x+math.sin(b)*r,y,z+math.cos(b)*r),(x+math.sin(b)*r0,y,z+math.cos(b)*r0),(x+math.sin(a)*r0,y,z+math.cos(a)*r0));o.oq(*q,(0,1,0),c,ly,tuple((v[0],v[2]) for v in q))
disc(o,rx,rz,RR,.1,'74a052','grass');disc(o,rx,rz,14,.14,'d8cfba','tile');disc(o,rx,rz,RR*.66+2,.13,'cfc6b4','tile',40,RR*.66-2)
for i in range(8):
    a=i*math.pi/4;d=(math.sin(a),math.cos(a));n=(d[1],-d[0]);q=[(rx+d[0]*r+n[0]*k,.12,rz+d[1]*r+n[1]*k) for r,k in((13,1.6),(RR,1.6),(RR,-1.6),(13,-1.6))];o.oq(*q,(0,1,0),'cfc6b4','tile',tuple((v[0],v[2]) for v in q));bench(o,rx+math.sin(a+.4)*17,rz+math.cos(a+.4)*17,a+.4+math.pi)
fountain(o,rx,rz,7)
for i in range(70):
    a,r=R.uniform(0,6.28),R.uniform(20,RR-3)
    if abs(r-RR*.66)>3.5 and abs(((a+.3926)%(math.pi/4))-.3926)*r>3:(PL if R.random()<.35 else TR).append((rx+math.sin(a)*r,.05,rz+math.cos(a)*r,R.uniform(.9,1.4)))
# ---- المطار
def seg(o,a,b,w,y,c,ly='asphalt'):
    a,b=np.array(a),np.array(b);L=np.hypot(*(b-a));d=(b-a)/L;n=np.array((-d[1],d[0]));k=max(1,int(L/70))
    for i in range(k):
        p,q=a+d*L*i/k,a+d*L*(i+1)/k;v=[(p[0]+n[0]*w/2,y,p[1]+n[1]*w/2),(q[0]+n[0]*w/2,y,q[1]+n[1]*w/2),(q[0]-n[0]*w/2,y,q[1]-n[1]*w/2),(p[0]-n[0]*w/2,y,p[1]-n[1]*w/2)];at(*(p+q)/2).oq(*v,(0,1,0),c,ly,((0,L*i/k),(0,L*(i+1)/k),(w,L*(i+1)/k),(w,L*i/k)))
A,B=PP(*plan.RUN[0]),PP(*plan.RUN[1]);A,B=np.array(A),np.array(B);d=(B-A)/np.hypot(*(B-A));n=np.array((-d[1],d[0]));Lr=np.hypot(*(B-A));wr=plan.RUN[2]*S
seg(None,A,B,wr,.05,'50565a')
for t in np.arange(30,Lr-30,34):seg(None,A+d*t,A+d*(t+18),.9,.075,'eef0ef','plain')
for e in(-1,1):seg(None,A+n*e*(wr/2-1.2),B+n*e*(wr/2-1.2),.5,.075,'eef0ef','plain')
for t in(12,Lr-30):
    for k in range(-5,6):
        if k:seg(None,A+d*t+n*k*3.4,A+d*(t+18)+n*k*3.4,1.5,.075,'eef0ef','plain')
T0,T1=A+d*60-n*62,B-d*90-n*62;seg(None,T0,T1,16,.05,'5b6165')
for t in(.0,.33,.66,1.):p=T0+(T1-T0)*t;seg(None,p,p+n*62,14,.045,'5b6165')
seg(None,T0-n*0,T1,.35,.075,'e8b83a','plain')
an=math.atan2(-n[0],-n[1])
def bld(k_w,k_d,h,x,z,a,c,ly='metal',arch=False,doorw=0,name=''):
    o=at(x,z);o.xf(x,0,z,a);w,D=k_w/2,k_d
    if arch:
        K=10;P=[(-w*math.cos(math.pi*i/K),h*.45+h*.55*math.sin(math.pi*i/K)) for i in range(K+1)];o.box(-w,w,0,h*.45,-D,0,c,ly,'rl')
        for i in range(K):
            (x0,y0),(x1,y1)=P[i],P[i+1];o.oq((x0,y0,0),(x1,y1,0),(x1,y1,-D),(x0,y0,-D),(x0+x1,1,0),c,'metal',((i*2.,0),(i*2.+2,0),(i*2.+2,D),(i*2.,D)))
            for zz,s_ in((0,1),(-D,-1)):o.oq((x0,h*.45,zz),(x1,h*.45,zz),(x1,y1,zz),(x0,y0,zz),(0,0,s_),'dfe3e5','metal',((x0,0),(x1,0),(x1,-y1),(x0,-y0)))
        o.box(-w*.86,w*.86,0,h*.62,0,.15,'6f8794','metal');o.box(-w,w,0,h*.45,-D,0,c,ly,'fb')
    else:o.box(-w,w,0,h,-D,0,c,ly,'frlb');o.box(-w-.4,w+.4,h,h+.6,-D-.4,.4,'8d979d','metal','frltb')
    if name:
        o.box(-8,8,h-2.6,h-.4,.1,.35,'17405a')
    o.xf();cx=x-math.sin(a)*D/2;cz=z-math.cos(a)*D/2;col(cx,cz,w,D/2,a,0,h)
c0=(T0+T1)/2
for i,t in enumerate((-260,-190,-120)):p=c0+d*t-n*70;bld(52,44,15,p[0],p[1],an+math.pi,'c3ccd1',arch=True)
# صالة المطار
p=c0+d*30-n*78;o=at(*p);o.xf(p[0],0,p[1],an+math.pi);WW=120
o.box(-WW/2,WW/2,0,9,-34,0,'e9ebea','plaster','rlb');facade(o,-WW/2,WW/2,0,9,0,'e9ebea','plaster',[(-WW/2+2+i*14.6,-WW/2+15.6+i*14.6,.3,7.6) for i in range(8)],.4)
for i in range(8):win(o,-WW/2+2+i*14.6,-WW/2+15.6+i*14.6,.3,7.6,0,'c9ced1',4,cur=False,dep=.4)
for i in range(12):
    x0,x1=-WW/2-3+i*10.5,-WW/2-3+(i+1)*10.5;y=lambda x:9.2+3.4*math.cos(x/WW*2.6);o.oq((x0,y(x0),4),(x1,y(x1),4),(x1,y(x1),-37),(x0,y(x0),-37),(0,1,0),'cfd6da','metal');o.oq((x0,y(x0)-.6,4),(x1,y(x1)-.6,4),(x1,y(x1),4),(x0,y(x0),4),(0,0,1),'b9c1c6');o.oq((x0,y(x0)-.6,4),(x1,y(x1)-.6,4),(x1,y(x1)-.6,-37),(x0,y(x0)-.6,-37),(0,-1,0),'dfe3e5')
    o.oq((x0,8.6,0),(x1,8.6,0),(x1,y(x1)-.6,0),(x0,y(x0)-.6,0),(0,0,1),'8fb0bd','glass')
o.xf();col(p[0]+math.sin(an)*17,p[1]+math.cos(an)*17,WW/2,17,an,0,10)
# برج المراقبة
q=c0+d*125-n*92;o=at(*q);o.cyl(q[0],0,q[1],3.4,2.6,26,12,'e4e1d8','concrete',False);o.cyl(q[0],26,q[1],3,5.4,2.4,12,'d5d2c8','concrete');o.cyl(q[0],28.4,q[1],5.2,5.8,3.4,12,'33464f','glass');o.cyl(q[0],31.8,q[1],6.3,5.6,.8,12,'e4e1d8');o.bar((q[0],32.6,q[1]),(q[0],40,q[1]),.18,'b33333');col(*q,3,3,0,0,26)
# طيارات واگفة
def plane(x,z,a,c):
    o=at(x,z);o.xf(x,0,z,a);W_='f3f4f2'
    o.cyl(0,0,0,.01,.01,.01,3,W_)
    N=10;prof=[(-19,.35,4.2),(-15,1.1,3.7),(-10,1.8,3.3),(8,1.9,3.2),(13,1.75,3.1),(16,1.2,2.9),(18.4,.15,2.7)]
    for (z0,r0,y0),(z1,r1,y1) in zip(prof,prof[1:]):
        for i in range(N):
            p,q_=2*math.pi*i/N,2*math.pi*(i+1)/N;v=[(math.sin(p)*r0,y0+math.cos(p)*r0,z0),(math.sin(q_)*r0,y0+math.cos(q_)*r0,z0),(math.sin(q_)*r1,y1+math.cos(q_)*r1,z1),(math.sin(p)*r1,y1+math.cos(p)*r1,z1)];o.oq(*v,(math.sin((p+q_)/2),math.cos((p+q_)/2),0),W_ if math.cos((p+q_)/2)>-.5 else 'c9cfd2')
    for s in(1,-1):
        for (a0,a1,y0,y1,rz0,rz1,tz0,tz1) in((1.6,17,2.5,3.6,4.5,-2.2,-3.5,-5.8),(.4,6.5,4.6,5.0,-14.2,-17.4,-17.2,-19)):
            up=[(s*a0,y0+.25,rz0),(s*a1,y1+.1,tz0),(s*a1,y1+.1,tz1),(s*a0,y0+.25,rz1)];o.oq(*up,(0,1,0),'dfe3e5');o.oq(*[(v[0],v[1]-.35,v[2]) for v in up],(0,-1,0),'b9c1c6');o.oq(up[0],up[1],(up[1][0],up[1][1]-.35,up[1][2]),(up[0][0],up[0][1]-.35,up[0][2]),(0,0,1),'cfd5d8')
        o.cyl(s*6,1.3,1.2,.01,.01,.01,3,W_)
        for i in range(8):p,q_=2*math.pi*i/8,2*math.pi*(i+1)/8;o.oq((s*6+math.sin(p)*.9,1.7+math.cos(p)*.9,3.4),(s*6+math.sin(q_)*.9,1.7+math.cos(q_)*.9,3.4),(s*6+math.sin(q_)*.6,1.8+math.cos(q_)*.6,-.6),(s*6+math.sin(p)*.6,1.8+math.cos(p)*.6,-.6),(math.sin((p+q_)/2),math.cos((p+q_)/2),0),c);o.tri((s*6,1.7,3.35),(s*6+math.sin(q_)*.85,1.7+math.cos(q_)*.85,3.35),(s*6+math.sin(p)*.85,1.7+math.cos(p)*.85,3.35),'2a2f33')
        o.box(s*2.2-.2,s*2.2+.2,0,1.9,-2,-1.4,'3a3f42');o.oq((s*1.93,3.6,12.4),(s*1.93,3.6,-9),(s*1.9,4.0,-9),(s*1.9,4.0,12.4),(s,0,0),'2b3a44')
    for s in(1,-1):o.oq((.12*s,5.2,-13.5),(.12*s,5.2,-18.6),(.12*s,10.4,-20.2),(.12*s,10.4,-18.2),(s,0,0),c)
    o.oq((-.12,5.2,-13.5),(.12,5.2,-13.5),(.12,10.4,-18.2),(-.12,10.4,-18.2),(0,0,1),c);o.box(-.15,.15,0,1.9,11.8,12.2,'3a3f42');o.oq((-1.0,3.5,15.6),(1.0,3.5,15.6),(.7,4.0,14.6),(-.7,4.0,14.6),(0,.5,1),'1f2c34');o.xf();col(x,z,1.9,18,a,0,5);col(x+math.sin(a)*1,z+math.cos(a)*1,16,2.2,a,2.2,3.6)
for i,(t,c) in enumerate(((-10,'c0392b'),(35,'1f6fa8'),(75,'1f8a55'))):p=c0+d*t-n*36;plane(p[0],p[1],an+math.pi,c)
p=A+d*230;plane(p[0],p[1],math.atan2(d[0],d[1]),'e0a92e')
# ---- أرصفة
CR=[]
for i,(a,b,hx,hz,deg) in enumerate(plan.QUAY):
    x,z=PP(a,b);hx*=S;hz*=S;aa=math.radians(-deg);o=at(x,z);o.xf(x,0,z,aa);o.box(-hx,hx,-6,.05,-hz,hz,'b3aea2','concrete','frltb');o.box(-hx,hx,.05,.2,-hz,-hz+.35,'d9b23a',faces='frltb');o.box(-hx,hx,.05,.2,hz-.35,hz,'d9b23a',faces='frltb')
    n_=int(hx*2/14)
    for k in range(1,n_):
        for e in(-1,1):o.cyl(-hx+k*hx*2/n_,.05,e*(hz-.9),.22,.18,.4,7,'2b2f33');o.box(-hx+k*hx*2/n_-.3,-hx+k*hx*2/n_+.3,-1.4,-.1,min(e*hz,e*(hz+.35)),max(e*hz,e*(hz+.35)),'1a1c1e')
    o.xf();surf(x,z,hx,hz,aa,.05)
COL=['b5402f','2b6c8f','3f7f57','d08a35','7a8186','8f3f5f','c9c4b6','3a5a7a']
def cont(x,y,z,a,c):
    o=at(x,z);o.xf(x,y,z,a);o.box(-3.03,3.03,0,2.6,-1.22,1.22,c,'metal','frltb')
    for sx in(-1,1):
        for sz in(-1,1):o.box(sx*3.03-.1,sx*3.03+.1,0,2.62,sz*1.22-.08,sz*1.22+.08,c)
    o.xf()
def yard(cx,cz,nx,nz,a=0):
    c,s=math.cos(a),math.sin(a)
    for i in range(nx):
        for j in range(nz):
            if R.random()<.14:continue
            u,v=(i-(nx-1)/2)*6.6,(j-(nz-1)/2)*(2.6 if j%4<3 else 2.6)+ (j//3)*5;x,z=cx+u*c+v*s,cz-u*s+v*c;h=R.choice([1,1,2,2,3])
            for k in range(h):cont(x,.05+k*2.61,z,a,R.choice(COL))
            col(x,z,3.03,1.22,a,0,.05+h*2.61)
for (px,py),(nx,nz) in zip(((562,727),(545,724),(486,529),(884,178)),((4,6),(3,5),(9,3),(4,5))):x,z=PP(px,py);yard(x,z,nx,nz)
def gantry(x,z,a):
    o=at(x,z);o.xf(x,.05,z,a);Y='e0a92e'
    for sx in(-7,7):
        for sz in(-6,6):o.box(sx-.5,sx+.5,0,22,sz-.5,sz+.5,Y,faces='frlb');o.box(sx-.9,sx+.9,0,1.2,sz-1.2,sz+1.2,'2b2f33')
        o.box(sx-.4,sx+.4,9,10,-6,6,Y);o.bar((sx,1,-6),(sx,9,6),.35,Y);o.bar((sx,10,6),(sx,21,-6),.35,Y)
    for sx in(-3.2,3.2):o.box(sx-.45,sx+.45,22,23.4,-18,34,Y);o.bar((sx,30,-2),(sx,23.4,30),.16,'c9ced1');o.bar((sx,30,-2),(sx,23.4,-16),.16,'c9ced1');o.box(sx-.35,sx+.35,23,30.4,-2.4,-1.6,Y)
    o.box(-7.5,7.5,21,22.2,-6.6,-5.4,Y);o.box(-7.5,7.5,21,22.2,5.4,6.6,Y);o.box(-2.4,2.4,19.6,21.8,12,15,'e8eaea');o.box(-2.2,2.2,20,21,14.98,15.02,'33464f','glass','f');o.box(-3.6,3.6,30,30.6,-2.5,-1.5,Y);[o.bar((e,19.6,18),(e,9,18),.06,'1a1c1e') for e in(-1.5,1.5)];o.box(-3,3,8.6,9,16.8,19.2,Y);o.xf()
    c,s=math.cos(a),math.sin(a)
    for sx in(-7,7):
        for sz in(-6,6):col(x+sx*c+sz*s,z-sx*s+sz*c,.9,1.2,a,0,22)
for px,py,a in((545,699,-math.pi/2),(545,711,-math.pi/2),(868.5,181,-math.pi/2),(868.5,190,-math.pi/2)):x,z=PP(px,py);gantry(x,z,a)
# مسطبة الشاطئ الغربي خشب
for a,b,hx,hz,deg in plan.PIER:
    x,z=PP(a,b);hx*=S;hz*=S;o=at(x,z);o.box(x-hx,x+hx,-.1,.25,z-hz,z+hz,'a57f52','wood','frltb');surf(x,z,hx,hz,0,.25)
    for k in range(int(hx/4)):
        for e in(-1,1):o.cyl(x-hx+4+k*8,-6,z+e*(hz-.5),.3,.3,6,6,'6b513a','wood',False)
    for e in(-1,1):
        for h in(.75,1.2):o.bar((x-hx,h,z+e*(hz-.15)),(x+hx,h,z+e*(hz-.15)),.09,'8a6238')
        for k in range(int(hx*2/3)):X=x-hx+k*3;o.box(X-.07,X+.07,.25,1.25,z+e*(hz-.15)-.07,z+e*(hz-.15)+.07,'8a6238')
        col(x,z+e*(hz-.1),hx,.12,0,-1,1.2,1)
    for k,(u,c) in enumerate(((-14,'c65a3a'),(6,'2a8f93'),(24,'e0b23c'))):
        o.box(x+u-3,x+u+3,.25,3.0,z-hz+.6,z-hz+4,'efe6d4','plaster');o.box(x+u-2.6,x+u+2.6,1.3,2.5,z-hz+4,z-hz+4.02,'33464f','glass','f')
        for i in range(6):o.oq((x+u-3+i,3.3,z-hz+4),(x+u-2+i,3.3,z-hz+4),(x+u-2+i,2.6,z-hz+5.6),(x+u-3+i,2.6,z-hz+5.6),(0,1,1),c if i%2 else 'f4f1e8')
        o.box(x+u-3.2,x+u+3.2,3.0,3.4,z-hz+.4,z-hz+4.1,c);col(x+u,z-hz+2.3,3,1.7,0,0,3.3)
# مظلات وكراسي الشاطئ
import json
pickle.dump(dict(W=W,OBB=OBB,SURF=SURF,TREE=TR,PALM=PL),open('w2.pkl','wb'));print('مثلثات',sum(len(o.p) for o in W.values())//3,len(OBB),len(SURF),len(TR),len(PL))
