import kit,props5,trees
from bake import *
def td(n,W=400,H=400):
    ps=[]
    for s in KIT[n]['s']:
        if s['a'][0]!='@':continue
        o=s['o'];k=s['nv'];P=np.frombuffer(blob,'<f4',k*3,o).reshape(-1,3).astype(float);U=np.frombuffer(blob,'<f4',k*2,o+24*k).reshape(-1,2).astype(float);T=np.frombuffer(blob,'<i4',s['i'][0][1]*3,s['i'][0][0]).reshape(-1,3).astype(int);im=cv2.imread(f'out/t_{n}.png',-1);ps.append(dict(p=P,n=P,u=U,t=T,m=dict(col=[1,1,1,1],raw=np.ones(3),two=True),im=im))
    sv=KIT[n]['s'];KIT[n]['s']=[s for s in sv if s['a'][0]!='@'];ps+=tex_parts(n);KIT[n]['s']=sv;return shot(ps,lambda q:q['im'],W,H,30,8)
sheet([td(n) for n in('fir','isl','dpalm','cpalm')],4,'/tmp/t.jpg');save()
