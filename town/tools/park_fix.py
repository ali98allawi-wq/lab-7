"""ألعاب المتنزه برّه الممرات + أغراض الرصيف الي طالعة على الشارع. يعدل city.bin الجاهز"""
import sys,struct,zlib,json,numpy as np,cv2
F='/home/claude/repo/mazad/town/data/city.bin'
b=open(sys.argv[1],'rb').read();a,al,c,cl=struct.unpack('<4I',b[:16]);J=json.loads(zlib.decompress(b[16:16+a]));B=bytearray(zlib.decompress(b[16+a:]));KZ=json.load(open('/home/claude/c5/sizes.json'))
S=8;X0,Z0=-1000,-1100;W=2000*S;L=np.zeros((W,W),np.uint8);px=lambda P:np.round((np.asarray(P)-[X0,Z0])*S*16).astype(np.int32)
O=np.array([-81.675,31.4316]);A=np.array([-28.6,29.4]);P2=np.array([-74.1,145.3]);KB=.15
Q=[[],[]];SB=bytes(B)
for k,e in J['ch'].items():
    if 'g' not in e:continue
    o,nv,ni=e['g'];V=np.frombuffer(SB,'<f4',nv*3,o).reshape(-1,3).copy();C=np.frombuffer(SB,np.uint8,nv*4,o+nv*24).reshape(-1,4)[:,0];I=np.frombuffer(SB,'<i4',ni*3,o+nv*28).reshape(-1,3)
    for n,l in((0,0),(1,4)):Q[n]+=list(V[I[C[I[:,0]]==l]][:,:,[0,2]])
    m=(C==7)&(np.hypot(V[:,0]-O[0],V[:,2]-O[1])<11.7)
    if m.any():V[m]=V[m][0];B[o:o+nv*12]=V.astype('<f4').tobytes();print('old sand',k,m.sum())
    if 'f' in e:
        o,n=e['f'];V=np.frombuffer(SB,'<f4',n*3,o).reshape(-1,3).copy();m=(np.abs(V[:,1]-KB-.012)<.002)&(np.hypot(V[:,0]-O[0],V[:,2]-O[1])<11.7)
        if m.any():V[m,1]=KB;B[o:o+n*12]=V.astype('<f4').tobytes();print('old sand col',k,m.sum())
for n in(0,1):
    for t in Q[n]:cv2.fillPoly(L,[px(t)],n+1,cv2.LINE_8,4)
