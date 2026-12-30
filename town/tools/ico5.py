# اللاسلكي وزر التحدث: رسم خاص بنا، بالخانات الفارغة من ورقة الأيقونات
import subprocess,json,cv2,numpy as np
S='fill="none" stroke="#fff" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"'
I={
'talk':f'<rect x="8.6" y="2.2" width="6.8" height="11.8" rx="3.4" fill="#fff"/><g {S}><path d="M5.4 11.2a6.6 6.6 0 0 0 13.2 0"/><path d="M12 17.9v3.6M8.6 21.6h6.8"/></g>',
'walkie':f'<path fill="#fff" fill-rule="evenodd" d="M7.6 7.2h7.4a2 2 0 0 1 2 2v11a2 2 0 0 1-2 2H7.6a2 2 0 0 1-2-2v-11a2 2 0 0 1 2-2zM8 9.6v3.4h6.6V9.6zM8.2 15.1v1.3h6.2v-1.3zM8.2 17.3v1.3h6.2v-1.3zM8.2 19.5v1.2h6.2v-1.2z"/><rect x="6.7" y="1.4" width="2.1" height="6.6" rx="1.05" fill="#fff"/><rect x="12.2" y="5" width="2.9" height="3" rx=".8" fill="#fff"/><g {S}><path d="M19.3 5.6a4.2 4.2 0 0 1 0 5"/><path d="M21.6 3.6a7.6 7.6 0 0 1 0 9"/></g>',
}
J='town/data/icons.json'; P='town/data/icons.png'
j=json.load(open(J)); im=cv2.imread(P,-1)
for k,s in I.items():
    if k not in j['k']: j['k'].append(k)
    i=j['k'].index(k); assert i<100
    open('/tmp/mk/i.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-1.5 -1.5 27 27" width="448" height="448">{s}</svg>')
    subprocess.run(['rsvg-convert','-o','/tmp/mk/i.png','/tmp/mk/i.svg'],check=True)
    a=cv2.resize(cv2.imread('/tmp/mk/i.png',-1),(112,112),interpolation=cv2.INTER_AREA); a[:,:,:3]=255
    y,x=i//10*112,i%10*112; im[y:y+112,x:x+112]=a
cv2.imwrite(P,im); json.dump(j,open(J,'w'))
o=np.full((224,448,3),60,np.uint8)
for z,k in enumerate(I):
    i=j['k'].index(k); y,x=i//10*112,i%10*112; a=cv2.resize(im[y:y+112,x:x+112,3],(224,224))[...,None]/255.
    o[:,z*224:z*224+224]=(o[:,z*224:z*224+224]*(1-a)+255*a).astype(np.uint8)
cv2.imwrite('/tmp/mk/o.png',o)
