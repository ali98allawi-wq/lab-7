# ألحان أصلية للعبة، كلها مركبة بالكود
import numpy as np
from scipy import signal
from scipy.io import wavfile
import sys
SR=32000;rng=np.random.default_rng(7)
HIJ=[0,1,4,5,7,8,10];MIN=[0,2,3,5,7,8,10];KURD=[0,1,3,5,7,8,10];BAY=[0,1.5,3,5,7,8,10];MAJ=[0,2,4,5,7,9,11]
def hz(m):return 440*2**((m-69)/12)
def note(root,sc,d):return root+12*(d//7)+sc[d%7]
def bq(x,f,t,q=.707):return signal.sosfilt(signal.butter(2,f,t,fs=SR,output='sos'),x)
C={}
def pluck(f,L,br=.5,dec=.996,body=1):
    k=(round(f,2),round(L,3),br,dec)
    if k in C:return C[k]
    n=int(L*SR);P=SR/f-.5;N=int(P);fr=P-N;x=np.zeros(n);e=rng.uniform(-1,1,N);e=signal.lfilter([1-br*.0-(.55*(1-br))],[1,-.55*(1-br)-.0],e);pos=int(N*.18)+1
    e=e-np.r_[np.zeros(pos),e[:-pos]]*.7;m=min(N,n);x[:m]=e[:m]
    a=np.zeros(N+3);a[0]=1;w=dec
    # نصف تأخير وتوليف
    a[N]-=w*.5*(1-fr);a[N+1]-=w*.5;a[N+2]-=w*.5*fr
    y=signal.lfilter([1],a,x)
    if body:y=y+.5*signal.sosfilt(signal.butter(2,[90,320],'bp',fs=SR,output='sos'),y)
    y*=np.minimum(1,np.arange(n)[::-1]/(.03*SR));y/=abs(y).max()+1e-9;C[k]=y;return y
def oud(f,L):
    n=max(L+.5,.7);a=pluck(f,n,.35,.9955);b=pluck(f*1.0035,n,.3,.995);return .6*a+.4*np.r_[np.zeros(90),b[:-90]]
def qan(f,L):
    n=max(L+.8,1.0);return .5*pluck(f,n,.85,.9975,0)+.35*pluck(f*1.004,n,.9,.9975,0)+.25*pluck(f*2,n,.8,.996,0)
def env(n,a,r):
    e=np.ones(n);A=max(1,min(n//2,int(a*SR)));R=max(1,min(n//2,int(r*SR)));e[:A]=np.sin(np.linspace(0,np.pi/2,A))**2;e[-R:]*=np.cos(np.linspace(0,np.pi/2,R))**2;return e
def ney(f,L,pf=None):
    n=int((L+.12)*SR);t=np.arange(n)/SR;v=1+.006*np.sin(2*np.pi*5.1*t)*np.clip((t-.25)/.3,0,1);g=1-.03*np.exp(-t/.035)
    if pf:g=g*(1+(pf/f-1)*np.exp(-t/.03))
    p=2*np.pi*np.cumsum(f*v*g)/SR;y=np.sin(p)+.28*np.sin(2*p)+.16*np.sin(3*p)+.05*np.sin(4*p)
    br=bq(bq(rng.normal(size=n),f*.9,'hp'),min(f*3.2,12000),'lp');y=y+.10*br*(1+2.5*np.exp(-t/.05));return y*env(n,.06,.12)*(1+.12*np.sin(2*np.pi*5.1*t+1)*np.clip((t-.25)/.3,0,1))*.6
def strg(f,L,a=.35,cut=1900):
    n=int((L+.35)*SR);t=np.arange(n)/SR;y=0
    for d in(-.007,-.003,.002,.006):
        ph=(f*(1+d)*(1+.0025*np.sin(2*np.pi*(4.7+d*60)*t+d*900)))
        y=y+signal.sawtooth(2*np.pi*np.cumsum(ph)/SR+rng.uniform(0,6))
    return bq(bq(y*.25,cut,'lp'),130,'hp')*env(n,a,.35)
def ep(f,L):
    n=int((L+.5)*SR);t=np.arange(n)/SR;return (np.sin(2*np.pi*f*t+1.3*np.exp(-t*3)*np.sin(2*np.pi*f*t))+.12*np.sin(2*np.pi*f*7*t)*np.exp(-t*14))*np.exp(-t*1.3)*env(n,.004,.25)*(1+.12*np.sin(2*np.pi*4*t))
def bass(f,L):
    n=int((L+.05)*SR);t=np.arange(n)/SR;y=np.sin(2*np.pi*f*t)+.35*bq(signal.sawtooth(2*np.pi*f*t),420,'lp');return np.tanh(1.3*y)*env(n,.008,.06)*np.exp(-t*.9)
def syn(f,L):
    n=int((L+.05)*SR);t=np.arange(n)/SR;y=signal.sawtooth(2*np.pi*f*t)+signal.sawtooth(2*np.pi*f*1.006*t+1);return bq(y*.4,2600,'lp')*np.exp(-t*6)*env(n,.004,.04)
def dum():
    t=np.arange(int(.38*SR))/SR;return np.sin(2*np.pi*(82*t+2.4*(1-np.exp(-t*34))))*np.exp(-t*9.5)+.25*bq(rng.normal(size=len(t)),700,'lp')*np.exp(-t*70)
def tek(k=1.):
    t=np.arange(int(.17*SR))/SR;r=sum(a*np.sin(2*np.pi*f*t)*np.exp(-t*d) for f,a,d in((392*k,.45,34),(905*k,.5,42),(1520*k,.3,60)));return r+.9*bq(bq(rng.normal(size=len(t)),1800*k,'hp'),8500,'lp')*np.exp(-t*75)
def riq():
    t=np.arange(int(.14*SR))/SR;return bq(rng.normal(size=len(t)),6500,'hp')*np.exp(-t*34)*.6+sum(.1*np.sin(2*np.pi*f*t)*np.exp(-t*26) for f in(6900,8230,9410))
def clap():
    t=np.arange(int(.2*SR))/SR;n=bq(bq(rng.normal(size=len(t)),900,'hp'),4200,'lp');e=sum(np.where(t>=o,np.exp(-(t-o)*(130 if o<.02 else 24)),0) for o in(0,.009,.021));return n*e
def kick():
    t=np.arange(int(.3*SR))/SR;return np.sin(2*np.pi*(48*t+3.2*(1-np.exp(-t*38))))*np.exp(-t*11)
def hat(d=60):
    t=np.arange(int(.1*SR))/SR;return bq(rng.normal(size=len(t)),8000,'hp')*np.exp(-t*d)
class T:
    def __init__(s,bpm,bars,bar=8,tail=3.):
        s.u=60/bpm/2;s.bar=bar;s.N=int(bars*bar*s.u*SR);s.d=np.zeros((s.N+int(tail*SR)+SR*4,2));s.w=np.zeros_like(s.d)
    def put(s,y,pos,g=1,pan=0,wet=.2,hum=.004):
        a=max(0,int((pos*s.u+rng.normal()*hum)*SR));n=min(len(y),len(s.d)-a)
        if n<=0:return
        q=y[:n,None]*g*np.array([np.cos((pan+1)*np.pi/4),np.sin((pan+1)*np.pi/4)])*1.3;s.d[a:a+n]+=q;s.w[a:a+n]+=q*wet
    def mel(s,ins,ph,bar,root,sc,g=1,pan=0,wet=.25,orn=0,rep=0):
        p=bar*s.bar;last=None
        for d,l in ph:
            if d is not None:
                f=hz(note(root,sc,d));L=l*s.u;v=g*(1+.12*((p%2)==0)+rng.normal()*.05)
                if ins is ney:y=ney(f,L,last)
                else:y=ins(f,L)
                if orn and l>=1 and rng.random()<orn:s.put(ins(hz(note(root,sc,d+1)),.08),p-.18,v*.55,pan,wet)
                s.put(y,p,v,pan,wet)
                if rep and l>=2:
                    for k in range(1,int(l*rep)):s.put(ins(f,L/2),p+k/rep,v*(.55 if k%2 else .7),pan,wet)
                last=f
            p+=l
        return p/s.bar
    def beat(s,pat,b0,b1,g=1,swing=0):
        for b in range(b0,b1):
            for (pos,kind,v) in pat:
                y={'D':dum,'T':tek,'K':lambda:tek(1.18)*.7,'R':riq,'C':clap,'B':kick,'H':hat,'O':lambda:hat(18)}[kind]();pan={'T':.18,'K':-.18,'R':.4,'H':-.35,'O':-.3}.get(kind,0)
                s.put(y,b*s.bar+pos+(swing if (pos%1)>0 else 0),g*v*rng.uniform(.88,1.06),pan,.12 if kind in'DB' else .22,.002)
    def out(s,name,loop=True,rt=1.5):
        n=int(rt*2.2*SR);t=np.arange(n)/SR;ir=rng.normal(size=(n,2))*np.exp(-t*6.9/rt)[:,None];ir[:,0]=bq(bq(ir[:,0],5200,'lp'),220,'hp');ir[:,1]=bq(bq(ir[:,1],5200,'lp'),220,'hp');ir/=np.sqrt((ir**2).sum(0))
        w=np.stack([signal.fftconvolve(s.w[:,c],ir[:,c])[:len(s.w)] for c in(0,1)],1);x=s.d+np.r_[np.zeros((int(.018*SR),2)),w][:len(w)]*1.1
        if loop:y=x[:s.N].copy();e=x[s.N:];m=min(len(e),s.N);y[:m]+=e[:m]
        else:y=x[:s.N+int(2.5*SR)];y[-SR:]*=np.linspace(1,0,SR)[:,None]
        y=np.stack([bq(y[:,c],35,'hp') for c in(0,1)],1);y=y/np.sqrt((y**2).mean())*10**(-17/20);y=np.tanh(y*1.15)/1.05;y*=.93/max(.93,abs(y).max())
        wavfile.write('/home/claude/snd/mus/%s.wav'%name,SR,(y*32767).astype('int16'));print(name,'%.1fs'%(len(y)/SR),'rms %.1f'%(20*np.log10(np.sqrt((y**2).mean()))),'pk %.2f'%abs(y).max())
MAQ=[(0,'D',1),(1,'T',.8),(3,'T',.75),(4,'D',.95),(6,'T',.85),(2.5,'K',.28),(5,'K',.3),(7,'K',.38),(7.5,'K',.3)]
RQ=[(i,'R',.22 if i%2 else .34) for i in range(8)]
def chord(t,ins,bar,L,root,sc,ds,g,wet=.35,**k):
    for i,d in enumerate(ds):t.put(ins(hz(note(root,sc,d)),L*t.bar*t.u,**k),bar*t.bar,g,(-.45,.4,0,.2)[i%4],wet,.003)
def menu():
    t=T(88,32);r=50;S=HIJ
    A=[(4,1),(5,1),(4,1),(3,1),(2,2),(3,1),(2,1), (1,1),(2,1),(1,1),(0,1),(0,4), (4,1),(5,1),(6,1),(7,1),(6,1),(5,1),(4,2), (3,1),(4,1),(3,.5),(2,.5),(1,1),(0,4)]
    B=[(7,3),(8,1),(7,2),(6,2), (5,2),(6,1),(5,1),(4,4), (4,2),(5,1),(4,1),(3,2),(2,2), (1,2),(2,1),(1,1),(0,4)]
    H=[(0,2,4),(3,5,7),(-1,1,3),(0,2,4)]
    for b in range(0,32,2):
        c=H[(b//2)%4];chord(t,strg,b,2,r,S,c,.15,.4,a=.5,cut=1500);t.put(strg(hz(note(r-12,S,c[0])),2*8*t.u,.4,700),b*8,.32,0,.2)
    for b in range(0,32,4):
        if b in(0,8,16,24):t.mel(oud,A,b,r,S,.75,-.1,.28,.25)
        else:t.mel(oud,A if b in(4,20) else B,b,r,S,.6,-.1,.28,.3)
    for b in(12,28):t.mel(ney,B,b,r+12,S,.36,.25,.5)
    for b in(8,24):t.mel(ney,A,b,r+12,S,.22,.3,.55)
    t.beat([(0,'D',.7),(4,'D',.5),(6,'T',.3)],4,8,.6);t.beat(MAQ,8,20,.62);t.beat(RQ,8,20,.6);t.beat([(0,'D',.7),(4,'D',.5),(6,'T',.3)],20,24,.6);t.beat(MAQ,24,32,.68);t.beat(RQ,24,32,.65);t.out('menu',True,2.0)
def jorj():
    # جورجينة عراقية 10
    t=T(212,64,10);r=57;S=BAY
    J=[(0,'D',1),(3,'T',.85),(5,'D',.95),(7,'T',.9),(2,'K',.3),(4,'K',.32),(8,'K',.36),(9,'K',.32)]
    A=[(0,3),(1,2),(2,2),(3,3), (4,3),(3,2),(2,2),(1,3), (2,3),(3,2),(2,2),(1,3), (0,5),(0,2),(-1,3)]
    A2=[(0,3),(1,2),(2,2),(3,3), (4,3),(3,2),(4,2),(5,3), (4,3),(3,2),(2,2),(1,3), (0,10)]
    B=[(7,3),(7,2),(6,2),(7,3), (5,3),(6,2),(5,2),(4,3), (4,3),(5,2),(4,2),(3,3), (3,3),(2,2),(1,2),(2,3)]
    B2=[(7,3),(8,2),(7,2),(6,3), (5,3),(6,2),(5,2),(4,3), (3,3),(4,2),(3,2),(2,3), (1,3),(2,2),(1,2),(0,3)]
    q=[A,A2,B,B2]*4
    for i,p in enumerate(q):
        b=i*4;
        t.mel(oud,p,b,r-12,S,.62,-.2,.2,.3)
        if i>=2:t.mel(qan,p,b,r,S,.34,.25,.28,.25)
        if i in(6,7,10,11,14,15):t.mel(ney,p,b,r+12,S,.24,.1,.4)
        for k in range(4):
            d=[0,3,0,0] if p in(A,A2) else [0,4,3,0];f=hz(note(r-24,S,d[k]))
            for pos,L in((0,2.5),(5,1.8),(7,2.2)):t.put(bass(f,L*t.u),(b+k)*10+pos,.42,0,.05)
        if i>=8:
            for k in range(4):chord(t,strg,b+k,1,r,S,([0,2,4],[3,5,7],[0,2,4],[0,2,4])[k] if p in(A,A2) else ([0,2,4],[2,4,6],[3,5,7],[0,2,4])[k],.09,.35,a=.1,cut=2200)
    t.beat(J,2,64,.62);t.beat([(0,'R',.35),(3,'R',.4),(5,'R',.3),(7,'R',.42),(1.5,'R',.15),(8.5,'R',.2)],8,64,.7);t.beat([(3,'C',.55),(7,'C',.6)],16,64,.42);t.out('jorjina',True,1.2)
def drive():
    t=T(118,64);r=52;S=MIN;P=[0,5,2,6];r2=r+12
    for b in range(64):
        c=P[(b//2)%4]
        if b>=4:
            for k in range(8):t.put(bass(hz(note(r-12,S,c)),.8*t.u),b*8+k,.42*(1 if k%2 else .55),0,.03,.001)
        for k,o in enumerate([0,2,4,7,4,2,4,7,9,7,4,2,4,7,4,2]):t.put(syn(hz(note(r2,S,c+o)),.5*t.u),b*8+k/2,.17 if b<48 or b>=56 else .1,.5*np.sin(k),.3,.001)
        if b%2==0:chord(t,strg,b,2,r2-12,S,(c,c+2,c+4),.11,.35,a=.25,cut=1300+900*(b>=16))
    A=[(4,1.5),(3,.5),(2,1),(1,1),(0,2),(2,2), (4,1.5),(5,.5),(4,1),(2,1),(5,4), (6,1.5),(5,.5),(4,1),(3,1),(4,2),(2,2), (3,1),(2,1),(1,1),(-1,1),(1,4)]
    B=[(7,2),(7,1),(8,1),(9,2),(8,2), (7,1),(6,1),(5,2),(4,4), (6,2),(7,1),(6,1),(5,2),(4,2), (3,1),(4,1),(3,1),(1,1),(1,2),(-1,2)]
    for b,p,i,g in((8,A,qan,.45),(12,A,qan,.45),(16,A,oud,.55),(20,A,oud,.55),(24,B,qan,.42),(28,B,qan,.42),(32,A,ney,.32),(36,B,ney,.32),(40,A,qan,.45),(44,B,qan,.45),(48,A,oud,.5),(56,B,qan,.45),(60,A,qan,.45)):
        t.mel(i,p,b*1.0*1,r2,S,g,-.15,.3,.15)
    for a,z in((8,48),(56,64)):
        t.beat([(0,'B',1),(2,'B',.95),(4,'B',1),(6,'B',.95)],a,z,.8);t.beat([(2,'C',.6),(6,'C',.6),(1,'O',.3),(3,'O',.3),(5,'O',.3),(7,'O',.3)]+[(k/2,'H',.14) for k in range(16)],max(a,16),z,.55);t.beat(MAQ,max(a,24),z,.34)
    t.beat([(k/2,'H',.14) for k in range(16)],0,8,.5);t.out('drive',True,1.4)
def night():
    t=T(74,28);r=57;S=MIN;P=[(0,2,4,6),(3,5,7,9),(-1,1,3,5),(2,4,6,8)]
    for b in range(28):
        c=P[b%4];chord(t,ep,b,1,r-12,S,c,.17,.35)
        chord(t,ep,b+.625,.35,r-12,S,c[1:],.09,.35)
        t.put(bass(hz(note(r-24,S,c[0])),2.4*t.u),b*8,.5,0,.03);t.put(bass(hz(note(r-24,S,c[0]+4)),1.2*t.u),b*8+5,.35,0,.03)
    A=[(4,1),(6,1),(7,2),(6,1),(4,1),(3,2), (4,1.5),(3,.5),(2,2),(None,1),(0,1),(2,2), (3,2),(4,1),(3,1),(1,2),(-1,2), (0,1),(1,1),(2,2),(None,4)]
    B=[(7,2),(9,1),(8,1),(7,2),(6,2), (7,1),(6,1),(4,2),(None,4), (5,1.5),(6,.5),(5,1),(4,1),(3,2),(1,2), (2,1),(1,1),(0,2),(None,4)]
    for b,p,i,g in((4,A,oud,.6),(8,B,oud,.55),(12,A,ney,.3),(16,B,ney,.3),(20,A,oud,.6),(24,B,oud,.55)):t.mel(i,p,b,r,S,g,.1,.4,.2)
    t.beat([(0,'B',.9),(3.5,'B',.5),(5,'B',.6),(2,'C',.45),(6,'C',.5)]+[(k,'H',.2) for k in range(8)]+[(k+.5,'H',.1) for k in range(8)],2,28,.6,.12);t.beat([(3,'K',.4),(7,'K',.4),(7.5,'T',.3)],8,28,.4,.1)
    n=t.N;v=rng.normal(size=n)*.0012;t.d[:n]+=v[:,None];t.out('night_fm',True,1.8)
def dabke():
    t=T(126,64);r=55;S=KURD
    D=[(0,'D',1),(1,'T',.6),(2,'D',.7),(3,'T',.85),(4,'D',1),(5,'K',.4),(6,'T',.9),(7,'T',.5),(1.5,'K',.3),(6.5,'K',.4)]
    A=[(4,.5),(4,.5),(5,.5),(4,.5),(3,1),(2,1),(3,.5),(2,.5),(1,1),(0,2), (0,.5),(1,.5),(2,.5),(3,.5),(4,1),(3,1),(2,.5),(1,.5),(2,1),(1,2), (4,.5),(4,.5),(5,.5),(4,.5),(3,1),(2,1),(3,.5),(2,.5),(1,1),(0,2), (1,.5),(2,.5),(3,1),(2,1),(1,1),(0,4)]
    B=[(7,1),(7,.5),(6,.5),(7,1),(5,1),(6,1),(6,.5),(5,.5),(4,2), (5,1),(5,.5),(4,.5),(5,1),(3,1),(4,4), (7,.5),(8,.5),(7,.5),(6,.5),(5,1),(6,1),(5,.5),(4,.5),(3,1),(4,2), (3,.5),(4,.5),(3,.5),(2,.5),(1,1),(2,1),(0,4)]
    q=[A,A,B,A]*4
    for i,p in enumerate(q):
        b=i*4;lead=[qan,oud][(i//4)%2];t.mel(lead,p,b,r if lead is qan else r-0,S,.48,-.2,.22,.2)
        if i%4>=2 or i>=8:t.mel(ney,p,b,r+12,S,.23,.25,.3)
        if i>=4:t.mel(strg if 0 else oud,p,b,r-12,S,.3,.3,.18)
        for k in range(4):
            d=([0,3,0,0] if p is A else [5,4,3,0])[k];f=hz(note(r-24,S,d))
            for pos in(0,2,3,4,6):t.put(bass(f,.8*t.u),(b+k)*8+pos,.42,0,.04,.002)
            chord(t,strg,b+k,1,r,S,(d,d+2,d+4),.07,.3,a=.08,cut=2300)
    t.beat(D,0,64,.6);t.beat(RQ,4,64,.7);t.beat([(2,'C',.55),(6,'C',.6)],16,64,.45);t.beat([(0,'B',.9),(4,'B',.9)],16,64,.5);t.out('dabke',True,1.1)
def horn():
    n=int(.62*SR);t=np.arange(n)/SR;y=0
    for f,g in((415,1),(523,.85)):
        ph=2*np.pi*f*np.cumsum(1-.02*np.exp(-t/.02))/SR;y=y+g*sum(a*np.sin(k*ph+k) for k,a in enumerate((1,.75,.7,.55,.45,.3,.22,.15,.1),1))
    y=np.tanh(y*.55);y=y+.5*signal.sosfilt(signal.butter(2,[900,2600],'bp',fs=SR,output='sos'),y);y*=env(n,.012,.05)
    ir=rng.normal(size=int(.25*SR))*np.exp(-np.arange(int(.25*SR))/SR*22);ir/=np.sqrt((ir**2).sum());z=np.r_[y,np.zeros(len(ir))];z=z+.16*signal.fftconvolve(y,ir)[:len(z)] if 0 else z+.16*np.pad(signal.fftconvolve(y,ir),(0,len(z)))[:len(z)]
    z=bq(z,200,'hp');z/=abs(z).max()/.89;wavfile.write('/home/claude/snd/mus/horn.wav',SR,(z*32767).astype('int16'));print('horn')
for k in sys.argv[1:] or ['menu','jorj','drive','night','dabke','horn']:globals()[k]()
