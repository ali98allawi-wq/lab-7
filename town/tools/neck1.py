from av import *
b=open(D0+'data/fit.bin','rb').read();a,zl,rl=struct.unpack('<3I',b[:12]);H=json.loads(b[12:12+a]);BL=zlib.decompress(b[12+a:])
g=lambda k,n:np.frombuffer(BL,'<i4',H['k'][k]['l'][0][n][1],H['k'][k]['l'][0][n][0]).reshape(-1,3)[:,::-1].astype(np.int64)
L={k:load(k) for k in KS}
def cm(h,o):
    A,B=L[h],L[o];sh=B['at'][4]-A['at'][4];ps=[part(A,sh,np.concatenate([g(h,'head'),g(h,'face'),g(h,'hair')])),part(B,None,g(o,'top')),part(B,None,g(o,'bot'))];tA=np.array(H['k'][h]['tone'][0])
    for n,w in(('limb',1),('chest',0)):
        t=np.array(H['k'][o]['tone'][w]);r=np.clip(tA/np.maximum(t,.01),.35,2.6)[::-1]**(1/2.2) if h!=o else np.ones(3);q=part(B,-B['N']*(.005 if n=='limb' else .003),g(o,n));im=B['im'].copy();im[...,:3]=np.clip(im[...,:3]*r,0,255);q['im']=im;ps.append(q)
    q=H['a']['neck_'+h];P=np.frombuffer(BL,'<f4',q['nv']*3,q['o']).reshape(-1,3).astype(float)+B['at'][4];C=np.frombuffer(BL,'<f4',q['nv']*4,q['o']+q['nv']*24).reshape(-1,4);N=np.frombuffer(BL,'<f4',q['nv']*3,q['o']+q['nv']*12).reshape(-1,3);ps.append(dict(p=P,n=N,u=P[:,:2],t=np.frombuffer(BL,'<i4',q['ni'],q['o']+q['nv']*40).reshape(-1,3)[:,::-1].astype(np.int64),m=dict(col=[1,1,1,1],raw=C[0,:3],two=True),im=None))
    return ps
R=[]
for hs,bs in((['x7','x12','x10','x6'],['x7','x10','x12','x6','x9','x11']),(['x1','x3','x5'],['x1','x2','x3','x4','x5'])):
    for h in hs:
        r=[]
        for o in bs:c=L[o]['at'][4]+[0,.03,0];y=.35;r.append(shot(cm(h,o),T,300,260,0,0,eye=c+[np.sin(y)*.8,.05,np.cos(y)*.8],at=c,fov=26))
        while len(r)<6:r.append(np.zeros_like(r[0]))
        R.append(np.hstack(r))
cv2.imwrite('/tmp/nt.jpg',np.vstack(R))
