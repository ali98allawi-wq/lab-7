import numpy as np,cv2,pickle,math,random
from scipy import ndimage as nd
import plan
from plan import P as PP
from net import S,PX0
g=pickle.load(open("g0.pkl",'rb'));w1=pickle.load(open('w1.pkl','rb'));kit=pickle.load(open('kit.pkl','rb'));z=np.load('sd.npz')
E,G,D,GX0,GZ0=g['E'],g['G'],g['D'],g['X0'],g['Z0'];ox,oz,R=float(z['ox']),float(z['oz']),float(z['R'])
def gy(x,zz):return float(nd.map_coordinates(G,[[(zz-GZ0)/D],[(x-GX0)/D]],order=1,mode='nearest')[0])
def SD(n,x,zz):return float(nd.map_coordinates(z[n],[[(zz-oz)/R-.5],[(x-ox)/R-.5]],order=1,mode='nearest')[0])
Z={k:z[k] for k in('sd','dr','city','sand','din','hill')}
def sm(n,x,zz):
    a=Z[n];i=int(np.clip((zz-oz)/R,0,a.shape[0]-1));j=int(np.clip((x-ox)/R,0,a.shape[1]-1));return float(a[i,j])
# إشغال بدقة 1م
ow,oh=a_=(3920+140),(3360+420);occ=np.zeros((oh,ow),np.uint8)
up=lambda a:cv2.resize(a,(ow,oh),interpolation=cv2.INTER_LINEAR)
occ[(up(Z['sd'])<2.75)|(up(Z['dr'])<3.0)|(up(Z['din'])<12)|((up(Z['sand'])>.5))]=1
I=lambda x,zz:(int(round(x-ox)),int(round(zz-oz)))
def rect(x0,z0,x1,z1,v=2):a,b=I(x0,z0),I(x1,z1);occ[b[1]*0+a[1]:b[1],a[0]:b[0]]=v
for n,(px,py) in plan.PLACES.items():x,rz=PP(px,py);rect(x-50,rz-89,x+50,rz-6)
mx,mz=PP(*plan.MOSQUE);rect(mx-50,mz-103,mx+50,mz-6)
for p in plan.PARKS:rect(*PP(p[0],p[1]),*PP(p[2],p[3]),3)
rc=PP(*plan.ROUND[:2]);cv2.circle(occ,I(*rc),int(plan.ROUND[2]*S),3,-1)
cv2.fillPoly(occ,[np.int32([I(*PP(*p)) for p in plan.AIR])],4)
for a,b,hx,hz,an in plan.QUAY:x,zz=PP(a,b);cv2.circle(occ,I(x,zz),3,1,-1)
for d in w1['DECK']:
    if d['ty']!='t':cv2.polylines(occ,[np.int32([I(q[0],q[2]) for q in d['p']])],False,1,int(d['w']*2+3))
rng=random.Random(11);INST=[]
Hs=['h1','h2','h3','h4','h5']
def zone(px,py,x,zz,c):
    h=sm('hill',x,zz)
    if h>.03:return 'hills'
    if py>588:return 'depot'
    if px>930:return 'coast'
    if 448<px<700 and 258<py<412:return 'core'
    if 366<px<500 and 412<py<485:return 'old'
    if px>815 and py<200:return 'nport'
    if 572<px<760 and 400<py<560:return 'mid'
    return 'town'
MIX=dict(hills=dict(h4=4,h2=4,h1=2,h3=1),depot=dict(w1=3,s5=1),coast=dict(h4=4,h2=3,a5=1,s2=1,h1=2),core=dict(a1=3,a2=4,a5=3,s1=2,s2=3,s3=3,s4=3,s6=3,a4=2,a3=.9),old=dict(a4=4,h5=4,s1=2,s2=2,s5=2,h3=2),nport=dict(h3=3,s5=2,w1=1,h1=2,s1=1),mid=dict(a1=4,a2=2,s3=2,s4=2,s5=2,a4=1,h1=1,a5=1),town=dict(h1=4,h3=3,h5=2,s1=1,s2=1,s5=1.4,a1=1.6,h2=2,s6=.7))
def free(cx,cz,an,w,f0,b0):
    c,s=math.cos(an),math.sin(an);nx,nz=max(2,int(w/1.5)),max(2,int((f0+b0)/1.5));u=np.linspace(-w/2,w/2,nx+1);v=np.linspace(-b0,-f0-.25,nz+1);U,V=np.meshgrid(u,v)
    X=np.round(cx+U*c+V*s-ox).astype(int);Zz=np.round(cz-U*s+V*c-oz).astype(int);return not occ[np.clip(Zz,0,oh-1),np.clip(X,0,ow-1)].any()
def mark(cx,cz,an,w,b0,v=5):
    c,s=math.cos(an),math.sin(an);P=[(cx+u*c+q*s-ox,cz-u*s+q*c-oz) for u,q in((-w/2,-.3),(w/2,-.3),(w/2,-b0),(-w/2,-b0))];cv2.fillPoly(occ,[np.int32(np.round(P))],v)
