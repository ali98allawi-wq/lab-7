"""بنايات حديثة مرسومة: عمارات ومحلات وفلل، بنفس صيغة المجسمات"""
from bake import *
import signs
R5='/home/claude/repo/mazad/street/tex/';PH='/home/claude/in2/flat/'
def T_(p,gain=1.,sat=1.,con=1.):
    im=cv2.imread(p).astype(np.float32)
    if sat!=1:g=im.mean(-1,keepdims=True);im=g+(im-g)*sat
    if con!=1:im=im.mean((0,1))+(im-im.mean((0,1)))*con
    return np.clip(im*gain,0,255).astype(np.uint8)
import glob as gb
def ph(n):return [f for f in gb.glob(PH+f'x_{n}_1k.gltf/textures/*') if '_diff' in f][0]
MT={}
def mt(k,im,s):MT[k]=(layer('s',('proc',k),im),s)
W=T_(R5+'wall.jpg');W=np.clip(W/W.mean((0,1))*205,0,255).astype(np.uint8);mt('plas',W,3.)
mt('conc',T_(ph('random_bricks_thick')) if 0 else T_('/home/claude/repo/mazad/street/tex/curb.jpg',1.05,.7),3.)
mt('brick',T_(R5+'brick.jpg'),2.2);mt('brick2',T_(R5+'brick2.jpg'),2.2);mt('slab',T_(ph('slab_tiles'),1.1),3.);mt('ftile',T_(ph('floor_tiles_06'),1.05),3.);mt('stone',T_(ph('random_bricks_thick'),1.1),2.4);mt('clay',T_(ph('clay_roof_tiles_02')),3.);mt('met',T_(R5+'metal.jpg'),2.)
g=GL(F+'x_macchiato_mansion/scene.gltf')
def tx_of(nm):
    for i,m in enumerate(g.J['materials']):
        if nm in m['name']:return g.img(g.material(i)['t'])[...,:3]
w0=np.zeros((512,512,3),np.float32);rng=np.random.default_rng(3)
gr=cv2.resize(rng.random((512,24)).astype(np.float32),(512,512),interpolation=cv2.INTER_CUBIC)
gr=.75*gr+.25*rng.random((512,512))
for i in range(8):
    y=i*64;c=np.array([58,92,140])*(.86+.28*rng.random());w0[y:y+64]=c*(.82+.36*np.roll(gr.T if 0 else gr,rng.integers(512),0)[y:y+64,:,None]);w0[y:y+2]*=.35
