"""الشخصية بجودة كاملة (Microsoft Rocketbox، MIT): صورة الملابس والوجه 1K، طيات القماش، واللمعة. وحركة الوگفة"""
import sys,os; sys.path.insert(0,'/home/claude/conv'); os.chdir('/home/claude/conv')
from rb import *; import pickle, pathlib, cv2, pack
O='/home/claude/repo/mazad/street/'; D='/home/claude/as/rb/av/Male_Adult_10.m024_'
a=avatar('Male_Adult_10',1024); T=np.asarray(a['T']).copy(); print(T.shape)
cv2.imwrite(O+'tex/hq_m5.png',cv2.cvtColor(T,cv2.COLOR_RGBA2BGRA)); W=T.shape[1]; N=np.full((1024,W,3),(255,128,128),np.uint8); S=np.full((1024,W),40,np.uint8)
for i,k in enumerate(('body','head')):
    n=cv2.resize(cv2.imread(D+k+'_normal.tga') if cv2.imread(D+k+'_normal.tga') is not None else np.asarray(Image.open(D+k+'_normal.tga').convert('RGB'))[...,::-1].copy(),(1024,1024),interpolation=3); N[:,i*1024:i*1024+1024]=n
    S[:,i*1024:i*1024+1024]=cv2.resize(np.asarray(Image.open(D+k+'_specular.tga').convert('L')).copy(),(1024,1024),interpolation=3)
print('spec',S[:,:1024].mean(),S[:,1024:2048].mean()); N=np.dstack([S,N[...,1],N[...,2]]) # أحمر=X أخضر=Y أزرق=لمعة
cv2.imwrite(O+'tex/hq_m5_x.png',N)
for f in ('hq_m5.png','hq_m5_x.png'): pathlib.Path(O+'tex/'+f+'.import').write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=%s\ncompress/normal_map=2\nmipmaps/generate=true\nprocess/fix_alpha_border=true\ndetect_3d/compress_to=0\n'%('true'))
# الراس ملفوف بالصورة: نقسم القطعة من نصها حتى حافة ورا الراس ما تاخذ لون الوجه (الخط الي بالشعر)
u=a['uv'][:,:,0].mean(1)*2.5; a['ch']=a['ch']*2+((u>1.5)&(u<2)).astype(a['ch'].dtype)
a['T']=a['T'].resize((640,256)); save(a,'av_m5'); os.replace('out/av_m5.m3d',O+'av_m5.m3d')
_,R0,R1=pickle.load(open('clips.pkl','rb')); pk=pack.Pack(); H={}
for k,n,fps,sp in (('stop_m','m_run_stop',30,1.45),):
    Q,P,ln,v=clip(n,fps,True,R0); leg=R0[3]['thigh_l'][1]-R0[3]['foot_l'][1]; z=P[:,2]; s=np.convolve(np.pad(z,6,mode='reflect',reflect_type='odd'),np.hanning(15)[1:-1]/np.hanning(15).sum(),'valid'); s=s[:len(z)]; vz=np.gradient(s)*leg*(len(z)-1)/ln*sp; P=P.copy(); P[:,2]-=s; P[:,0]-=np.linspace(P[0,0],P[-1,0],len(P)); e=np.linspace(0,1,len(P)); 
    H[k]={'n':len(Q),'len':round(ln/sp,4),'o':len(pk.blob),'loop':False,'v':3.0,'vz':[round(float(max(0,x)),2) for x in vz]}; pk.blob+=np.round(Q,3).astype(np.float32).tobytes()+np.round(P,4).astype(np.float32).tobytes(); print(H[k])
pk.save('anim2.m3d',H); os.replace('out/anim2.m3d',O+'anim2.m3d')
