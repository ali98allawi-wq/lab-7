"""شخصيتنا ببلندر: جسم ناعم + هيكل + حركة + تصوير"""
import bpy,json,struct,pickle,math,numpy as np,sys
from mathutils import Matrix,Quaternion,Vector
C=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))  # اللعبة Y لفوگ -> بلندر Z لفوگ
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=10; sc.cycles.use_denoising=True; sc.cycles.denoiser='OPENIMAGEDENOISE'; sc.cycles.max_bounces=3; sc.cycles.diffuse_bounces=2; sc.cycles.glossy_bounces=1; sc.cycles.transparent_max_bounces=8; sc.render.use_persistent_data=True; sc.view_settings.view_transform='AgX'; sc.render.threads_mode='AUTO'
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; b=w.node_tree.nodes['Background']; b.inputs[0].default_value=(.52,.66,.9,1); b.inputs[1].default_value=.75
    l=bpy.data.lights.new('s','SUN'); l.energy=3.6; l.angle=.03; o=bpy.data.objects.new('s',l); sc.collection.objects.link(o); o.rotation_euler=(.75,.25,.6)
    return sc
def mat(n,col=(.5,.5,.5),img=None,rough=.8,cut=False,dye=None,lum=1.,sss=0.):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=rough; b.inputs['Base Color'].default_value=(*col,1)
    if sss: b.inputs['Subsurface Weight'].default_value=sss; b.inputs['Subsurface Radius'].default_value=(.012,.004,.002); b.inputs['Subsurface Scale'].default_value=1.
    if img:
        i=t.nodes.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(img,check_existing=True); out=i.outputs[0]
        if dye:
            c=[int(dye[k:k+2],16)/255 for k in (0,2,4)]; c=[(x/12.92 if x<.04 else ((x+.055)/1.055)**2.4) for x in c]; g=t.nodes.new('ShaderNodeRGBToBW'); t.links.new(out,g.inputs[0]); mu=t.nodes.new('ShaderNodeVectorMath'); mu.operation='SCALE'; mu.inputs[0].default_value=[x/max(lum,.02) for x in c]; t.links.new(g.outputs[0],mu.inputs['Scale']); out=mu.outputs[0]
        t.links.new(out,b.inputs['Base Color'])
        if cut: t.links.new(i.outputs[1],b.inputs['Alpha'])
    return m
def load(n):
    f=open(f'/tmp/ch/{n}.bin','rb').read(); h=struct.unpack('<I',f[:4])[0]; J=json.loads(f[4:4+h]); p=4+h; S=[]
    for q in J['s']:
        nv,ni,k=q[3],q[4],q[8]; g=lambda t,c:None
        v=np.frombuffer(f,'<f4',nv*3,p).reshape(-1,3); p+=nv*12; u=np.frombuffer(f,'<f4',nv*2,p).reshape(-1,2); p+=nv*8; bi=np.frombuffer(f,'<i4',nv*k,p).reshape(-1,k); p+=nv*k*4; bw=np.frombuffer(f,'<f4',nv*k,p).reshape(-1,k); p+=nv*k*4; ix=np.frombuffer(f,'<i4',ni,p).reshape(-1,3); p+=ni*4
        S.append((q,v,u,bi,bw,ix))
    return J['b'],S
def person(name,smooth=1):
    B,S=load(name); sc=bpy.context.scene; ad=bpy.data.armatures.new(name); ar=bpy.data.objects.new(name,ad); sc.collection.objects.link(ar); bpy.context.view_layer.objects.active=ar; bpy.ops.object.mode_set(mode='EDIT'); eb=[]
    P=[Vector((x[2],-x[4],x[3])) for x in B]; ch={}
    for i,x in enumerate(B): ch.setdefault(x[1],[]).append(i)
    for i,x in enumerate(B):
        e=ad.edit_bones.new(x[0]); e.head=P[i]; e.tail=P[i]+Vector((0,0,.05)); e.roll=0
        if x[1]>=0: e.parent=eb[x[1]]
        eb.append(e)
    bpy.ops.object.mode_set(mode='OBJECT'); O=[]
    for q,v,u,bi,bw,ix in S:
        ix=ix[:,::-1]; key=np.round(v,5); U,inv=np.unique(key,axis=0,return_inverse=True); inv=inv.reshape(-1); first=np.zeros(len(U),int); first[inv]=np.arange(len(v)); T=inv[ix]; ok=(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])
        if q[6]: U=v; T=ix; first=np.arange(len(v)); ok=np.ones(len(ix),bool)   # الشعر طبقات: بدون لحام
        T=T[ok]; ixo=ix[ok]; me=bpy.data.meshes.new(q[0]); me.from_pydata([(a[0],-a[2],a[1]) for a in U],[],T.tolist())
        ul=me.uv_layers.new(name='u'); L=np.zeros(len(me.loops)*2,np.float32); 
        if len(me.polygons)==len(T): L=np.stack([u[ixo.reshape(-1),0],1-u[ixo.reshape(-1),1]],1).reshape(-1); ul.data.foreach_set('uv',L.astype(np.float32))
        o=bpy.data.objects.new(name+'_'+q[0],me); sc.collection.objects.link(o)
        vg={}
        for a in range(len(U)):
            z=first[a]
            for k in range(bi.shape[1]):
                if bw[z,k]>0:
                    b_=int(bi[z,k]); 
                    if b_ not in vg: vg[b_]=o.vertex_groups.new(name=B[b_][0])
                    vg[b_].add([a],float(bw[z,k]),'REPLACE')
        slot=q[5]; r={'skin':.55,'shoes':.45,'hair':.6,'eyes':.12}.get(slot,.88)
        me.materials.append(mat(q[0],img=f'/tmp/ch/{q[2]}.png' if q[2] else None,rough=r,cut=bool(q[6]),dye=q[1] or None,lum=q[7],sss=.12 if slot=='skin' else 0))
        me.shade_smooth(); m=o.modifiers.new('a','ARMATURE'); m.object=ar; m.use_deform_preserve_volume=False
        if smooth and slot in('skin','top','bot','shoes','suit','dress'): 
            s=o.modifiers.new('s','SUBSURF'); s.levels=0; s.render_levels=smooth; s.boundary_smooth='PRESERVE_CORNERS'
        o.parent=ar; O.append(o)
    ar['n']=len(B)
    if len(B)>40:
        for s_ in (0,1): fingers(ar,B,RELAX,s_,1,json.loads('"%s"'%dict(ali='m0',dish='m1',suit='m2',sara='f0')[name]))
    return ar,O,B