mt('wood',np.clip(w0,0,255).astype(np.uint8),1.6);mt('flat',np.full((512,512,3),255,np.uint8),1.)
sh=np.full((512,512,3),200,np.float32);yy=np.arange(512)%64;sh*=(.72+.28*np.sin(yy/64*np.pi))[:,None,None];sh[yy<3]*=.55;mt('shut',sh.astype(np.uint8),1.6)
for i in range(4):MT[f'sg{i}']=(layer('l',('sg',i),cv2.imread(f'/home/claude/c5/sg/s{i}.png')),1.)
class B:
    def __init__(s):s.g={}
    def _a(s,arr,P,N,U,a,n):
        b=s.g.setdefault(arr,[[],[],[],[],[],0]);k=len(P);b[0].append(np.array(P,float));b[1].append(np.repeat([n],k,0));b[2].append(np.array(U,float));b[3].append(np.repeat([a],k,0).astype(np.uint8));b[4].append(np.array([[0,i,i+1] for i in range(1,k-1)])+b[5]);b[5]+=k
    def poly(s,m,P,col=(1,1,1),rough=.9,metal=0.,fl=0,uv=None):
        P=np.array(P,float);n=np.zeros(3)
        for i in range(len(P)):n+=np.cross(P[i]-P[0],P[(i+1)%len(P)]-P[0])
        n/=np.linalg.norm(n)+1e-9;L,sc=MT[m]
        if uv is None:
            a=np.abs(n)
            if a[1]>.75:U=P[:,[0,2]]/sc
            elif a[0]>a[2]:U=np.stack([-P[:,2]*np.sign(n[0]),-P[:,1]],1)/sc
            else:U=np.stack([P[:,0]*np.sign(n[2]),-P[:,1]],1)/sc
        else:U=uv
        s._a('l' if m.startswith('sg') else 's',P,n,U,[*[int(np.clip(c,0,1)*255) for c in col],int(rough*255),L,int(metal*255),fl,0],n)
    def box(s,m,x0,x1,y0,y1,z0,z1,skip='',**k):
        f=dict(f=[(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)],b=[(x1,y0,z0),(x0,y0,z0),(x0,y1,z0),(x1,y1,z0)],r=[(x1,y0,z1),(x1,y0,z0),(x1,y1,z0),(x1,y1,z1)],l=[(x0,y0,z0),(x0,y0,z1),(x0,y1,z1),(x0,y1,z0)],t=[(x0,y1,z1),(x1,y1,z1),(x1,y1,z0),(x0,y1,z0)],d=[(x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1)])
        for q,p in f.items():
            if q not in skip and not(q=='d' and y0<.05):s.poly(m,p,**k)
    def glass(s,P,tint=(.16,.21,.25)):s.poly('flat',P,tint,.07,.35,1)
    def wall(s,o,u,w,y0,fh,nf,nb,op,m,col=(1,1,1),frame=(.12,.12,.13),dep=.16,mul=1,rcol=None,sill=False,skipb=()):
        """حايط بفتحات: o بداية، u اتجاه، op=(u0,u1,v0,v1) نسبة للخانة بالمتر من اليسار/الگاع"""
        o=np.array(o,float);u=np.array(u,float);n=np.cross(u,[0,1.,0]);n/=np.linalg.norm(n);Y=np.array([0,1.,0]);bw=w/nb;rc=rcol or tuple(c*.92 for c in col)
        pt=lambda a,b,d=0.:o+u*a+Y*b-n*d
        for f in range(nf):
            for b in range(nb):
                a0=b*bw;b0=y0+f*fh;q=op(f,b) if callable(op) else op
                if q is None or (f,b) in skipb:s.poly(m,[pt(a0,b0),pt(a0+bw,b0),pt(a0+bw,b0+fh),pt(a0,b0+fh)],col);continue
                l,r,d,t=q[:4];l=a0+(bw-(r-l))/2+(l if len(q)>4 else 0) if l<0 else a0+l;r=l+(q[1]-q[0]) if q[0]<0 else a0+q[1];d=b0+d;t=b0+t
                for z in ([a0,b0,l,b0+fh],[r,b0,a0+bw,b0+fh],[l,b0,r,d],[l,t,r,b0+fh]):
                    if z[2]-z[0]>.01 and z[3]-z[1]>.01:s.poly(m,[pt(z[0],z[1]),pt(z[2],z[1]),pt(z[2],z[3]),pt(z[0],z[3])],col)
                for p in ([(l,d),(r,d)],[(r,d),(r,t)],[(r,t),(l,t)],[(l,t),(l,d)]):
                    (a,c),(e,g_)=p;s.poly(m,[pt(a,c),pt(e,g_),pt(e,g_,dep),pt(a,c,dep)][::-1],rc)
                s.glass([pt(l,d,dep),pt(r,d,dep),pt(r,t,dep),pt(l,t,dep)])
                e=.05
                for z in ([l,d,l+e,t],[r-e,d,r,t],[l,t-e,r,t],[l,d,r,d+e])+tuple([l+(r-l)*(i+1)/(mul+1)-e/2,d,l+(r-l)*(i+1)/(mul+1)+e/2,t] for i in range(mul)):
                    s.poly('flat',[pt(z[0],z[1],dep-.03),pt(z[2],z[1],dep-.03),pt(z[2],z[3],dep-.03),pt(z[0],z[3],dep-.03)],frame,.45,.4)
    def rail(s,x0,x1,z0,z1,y,h=1.,glass=True,col=(.15,.15,.16)):
        for a,b in(((x0,z1),(x1,z1)),((x0,z0),(x0,z1)),((x1,z1),(x1,z0))):
            P=[(a[0],y,a[1]),(b[0],y,b[1]),(b[0],y+h-.06,b[1]),(a[0],y+h-.06,a[1])]
            if glass:s.glass(P,(.32,.38,.40));s.glass(P[::-1],(.32,.38,.40))
            lx,hx=min(a[0],b[0])-.03,max(a[0],b[0])+.03;lz,hz=min(a[1],b[1])-.03,max(a[1],b[1])+.03;s.box('flat',lx,hx,y+h-.06,y+h,lz,hz,col=col,rough=.4,metal=.6)
    def sign(s,k,x0,x1,y0,y1,z):
        i=[q[0] for q in signs.S].index(k);v=i%4;s.box('flat',x0-.08,x1+.08,y0-.08,y1+.08,z-.16,z-.01,col=(.08,.08,.09),rough=.5);s.poly(f'sg{i//4}',[(x0,y0,z),(x1,y0,z),(x1,y1,z),(x0,y1,z)],fl=2,rough=.6,uv=[(0,(v+1)/4-.002),(1,(v+1)/4-.002),(1,v/4+.002),(0,v/4+.002)])
    def roof(s,x0,x1,z0,z1,y,m='conc',col=(.8,.8,.8),par=.9,pm='plas',pc=(1,1,1),ac=2,seed=1):
        s.poly(m,[(x0,y,z1),(x1,y,z1),(x1,y,z0),(x0,y,z0)],col);t=.22
        s.box(pm,x0,x1,y-.02,y+par,z1-t,z1,'d',col=pc);s.box(pm,x0,x1,y-.02,y+par,z0,z0+t,'d',col=pc);s.box(pm,x0,x0+t,y-.02,y+par,z0+t,z1-t,'dfb',col=pc);s.box(pm,x1-t,x1,y-.02,y+par,z0+t,z1-t,'dfb',col=pc);r=np.random.default_rng(seed)
        for i in range(ac):
            x=r.uniform(x0+1.5,x1-3);z=r.uniform(z0+1.5,z1-3);s.box('met',x,x+1.5,y,y+1.1,z,z+1.1,'d',col=(.85,.86,.87),rough=.5,metal=.3);s.poly('flat',[(x+.2,y+1.11,z+.9),(x+1.3,y+1.11,z+.9),(x+1.3,y+1.11,z+.2),(x+.2,y+1.11,z+.2)],(.12,.12,.13))
    def done(s,name,rat=(.45,),err=(.035,),far=True,col=700,mind=(0,.3)):
        S={a:tuple(np.concatenate(b[i]) for i in range(5)) for a,b in s.g.items()};allp=np.concatenate([x[0] for x in S.values()]);lo=allp.min(0);hi=allp.max(0);surf={};lods={};cp=[];tot=sum(len(x[4]) for x in S.values())
        for a,(P,N,U,A,T) in S.items():
            surf[a]=(P,N,U,A,T);c=comps(P,T);z=csize(P,T,c);k=T[(z[c][:,2]>.45)&~((z[c][:,2]<1.6)&(z[c][:,1]<.12))];lods[a]=[k if len(k) else T];k=T[(z[c][:,2]>.7)&(z[c][:,1]>.25)];k=k if len(k) else T[:0]
            if len(k)>12:k=simp(P,U*0,A.astype(int)*0,k,col*len(T)/tot,4.,True)
            cp.append(P[k].reshape(-1,3))
        o=len(blob);X=np.concatenate(cp);blob.extend(X.astype('<f4').tobytes());put(name,surf,lods,dict(e=list(err),z=[float(round(v,3)) for v in hi-lo],y0=float(lo[1]),col=[o,len(X)],c=[float((lo[0]+hi[0])/2),float((lo[2]+hi[2])/2)]))
        print(name,'tri',tot,'lod',[len(lods[a][0]) for a in lods],'col',len(X)//3,'size',np.round(hi-lo,1),flush=True)
        if far:impost(name)
def F4(b,x0,x1,z0,z1,y0,fh,nf,nx,nz,op,m,opz=None,back=None,**k):
    """أربع وجوه"""
    b.wall((x0,0,z1),(1,0,0),x1-x0,y0,fh,nf,nx,op,m,**k);b.wall((x1,0,z1),(0,0,-1),z1-z0,y0,fh,nf,nz,opz or op,m,**k);b.wall((x1,0,z0),(-1,0,0),x1-x0,y0,fh,nf,nx,back or op,m,**k);b.wall((x0,0,z0),(0,0,1),z1-z0,y0,fh,nf,nz,opz or op,m,**k)
def ground(b,x0,x1,z0,z1,h,signs_=None,m='slab',col=(.9,.9,.9),fr=(.1,.1,.11),nb=None):
    """طابق أرضي زجاجي بأعمدة"""
    nb=nb or max(2,round((x1-x0)/4.5));bw=(x1-x0)/nb
    b.wall((x0,0,z1),(1,0,0),x1-x0,0,h,1,nb,(.35,bw-.35,.25,h-.75),m,col,fr,.3,2)
    for o,u,w in(((x1,0,z1),(0,0,-1),z1-z0),((x0,0,z0),(0,0,1),z1-z0)):b.wall(o,u,w,0,h,1,max(2,round((z1-z0)/5)),lambda f,i:(.5,(w/max(2,round((z1-z0)/5)))-.5,.4,h-.8) if i in(0,max(2,round((z1-z0)/5))-1) else None,m,col,fr,.25,1)
    b.wall((x1,0,z0),(-1,0,0),x1-x0,0,h,1,nb,None,m,col)
# ---- عمارات سكنية حديثة ببلكونات
def flats(name,nx,nf,wall,acc,accm,rail=(.15,.15,.16),shop=None,seed=1):
    b=B();bw=4.2;w=nx*bw;d=13.;x0,x1,z0,z1=-w/2,w/2,-d/2,d/2;h0=4.2;fh=3.2
    ground(b,x0,x1,z0,z1,h0,m='slab',col=(.62,.62,.63))
    bal=lambda i:i%3!=1
    op=lambda f,i:(.55,bw-.55,.08,2.55) if bal(i) else (-1.,.9,.9,2.5)
    F4(b,x0,x1,z0,z1,h0,fh,nf,nx,3,op,'plas',opz=lambda f,i:(-1,.6,.9,2.4) if i!=1 else None,back=(-1,.8,.95,2.45),col=wall)
    b.box('conc',x0-.12,x1+.12,h0-.25,h0+.05,z0-.12,z1+.12,'',col=(.75,.75,.76))
    for i in range(nx):
        a=x0+i*bw
        if bal(i):
            for f in range(nf):
                y=h0+f*fh;b.box('conc',a+.25,a+bw-.25,y-.16,y+.06,z1,z1+1.5,'b',col=(.92,.92,.92));b.rail(a+.3,a+bw-.3,z1+.05,z1+1.45,y+.06,col=rail)
        else:b.box(accm,a+.15,a+bw-.15,h0+.05,h0+nf*fh+1.6,z1,z1+.10,'bd',col=acc,rough=.75) if 0 else [b.box(accm,a+.05,a+1.0,h0+.05,h0+nf*fh+1.5,z1,z1+.35,'bd',col=acc,rough=.7),b.box(accm,a+bw-1.0,a+bw-.05,h0+.05,h0+nf*fh+1.5,z1,z1+.35,'bd',col=acc,rough=.7)]
    y=h0+nf*fh;b.roof(x0,x1,z0,z1,y,pc=wall,ac=3,seed=seed);b.box('plas',-2.2,2.2,y,y+2.8,z0+2,z0+6,'d',col=wall)
    b.done(name)
flats('flat_a',6,6,(.96,.95,.93),(1,1,1),'wood')
flats('flat_b',5,8,(.62,.64,.67),(.95,.95,.95),'plas',seed=4)
flats('flat_c',7,5,(.93,.88,.80),(.42,.30,.22),'plas',(.1,.1,.1),seed=6)
# ---- مكاتب بزجاج
def offc(name,w,d,nf,gt,col,m='plas',fin=True,step=None,seed=2):
    b=B();fh=3.6;h0=5.;x0,x1,z0,z1=-w/2,w/2,-d/2,d/2;nx=round(w/3);nz=round(d/3)
    ground(b,x0+.6,x1-.6,z0+.6,z1-.6,h0,m='slab',col=(.5,.5,.52));b.box('plas',x0,x1,h0-.4,h0,z0,z1,'t',col=col)
    def vol(x0,x1,z0,z1,y0,nf):
        H=nf*fh
        for P in([(x0,y0,z1),(x1,y0,z1),(x1,y0+H,z1),(x0,y0+H,z1)],[(x1,y0,z1),(x1,y0,z0),(x1,y0+H,z0),(x1,y0+H,z1)],[(x1,y0,z0),(x0,y0,z0),(x0,y0+H,z0),(x1,y0+H,z0)],[(x0,y0,z0),(x0,y0,z1),(x0,y0+H,z1),(x0,y0+H,z0)]):b.glass(P,gt)
        for f in range(nf+1):y=y0+f*fh;b.box(m,x0-.12,x1+.12,y-.45 if f else y,y+.35 if f<nf else y+.9,z0-.12,z1+.12,'td' if f<nf else 'd',col=col)
        if fin:
            for s,n in((z1,1),(z0,-1)):
                for i in range(round((x1-x0)/3)+1):x=x0+(x1-x0)*i/round((x1-x0)/3);b.box('flat',x-.06,x+.06,y0,y0+H,min(s,s+n*.28),max(s,s+n*.28),'td',col=(.2,.2,.21),rough=.4,metal=.5)
            for s,n in((x1,1),(x0,-1)):
                for i in range(1,round((z1-z0)/3)):z=z0+(z1-z0)*i/round((z1-z0)/3);b.box('flat',min(s,s+n*.28),max(s,s+n*.28),y0,y0+H,z-.06,z+.06,'td',col=(.2,.2,.21),rough=.4,metal=.5)
        b.roof(x0,x1,z0,z1,y0+H+.3,par=.6,pc=col,ac=3,seed=seed)
    if step:vol(x0,x1,z0,z1,h0,step);vol(x0+w*.18,x1-.5,z0+d*.12,z1-d*.14,h0+step*fh+.3,nf-step)
    else:vol(x0,x1,z0,z1,h0,nf)
    b.done(name)
offc('off_a',24,18,7,(.10,.20,.27),(.93,.94,.95));offc('off_b',27,20,14,(.17,.22,.24),(.33,.35,.38),step=5,seed=5);offc('off_c',21,21,20,(.08,.14,.20),(.85,.82,.76),step=14,seed=8)
# ---- الفندق
b=B();w=30;d=15;x0,x1,z0,z1=-w/2,w/2,-d/2,d/2;ground(b,x0,x1,z0,z1,5.2,m='stone',col=(.75,.68,.6),fr=(.5,.38,.2))
F4(b,x0,x1,z0,z1,5.2,3.4,9,8,4,(.45,3.3,.35,2.8),'plas',opz=lambda f,i:(-1,.7,.9,2.6),col=(.94,.90,.83),frame=(.35,.27,.16))
for s in(-1,1):b.box('wood',s*11.1-1.2,s*11.1+1.2,5.2,38.5,z1,z1+.5,'bd',rough=.6)
b.box('plas',x0-.2,x1+.2,4.9,5.4,z0-.2,z1+.2,col=(.45,.33,.22));b.box('met',-6,6,4.3,4.75,z1,z1+5.5,'b',col=(.25,.2,.15),rough=.4,metal=.5)
for s in(-1,1):b.box('stone',s*5.4-.3,s*5.4+.3,0,4.3,z1+4.7,z1+5.3,'td',col=(.8,.72,.6))
b.sign('hotel',-5.6,5.6,4.85,7.6,z1+5.45);b.roof(x0,x1,z0,z1,5.2+9*3.4,pc=(.94,.9,.83),ac=5);b.sign('hotel',-7,7,37,40.4,z1+.6);b.done('hotel')
# ---- محلات: واجهة زجاج، مظلة، لوحة
def shop(name,sg,w=14.,d=11.,nf=0,m='plas',col=(.95,.95,.95),acc=(.2,.2,.2),accm='flat',kind='glass',aw=None,h=4.6,seed=1):
    b=B();x0,x1,z0,z1=-w/2,w/2,-d/2,d/2;nb=max(3,round(w/3.4));bw=w/nb
    if kind=='doors':
        b.wall((x0,0,z1),(1,0,0),w,0,h,1,nb,(.3,bw-.3,.02,3.4),m,col,dep=.3,mul=0,frame=(.2,.2,.2))
        for i in range(nb):
            a=x0+i*bw;op=1.2 if i%2==0 else 0.;b.box('shut',a+.3,a+bw-.3,.02+op*1.6,3.4,z1-.29,z1-.2,'bt',col=(.8,.82,.85),rough=.55,metal=.4)
    else:
        b.wall((x0,0,z1),(1,0,0),w,0,h,1,nb,lambda f,i:(.12,bw-.12,.35 if i!=nb//2 else .05,3.3),m,col,(.12,.12,.13),.35,1);b.box('stone',x0,x1,0,.32,z1,z1+.12,'bd',col=(.6,.6,.6)) if 0 else None
    for o,u,W_,sgn in(((x1,0,z1),(0,0,-1),d,1),((x0,0,z0),(0,0,1),d,-1)):b.wall(o,u,d,0,h,1,3,lambda f,i:(-1,.9,1.6,3.) if (i==0)==(sgn>0) and i!=1 else None,m,col)
    b.wall((x1,0,z0),(-1,0,0),w,0,h,1,3,None,m,col)
    y=h
    if nf:
        F4(b,x0,x1,z0,z1,h,3.3,nf,nb,3,(-1.05,1.05,.8,2.6),m,opz=lambda f,i:(-1,.6,.9,2.5) if i!=1 else None,col=col);y=h+nf*3.3;b.box('conc',x0-.1,x1+.1,h-.1,h+.12,z0-.1,z1+.1,col=(.8,.8,.8))
    b.box(accm,x0-.05,x1+.05,3.42,h+.55 if not nf else h-.05,z1,z1+.32,'b',col=acc,rough=.6);W2=min(w*.62,8.);b.sign(sg,-W2/2,W2/2,3.5,3.5+W2/4 if not nf else 3.5+min(W2/4,1.),z1+.52) if not nf else b.sign(sg,-2.1,2.1,3.46,4.51,z1+.52)
    if aw:
        for i in range(nb):
            a=x0+i*bw;c=aw if i%2==0 else (.95,.95,.92);b.poly('flat',[(a,3.0,z1+1.7),(a+bw,3.0,z1+1.7),(a+bw,3.4,z1+.3),(a,3.4,z1+.3)],c);b.poly('flat',[(a,3.4,z1+.3),(a+bw,3.4,z1+.3),(a+bw,3.0,z1+1.7),(a,3.0,z1+1.7)],tuple(q*.6 for q in c));b.box('flat',a,a+bw,2.8,3.0,z1+1.68,z1+1.7,col=c)
    b.roof(x0,x1,z0,z1,y,pc=col,ac=2,seed=seed,par=.7);b.done(name)
shop('s_market','market',20,14,0,'plas',(.96,.96,.95),(.05,.42,.22),aw=None);shop('s_pharm','pharm',11,10,1,'plas',(.97,.98,.98),(.9,.93,.92));shop('s_clinic','clinic',18,13,2,'plas',(.93,.96,.97),(.06,.40,.50))
shop('s_clothes','clothes',14,11,1,'stone',(.8,.78,.75),(.06,.06,.07));shop('s_food','food',16,12,0,'brick2',(1,1,1),(1,1,1),'wood',aw=(.62,.12,.09));shop('s_cars','cars',26,16,0,'plas',(.9,.91,.93),(.09,.12,.16),h=5.6)
shop('s_fix','fix',18,13,0,'conc',(.95,.93,.9),(.88,.62,.08),kind='doors');shop('s_tune','tune',18,13,0,'plas',(.30,.29,.34),(.16,.08,.3),kind='doors',seed=3);shop('s_wash','wash',15,11,0,'ftile',(.9,.95,1),(.05,.36,.72),kind='doors',seed=5)
shop('s_cafe','cafe',12,10,1,'brick',(1,1,1),(1,1,1),'wood',aw=(.25,.16,.1));shop('s_jobs','jobs',13,11,1,'plas',(.93,.92,.9),(.7,.3,.1))
shop('s_phone','phone',10,10,2,'plas',(.90,.91,.93),(.05,.16,.4));shop('s_book','book',10,10,2,'brick2',(1,1,1),(.3,.16,.1));shop('s_sweet','sweet',11,10,1,'stone',(.95,.9,.86),(.5,.09,.25),aw=(.6,.12,.3));shop('s_gym','gym',16,13,1,'plas',(.25,.26,.28),(.95,.33,.13))
# ---- فلل حديثة مكعبات
def villa(name,wall,acc,accm,flip=1,seed=1):
    b=B();f=flip;X=lambda a,c:(min(a*f,c*f),max(a*f,c*f))
    x0,x1=X(-7,5);F4(b,x0,x1,-5,5,.3,3.3,1,3,2,(.5,3.5,.15,2.7),'plas',opz=(-1.,1.,.9,2.5),col=wall);b.box('slab',x0-1,x1+1,0,.3,-6,6.5,col=(.85,.85,.85))
    u0,u1=X(-4,8);F4(b,u0,u1,-4.4,6.2,3.9,3.4,1,3,2,(.35,3.65,.3,2.9),'plas',opz=(-1.2,1.2,.7,2.7),col=acc if accm=='plas' else wall);b.box('plas',u0-.35,u1+.35,3.5,3.9,-4.75,6.55,col=(.97,.97,.97));b.box('plas',u0-.5,u1+.5,7.3,7.75,-4.9,7.0,col=(.97,.97,.97))
    a,c=X(5.2,7.6);b.box('wood',a,c,.3,3.5,5.4,5.7,'d',rough=.6);
    for z in(-4,5.6):p,q=X(7.4,7.8);b.box('conc',p,q,0,3.5,z,z+.4,'td',col=(.85,.85,.85))
    p,q=X(-7,-4.4);b.poly('conc',[(p,3.62,5),(q,3.62,5),(q,3.62,-5),(p,3.62,-5)]);b.rail(p+.1,q-.1,-4.9,4.9,3.62)
    p,q=X(-4.2,-3.);b.box(accm,p,q,.3,7.3,6.2,6.45,'b',col=(1,1,1) if accm!='plas' else (.3,.3,.32),rough=.7);b.box('met',-1,.5,7.75,8.7,-2,-1,col=(.85,.85,.86),rough=.5)
    b.done(name)
villa('vil_a',(.97,.97,.96),(.30,.31,.33),'plas');villa('vil_b',(.95,.92,.86),(.95,.92,.86),'wood',-1);villa('vil_c',(.72,.73,.75),(.97,.97,.97),'stone')