ntow=0;order=sorted(E,key=lambda e:-e['c'])
last={}
for e in order:
    if e['c']==0 or e['tun']:continue
    q,s=e['q'],e['s'];Lg=s[-1]
    for side in(1,-1):
        t=4.
        while t<Lg-4:
            i=min(max(1,np.searchsorted(s,t)),len(s)-1);d=(q[i]-q[i-1]);d/=np.linalg.norm(d);p=q[i-1]+d*(t-s[i-1])
            px,py=p[0]/S+PX0,p[1]/S;zn=zone(px,py,*p,e['c']);mix=dict(MIX[zn])
            if e['c']==1 and zn in('town','mid'):
                for k in Hs:mix[k]=mix.get(k,.6)*1.6
            if e['c']==3 and zn=='town':mix=dict(a1=3,a2=1,s3=1,s6=1,h1=1,s5=1)
            n=np.array((-d[1],d[0]))*side;done=False
            ks=list(mix);ks=[k for k in ks if not(k=='a3' and ntow>=13)];tries=[]
            while ks and len(tries)<4:k=rng.choices(ks,[mix[x_] for x_ in ks])[0];ks.remove(k);tries.append(k)
            if last.get((id(e),side)) in tries[:1] and len(tries)>1:tries=tries[1:]+tries[:1]
            for k in tries:
                K=kit[k];tc=t+K['w']/2
                if tc+K['w']/2>Lg+2:continue
                i=min(max(1,np.searchsorted(s,tc)),len(s)-1);d=(q[i]-q[i-1]);d/=np.linalg.norm(d);p=q[i-1]+d*(tc-s[i-1]);n=np.array((-d[1],d[0]))*side
                off=e['w']/2+3.12;c0=p+n*off;an=math.atan2(-n[0],-n[1])
                if not free(*c0,an,K['w']-.2,0,K['back']):continue
                c_,s_=math.cos(an),math.sin(an);ys=[gy(c0[0]+u*c_+v*s_,c0[1]-u*s_+v*c_) for u in(-K['w']/2,0,K['w']/2) for v in(0,-K['back']/2,-K['back'])]
                if max(ys)-min(ys)>7 or min(ys)<-1:continue
                y0=ys[3];base=y0 if max(ys)-min(ys)>.3 else 0.;base=max(base,0.)
                INST.append(dict(k=k,x=c0[0],z=c0[1],a=an,y=base,sl=max(ys)-min(ys)>.3,ti=rng.randrange(len(K['tints'])),v=rng.randrange(4),lo=min(ys)));mark(*c0,an,K['w'],K['back']);ntow+=k=='a3';last[(id(e),side)]=k
                gap=.25 if zn in('core','old') else rng.uniform(.6,2.6) if K['cls']=='house' else rng.uniform(.3,1.6)
                if zn=='hills':gap=rng.uniform(4,16)
                if zn=='depot':gap=rng.uniform(5,14)
                t=tc+K['w']/2+gap;done=True;break
            if not done:t+=3
