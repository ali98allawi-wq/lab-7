# أشكال البنايات: كل شكل دالة(o, L) بأصل بنص الواجهة، الواجهة على z=0 والبناية لورا (-z)، الحديقة لگدام (+z)
import math,random,numpy as np
from mb import MB,col as mbcol
TINT=1
class KB(MB):
    """tint: الأجزاء الي تتلون حسب النسخة"""
    def __init__(s,lite=False):super().__init__();s.t=[];s.lite=lite;s.R=random.Random(5)
    def tri(s,*a,**k):
        n=len(s.p);tn=k.pop('tint',0);super().tri(*a,**k);s.t+= [s.tn if hasattr(s,'tn') else 0]*(len(s.p)-n)
    tn=0
    def wall(s):s.tn=1
    def norm(s):s.tn=0
    def arrays(s):
        import numpy as np
        a=np.concatenate([np.round(np.array(s.p,'f4').reshape(-1,3)*256)/256,np.round(np.array(s.n,'f4').reshape(-1,3)*64)/64,np.round(np.array(s.c,'f4').reshape(-1,4)*255)/255,np.round(np.array(s.u,'f4').reshape(-1,2)*256)/256,np.array(s.l,'f4')[:,None],np.array(s.t,'f4')[:,None]],1).astype('<f4')+0.
        v,i=np.unique(a.view(np.dtype((np.void,a.shape[1]*4))).ravel(),return_inverse=True);return np.frombuffer(v.tobytes(),'<f4').reshape(-1,14),i.ravel().astype('<i4')
WH='ece6da';IR='2b2f33';GLS='33464f'
def facade(o,x0,x1,y0,y1,z,co,ly,ops,dep=.16):
    ys=sorted({y0,y1,*[q[2] for q in ops],*[q[3] for q in ops]});o.wall()
    for a,b in zip(ys,ys[1:]):
        if b-a<1e-6 or a<y0-1e-6 or b>y1+1e-6:continue
        x=x0
        for c,d in sorted((q[0],q[1]) for q in ops if q[2]<=a+1e-6 and q[3]>=b-1e-6)+[(x1,x1)]:
            if c>x+1e-6:o.quad((x,a,z),(c,a,z),(c,b,z),(x,b,z),co,ly,((x,-a),(c,-a),(c,-b),(x,-b)))
            x=max(x,d)
    if not o.lite:
        for a,b,c,d in[q[:4] for q in ops]:
            w=z-dep
            o.quad((a,c,z),(a,c,w),(a,d,w),(a,d,z),co,ly,((0,-c),(dep,-c),(dep,-d),(0,-d)));o.quad((b,c,w),(b,c,z),(b,d,z),(b,d,w),co,ly,((0,-c),(dep,-c),(dep,-d),(0,-d)))
            o.quad((a,d,w),(b,d,w),(b,d,z),(a,d,z),co,ly);o.quad((a,c,z),(b,c,z),(b,c,w),(a,c,w),co,ly)
    o.norm()
def shade(c,k):c=mbcol(c);return tuple(min(1,v*k) for v in c)
def roofsurf(o,x0,x1,z0,z1,y,c):
    """سطح بعمق: غامق يم الحواف، مزاريب، ولبادات مشي"""
    if o.lite:o.box(x0,x1,y-.01,y,z0,z1,c,'roof','t');return
    def ring(a,b,k):
        X0,X1,Z0,Z1=x0+a,x1-a,z0+a,z1-a;x_,X_,z_,Z_=x0+b,x1-b,z0+b,z1-b;q=shade(c,k)
        for r in((X0,X1,Z_,Z1),(X0,X1,Z0,z_),(X0,x_,z_,Z_),(X_,X1,z_,Z_)):o.box(r[0],r[1],y-.01,y,r[2],r[3],q,'roof','t')
    ring(0,.32,.50);ring(.32,.62,.68);ring(.62,1.1,.86);o.box(x0+1.1,x1-1.1,y-.01,y,z0+1.1,z1-1.1,c,'roof','t')
    n=int((x1-x0-3)/2.6)
    for i in range(n):
        a=x0+1.7+i*(x1-x0-3.4)/max(1,n-1) if n>1 else (x0+x1)/2
        if i%2==0:o.box(a-.28,a+.28,y,y+.05,z0+1.6,z0+2.2,shade(c,1.18),'tile','frlt')
    for a in(x0+.75,x1-.75):o.cyl(a,y,z1-.75,.13,.13,.03,7,'4a4d50','metal')
    o.bar((x0+.45,y+.07,z0+.6),(x0+.45,y+.07,z1-.5),.07,'8b8f92','metal')
def body(o,x0,x1,y0,y1,z0,z1,co,ly,roof='b9b1a2'):
    o.bod=getattr(o,'bod',[])+[(x0,x1,z0,z1,y1)]
    o.wall();o.box(x0,x1,y0,y1,z0,z1,co,ly,'rlb');o.norm();o.box(x0,x1,y1-.01,y1,z0,z1,roof,'roof','t')
    if y1-y0<3.2 or ly=='metal':return
    # شبابيك الظهر والجوانب
    y=y0+1.3 if y0<1 else y0+.9
    while y+1.3<y1-.3:
        n=max(1,int((x1-x0)/2.9))
        for i in range(n):
            c=x0+(x1-x0)*(i+.5)/n;w=.62;Z=z0-.012;o.quad((c+w,y,Z),(c-w,y,Z),(c-w,y+1.3,Z),(c+w,y+1.3,Z),GLS,'glass',((-c-w,-y),(-c+w,-y),(-c+w,-y-1.3),(-c-w,-y-1.3)))
            if not o.lite:o.box(c-w-.08,c+w+.08,y-.1,y,z0-.12,z0,WH,faces='brltB');o.box(c-.03,c+.03,y,y+1.3,z0-.03,z0,WH,faces='brl')
        m=max(1,int((z1-z0)/4.2))
        for i in range(m):
            c=z0+(z1-z0)*(i+.5)/m;w=.5
            for sg,X in((1,x1+.012),(-1,x0-.012)):o.oq((X,y,c-w),(X,y,c+w),(X,y+1.2,c+w),(X,y+1.2,c-w),(sg,0,0),GLS,'glass',((0,-y),(1,-y),(1,-y-1.2),(0,-y-1.2)))
        y+=3.1
def win(o,x0,x1,y0,y1,z,fr='e9e6df',nx=2,sill=None,bars=None,cur=True,dep=.16):
    if o.lite:o.quad((x0,y0,z+.01),(x1,y0,z+.01),(x1,y1,z+.01),(x0,y1,z+.01),GLS,'glass',((x0,-y0),(x1,-y0),(x1,-y1),(x0,-y1)));return
    w=z-dep;o.quad((x0,y0,w),(x1,y0,w),(x1,y1,w),(x0,y1,w),GLS,'glass',((x0,-y0),(x1,-y0),(x1,-y1),(x0,-y1)));t=.05
    if cur and o.R.random()<.6:
        k=(x1-x0)*o.R.uniform(.2,.42);c=o.R.choice(['8d7f6b','6f7a80','94887a','7d5d52']);o.quad((x0,y0,w+.006),(x0+k,y0,w+.006),(x0+k,y1,w+.006),(x0,y1,w+.006),c)
    o.box(x0,x1,y0,y0+t,w,w+.07,fr,faces='ft');o.box(x0,x1,y1-t,y1,w,w+.07,fr,faces='fB')
    for i in range(nx+1):
        x=x0+(x1-x0)*i/nx;a,b=x-t/2,x+t/2
        if i==0:a,b=x0,x0+t
        if i==nx:a,b=x1-t,x1
        o.box(a,b,y0,y1,w,w+.07,fr,faces='frl')
    if sill:o.box(x0-.1,x1+.1,y0-.09,y0,z,z+.11,sill,faces='frltB')
    if bars:
        n=int((x1-x0)/.2)
        for i in range(1,n):x=x0+i*(x1-x0)/n;o.box(x-.012,x+.012,y0,y1,z-.03,z-.01,bars,faces='frl')
        for q in(.3,.7):o.box(x0,x1,y0+(y1-y0)*q-.015,y0+(y1-y0)*q+.015,z-.035,z-.005,bars,faces='ft')
