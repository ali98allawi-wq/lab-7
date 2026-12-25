"""ملابس عراقية مصنوعة هنا: دشداشة، عباية، حجاب، شماغ وعگال. قماش ينزل فوگ الجسم"""
import numpy as np,cv2,subprocess
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
from PIL import Image,ImageDraw
Q=.006
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def occ(V,F,lo,hi):
    """حجم الجسم: نقاط كثيفة على السطح وبعدها كل مقطع ينترس"""
    n=np.ceil((hi-lo)/Q).astype(int);O=np.zeros(n,bool);A,B,C=[V[F[:,i]] for i in range(3)]
    for i in range(9):
        for j in range(9-i):
            u,v=i/8,j/8;p=A+(B-A)*u+(C-A)*v;k=np.floor((p-lo)/Q).astype(int);k=k[((k>=0)&(k<n)).all(1)];O[k[:,0],k[:,1],k[:,2]]=True
    O=nd.binary_closing(O,iterations=2)
    for y in range(n[1]):O[:,y]=nd.binary_fill_holes(O[:,y])
    return O
def hull(m):
    p=np.argwhere(m)
    if len(p)<4:return m
    o=np.zeros(m.shape,np.uint8);cv2.fillConvexPoly(o,cv2.convexHull(p[:,::-1].astype(np.int32)),1);return o>0
def sdf(O,s):return nd.gaussian_filter(((nd.distance_transform_edt(~O)-nd.distance_transform_edt(O))*Q).astype(np.float32),s)
def grid(lo,O):return [lo[i]+(np.arange(O.shape[i])+.5)*Q for i in range(3)]
def surf(f,lo):
    v,F,_,_=marching_cubes(f,0.);return v*Q+lo+Q/2,F
def big(V,F):
    """أكبر قطعة بس"""
    from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components as cc
    e=np.r_[F[:,:2],F[:,1:]];_,l=cc(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(V),len(V))),False);c=np.bincount(l[F[:,0]]);F=F[l[F[:,0]]==c.argmax()];return F
def simp(V,F,n,err=.02):
    u,i=np.unique(F,return_inverse=True);V=V[u];F=i.reshape(-1,3);V.astype('<f4').tofile('/tmp/rb.p');F.astype('<u4').tofile('/tmp/rb.i');print('tri',len(F),subprocess.check_output(['node','lod1.mjs','/tmp/rb',str(n),str(err)]).decode().strip(),flush=True)
    F=np.fromfile('/tmp/rb.o','<u4').reshape(-1,3).astype(int);u,i=np.unique(F,return_inverse=True);return V[u],i.reshape(-1,3)
def out(V,F,want):
    """المثلث للبره"""
    n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]);return F if (n*want(V[F].mean(1))).sum()>0 else F[:,::-1]