import collections
print(len(INST),collections.Counter(i['k'] for i in INST))
# ---- أرضية مستوية جوّه كل بيت بالجبل، حتى الجبل ما يغطيه
BD=np.full(G.shape,1e9);BY=np.zeros(G.shape)
for q in INST:
    K=kit[q['k']];w,b=K['w']/2+1.5,K['back']+2.;c_,s_=math.cos(q['a']),math.sin(q['a'])
    if q['y']==0. and q['lo']>-.3 and not q.get('sl'):continue
    i0,i1=int((q['x']-34-GX0)//D),int((q['x']+34-GX0)//D)+1;j0,j1=int((q['z']-34-GZ0)//D),int((q['z']+34-GZ0)//D)+1
    I_,J_=np.meshgrid(np.arange(i0,i1+1),np.arange(j0,j1+1));X=GX0+I_*D-q['x'];Zq=GZ0+J_*D-q['z'];u=X*c_-Zq*s_;v=X*s_+Zq*c_
    du=np.maximum(np.abs(u)-w,0);dv=np.maximum(np.maximum(-b-v,v+.5),0);d_=np.hypot(du,dv)
    d_=np.where(v>1.2,1e9,d_)
    B_=BD[j0:j1+1,i0:i1+1];Y_=BY[j0:j1+1,i0:i1+1];m=d_<B_;B_[m]=d_[m];Y_[m]=q['y']-.06
# الشوارع نفسها ما تتغير
vv=np.stack(np.meshgrid(GX0+np.arange(G.shape[1])*D,GZ0+np.arange(G.shape[0])*D),2);nr=np.vectorize(lambda x,z:sm('sd',x,z))(vv[...,0],vv[...,1])
t_=np.clip((BD-5.)/9.,0,1);t_=t_*t_*(3-2*t_);t_=np.where((nr<3.2)&(BD<1e8),1.,t_);ch=(t_<1);print('قطع أرض تعدلت',int(ch.sum()));G[:]=np.where(ch,BY*(1-t_)+G*t_,G)
g['G']=G;pickle.dump(g,open('g.pkl','wb'))
bad=0
for q in INST:
    K=kit[q['k']];c_,s_=math.cos(q['a']),math.sin(q['a']);ys=[gy(q['x']+u*c_+v*s_,q['z']-u*s_+v*c_) for u in(-K['w']/2,0,K['w']/2) for v in(-K['back']/2,-K['back'])];q['bad']=max(ys)>q['y']+1.;bad+=q['bad']
INST=[q for q in INST if not q['bad']];print('بيوت مدفونة انشالت',bad)
# ---- أعمدة، نخل، شجر
LAMP=[];PALM=[];TREE=[];PINE=[]
lines=[]
bl=np.zeros_like(occ) # أبواب الساحات: ما نحط شي گدامها
for n_,(px,py) in plan.PLACES.items():x,rz=PP(px,py);a,b=I(x-49,rz-14),I(x+49,rz-5);bl[a[1]:b[1],a[0]:b[0]]=1
def ok(x,zz,r=1.0):return True
used=[]
def far(x,zz,r):
    for u in used[-400:]:
        if (u[0]-x)**2+(u[1]-zz)**2<r*r:return False
    return True
for e in order:
    if e['c']==0 or e['tun']:continue
    q,s=e['q'],e['s'];Lg=s[-1]
    if Lg<38:continue
    for side in((1,-1) if e['c']>=2 else (1,)):
        t=17. if side>0 else 31.;run=[]
        while t<Lg-14:
            i=min(max(1,np.searchsorted(s,t)),len(s)-1);d=(q[i]-q[i-1]);d/=np.linalg.norm(d);p=q[i-1]+d*(t-s[i-1]);n=np.array((-d[1],d[0]))*side;o=e['w']/2+.75;P=p+n*o
            indeck=any(a-6<t<b+6 for a,b,_ in e['decks']);a_=I(*P)
            if not indeck and sm('sd',*P)>-.6 and bl[a_[1],a_[0]]==0 and far(*P,11):
                y=max(0,gy(*P));y+=.14 if sm('city',*P)>.6 else -.05;LAMP.append((P[0],y,P[1],math.atan2(-n[0],-n[1])));used.append(P);run.append(len(LAMP)-1)
            else:
                if len(run)>1:lines.append(run)
                run=[]
            t+=34
        if len(run)>1:lines.append(run)
        # شجر بين الأعمدة
        if e['c']>=2 or rng.random()<.45:
            t=25. if side>0 else 40.
            while t<Lg-14:
                i=min(max(1,np.searchsorted(s,t)),len(s)-1);d=(q[i]-q[i-1]);d/=np.linalg.norm(d);p=q[i-1]+d*(t-s[i-1]);n=np.array((-d[1],d[0]))*side;P=p+n*(e['w']/2+.95);a_=I(*P)
                if not any(a-6<t<b+6 for a,b,_ in e['decks']) and sm('sd',*P)>-.4 and bl[a_[1],a_[0]]==0 and far(*P,7) and sm('city',*P)>.6:
                    used.append(P);(PALM if e['c']>=2 and (e['c']==3 or rng.random()<.6) else TREE).append((P[0],.1,P[1],rng.uniform(.8,1.15) if True else 1))
                t+=17 if e['c']>=2 else 34
# نخل الشاطئ
din=Z['din'];sand=Z['sand'];r=np.random.default_rng(3)
def scatter(n,f,mind,arr,sc):
    c=0;pts=[]
    from scipy.spatial import cKDTree
    X=r.uniform(20,3760,n);Q=r.uniform(-330,3200,n);cell={}
    for x,zz in zip(X,Q):
        a=I(x,zz)
        if occ[a[1],a[0]] and not f.__name__=='beach':continue
        if not f(x,zz):continue
        k=(int(x/mind),int(zz/mind))
        if any((x-u)**2+(zz-v)**2<mind*mind for i in(-1,0,1) for j in(-1,0,1) for u,v in cell.get((k[0]+i,k[1]+j),[])):continue
        cell.setdefault(k,[]).append((x,zz));arr.append((x,gy(x,zz)-.1,zz,r.uniform(*sc)))
def beach(x,zz):return sm('sand',x,zz)>.55 and sm('din',x,zz)>38 and sm('sd',x,zz)>4
def wild(x,zz):h=gy(x,zz);return sm('hill',x,zz)>.06 and sm('sd',x,zz)>5 and sm('dr',x,zz)>3 and h>1 and h<135
def lot(x,zz):return sm('hill',x,zz)<.06 and sm('sd',x,zz)>7 and sm('din',x,zz)>20 and sm('sand',x,zz)<.3
scatter(16000,beach,13,PALM,(.85,1.25));nb=len(PALM);scatter(30000,wild,15,TREE,(1.0,1.9));scatter(14000,lot,9,TREE,(.8,1.35))
print('أعمدة',len(LAMP),'خطوط',len(lines),'نخل',len(PALM),'شجر',len(TREE))
pickle.dump(dict(INST=INST,LAMP=LAMP,LINES=lines,PALM=PALM,TREE=TREE,occ=occ),open('p.pkl','wb'))
