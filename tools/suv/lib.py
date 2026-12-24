import json,struct,zlib,numpy as np,cv2
A='/home/claude/repo/mazad/art/'
def load(a):
    f=open(A+a+'.m3d','rb').read();hl,zl,rl=struct.unpack('<3I',f[4:16]);h=json.loads(f[16:16+hl]);raw=f[16+hl:16+hl+zl]
    try:b=zlib.decompress(raw)
    except Exception:b=zlib.decompress(raw,-15)
    return h,b
def arr(b,r):
    n=r['nv'];o=r['o'];v=np.frombuffer(b,'<f4',n*3,o).reshape(-1,3).copy();o+=n*12;N=np.frombuffer(b,'<f4',n*3,o).reshape(-1,3).copy();o+=n*12;C=np.frombuffer(b,'<f4',n*4,o).reshape(-1,4).copy();o+=n*16;U=np.frombuffer(b,'<f4',n*2,o).reshape(-1,2).copy();o+=n*8;I=np.frombuffer(b,'<i4',r['ni'],o).reshape(-1,3).copy();return v,N,C,U,I
def qm(q):
    x,y,z,w=q;return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def world(h,b,lv=0):
    T=[];out=[]
    for p in h['parts']:
        M=np.eye(4);M[:3,:3]=qm(p['q']);M[:3,3]=p['t']
        if p['p']>=0 and not p['n'].startswith('Wheel'):M=T[p['p']]@M
        T.append(M)
        for r in p['l'][lv]:
            v,N,C,U,I=arr(b,r);out.append((p['n'],r['g'],v@M[:3,:3].T+M[:3,3],N@M[:3,:3].T,C,U,I))
    return out
def draw(meshes,view,W=900,H=420,s=140,c=(0,.9,-.4)):
    # view: مصفوفة 3x3 (يمين، فوگ، عمق)
    im=np.full((H,W,3),235,'u1');zb=np.full((H,W),1e9,'f4');V=np.array(view,float)
    for nm,g,v,N,C,U,I in meshes:
        p=(v-np.array(c))@V.T;x=W/2+p[:,0]*s;y=H/2-p[:,1]*s;z=p[:,2]
        for t in I:
            a=np.array([[x[t[0]],y[t[0]]],[x[t[1]],y[t[1]]],[x[t[2]],y[t[2]]]]);n=np.cross(v[t[2]]-v[t[0]],v[t[1]]-v[t[0]]);l=np.linalg.norm(n)
            if l<1e-9:continue
            n=N[t].mean(0);sh=.45+.55*max(0,float(n@np.array([.3,.8,.5]))/ (np.linalg.norm(n)+1e-6))
            col=C[t[0]][:3];col=(np.clip(col,0,1)**.45*255*sh) if g==0 else np.array([60,80,95])*sh
            zz=z[t].mean();x0,y0=np.floor(a.min(0)).astype(int);x1,y1=np.ceil(a.max(0)).astype(int)
            if x1<0 or y1<0 or x0>=W or y0>=H:continue
            x0=max(x0,0);y0=max(y0,0);x1=min(x1,W-1);y1=min(y1,H-1);m=np.zeros((y1-y0+1,x1-x0+1),'u1');cv2.fillConvexPoly(m,np.round(a-[x0,y0]).astype('i4'),1)
            Z=zb[y0:y1+1,x0:x1+1];q=(m>0)&(zz<Z);Z[q]=zz;im[y0:y1+1,x0:x1+1][q]=col[::-1]
    return im
SIDE=[[0,0,1],[0,1,0],[-1,0,0]];a=.6
def ang(a,e):
    f=np.array([-np.sin(a)*np.cos(e),-np.sin(e),-np.cos(a)*np.cos(e)]);r=np.cross(f,[0,1,0]);r/=np.linalg.norm(r);return [r,np.cross(r,f),f]
