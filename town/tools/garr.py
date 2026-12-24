import cv2,numpy as np,glob
from bake import imp
R='/home/claude/repo/mazad/street/tex/';PH='/home/claude/in2/flat/'
def ph(n):
    d=[f for f in glob.glob(PH+f'x_{n}_1k.gltf/textures/*')];a=[f for f in d if '_diff' in f][0];b=[f for f in d if '_nor' in f][0];return cv2.imread(a),cv2.imread(b)
st=lambda n,g=1.:(np.clip(cv2.imread(R+n+'.jpg').astype(np.float32)*g,0,255).astype(np.uint8),cv2.imread(R+n+'_n.jpg'))
fl=lambda c:(np.full((512,512,3),c,np.uint8),np.full((512,512,3),(255,128,128),np.uint8))
wl=st('wall');w=wl[0].astype(np.float32);wl=(np.clip(w/w.mean((0,1))*[205,212,216],0,255).astype(np.uint8),wl[1])
L=[st('road'),st('walk'),st('curb'),st('curb',.95),st('paver'),st('lawn'),ph('slab_tiles'),ph('coast_sand_02'),wl,fl((165,165,168)),fl((62,58,54)),st('lawn',1.02),ph('rocks_ground_06'),ph('aerial_rocks_02')]
S=1024;c=4;r=-(-len(L)//c)
for k,nm in((0,'ga'),(1,'gn')):
    o=np.zeros((r*S,c*S,3),np.uint8)
    for i,l in enumerate(L):o[i//c*S:i//c*S+S,i%c*S:i%c*S+S]=cv2.resize(l[k],(S,S),interpolation=cv2.INTER_AREA)
    cv2.imwrite(f'out/{nm}.jpg',o,[1,90]);imp(f'out/{nm}.jpg',0,c,r)
print(len(L),[l[0].shape for l in L])