class Maker:
    def __init__(s,TP,Jg,SRC,BI,bi,bw,HW,FACE,deltas,ALL,nrm):
        s.TP=TP;s.J=Jg;s.vi=np.unique(SRC);r=np.full(len(bi),-1);r[s.vi]=np.arange(len(s.vi));s.F=r[SRC][BI];s.bi=bi;s.bw=bw;s.HW=HW;s.deltas=deltas;s.ALL=ALL;s.nrm=nrm;s.SRC=SRC
    def bind(s,V,g,k,sig):
        """كل نقطة قماش تتبع أقرب نقاط الجسم"""
        B=s.TP[g+'0'][s.vi];d,i=cKDTree(B).query(V,k=k);w=np.exp(-((d-d[:,:1])/sig)**2);w/=w.sum(1,keepdims=True);return s.vi[i],w
    def part(s,key,slot,gs,V,F,U,i,w,W,cov,lum,tx,head=False):
        g=gs[0];p={'slot':slot,'g':gs,'tx':tx,'uv':U,'I':F,'cut':False,'lum':lum,'key':key,'src':np.arange(len(V))}
        o=np.argsort(-W,1)[:,:4];q=np.take_along_axis(W,o,1);q/=q.sum(1,keepdims=True);o[q==0]=0;p['bi']=o;p['bw']=q
        p['pos']={k:V+np.einsum('vk,vkj->vj',w,(s.TP[k]-s.TP[g+'0'])[i]) for k in s.ALL if k[0] in gs}
        _,m=np.unique(np.round(V,5),axis=0,return_inverse=True);p['n']=s.nrm(V,m.ravel(),F);p['hide']=cov[s.SRC] if cov is not None else None
        if head:p['d']={k:v for k,v in s.deltas(lambda d:np.einsum('vk,vkj->vj',w,d[i])).items() if k[0] in gs}
        return p
    def W(s,i,w):
        o=np.zeros((len(i),28))
        for a in range(i.shape[1]):
            for b in range(4):np.add.at(o,(np.arange(len(i)),s.bi[i[:,a],b]),s.bw[i[:,a],b]*w[:,a])
        for a in(22,23,24):o[:,8]+=0
        return o
    # ============ دشداشة وعباية ============
    def robe(s,g,key,n,tor=.014,cuff=.030,flare=11.,hem=.075,fold=.010,wrist=.012,arms=1.):
        V=s.TP[g+'0'][s.vi];J=s.J[g+'0'];nm=['pelvis','spine_01','spine_02','spine_03','neck_01','head'];neck=J[4];hd=J[5]
        lo=V.min(0)-.12;hi=V.max(0)+.12;lo[1]=-.06;O=occ(V,s.F,lo,hi);X,Y,Z=grid(lo,O)
        sh=J[7] if abs(J[7][0])>.1 else J[8];wr=max(abs(J[i][0]) for i in range(22) if 'hand' in s.GN[i]);ysh=sh[1];xs=abs(sh[0])
        cl=lambda z:neck[1]+.020-.42*np.clip(z-neck[2],-.05,.07);collar=neck[1]+.02;xc=np.abs(X)<.17;O[np.ix_(xc,Y>collar+.03,np.ones(len(Z),bool))]=False
        arm=ysh-.115;ya=int(np.searchsorted(Y,arm));cum=None
        for y in range(ya,-1,-1):
            m=hull(O[:,y]) if O[:,y].any() else np.zeros(O[:,y].shape,bool)
            m=m if cum is None else hull(m|cum)
            cum=m;O[:,y]=m
        P_=np.pad(O,8);P_=nd.binary_closing(P_,nd.generate_binary_structure(3,2),iterations=6)[8:-8,8:-8,8:-8];xx=(np.abs(X)>xs-.12)&(np.abs(X)<xs+.10);O=np.where(xx[:,None,None],P_|O,O)
        f=sdf(O,2.1);GX,GY,GZ=np.meshgrid(X,Y,Z,indexing='ij');ax=np.abs(GX);f2=nd.gaussian_filter1d(f,5.,1);kk=ss(arm+.02,arm-.06,GY);f=f*(1-kk)+f2*kk
        iso=tor+(cuff-tor)*ss(xs+.02,wr,ax);nr=ss(.13,.07,np.hypot(GX,GZ-neck[2]))*ss(neck[1]-.03,neck[1]+.01,GY);iso=iso*(1-nr)+.007*nr
        th=np.arctan2(GX,GZ);am=fold*ss(arm-.12,.05,GY)*(ax<xs+.05);iso=iso+am*(np.sin(th*7+.6)*.55+np.sin(th*12+2.)*.45+.4)
        iso=iso+np.clip(arm-GY,0,2)/flare*(ax<.5)
        # الكم ينزل شوية من جوه
        iso=iso+arms*.012*ss(xs+.10,wr,ax)*np.clip((ysh-GY)/.05,0,1)
        v,F=surf(f-iso,lo);cw=wr-wrist;x=np.abs(v[:,0]);near=x<.16;cy=cl(v[:,2])
        bad=(x>cw)|((v[:,1]>cy)&near)|(v[:,1]<hem);F=F[bad[F].sum(1)<3]
        v[:,0]=np.clip(v[:,0],-cw,cw);v[:,1]=np.maximum(v[:,1],hem);q=near&(v[:,1]>cy);v[q,1]=cy[q];F=big(v,F);F=F[np.linalg.norm(np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]]),axis=1)>1e-9]
        # ياخة واگفة
        v,F=simp(v,F,n);F=out(v,F,lambda c:np.c_[c[:,0]*(np.abs(c[:,0])<xs),np.zeros(len(c)),c[:,2]-neck[2]])
        fn=np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]]);side=(fn[:,2]<0).astype(int);k,iv=np.unique(np.c_[F.ravel(),np.repeat(side,3)],axis=0,return_inverse=True);v=v[k[:,0]];F=iv.reshape(-1,3);sd=k[:,1]
        U=np.c_[.25+.5*sd+v[:,0]*np.where(sd,-1,1)*.31,1-(v[:,1]+.02)/1.62]
        i1,w1=s.bind(v,g,8,.02);W1=s.W(i1,w1);hip=J[0][1];ix=s.GN.index;kn=J[ix('calf_l')][1];a=.5+.5*np.tanh(v[:,0]/.075);c=ss(kn+.10,kn-.10,v[:,1]);pe=.42-.17*ss(hip,kn,v[:,1]);W2=np.zeros_like(W1);W2[:,0]=pe;W2[:,ix('thigh_l')]=(1-pe)*a*(1-c);W2[:,ix('thigh_r')]=(1-pe)*(1-a)*(1-c);W2[:,ix('calf_l')]=(1-pe)*a*c;W2[:,ix('calf_r')]=(1-pe)*(1-a)*c;t=ss(hip+.06,hip-.14,v[:,1])[:,None];W=W1*(1-t)+W2*t
        for h in(22,25):
            hn=s.GN.index('hand_l' if h==22 else 'hand_r');W[:,hn]+=W[:,h:h+3].sum(1);W[:,h:h+3]=0
        W=s.even(v,F,W,8)
        il=s.TP[g+'0'];cov=np.zeros(len(il),bool);xa=np.abs(il[:,0]);r=np.hypot(il[:,0],il[:,2]-neck[2]);cov[s.vi]=True;cov&=(xa<cw-.03)&(il[:,1]>hem+.035)&~((r<.14)&(il[:,1]>cl(il[:,2])-.022))&(s.HW<.5)
        return v,F,U,*s.bind(v,g,12,.03),W,cov
    def even(s,v,F,W,n):
        from scipy.sparse import coo_matrix,diags
        _,m=np.unique(np.round(v,5),axis=0,return_inverse=True);m=m.ravel();N=m.max()+1;G=m[F];e=np.r_[G[:,:2],G[:,1:],G[:,[2,0]]];e=np.r_[e,e[:,::-1]];A=coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(N,N)).tocsr();A.data[:]=1;A=diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A;w=np.zeros((N,W.shape[1]));w[m]=W
        for _ in range(n):w=.5*w+.5*(A@w)
        return w[m]
    # ============ غطاء الراس ============
    def head(s,g,kind,n):
        V=s.TP[g+'0'][s.vi];J=s.J[g+'0'];hd=J[5];neck=J[4];hv=V[s.HW[s.vi]>.9];ey=s.eye[g];top=hv[:,1].max();up=hv[hv[:,1]>ey+.02];zc=(up[:,2].max()+up[:,2].min())/2;xw=np.abs(up[:,0]).max()
        lo=np.array([-.34,neck[1]-.42,V[:,2].min()-.16]);hi=np.array([.34,top+.08,V[:,2].max()+.12]);O=occ(V,s.F,lo,hi);X,Y,Z=grid(lo,O);GX,GY,GZ=np.meshgrid(X,Y,Z,indexing='ij');GZ0=GZ-zc
        ysh=J[7][1];yw=int(np.searchsorted(Y,ey+.02));B=O.copy();H=np.zeros_like(O);ye=int(np.searchsorted(Y,neck[1]-.02));cum=None;rad=np.hypot(X[:,None],Z[None]-zc)<.16
        for y in range(len(Y)-1,-1,-1):
            m=O[:,y]&rad if y>=ye else np.zeros(O[:,y].shape,bool)
            if y<yw:
                if kind=='shemagh':
                    m=m|cum
                    if (yw-y)%4==0:m=nd.binary_dilation(m)
                elif Y[y]>neck[1]-.01:
                    # يلتف على الرگبة
                    k=1-.16*ss(ey-.06,neck[1]+.03,Y[y]);c=cv2.warpAffine(base.astype(np.float32),np.float32([[k,0,(1-k)*cz],[0,k,(1-k)*cx]]),base.shape[::-1])>.5;m=m|c
                else:
                    m=cum if (yw-y)%2 else nd.binary_dilation(cum)
            else:
                m=hull(m)
            if y==yw:base=m;cx=np.argwhere(m)[:,0].mean();cz=np.argwhere(m)[:,1].mean()
            cum=m;H[:,y]=m
        lim=neck[1]-.10 if kind=='shemagh' else neck[1]-.05
        fb=sdf(B,2.2);fh=sdf(H,2.0);over=.034 if kind!='shemagh' else .032
        fb=np.where(GY<neck[1]+.05,fb-over,9.);sm=fh-(.011 if kind=='shemagh' else .010)
        H2=np.where(GY>lim-.16,sm,9.);k_=.03;h_=np.clip(.5+.5*(fb-H2)/k_,0,1);f=fb*(1-h_)+H2*h_-k_*h_*(1-h_);f=nd.gaussian_filter(f.astype(np.float32),1.2)
        th=np.arctan2(GX,GZ0);f-=.006*ss(ey-.04,neck[1]-.05,GY)*(np.sin(th*9+1)*.6+np.sin(th*15)*.4)
        v,F=surf(f,lo);z=v[:,2]-zc;a=np.abs(np.arctan2(v[:,0],z));x=np.abs(v[:,0])
        if kind=='shemagh':
            low=neck[1]-.20+.13*ss(.02,.24,x)+.02*np.cos(a*6);bad=v[:,1]<low
            # الفتحة: من الگصة لتحت، وتوسع يم الحنك
            wid=.80*xw+.004+.012*ss(ey,neck[1]-.02,v[:,1]);o=(z>.0)&(x<wid)&(v[:,1]<ey+.050-.018*(x/wid)**2);bad|=o|(x>.225)
        else:
            low=neck[1]-.155+.11*ss(.03,.20,x);bad=v[:,1]<low;cyy=ey-.030;e=np.hypot(v[:,0]/(xw*.80),(v[:,1]-cyy)/np.where(v[:,1]>cyy,.088,.083));o=(z>.0)&(e<1);bad|=o|(x>.20)
        F=F[bad[F].sum(1)==0]
        # ننعم الحافة: كل نقطة حافة تصير وسط جيرانها
        for _ in range(10):
            ed=np.sort(np.r_[F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]],1);ue,c=np.unique(ed,axis=0,return_counts=True);b=ue[c==1];S_=np.zeros_like(v);C_=np.zeros(len(v));
            for p,q in((0,1),(1,0)):np.add.at(S_,b[:,p],v[b[:,q]]);np.add.at(C_,b[:,p],1)
            m=C_>=2;v[m]=v[m]*.4+.6*S_[m]/C_[m][:,None]
        F=big(v,F);v,F=simp(v,F,n,.03);F=out(v,F,lambda c:np.c_[c[:,0],np.zeros(len(c)),c[:,2]-zc])
        fn=np.abs(np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]]))*[1,1.3,1];sd=fn.argmax(1);k,iv=np.unique(np.c_[F.ravel(),np.repeat(sd,3)],axis=0,return_inverse=True);v=v[k[:,0]];F=iv.reshape(-1,3);sd=k[:,1]
        U=np.where((sd==0)[:,None],v[:,[2,1]],np.where((sd==1)[:,None],v[:,[0,2]],v[:,[0,1]]))/.20
        i,w=s.bind(v,g,14,.03);W=s.W(i,w);t=ss(neck[1]-.02,ey-.05,v[:,1])[:,None];hw=np.zeros_like(W);hw[:,5]=1;W=W*(1-t)+hw*t
        for a_ in 'lr':u=s.GN.index('upperarm_'+a_);c_=s.GN.index('clavicle_'+a_);W[:,c_]+=W[:,u]*.65;W[:,u]*=.35
        W=s.even(v,F,W,14)
        il=s.TP[g+'0'];cov=np.zeros(len(il),bool);r=il-[0,0,zc];cov[s.vi]=True
        if kind=='shemagh':cov&=((il[:,1]>ey+.075)|((r[:,2]<-.02)&(il[:,1]>neck[1]+.02)))&(s.HW>.5)
        else:
            e=np.hypot(il[:,0]/(xw*.80+.012),(il[:,1]-cyy)/.105);cov&=(((e>1.05)|(r[:,2]<-.01))&(s.HW>.5)&(il[:,1]>neck[1]))|((s.HW<=.5)&(il[:,1]>neck[1]-.03)&(np.hypot(il[:,0],r[:,2])<.10))
        s.last=(f,lo,zc,ey,xw);return v,F,U,i,w,W,cov
    def egal(s):
        """عگال: حلقتين على خط الگصة"""
        f,lo,zc,ey,xw=s.last;an=np.linspace(0,2*np.pi,49)[:-1];Vs=[];Fs=[];Us=[];
        for r_ in range(2):
            C=[]
            for a in an:
                d=np.array([np.sin(a),0,np.cos(a)]);y=ey+.056+.0155*r_-.010*(1-np.cos(a))/2;R=np.arange(.04,.18,.001);P=np.array([0,y,zc])+R[:,None]*d;q=nd.map_coordinates(f,((P-lo)/Q-.5).T,order=1,mode='nearest');j=np.argmax(q>0);C.append(P[j]+d*.0045)
            C=np.array(C);T_=np.roll(C,-1,0)-np.roll(C,1,0);T_/=np.linalg.norm(T_,axis=1,keepdims=True);up=np.array([0,1.,0]);S_=np.cross(T_,up);o=len(np.concatenate(Vs)) if Vs else 0
            for q in range(8):
                b=2*np.pi*q/8;Vs.append(C+(S_*np.cos(b)+up*np.sin(b))*.0078)
            i=np.arange(48)
            for q in range(8):
                A=o+q*48+i;B_=o+q*48+(i+1)%48;C2=o+((q+1)%8)*48+i;D=o+((q+1)%8)*48+(i+1)%48;Fs+=[np.c_[A,B_,C2],np.c_[B_,D,C2]]
        v=np.concatenate(Vs);F=np.concatenate(Fs);F=out(v,F,lambda c:np.c_[c[:,0],0*c[:,0],c[:,2]-zc]*(np.hypot(c[:,0],c[:,2]-zc)>np.hypot(c[:,0],c[:,2]-zc).mean())[:,None]);i,w=s.bind(v,'m',14,.03);W=np.zeros((len(v),28));W[:,5]=1;return v,F,np.zeros((len(v),2))+.5,i,w,W,None