def door(o,x0,x1,y0,y1,z,c='6a4326',two=False,dep=.14):
    w=z-dep if not o.lite else z+.01;o.quad((x0,y0,w),(x1,y0,w),(x1,y1,w),(x0,y1,w),c,'wood',((x0,-y0),(x1,-y0),(x1,-y1),(x0,-y1)))
    if o.lite:return
    f='%02x%02x%02x'%tuple(int(int(c[i:i+2],16)*.7) for i in(0,2,4))
    o.box(x0,x0+.07,y0,y1,w,w+.08,f,faces='fr');o.box(x1-.07,x1,y0,y1,w,w+.08,f,faces='fl');o.box(x0,x1,y1-.07,y1,w,w+.08,f,faces='fB')
    if two:o.box((x0+x1)/2-.03,(x0+x1)/2+.03,y0,y1,w,w+.05,f,faces='frl')
    o.box(x1-.22,x1-.17,y0+.95,y0+1.15,w,w+.07,'d8b45a',faces='frlt')
def archpts(x0,x1,y0,y1,kind,k):
    r=(x1-x0)/2;cx=(x0+x1)/2;f=1.25 if kind==2 else 1.;s=y1-r*f;p=[(x0,y0),(x1,y0),(x1,s)]
    for i in range(1,k):
        a=math.pi*i/k;p.append((cx+r*math.cos(a),s+r*f*(math.sin(a)**(.8 if kind==2 else 1))))
    p.append((x0,s));return p
def archf(o,x0,x1,y0,y1,z,co,ly='plain',kind=1,k=8):
    if o.lite:k=4
    p=archpts(x0,x1,y0,y1,kind,k)
    for i in range(1,len(p)-1):o.tri((*p[0],z),(*p[i],z),(*p[i+1],z),co,ly,tuple((q[0],-q[1]) for q in(p[0],p[i],p[i+1])))
def archwin(o,x0,x1,y0,y1,z,ring='f3ead6',kind=1,t=.16):
    if o.lite:archf(o,x0,x1,y0,y1,z+.02,GLS,'glass',kind);return
    # حلقة بارزة
    A=archpts(x0-t,x1+t,y0,y1+t*(1.4 if kind==2 else 1),kind,8);B=archpts(x0,x1,y0,y1,kind,8);zz=z+.08;n=len(A)
    for i in range(1,n):
        j=(i+1)%n
        if i==0:continue
        o.quad((*B[i],zz),(*A[i],zz),(*A[j],zz),(*B[j],zz),ring);o.quad((*A[i],zz),(*A[i],z),(*A[j],z),(*A[j],zz),ring)
        o.quad((*B[i],z),(*B[i],zz),(*B[j],zz),(*B[j],z),ring)
    archf(o,x0,x1,y0,y1,z+.012,GLS,'glass',kind);cx=(x0+x1)/2;r=(x1-x0)/2
    o.box(cx-.025,cx+.025,y0,y1-.02,z+.012,z+.05,ring,faces='frl');o.box(x0,x1,y1-r-.03,y1-r+.02,z+.012,z+.05,ring,faces='ftB');o.box(x0-t-.05,x1+t+.05,y0-.12,y0,z,z+.16,ring,faces='frltB')
def parapet(o,x0,x1,z0,z1,y,co,ly,h=.9,cap='e6dcc8',t=.2):
    o.par=getattr(o,'par',[])+[(x0,x1,z0,z1,y,h)]
    o.wall()
    o.box(x0,x1,y,y+h,z1-t,z1,co,ly,'fb');o.box(x0,x1,y,y+h,z0,z0+t,co,ly,'fb');o.box(x0,x0+t,y,y+h,z0,z1,co,ly,'rl');o.box(x1-t,x1,y,y+h,z0,z1,co,ly,'rl');o.norm()
    e=.05
    for a in((x0-e,x1+e,z1-t-e,z1+e),(x0-e,x1+e,z0-e,z0+t+e),(x0-e,x0+t+e,z0+t+e,z1-t-e),(x1-t-e,x1+e,z0+t+e,z1-t-e)):o.box(a[0],a[1],y+h,y+h+.07,a[2],a[3],cap or co,faces='t' if o.lite else 'frltb')
def rail(o,x0,x1,y,z,h=.95,c=IR,s=.22,ax=0):
    if o.lite:return
    b=(lambda a,b_,y0,y1,k:o.box(a,b_,y0,y1,z-k,z+k,c,faces='fbt' if b_-a>.1 else 'frlb')) if ax==0 else (lambda a,b_,y0,y1,k:o.box(z-k,z+k,y0,y1,a,b_,c,faces='rlt' if b_-a>.1 else 'frlb'))
    b(x0,x1,y+h-.05,y+h,.025);b(x0,x1,y+.06,y+.1,.015);n=max(1,int((x1-x0)/s))
    for i in range(n+1):x=x0+(x1-x0)*i/n;b(x-.012,x+.012,y,y+h,.012)
def tank(o,x,y,z,c='c9d2d6',real=False):
    if not real:return
    k=6 if o.lite else 10;o.cyl(x,y+.45,z,.55,.55,1.15,k,c,'metal')
    if not o.lite:o.box(x-.4,x+.4,y,y+.45,z-.4,z+.4,'5b5f62',faces='frlb')
def ac(o,x,y,z):
    o.box(x-.4,x+.4,y,y+.55,z,z+.3,'e4e4df',faces='frltB')
    if not o.lite:
        for i in range(8):a,b=math.pi*i/4,math.pi*(i+1)/4;o.tri((x-.08,y+.28,z+.305),(x-.08+.2*math.cos(a),y+.28+.2*math.sin(a),z+.305),(x-.08+.2*math.cos(b),y+.28+.2*math.sin(b),z+.305),'3a3f42')
def plant(o,x,z,s=1,c='a5542f',y=0):
    if o.lite:return
    o.cyl(x,y,z,.16*s,.24*s,.4*s,7,c);o.ball(x,y+.62*s,z,.3*s,.36*s,.3*s,7,4,'5f9148','leaf',.22,int(x*9))
def tree(o,x,z,h=3.4,c='5c8a44',fruit=None,seed=1,y=0):
    r=random.Random(seed);o.cyl(x,y,z,.12,.08,h*.55,5,'6b513a','wood',False);n=3 if o.lite else 7
    for i in range(n):
        a=i*2.4;q=.55*h*.30*(0 if o.lite and i==0 else 1);k=.86+.24*r.random();cc=tuple(min(1,v*k) for v in(int(c[0:2],16)/255,int(c[2:4],16)/255,int(c[4:6],16)/255))
        S=h*(.25 if o.lite else .185);o.ball(x+math.sin(a)*q,y+h*r.uniform(.6,.92),z+math.cos(a)*q,S,S*.85,S,6 if o.lite else 8,3 if o.lite else 5,cc,'leaf',.25,seed*10+i)
    if fruit and not o.lite:
        for i in range(16):a=r.uniform(0,6.28);b=r.uniform(-.4,.9);R=h*.36;o.ball(x+math.sin(a)*R*math.cos(b),y+h*.75+R*.8*math.sin(b),z+math.cos(a)*R*math.cos(b),.08,.08,.08,5,3,fruit)
def hedge(o,x0,x1,z0,z1,h=.6,c='4f7d3a'):o.box(x0,x1,0,h,z0,z1,c,'leaf','frltb')
def bloom(o,x0,x1,z0,z1,cs,n=16,h=.35):
    o.box(x0,x1,0,.14,z0,z1,'5d4a34','roof','frltb')
    if o.lite:o.box(x0,x1,.14,.34,z0,z1,cs[0],'leaf','ft');return
    for i in range(n):
        x,z=o.R.uniform(x0,x1),o.R.uniform(z0,z1);o.ball(x,.24,z,.13,.15,.13,5,3,'5b8a45','leaf');o.ball(x,.42,z,.08,.07,.08,5,3,o.R.choice(cs))
def slab(o,x0,x1,z0,z1,c,ly,y=.15):o.box(x0,x1,-.6,y,z0,z1,c,ly,'frltb')
def stairs(o,x0,x1,y0,y1,z0,z1,c='cdbfa6'):
    """يصعد من z0 إلى z1"""
    n=int(round((y1-y0)/.2))
    if o.lite:o.quad((x0,y0,z0),(x1,y0,z0),(x1,y1,z1),(x0,y1,z1),c,'concrete');return
    for i in range(n):
        a=z0+(z1-z0)*i/n;b=z0+(z1-z0)*(i+1)/n;h=y0+(y1-y0)*(i+1)/n;lo,hi=min(a,b),max(a,b);o.box(x0,x1,max(y0,h-.5),h,lo,hi,c,'concrete','tlr'+('f' if z1<z0 else 'b'))
    for i in range(0,n+1,3):h=y0+(y1-y0)*i/n;z=z0+(z1-z0)*i/n;o.bar((x1-.04,h,z),(x1-.04,h+.95,z),.04,IR)
    o.bar((x1-.04,y0+.95,z0),(x1-.04,y1+.95,z1),.06,IR)
