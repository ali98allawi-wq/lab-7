import json,hmac,hashlib,zipfile,io,os,sys
from cryptography.hazmat.primitives.ciphers import Cipher,algorithms,modes
K=json.load(open('/tmp/pub/lk.json'))
def dec(p):
    b=open(p,'rb').read(); body=b[32:]
    assert hmac.compare_digest(hmac.new(bytes.fromhex(K['mac']),body,hashlib.sha256).digest(),b[:32]),'bad signature'
    d=Cipher(algorithms.AES(bytes.fromhex(K['aes'])),modes.CBC(body[:16])).decryptor(); r=d.update(body[16:])+d.finalize(); return r[:-r[-1]]
def enc(raw,p):
    pad=16-len(raw)%16; raw+=bytes([pad])*pad; iv=os.urandom(16)
    e=Cipher(algorithms.AES(bytes.fromhex(K['aes'])),modes.CBC(iv)).encryptor(); body=iv+e.update(raw)+e.finalize()
    open(p,'wb').write(hmac.new(bytes.fromhex(K['mac']),body,hashlib.sha256).digest()+body); return len(body)+32
