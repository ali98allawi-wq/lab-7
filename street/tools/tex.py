"""خامات الشارع: كلها محسوبة هنا وتتكرر بدون خط. tools/tex.py <مجلد>"""
import numpy as np, cv2, sys, pathlib
from scipy.spatial import cKDTree
out=sys.argv[1]; N=1024; R=np.random.default_rng(7)
fx=np.fft.fftfreq(N)[:,None]*N; fy=np.fft.rfftfreq(N)[None]*N; F=np.hypot(fx,fy); F[0,0]=1
def noise(lo,hi,p=1.0):
    s=np.fft.rfft2(R.standard_normal((N,N)))*F**-p*(F>=lo)*(F<=hi)
    a=np.fft.irfft2(s,(N,N)); a-=a.mean(); return (a/a.std()).astype(np.float32)
Y,X=np.mgrid[0:N,0:N].astype(np.float32)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def cells(n,warp,amp,seed=1):
    r=np.random.default_rng(seed); g=int(n**.5); q=(np.stack(np.meshgrid(range(g),range(g)),-1).reshape(-1,2)+r.random((g*g,2))*.9)*N/g
    P=np.concatenate([q+[i*N,j*N] for i in(-1,0,1) for j in(-1,0,1)])
    t=cKDTree(P); x=X+noise(2,40,1.4)*warp+noise(30,120,1.6)*amp; y=Y+noise(2,40,1.4)*warp+noise(30,120,1.6)*amp
    d,i=t.query(np.stack([x,y],-1).reshape(-1,2),k=2,workers=2)
    return (d[:,1]-d[:,0]).reshape(N,N).astype(np.float32),(i[:,0]%len(q)).reshape(N,N)
def bl(a,s): return cv2.GaussianBlur(np.pad(a,32,mode='wrap'),(0,0),s)[32:-32,32:-32]
def save(n,rgb,h,k,rough=None):
    rgb=np.clip(rgb,0,1); cv2.imwrite(f'{out}/{n}.jpg',(rgb[...,::-1]*255).astype(np.uint8),[1,90])
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*k; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*k
    z=1/np.sqrt(dx*dx+dy*dy+1); nm=np.stack([-dx*z,dy*z,z],-1)*.5+.5
    cv2.imwrite(f'{out}/{n}_n.jpg',(np.clip(nm[...,::-1],0,1)*255).astype(np.uint8),[1,92])