def goods(o,a,b,y0,y1,z,cs):
    """رفوف بضاعة"""
    y=y0
    while y<y1:
        o.box(a,b,y-.03,y,z-.32,z,'d8d2c6',faces='ft');x=a+.05
        while x<b-.2:w=o.R.uniform(.18,.42);o.box(x,x+w-.03,y,y+o.R.uniform(.2,.42),z-.28,z-.06,o.R.choice(cs),faces='frlt');x+=w
        y+=.55
def room(o,a,b,h,dep,wall='cfc3ae',flr='bdb5a6'):
    """داخل محل مبين من الجام: أرضية وحيطان وضوا"""
    z=-dep;o.quad((a,.1,-.1),(b,.1,-.1),(b,.1,z),(a,.1,z),flr,'tile',((a,0),(b,0),(b,dep),(a,dep)));o.quad((a,.1,z),(b,.1,z),(b,h,z),(a,h,z),wall,'plaster')
    o.quad((a,.1,-.1),(a,.1,z),(a,h,z),(a,h,-.1),wall,'plaster');o.quad((b,.1,z),(b,.1,-.1),(b,h,-.1),(b,h,z),wall,'plaster');o.quad((a,h,z),(b,h,z),(b,h,-.1),(a,h,-.1),'f4efe2','glow',glow=.6)
def sign(o,x0,x1,y0,y1,z,t,back='3a3f42'):
    o.box(x0,x1,y0,y1,z,z+.12,back,faces='rltB');v0=t/16.;v1=(t+1)/16.;o.quad((x0,y0,z+.12),(x1,y0,z+.12),(x1,y1,z+.12),(x0,y1,z+.12),'ffffff','sign',((0,v1),(.25,v1),(.25,v0),(0,v0)),glow=.3)
def awning(o,a,b,y,z,c1,c2,d=1.3):
    n=1 if o.lite else int((b-a)/.45)
    for i in range(n):
        p,q=a+(b-a)*i/n,a+(b-a)*(i+1)/n;c=c1 if i%2==0 else c2;o.quad((p,y-.5,z+d),(q,y-.5,z+d),(q,y,z),(p,y,z),c);o.quad((q,y-.5,z+d),(p,y-.5,z+d),(p,y,z),(q,y,z),c);o.quad((p,y-.75,z+d),(q,y-.75,z+d),(q,y-.5,z+d),(p,y-.5,z+d),c)
def shana(o,a,b,y,z,h=2.95,zf=1.1,wd='6e4426'):
    """شناشيل"""
    o.box(a,b,y,y+.2,z,z+zf,wd,'wood','frltB');o.box(a,b,y+.2,y+h-.25,z,z+zf,wd,'wood','rl');o.box(a,b,y+h-.25,y+h,z,z+zf+.15,wd,'wood','frltB')
    zz=z+zf;o.quad((a,y+.2,zz),(b,y+.2,zz),(b,y+1.05,zz),(a,y+1.05,zz),wd,'wood',((a,0),(b,0),(b,-.85),(a,-.85)));o.quad((a,y+1.05,zz-.02),(b,y+1.05,zz-.02),(b,y+1.95,zz-.02),(a,y+1.95,zz-.02),'9a6238','lattice',((a,0),(b,0),(b,-.9),(a,-.9)));o.quad((a,y+1.95,zz-.05),(b,y+1.95,zz-.05),(b,y+h-.25,zz-.05),(a,y+h-.25,zz-.05),'2a2018','glass',((a,0),(b,0),(b,-.75),(a,-.75)))
    if o.lite:return
    n=max(2,int((b-a)/.8))
    for i in range(n+1):q=a+(b-a-.1)*i/n;o.box(q,q+.1,y+.2,y+h-.25,zz-.04,zz+.05,wd,faces='frl')
    for q in(y+1.02,y+1.95):o.box(a,b,q,q+.08,zz-.03,zz+.04,wd,faces='ftB')
    for i in range(n+1):q=a+.1+(b-a-.2)*i/n;o.bar((q,y,zz-.15),(q,y-.4,z),.09,wd)
BR='b58a55';BR2='a5623f';ST='dccaa2'
K={}
def reg(n,w,front,back,h,roof,floors,cls,tints,stair=None):
    def f(fn):K[n]=dict(f=fn,w=w,front=front,back=back,h=h,roof=roof,cls=cls,tints=tints,stair=stair,fl=floors);return fn
    return f
YB=['ffffff','fff2dc','f0dcc4','e6d6d0','dfe4e0']
# ======== البيوت (الواجهة z=-6، الحديقة 0..-6)
F_=-6.
def fence(o,x0,x1,g0,g1,co,ly,cap,kind):
    for a,b in((x0,g0),(g1,x1)):
        if b-a<.2:continue
        h=.8 if kind=='rail' else 1.0 if kind=='bal' else 1.35;o.wall();o.box(a,b,0,h,-.25,0,co,ly,'frlb');o.norm();o.box(a-.03,b+.03,h,h+.08,-.3,.05,cap)
        if kind=='rail':rail(o,a,b,h+.08,-.12,.75)
        if kind=='bal' and not o.lite:
            n=int((b-a)/.38)
            for i in range(n+1):o.cyl(a+.1+(b-a-.2)*i/n,1.08,-.13,.06,.045,.5,5,cap,cap=False)
            o.box(a,b,1.58,1.68,-.25,-.01,cap)
@reg('h1',11,0,15.5,6.6,6.6,2,'house',YB)
def h1(o):
    x0,x1=-5.4,5.4;slab(o,x0,x1,-6,0,'7ba04f','grass');body(o,x0,x1,0,6.6,-15,F_,BR,'brick')
    ops=[(x0+.6,x0+3.6,.15,2.5),(x0+4.5,x0+5.7,.15,2.4),(x0+6.8,x0+9.6,1.0,2.5),(x0+.9,x0+3.3,4.1,5.7),(x0+4.6,x0+6.6,3.45,5.6),(x0+7.6,x0+9.6,4.1,5.7)]
    facade(o,x0,x1,0,6.6,F_,BR,'brick',ops);w=F_-.1 if not o.lite else F_+.01;o.quad((x0+.6,.15,w),(x0+3.6,.15,w),(x0+3.6,2.5,w),(x0+.6,2.5,w),'9aa1a5','metal',((0,0),(0,1.5),(1.2,1.5),(1.2,0)))
    door(o,*ops[1],F_,'5c3a22');win(o,*ops[2],F_,nx=3,sill=WH,bars=IR);win(o,*ops[3],F_,sill=WH);win(o,*ops[4],F_);win(o,*ops[5],F_,sill=WH)
    o.box(x0+4,x0+7.2,3.25,3.45,F_,F_+1.5,WH,faces='frltB');rail(o,x0+4.05,x0+7.15,3.45,F_+1.45);rail(o,F_,F_+1.45,3.45,x0+4.05,ax=1);rail(o,F_,F_+1.45,3.45,x0+7.15,ax=1)
    for q in(x0+4.15,x0+7.05):o.box(q-.14,q+.14,.15,3.25,F_+1.2,F_+1.48,ST,'stone','frlb')
    o.box(x0-.05,x1+.05,3.0,3.18,F_,F_+.1,WH,faces='ftB');parapet(o,x0,x1,-15,F_,6.6,BR,'brick',cap=WH);tank(o,x0+2,6.6,-11);ac(o,x0+3.9,4.4,F_)
    o.box(x0+.3,x0+3.9,.15,.17,F_,0,'bdb09a','tile','t');o.box(x0+4.5,x0+5.8,.15,.17,F_,0,'cbb48e','tile','t')
    tree(o,x1-2.4,-3,3.8,seed=2);hedge(o,x0+6.2,x1-.3,-.9,-.45);bloom(o,x0+6.4,x1-.6,F_+.3,F_+.9,['d8364a','f2c230','ffffff'],10);fence(o,x0,x1,x0+.4,x0+5.9,BR,'brick',WH,'rail')
    o.box(x0+4.0,x0+4.35,0,.88,-.28,.02,BR,'brick');rail(o,x0+.5,x0+4.0,.15,-.12,1.5);rail(o,x0+4.35,x0+5.9,.15,-.12,1.5)
