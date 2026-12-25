"""يحط الغرفة الخاصة بالتطبيق ويوقعه من جديد (v2 + v3 غير مطلوب). sign.py in.apk out.apk"""
import sys,struct,zlib,hashlib,io
from cryptography.hazmat.primitives.serialization import pkcs12,Encoding,PublicFormat
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import padding
inp,out=sys.argv[1:3];b=open(inp,'rb').read();SWAP={b'assets/data/room1.bin':open(sys.argv[3],'rb').read(),b'assets/data/link.bin':open(sys.argv[5],'rb').read().ljust(512)}
def cd(b):
    e=b.rfind(b'PK\5\6');n,sz,off=struct.unpack('<HII',b[e+10:e+20]);return e,n,sz,off
e,n,sz,off=cd(b);p=off;w=io.BytesIO();C=[];rep=0
for _ in range(n):
    h=list(struct.unpack('<4s6H3I5H2I',b[p:p+46]));nl,xl,cl=h[10],h[11],h[12];name=b[p+46:p+46+nl];lo=h[16];l=struct.unpack('<4s5H3I2H',b[lo:lo+30]);ds=lo+30+l[9]+l[10];data=b[ds:ds+h[8]];p+=46+nl+xl+cl
    if name.startswith(b'META-INF/') and name.split(b'.')[-1] in(b'RSA',b'SF',b'MF'):continue
    if name in SWAP:
        c=zlib.compressobj(9,zlib.DEFLATED,-15);raw=SWAP[name];assert len(raw)==h[9],(len(raw),h[9]);data=c.compress(raw)+c.flush();h[4]=8;h[7]=zlib.crc32(raw);h[8]=len(data);rep+=1
    fl=h[3]&~8;pos=w.tell();pad=0
    if h[4]==0:
        a=16384 if name.endswith(b'.so') else 4;pad=(-(pos+30+nl))%a
        if 0<pad<4:pad+=a
    x=b'' if not pad else struct.pack('<HH',0xd935,pad-4)+b'\0'*(pad-4)
    w.write(struct.pack('<4s5H3I2H',b'PK\3\4',h[2],fl,h[4],h[5],h[6],h[7],h[8],h[9],nl,len(x))+name+x+data);h[3]=fl;h[11]=0;h[12]=0;h[16]=pos;C.append(struct.pack('<4s6H3I5H2I',*h)+name)
assert rep==len(SWAP),rep
body=w.getvalue();cdir=b''.join(C)
def eocd(o):return struct.pack('<4s4H2IH',b'PK\5\6',0,0,len(C),len(C),len(cdir),o,0)
def digest(parts):
    ds=[]
    for q in parts:
        for i in range(0,len(q),1<<20):
            k=q[i:i+(1<<20)];ds.append(hashlib.sha256(b'\xa5'+struct.pack('<I',len(k))+k).digest())
    return hashlib.sha256(b'\x5a'+struct.pack('<I',len(ds))+b''.join(ds)).digest()
D=digest([body,cdir,eocd(len(body))]);key,cert,_=pkcs12.load_key_and_certificates(open(sys.argv[4],'rb').read(),b'android')
L=lambda x:struct.pack('<I',len(x))+x;ALG=0x0103
sd=L(L(struct.pack('<I',ALG)+L(D)))+L(L(cert.public_bytes(Encoding.DER)))+L(b'')
sg=key.sign(sd,padding.PKCS1v15(),hashes.SHA256())
signer=L(sd)+L(L(struct.pack('<I',ALG)+L(sg)))+L(key.public_key().public_bytes(Encoding.DER,PublicFormat.SubjectPublicKeyInfo))
v2=L(L(signer))
pair=struct.pack('<QI',len(v2)+4,0x7109871a)+v2;size=len(pair)+24;blk=struct.pack('<Q',size)+pair+struct.pack('<Q',size)+b'APK Sig Block 42'
open(out,'wb').write(body+blk+cdir+eocd(len(body)+len(blk)));print('signed',len(C),'files',(len(body)+len(blk)+len(cdir))//1048576,'MB','sha1',cert.fingerprint(hashes.SHA1()).hex(':'))
