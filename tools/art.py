#!/usr/bin/env python3
"""يكتب art_list.gd: اسم كل مجسم وبصمته وحجمه."""
import hashlib,os,glob
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'))
L=[]
for f in sorted(glob.glob('art/*.m3d')):
    b=open(f,'rb').read(); L.append('\t"%s": ["%s", %d],'%(os.path.basename(f)[:-4],hashlib.sha256(b).hexdigest(),len(b)))
open('art_list.gd','w').write('extends RefCounted\n# يتولد من tools/art.py: المجسمات وبصماتها\nconst FILES := {\n'+'\n'.join(L)+'\n}\n')
