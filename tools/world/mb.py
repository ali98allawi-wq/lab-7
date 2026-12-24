import numpy as np,math
# طبقات الخامات: لازم تطابق tex.py
LY=dict(plain=0,brick=1,stone=2,plaster=3,wood=4,metal=5,tile=6,asphalt=7,concrete=8,glass=9,grass=10,lattice=11,sign=12,roof=13,glow=14,leaf=15)
def col(c):
    if isinstance(c,str):return tuple(int(c[i:i+2],16)/255 for i in(0,2,4))
    return tuple(c)
class MB:
    """يجمع مثلثات: موقع، ناظم، لون، uv بالمتر، طبقة"""
    def __init__(s):s.p=[];s.n=[];s.c=[];s.u=[];s.l=[];s.M=None
    def xf(s,x=0,y=0,z=0,a=0):s.M=(x,y,z,math.cos(a),math.sin(a))if(x or y or z or a) else None
    def _v(s,q):
        if s.M is None:return q
        x,y,z,c,k=s.M;return (q[0]*c+q[2]*k+x,q[1]+y,-q[0]*k+q[2]*c+z)
    def _n(s,q):
        if s.M is None:return q
        c,k=s.M[3:];return (q[0]*c+q[2]*k,q[1],-q[0]*k+q[2]*c)
    def tri(s,a,b,c,co,ly='plain',uv=((0,0),(0,0),(0,0)),n=None,glow=0):
        if n is None:
            A,B,C=map(np.array,(a,b,c));n=np.cross(B-A,C-A);k=np.linalg.norm(n)
            if k<1e-9:return
            n=tuple(n/k);n=(n,n,n)
        co=col(co)
        for q,t,m in((a,uv[0],n[0]),(c,uv[2],n[2]),(b,uv[1],n[1])): # ترتيب گودو: باتجاه عقارب الساعة
            s.p.append(s._v(q));s.n.append(s._n(m));s.c.append((*co,glow));s.u.append(t);s.l.append(LY[ly])
    def quad(s,a,b,c,d,co,ly='plain',uv=None,glow=0):
        if uv is None:uv=((0,0),)*4
        s.tri(a,b,c,co,ly,(uv[0],uv[1],uv[2]),None,glow);s.tri(a,c,d,co,ly,(uv[0],uv[2],uv[3]),None,glow)
    def box(s,x0,x1,y0,y1,z0,z1,co,ly='plain',faces='frltbB',top=None,tl=None,glow=0,uvf=None):
        """faces: f أمام(+z) b خلف r يمين(+x) l يسار t فوق B تحت"""
        if x1-x0<1e-4 or y1-y0<1e-4 or z1-z0<1e-4:return
        F=dict(f=(((x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)),((x0,-y0),(x1,-y0),(x1,-y1),(x0,-y1))),
               b=(((x1,y0,z0),(x0,y0,z0),(x0,y1,z0),(x1,y1,z0)),((-x1,-y0),(-x0,-y0),(-x0,-y1),(-x1,-y1))),
               r=(((x1,y0,z1),(x1,y0,z0),(x1,y1,z0),(x1,y1,z1)),((-z1,-y0),(-z0,-y0),(-z0,-y1),(-z1,-y1))),
               l=(((x0,y0,z0),(x0,y0,z1),(x0,y1,z1),(x0,y1,z0)),((z0,-y0),(z1,-y0),(z1,-y1),(z0,-y1))),
               t=(((x0,y1,z1),(x1,y1,z1),(x1,y1,z0),(x0,y1,z0)),((x0,z1),(x1,z1),(x1,z0),(x0,z0))),
               B=(((x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1)),((x0,z0),(x1,z0),(x1,z1),(x0,z1))))
        for k in faces:
            q,uv=F[k];c_,l_=(top or co,tl or ('plain' if top else ly)) if k in 't' else (co,ly)
            if uvf and k==uvf[0]:uv=uvf[1]
            s.quad(*q,c_,l_,uv,glow)
    def oq(s,a,b,c,d,want,co,ly='plain',uv=None,glow=0):
        n=np.cross(np.subtract(b,a),np.subtract(c,a))
        if np.linalg.norm(n)<1e-7:n=np.cross(np.subtract(c,a),np.subtract(d,a))
        uv=uv or ((0,0),)*4
        if np.dot(n,want)<0:a,b,c,d=b,a,d,c;uv=(uv[1],uv[0],uv[3],uv[2])
        s.quad(a,b,c,d,co,ly,uv,glow)
    def cyl(s,x,y,z,r0,r1,h,k,co,ly='plain',cap=True,glow=0):
        for i in range(k):
            a,b=2*math.pi*i/k,2*math.pi*(i+1)/k;P=lambda r,t,yy:(x+math.sin(t)*r,yy,z+math.cos(t)*r)
            na,nb=(math.sin(a),0,math.cos(a)),(math.sin(b),0,math.cos(b));u0,u1=a*r0,b*r0
            s.tri(P(r0,a,y),P(r0,b,y),P(r1,b,y+h),co,ly,((u0,-y),(u1,-y),(u1,-y-h)),(na,nb,nb),glow)
            if r1>0:
                s.tri(P(r0,a,y),P(r1,b,y+h),P(r1,a,y+h),co,ly,((u0,-y),(u1,-y-h),(u0,-y-h)),(na,nb,na),glow)
                if cap:s.tri(P(r1,a,y+h),P(r1,b,y+h),(x,y+h,z),co,'plain',glow=glow)
    def bar(s,a,b,t,co,ly='plain'):
        a,b=np.array(a,float),np.array(b,float);d=b-a;L=np.linalg.norm(d)
        if L<1e-6:return
        d/=L;up=np.array((0,1,0.)) if abs(d[1])<.9 else np.array((1.,0,0));u=np.cross(d,up);u/=np.linalg.norm(u);w=np.cross(d,u);k=[(u+w)*t/2,(u-w)*t/2,(-u-w)*t/2,(-u+w)*t/2]
        for i in range(4):s.quad(tuple(a+k[i]),tuple(a+k[(i+1)%4]),tuple(b+k[(i+1)%4]),tuple(b+k[i]),co,ly,((0,0),(t,0),(t,L),(0,L)))
    def ball(s,x,y,z,rx,ry,rz,k,j,co,ly='plain',rough=0,seed=0):
        import random;r=random.Random(seed);g=[[1+r.uniform(-rough,rough) for _ in range(k)] for _ in range(j+1)]
        def P(l,i):
            a=2*math.pi*(i%k)/k;b=math.pi*l/j;q=g[l][i%k] if 0<l<j else 1;return (math.sin(a)*math.sin(b)*q,math.cos(b)*q,math.cos(a)*math.sin(b)*q)
        V=lambda q:(x+q[0]*rx,y+q[1]*ry,z+q[2]*rz);NN=lambda q:tuple(np.array(q)/np.linalg.norm(q))
        for l in range(j):
            for i in range(k):
                a,b,c,d=P(l,i),P(l+1,i),P(l+1,i+1),P(l,i+1)
                if l<j-1:s.tri(V(a),V(b),V(c),co,ly,(a[:2],b[:2],c[:2]),(NN(a),NN(b),NN(c)))
                if l>0:s.tri(V(a),V(c),V(d),co,ly,(a[:2],c[:2],d[:2]),(NN(a),NN(c),NN(d)))
    def arrays(s):
        """يلحم النقاط المتشابهة"""
        a=np.concatenate([np.round(np.array(s.p,'f4').reshape(-1,3)*128)/128,np.round(np.array(s.n,'f4').reshape(-1,3)*64)/64,np.round(np.array(s.c,'f4').reshape(-1,4)*255)/255,np.round(np.array(s.u,'f4').reshape(-1,2)*64)/64,np.array(s.l,'f4')[:,None],np.zeros((len(s.l),1),'f4')],1).astype('<f4')+0.
        v,i=np.unique(a.view(np.dtype((np.void,a.shape[1]*4))).ravel(),return_inverse=True)
        v=np.frombuffer(v.tobytes(),'<f4').reshape(-1,14);return v,i.ravel().astype('<i4')
def pack(v,i):
    """نفس ترتيب gd: موقع، ناظم، لون، uv، uv2، فهرس"""
    return b''.join(v[:,a:b].tobytes() for a,b in((0,3),(3,6),(6,10),(10,12),(12,14)))+i.tobytes()