keys=np.array([[int(v) for v in k.split(',')] for k in J['ch']])
def add(p,tris,lay,y):
    global SB;SB=bytes(B)
    best=None
    for k,e in J['ch'].items():
        if 'g' not in e:continue
        o,nv,ni=e['g'];V=np.frombuffer(SB,'<f4',nv*3,o).reshape(-1,3);lo,hi=V.min(0),V.max(0)
        d=np.hypot(*(np.array([(lo[0]+hi[0])/2,(lo[2]+hi[2])/2])-p))
        if best is None or d<best[0]:best=(d,k)
    k=best[1];o,nv,ni=J['ch'][k]['g'];V=np.frombuffer(SB,'<f4',nv*3,o).reshape(-1,3);N=np.frombuffer(SB,'<f4',nv*3,o+nv*12).reshape(-1,3);C=np.frombuffer(SB,np.uint8,nv*4,o+nv*24).reshape(-1,4);I=np.frombuffer(SB,'<i4',ni*3,o+nv*28).reshape(-1,3)
    # نفس اتجاه وجه مثلثات الموجود (القطعة مقلوبة للمحرك)
    t=I[(N[I[:,0],1]>.9)][0];s0=np.sign(np.cross(V[t[1]]-V[t[0]],V[t[2]]-V[t[0]])[1]);X=[]
    for q in tris:
        q3=np.array([[v[0],y,v[1]] for v in q]);X.append(q3 if np.sign(np.cross(q3[1]-q3[0],q3[2]-q3[0])[1])==s0 else q3[::-1])
    X=np.concatenate(X);n=len(X);V2=np.vstack([V,X]);N2=np.vstack([N,np.tile([0,1,0],(n,1))]);C2=np.vstack([C,np.tile([lay,0,0,0],(n,1))]);I2=np.vstack([I,np.arange(n).reshape(-1,3)+nv])
    while len(B)%4:B.append(0)
    J['ch'][k]['g']=[len(B),len(V2),len(I2)];B.extend(V2.astype('<f4').tobytes()+N2.astype('<f4').tobytes()+C2.astype(np.uint8).tobytes()+I2.astype('<i4').tobytes());print('added',k,lay,n//3)
t=np.linspace(0,2*np.pi,41);R=np.stack([A[0]+11.5*np.cos(t),A[1]+11.5*np.sin(t)],1);add(A,[[A,R[i],R[i+1]] for i in range(40)],7,KB+.012)
def rect(x0,x1,z,w,lay):
    r=[[x0,z-w],[x1,z-w],[x1,z+w],[x0,z+w]];add(np.array([(x0+x1)/2,z]),[[r[0],r[1],r[2]],[r[0],r[2],r[3]]],lay,KB+.016)
    cv2.fillPoly(L,[px(np.array(r))],2,cv2.LINE_8,4)
def edge(z,x0,dx):
    x=x0
    while L[int((z-Z0)*S),int((x-X0)*S)]!=2:x+=dx
    return x
xa=edge(A[1],A[0]-12,-.1);rect(xa,A[0]-11.2,A[1],1.2,4);xb=edge(P2[1],P2[0]+5,.1);rect(P2[0]+4.2,xb,P2[1],1.2,4)
def cells(k,x,z,yw,g=0.):
    q=KZ[k]['z'];cc,ss=np.cos(yw),np.sin(yw);H=np.array([[x+u*cc+v*ss,z-u*ss+v*cc] for u,v in((-q[0]/2-g,-q[2]/2-g),(q[0]/2+g,-q[2]/2-g),(q[0]/2+g,q[2]/2+g),(-q[0]/2-g,q[2]/2+g))])
    P=px(H)//16;lo=P.min(0)-2;hi=P.max(0)+3;m=np.zeros((hi-lo)[::-1],np.uint8);cv2.fillPoly(m,[(P-lo).astype(np.int32)],1);return L[lo[1]:hi[1],lo[0]:hi[0]][m>0]
mv=0
for i in J['ins']:
    k=i[0]
    if k=='play_a':i[1],i[3]=map(float,A)
    elif k=='play_b':i[1],i[3]=map(float,P2)
    elif k=='board':
        for d in np.arange(0,6,.1):
            if (cells(k,i[1]+d,i[3],i[4],.35)!=2).all():break
        i[1]=round(i[1]+float(d),2);print('board',d)
    elif k in('pbench','pot','s_stop','s_nop','bin','hydrant!','info','planter','ubox','wbench'):
        z=k if k in KZ else k.strip('!')
        if z not in KZ:continue
        if (cells(z,i[1],i[3],i[4])==1).mean()<.04:continue
        ok=0
        for r in np.arange(.1,3,.1):
            for a_ in np.arange(0,6.28,.262):
                x,y=i[1]+r*np.cos(a_),i[3]+r*np.sin(a_)
                if (cells(z,x,y,i[4],.05)!=1).all():ok=1;break
            if ok:break
        if ok:i[1],i[3]=round(float(x),2),round(float(y),2);mv+=1
        else:print('stuck',i)
print('moved',mv)
rng=np.random.default_rng(3);T=J['trees'];bad=[t for t in T if np.hypot(t[1]-A[0],t[2]-A[1])<14.5 or np.hypot(t[1]-P2[0],t[2]-P2[1])<9.5 or L[int((t[2]-Z0)*S)-9:int((t[2]-Z0)*S)+10,int((t[1]-X0)*S)-9:int((t[1]-X0)*S)+10].max()==2 and -110<t[1]<20 and -30<t[2]<190]
for t in bad:T.remove(t)
fr=[(i[1],i[3]) for i in J['ins']]+[(l[0],l[1]) for l in J['lamps']];pl=0
for t in bad:
    for _ in range(4000):
        q=np.array([O,[-17.98,137.44]][rng.integers(2)])+rng.uniform(-13,13,2);x,z=int((q[0]-X0)*S),int((q[1]-Z0)*S)
        if L[z-22:z+23,x-22:x+23].max()>0 or min(np.hypot(u[1]-q[0],u[2]-q[1]) for u in T)<6.5 or min(np.hypot(u[0]-q[0],u[1]-q[1]) for u in fr)<2.2:continue
        T.append([t[0],round(float(q[0]),3),round(float(q[1]),3),t[3]]);pl+=1;break
print('trees off',len(bad),'back',pl)
j=json.dumps(J,separators=(',',':')).encode();jz=zlib.compress(j,9);bz=zlib.compress(bytes(B),9);open(F,'wb').write(struct.pack('<4I',len(jz),len(j),len(bz),len(B))+jz+bz);print(len(bz)//1024,'KB')
