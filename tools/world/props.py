from kit import *
import pickle,random
def lamp(o):
    c='7d8387';o.cyl(0,0,0,.17,.15,.45,6,c);o.cyl(0,.45,0,.1,.065,6.35,5 if o.lite else 7,c,cap=False);o.bar((0,6.7,0),(0,6.95,1.5),.08,c);o.box(-.14,.14,6.88,6.98,1.2,1.85,'5f6569');o.quad((-.12,6.87,1.8),(-.12,6.87,1.25),(.12,6.87,1.25),(.12,6.87,1.8),'fff3cf','glow',glow=1)
    if not o.lite:o.box(-.5,.5,6.25,6.33,-.04,.04,'4d4038');[o.cyl(e,6.33,0,.05,.05,.14,5,'e8e4da') for e in(-.42,.42)]
def palm(o):
    r=random.Random(3);k=3 if o.lite else 6;H=6.
    for i in range(k):o.cyl(math.sin(i*.4)*.05*i,H*i/k,0,.25-.016*i*6/k,.19-.016*i*6/k,H/k*1.02,5 if o.lite else 7,'8a6f50','wood',False)
    ox=math.sin((k-1)*.4)*.05*(k-1);n=9 if o.lite else 18;S=3 if o.lite else 5
    for i in range(n):
        a=i*2.399+r.uniform(-.2,.2);el=r.uniform(-.35,1.0);L=r.uniform(2.3,2.9);d=np.array((math.sin(a),0,math.cos(a)));sd=np.array((d[2],0,-d[0]));cc=r.choice(['5d8a40','6b9a47','4f7d38','7c9a50']);pr=None
        for j in range(S+1):
            t=j/S;p=np.array((ox,H,0))+d*L*t*math.cos(el*.6)+np.array((0,L*(math.sin(el)*t-.75*t*t),0));w=(.40 if not o.lite else .5)*(math.sin(math.pi*min(1,t*.93+.07))**.6);c=(p,p+sd*w-np.array((0,.45*w,0)),p-sd*w-np.array((0,.45*w,0)))
            if pr:
                for e in(1,2):
                    q=(tuple(pr[0]),tuple(c[0]),tuple(c[e]),tuple(pr[e]));o.quad(*q,cc,'leaf',((0,t),(0,t+.2),(.4,t+.2),(.4,t)));o.quad(q[3],q[2],q[1],q[0],cc,'leaf',((.4,t),(.4,t+.2),(0,t+.2),(0,t)))
            pr=c
    if not o.lite:
        for i in range(4):o.ball(ox+math.sin(i*1.6)*.33,H-.45,math.cos(i*1.6)*.33,.13,.32,.13,5,4,'b5651d','leaf')
def tree_(o):tree(o,0,0,4.6,'6d9650',seed=4)
def tree2(o):
    r=random.Random(9);o.cyl(0,0,0,.2,.12,2.2,5,'6b513a','wood',False);n=4 if o.lite else 9
    for i in range(n):a=i*2.4;R=1.35*(0 if i==0 else 1);k=.8+.3*r.random();o.ball(math.sin(a)*R,r.uniform(2.6,4.6),math.cos(a)*R,1.3,1.0,1.3,6 if o.lite else 8,3 if o.lite else 5,(.40*k,.53*k,.28*k),'leaf',.25,i)
def bush(o):
    for i in range(1 if o.lite else 3):o.ball(math.sin(i*2.1)*.3*(i>0),.4,math.cos(i*2.1)*.3*(i>0),.6-.08*i,.5,.6-.08*i,7,4,(.35,.52-.03*i,.25),'leaf',.2,i)
def pole(o):pass
out={}
for n,f in(('lamp',lamp),('palm',palm),('tree',tree_),('tree2',tree2),('bush',bush)):
    a=KB();f(a);b=KB(True);f(b);out[n]=a.arrays();out[n+'_f']=b.arrays();print(n,len(out[n][1])//3,len(out[n+'_f'][1])//3)
pickle.dump(out,open('props.pkl','wb'))
# ---- لافتات المحلات: 16 صف × 4 أعمدة
from PIL import Image,ImageDraw,ImageFont
S=[(['مخبز الحارة','صمون حجري','أفران البركة','مخبز السلام'],'4a2c17','ffd98a'),(['گهوة دجلة','مقهى الشابندر','چاي أبو علي','گهوة العصر'],'15424a','f5dfa8'),(['موبايلات النور','عالم الموبايل','اتصالات الخليج','هواتف الرافدين'],'0b5fb0','ffffff'),(['أزياء الرافدين','ملابس الأناقة','بوتيك زهراء','أزياء الشباب'],'7a1f2b','fff3da'),(['أسواق البركة','أسواق النخيل','أسواق الوفاء','خضار وفواكه'],'1f6b3a','ffffff'),(['صيدلية الشفاء','صيدلية الحياة','صيدلية دجلة','صيدلية النور'],'0f7a43','ffffff'),(['حلاق الملوك','حلاق الشباب','صالون الأمير','حلاق أبو زيد'],'22303a','ffd24a'),(['مكتبة بابل','مكتبة الطالب','قرطاسية نور','كتب ومجلات'],'7a4a1f','ffffff'),(['كهربائيات','أجهزة منزلية','إنارة المدينة','مبردات الصيف'],'8a1f1f','ffffff'),(['خياط بغداد','خياطة الهدى','ساعات','عطور الشرق'],'3a2a5a','ffe9b8'),(['حلويات الشرق','كنافة وبقلاوة','مرطبات الصيف','عصير الفواكه'],'8a3b12','ffe9b8')]
im=Image.new('RGB',(1024,1024),'#888888');d=ImageDraw.Draw(im);FP='/home/claude/repo/mazad/font.ttf'
for r,(l,bg,fg) in enumerate(S):
    for c,t in enumerate(l):
        x,y=c*256,r*64;d.rectangle([x,y,x+255,y+63],fill='#'+bg);d.rectangle([x+3,y+3,x+252,y+60],outline='#'+fg,width=2);s=42
        while ImageFont.truetype(FP,s).getlength(t,direction='rtl')>216:s-=2
        d.text((x+128,y+31),t,font=ImageFont.truetype(FP,s),fill='#'+fg,anchor='mm',direction='rtl',language='ar')
im.save('signs.webp',quality=80,method=6)
