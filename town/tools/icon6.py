# أيقونة التطبيق والإشعار من صورته، والشعار شفاف من آخر لقطة بالفيديو
import cv2,numpy as np,struct,json,sys
a=cv2.imread(sys.argv[1])[31:993,31:993]; S=a.shape[0]
def rnd(im,r):
    s=im.shape[0]; m=np.zeros((s*4,s*4),np.uint8); k=int(r*s*4); cv2.rectangle(m,(k,0),(s*4-k,s*4),255,-1); cv2.rectangle(m,(0,k),(s*4,s*4-k),255,-1)
    for x in (k,s*4-k):
        for y in (k,s*4-k): cv2.circle(m,(x,y),k,255,-1)
    return np.dstack([im,cv2.resize(m,(s,s),interpolation=cv2.INTER_AREA)])
R=lambda s: cv2.resize(a,(s,s),interpolation=cv2.INTER_AREA)
# زوايا الصورة الأصلية مدورة وسودة: نملاها من الجيران
bl=(a.max(2)<14).astype(np.uint8); lab=np.zeros_like(bl); n,L=cv2.connectedComponents(bl)
for y,x in ((0,0),(0,S-1),(S-1,0),(S-1,S-1)):
    if bl[y,x]: lab|=(L==L[y,x]).astype(np.uint8)
a=cv2.inpaint(a,cv2.dilate(lab,np.ones((9,9))),7,cv2.INPAINT_TELEA)
cv2.imwrite('town/ic_main.png',rnd(R(192),.22)); cv2.imwrite('town/droid/res/mz_icon.png',rnd(R(256),.22))
# الأيقونة المتكيفة: 288 بكسل الي بالنص تبين، والباقي امتداد مموّه
s=280; p=(432-s)//2; f=cv2.copyMakeBorder(R(s),p,p,p,p,cv2.BORDER_REFLECT_101); b=cv2.GaussianBlur(f,(0,0),16)
m=np.zeros((432,432),np.float32); m[p:p+s,p:p+s]=1; m=cv2.GaussianBlur(m,(0,0),2.2)[...,None]; m[p+3:p+s-3,p+3:p+s-3]=1
cv2.imwrite('town/ic_fore.png',(f*m+b*(1-m)).astype(np.uint8)); cv2.imwrite('town/ic_back.png',b)
v=cv2.VideoCapture(sys.argv[2]); fr=[]
while True:
    ok,x=v.read()
    if not ok: break
    fr.append(x)
x=fr[-3].astype(np.float32); g=x[:,:,2]; al=np.clip((g-46)/(150-46),0,1); ys,xs=np.where(al>.5); y0,y1,x0,x1=ys.min()-10,ys.max()+10,xs.min()-10,xs.max()+10
al=al[y0:y1,x0:x1]; c=np.clip(x[y0:y1,x0:x1],0,255); 
sh=np.zeros(al.shape,np.uint8); cn,_=cv2.findContours((al>.5).astype(np.uint8),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE); cv2.drawContours(sh,[max(cn,key=cv2.contourArea)],-1,255,-1)
inn=cv2.GaussianBlur(sh,(0,0),1).astype(np.float32)/255; A=np.maximum(al,inn*.93)
navy=np.array([48,24,10],np.float32); C=c*al[...,None]+navy*(1-al[...,None])
o=np.dstack([C,A*255]).clip(0,255).astype(np.uint8); h=300; o=cv2.resize(o,(int(o.shape[1]*h/o.shape[0]),h),interpolation=cv2.INTER_AREA); cv2.imwrite('/tmp/mk/logo.png',o)
P='town/data/pics.bin'; d=open(P,'rb').read(); n=struct.unpack('<I',d[:4])[0]; j=json.loads(d[4:4+n]); q=bytearray(d[4+n:])
w=cv2.imencode('.webp',o,[cv2.IMWRITE_WEBP_QUALITY,95])[1].tobytes(); j['logo']=[len(q),len(w)]; q+=w; t=json.dumps(j).encode(); open(P,'wb').write(struct.pack('<I',len(t))+t+bytes(q)); print(o.shape,len(w))
t=[]
for z in ('town/ic_main.png','town/ic_fore.png','/tmp/mk/logo.png'):
    i=cv2.imread(z,-1); 
    if i.shape[2]==4: i=(i[:,:,:3]*(i[:,:,3:]/255.)+140*(1-i[:,:,3:]/255.)).astype(np.uint8)
    t.append(cv2.resize(i,(int(i.shape[1]*400/i.shape[0]),400)))
i=t[1].copy(); cv2.circle(i,(200,200),133,(0,0,255),2); t.append(i); cv2.imwrite('/tmp/h.jpg',np.hstack(t))
