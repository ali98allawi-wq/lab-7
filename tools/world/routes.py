# مسارات البلم (بين كل محطتين) والسفن
import heapq,json
from sea import *
W2=OPEN.copy()
dB=cv2.distanceTransform(OPEN,cv2.DIST_L2,5)*r
def C(p):return int((p[1]-Z0)/r),int((p[0]-X0)/r)
def astar(a,b,dist,clear,mn):
    q=2;D_=dist[::q,::q];h_,w_=D_.shape
    s=tuple(v//q for v in C(a));t=tuple(v//q for v in C(b))
    cost=np.where(D_>mn,1+3*np.clip(1-D_/clear,0,1)**2*4,1e9)
    best={s:0};pre={};H=[(0,s)]
    while H:
        f,c=heapq.heappop(H)
        if c==t:break
        for dy in(-1,0,1):
            for dx in(-1,0,1):
                if dy or dx:
                    n=(c[0]+dy,c[1]+dx)
                    if not(0<=n[0]<h_ and 0<=n[1]<w_):continue
                    k=cost[n]
                    if k>1e8 and max(abs(n[0]-t[0]),abs(n[1]-t[1]))>4 and max(abs(n[0]-s[0]),abs(n[1]-s[1]))>4:continue
                    if k>1e8:k=6
                    g_=best[c]+math.hypot(dx,dy)*k
                    if g_<best.get(n,1e18):best[n]=g_;pre[n]=c;heapq.heappush(H,(g_+math.hypot(n[0]-t[0],n[1]-t[1]),n))
    p=[t]
    while p[-1]!=s:p.append(pre[p[-1]])
    p=[np.array([(c[1]*q+.5)*r+X0,(c[0]*q+.5)*r+Z0]) for c in p[::-1]];p[0]=np.array(a,float);p[-1]=np.array(b,float);return p
def res(p,st):
    p=np.array(p,float);l=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))];n=max(2,int(l[-1]/st)+1);s=np.linspace(0,l[-1],n);return np.c_[np.interp(s,l,p[:,0]),np.interp(s,l,p[:,1])]
def smooth(p,sig,st=6,loop=False,pin=True):
    p=res(p,st);n=int(sig*3);k=np.exp(-.5*(np.arange(-n,n+1)/sig)**2);k/=k.sum()
    if loop:q=np.concatenate([p[-n-1:-1],p,p[1:n+1]])
    else:q=np.concatenate([2*p[0]-p[n:0:-1],p,2*p[-1]-p[-2:-n-2:-1]])
    return np.c_[np.convolve(q[:,0],k,'valid'),np.convolve(q[:,1],k,'valid')]
def simp(p,e):
    p=np.array(p,'f4');return cv2.approxPolyDP(p.reshape(-1,1,2),e,False)[:,0]
# المحطات: نقطة الحافة، الاتجاه للماي، ارتفاع الحافة
DOCK=[(586.1,1713.5,-1,0,.25),(1628,2336.2,0,1,.05),(3333.3,1619.9,-1,0,.05),(3072.9,809.9,0,1,.05)]
M=[]
for x,z,ox,oz,y in DOCK:M.append((x+ox*(2.6+2.8+1.05),z+oz*(2.6+2.8+1.05)))
B={}
for i in range(4):
    for j in range(i+1,4):
        def out(k):
            o=np.array(DOCK[k][2:4]);s=np.array((-o[1],o[0]));m=np.array(M[k]);return m,m+s*14+o*5,m+s*30+o*34
        a,a1,a2=out(i);b,b1,b2=out(j)
        # البلم يطلع بمقدمته (اتجاه s) ويرجع بنفس الاتجاه
        sj=np.array((-DOCK[j][3],DOCK[j][2]));b1=b-sj*14+np.array(DOCK[j][2:4])*5;b2=b-sj*30+np.array(DOCK[j][2:4])*34
        mid=astar(a2,b2,dB,90,10);p=[a,a1]+mid+[b1,b];p=smooth(p,5,6);p[0]=a;p[-1]=b
        l=np.hypot(*np.diff(p,axis=0).T).sum();cl=min(dB[C(q)] for q in p[8:-8]);B['%d%d'%(i,j)]=simp(p,.8).round(1).tolist();print(i,j,round(l),'قرب',cl,len(B['%d%d'%(i,j)]))
