import pickle,numpy as np,cv2,math
g=pickle.load(open('g.pkl','rb'));w1=pickle.load(open('w1.pkl','rb'));w2=pickle.load(open('w2.pkl','rb'))
D=7;X0=g['X0'];Z0=g['Z0'];G=g['G'];r=4
H=cv2.resize(G.astype('f4'),None,fx=1,fy=1);
w=int(G.shape[1]*D/r);h=int(G.shape[0]*D/r)
mx=((np.arange(w)+.5)*r/D);my=((np.arange(h)+.5)*r/D)
A=cv2.remap(G.astype('f4'),*np.meshgrid(mx.astype('f4'),my.astype('f4')),cv2.INTER_LINEAR)
W=(A<-2.6).astype('u1')
def px(x,z):return ((x-X0)/r,(z-Z0)/r)
for s in w2['SURF']:
    x,z,hx,hz,a=s[:5];c,sn=math.cos(a),math.sin(a)
    P=[px(x+u*hx*c+v*hz*sn,z-u*hx*sn+v*hz*c) for u,v in((-1,-1),(1,-1),(1,1),(-1,1))];cv2.fillPoly(W,[np.array(P).round().astype('i4')],0)
OPEN=W.copy()
low=[]
for d in w1['DECK']:
    P=np.array([px(q[0],q[2]) for q in d['p']]).round().astype('i4');cv2.polylines(W,[P],False,0,max(1,int(d['w']/r)))
n,L,st,_=cv2.connectedComponentsWithStats(W);order=np.argsort(-st[1:,4])[:5]+1;print([(int(i),st[i].tolist()) for i in order])
dist=cv2.distanceTransform(W,cv2.DIST_L2,5)*r
if __name__=='__main__':
    im=np.zeros((h,w,3),'u1');im[:]=(90,140,110);im[OPEN>0]=(120,90,60);im[W>0]=(200,150,80);im[dist>25]=(230,190,120)
    for i,(x,z) in enumerate([(586,1722),(1628,2333),(3338,1620),(3008,790)]):cv2.circle(im,tuple(int(v) for v in px(x,z)),8,(0,0,255),-1)
    for k in range(0,5000,500):
        cv2.putText(im,str(k),tuple(int(v) for v in px(k,-600)),0,.5,(255,255,255));cv2.putText(im,str(k),tuple(int(v) for v in px(-400,k)),0,.5,(255,255,255))
    cv2.imwrite('sea.jpg',im);print(im.shape)
