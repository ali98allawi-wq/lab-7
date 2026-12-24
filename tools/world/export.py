import numpy as np,pickle,json,zlib,struct,math,os,cv2
from PIL import Image
from mb import MB,pack
from kit import K,KB
import plan
from plan import P as PP
from net import S,PX0
g=pickle.load(open('g.pkl','rb'));w1=pickle.load(open('w1.pkl','rb'));w2=pickle.load(open('w2.pkl','rb'));p=pickle.load(open('p.pkl','rb'));kit=pickle.load(open('kit.pkl','rb'));pr=pickle.load(open('props.pkl','rb'))
blob=bytearray();H={}
def put(b):
    o=len(blob);blob.extend(b);
    while len(blob)%4:blob.append(0)
    return o
def mesh(v,i):return [put(pack(v,i)),len(v),len(i)]
def fl(a):a=np.asarray(a,'<f4');return [put(a.tobytes()),int(a.size)]
G=np.round(g['G']*64)/64;H['grid']={'x0':g['X0'],'z0':g['Z0'],'d':g['D'],'nx':G.shape[1],'nz':G.shape[0],'h':fl(G)}
H['lake']=round(g['LAKE'],2)
H['sdf']={'x':-140,'z':-420,'r':2}
ch={}
def add(dic,k):
    for c,o in dic.items():
        if len(o.p):ch.setdefault('%d,%d'%c,{}).setdefault(k,[]).append(o.arrays())
add(w1['W'],'s');add(w2['W'],'s');add(w1['LN'],'l')
H['ch']={}
for c,d in ch.items():
    H['ch'][c]={}
    for k,l in d.items():
        o=0;V=[];I=[]
        for v,i in l:V.append(v);I.append(i+o);o+=len(v)
        H['ch'][c][k]=mesh(np.concatenate(V),np.concatenate(I))
KN=list(kit);H['kit']=[]
F=-6.
def cols(k,K_):
    w,b,h=K_['w'],K_['back'],K_['h']
    if k=='h1':x0,x1=-5.4,5.4;return [(x0,x1,-15,F,0,6.6),(x0,x0+.4,-.28,0,0,1.6),(x0+.5,x0+3.95,-.18,0,0,1.6),(x0+5.9,x1,-.28,0,0,1.6),(x0+4.0,x0+4.35,-.28,0,0,.9)],[]
    if k=='h2':x0=5.8;return [(-x0,x0,-15,F,0,7.3),(-x0,-1.1,-.3,0,0,1.68),(1.1,x0,-.3,0,0,1.68),(-2.4,-1.8,F+1.3,F+1.9,0,3.5),(1.8,2.4,F+1.3,F+1.9,0,3.5)],[]
    if k=='h3':x0,hx,x1=-4.8,3.4,4.8;return [(x0,hx,-13,F,0,3.5),(x0,x0+3.2,-.28,0,0,1.43),(x0+4.7,x1,-.28,0,0,1.43),(hx-2.4,hx-.6,-12.6,-10.6,3.5,5.7),(x0,x0+.2,-13,F,3.5,4.3),(x0,hx-.2,F-.2,F,3.5,4.3),(x0,hx,-13,-12.8,3.5,4.3)],[(3.4,4.8,-3.7,-9.0,.15,3.5),(hx-.1,x1,-9.0,-11.0,3.5,3.5)]
    if k=='h4':x0,x1=-5.7,5.7;return [(x0,x1-3.6,-15,F,0,3.3),(x0+1.6,x1,-14.5,F+1.1,3.15,6.7),(x1-.35,x1,F-1,F+1,0,3.2),(x0,x0+5.1,-.26,0,0,1.6),(x0+6.9,x1-3.8,-.26,0,0,1.6)],[]
    if k=='h5':x0=4.5;return [(-x0,x0,-14,F,0,7),(-x0,-.8,-.28,0,0,1.43),(.8,x0,-.28,0,0,1.43),(-3.1,-1.3,-3.9,-2.1,0,.6)],[]
    if k=='s5':x0,x1=-4,2.75;return [(x0,x1,-9,0,0,4),(x0,x1,-.2,0,4,4.78),(x0,x0+.2,-9,0,4,4.78),(x0,x1,-9,-8.8,4,4.78),(x1-.2,x1,-7.3,0,4,4.78),(x0+.4,x1-.4,.45,1.45,0,.5)],[(2.75,3.95,-1.0,-7.4,.1,4.0),(2.65,3.95,-7.4,-9.0,4,4)]
    return [(-w/2+.02,w/2-.02,-b,0,0,K_['roof'])],[]