# السفن
W1=(W==1).astype('u1');lab=cv2.connectedComponents(W)[1];W1=(lab==order[0]).astype('u1');dS=cv2.distanceTransform(W1,cv2.DIST_L2,5)*r
SH=[]
def seg(p,rev=0):
    return {'r':rev,'p':simp(p,1.2).round(1).tolist()}
BX=2560,3420 # جنوب بالبحر
def loop(pts,cl,mn,sig):
    p=[]
    for a,b in zip(pts,pts[1:]):p+=astar(a,b,dS,cl,mn)[:-1]
    p.append(np.array(pts[-1],float));return smooth(p,sig,10,loop=np.allclose(pts[0],pts[-1]))
def berth(bx,bz,px_,far):
    # يطلع لورا على خط الرصيف ويلف ذيله شرقاً، وبعدها يمشي گدام
    back=smooth([(bx,bz),(bx,bz-95),(bx+12,bz-135),(bx+45,bz-165),(px_,bz-178)],4,6);back[0]=(bx,bz)
    e=back[-1];d=back[-1]-back[-2];d/=np.hypot(*d)
    st=[e-d*k for k in(0,40,80)]
    out=st+loop([tuple(st[-1]),(1350,2700),*far,(1300,2690),(1560,2690)],160,26,9).tolist()
    out=out+[(bx-10,bz-160),(bx,bz-95),(bx,bz)]
    q=smooth(out,6,10);q[0]=e;q[-1]=(bx,bz);return [seg(back,1),seg(q)],q
for (bx,bz,pxx,far,L,wd,k) in((1688.9,2868,1790,[(700,2650),(250,1900),(-250,2500),(600,3450)],84,13.4,'c'),(1806.4,2862,1835,[(700,2800),(850,3380),(2300,3400),(2900,3180),(3150,3250),(2950,3480),(2000,3540),(560,3520),(480,3050)],84,13.4,'d')):
    s,q=berth(bx,bz,pxx,far);l=np.hypot(*np.diff(q,axis=0).T).sum();print('سفينة',k,round(l),min(dS[C(v)] for v in q[14:-26]));SH.append(dict(k=k,l=L,w=wd,berth=[bx,bz],seg=s))
for k,L,wd,pts in(('c',84,13.4,[(600,3300),(2200,3330),(3600,3150),(3800,1900),(3930,1500),(4080,1900),(4020,3350),(3650,3590),(560,3600),(330,3420),(600,3300)]),('d',84,13.4,[(3050,3080),(3600,2900),(3650,2250),(3300,2250),(2950,2450),(2850,2900),(3050,3080)]),('f',34,7.6,[(330,2400),(-100,1500),(-60,1000),(500,1500),(330,2400)])):
    q=loop(pts,120,24,7);l=np.hypot(*np.diff(q,axis=0).T).sum();print('سفينة',k,round(l),min(dS[C(v)] for v in q));SH.append(dict(k=k,l=L,w=wd,seg=[seg(q)]))
json.dump(dict(dock=DOCK,boats=B,ships=SH),open('routes.json','w'));import os;print(os.path.getsize('routes.json'))
im=cv2.imread('sea.jpg')
def dr(p,c,t=2):cv2.polylines(im,[np.array([px(*q) for q in p]).round().astype('i4')],False,c,t)
for k,v in B.items():dr(v,(0,200,255),1)
for s,c in zip(SH,[(0,0,255),(0,255,0),(255,0,255),(255,255,0),(0,120,255)]):
    for q in s['seg']:dr(q['p'],c)
cv2.imwrite('routes.jpg',im)
