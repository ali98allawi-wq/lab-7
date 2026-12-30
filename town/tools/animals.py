"""الحيوانات: تخفيف، تلوين مناطق الحركة، وحزم بملف town/data/animals.bin"""
import bpy,json,struct,zlib,io,numpy as np,mathutils
from PIL import Image
A='/home/claude/assets/animal/'; head={}; blob=bytearray()
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def W_bird(p):
    x,y,z=np.abs(p[:,0]),p[:,1],p[:,2]; w=ss(.020,.046,x)*ss(.095,.118,y); return w,ss(-.03,-.09,z)*(1-w),0*x
def W_rab(p):
    p=p/2.7; y,z=p[:,1],p[:,2]; return ss(.050,.022,y)*ss(.002,-.014,z),ss(.034,.016,y)*ss(0,.014,z)*(1-ss(.040,.048,z)),ss(.030,.058,z)
def W_cow(p):
    y,z=p[:,1],p[:,2]; r=np.clip((z-.46)/.62,0,1)*ss(.60,.80,y-.0*z); return r,ss(-1.02,-1.12,z),0*z
S={'bird':(A+'Myna_Bird_FBX/Myna Bird.fbx',.17,'x',1.,W_bird,512),'rabbit':(A+'Realistic_Rabbit_FBX/Realistic Rabbit.fbx',.32,'y',2.7,W_rab,512),'cow':(A+'Brown_Cow_FBX/Brown Cow.fbx',.036,'y',1.,W_cow,1024)}
for k,(f,rt,ax,sc,wf,ts) in S.items():
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=f)
    im=[i for i in bpy.data.images if 'normal' not in i.name.lower()][0]; raw=bytes(im.packed_file.data); t=Image.open(io.BytesIO(raw)).convert('RGB').resize((ts,ts),Image.LANCZOS); bio=io.BytesIO(); t.save(bio,'WEBP',quality=88); tex=bio.getvalue()
    ob=[o for o in bpy.data.objects if o.type=='MESH']; bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in ob]; bpy.context.view_layer.objects.active=ob[0]
    if len(ob)>1: bpy.ops.object.join()
    o=bpy.context.view_layer.objects.active; m=o.modifiers.new('w','WELD'); m.merge_threshold=1e-4; m=o.modifiers.new('d','DECIMATE'); m.ratio=rt; m=o.modifiers.new('t','TRIANGULATE'); dg=bpy.context.evaluated_depsgraph_get(); me=o.evaluated_get(dg).to_mesh(); me.transform(o.matrix_world)
    V=np.array([v.co[:] for v in me.vertices]); P=np.stack([V[:,1],V[:,2],V[:,0]],1) if ax=='x' else np.stack([V[:,0],V[:,2],-V[:,1]],1); P*=sc
    uv=np.array([l.uv[:] for l in me.uv_layers.active.data]); F=np.array([[l for l in p.loop_indices] for p in me.polygons]); L=np.array([l.vertex_index for l in me.loops])
    fn=np.cross(P[L[F[:,1]]]-P[L[F[:,0]]],P[L[F[:,2]]]-P[L[F[:,0]]]); N=np.zeros_like(P); [np.add.at(N,L[F[:,j]],fn) for j in range(3)]; N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12)
    # اتجاه الوجوه للخارج
    if (fn*(P[L[F[:,0]]]-P.mean(0))).sum()<0: N=-N
    a,b,c=wf(P); ix={}; O=[]; I=[]
    for t3 in F:
        for l in t3:
            q=(L[l],round(uv[l][0],4),round(uv[l][1],4))
            if q not in ix: ix[q]=len(O); O.append(q)
            I.append(ix[q])
    vi=np.array([q[0] for q in O]); U=np.array([[q[1],1-q[2]] for q in O]); I=np.array(I).reshape(-1,3)[:,::-1]
    C=np.clip(np.round(np.stack([a,b,c,np.ones_like(a)],1)[vi]*255),0,255).astype(np.uint8)
    head[k]={'o':len(blob),'nv':len(vi),'ni':int(I.size),'tex':len(tex),'lo':P.min(0).round(3).tolist(),'hi':P.max(0).round(3).tolist()}
    blob+=P[vi].astype('<f4').tobytes()+N[vi].astype('<f4').tobytes()+U.astype('<f4').tobytes()+C.tobytes()+I.astype('<i4').tobytes()+tex
    print(k,head[k])
j=json.dumps(head).encode(); open('/home/claude/lab-7/town/data/animals.bin','wb').write(struct.pack('<I',len(j))+j+bytes(blob)); print(len(blob)//1024,'KB')
