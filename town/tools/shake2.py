exec(open('/home/claude/work/shake.py').read().split("q0=[")[0])
from scipy.optimize import least_squares
class S2(Solve):
    def res(s,x): 
        o=Solve.res(s,x); q=x[6:]; return np.concatenate([o,(q-s.q0)*.22,q[3:16:4]*2.5,(x[3:6])/.010*.6,x[:3]/.15*.6])
def go(tilt,z,y,a,b,xo=-.001,its=5,show=None,yaw=.0):
    q0=[]
    for k in range(4): q0+=[a+.06*k,b+.05*k,b*.55,0]
    q0+=[-.10,.10,.10,.10,.15]; f=[yaw,-tilt,1]; n=[1,0,-yaw]; x=np.zeros(27); x[6:]=q0; B=None
    for it in range(its):
        s=S2(h,None,f,n,[xo,y,z],q0=q0,rot=.15,mv=.01,want={'keep':1}); P=s.pts(x)@RY.T if B is None else B*.0+s.pts(x)@RY.T; s.sdf=SDF(P,h.T,[0,0,0],.12,.004); s.prep(); s.PW=[120,250,400,500,600][min(it,4)]; s.att=6
        y_=least_squares(s.res,x,x_scale=np.r_[[.1]*3,[.01]*3,[.3]*21],max_nfev=9,diff_step=1e-4).x; x=x*.4+y_*.6
    P=s.pts(x); d=SDF(P@RY.T,h.T,[0,0,0],.12,.004)(P); k=s.pad>0; return s,x,-d.min()*1000,(d<-.002).sum(),(d[k]<.004).sum(),np.clip(d[k],0,.05).mean()*1000,P
if __name__=='__main__':
    R=[]
    for tilt in (.25,.5):
        for z in (-.0,-.02):
            for (a,b) in ((.45,.8),):
                for y in (0,.012):
                    r=go(tilt,z,y,a,b,its=3); print(tilt,z,y,a,b,'in %.1f n %d touch %d gap %.1f'%r[2:6],flush=True); R.append((r[2]+r[5]*1.0+r[3]*.02,(tilt,z,y,a,b),r))
    R.sort(key=lambda q:q[0]); V=[]
    for q in R[:3]:
        P=q[2][6]; draw([(P,h.T,(150,180,225)),(P@RY.T,h.T,(70,100,160))],'/tmp/hz.jpg',views=((0,-90),(80,0),(-80,0),(20,130)),sz=330,c=[0,0,0],r=.14); im=cv2.imread('/tmp/hz.jpg') if 'cv2' in globals() else __import__('cv2').imread('/tmp/hz.jpg'); V.append(np.hstack([im[y0:y0+330,x0:x0+330] for y0 in range(0,im.shape[0],330) for x0 in range(0,im.shape[1],330)][:4])); print(q[1])
    __import__('cv2').imwrite('/tmp/h.jpg',np.vstack(V))
