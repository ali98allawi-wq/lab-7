import subprocess,json,struct,cv2,numpy as np
S='fill="none" stroke="#fff" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"'
I={
'smile':'<circle cx="12" cy="12" r="9.2" fill="none" stroke="#fff" stroke-width="1.9"/><path d="M7 13.2c1 3 2.9 4.3 5 4.3s4-1.3 5-4.3z" fill="#fff"/><path d="M7.4 9.6c.5-.9 1.8-.9 2.3 0M14.3 9.6c.5-.9 1.8-.9 2.3 0" stroke="#fff" stroke-width="1.6" fill="none" stroke-linecap="round"/>',
'dots':'<circle cx="12" cy="12" r="9.2" fill="none" stroke="#fff" stroke-width="1.7"/><circle cx="7.8" cy="12" r="1.35" fill="#fff"/><circle cx="12" cy="12" r="1.35" fill="#fff"/><circle cx="16.2" cy="12" r="1.35" fill="#fff"/>',
'slots':'<path d="M8.5 6V4.8A2.8 2.8 0 0 1 11.3 2h1.4a2.8 2.8 0 0 1 2.8 2.8V6" fill="none" stroke="#fff" stroke-width="1.8"/><path fill-rule="evenodd" d="M7.5 5.6h9A3.5 3.5 0 0 1 20 9.1v10a2.4 2.4 0 0 1-2.4 2.4H6.4A2.4 2.4 0 0 1 4 19.1v-10a3.5 3.5 0 0 1 3.5-3.5zM7.2 13.4v5.4h9.6v-5.4zM8.2 8.6v1.5h7.6V8.6zM8.6 14.8h6.8v2.6H8.6z" fill="#fff"/>',
'haz':f'<path d="M12 3.2 21.6 20H2.4z" {S}/><path d="M12 9.4 16.4 17H7.6z" {S} stroke-width="1.7"/>',
'eng':'<path d="M9 5.2h6M12 5.2v2.6" stroke="#fff" stroke-width="1.9" stroke-linecap="round"/><path d="M6.6 8h8.6l2.2 2.4h1.4V9h2.4v8.4h-2.4V16h-1.6l-2.4 2.8H9l-2.4-2.4H4.8v-2.6H2.6V18H1V9.6h1.6v2.4h2.2V9.8z" fill="#fff"/>',
'unlock':'<path d="M7.6 10V7.2a4.4 4.4 0 0 1 8.5-1.6" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round"/><path fill-rule="evenodd" d="M6.4 10h11.2a1.9 1.9 0 0 1 1.9 1.9v7.2a1.9 1.9 0 0 1-1.9 1.9H6.4a1.9 1.9 0 0 1-1.9-1.9v-7.2A1.9 1.9 0 0 1 6.4 10zM12 13.4a1.6 1.6 0 0 0-.8 3v1.8h1.6v-1.8a1.6 1.6 0 0 0-.8-3z" fill="#fff"/>',
'seat':'<path d="M7.2 2.6h3.2a1.8 1.8 0 0 1 1.8 1.6l.9 8.4h4.6a1.9 1.9 0 0 1 1.9 1.9v1.8H9.8a2 2 0 0 1-2-1.8L6 5a2 2 0 0 1 1.2-2.4z" fill="#fff"/><path d="M9.4 18.6h9.8M11 18.6v2.6M17.6 18.6v2.6" stroke="#fff" stroke-width="1.9" stroke-linecap="round"/>',
'tow':'<path d="M1.8 16.4V13h9.4V7.4h3.6l3.6 4.4 3.8 1v3.6z" fill="#fff"/><path d="M11 13 4.4 5.2v3.6a1.6 1.6 0 1 0 1.4 1.6" fill="none" stroke="#fff" stroke-width="1.7" stroke-linecap="round"/><circle cx="6" cy="17.6" r="2.3" fill="#fff" stroke="#000" stroke-opacity=".5"/><circle cx="17.6" cy="17.6" r="2.3" fill="#fff" stroke="#000" stroke-opacity=".5"/>',
'mic':f'<rect x="8.6" y="2" width="6.8" height="12" rx="3.4" fill="#fff"/><path d="M5.4 11a6.6 6.6 0 0 0 13.2 0M12 17.8V21M8.6 21.4h6.8" {S}/>',
'note':'<path d="M9 18.2V5.4l10-2v12.4" fill="none" stroke="#fff" stroke-width="2"/><circle cx="6.6" cy="18.2" r="2.9" fill="#fff"/><circle cx="16.6" cy="15.9" r="2.9" fill="#fff"/>',
}
P='/home/claude/lab-7/town/data/pics.bin'; b=open(P,'rb').read(); n=struct.unpack('<I',b[:4])[0]; j=json.loads(b[4:4+n]); bl=bytearray(b[4+n:])
for k,s in I.items():
    open('/tmp/mk/i.html','w').write(f'<body style="margin:0;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" viewBox="-1.5 -1.5 27 27" width="224" height="224">{s}</svg>')
    subprocess.run(['google-chrome','--headless=new','--no-sandbox','--default-background-color=00000000','--window-size=224,224','--screenshot=/tmp/mk/i.png','file:///tmp/mk/i.html'],capture_output=True)
    im=cv2.imread('/tmp/mk/i.png',-1); im=cv2.resize(im,(112,112),interpolation=cv2.INTER_AREA); im[:,:,:3]=255
    cv2.imwrite(f'/tmp/mk/ic_{k}.png',im); w=cv2.imencode('.webp',im,[cv2.IMWRITE_WEBP_QUALITY,101])[1].tobytes(); j['ic_'+k]=[len(bl),len(w)]; bl+=w
t=json.dumps(j).encode(); open(P,'wb').write(struct.pack('<I',len(t))+t+bytes(bl)); print(len(bl)//1024)
a=np.hstack([cv2.imread(f'/tmp/mk/ic_{k}.png',-1)[:,:,3] for k in I]); cv2.imwrite('/tmp/mk/icos.png',a)