RB=pickle.load(open('roofb.pkl','rb'))
for n in KN:
    d=kit[n];c,r=cols(n,d);q=RB[n];ri=1 if n=='h4' else 0
    if n not in('h3','s5'):c[ri]=(*c[ri][:5],round(q['r'][4],2))
    H['kit'].append({'par':-1 if n in('h3','s5') else ri,'ph':q['par'],'top':[[round(v,2) for v in b] for b in []],'gear':[[[round(v,2) for v in(b[0],b[1],b[2],b[3],q['r'][4],q['r'][4]+b[4])] for b in l] for l in q['box']],'n':n,'near':mesh(*d['near']),'far':mesh(*d['far']),'tints':d['tints'],'cols':c,'ramps':r,'cls':d['cls'],'h':d['roof'],'w':d['w'],'b':d['back']})
H['prop']={k:mesh(*v) for k,v in pr.items()}
R3=lambda a,k=64:np.round(np.asarray(a,'f8')*k)/k
IN=[(R3(q['x']),R3(q['z']),R3(q['y']),q['a'],KN.index(q['k']),q['ti'],q['v'],0) for q in p['INST']];IN.sort(key=lambda q:(int(q[0]//280),int(q[1]//280),q[4]));H['inst']=fl(np.array(IN))
H['lamps']=fl(np.array(p['LAMP']));H['lines']=[l for l in p['LINES']]
H['palms']=fl(R3(p['PALM']+w2['PALM']));H['trees']=fl(R3(p['TREE']+w2['TREE']))
OB=[];SF=[]
for q in w1['OBB']+w2['OBB']:OB.append((q[0],q[1],q[2],q[3],q[4],q[5],q[6],q[7]))
H['obb']=fl(np.array(OB));H['surf']=fl(np.array(w2['SURF']))
H['decks']=[{'w':round(d['w'],2),'t':d['ty'],'p':[[round(v,2) for v in q] for q in d['p']]} for d in w1['DECK']]
E=g['E'];N=g['N'];Y=g['Y']
H['nodes']=[[round(float(N[i][0]),1),round(float(N[i][1]),1),round(float(Y[i]),2)] for i in range(len(N))]
H['edges']=[{'a':e['a'],'b':e['b'],'w':e['w'],'c':e['c'],'t':int(e['tun']),'p':[[round(float(q[0]),1),round(float(q[1]),1),round(float(y),2)] for q,y in zip(e['q'],e['y'])]} for e in E]
H['places']={k:[round(PP(*v)[0],1),round(PP(*v)[1],1)] for k,v in plan.PLACES.items()};H['mosque']=[round(v,1) for v in PP(*plan.MOSQUE)]
H['parks']=[[round(v,1) for v in (*PP(q[0],q[1]),*PP(q[2],q[3]))] for q in plan.PARKS]
rt=json.load(open('routes.json'));H['docks']=rt['dock'];H['boats']=rt['boats'];H['ships']=rt['ships']
z=zlib.compress(bytes(blob),9);h=json.dumps(H,separators=(',',':')).encode();hz=zlib.compress(h,9)
out='/home/claude/repo/mazad/world.bin';open(out,'wb').write(b'W4B1'+struct.pack('<4I',len(hz),len(h),len(z),len(blob))+hz+z)
print('world.bin',os.path.getsize(out),'خام',len(blob),'راس',len(h),len(hz))
D='/home/claude/repo/mazad/'
for a,b in(('sdf.webp','sdf.img'),('far.webp','far.img'),('surf.webp','surf.img'),('signs.webp','signs.img')):open(D+b,'wb').write(open(a,'rb').read())
# صورة الخريطة على حدود العالم
im=cv2.imread('/home/claude/refs/plan4/clean_base.png');x0,x1=125*3,(125+3780/S)*3;y1=3220/S*3
WW=2100;HH=int(WW*3220/3780);M=np.float32([[(x1-x0)/WW,0,x0],[0,y1/HH,0]]);o=cv2.warpAffine(im,M,(WW,HH),flags=cv2.INTER_AREA|cv2.WARP_INVERSE_MAP,borderMode=cv2.BORDER_REPLICATE)
Image.fromarray(o[...,::-1]).save(D+'map.img','WEBP',quality=80,method=6);print('map',o.shape,os.path.getsize(D+'map.img'))
for f in('sdf.img','far.img','surf.img','signs.img'):print(f,os.path.getsize(D+f))