@reg('h2',12,0,15.5,7.3,7.3,2,'house',['ffffff','fff4e0','f4e2cc','e8ddd4'])
def h2(o):
    x0,x1=-5.8,5.8;w='f3ead6';slab(o,x0,x1,-6,0,'7ba04f','grass');body(o,x0,x1,0,7.3,-15,F_,ST,'stone');facade(o,x0,x1,0,7.3,F_,ST,'stone',[(-1.2,1.2,.17,2.9)]);door(o,-1.2,1.2,.17,2.9,F_,'4f2f1a',True)
    for a in(x0+1.2,x1-2.8):archwin(o,a,a+1.6,1.0,2.9,F_)
    for a in(x0+1.2,-.8,x1-2.8):archwin(o,a,a+1.6,4.3,6.3,F_)
    for q in(-2.1,2.1):o.cyl(q,.4,F_+1.6,.21,.17,2.95,6 if o.lite else 12,w);o.box(q-.3,q+.3,.15,.45,F_+1.3,F_+1.9,w,faces='frltb');o.box(q-.28,q+.28,3.3,3.5,F_+1.32,F_+1.88,w,faces='frlbB')
    o.box(-2.7,2.7,3.5,3.75,F_,F_+2,w,faces='frltB')
    if not o.lite:
        for i in range(13):o.cyl(-2.5+i*.417,3.75,F_+1.85,.06,.045,.62,5,w,cap=False)
    o.box(-2.7,2.7,4.37,4.47,F_+1.72,F_+1.98,w);o.box(x0-.1,x1+.1,3.45,3.65,F_,F_+.12,w,faces='frltB');o.box(x0-.2,x1+.2,7.1,7.4,-15,F_+.28,w,faces='frlB');parapet(o,x0,x1,-15,F_,7.3,ST,'stone',.7,'f3ead6')
    o.box(-2.7,2.7,.15,.3,F_,F_+2.4,w,faces='frlt');o.box(-1,1,.15,.17,F_+2.4,0,'d9cdb6','tile','t')
    for q in(-1.35,1.35):hedge(o,q-.2,q+.2,-3.2,-.9,.55)
    for a in(x0+1.9,x1-1.9):bloom(o,a-.7,a+.7,-3.2,-2,['e0314f','f58fb0','ffffff'],14);tree(o,a+(-.8 if a<0 else .8),-4.6,3.0,'4b7a40',seed=5)
    fence(o,x0,x1,-1.3,1.3,ST,'stone',w,'bal')
    for q in(-1.3,1.3):o.box(q-.22,q+.22,0,2.0,-.36,.08,ST,'stone','frlb');o.box(q-.28,q+.28,2.0,2.1,-.42,.14,w);o.ball(q,2.27,-.14,.17,.17,.17,8,5,w)
@reg('h3',10,0,13.5,3.5,3.5,1,'house',['ffffff','ffe9d6','f0d8c6','e9e0d0'],stair=(3.55,4.75,0.15,3.5,-3.7,-9.0))
def h3(o):
    x0,hx,x1=-4.8,3.4,4.8;slab(o,x0,x1,-6,0,'a98f69','roof');body(o,x0,hx,0,3.5,-13,F_,BR2,'brick');ops=[(x0+.8,x0+2.3,1.1,2.4),(x0+3.4,x0+4.5,.15,2.35),(x0+5.6,x0+7.2,1.1,2.4)]
    facade(o,x0,hx,0,3.5,F_,BR2,'brick',ops);win(o,*ops[0],F_,'2f6d73',sill=ST,bars='2f6d73');door(o,*ops[1],F_,'2f7f86');win(o,*ops[2],F_,'2f6d73',sill=ST,bars='2f6d73')
    for q in ops:o.box(q[0]-.12,q[1]+.12,q[3],q[3]+.2,F_,F_+.05,ST,faces='frltB')
    o.wall();o.box(x0,hx-.2,3.5,4.25,F_-.2,F_,BR2,'brick','fb');o.box(x0,x0+.2,3.5,4.25,-13,F_-.2,BR2,'brick','rl');o.box(x0,hx,3.5,4.25,-13,-12.8,BR2,'brick','fb');o.box(hx-2.4,hx-.6,3.5,5.6,-12.6,-10.6,BR2,'brick','frlb');o.norm()
    o.box(x0-.05,hx-.15,4.25,4.33,F_-.25,F_+.05,ST);o.box(hx-2.5,hx-.5,5.6,5.75,-12.7,-10.5,ST);tank(o,x0+1.6,3.5,-9);slab(o,hx,x1,-13,-6,'b8a88e','tile');stairs(o,3.55,4.75,.15,3.5,-3.7,-9.0);o.box(hx,x1,3.3,3.5,-11,-9.0,'cdbfa6','concrete','frltB')
    o.box(x0+3.3,x0+4.6,.15,.17,F_,0,'b59f7c','tile','t');tree(o,x0+1.6,-2.9,3.2,'5f8a45','f08a1c',9);tree(o,x0+6.6,-1.9,2.8,'6a9444','f2c81e',12)
    for i in range(3):plant(o,x0+.5+i*.6,F_+.45,.8,o.R.choice(['a5542f','2f6d73']),.15)
    if not o.lite:
        for q in(x0+3,x0+5.2):o.bar((q,3.5,-8),(q,5.4,-8),.05,'777777')
        for i,c in enumerate(('e8e4da','3a6ea5','b8433a')):o.box(x0+3.2+i*.65,x0+3.7+i*.65,4.5,5.3,-8.01,-7.99,c)
    fence(o,x0,x1,x0+3.2,x0+4.7,BR2,'brick',ST,'wall')
@reg('h4',12,0,15.5,6.7,6.7,2,'house',['ffffff','f6efe2','e6ebee','f1e2d6'])
def h4(o):
    x0,x1=-5.7,5.7;m='efeeea';gr='6f767b';slab(o,x0,x1,-6,0,'86ad55','grass');body(o,x0,x1-3.6,0,3.3,-15,F_,gr,'tile');ops=[(x0+.8,x0+4.6,.25,2.75),(x0+5.4,x0+6.8,.15,2.6)];facade(o,x0,x1-3.6,0,3.3,F_,gr,'tile',ops);win(o,*ops[0],F_,'22262a',3);door(o,*ops[1],F_,'8a5630')
    z=F_+1.1;body(o,x0+1.6,x1,3.3,6.7,-14.5,z,m,'plaster');op2=[(x0+2.4,x0+6.4,4.0,6.0),(x0+8.0,x1-.5,3.8,6.2)];facade(o,x0+1.6,x1,3.3,6.7,z,m,'plaster',op2);win(o,*op2[0],z,'22262a',3);win(o,*op2[1],z,'22262a',2)
    o.box(x0+6.75,x0+7.75,3.3,6.7,z,z+.08,'9a6237','wood','frl');o.box(x0+1.6,x1,3.1,3.3,-14.5,z,m,'plaster','fB')
    if not o.lite:
        for i in range(5):o.box(x0+8.0+i*.27,x0+8.08+i*.27,3.8,6.2,z,z+.14,'9a6237',faces='frl')
    o.box(x1-.35,x1,.1,3.12,F_-1,z-.1,m,'plaster','frlb');slab(o,x1-3.6,x1-.0,-12,F_,'9a9c9b','tile');parapet(o,x0+1.6,x1,-14.5,z,6.7,m,'plaster',.45,'5a5f63')
    for i in range(6):o.box(x0+5.3,x0+6.9,.15,.19,-.9-i*.9,-.35-i*.9,'cfcfca',faces='frlt')
    o.box(x1-3.7,x1-.3,.15,.17,F_,0,'9a9c9b','tile','t');hedge(o,x0+.4,x0+4.8,-1.0,-.5,.6)
    for a in(x0+1.2,x0+3.6):o.ball(a,.7,-4.4,.55,.55,.55,8,5,'5a8a44','leaf',.06)
    o.box(x0,x0+5.1,0,1.05,-.24,0,m,'plaster');o.box(x0+1.0,x0+5.1,1.05,1.6,-.15,-.09,'9a6237','wood');o.box(x0+6.9,x1-3.8,0,1.6,-.24,0,gr,'tile')
