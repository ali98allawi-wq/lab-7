import numpy as np,cv2
# خامات 256×256 متكررة، رمادية فاتحة تنضرب باللون
N=256;rng=np.random.default_rng(7)
def noise(c,s=0):
    r=np.random.default_rng(s).random((c,c)).astype(np.float32);r=np.pad(r,3,mode='wrap');k=N//c;b=cv2.resize(r,None,fx=k,fy=k,interpolation=cv2.INTER_CUBIC);return b[3*k:3*k+N,3*k:3*k+N]
def fb(s):return noise(8,s)*.4+noise(16,s+1)*.3+noise(32,s+2)*.2+noise(64,s+3)*.1
g=lambda a:np.repeat(a[...,None],3,2)
T={}
T['plain']=g(np.full((N,N),1.))
def bricks(nx,ny,gap,mort,var,s):
    a=np.zeros((N,N,3),np.float32);bw,bh=N/nx,N/ny;r=np.random.default_rng(s)
    for j in range(ny):
        for i in range(nx+1):
            o=(j%2)*bw/2;x0,x1=i*bw-o+gap,(i+1)*bw-o-gap;y0,y1=j*bh+gap,(j+1)*bh-gap;k=1-var*r.random();t=np.array((1,1-.04*r.random(),1-.08*r.random()))
            for sx in(0,N,-N):
                a0,b0=int(max(0,round(x0+sx))),int(min(N,round(x1+sx)))
                if b0>a0:
                    if i==nx and sx!=0:continue
                    a[int(round(y0)):int(round(y1)),a0:b0]=k*t
    m=a.sum(2)==0;a*= (.9+.2*fb(s))[...,None];a[m]=mort*(.9+.2*fb(s+9))[m][:,None] if False else mort
    e=np.zeros((N,N),np.float32);return a
T['brick']=bricks(8,24,1,np.array((.72,.68,.62)),.34,1) # 2م × 2م : طابوقة 25×8 سم
T['stone']=bricks(4,8,1,np.array((.66,.64,.6)),.14,2) # 2.5م
T['plaster']=g(.86+.16*fb(11))
w=np.zeros((N,N),np.float32)
for i in range(16):
    k=.72+.28*np.random.default_rng(i).random();w[:,i*16:i*16+16]=k;w[:,i*16]=.42
st=cv2.resize(np.random.default_rng(3).random((8,N)).astype(np.float32),(N,N),interpolation=cv2.INTER_CUBIC);T['wood']=g(w*(.86+.2*st)) # 2م
x=np.arange(N)/N;T['metal']=g(np.tile(.86+.14*np.sin(x*2*np.pi*10),(N,1)).astype(np.float32)*(.94+.1*fb(21)))
t=np.ones((N,N),np.float32)
for j in range(4):
    for i in range(4):t[j*64:j*64+64,i*64:i*64+64]=.9+.1*np.random.default_rng(j*4+i).random()
t[::64]=.66;t[:,::64]=.66;T['tile']=g(t*(.94+.1*fb(31)))
a=.80+.18*fb(41)+.16*(np.random.default_rng(5).random((N,N))-.5);T['asphalt']=g(a.astype(np.float32))
T['concrete']=g(.84+.12*fb(51)+.05*(np.random.default_rng(6).random((N,N)).astype(np.float32)-.5))
gl=np.ones((N,N),np.float32);gl*=np.linspace(1.15,.75,N)[:,None];T['glass']=g(gl)
gr=.62+.3*fb(61)+.34*(cv2.GaussianBlur(np.random.default_rng(8).random((N,N)).astype(np.float32),(0,0),.8)-.5)*2;T['grass']=g(gr)
la=np.full((N,N),.95,np.float32);yy,xx=np.mgrid[0:N,0:N];d=((xx+yy)%32<9)|((xx-yy)%32<9);la[~d]=.16;T['lattice']=g(la) # 1م
T['sign']=T['plain'];T['roof']=g(.78+.24*fb(71));T['glow']=T['plain']
T['leaf']=g(.5+.55*fb(81)+.25*(noise(64,82)-.5))
import mb
K=sorted(mb.LY,key=mb.LY.get);strip=np.concatenate([np.clip(T[k]*235,0,255) for k in K],0).astype(np.uint8)
from PIL import Image
Image.fromarray(strip).save('surf.webp',quality=78,method=6)
import os;print(strip.shape,os.path.getsize('surf.webp'))
