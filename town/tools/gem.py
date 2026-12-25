"""رمز العملة النادرة المؤقت: بلورة سداسية بأوجه، تركوازي وبنفسجي"""
import numpy as np,cv2,io
from PIL import Image
S=1024;c=np.array([512,512.]);hx=lambda r,k=1.:[c+r*np.array([np.sin(a)*.90,-np.cos(a)*k]) for a in np.arange(6)*np.pi/3]
O=hx(440,1.04);I=hx(225,1.0);im=np.zeros((S,S,4),np.float32)
def poly(P,col,al=255):
    m=np.zeros((S,S),np.uint8);cv2.fillPoly(m,[np.round(np.array(P)*16).astype(int)],255,cv2.LINE_AA,4);a=(m/255.)[...,None]*al/255;im[...,:3]=im[...,:3]*(1-a)+np.array(col,np.float32)*a;im[...,3:]=np.maximum(im[...,3:],a*255)
poly(hx(488,1.04),(24,20,58))
cols=[(126,240,226),(52,196,206),(64,112,214),(96,62,190),(128,74,214),(104,190,236)]
for i in range(6):poly([O[i],O[(i+1)%6],I[(i+1)%6],I[i]],cols[i])
poly(I,(176,248,242));poly([I[0],I[1],I[2],c],(222,255,252));poly([I[3],I[4],c],(150,160,244));poly([I[2],I[3],c],(120,214,236))
for i in range(6):cv2.line(im,tuple(O[i].astype(int).tolist()),tuple(I[i].astype(int).tolist()),(236,255,255,255),7,cv2.LINE_AA)
s=c+np.array([-120,-150]);poly([s+[0,-95],s+[17,-17],s+[95,0],s+[17,17],s+[0,95],s+[-17,17],s+[-95,0],s+[-17,-17]],(255,255,255))
z=cv2.resize(im,(192,192),interpolation=cv2.INTER_AREA).clip(0,255).astype(np.uint8);Image.fromarray(z).save('/tmp/gem.png')
b=np.full((230,520,3),(40,32,26),np.uint8)
x=20
for n in(192,96,48,24):q=cv2.resize(z,(n,n),interpolation=cv2.INTER_AREA).astype(float);a=q[...,3:]/255;b[20:20+n,x:x+n]=b[20:20+n,x:x+n]*(1-a)+q[...,2::-1]*a;x+=n+20
cv2.imwrite('/tmp/gemv.png',b)
