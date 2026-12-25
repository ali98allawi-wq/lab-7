import sys;sys.path.insert(0,'/home/claude/mh')
from fv import *
B0=[('low-poly',None),('eyelashes01',None)];mb=[('eyebrow001','17120f')];fb=[('eyebrow008','17120f')]
A=dict(b='m0',skin='skin_m1',hc='17120f',beard=.92,parts=B0+mb+[('dish','f2f2ee'),('shem_r',None),('egal','141416'),('shoes04',None)])
B=dict(b='m3',skin='skin_m2',hc='17120f',beard=.92,parts=B0+mb+[('dish','8d8f92'),('shem_b',None),('egal','141416'),('shoes04',None)])
C=dict(b='f0',skin='skin_f1',hc='17120f',parts=B0+fb+[('abaya',None),('hijab','17181b'),('shoes04',None)])
D=dict(b='f2',skin='skin_f1',hc='17120f',parts=B0+fb+[('abaya','3a2430'),('hijab','c9b79a'),('shoes04',None)])
E_=dict(b='f0',skin='skin_f1',hc='17120f',parts=B0+fb+[('toigo_basic_tucked_t-shirt','6b1a28'),('female_sportsuit01_bot',None),('shoes02',None)])
F_=dict(b='m1',skin='skin_m1',hc='17120f',beard=.4,parts=B0+mb+[('dish','c9b48c'),('ghutra','f4f4f2'),('egal','141416'),('shoes04',None)])
Q=[(A,'idle_m',.1,.3),(B,'idle_m',.1,-.5),(F_,'walk_m',.1,.8),(A,'walk_m',.35,2.6),(C,'idle_f',.1,.2),(D,'idle_f',.1,-.5),(C,'walk_f',.1,.9),(E_,'idle_f',.1,.2)]
W,H_=300,760;R=[]
for w,c,t,y in Q:
    a=man(w,c if c in AN else c.replace('_f','_m'),t,0,(0,0,0),y);b=shot(a,T,W*2,H_*2,0,0,eye=[0,1.15,4.2],at=[0,.92,0],fov=27,bg=(150,150,150));R.append(cv2.resize(b,(W,H_),interpolation=cv2.INTER_AREA))
cv2.imwrite('/home/claude/z1.jpg',cv2.hconcat([r[...,:3] for r in R]))
R=[]
for w,y in((A,.0),(A,.7),(A,1.6),(A,3.1),(C,0.),(C,.8),(D,2.4),(F_,.5)):
    h=1.66 if w['b'][0]=='m' else 1.54;a=man(w,'idle_m',.1,0,(0,0,0),y);b=shot(a,T,900,1000,0,0,eye=[0,h+.05,1.5],at=[0,h-.05,0],fov=26,bg=(150,150,150));R.append(cv2.resize(b,(480,533),interpolation=cv2.INTER_AREA)[...,:3])
cv2.imwrite('/home/claude/z2.jpg',cv2.vconcat([cv2.hconcat(R[:4]),cv2.hconcat(R[4:])]))
