"""يصنع ملف تحديث مشفر وموقع: patch.py <مشروع> <base.json أو -> <مفاتيح.json> <رقم> <شرح> <مجلد>
patch.py manifest <مشروع> <base.json>  يحفظ بصمات نسخة التطبيق"""
import sys,os,json,hashlib,hmac,zipfile,io
SKIP=('boot5.gd','boot.tscn','project.godot','test.gd','look.gd','export_presets.cfg','data/link.bin','data/room1.bin')
OK=('.gd','.json','.bin','.m3d','.txt','.tscn')
def walk(d):
    o={}
    for r,_,F in os.walk(d):
        for f in F:
            p=os.path.relpath(os.path.join(r,f),d)
            if p.startswith(('.godot','shots','out','android','droid','plan','tools','.git')) or p in SKIP or p.endswith(('.import','.uid','.log','.cfg','.zip','.sh','.gdignore')):continue
            o[p]=hashlib.sha256(open(os.path.join(d,p),'rb').read()).hexdigest()
    return o
if sys.argv[1]=='manifest':
    json.dump(walk(sys.argv[2]),open(sys.argv[3],'w'));print('manifest ok');sys.exit()
d,base,keys,n,note,out=sys.argv[1:7];n=int(n);K=json.load(open(keys));N=walk(d);B=json.load(open(base)) if base!='-' else {k:v for k,v in N.items() if k!='ui.gd'}
ch=[p for p in N if B.get(p)!=N[p] and p!='live.json'];no=[p for p in ch if not p.endswith(OK)]
if no:print('NEEDS APK:',no);sys.exit(1)
b=io.BytesIO()
with zipfile.ZipFile(b,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as z:
    for p in ch:z.write(os.path.join(d,p),p)
    z.writestr('live.json',json.dumps(dict(n=n,v=int(os.environ.get("SHOW",n)),note=note),ensure_ascii=False))
from cryptography.hazmat.primitives.ciphers import Cipher,algorithms,modes
raw=b.getvalue();pad=16-len(raw)%16;raw+=bytes([pad])*pad;iv=os.urandom(16);e=Cipher(algorithms.AES(bytes.fromhex(K['aes'])),modes.CBC(iv)).encryptor();body=iv+e.update(raw)+e.finalize()
os.makedirs(out,exist_ok=True);f=f'c{n}.bin';open(os.path.join(out,f),'wb').write(hmac.new(bytes.fromhex(K['mac']),body,hashlib.sha256).digest()+body);json.dump(dict(n=n,v=int(os.environ.get("SHOW",n)),f=f,z=len(body)+32,t=note),open(os.path.join(out,'news.json'),'w'));print('patch',n,len(body)//1024,'KB',ch)