# ============ أقمشة ============
def noise(n,s,seed):
    r=np.random.default_rng(seed).normal(size=(n,n));r=nd.gaussian_filter(r,s,mode='wrap');return r/np.abs(r).max()
def t_robe(kind):
    n=1024;a=np.full((n,n,3),214. if kind=='dish' else 26.);k=1. if kind=='dish' else .35;a+=(noise(n,(60,5),1)*13+noise(n,(1.2,.6),2)*7)[...,None]*k;im=Image.fromarray(np.clip(a,0,255).astype(np.uint8));d=ImageDraw.Draw(im);X=lambda x:(.25+x*.31)*n;Yy=lambda y:(1-(y+.02)/1.62)*n
    if kind=='dish':
        ln=(172,172,170);d.line([X(-.014),Yy(1.5),X(-.014),Yy(1.13)],fill=ln,width=2);d.line([X(.014),Yy(1.5),X(.014),Yy(1.13)],fill=ln,width=2);d.line([X(-.014),Yy(1.13),X(.014),Yy(1.13)],fill=ln,width=2)
        for y in np.linspace(1.47,1.17,5):d.ellipse([X(0)-3,Yy(y)-3,X(0)+3,Yy(y)+3],fill=(238,238,236),outline=(140,140,138))
        d.line([X(.055),Yy(1.31),X(.055),Yy(1.19),X(.105),Yy(1.175),X(.150),Yy(1.19),X(.150),Yy(1.31),X(.055),Yy(1.31)],fill=ln,width=2)
        for o in(0,.5):
            for x in(-.70,.70):d.line([X(x)+o*n,Yy(1.6),X(x)+o*n,Yy(1.25)],fill=ln,width=2)
            d.line([o*n,Yy(.105),(o+.5)*n,Yy(.105)],fill=ln,width=2)
    else:
        g=(196,158,78);d.line([X(0),Yy(1.5),X(0),Yy(.0)],fill=(8,8,9),width=3)
        for x in(-.020,.020):d.line([X(x),Yy(1.5),X(x),Yy(0)],fill=g,width=3)
        for i,y in enumerate(np.arange(.06,1.42,.030)):
            for x in(-.034,.034):c,r=(X(x),Yy(y)),3.4;d.polygon([(c[0],c[1]-r*1.5),(c[0]+r,c[1]),(c[0],c[1]+r*1.5),(c[0]-r,c[1])],fill=g)
        for o in(0,.5):
            for x in(-.66,.66):
                d.line([X(x)+o*n,Yy(1.6),X(x)+o*n,Yy(1.1)],fill=g,width=4);d.line([X(x*.965)+o*n,Yy(1.6),X(x*.965)+o*n,Yy(1.1)],fill=g,width=1)
    return im
def t_shem(c):
    """نقشة الشماغ: مربعات متشابكة وخطوط"""
    n=512;S=8;m=n*2;im=Image.new('RGB',(m,m),(238,236,230));d=ImageDraw.Draw(im);q=m//S//2
    for i in range(S*2):
        for j in range(S*2):
            x,y=i*q,j*q
            if (i+j)%2==0:d.rectangle([x+q*.10,y+q*.10,x+q*.90,y+q*.90],fill=c);d.rectangle([x+q*.40,y+q*.40,x+q*.60,y+q*.60],fill=(238,236,230))
            else:d.line([x,y+q*.5,x+q,y+q*.5],fill=c,width=int(q*.12));d.line([x+q*.5,y,x+q*.5,y+q],fill=c,width=int(q*.12))
    a=np.asarray(im.resize((n,n),Image.LANCZOS)).astype(float)+noise(n,(1,1),3)[...,None]*8;return Image.fromarray(np.clip(a,0,255).astype(np.uint8))
def t_plain():a=np.full((256,256,3),205.)+(noise(256,(9,9),4)*7+noise(256,(1,.6),5)*7)[...,None];return Image.fromarray(np.clip(a,0,255).astype(np.uint8))
