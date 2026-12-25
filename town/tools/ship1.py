import json,struct,zlib,numpy as np,cv2
f=open('/home/claude/repo/mazad/town/data/kit.bin','rb');a,b,c=struct.unpack('<3I',f.read(12));K=json.loads(f.read(a));D=zlib.decompress(f.read(b))
q=K['yacht'];o,n=q['col'];C=np.frombuffer(D,'<f4',n*3,o).reshape(-1,3,3).astype(float)
R=[]
for s in q['s']:
    V=np.frombuffer(D,'<f4',s['nv']*3,s['o']).reshape(-1,3).astype(float);i=s['i'][0];I=np.frombuffer(D,'<i4',i[1]*3,i[0]).reshape(-1,3);R.append(V[I])
R=np.concatenate(R)
if __name__=='__main__':
    print('z',q['z'],len(C),len(R),R.reshape(-1,3).min(0),R.reshape(-1,3).max(0))
    def top(T,x0,x1,z0,z1,y0,y1,S):
        W=int((z1-z0)*S);H=int((x1-x0)*S);Z=np.full((H,W),-99.);
        for t in T:
            if t[:,1].min()>y1 or t[:,1].max()<y0 or t[:,0].max()<x0 or t[:,0].min()>x1 or t[:,2].max()<z0 or t[:,2].min()>z1:continue
            p=np.c_[(t[:,2]-z0)*S,(t[:,0]-x0)*S];lo=np.maximum(np.floor(p.min(0)).astype(int),0);hi=np.minimum(np.ceil(p.max(0)).astype(int),[W-1,H-1])
            if (hi<lo).any():continue
            X,Y=np.meshgrid(np.arange(lo[0],hi[0]+1)+.5,np.arange(lo[1],hi[1]+1)+.5);d=(p[1,1]-p[2,1])*(p[0,0]-p[2,0])+(p[2,0]-p[1,0])*(p[0,1]-p[2,1])
            if abs(d)<1e-9:continue
            u=((p[1,1]-p[2,1])*(X-p[2,0])+(p[2,0]-p[1,0])*(Y-p[2,1]))/d;v=((p[2,1]-p[0,1])*(X-p[2,0])+(p[0,0]-p[2,0])*(Y-p[2,1]))/d;w=1-u-v;m=(u>=0)&(v>=0)&(w>=0);h=u*t[0,1]+v*t[1,1]+w*t[2,1];m&=(h<=y1)&(h>=y0)
            z=Z[lo[1]:hi[1]+1,lo[0]:hi[0]+1];z[m]=np.maximum(z[m],h[m])
        return Z
    np.set_printoptions(linewidth=250,precision=1,suppress=True)
    out=[]
    for y1 in(11,6.6,3.6):
        z=top(R,-3.6,3.6,-19,19,-1,y1,30);z2=top(C,-3.6,3.6,-19,19,-1,y1,30)
        for q_ in(z,z2):
            m=q_>-50;g=np.clip((q_-(-1))/(y1+1),0,1);im=cv2.applyColorMap((g*255).astype(np.uint8),cv2.COLORMAP_TURBO);im[~m]=0;out.append(im);out.append(np.full((8,im.shape[1],3),255,np.uint8))
    im=np.vstack(out)
    for k in range(-18,19,2):cv2.putText(im,str(k),(int((k+19)*30)-8,12),0,.4,(255,255,255),1)
    cv2.imwrite('/tmp/ship/top.png',im);print(im.shape)
