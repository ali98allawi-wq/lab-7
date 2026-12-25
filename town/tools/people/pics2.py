"""مصغرات القطع الجديدة: تنضاف على data/pics.bin (الغرف والخريطة تبقى)"""
from fv import *
import re,io
from PIL import Image
R='/home/claude/repo/mazad/town/';b=open(R+'data/pics.bin','rb').read();n=struct.unpack('<I',b[:4])[0];pj=json.loads(b[4:4+n]);pb=b[4+n:]
g_=open(R+'goods.gd').read();W=[(c,i,p,d,s) for c,i,nm,pr,ra,ge,p,d,s in re.findall(r'\["(\w+)", "(\w+)", "([^"]+)", (\d+), (\d), (\d+), "([^"]*)", "(\w*)", "(\w+)"\]',g_)]
out={k:pb[o:o+l] for k,(o,l) in pj.items() if not re.match(r'^(x\d|face_x|hair_|body_|beard_)',k)}
Z=224
def save(k,im,q=84):f=io.BytesIO();Image.fromarray(im[...,[2,1,0,3]]).save(f,'WEBP',quality=q,method=6);out[k]=f.getvalue()
def ren(ps,eye,at,fov,W=Z,H_=Z):
    s=3;A=shot(ps,T,W*s,H_*s,0,0,eye=eye,at=at,fov=fov,bg=(0,0,0)).astype(np.float32);B=shot(ps,T,W*s,H_*s,0,0,eye=eye,at=at,fov=fov,bg=(255,255,255)).astype(np.float32);al=np.clip(1-(B-A).mean(-1)/255,0,1);r=lambda x:cv2.resize(x,(W,H_),interpolation=cv2.INTER_AREA);C=r(A);al=r(al);return np.dstack([np.clip(C/np.maximum(al[...,None],.02)*1.15+8,0,255),al*255]).astype(np.uint8)
def frame(ps,yaw,el,k=1.0):
    P=np.concatenate([q['p'][np.unique(q['t'])] for q in ps]);c=(P.min(0)+P.max(0))/2;r=max(np.ptp(P[:,1]),np.ptp(P[:,0])*1.0,np.ptp(P[:,2]))/2;d=r/np.tan(np.radians(13))*1.10*k;y=np.radians(yaw);return c+[np.sin(y)*d,el*d,np.cos(y)*d],c,26
for c,i,p,d,s in W:
    if p not in H['p'] and c!='mask':continue
    if c=='mask':d=p;p='mask'
    bd=('m0' if 'm' in s else 'f0');w=dict(b=bd,skin='skin_m1',parts=[(p,None if c=='mask' else(d or None))]);
    if c=='mask':
        a=man(w,None);a=a[1:];a[0]['im']=None;a[0]['m']['raw']=np.array([(int(d[j:j+2],16)/255)**2.2 for j in(4,2,0)])[::-1]
    else:a=man(w,'idle_m' if c in('top','bot') else None,.1)[1:]
    save(i,ren(a,*frame(a,{'shoes':55,'glass':25,'mask':25,'hat':35,'helm':35}.get(c,20),{'shoes':.45}.get(c,.12))))
B0=[('low-poly',None),('eyelashes01',None)]
def bust(k,b,parts,**kw):
    a=man(dict(b=b,skin='skin_%s1'%b[0],hc='17120f',parts=B0+parts,**kw),'idle_'+b[0],.1);y=1.655 if b[0]=='m' else 1.535;save(k,ren(a,[.28,y+.05,1.05],[0,y,0],21))
br={'m':('eyebrow001','17120f'),'f':('eyebrow008','17120f')};tp={'m':('male_casualsuit06_top',None),'f':('female_casualsuit01_top',None)}
for g,l in re.findall(r'"(m|f)": \[("[^\]]*)\]',g_[g_.index('const HAIRS'):g_.index('const HAIRC')]):
    for h in re.findall(r'"([^"]*)"',l):bust(f'hair_{g}_{h}',g+'0',[br[g],tp[g]]+([(h,'2f211a')] if h else []))
for k,v in(('',0),('stub',.42),('full',.92),('beard_goatee',.25),('beard_short',.7)):bust('beard_'+k,'m0',[br['m'],tp['m'],('short04','17120f')]+([(k,'17120f')] if k.startswith('beard') else []),beard=v)
for b in H['b']:
    g=b[0];a=man(dict(b=b,skin=f'skin_{g}1',hc='17120f',parts=B0+[br[g],('short04' if g=='m' else 'long01','17120f')]+([('male_casualsuit04_top',None),('male_casualsuit04_bot',None)] if g=='m' else [('female_casualsuit01_top',None),('female_casualsuit01_bot',None)])+[('shoes02',None)]),'idle_'+g,.1);save('body_'+b,ren(a,[.9,1.05,4.3],[0,.9,0],26))
j={};bl=b''
for k,v in out.items():j[k]=[len(bl),len(v)];bl+=v
jb=json.dumps(j).encode();open(R+'data/pics.bin','wb').write(struct.pack('<I',len(jb))+jb+bl);print(len(bl)//1024,'KB',len(out))
q=[k for k in out if k not in pj or 1];cols=14;big=np.full((-(-len(q)//cols)*110,cols*110,3),70,np.uint8)
for n,k in enumerate(q):
    m=cv2.imdecode(np.frombuffer(out[k],np.uint8),-1);m=cv2.resize(m,(110,110))
    if m.ndim==3 and m.shape[2]==4:a=m[...,3:]/255.;m=m[...,:3]*a+70*(1-a)
    y,x=n//cols*110,n%cols*110;big[y:y+110,x:x+110]=m
cv2.imwrite('/home/claude/z.jpg',big)
