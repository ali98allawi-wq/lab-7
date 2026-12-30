# طلقات حقيقية من ملفات علي: قريب بأكثر من نسخة، وبعيد مكتوم بصدى
import numpy as np,subprocess,struct,json,wave
from scipy.signal import butter,sosfiltfilt,sosfilt,fftconvolve,resample_poly
SR=32000; BIN='/home/claude/lab-7/town/data/gsnd.bin'; D='/tmp/gs/'
def rd(f): return np.frombuffer(subprocess.run(['ffmpeg','-nostdin','-v','error','-i',D+f+'.wav','-ac','1','-ar',str(SR),'-f','s16le','-'],capture_output=True).stdout,'<i2').astype(float)/32768
def bp(x,f,k): return sosfilt(butter(2,f,k,fs=SR,output='sos'),x)
def fade(x,L,f=.25):
    x=x[:int(L*SR)]; x=np.pad(x,(0,max(0,int(L*SR)-len(x)))).copy(); n=int(f*SR); x[-n:]*=np.cos(np.linspace(0,np.pi/2,n))**2; x[:16]*=np.linspace(0,1,16); return x
def onset(x,a,b,th=.25):
    s=x[int(a*SR):int(b*SR)]; i=np.argmax(np.abs(s)>th*np.abs(s).max()); return int(a*SR)+max(0,i-24)
def nm(x,p=.93): return x/np.abs(x).max()*p
def join(at,tl,ms=12):
    """بداية طلقة + ذيل طلقة ثانية"""
    n=int(ms/1000*SR); w=np.linspace(0,1,n); y=np.concatenate([at[:-n],at[-n:]*(1-w)+tl[:n]*w,tl[n:]]); return y
def thump(x,f0,f1,g,d=.07):
    t=np.arange(len(x))/SR; ph=2*np.pi*np.cumsum(f1+(f0-f1)*np.exp(-t/.025))/SR; return np.tanh((x+np.sin(ph)*np.exp(-t/d)*g*np.minimum(1,t/.001))*1.15)
def pitch(x,k): return np.interp(np.arange(0,len(x)-1,k),np.arange(len(x)),x)
O={}
m1=rd('m1'); m3=rd('m3')
def burst(x,T,gap,name,th,L):
    P=[onset(x,t-.03,t+.03) for t in T]; k=int(gap*SR)-40; tl=x[P[-1]+k:]
    for i,p in enumerate((P[0],P[2],P[3])): O[name+('' if i==0 else '_%d'%(i+1))]=nm(fade(thump(join(x[p:p+k],tl*np.abs(x[p+k-300:p+k]).max()/max(np.abs(tl[:300]).max(),1e-3)*.9 if 0 else tl),*th),L))
burst(m1,(.31,.39,.465,.55),.075,'ak47',(150,50,.40),1.25)
burst(m3,(.12,.20,.285,.37,.45),.075,'ak74',(175,62,.28),.85)
for i,(f,k) in enumerate((('z_gunshots-07',1.),('z_gunshots-10',1.),('z_gunshots-06',1.))):
    x=rd(f); p=onset(x,0,.4); y=x[p:]; O['g17'+('' if i==0 else '_%d'%(i+1))]=nm(fade(thump(pitch(y,k),210,85,.22,.045),.75))
def far(f,name,cut,L,k=1.,at=.010):
    x=rd(f); p=onset(x,0,.4); y=pitch(x[p:],k); y=bp(bp(y,cut,'low'),cut*1.5,'low'); y=bp(y,55,'high'); t=np.arange(len(y))/SR; y*=np.minimum(1,t/at)
    # انعكاس البنايات
    r=np.zeros(int(1.2*SR)); r[0]=1
    for d,g in((.13,.38),(.27,.30),(.44,.22),(.71,.14),(1.02,.08)): r[int(d*SR)]=g
    O[name]=nm(fade(fftconvolve(y,r),L,.6),.90)
far('z_rifle-gunshot-echo-1','ak47_f',1500,2.3,.94); far('z_rifle-gunshot-3','ak74_f',1800,2.1); far('z_gunshot-echo-6','g17_f',1700,1.9,1.12)
s=rd('z_gunshot-silenced-1'); p=onset(s,0,.5); y=bp(pitch(s[p:],.72),1900,'low'); O['im_body']=nm(fade(thump(y,130,55,.7,.05),.30,.12),.85)
b=open(BIN,'rb').read(); n=struct.unpack('<I',b[:4])[0]; J=json.loads(b[4:4+n]); K={k:b[4+n+v[0]:4+n+v[0]+v[1]] for k,v in J.items() if k not in O}
idx={};o=b''
DR={'ak47':2.0,'ak74':3.0,'g17':1.3}
for k in O:
    g=DR.get(k.split('_')[0],1.) if not k.endswith('_f') and k!='im_body' else 1.
    if g>1: O[k]=nm(np.tanh(O[k]*g),.95)
O['g17_2']=nm(np.tanh(O['g17_2']*2),.95)
for k,x in O.items():
    subprocess.run(['ffmpeg','-nostdin','-v','error','-y','-f','s16le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','4','/tmp/x.ogg'],input=(np.clip(x,-1,1)*32767).astype('<i2').tobytes(),check=True); K[k]=open('/tmp/x.ogg','rb').read()
    e=np.sqrt(np.mean(x[:int(.12*SR)]**2)); X=np.abs(np.fft.rfft(x)); fr=np.fft.rfftfreq(len(x),1/SR); print(k,'%.2fs rms120 %.2f centroid %d kb %d'%(len(x)/SR,e,(X*fr).sum()/X.sum(),len(K[k])//1024))
    w=wave.open(f'/tmp/gs/out_{k}.wav','wb'); w.setparams((1,2,SR,0,'NONE','')); w.writeframes((np.clip(x,-1,1)*32767).astype('<i2').tobytes()); w.close()
for k,d in K.items(): idx[k]=[len(o),len(d)]; o+=d
j=json.dumps(idx).encode(); open(BIN,'wb').write(struct.pack('<I',len(j))+j+o); print(len(o)//1024,'KB',list(idx))