@reg('h5',9.5,0,14.5,7,7,2,'house',['ffffff','fff0dc','ecdcc8'])
def h5(o):
    x0,x1=-4.5,4.5;m='c4975c';slab(o,x0,x1,-6,0,'c9a878','tile');body(o,x0,x1,0,7,-14,F_,m,'brick');facade(o,x0,x1,0,7,F_,m,'brick',[(-.8,.8,.15,2.7)]);door(o,-.8,.8,.15,2.7,F_,'5b3519',True);o.box(-1.1,1.1,2.7,3.15,F_,F_+.08,'2a8f93','tile','frltB')
    for a in(x0+1.0,x1-2.4):archwin(o,a,a+1.4,1.0,2.7,F_,'e2cfa6',2)
    for a in(x0+.5,x0+5.1-.2):shana(o,a,a+3.4,3.35,F_)
    o.box(x0-.1,x1+.1,6.85,7.1,-14,F_+.18,'e2cfa6',faces='frlB');parapet(o,x0,x1,-14,F_,7,m,'brick',cap='e2cfa6');o.cyl(x0+2.3,.1,-3,.95,.95,.5,8 if o.lite else 16,'2a8f93','tile',False);o.cyl(x0+2.3,.1,-3,.85,.85,.42,8 if o.lite else 16,'4fb0c4','glass')
    for i in range(3):plant(o,x0+6.0+i*.6,F_+.5,.9,y=.15)
    tree(o,x1-1.5,-2.8,3.2,'6a9444','c23a2e',21);fence(o,x0,x1,-.9,.9,m,'brick','e2cfa6','wall')
# ======== المحلات (الواجهة z=0 على الرصيف)
def shop(o,x0,x1,h,co,ly,ops,cs,t,by=8,sy=(2.95,3.75),wall='cfc3ae'):
    body(o,x0,x1,0,h,-by,0,co,ly);facade(o,x0,x1,0,h,0,co,ly,ops,.2);slab(o,x0,x1,-by,0,'b9b1a2','tile',.1);lo=[q for q in ops if q[2]<3]
    if o.lite:
        for q in lo:o.quad((q[0],q[2],.01),(q[1],q[2],.01),(q[1],q[3],.01),(q[0],q[3],.01),'8f8674','glass',((q[0],0),(q[1],0),(q[1],-2),(q[0],-2)),glow=.25)
    else:room(o,x0+.3,x1-.3,2.9,2.6,wall);goods(o,x0+.5,x1-.5,.4,2.4,-2.2,cs)
    sign(o,x0+.25,x1-.25,sy[0],sy[1],0,t)
SB=['ffffff','fbeeda','f0ddd0','e4e8e6','f7e3c0']
@reg('s1',6.4,0,8,4.6,4.6,1,'shop',SB)
def s1(o):
    x0,x1=-3.2,3.2;op=[(x0+.6,x0+4.1,.8,2.65),(x0+4.6,x1-.5,.1,2.65)];shop(o,x0,x1,4.6,'9c5636','brick',op,['c98a45','e0b070','b8742f','d9a05b'],0);o.box(x0+.5,x0+4.2,.68,.8,-.1,.35,'8a5630','wood')
    if not o.lite:
        for i in range(6):o.ball(x0+.9+i*.55,.87,.12,.22,.08,.16,7,4,o.R.choice(['d9a05b','c98a45']))
    awning(o,x0+.2,x1-.2,2.95,.12,'b8433a','f0e6d6');parapet(o,x0,x1,-8,0,4.6,'9c5636','brick',.7,'dccaa2');o.cyl(x0+1.2,4.6,-4,.35,.3,2,7,'9c5636','brick')
@reg('s2',7.6,0,9,7.4,7.5,2,'shop',['ffffff','fff2de','efdfca','e6dfd8'])
def s2(o):
    x0,x1=-3.8,3.8;m='d9c59b';w='f3ead6';body(o,x0,x1,0,7.4,-9,0,m,'stone');facade(o,x0,x1,0,7.4,0,m,'stone',[]);W3=7.6/3
    for i in range(3):
        a=x0+i*W3;archf(o,a+.38,a+W3-.38,.1,3.3,.02,'3a2c20','glass')
        if not o.lite:archwin(o,a+.38,a+W3-.38,.12,3.3,.01,w,1,.13)
        archwin(o,a+W3/2-.55,a+W3/2+.55,4.6,6.3,0,w,1,.13)
    o.box(x0-.1,x1+.1,3.7,3.9,0,.16,w,faces='frltB');o.box(x0-.12,x1+.12,7.3,7.55,-9,.22,w,faces='frlB');parapet(o,x0,x1,-9,0,7.5,m,'stone',.6,w);sign(o,x0+1.5,x1-1.5,3.93,4.45,0,1)
    if not o.lite:
        for i in(0,2):
            X=x0+1.3+i*2.5;o.cyl(X,.72,1.0,.42,.42,.05,10,'e9e2d2');o.cyl(X,0,1.0,.05,.05,.72,5,IR,cap=False)
            for e in(-.72,.72):o.box(X+e-.2,X+e+.2,.42,.47,.8,1.2,'8a5630',faces='frltb');o.box(X+e*1.27-.02,X+e*1.27+.02,.47,.95,.8,1.2,'8a5630',faces='frltb');[o.box(X+e+u-.02,X+e+u+.02,0,.42,1+v-.02,1+v+.02,'5b3a20',faces='frlb') for u in(-.17,.17) for v in(-.17,.17)]
        for i in(x0+.2,x1-.2):plant(o,i,.4,1.1)
@reg('s3',7,0,8,4.8,4.8,1,'shop',['ffffff','dfe6ea','f0e2cf'])
def s3(o):
    x0,x1=-3.5,3.5;shop(o,x0,x1,4.8,'59636a','tile',[(x0+.35,x1-.35,.15,3.0)],['3a7bd5','f2f2f2','2a2a2a','e0b23c','8bd3e6'],2,sy=(3.2,4.3),wall='dfe8ee')
    if not o.lite:
        for q in(x0+.35,-1.6,0,1.6,x1-.35):o.box(q-.03,q+.03,.15,3.0,-.2,-.12,'c9ced1',faces='frl')
    o.box(x0,x1,4.5,4.85,-8,.3,'dfe3e5',faces='frltB');o.box(x0,x0+.1,0,4.5,0,.3,'dfe3e5');o.box(x1-.1,x1,0,4.5,0,.3,'dfe3e5');ac(o,x0+1.5,4.85,-1);ac(o,x0+2.6,4.85,-1)
@reg('s4',7.2,0,9,7,7,2,'shop',['ffffff','f6d9c2','d8e3dc','e6dccb'])
def s4(o):
    x0,x1=-3.6,3.6;m='d9b98c';op=[(x0+.5,x0+3.0,.5,2.7),(x0+3.3,x0+4.5,.1,2.7),(x0+4.8,x1-.4,.5,2.7),(x0+.8,x0+2.6,4.4,5.9),(x1-2.6,x1-.8,4.4,5.9),(x0+3.2,x0+4.2,4.25,6.3)]
    shop(o,x0,x1,7,m,'plaster',op,['b8433a','2f5f8f','e8e4da','3f7f57','d08a35'],3,9);win(o,*op[3],0,'6b4a30',sill=WH);win(o,*op[4],0,'6b4a30',sill=WH);door(o,*op[5],0,'6b4a30');o.box(x0+3.0,x0+4.4,4.1,4.25,0,1.0,WH);rail(o,x0+3,x0+4.4,4.25,.97);rail(o,0,.97,4.25,x0+3,ax=1);rail(o,0,.97,4.25,x0+4.4,ax=1)
    o.box(x0-.02,x1+.02,6.9,7.15,-9,.2,WH,faces='frlB');parapet(o,x0,x1,-9,0,7,m,'plaster',.7,WH)
    if not o.lite:
        for i,a in enumerate((x0+1.1,x0+2.3,x0+5.5,x0+6.3)):mannequin(o,a,.5,-.75,i)
@reg('s5',8,0,9,4,4,1,'shop',SB,stair=(2.85,3.95,0,4.0,-1.0,-7.4))
def s5(o):
    x0,x1=-4,2.75;m='c19a62';shop(o,x0,x1,4,m,'brick',[(x0+.4,x1-.4,.1,2.7)],['3f8f4a','e0b23c','c23a2e','e8e4da','2f6d9f'],4,9);awning(o,x0+.2,x1-.2,2.95,.12,'2f7f4f','f4f1e8',1.5)
    o.wall();o.box(x0,x1,4,4.7,-.2,0,m,'brick','fb');o.box(x0,x0+.2,4,4.7,-9,-.2,m,'brick','rl');o.box(x0,x1,4,4.7,-9,-8.8,m,'brick','fb');o.box(x1-.2,x1,4,4.7,-7.3,-.2,m,'brick','rl');o.norm();o.box(x0-.05,x1+.05,4.7,4.78,-.25,.05,'dccaa2')
    stairs(o,2.85,3.95,0,4,-1.0,-7.4);o.box(2.75,3.95,3.8,4.0,-9,-7.4,'cdbfa6','concrete','frltB')
    if not o.lite:
        for i,c in enumerate(('d8362e','f08a1c','5a9a35','f2c81e','7a3b7a','d8362e')):
            X=x0+.75+i*1.05;o.box(X-.35,X+.35,0,.3,.5,1.0,'8f6a3e','wood','frltb');o.box(X-.33,X+.33,.3,.55,.55,1.0,'b58a55','wood','frlb');o.box(X-.3,X+.3,.0,.25,1.02,1.45,'b58a55','wood','frlb')
            c2=('5a9a35','d8362e','f2c81e','f08a1c','5a9a35','b5651d')[i]
            for a in range(4):
                for b in range(2):o.ball(X-.24+a*.16,.57,.67+b*.2,.085,.08,.09,5,3,c);o.ball(X-.22+a*.145,.27,1.13+b*.2,.08,.075,.09,5,3,c2)
