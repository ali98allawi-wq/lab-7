import numpy as np,os
from scipy.io import wavfile
from scipy import signal
R='/home/claude/snd/raw/';O='/home/claude/snd/out/';SR=44100
def rd(i):return wavfile.read(R+i+'.wav')[1].astype(float)/32768
def hp(x,f,o=4):return signal.sosfiltfilt(signal.butter(o,f,'hp',fs=SR,output='sos'),x)
def lp(x,f,o=4):return signal.sosfiltfilt(signal.butter(o,f,'lp',fs=SR,output='sos'),x)
def seg(x,a,b):return x[int(a*SR):int(b*SR)].copy()
def fade(x,i=.003,o=.05):
    n=max(1,int(i*SR));m=max(1,int(o*SR));x=x.copy();x[:n]*=np.linspace(0,1,n);x[-m:]*=np.linspace(1,0,m)**1.5;return x
def norm(x,rms=None,pk=.89):
    if rms is not None:
        x=x/np.sqrt((x**2).mean())*10**(rms/20);p=abs(x).max()
        if p>pk:x=np.where(abs(x)>.6,np.sign(x)*(.6+(pk-.6)*np.tanh((abs(x)-.6)/(pk-.6))),x)
        return x
    return x/abs(x).max()*pk
def loop(x,c=1.5):
    n=int(c*SR);t=np.linspace(0,np.pi/2,n);y=x[n:].copy();y[-n:]=y[-n:]*np.cos(t)+x[:n]*np.sin(t);return y
def loopc(x,c=.25):  # tonal: align by correlation
    n=int(c*SR);best=None;N=len(x)
    for e in range(N-int(.25*SR),N,8):
        s=np.dot(x[:n:4],x[e-n:e:4])/np.sqrt((x[e-n:e:4]**2).sum());best=max(best or (-9,0),(s,e))
    e=best[1];t=np.linspace(0,1,n);y=x[n:e].copy();y[-n:]=y[-n:]*(1-t)+x[:n]*t;return y
def wr(n,x):
    wavfile.write(O+n+'.wav',SR,(np.clip(x,-1,1)*32767).astype('int16'));print(n,'%.2fs'%(len(x)/SR),'pk %.2f'%abs(x).max())
wr('rain',norm(loop(hp(seg(rd('177479'),44,72),90),2),-22))
t=rd('194364');wr('thunder1',fade(norm(seg(t,13.35,23)),.01,3));wr('thunder2',fade(norm(seg(t,24.2,33),),.6,3))
def steps(x,band,k,gap,L,pre):
    y=hp(x,band);e=np.sqrt(np.convolve(y**2,np.ones(441)/441,'same'));p,_=signal.find_peaks(e,distance=int(gap*SR),height=np.percentile(e,99)*.35)
    p=[q for q in p if q>pre*SR+10 and q+L*SR<len(x)];h=np.array([e[q] for q in p]);md=np.median(h);print(len(p),'steps')
    p=[q for q,_ in sorted(zip(p,h),key=lambda z:abs(np.log(z[1]/md)))][:k];return [fade(y[int(q-pre*SR):int(q+L*SR)],.004,.08) for q in sorted(p)]
w=lp(rd('244592'),7300);W=steps(w,110,6,.35,.26,.12)
r=rd('456038');Q=steps(r,70,6,.27,.22,.07)
for i,s in enumerate(W):wr('walk%d'%(i+1),norm(s,pk=.8))
for i,s in enumerate(Q):wr('run%d'%(i+1),norm(s,pk=.85))
def seq(S,g,n):
    o=np.zeros(int((n*g+.5)*SR))
    for i in range(n):
        s=S[(i*5+i//6)%len(S)];s=s/abs(s).max()*.8;a=int(i*g*SR);o[a:a+len(s)]+=s
    return o
wr('walk_demo',seq(W,.52,9));wr('run_demo',seq(Q,.32,14))
d=rd('556691');wr('door_open_a',fade(norm(hp(seg(d,.28,1.5),40)),.01,.2));wr('door_close_a',fade(norm(hp(seg(d,3.72,4.4),30)),.02,.2))
wr('door_open_b',fade(norm(hp(seg(rd('260078'),.07,.92),40)),.005,.06));wr('door_close_b',fade(norm(seg(rd('340539'),.095,.42)),.002,.1))
wr('crash',fade(norm(seg(rd('332056'),0,.3)),.001,.05));wr('bump',fade(norm(seg(rd('566117'),.002,.2)),.001,.05))
l=rd('362944');wr('start_a',fade(norm(hp(seg(l,11.85,15.6),35)),.01,.7));wr('start_b',fade(norm(hp(seg(rd('498217'),1.25,5.1),35)),.005,.3))
wr('stop_a',fade(norm(hp(seg(rd('401557'),.25,1.95),30)),.15,.15));wr('stop_b',fade(norm(hp(seg(l,3.2,5.5),35)),.2,.3))
wr('idle',norm(loopc(hp(seg(rd('369053'),0,6.5),30)),-19))
wr('truck',norm(loopc(hp(rd('535043'),30)),-19))
c=rd('332784');
f,_,S=signal.spectrogram(seg(c,120,215),SR,nperseg=8192);m=S.mean(1);b=(f>2500)&(f<6500);k=np.argsort((m[b]/signal.medfilt(m[b],31)))[-4:];print('beep',f[b][k])
for a in range(0,400,20):
    s=hp(seg(c,a,a+20),150);print(a,'%.1f'%(20*np.log10(np.sqrt((s**2).mean()))),end=' ')
print()
g=522299;n=rd('522299');wr('night',norm(loop(hp(seg(n,60,92),200),2),-26))
cc=hp(seg(c,130,160),120)
for _ in range(2):cc=signal.filtfilt(*signal.iirnotch(2832,25,SR),cc)
wr('city',norm(loop(cc,2),-24))
wr('click',np.concatenate([norm(rd('370962'))[:340],np.zeros(1500)]))
j=hp(rd('494797'),120);j=fade(norm(j,-17,.8),.01,.08);wr('jump',j)
s=max(W,key=lambda z:(z**2).sum());s=s/abs(s).max();T=np.arange(int(.28*SR))/SR;th=np.sin(2*np.pi*(95*T-90*T*T))*np.exp(-T*17)
s=np.pad(s,(0,max(0,len(th)+2000-len(s))));o=int(.12*SR)
z=s.copy();e=min(len(z)-o+900,len(th));z[o-900:o-900+e]+=th[:e]*.7;z[o-300:]+=.6*s[:len(s)-o+300][:len(z)-o+300] if False else 0
wr('land',fade(norm(z[int(.05*SR):]),.003,.1))
