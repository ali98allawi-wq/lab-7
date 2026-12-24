# شبكة الشوارع: من خطوط الخريطة إلى عقد وحواف بالمتر
import numpy as np, math
from roads import HW,MAIN,SMALL,DIRT
S=4.07;PX0=125.0
W=lambda p:((p[0]-PX0)*S,p[1]*S)
def smooth(p,step):
    p=[np.array(q,float) for q in p]
    if len(p)==2:
        n=max(1,int(np.linalg.norm(p[1]-p[0])/step));return [p[0]+(p[1]-p[0])*i/n for i in range(n+1)]
    q=[2*p[0]-p[1]]+p+[2*p[-1]-p[-2]];o=[]
    for i in range(1,len(q)-2):
        a,b,c,d=q[i-1:i+3];L=np.linalg.norm(c-b);n=max(1,int(L/step))
        # كاتمول روم مركزي
        t0=0;t1=np.linalg.norm(b-a)**.5;t2=t1+L**.5;t3=t2+np.linalg.norm(d-c)**.5
        for k in range(n):
            t=t1+(t2-t1)*k/n
            A1=(t1-t)/(t1-t0)*a+(t-t0)/(t1-t0)*b;A2=(t2-t)/(t2-t1)*b+(t-t1)/(t2-t1)*c;A3=(t3-t)/(t3-t2)*c+(t-t2)/(t3-t2)*d
            B1=(t2-t)/(t2-t0)*A1+(t-t0)/(t2-t0)*A2;B2=(t3-t)/(t3-t1)*A2+(t-t1)/(t3-t1)*A3;o.append((t2-t)/(t2-t1)*B1+(t-t1)/(t2-t1)*B2)
    return o+[p[-1]]
def roads():
    R=[]
    hw=[list(h) for h in HW]
    hw[3]=hw[3][:-1]+[(800,399.4)] # يلتحم ويه السريع الجنوبي
    # النفق: يربط السريعين من الشمال
    tun=[(572,-2),(590,-20),(620,-34),(655,-39),(690,-34),(717,-20),(735,-2)]
    hw[0]=hw[0][0:];
    for i,h in enumerate(hw):R.append(dict(p=h,w=[26,26,20,20,20,20,20][i],c=3,fly=i==5))
    R.append(dict(p=tun,w=20,c=3,tun=True))
    for m in MAIN:R.append(dict(p=m,w=17,c=2))
    for m in SMALL:R.append(dict(p=m,w=12.5,c=1))
    for m in DIRT:R.append(dict(p=m,w=7.5,c=0))
    for r in R:r['q']=np.array([W(p) for p in smooth(r['p'],1.6)])
    return R
def seg_d(P,A,B):
    d=B-A;L=(d*d).sum(1)+1e-9;t=np.clip(((P[None]-A)*d).sum(1)/L,0,1);C=A+d*t[:,None];e=np.hypot(*(C-P).T);i=e.argmin();return e[i],i,t[i],C[i]
def clean(R):
    out=[]
    for r in R:
        q=r['q'];keep=np.ones(len(q),bool)
        for o in out:
            if r.get('tun') or o.get('tun') or r.get('fly') or o.get('fly'):continue
            A,B=o['q'][:-1],o['q'][1:];lim=(o['w']+r['w'])/2*.92
            keep&=np.array([seg_d(p,A,B)[0]>lim for p in q])
        # التقاطع القصير يبقى، والماشي فوگ شارع ثاني ينشال
        i=0
        while i<len(q):
            if keep[i]:i+=1;continue
            j=i
            while j<len(q) and not keep[j]:j+=1
            L=np.hypot(*np.diff(q[max(0,i-1):j+1],axis=0).T).sum()
            if L<62 and (i>0 and j<len(q)):keep[i:j]=True
            elif i==0 or j==len(q):
                if L<26:keep[i:j]=True
            i=j
        i=0
        while i<len(q):
            if not keep[i]:i+=1;continue
            j=i
            while j<len(q) and keep[j]:j+=1
            if np.hypot(*np.diff(q[i:j],axis=0).T).sum()>28:out.append(dict(r,q=q[i:j].copy()))
            i=j
    return out
def snap(R):
    """النهايات السايبة تلتحم بأقرب شارع"""
    for r in R:
        if r.get('tun'):continue
        for e in (0,-1):
            P=r['q'][e];best=(1e9,)
            for o in R:
                if o is r:continue
                d,i,t,C=seg_d(P,o['q'][:-1],o['q'][1:])
                if d<best[0]:best=(d,C)
            lim=46 if r['c']>0 else 40
            if .01<best[0]<lim:
                r['q']=np.vstack([best[1],r['q']]) if e==0 else np.vstack([r['q'],best[1]])
    return R
