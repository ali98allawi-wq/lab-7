import json,zlib,struct,numpy as np,io
def load(n):
    f=open('/home/claude/repo/mazad/art/%s.m3d'%n,'rb');assert f.read(4)==b'M3D1'
    hl,zl,rl=struct.unpack('<III',f.read(12));h=json.loads(f.read(hl));z=f.read(zl)
    try:b=zlib.decompress(z)
    except Exception:b=zlib.decompress(z,-15)
    return h,b
