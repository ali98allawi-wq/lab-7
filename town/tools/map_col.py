# ألوان الخريطة: الشوارع الرئيسية بلون الأسفلت، والفروع وممرات الحديقة رمادي فاتح
import json,struct,cv2,numpy as np,glob,sys
P='/home/claude/lab-7/town/data/pics.bin'
b=open(P,'rb').read(); n=struct.unpack('<I',b[:4])[0]; j=json.loads(b[4:4+n]); bl=bytearray(b[4+n:])
o,l=j['map'][:2]
im=cv2.imdecode(np.frombuffer(bytes(bl[o:o+l]),np.uint8),1)
print('map',im.shape,l//1024,'KB')
if '--see' in sys.argv: cv2.imwrite('/tmp/m0.jpg',im); sys.exit()
import zlib
c=open('/home/claude/lab-7/town/data/city.bin','rb').read(); J=json.loads(zlib.decompress(c[16:16+struct.unpack('<I',c[:4])[0]]))
S=im.shape[0]/J['map'][2]; mx,mz=J['map'][:2]
main=(88,80,75); small=(181,174,169); case=(60,54,50); case2=(140,132,126)
A=4
def pl(e): return np.array([[(q[0]-mx)*S*16,(q[2]-mz)*S*16] for q in [J['nav']['n'][e['a']]]+e['p']+[J['nav']['n'][e['b']]]],np.int32).reshape(-1,1,2)
ed=J['nav']['e']
big=lambda e: e['hw']>7.0
print(sorted(set((round(e['hw'],1),e['k']) for e in ed)))
for f,col,ex in [(0,case2,3),(1,case,3),(0,small,0),(1,main,0)]:
    for e in ed:
        if big(e)!=bool(f): continue
        w=max(5,int(round(e['hw']*2*S*0.98)))+ex
        cv2.polylines(im,[pl(e)],False,col,w,cv2.LINE_AA,4)
# خط الوسط الأصفر الخفيف على الرئيسية
for e in ed:
    if big(e): cv2.polylines(im,[pl(e)],False,(110,190,225),1,cv2.LINE_AA,4)
# ممرات الحديقة: البيج داخل الأخضر يصير رمادي فاتح
for p in J['place']:
    if p[0]=='park':
        c=((p[1]-mx)*S,(p[2]-mz)*S); r=int(130*S)
        y0,y1,x0,x1=[int(v) for v in (c[1]-r,c[1]+r,c[0]-r,c[0]+r)]
        a=im[y0:y1,x0:x1]; hsv=cv2.cvtColor(a,cv2.COLOR_BGR2HSV).astype(int)
        m=((hsv[...,0]>12)&(hsv[...,0]<34)&(hsv[...,1]>14)&(hsv[...,1]<90)&(hsv[...,2]>195)).astype(np.uint8)*255
        mk=np.zeros(a.shape[:2],np.uint8); g=((hsv[...,0]>45)&(hsv[...,0]<75)&(hsv[...,1]>70)).astype(np.uint8)
        g=cv2.morphologyEx(g,cv2.MORPH_CLOSE,np.ones((71,71),np.uint8))
        m=cv2.bitwise_and(m,g*255); m=cv2.GaussianBlur(cv2.dilate(m,np.ones((3,3),np.uint8)),(3,3),0)[...,None]/255.
        im[y0:y1,x0:x1]=(a*(1-m)+np.array([205,200,196])*m).astype(np.uint8)
w=cv2.imencode('.webp',im,[cv2.IMWRITE_WEBP_QUALITY,88])[1].tobytes()
cv2.imwrite('/tmp/m1.jpg',im)
# المكان القديم ينشال حتى ما يكبر الملف
del bl[o:o+l]
for k in j:
    if k!='map' and j[k][0]>o: j[k][0]-=l
j['map'][0]=len(bl); j['map'][1]=len(w); bl+=w
t=json.dumps(j).encode(); open(P,'wb').write(struct.pack('<I',len(t))+t+bytes(bl)); print(len(w)//1024,'KB')
