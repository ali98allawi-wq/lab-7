import sys; sys.path.insert(0,'/home/claude/work'); from ch import *; import os,time
from scipy.spatial.transform import Rotation as Ro
AN6=pickle.load(open('/tmp/ch/anim6.pkl','rb')); A=AN6['A']; AT0=np.array(AN6['at'][0])
RES=(int(os.environ.get('W','540')),int(os.environ.get('H','720'))); STEP=int(os.environ.get('STEP','1')); SPP=int(os.environ.get('SPP','8'))
def chain(parts):
    pos=np.zeros(3); yaw=0.; Q=[];D=[]
    for k,rep in parts:
        a=A[k]; R=Ro.from_euler('y',yaw); n=len(a['Q']); sp=30
        for r in range(rep):
            for i in range(n-1):
                q=a['Q'][i].copy(); q[0]=(R*Ro.from_quat(q[0])).as_quat(); Q.append(q); D.append(R.apply(a['D'][i]+AT0)-AT0+pos)
            if a['loop']: pos=pos+R.apply([0,a.get('vy',0)*a['l'],a.get('v',0)*a['l']])
            else:
                if 'yaw' in a: yaw+=a['yaw']; R=Ro.from_euler('y',yaw)
                else: pos=pos+R.apply([a['D'][-1][0]*0,0,a['D'][-1][2]-0])
    return np.array(Q),np.array(D)
def soft(Q,D,cuts,m=5):
    for c in cuts:
        for i in range(m):
            w=(i+1)/(m+1)
            if c+i>=len(Q) or c<1: continue
            q0=Q[c-1]; s=np.sign((Q[c+i]*q0).sum(-1,keepdims=True)); s[s==0]=1; q=q0*(1-w)+Q[c+i]*s*w; Q[c+i,1:]=(q/np.linalg.norm(q,axis=-1,keepdims=True))[1:]
    return Q
def world(ar,x,fr):
    M=Matrix(((x[0],x[3],x[6],x[9]),(x[1],x[4],x[7],x[10]),(x[2],x[5],x[8],x[11]),(0,0,0,1))); ar.matrix_world=C@M@C.inverted()
    ar.rotation_mode='QUATERNION'; [ar.keyframe_insert(z,frame=fr) for z in('location','rotation_quaternion','scale')]
def finger_free(ar):
    pass
def seq(name,who,cars=False):
    J=json.load(open(f'/tmp/ch/seq_{name}.json')); n=J['n']; out=[]
    for m,w in zip(J['men'],who):
        ar,O,B=person(w); out.append((ar,O,B))
        for f in range(0,n,STEP):
            s=m[f]; q=np.array(s['q']).reshape(-1,4); pose(ar,B,q,s['p'],f+1); world(ar,s['x'],f+1)
    for id,p in J['props'].items():
        for k,s in enumerate(p['s']):
            v=np.array(s['v']).reshape(-1,3); ix=np.array(s['i']).reshape(-1,3)[:,::-1]; me=bpy.data.meshes.new(id); me.from_pydata([(a[0],-a[2],a[1]) for a in v],[],ix.tolist()); o=bpy.data.objects.new(id,me); bpy.context.scene.collection.objects.link(o)
            if np.ptp(v[:,1])<1e-3 and np.ptp(v[:,0])>.5 and np.ptp(v[:,2])>1: bpy.data.objects.remove(o); break
            m=mat(id,tuple(s['al'][:3]),rough=.45)
            if id.startswith('car') and k>0 and len(v)<400: m.node_tree.nodes['Principled BSDF'].inputs['Alpha'].default_value=.10
            if s['c']:
                c=np.array(s['c']).reshape(-1,4); ca=me.color_attributes.new('c','FLOAT_COLOR','POINT'); ca.data.foreach_set('color',np.column_stack([c[:,:3],np.ones(len(c))]).astype(np.float32).reshape(-1)); t=m.node_tree; vc=t.nodes.new('ShaderNodeVertexColor'); vc.layer_name='c'; t.links.new(vc.outputs[0],t.nodes['Principled BSDF'].inputs['Base Color'])
            me.materials.append(m)
            for f in range(0,n,STEP):
                x=p['t'][f]
                if x: world(o,x,f+1)
                o.hide_render=not x; o.keyframe_insert('hide_render',frame=f+1)
    return out,n