@reg('s6',6.8,0,9,10,10.1,3,'shop',['ffffff','eef4ee','f7efe2'])
def s6(o):
    x0,x1=-3.4,3.4;m='efece4';op=[(x0+.4,x0+3.4,.4,2.8),(x0+3.8,x0+5.0,.1,2.8),(x0+5.2,x1-.3,.4,2.8)]+[(x0+a,x0+a+1.8,y,y+1.6) for y in(4.3,7.4) for a in(.8,4.1)]
    shop(o,x0,x1,10,m,'stone',op,['ffffff','cfe8d5','8bd3a6','2f9f5f','bfe0ef'],5,9,(3.0,3.85),'eef6f0')
    for q in op[3:]:win(o,*q,0,sill='cfcac0')
    if not o.lite:o.box(x1-.95,x1-.75,6.0,7.0,.1,.25,'25c46a','glow',glow=1);o.box(x1-1.35,x1-.35,6.4,6.6,.1,.25,'25c46a','glow',glow=1)
    o.box(x0-.1,x1+.1,9.9,10.15,-9,.2,'dedad0',faces='frlB');parapet(o,x0,x1,-9,0,10.1,m,'stone',.7,'dedad0');tank(o,x0+1.5,10.1,-3)
# ======== العمارات
@reg('a1',11.5,0,12,12.9,12.9,4,'flat',['ffffff','fbead2','ecd8c6','e0e0da'])
def a1(o):
    x0,x1=-5.7,5.7;m='b98a58';h=12.9;W3=11.4/3;op=[(x0+i*W3+.25,x0+(i+1)*W3-.25,.15,2.6) for i in range(3)];up=[]
    for f in range(3):
        y=3.6+f*3.1
        for i in range(3):a=x0+.6+i*W3;up.append((a,a+1.2,y+.9,y+2.3,0));up.append((a+1.5,a+2.4,y+.12,y+2.3,1))
    body(o,x0,x1,0,h,-12,0,m,'brick');facade(o,x0,x1,0,h,0,m,'brick',op+[q[:4] for q in up])
    for i,q in enumerate(op):win(o,*q,0,'c9ced1',3,cur=False);sign(o,q[0],q[1],2.75,3.4,0,6+i)
    for q in up:(door if q[4] else win)(o,*q[:4],0,**(dict(c='6b4a30') if q[4] else dict(sill=WH)))
    for f in range(3):
        y=3.6+f*3.1
        for i in range(3):
            a=x0+.4+i*W3;o.box(a,a+2.9,y-.08,y+.12,0,1.2,WH,faces='frltB')
            if o.lite:o.box(a,a+2.9,y+.12,y+1.05,1.15,1.17,'6b7074',faces='f')
            rail(o,a+.03,a+2.87,y+.12,1.17,.95,'3b4246',.3);rail(o,0,1.17,y+.12,a+.03,.95,'3b4246',.3,1);rail(o,0,1.17,y+.12,a+2.87,.95,'3b4246',.3,1)
            if not o.lite:
                if o.R.random()<.5:plant(o,a+.4,.85,.8,y=y+.12)
                if o.R.random()<.5:
                    for k in range(3):o.box(a+1.0+k*.45,a+1.35+k*.45,y+.35,y+1.0,1.2,1.21,o.R.choice(['b8433a','2f5f8f','e8e4da','d08a35']),faces='fb')
                else:ac(o,a+2.2,y+2.35,0)
    parapet(o,x0,x1,-12,0,h,m,'brick',cap=WH);tank(o,x0+2,h,-3);tank(o,x0+3.6,h,-3.4,'b9c4c9')
@reg('a2',11.5,0,12,16.6,16.6,5,'flat',['ffffff','fff3e0','eedccb','e2e4e2'])
def a2(o):
    x0,x1=-5.7,5.7;m='d9c8a4';h=16.6;w='f3ead6';body(o,x0,x1,0,h,-12,0,m,'stone');facade(o,x0,x1,0,h,0,m,'stone',[(-1.1,1.1,.1,3.0)]);door(o,-1.1,1.1,.1,3.0,0,'4f2f1a',True)
    for a in(x0+.8,x0+7.6):archwin(o,a,a+3.0,.25,3.3,0,w,1,.2)
    for f in range(4):
        y=4.2+f*3.05;o.box(x0-.08,x1+.08,y-.25,y-.05,0,.3 if f==0 else .14,w,faces='frltB')
        for i in range(5):a=x0+.65+i*2.17;archwin(o,a,a+1.25,y+.55,y+2.35,0,w,1,.12)
    if not o.lite:
        for i in range(6):a=x0+.02+i*2.21;o.box(a,a+.3,4.0,h-.3,0,.12,w,faces='frl')
        for i in range(17):o.box(x0-.05+i*.69,x0+.2+i*.69,h-.6,h-.3,0,.35,w,faces='frlB')
    o.box(x0-.3,x1+.3,h-.3,h+.05,-12,.45,w,faces='frltB');parapet(o,x0,x1,-12,0,h,m,'stone',.8,w)
@reg('a3',11.6,0,14,28,28.5,9,'tower',['ffffff','d8e6ee','efe2cf'])
def a3(o):
    x0,x1=-5.7,5.7;h=28;f='cfd6da';o.wall();o.box(x0,x1,0,h,-14,0,'9aa5ab','tile','rlb');o.norm();o.box(x0,x1,h-.01,h,-14,0,'8d9296','roof','t')
    o.quad((x0,3.9,0),(x1,3.9,0),(x1,h,0),(x0,h,0),'2f5a70','glass',((x0,-3.9),(x1,-3.9),(x1,-h),(x0,-h)));facade(o,x0,x1,0,3.9,0,'6b7479','tile',[(x0+.6,x1-.6,.15,3.2)]);win(o,x0+.6,x1-.6,.15,3.2,0,'cfd6da',6,cur=False)
    n=5 if o.lite else 9
    for i in range(n):a=x0+i*(x1-x0-.1)/(n-1);o.box(a,a+.1,3.9,h,0,.18,f,faces='frl')
    for i in range(9):y=3.9+i*2.93;o.box(x0,x1,y,y+.16,0,.14,f,faces='ftB');o.quad((x0+.1,y+.16,.03),(x1-.1,y+.16,.03),(x1-.1,y+.75,.03),(x0+.1,y+.75,.03),'1b3440')
    for s in(-1,1):
        for i in range(9):
            y=4.6+i*2.93;X=s*5.71;q=((X,y,-1),(X,y,-13),(X,y+1.7,-13),(X,y+1.7,-1));o.oq(*q,(s,0,0),'2f5a70','glass',((0,0),(12,0),(12,-1.7),(0,-1.7)))
    o.box(x0-.1,x1+.1,h-.5,h+.5,-14,.3,f,faces='frltB');o.box(-2.5,2.5,h+.5,h+3,-9,-4,'aab3b8','metal','frltb');o.box(x0+2,x1-2,3.2,3.5,0,1.8,f)
    if not o.lite:o.bar((2.2,h+3,-6),(2.2,h+8,-6),.1,'b33333')
@reg('a4',9.8,0,10,11.2,11.2,3,'flat',['ffffff','f9e4c8','e6d2c2','dfe2d8'])
def a4(o):
    x0,x1=-4.8,4.8;m='d8b384';h=11.2;wd='5f3b22';op=[(x0+.4,x0+3.0,.15,2.7),(x0+3.9,x0+5.7,.1,2.7),(x0+6.5,x1-.4,.15,2.7)];ow=[(x0+3.95,x0+5.65,y+.9,y+2.5) for y in(3.7,7.2)]
    body(o,x0,x1,0,h,-10,0,m,'plaster');facade(o,x0,x1,0,h,0,m,'plaster',op+ow);win(o,*op[0],0,'6b4a30',cur=False);win(o,*op[2],0,'6b4a30',cur=False);sign(o,op[0][0],op[0][1],2.8,3.35,0,9);sign(o,op[2][0],op[2][1],2.8,3.35,0,10);door(o,*op[1],0,wd,True)
    for q in ow:win(o,*q,0,wd,sill=WH)
    for y in(3.7,7.2):
        for a in(x0+.45,x1-3.45):shana(o,a,a+3.0,y,0,3.1,1.1,wd)
    o.box(x0-.1,x1+.1,h-.15,h+.1,-10,.25,WH,faces='frlB');parapet(o,x0,x1,-10,0,h,m,'plaster',.8,WH);tank(o,x0+1.6,h,-2.4)