def col(*c): return np.array(c,np.float32)/255
def mix(a,b,t): return a*(1-t[...,None])+b*t[...,None]
T=lambda a:a[...,None]
# أسفلت: حصو صغير بألوان، بقع غامقة، وشقوق
g=noise(140,420,.2); g2=noise(60,200,.5); big=noise(1,7,1.2); mid=noise(3,300,1.25)
e,_=cells(36,12,2.2,3); e2,_=cells(400,3,1.0,4)
w=ss(-.4,1.2,noise(1,5,1)); ck=(1-ss(1.2,4.2,e))*(.25+.75*w); al=(1-ss(.8,3.0,e2))*ss(.75,1.5,noise(1,6,1))
crack=np.maximum(ck,al*.85); base=mix(col(92,92,93),col(116,114,111),ss(-1.2,1.6,big*.8+mid*.5))
st=ss(1.1,2.2,g); dk=ss(.9,2.2,-g)
c=base*T(1+.10*g2*.5+.05*mid)+T(st)*.16-T(dk)*.10; tar=ss(1.5,1.9,noise(2,9,1.3)); c=mix(c,c*.72,tar*.7)
c=mix(c,col(38,37,36),crack*.9); save('road',c,bl(g,.8)*.6-bl(crack,.8)*4,.55)
# أسفلت مرقّع أغمق، للقفص والرقع
c=mix(col(66,67,69),col(82,81,80),ss(-1,1.5,mid))+T(st)*.10-T(dk)*.07; save('patch',c,bl(g,.8)*.6,.5)
# رصيف: بلاطات خرسانة كبيرة ×2، حواف مكسرة، شقوق وبقع
S=N//2; jx=np.minimum(X%S,S-X%S); jy=np.minimum(Y%S,S-Y%S); j=np.minimum(jx,jy)+noise(20,160,.8)*1.3
joint=1-ss(3,7,j); e,_=cells(16,16,2.5,9); cr=(1-ss(1,3.4,e))*ss(.1,1,noise(1,4,1)); crw=cr
tone=R.random((2,2))*.10-.05; tn=tone[(Y//S).astype(int),(X//S).astype(int)]
f=noise(90,420,.4); c=mix(col(166,160,149),col(190,184,172),ss(-1.5,1.5,mid*.6+big*.6))*T(1+tn)+T(f)*.018
c=mix(c,c*.70,ss(.6,2.4,noise(3,300,1.5))*.6); c=mix(c,col(92,86,76),np.clip(joint+cr*.85,0,1)*.85)
c=c*T(1-.12*(1-ss(5,34,j))); save('walk',c,bl(f,.8)*.35-bl(np.maximum(joint,cr*.8),1.2)*7+tn*0,.5)
# لبخ حايط
f=noise(60,420,.6); c=T(.92+.02*mid+.02*f+.02*big*.6); c=mix(c,c*.86,ss(.8,2.4,noise(2,200,1.5))*.6)
e,_=cells(9,22,2.5,12); cr=(1-ss(.8,2.4,e))*ss(.7,1.4,noise(1,4,1)); c=mix(np.repeat(c,3,2) if c.shape[2]==1 else c,col(110,100,90),cr*.7)*col(255,250,240)
save('wall',c,bl(f,1)*.7-bl(cr,1)*4,.45)
# طابوگ: 8 طابوگات × 24 صف
bh=N/24; bw=N/8; row=(Y//bh).astype(int); xx=(X+(row%2)*bw/2)%N; cx=(xx//bw).astype(int); wob=noise(20,120,1)*.9
ex=np.minimum(xx%bw,bw-xx%bw)+wob; ey=np.minimum(Y%bh,bh-Y%bh)+wob; m=1-ss(1.8,4.2,np.minimum(ex,ey))
rv=R.random((24,8)); t=rv[row,cx]; pal=np.array([col(178,120,84),col(196,146,100),col(160,98,72),col(204,166,118)]); a=pal[(rv*3.999).astype(int)][row,cx]
c=a*T(.88+.2*((t*7)%1)+.05*f+.05*mid); c=mix(c,col(186,176,158)*T(1+.05*f),m); save('brick',c,bl(f,.8)*.5-bl(m,1.4)*9,.4)
# تراب وعشب يابس
f=noise(100,480,.3); gr=ss(-.3,1.0,noise(2,14,1.1)+.4*noise(20,90,.8)); c=mix(col(176,152,112),col(152,128,92),ss(-1,1.6,mid))+T(f)*.03
bl1=cv2.GaussianBlur(np.pad(noise(120,500,.1),32,mode='wrap'),(0,0),sigmaX=.7,sigmaY=5)[32:-32,32:-32]; bl1/=bl1.std()
gc=mix(col(108,118,54),col(166,158,86),ss(-1.2,1.4,bl1+.6*mid))*T(1+.13*bl1); c=mix(c,gc,gr); peb=ss(1.9,2.4,noise(50,120,.4))*(1-gr); c=mix(c,col(196,184,160),peb)
save('ground',c,bl(f,.8)*.8+bl1*gr*1.2+bl(peb,1)*5,.5)
# عشب حديقة
c=mix(col(70,102,38),col(116,140,60),ss(-1.4,1.4,bl1+.5*mid))*T(1+.15*bl1+.06*big); save('lawn',c,bl1*1.5,.5)
# جينكو مموّج: 32 موجة
s=np.sin(X/N*32*2*np.pi); rust=ss(.8,2,noise(2,22,1.2)+.5*np.roll(mid,9,0)); st=cv2.GaussianBlur(np.pad(noise(4,200,.7),32,mode='wrap'),(0,0),sigmaX=1,sigmaY=22)[32:-32,32:-32]; st/=st.std()
c=T(.80+.05*st+.07*s)*np.ones(3,np.float32); c=mix(c,col(132,78,48),rust*.75); save('metal',c,s*7,.55)
# قرميد سطوح
rh=N/12; tw=N/16; r=(Y//rh).astype(int); u=(X%tw)/tw; v=(Y%rh)/rh; t=R.random((12,16))[r,(X//tw).astype(int)]
hh=np.sqrt(np.clip(1-(u*2-1)**2,0,1))*12+(1-v)*0+v*8; c=mix(col(178,92,58),col(206,122,80),t)*T(.72+.28*np.sqrt(np.clip(1-(u*2-1)**2,0,1)))*T(1+.05*mid); c=mix(c,c*.45,1-ss(0,.10,v)); save('tile',c,hh,.35)
# خشب باب/شباك وخرسانة خفيفة للحافة
c=mix(col(160,156,147),col(182,177,167),ss(-2,2,mid+.4*big))+T(noise(90,420,.4))*.02; e,_=cells(9,20,2.5,31); cr=(1-ss(1,3,e))*.8; save('curb',mix(c,col(80,76,70),cr*.8),bl(noise(90,420,.4),.8)*.4-bl(cr,1)*4,.45)

# أوراق الشجر: عناقيد أوراق مرسومة، والشفاف حوله نفس اللون حتى الحافة ما تصير بيضة
def leaves(n,cnt,seed,a,b,L,wd):
    r=np.random.default_rng(seed); S=1024; im=np.zeros((S,S,4),np.uint8); im[...,:3]=(np.array(a)[::-1]*.8).astype(np.uint8)
    q=sorted([(r.random(),*((r.standard_normal(2)*.21+.5)*S),r.random()*6.283) for _ in range(cnt)])
    for i,(k,x,y,t) in enumerate(q):
        if np.hypot(x-S/2,y-S/2)>S*.44: continue
        z=i/cnt; c=(np.array(a)*(1-z)+np.array(b)*z)*(.62+.5*z)*(1+(r.random()-.5)*.25); c=np.clip(c[::-1],0,255)
        l=L*(.7+.6*r.random()); u=np.linspace(0,1,9); wv=np.sin(u*np.pi)**.8*l*wd; p=np.concatenate([np.stack([u*l,wv],1),np.stack([u*l,-wv],1)[::-1]])
        R2=np.array([[np.cos(t),-np.sin(t)],[np.sin(t),np.cos(t)]]); P=(p@R2.T+[x,y]).astype(np.int32)
        cv2.fillPoly(im,[P],(*c.tolist(),255),cv2.LINE_8); h=(np.stack([u*l,wv*0],1)@R2.T+[x,y]).astype(np.int32); cv2.polylines(im,[h],False,(*np.clip(c*1.25,0,255).tolist(),255),1)
    cv2.imwrite(f'{out}/{n}.png',cv2.resize(im,(512,512),interpolation=cv2.INTER_AREA))
leaves('leaf',900,3,(44,74,24),(112,148,52),62,.24); leaves('bush',1300,5,(40,66,26),(98,130,50),46,.3)
# سعفة نخلة
S=1024; im=np.zeros((256,S,4),np.uint8); im[...,:3]=(40,96,70); r=np.random.default_rng(2)
for i in range(150):
    u=.05+.95*i/150; l=118*np.sin(np.clip(u*1.02+.06,0,1)*np.pi)**.55
    for s in (-1,1):
        x=u*S*.93; k=.75+.5*r.random(); c=np.clip(np.array((46,112,92))*k,0,255); P=np.array([[x-4,128],[x+5,128],[x+l*.55+r.random()*12,128+s*l]],np.int32); cv2.fillPoly(im,[P],(*c.tolist(),255))
cv2.line(im,(0,128),(S-40,128),(70,140,140,255),6); cv2.imwrite(f'{out}/frond.png',im)
# باقات عشب يابس
im=np.zeros((512,512,4),np.uint8); im[...,:3]=(70,130,140)
for i in range(260):
    x=256+r.standard_normal()*95; h=120+r.random()*330; b=r.standard_normal()*90; k=.65+.6*r.random(); c=np.clip((np.array((72,140,150)) if r.random()<.55 else np.array((52,118,96)))*k,0,255); u=np.linspace(0,1,10)
    L=np.stack([x+b*u*u-5*(1-u),511-h*u],1); Q=np.stack([x+b*u*u+5*(1-u),511-h*u],1)[::-1]; cv2.fillPoly(im,[np.concatenate([L,Q]).astype(np.int32)],(*c.tolist(),255))
cv2.imwrite(f'{out}/grass.png',cv2.resize(im,(256,256),interpolation=cv2.INTER_AREA))

a=noise(2,200,1.55); a=(a-a.min())/(a.max()-a.min()); b=noise(1,60,1.3); b=(b-b.min())/(b.max()-b.min()); cv2.imwrite(f'{out}/noise.png',cv2.resize((np.stack([b,b,a],-1)*255).astype(np.uint8),(512,512),interpolation=cv2.INTER_AREA))
# بصمة تاير: خطين نقش
im=np.zeros((128,64,4),np.uint8); yy,xx=np.mgrid[0:128,0:64]; g=(np.abs((xx%16)-8)<6)*((yy+np.abs(xx-32)*.8)%16<12); im[...,3]=np.clip((g*200+30)*np.clip((32-np.abs(xx-31.5))/6,0,1),0,255); cv2.imwrite(f'{out}/skid.png',im)
yy,xx=np.mgrid[0:128,0:128]; d=np.hypot(xx-63.5,yy-63.5)/64; n2=cv2.resize(noise(2,30,1.2),(128,128)); im=np.full((128,128,4),255,np.uint8); im[...,3]=np.clip(np.maximum(1-d,0)**1.4*(1+.35*n2)*230,0,255); cv2.imwrite(f'{out}/puff.png',im)

# ---- صور حقيقية (Poly Haven CC0، Meshy CC0/ambientCG) فوگ المحسوبة: tools/tex.py <مجلد> <مجلد الصور>
if len(sys.argv)>2:
    P=sys.argv[2]
    def rd(f,n=N): return cv2.resize(cv2.imread(f'{P}/{f}'),(n,n),interpolation=cv2.INTER_AREA)[...,::-1].astype(np.float32)/255
    def ph(k,n=N): return rd(k+'_diff_4k.jpg',n),rd(k+'_nor_gl_4k.png',n)
    def sat(c,k): g=c.mean(2,keepdims=True); return g+(c-g)*k
    def to(c,m): return c*(np.array(m,np.float32)/255/c.mean((0,1)))
    def slope(h,k): return (np.roll(h,-1,1)-np.roll(h,1,1))*k,(np.roll(h,-1,0)-np.roll(h,1,0))*k
    def out2(n,c,nm,h=None,k=.5):
        cv2.imwrite(f'{out}/{n}.jpg',(np.clip(c,0,1)[...,::-1]*255).astype(np.uint8),[1,91])
        x,y,z=[nm[...,i]*2-1 for i in range(3)]; z=np.maximum(z,.3)
        if h is not None: dx,dy=slope(h,k); x=x/z-dx; y=y/z+dy; z=np.ones_like(x)
        l=np.sqrt(x*x+y*y+z*z); cv2.imwrite(f'{out}/{n}_n.jpg',(np.clip(np.stack([x/l,y/l,z/l],-1)*.5+.5,0,1)[...,::-1]*255).astype(np.uint8),[1,93])
    # أسفلت: الصورة الحقيقية ×2 وفوگها الشقوق والبقع الكبيرة
    d=np.tile(rd('dark.jpg',N//2),(2,2,1)); d=sat(d,.35); g=d.mean(2); hf=g-bl(g,14); nz=np.dstack([np.full((N,N),.5),np.full((N,N),.5),np.ones((N,N))])
    c=np.clip(base*.98+T(hf)*.80+(d-T(g))*.6,0,1); c=mix(c,c*.72,tar*.7); c=mix(c,col(34,33,32),crack*.92); out2('road',c,nz,bl(g,.7)*9-bl(crack,.8)*4,.35)
    q=sat(rd('cracked.jpg'),.45); g=q.mean(2); out2('patch',to(q,(98,97,95)),nz,bl(g,.8)*8,.4)
    # رصيف: بلاطات كبيرة بخامة الخرسانة المصورة
    cw,cn=ph('concrete_wall_005'); lo=bl(cw.mean(2),60); f=sat(cw/T(lo),.6); 
    c=T(1+tn)*np.clip(f,.6,1.4)*mix(col(168,162,150),col(186,180,168),ss(-1.5,1.5,mid*.6+big*.6)); c=mix(c,c*.72,ss(.6,2.4,noise(3,300,1.5))*.5); jn=np.clip(joint,0,1); c=mix(c,col(88,82,72),np.clip(jn+crw*.8,0,1)*.85)*T(1-.12*(1-ss(5,34,j)))
    out2('walk',c,cn,-bl(np.maximum(jn,crw*.8),1.2)*7,.5)
    out2('curb',np.clip(f,.55,1.45)*col(172,167,157),cn)
    c,n=ph('brick_wall_02'); out2('brick',sat(c,.95)*1.08,n)
    c,n=ph('mixed_brick_wall'); out2('brick2',c*1.12,n)
    c,n=ph('concrete_pavers'); out2('paver',sat(c,.8)*1.5,n)
    c,n=ph('forrest_ground_01'); out2('ground',mix(c,to(sat(c,.75),(168,150,112)),np.full((N,N),.55)),n); out2('lawn',to(c,(104,122,64)),n)
    c,n=ph('forest_ground_04'); out2('dirt',c*1.35,n)
    # اللبخ ياخذ خشونة الخرسانة المصورة
    w=cv2.imread(f'{out}/wall.jpg')[...,::-1]/255.; out2('wall',w*np.clip(1+(f-1)*.35,.8,1.15),cn)
import glob,os
for p in glob.glob(f'{out}/*.jpg')+glob.glob(f'{out}/*.png'):
    n=os.path.basename(p); pathlib.Path(p+'.import').write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=%d\ncompress/high_quality=false\ncompress/normal_map=%d\nmipmaps/generate=true\nprocess/fix_alpha_border=true\ndetect_3d/compress_to=0\n'%(2,1 if '_n.' in n else 2))
