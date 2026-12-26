import subprocess,json,struct,cv2,numpy as np
S='fill="none" stroke="#fff" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"'
I={
'leap':'<circle cx="12" cy="5.2" r="2.4" fill="#fff"/><path d="M12 9.2v4.6M12 9.6 7.4 7.4 5.6 3M12 9.6l4.6-2.2L18.4 3M12 13.8l-3.8 1.4.8 3.8M12 13.8l3.8 1.4-.8 3.8" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/><path d="M6 23.2h12" stroke="#fff" stroke-width="1.8" stroke-linecap="round" opacity=".7"/>',
}
P='/home/claude/lab-7/town/data/pics.bin'; b=open(P,'rb').read(); n=struct.unpack('<I',b[:4])[0]; j=json.loads(b[4:4+n]); bl=bytearray(b[4+n:])
for k,s in I.items():
    open('/tmp/mk/i.html','w').write(f'<body style="margin:0;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" viewBox="-1.5 -1.5 27 27" width="224" height="224">{s}</svg>')
    subprocess.run(['google-chrome','--headless=new','--no-sandbox','--default-background-color=00000000','--window-size=224,224','--screenshot=/tmp/mk/i.png','file:///tmp/mk/i.html'],capture_output=True)
    im=cv2.imread('/tmp/mk/i.png',-1); im=cv2.resize(im,(112,112),interpolation=cv2.INTER_AREA); im[:,:,:3]=255
    cv2.imwrite(f'/tmp/mk/ic_{k}.png',im); w=cv2.imencode('.webp',im,[cv2.IMWRITE_WEBP_QUALITY,101])[1].tobytes(); j['ic_'+k]=[len(bl),len(w)]; bl+=w
t=json.dumps(j).encode(); open(P,'wb').write(struct.pack('<I',len(t))+t+bytes(bl)); print(len(bl)//1024)
a=np.hstack([cv2.imread(f'/tmp/mk/ic_{k}.png',-1)[:,:,3] for k in I]); cv2.imwrite('/tmp/mk/icob.png',a)