@reg('a5',11.2,0,12,20.5,20.8,6,'tower',['ffffff','f3e6d6','dfe6ea'])
def a5(o):
    x0,x1=-5.5,5.5;h=20.5;m='e9e7e2';dk='5a5f63';op=[(x0+.5,x1-.5,.15,3.2)]
    for f in range(5):y=4.1+f*3.2;op.append((x0+.5,x0+7.2,y+.5,y+2.5));op.append((x0+8.0,x1-.4,y+.2,y+2.7))
    body(o,x0,x1,0,h,-12,0,m,'plaster');facade(o,x0,x1,0,h,0,m,'plaster',op);win(o,*op[0],0,'22262a',5,cur=False)
    for q in op[1:]:win(o,*q,0,'22262a',4 if q[1]-q[0]>4 else 2)
    o.box(x0+7.3,x0+7.9,3.75,h,0,.3,'9a6237','wood','frl');o.box(x0-.1,x1+.1,3.5,3.75,0,1.4,dk,faces='frltB')
    if not o.lite:
        for f in range(5):y=4.1+f*3.2;o.box(x0+.5,x0+7.2,y+2.5,y+2.62,0,.55,dk,faces='frltB')
    o.box(x0-.1,x1+.1,h-.1,h+.35,-12,.3,dk,faces='frltB')
# ======== مخزن ميناء وهنگار
@reg('w1',22,0,30,7.5,7.6,1,'depot',['ffffff','cfe0ea','f0d9c0','d6e6d2'])
def w1(o):
    x0,x1=-11,11;m='b4bfc6';h=7.5;body(o,x0,x1,0,h,-30,0,m,'metal','8f979c');facade(o,x0,x1,0,h,0,m,'metal',[(-8.5,-3.5,.1,5),(3.5,8.5,.1,5)],.3)
    for a in(-8.5,3.5):z=-.28 if not o.lite else .01;o.quad((a,.1,z),(a+5,.1,z),(a+5,5,z),(a,5,z),'6f7a80','metal',((0,0),(0,5),(4.9,5),(4.9,0)));o.box(a-.2,a+5.2,5,5.3,0,1.6,'d9a93a',faces='frltB')
    o.box(x0-.2,x1+.2,h-.2,h+.3,-30.2,.2,'7d878d',faces='frltb');door(o,-1,.2,.1,2.3,0,'4b5a62');win(o,.9,2.6,1.2,2.3,0)
# ---- مليكان: مجسم لاعب بلون واحد للوجه والأيادي
MAN=[]
def mannequin(o,x,y,z,i):
    if not MAN:_man()
    v,n,c,ix=MAN[i%len(MAN)]
    for a,b,d in ix:o.tri((v[a][0]+x,v[a][1]+y,v[a][2]+z),(v[b][0]+x,v[b][1]+y,v[b][2]+z),(v[d][0]+x,v[d][1]+y,v[d][2]+z),tuple(c[(a)]),'plain',((0,0),)*3,(tuple(n[a]),tuple(n[b]),tuple(n[d])))
    o.cyl(x,y-.02,z,.28,.28,.04,10,'d9d4ca')