def graph(R):
    """تقسيم عند التقاطعات"""
    cuts=[dict() for _ in R]
    for a in range(len(R)):
        for b in range(a+1,len(R)):
            ra,rb=R[a],R[b]
            fl=ra.get('fly') or rb.get('fly')
            p,q=ra['q'],rb['q']
            if (p.max(0)+2<q.min(0)).any() or (q.max(0)+2<p.min(0)).any():continue
            A,B=p[:-1],p[1:]
            for j in range(len(q)-1):
                c,d=q[j],q[j+1];r=B-A;s=d-c;den=r[:,0]*s[1]-r[:,1]*s[0];den=np.where(abs(den)<1e-9,1e-9,den)
                t=((c-A)[:,0]*s[1]-(c-A)[:,1]*s[0])/den;u=((c-A)[:,0]*r[:,1]-(c-A)[:,1]*r[:,0])/den
                for i in np.where((t>=-1e-3)&(t<=1+1e-3)&(u>=-1e-3)&(u<=1+1e-3))[0]:
                    X=A[i]+r[i]*t[i]
                    if fl and FLY[0]<X[1]<FLY[1] and (min(ra['c'],rb['c'])>=1):continue
                    cuts[a][i+float(np.clip(t[i],0,1))]=X;cuts[b][j+float(np.clip(u[i],0,1))]=X
            for (r1,c1,r2,c2) in((ra,cuts[a],rb,cuts[b]),(rb,cuts[b],ra,cuts[a])):
                for e,k in((0,0.),(-1,float(len(r1['q'])-1))):
                    dd,i,t,C=seg_d(r1['q'][e],r2['q'][:-1],r2['q'][1:])
                    if dd<1.:c1[k]=C;c2[i+t]=C
    nodes=[];
    def node(P):
        for i,n in enumerate(nodes):
            if np.hypot(*(n-P))<14:return i
        nodes.append(np.array(P,float));return len(nodes)-1
    E=[]
    for r,c in zip(R,cuts):
        q=r['q'];c=dict(c);c.setdefault(0.,q[0]);c.setdefault(float(len(q)-1),q[-1]);ks=sorted(c)
        for k0,k1 in zip(ks,ks[1:]):
            m=[c[k0]]+[q[i] for i in range(int(math.floor(k0))+1,int(math.ceil(k1)))]+[c[k1]]
            m=np.array(m);L=np.hypot(*np.diff(m,axis=0).T).sum()
            a,b=node(c[k0]),node(c[k1])
            if a==b and L<60:continue
            m[0]=nodes[a];m[-1]=nodes[b]
            # نشيل النقاط اللازگة
            z=[m[0]]
            for p in m[1:-1]:
                if np.hypot(*(p-z[-1]))>4 and np.hypot(*(p-m[-1]))>4:z.append(p)
            z.append(m[-1]);E.append(dict(a=a,b=b,w=r['w'],c=r['c'],q=np.array(z),fly=bool(r.get('fly')),tun=bool(r.get('tun'))))
    # المكرر بين نفس العقدتين ومتقارب
    out=[]
    for e in sorted(E,key=lambda e:-e['c']):
        L=np.hypot(*np.diff(e['q'],axis=0).T).sum();e['L']=L;dup=False
        for o in out:
            if {o['a'],o['b']}=={e['a'],e['b']} and np.hypot(*(o['q'][len(o['q'])//2]-e['q'][len(e['q'])//2]))<25:dup=True
        if not dup:out.append(e)
    return nodes,out
FLY=(378*S,424*S)
def make():
    R=snap(clean(roads()));N,E=graph(R)
    # أكبر جزء متصل بس
    adj={}
    for i,e in enumerate(E):adj.setdefault(e['a'],[]).append(i);adj.setdefault(e['b'],[]).append(i)
    seen={};
    for s in adj:
        if s in seen:continue
        st=[s];seen[s]=s
        while st:
            u=st.pop()
            for i in adj[u]:
                for v in(E[i]['a'],E[i]['b']):
                    if v not in seen:seen[v]=s;st.append(v)
    import collections
    cnt=collections.Counter(seen.values());print('مكونات',cnt.most_common(6));top=cnt.most_common(1)[0][0]
    drop=[e for e in E if seen[e['a']]!=top];print('محذوف كم',sum(e['L'] for e in drop))
    E=[e for e in E if seen[e['a']]==top];ids={}
    for e in E:
        for k in'ab':ids.setdefault(e[k],len(ids));e[k]=ids[e[k]]
    NN=[None]*len(ids)
    for o,n in ids.items():NN[n]=N[o]
    deg=collections.Counter()
    for e in E:deg[e['a']]+=1;deg[e['b']]+=1
    print('عقد',len(NN),'حواف',len(E),'كم',sum(e['L'] for e in E)/1000,'نهايات',sum(v==1 for v in deg.values()))
    return np.array(NN),E,deg
if __name__=='__main__':
    import cv2
    N,E,deg=make();im=cv2.imread('/home/claude/refs/newmap.jpg');im=cv2.copyMakeBorder(im,60,0,0,0,cv2.BORDER_CONSTANT);im=cv2.resize(im,None,fx=2,fy=2)//2
    T=lambda q:np.int32((np.array(q)/S+[PX0,60])*2)
    for e in E:cv2.polylines(im,[T(e['q'])],False,[(90,150,220),(255,255,0),(0,255,255),(0,0,255)][e['c']],1+e['c']//2,16)
    for i,n in enumerate(N):cv2.circle(im,tuple(int(v) for v in T([n])[0]),4,(0,255,0) if deg[i]>1 else (255,0,255),-1 if deg[i]>1 else 2)
    cv2.imwrite('net.jpg',im[:,250:2100])