def render(tag,n,camf,lens=45):
    sc=bpy.context.scene; sc.render.resolution_x,sc.render.resolution_y=RES; sc.cycles.samples=SPP; c=cam(lens); os.makedirs(f'/tmp/fr/{tag}',exist_ok=True); t=time.time(); sc.render.image_settings.file_format='JPEG'; sc.render.image_settings.quality=93
    for f in range(0,n,STEP):
        sc.frame_set(f+1); p,g=camf(f); look(c,p,g); sc.render.filepath=f'/tmp/fr/{tag}/{f:04d}.jpg'; bpy.ops.render.render(write_still=True)
    print('FILM',tag,n,round(time.time()-t),'s',flush=True)
def smooth(x,s=9): 
    from scipy.ndimage import gaussian_filter1d as g; return g(x,s,axis=0,mode='nearest')
def move(tag,parts,who='ali',off=(3.4,1.35,1.2),stairs=0,h=.92,lens=45):
    reset(); g=ground(); ar,O,B=person(who); Q,D=chain(parts); cuts=[];k=0
    for p,r in parts: k+=(len(A[p]['Q'])-1)*r; cuts.append(k)
    Q=soft(Q,D,cuts[:-1]); n=len(Q)
    for f in range(0,n,STEP): pose(ar,B,Q[f],D[f],f+1)
    if stairs:
        for i in range(-4,18):
            bpy.ops.mesh.primitive_cube_add(size=1); s=bpy.context.object; H=8 ; s.scale=(1.6,.29,H); s.location=(0,-(i*.29+.03),stairs*.17*i-H/2); s.data.materials.append(mat('st',(.55,.50,.44)))
        g.location.z=-3.2
    P=smooth(D)+AT0
    def cf(f): x,y,z=P[f]; return (x+off[0],-z-off[1],y-.96+h+.35),(x,-z,y-.96+h)
    render(tag,n,cf,lens)
def scene(tag,name,who,off,at_=(0,0,.95),lens=45,floor=True,orbit=0.,follow=True):
    reset(); 
    if floor: ground()
    out,n=seq(name,who); X=np.array([ (Matrix(((1,0,0,0),(0,1,0,0),(0,0,1,0),(0,0,0,1))) and [s['x'][9],s['x'][10],s['x'][11]]) for s in json.load(open(f'/tmp/ch/seq_{name}.json'))['men'][0]]); X=smooth(X) if follow else X*0
    def cf(f):
        a=orbit*(f/n-.5); o=Ro.from_euler('z',a).apply(off); b=(X[f][0]+at_[0],-X[f][2]+at_[1],at_[2]); return (b[0]+o[0],b[1]+o[1],b[2]+o[2]),b
    render(tag,n,cf,lens)
ALL={
 '01':lambda t:move(t,[('idle_s',1),('start',1),('walk',4),('stop',1),('idle_s',1)]),
 '02':lambda t:move(t,[('jog',5)]),
 '03':lambda t:move(t,[('run',5)]),
 '04':lambda t:move(t,[('sprint',7)]),
 '05':lambda t:move(t,[('turn_l',1),('idle_s',1),('turn_r',1),('idle_s',1),('turn_b',1),('idle_s',1)],off=(2.4,2.9,1.2)),
 '06':lambda t:move(t,[('st_up',4)],stairs=1,off=(3.3,-1.2,1.2)),
 '07':lambda t:move(t,[('st_dn',4)],stairs=-1,off=(3.3,1.6,1.2)),
 '08':lambda t:scene(t,'g17',['ali'],(1.9,-2.5,.35)),
 '09':lambda t:scene(t,'ak74',['ali'],(1.9,-2.5,.35)),
 '10':lambda t:scene(t,'hug',['ali','suit'],(3.0,0,.35),(0,-.35,1.05),orbit=1.6,follow=False),
 '11':lambda t:scene(t,'shake',['ali','suit'],(3.0,0,.35),(0,-.55,1.05),orbit=.8,follow=False),
 '12':lambda t:scene(t,'dn_hip',['ali'],(1.2,-3.2,.3)),
 '13':lambda t:scene(t,'car_sedan',['ali'],(1.75,-1.35,.62),(.33,-.02,.88),orbit=.7,follow=False,lens=38),
 '14':lambda t:scene(t,'car_race',['ali'],(2.6,-2.6,.6),(0,0,.75),orbit=1.2,follow=False)}