def pose(ar,B,q,d,fr,only=43):
    """q: دورانات محلية (x,y,z,w) بفضاء اللعبة، d: إزاحة الحوض"""
    for i in range(min(len(q),len(B))):
        pb=ar.pose.bones[B[i][0]]; pb.rotation_mode='QUATERNION'; x,y,z,w=q[i]; Q=Quaternion((w,x,-z,y))
        # عظامنا كلها بنفس الاتجاه (محورها لفوگ) فالدوران يتحول ويه أساس العظمة
        R=pb.bone.matrix_local.to_quaternion(); pb.rotation_quaternion=R.inverted()@Q@R; pb.keyframe_insert('rotation_quaternion',frame=fr)
        if i==0: pb.location=R.inverted()@Vector((d[0],-d[2],d[1])); pb.keyframe_insert('location',frame=fr)
def ground(sz=60,y=0.):
    bpy.ops.mesh.primitive_plane_add(size=sz,location=(0,0,y)); o=bpy.context.object; m=mat('g',rough=.9); t=m.node_tree; c=t.nodes.new('ShaderNodeTexChecker'); c.inputs[1].default_value=(.36,.36,.38,1); c.inputs[2].default_value=(.46,.46,.48,1); c.inputs[3].default_value=2.; g=t.nodes.new('ShaderNodeTexCoord'); t.links.new(g.outputs['Object'],c.inputs[0]); t.links.new(c.outputs[0],t.nodes['Principled BSDF'].inputs['Base Color']); o.data.materials.append(m); return o
def cam(lens=45):
    c=bpy.data.cameras.new('c'); o=bpy.data.objects.new('c',c); bpy.context.scene.collection.objects.link(o); bpy.context.scene.camera=o; c.lens=lens; return o
def look(c,p,t,fr=None):
    c.location=p; c.rotation_euler=(Vector(t)-Vector(p)).to_track_quat('-Z','Y').to_euler()
    if fr is not None: c.keyframe_insert('location',frame=fr); c.keyframe_insert('rotation_euler',frame=fr)
def _hd():
    f=open('/home/claude/apk/town/data/hand.bin','rb').read(); a=struct.unpack('<IIII',f[:16]); return json.loads(f[16:16+a[0]])
HD=_hd()
RELAX=[.30,.38,.20,.05,.36,.42,.24,.0,.42,.46,.26,-.04,.48,.50,.28,-.10,.25,-.12,.18,.12,.22]
FIST=[1.35,1.55,.9,.0,1.4,1.6,.9,0,1.4,1.6,.9,0,1.4,1.6,.9,0,.75,-.35,.35,.5,.6]
def fingers(ar,B,q,side,fr,body='m0'):
    J=np.array(HD['j'][body][side]); A=np.array(HD['a'][body][side]); sg=1 if side==0 else -1
    def put(i,rv):
        l=np.linalg.norm(rv); Q=Quaternion((1,0,0,0)) if l<1e-6 else Quaternion(Vector((rv[0],-rv[2],rv[1]))/l,l); pb=ar.pose.bones[B[28+15*side+i][0]]; pb.rotation_mode='QUATERNION'; R=pb.bone.matrix_local.to_quaternion(); pb.rotation_quaternion=R.inverted()@Q@R; pb.keyframe_insert('rotation_quaternion',frame=fr)
    for f in range(4):
        put(f*3,-A[f]*q[f*4]); put(f*3+1,-A[f]*q[f*4+1]); put(f*3+2,-A[f]*q[f*4+2])
    t=np.array(q[16:19])*([1,-1,-1] if side else [1,1,1]); put(12,t); put(13,A[4]*q[19]); put(14,A[4]*q[20])
