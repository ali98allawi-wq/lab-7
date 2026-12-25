import sys;sys.path.insert(0,'.')
import builtins,numpy as np
_o=builtins.open;builtins.open=lambda p,*a,**k:_o('/tmp/ship/kit.bin' if str(p).endswith('kit.bin') else p,*a,**k)
from ship1 import *
builtins.open=_o
from bake import shot
import cv2
def pic(T,eye,at,fov=55,W=640,H=440):
    n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]);l=np.linalg.norm(n,axis=1,keepdims=True);n=n/np.maximum(l,1e-9);P=T.reshape(-1,3);N=np.repeat(n,3,0);h=np.clip(.35+.5*abs(n@np.array([.3,.8,.5])),0,1)
    return shot([dict(p=P,n=N,u=np.zeros((len(P),2)),t=np.arange(len(P)).reshape(-1,3),m=dict(col=[1,1,1,1],raw=np.array([.8,.75,.65]),two=True),im=None)],lambda q:None,W,H,0,0,eye=np.array(eye,float),at=np.array(at,float),fov=fov)
I=[]
for T in(R,C):
    I.append(np.hstack([pic(T,(4.5,10.5,-9.5),(1.5,6,-13.5)),pic(T,(1.6,5.6,-17.2),(1.6,5.4,-12)),pic(T,(9,4.5,-16),(3.8,3,-13.4),40)]))
cv2.imwrite('/tmp/ship/v.jpg',np.vstack(I))
