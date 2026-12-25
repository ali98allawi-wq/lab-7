"""أيقونات إضافية: ic_* داخل pics.bin"""
from playwright.sync_api import sync_playwright
import json,struct,io
from PIL import Image
s=lambda d,w=2.2:f'<path d="{d}" stroke="#fff" fill="none" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
f=lambda d:f'<path d="{d}" fill="#fff" fill-rule="evenodd"/>'
c=lambda x,y,r:f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff"/>'
I={'fist':f('M6.2 9.2V7.4a1.9 1.9 0 0 1 3.3-1.3A1.9 1.900 0 0 1 12.700 6a1.900 1.900 0 0 1 3.200.6 1.900 1.900 0 0 1 3.300 1.300v6.300a6.500 6.500 0 0 1-3.200 5.500V22H8.200v-2.600A6 6 0 0 1 4.800 14v-2.900c0-1 .6-1.700 1.400-1.900z')+'<path d="M9.500 7.500v3.800M12.700 7.500v3.800M15.900 8v3.300M5.500 13.200h6a2 2 0 0 0 0-3.600" stroke="#000" stroke-opacity=".55" fill="none" stroke-width="1.2" stroke-linecap="round"/>',
'stone':f('M7.500 5.500 13 3.500l5.500 3 3 6-2 5.500-6 3-7-1.500-4-5 1.500-5z')+'<path d="M7.500 5.500l3 5 6-1.500M10.500 10.500l-1.500 6 4.500 4.500M9 16.500l-6.500-2" stroke="#000" stroke-opacity=".45" fill="none" stroke-width="1.200"/>',
'friend':c(9,7.500,4)+f('M1.500 20.500a7.500 6.800 0 0 1 15 0z')+s('M19 8v7M15.500 11.500h7',2.400),
'block':'<circle cx="12" cy="12" r="8.500" stroke="#fff" fill="none" stroke-width="2.600"/>'+s('M6 6l12 12',2.600),
'party':c(7.500,5,2.100)+c(16.500,5,2.100)+s('M7.500 8.500v5l-3 2.500.5 5M7.500 13.500l2.500 2.500-.5 5M7.500 9.500 3 7M7.500 9.500 12 11.500l4.500-2M16.500 8.500v5l3 2.500-.5 5M16.500 13.500 14 16l.5 5M16.500 9.500 21 6.500',2),
'send':f('M2.500 20.500 22 12 2.500 3.500l2.500 7 8 1.500-8 1.500z'),
'bike':'<circle cx="5.500" cy="16" r="3.600" stroke="#fff" fill="none" stroke-width="2.200"/><circle cx="18.500" cy="16" r="3.600" stroke="#fff" fill="none" stroke-width="2.200"/>'+s('M5.500 16l4-5.500h6l3 5.500M9.500 10.500 12 15.500h3.500M15.500 10.500 14.500 6.500h3M7 8.500h4',2.200),
'arrow':s('M12 4v14M5.500 12l6.500 7 6.500-7',3.200)}
with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/usr/bin/google-chrome');g=b.new_page(viewport=dict(width=96,height=96));O={}
    for k,v in I.items():
        g.set_content(f'<body style="margin:0;background:transparent"><svg width="96" height="96" viewBox="-0.5 -0.5 25 25">{v}</svg>');O['ic_'+k]=Image.open(io.BytesIO(g.screenshot(omit_background=True)))
    b.close()
P='/home/claude/repo/mazad/town/data/pics.bin';b=open(P,'rb').read();n=struct.unpack('<I',b[:4])[0];pj=json.loads(b[4:4+n]);pb=b[4+n:];out={k:pb[o:o+l] for k,(o,l) in pj.items()}
sh=Image.new('RGB',(96*len(O),96),(60,70,80))
for i,(k,m) in enumerate(O.items()):f=io.BytesIO();m.save(f,'WEBP',lossless=True);out[k]=f.getvalue();sh.paste(m,(96*i,0),m)
sh.save('/home/claude/z.png');j={};bl=b''
for k,v in out.items():j[k]=[len(bl),len(v)];bl+=v
jb=json.dumps(j).encode();open(P,'wb').write(struct.pack('<I',len(jb))+jb+bl)