def _man():
    import io,json
    from PIL import Image
    from m3 import load
    src=open('/home/claude/refs/mosque/build.py').read();a=src.index('# ---------- people');b=src.index("print({k:list");ns=dict(np=np,math=math,load=load,rng=random.Random(3),hx=lambda c:c,quad=lambda *a:None,box=lambda *a:None)
    code=src[a:b].replace("h['lod'][0],h['lod'][0]['o']","h['lod'][-1],h['lod'][-1]['o']");exec(code,ns)
    for k,t in(('m3',.1),('f3',.3),('m12',.5),('m5',.7)):
        pk,res=ns['person'](k,'idle',0,0,0,t);h,bb=load(pk);q,m=h['tex'];im=np.asarray(Image.open(io.BytesIO(bb[q:q+m])).convert('RGB')).astype(float)/255
        for pv,nn,uv,ix in res:
            H=im.shape[0];c=im[np.clip((uv[:,1]%1*H).astype(int),0,H-1),np.clip((uv[:,0]%1*im.shape[1]).astype(int),0,im.shape[1]-1)]
            pv=pv-[0,.035,0];skin=(c[:,0]>c[:,2]*1.35)&(c[:,0]>.35)&(c[:,1]>c[:,2]*1.05);c=c.copy();top=pv[:,1]>pv[:,1].max()-.30;hand=(np.abs(pv[:,0])>.24)&(pv[:,1]<1.0)&(pv[:,1]>.6)
            c[top|hand|(skin&(pv[:,1]>pv[:,1].max()-.42))]=(.90,.86,.79);MAN.append((np.round(pv,3),nn,np.round(c,2),ix.reshape(-1,3)));print('مليكان',k,len(ix)//3)
# ---- أغراض السطوح: 4 مجاميع مختلفة بكل بناية، والي يبين وحدة حسب نسخة البناية
def fan(o,x,y,z,r):
    o.cyl(x,y,z,r,r,.10,9,'6d7478','metal',False);o.cyl(x,y,z,r*.92,r*.92,.05,9,'2a2e31')
    for i in range(3):a=i*2.094;o.box(x-.03,x+.03,y+.05,y+.08,z-.03,z+.03,'9aa1a5');o.bar((x,y+.07,z),(x+math.sin(a)*r*.85,y+.07,z+math.cos(a)*r*.85),.09,'9aa1a5')
def dish(o,x,y,z,a,r=.5):
    o.cyl(x,y,z,.05,.04,.75,6,'8b8f92','metal',False);dx,dz=math.sin(a),math.cos(a);c=np.array((x,y+.95,z));f=np.array((dx*.75,.66,dz*.75));f/=np.linalg.norm(f);u=np.cross(f,(0,1,0));u/=np.linalg.norm(u);w=np.cross(u,f);n=9
    P=lambda i,k,d:tuple(c+f*d+(u*math.cos(2*math.pi*i/n)+w*math.sin(2*math.pi*i/n))*k)
    for i in range(n):
        for A,B in((((0,0,0)),0),):o.tri(tuple(c),P(i,r,.17),P(i+1,r,.17),'e8eaea');o.tri(tuple(c),P(i+1,r,.17),P(i,r,.17),'c3c8ca')
    o.bar(P(0,r*.0,0),tuple(c+f*.42),.035,'5b5f62');o.box(c[0]+f[0]*.42-.05,c[0]+f[0]*.42+.05,c[1]+f[1]*.42-.05,c[1]+f[1]*.42+.05,c[2]+f[2]*.42-.05,c[2]+f[2]*.42+.05,'c23a2e',faces='frltbB')
def hvac(o,x,y,z,w=1.5,d=1.0,h=.95):
    o.box(x-w/2,x+w/2,y+.14,y+.14+h,z-d/2,z+d/2,'d3d7d6','metal','frltb');o.box(x-w/2+.08,x+w/2-.08,y+.3,y+h,z+d/2,z+d/2+.015,'59636a','lattice','f',uvf=('f',((0,0),(w,0),(w,-h),(0,-h))))
    for e in(-1,1):o.box(x+e*w*.36-.06,x+e*w*.36+.06,y,y+.14,z-d/2,z+d/2,'4b5054',faces='frlb')
    fan(o,x-w*.22,y+.14+h,z,min(.34,w*.21));fan(o,x+w*.22,y+.14+h,z,min(.34,w*.21))
def vent(o,x,y,z,h=.7,r=.11):o.cyl(x,y,z,r,r,h,7,'aab1b4','metal',False);o.cyl(x,y+h,z,r*2,0.02,.18,7,'8b9296','metal',False);o.cyl(x,y+h-.03,z,r*1.2,r*2,.03,7,'5b6266','metal',False)
def chimney(o,x,y,z,h=1.7):
    o.box(x-.36,x+.36,y,y+h,z-.36,z+.36,'a5623f','brick','frlb');o.box(x-.44,x+.44,y+h,y+h+.14,z-.44,z+.44,'d8cbb2',faces='frltbB')
    for e in(-.16,.16):o.cyl(x+e,y+h+.14,z,.11,.09,.34,7,'7c4a32','plain',False);o.cyl(x+e,y+h+.14,z,.085,.085,.30,6,'1c1a18')
def mast(o,x,y,z,h=4.2):
    o.cyl(x,y,z,.05,.03,h,6,'9aa1a5','metal',False)
    for k,w in((.62,.95),(.74,.75),(.86,.55),(.96,.35)):o.bar((x-w,y+h*k,z),(x+w,y+h*k,z),.03,'9aa1a5')
    for a in(0,2.1,4.2):o.bar((x,y+h*.7,z),(x+math.sin(a)*1.3,y+.02,z+math.cos(a)*1.3),.015,'33383b')
def tower(o,x,y,z,h=9.):
    b,t=.85,.28;C=[(-1,-1),(1,-1),(1,1),(-1,1)];S=5
    for q in range(S):
        k0,k1=q/S,(q+1)/S;c='c8322b' if q%2==0 else 'eef0ef';w0,w1=b+(t-b)*k0,b+(t-b)*k1
        for i in range(4):
            a,e=C[i],C[(i+1)%4];o.bar((x+a[0]*w0,y+h*k0,z+a[1]*w0),(x+a[0]*w1,y+h*k1,z+a[1]*w1),.09,c);o.bar((x+a[0]*w0,y+h*k0,z+a[1]*w0),(x+e[0]*w1,y+h*k1,z+e[1]*w1),.05,c)
    for i in range(3):a=i*2.094;o.box(x+math.sin(a)*.42-.13,x+math.sin(a)*.42+.13,y+h-1.7,y+h-.1,z+math.cos(a)*.42-.07,z+math.cos(a)*.42+.07,'e9ebea',faces='frltbB')
    o.cyl(x,y+h,z,.03,.02,1.4,5,'c8322b');o.ball(x,y+h+1.45,z,.09,.09,.09,6,4,'ff5038')
def lines(o,x0,x1,y,z):
    for e in(x0,x1):o.cyl(e,y,z,.04,.04,1.75,6,'6e7578','metal',False);o.bar((e,y+1.7,z-.45),(e,y+1.7,z+.45),.05,'6e7578')
    C=['e9e4d8','2b6c8f','c65a3a','f2c230','5d8a57','8f3f5f'];R=random.Random(4)
    for r,dz in enumerate((-.35,.35)):
        o.bar((x0,y+1.68,z+dz),(x1,y+1.68,z+dz),.015,'e8e8e8');a=x0+.3
        while a<x1-.6:
            w=R.uniform(.4,.75);h=R.uniform(.6,1.05);c=C[R.randrange(6)];q=((a,y+1.67-h,z+dz+.03),(a+w,y+1.67-h,z+dz-.02),(a+w,y+1.67,z+dz),(a,y+1.67,z+dz));o.quad(*q,c,'plaster');o.quad(q[1],q[0],q[3],q[2],c,'plaster');a+=w+R.uniform(.08,.4)
def hut(o,x,y,z,co='d9d0be'):
    o.box(x-1.1,x+1.1,y,y+2.3,z-1.3,z+1.3,co,'plaster','frlb');o.box(x-1.25,x+1.25,y+2.3,y+2.45,z-1.45,z+1.45,'9b958a','concrete','frltbB');o.box(x-.45,x+.45,y,y+2.0,z+1.3,z+1.33,'5d6a70','metal','frlt')
ROOFB={}
def rooftop(o,n,d):
    if not hasattr(o,'bod'):o.bod=[(-d['w']/2+.1,d['w']/2-.1,-d['back'],.25,d['roof'])]
    b=max(o.bod,key=lambda q:q[4]);x0,x1,z0,z1,y=b
    if n in('h3','s5'):par=.8
    else:
        P=[p for p in getattr(o,'par',[]) if abs(p[4]-d['roof'])<.35 or p[4]>=y-.3]
        if not P:parapet(o,x0,x1,z0,z1,y,'d9d4c8' if d['cls']!='depot' else 'aeb8be','plaster' if d['cls']!='depot' else 'metal',.9 if d['cls']!='depot' else .6,'c9c3b4');P=[o.par[-1]]
        par=P[-1][5];y=P[-1][4] if P[-1][4]>=y-.02 else y
    y+=.07;t_=.19 if n not in('h3','s5') else .2;roofsurf(o,x0+t_,x1-t_,z0+t_,z1-t_,y,{'a3':'9aa0a2','a5':'a3a7a6','w1':'98a2a7'}.get(n,'b9b1a2'))
    ROOFB[n]=dict(r=(x0,x1,z0,z1,y),par=par,box=[[],[],[],[]])
    if o.lite:return
    W,D=x1-x0,z1-z0;cx=(x0+x1)/2;big=d['cls'] in('tower','flat');xl,xr=x0+1.35,x1-1.35;zb,zf=z0+1.5,z1-1.6;B=ROOFB[n]['box']
    def S(v):o.tn=2+v
    if n=='w1':
        for v in range(4):
            S(v)
            for i in range(3+v%2):vent(o,-7+i*4.6,y,-6-v*3,.9,.32)
            hvac(o,-5+v*3,y,-20,2.4,1.5,1.2);B[v].append((-5+v*3,-20,1.2,.75,1.3))
            if v==2:tower(o,7,y,-24,8);B[v].append((7,-24,.9,.9,8))
        o.norm();return
    if n=='h3':xr=x1-3.2
    if n=='s5':zb=z0+2.4
    # 0: تانكيات ماي وستلايت ومكيف
    S(0);tank(o,xl,y,zb,real=True);B[0].append((xl,zb,.5,.5,1.6))
    if W>7:tank(o,xl+1.35,y,zb,'2f6f9a',real=True);B[0].append((xl+1.35,zb,.5,.5,1.6))
    dish(o,xr,y,zb+.2,.5);vent(o,cx,y,zf);vent(o,cx+.7,y,zf-.2,.45,.08)
    if D>9:hvac(o,xr-.3,y,(zb+zf)/2+.6);B[0].append((xr-.3,(zb+zf)/2+.6,.75,.5,1.1))
    # 1: مبخرة ومكيف چبير وأنابيب
    S(1);chimney(o,xr,y,zb);B[1].append((xr,zb,.4,.4,1.9));k=1.9 if big else 1.4;hvac(o,xl+.4,y,zb+.4,k,1.05);B[1].append((xl+.4,zb+.4,k/2,.55,1.1))
    if big:hvac(o,xl+.4,y,zb+2.4,k,1.05);B[1].append((xl+.4,zb+2.4,k/2,.55,1.1))
    o.box(xl+.4+k/2,xr-.4,y+.35,y+.62,zb-.05,zb+.22,'b9c0c3','metal','frltbB');vent(o,xl,y,zf,.8,.13);dish(o,xl+1.1,y,zf,.9,.38)
    # 2: برج أو عمود هوائي
    S(2)
    if big:tower(o,cx,y,zb+.6,10. if d['cls']=='tower' else 6.5);B[2].append((cx,zb+.6,.9,.9,6));hvac(o,xr-.2,y,zf-.3,1.4)
    else:mast(o,xl+.3,y,zb+.3);dish(o,cx+.4,y,zb,.2)
    tank(o,xr,y,zb if big else zb+1.4,'d8d2c2',real=True);B[2].append((xr,zb if big else zb+1.4,.5,.5,1.6));vent(o,xl,y,zf,.6)
    if not big and D>8:hvac(o,xr-.2,y,zf-.5,1.2,.8,.8);B[2].append((xr-.2,zf-.5,.6,.4,1.0))
    # 3: حبال غسيل وغرفة الدرج وستلايت
    S(3)
    if W>7.4 and D>8:hut(o,xl+.5,y,zb+.6);B[3].append((xl+.5,zb+.6,1.1,1.3,2.4));lines(o,xl+2.4,xr+.2,y,zb+.6);dish(o,xr,y,zf,.4)
    else:lines(o,xl,xr,y,zb+.5);dish(o,xr,y,zf,.4)
    vent(o,cx,y,zf,.6);o.norm()
def make():
    out={}
    for n,d in K.items():
        r=[]
        for lite in(False,True):o=KB(lite);d['f'](o);rooftop(o,n,d);v,i=o.arrays();r.append((v,i))
        out[n]=dict(d,near=r[0],far=r[1]);out[n].pop('f');print(n,len(r[0][1])//3,len(r[1][1])//3)
    return out
if __name__=='__main__':
    import pickle;pickle.dump(make(),open('kit.pkl','wb'));pickle.dump(ROOFB,open('roofb.pkl','wb'))