def cloth(tag,parts,off=(3.4,1.35,1.2)):
    reset(); g=ground(); ar,O,B=person('dish',1); Q,D=chain(parts); k=0;cuts=[]
    for p,r in parts: k+=(len(A[p]['Q'])-1)*r; cuts.append(k)
    Q=soft(Q,D,cuts[:-1]); PRE=30; n=len(Q)
    for f in range(n): pose(ar,B,Q[f],D[f],f+1+PRE)
    q0=np.zeros_like(Q[0]); q0[:,3]=1
    for f,w in ((1,0.),(12,.5),(22,1.)):
        m=q0*(1-w)+Q[0]*np.sign((Q[0]*q0).sum(-1,keepdims=True)+1e-9)*w; m/=np.linalg.norm(m,axis=-1,keepdims=True); pose(ar,B,m,D[0]*w,f)
    b=open('/tmp/ch/dish_body.bin','rb').read(); nv,ni=struct.unpack('<II',b[:8]); p=8; v=np.frombuffer(b,'<f4',nv*3,p).reshape(-1,3); p+=nv*12; bi=np.frombuffer(b,'<i4',nv*4,p).reshape(-1,4); p+=nv*16; bw=np.frombuffer(b,'<f4',nv*4,p).reshape(-1,4); p+=nv*16; ix=np.frombuffer(b,'<i4',ni,p).reshape(-1,3)[:,::-1]
    # للتصادم بس الرجلين والحوض
    ok=(v[ix][:,:,1].max(1)<1.05)&(v[ix][:,:,1].min(1)>.06); me=bpy.data.meshes.new('body'); me.from_pydata([(a[0],-a[2],a[1]) for a in v],[],ix[ok].tolist()); o=bpy.data.objects.new('body',me); bpy.context.scene.collection.objects.link(o); vg={}
    for a in np.unique(ix[ok]):
        for j in range(4):
            if bw[a,j]>0:
                b_=int(bi[a,j]); 
                if b_ not in vg: vg[b_]=o.vertex_groups.new(name=B[b_][0])
                vg[b_].add([int(a)],float(bw[a,j]),'REPLACE')
    m=o.modifiers.new('a','ARMATURE'); m.object=ar; c=o.modifiers.new('c','COLLISION'); o.collision.thickness_outer=.012; o.collision.cloth_friction=4; o.hide_render=True
    for z in O:
        if 'shoes' in z.name: z.modifiers.new('c','COLLISION'); z.collision.thickness_outer=.008
    d=[z for z in O if z.name.endswith('_dish')][0]; s_=d.modifiers['s']; pn=d.vertex_groups.new(name='pin')
    for i,q in enumerate(d.data.vertices):
        y=q.co.z; w=1. if abs(q.co.x)>.24 and y>1.1 else float(np.clip((y-.86)/.16,0,1)); 
        if w>0: pn.add([i],w,'REPLACE')
    sb=d.modifiers.new('sub','SUBSURF'); sb.levels=1; sb.render_levels=1; cl=d.modifiers.new('cl','CLOTH'); d.modifiers.move(d.modifiers.find('s'),len(d.modifiers)-1); s_.render_levels=0
    S=cl.settings; S.quality=8; S.mass=.35; S.tension_stiffness=25; S.compression_stiffness=20; S.shear_stiffness=8; S.bending_stiffness=.6; S.tension_damping=8; S.air_damping=1.2; S.vertex_group_mass='pin'; S.pin_stiffness=1.; cl.collision_settings.collision_quality=4; cl.collision_settings.distance_min=.006; cl.collision_settings.use_self_collision=False
    pc=cl.point_cache; pc.frame_start=1; pc.frame_end=n+PRE; sc=bpy.context.scene; sc.frame_start=1; sc.frame_end=n+PRE; sc.render.fps=30; t0=time.time()
    P=smooth(D)+AT0; sc.render.resolution_x,sc.render.resolution_y=RES; sc.cycles.samples=SPP; c=cam(45); os.makedirs(f'/tmp/fr/{tag}',exist_ok=True); sc.render.image_settings.file_format='JPEG'; sc.render.image_settings.quality=93
    sc.render.use_persistent_data=False
    for f in range(1,n+PRE+1):
        sc.frame_set(f)
        if f>PRE and (f-PRE-1)%STEP==0:
            x,y,z=P[f-PRE-1]; look(c,(x+off[0],-z-off[1],y+.3),(x,-z,y-.05)); sc.render.filepath=f'/tmp/fr/{tag}/{f-PRE-1:04d}.jpg'; bpy.ops.render.render(write_still=True)
    print('FILM',tag,n,round(time.time()-t0),'s',flush=True)
ALL['15']=lambda t:move(t,[('salam',1),('idle_s',1)],off=(1.0,2.3,1.2),h=1.05)
ALL['16']=lambda t:cloth(t,[('idle_s',1),('start',1),('walk',4),('stop',1),('idle_s',2)])
a=A['idle']; A['idle_s']=dict(Q=a['Q'][:22],D=a['D'][:22],l=21/30,loop=False,yaw=0.)
if __name__=='__main__':
    for t in sys.argv[1].split(','): ALL[t](t)
