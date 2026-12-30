# أزرار اللعب: ضرب، قفز، باب، مايك، نقاط، لاسلكي، سماعة. رسمنا، وتنخزن بـ pics.bin حتى توصل بالتحديثات
import subprocess,json,struct,cv2,numpy as np,sys
W='#fff'; L='stroke-linecap="round" stroke-linejoin="round"'
def rr(x,y,w,h,r): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{W}"/>'
I={
# كف مسدود من گدام: أربع أصابع، والإبهام جوّه، والرسغ يمين
'hit2':'<g>'+''.join(f'<path d="M{x} {t}q0-2.1 2.05-2.1t2.05 2.1v5.6q0 1.9-2.05 1.9t-2.05-1.9z" fill="{W}"/>' for x,t in ((1.6,7.9),(5.95,7.0),(10.3,6.9),(14.65,7.6)))
 +f'<path d="M4.3 15.5q1.4.9 3 .3 1.6 1 3.4.3 1.7.9 3.5.2 1.9.5 3.5-.5 1.5-.2 1.9-2V8.2q2.9.6 3 4.4l-.1 4.2q-.3 3.4-3.4 4.3l-4.6.1q-1.7-.1-1.6-1.6.1-1.3 1.6-1.4l1.8-.1q-3.400.4-6.700-.1-3.700.1-5.400-2.500z" fill="{W}"/></g>',
# شخص يقفز
'jump2':f'<circle cx="14.6" cy="3.6" r="2.3" fill="{W}"/><g fill="none" stroke="{W}" {L}><path d="M12.900 7.700 10.900 13.200" stroke-width="4.200"/><path d="M13.900 7.300 17.300 9.600 20.400 7.600" stroke-width="2.100"/><path d="M11.600 7.100 7.700 7.700 6.200 11" stroke-width="2.100"/><path d="M11.600 13.600 15.400 14.900 14.700 19.100" stroke-width="2.700"/><path d="M10.600 13.800 8.700 17.600 4.200 18.200" stroke-width="2.700"/></g>',
# باب سيارة
'door2':f'<path fill="{W}" fill-rule="evenodd" d="M12.700 4.300H20.600q1.600 0 1.600 1.600V18.100q0 1.700-1.700 1.700H4.300q-1.800 0-1.800-1.800V13.200q0-1 .7-1.700l6.900-6.200q1.100-1 2.600-1zM12.900 6.500q-.7 0-1.200.5L6.700 11.500H19.900V6.500zM16.200 13.900q-.8 0-.8.8t.8.8h2.900q.8 0 .8-.8t-.8-.8z"/>',
'talk':f'{rr(8.4,1.9,7.2,12.400,3.600)}<g fill="none" stroke="{W}" stroke-width="1.900" {L}><path d="M5.200 11.300a6.800 6.800 0 0 0 13.600 0"/><path d="M12 18.200v3.600M8.400 21.900h7.200"/></g>',
'walkie':f'<path fill="{W}" fill-rule="evenodd" d="M8.200 7.700h8.200a1.900 1.900 0 0 1 1.900 1.900v2.600l-1 1.500v6.800a1.900 1.900 0 0 1-1.900 1.900H9.200a1.900 1.900 0 0 1-1.900-1.900v-6.800l-1-1.500V9.600a1.900 1.900 0 0 1 1.900-1.900zM8.700 9.900v3.100h7.200V9.900zM9.300 15v1.200h6V15zM9.300 17.200v1.200h6v-1.200zM9.300 19.400v1.100h6v-1.100z"/>{rr(13.600,1,2,7.400,1)}<circle cx="14.600" cy="1.900" r="1.500" fill="{W}"/>{rr(8.300,5.800,2.900,2.600,.8)}',
# دائرة مفتوحة وبيها ثلاث نقاط
'dots2':f'<path d="M20.300 8.300A9.200 9.200 0 1 0 21.200 12" fill="none" stroke="{W}" stroke-width="2" {L}/><circle cx="7.700" cy="12" r="1.550" fill="{W}"/><circle cx="12" cy="12" r="1.550" fill="{W}"/><circle cx="16.300" cy="12" r="1.550" fill="{W}"/>',
'spk':f'<path d="M2.500 9.200q0-.9.900-.9h3.300l4.800-4.200q1-.8 1 .5v14.800q0 1.300-1 .5l-4.800-4.200H3.400q-.9 0-.9-.9z" fill="{W}"/><g fill="none" stroke="{W}" stroke-width="2" {L}><path d="M15.600 9a4.300 4.300 0 0 1 0 6"/><path d="M18.500 6.200a8.200 8.200 0 0 1 0 11.600"/></g>',
}
P='town/data/pics.bin'; b=open(P,'rb').read(); n=struct.unpack('<I',b[:4])[0]; j=json.loads(b[4:4+n]); bl=bytearray(b[4+n:]); o=[]
for k,s in I.items():
    open('/tmp/mk/i.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-1.5 -1.5 27 27" width="448" height="448">{s}</svg>')
    subprocess.run(['rsvg-convert','-o','/tmp/mk/i.png','/tmp/mk/i.svg'],check=True)
    a=cv2.resize(cv2.imread('/tmp/mk/i.png',-1),(112,112),interpolation=cv2.INTER_AREA); a[:,:,:3]=255
    w=cv2.imencode('.webp',a,[cv2.IMWRITE_WEBP_QUALITY,101])[1].tobytes(); q='ic_'+k
    if q in j and j[q][1]>=len(w): bl[j[q][0]:j[q][0]+len(w)]=w; j[q][1]=len(w)
    else: j[q]=[len(bl),len(w)]; bl+=w
    m=cv2.resize(a[:,:,3],(260,260))[...,None]/255.; o.append((60*(1-m)+225*m).astype(np.uint8).repeat(3,2))
if len(sys.argv)<2:
    t=json.dumps(j).encode(); open(P,'wb').write(struct.pack('<I',len(t))+t+bytes(bl))
cv2.imwrite('/tmp/mk/o.png',np.hstack(o))
