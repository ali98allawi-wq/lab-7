import re
src=open('gen.py').read(); exec(src[:src.index("def circ(")])
import subprocess,math
def g(k,s,o=1): return f'<img src="ic/{k}.png" style="width:{s}px;height:{s}px;opacity:{o}">'
def at(x,y,w,h,inner,cls='',st=''): return f'<div class="{cls}" style="position:absolute;left:{x}px;top:{y}px;width:{w}px;height:{h}px;{st}">{inner}</div>'
def rnd(k,x,y,r,svg=False,on=False,z=1.15): return at(x-r,y-r,2*r,2*r,ic(k,int(r*z)) if svg else g(k,int(r*z*1.1)),'c '+('on' if on else ''))
def sq(k,x,y,s=44,svg=False,on=False,bd=''): return at(x,y,s,s,(ic(k,int(s*.62)) if svg else g(k,int(s*.72)))+(f'<u>{bd}</u>' if bd else ''),'q '+('on' if on else ''))
def pill(k,t,xr,y): return f'<div class="p" style="right:{1280-xr}px;top:{y-24}px">{t}{g(k,30)}</div>'
def slots(l,cy,sel=-1,s=62):
    x0=640-(5*s+4*10)/2
    return ''.join(f'<div class="s {"sel" if i==sel else ""}" style="left:{x0+i*(s+10)}px;top:{cy-s/2}px;width:{s}px;height:{s}px">{ic(k,int(s*.58)) if k!="plus" else ic(k,24)}<b>{n}</b></div>' for i,(k,n) in enumerate(l))
def base(on=False,dot=True,dx=False):
    h=at(26,14,232,146,'<img src=mm2.jpg style="width:100%;height:100%;object-fit:cover;opacity:.93"><svg viewBox="0 0 24 24" width=26 height=26 style="position:absolute;left:103px;top:60px"><path d="M12 1 21 22 12 17 3 22z" fill="#ffc93c" stroke="#20262e" stroke-width="1.4"/></svg>','','border-radius:6px;overflow:hidden;border:2px solid #ffffff55')
    h+=at(10,150,40,40,'1','lv')+at(78,166,146,10,'<div style="width:96%;height:100%;background:#ff5a5a"></div>','','background:#0008;border-radius:2px;overflow:hidden')+at(55,161,20,20,g('heart',20))+at(230,158,60,26,'100%','tx','font-size:15px')
    h+=sq('chat',278,14)+at(326,14,384,44,'اكتب رسالة...','ch')+at(714,14,56,44,g('back',26),'q')
    for i,(k,b) in enumerate((('menu',''),('map',''),('bag',''),('task',''),('update','●'),('bug',''))): h+=sq(k,1210-i*54,14,bd=b)
    h+=sq('bag',1210,70,on=on,svg=True)
    h+=at(1000,70,200,44,'<span dir=ltr>400 000 000</span>'+g('cash',26),'mo')+at(1060,108,140,34,'<span dir=ltr>5</span><i></i>','mo','font-size:17px')
    return h
ST='''<meta charset=utf8><style>@font-face{font-family:G;src:url(g.ttf)}*{box-sizing:border-box}body{margin:0;width:1280px;height:790px;background:#12161c;font-family:G,sans-serif;direction:rtl;color:#fff;overflow:hidden;font-weight:700}
#g{position:absolute;left:0;top:70px;width:1280px;height:720px;overflow:hidden}#cap{height:70px;line-height:70px;font-size:27px;padding:0 28px}#cap i{font-style:normal;color:#ffc93c}
.c,.q,.lv,.s{display:flex;align-items:center;justify-content:center}.c{border-radius:50%;background:#10151c59;border:2px solid #ffffff4d}.q{border-radius:9px;background:#10151c8c;border:2px solid #ffffff40}.on{border-color:#ffc93c!important;background:#ffc93c40!important}
.q u{position:absolute;right:-6px;top:-7px;color:#38c172;font-size:17px;text-decoration:none}
.lv{border-radius:50%;background:#10151ce0;border:3px solid #ffc93c;font-size:17px}.tx,.cl,.mo{text-shadow:0 0 4px #000,0 1px 2px #000}.tx{direction:ltr}
.ch{border-radius:9px;background:#10151c73;border:2px solid #ffffff40;color:#ffffffb0;font-size:17px;line-height:40px;padding:0 16px}
.mo{display:flex;align-items:center;justify-content:flex-start;gap:8px;font-size:23px;direction:ltr;justify-content:flex-end}.mo i{width:20px;height:20px;border-radius:50%;background:#ffc93c;border:3px solid #b9831b}
.cl{position:absolute;width:140px;text-align:center;font-size:17px}
.p{position:absolute;height:48px;border-radius:12px;background:#10151cb0;border:2px solid #ffffff59;display:flex;align-items:center;gap:10px;padding:0 16px;font-size:20px;white-space:nowrap}
.s{position:absolute;border-radius:10px;background:#10151ca8;border:2px solid #ffffff4d}.s b{position:absolute;right:6px;bottom:1px;font-size:13px}.sel{border-color:#ffc93c}
.pn{position:absolute;right:0;top:0;width:400px;height:720px;background:#171d26f5;padding:20px}.pn h2{margin:0 0 6px;font-size:24px;display:flex;align-items:center;gap:10px}.pn small{color:#a9b4c2;font-size:17px;display:block;margin-bottom:16px}
.rw{height:70px;background:#252d39;border-radius:12px;display:flex;align-items:center;gap:14px;padding:0 14px;margin-bottom:10px;font-size:20px}.rw span{color:#a9b4c2;font-size:16px;margin-right:auto}.rw em{font-style:normal;background:#ffc93c;color:#1a1f27;border-radius:9px;padding:7px 14px;font-size:16px}
</style>'''
def page(n,bg,h,cap):
    open(f'{n}.html','w').write(ST+f'<div id=cap>{cap}</div><div id=g style="background:url({bg}) 0 0/1280px 720px">{h}</div>')
    subprocess.run(['google-chrome','--headless=new','--no-sandbox','--hide-scrollbars','--allow-file-access-from-files','--window-size=1280,790',f'--screenshot=/tmp/mk/{n}.png',f'file:///tmp/mk/{n}.html'],capture_output=True)
def ped(x,y,r,w,h,n):
    b=''.join(f'<rect x="{-w/2+5}" y="{-h/2+6+i*(h-8)/n}" width="{w-10}" height="4" rx="2" fill="#28303a"/>' for i in range(n))
    return at(x-r,y-r,2*r,2*r,f'<svg viewBox="-50 -50 100 100" width={r*1.5} height={r*1.5}><rect x="{-w/2}" y="{-h/2}" width="{w}" height="{h}" rx="7" fill="#e8edf3"/>{b}</svg>','c')
def walk(dots=True,close=False):
    return at(80,440,190,190,'','c','border-color:#ffffff33;background:#10151c2e')+at(143,503,64,64,g('walk',36),'c','background:#ffffff40;border:0')+sq('cam',28,652)+(rnd('dots',1110,392,33,True) if dots else '')+(rnd('x',1110,392,33,True,True) if close else '')+rnd('fist',1062,520,64,z=.95)+rnd('jump',1212,590,38)
def wheel(cx,cy):
    h=f'<svg style="position:absolute;left:{cx-172}px;top:{cy-172}px" width="344" height="344" viewBox="0 0 300 300"><circle cx="150" cy="150" r="146" fill="#10151cc0" stroke="#ffffff59" stroke-width="2"/><circle cx="150" cy="150" r="52" fill="#3a4450e0" stroke="#ffffff59" stroke-width="2"/>'
    for a in (30,150,270): h+=f'<line x1="{150+52*math.cos(math.radians(a))}" y1="{150+52*math.sin(math.radians(a))}" x2="{150+146*math.cos(math.radians(a))}" y2="{150+146*math.sin(math.radians(a))}" stroke="#ffffff40" stroke-width="2"/>'
    h+='</svg>'
    for k,a,l,v in (('smile',210,'الحركات',1),('user',330,'إضافة صديق',1),('cam',90,'الكاميرا',1)):
        x=cx+118*math.cos(math.radians(a)); y=cy+116*math.sin(math.radians(a))-8
        h+=at(x-20,y-20,40,40,ic(k,40))+at(x-70,y+21,140,24,l,'cl','font-size:16px')
    return h+at(cx-15,cy-24,30,30,ic('x',30))+at(cx-70,cy+8,140,24,'إغلاق','cl','font-size:15px')
def ring(k,x,y,v,col):
    c=2*math.pi*16
    return at(x-19,y-19,38,38,f'<svg width=38 height=38 style="position:absolute;left:0;top:0;transform:rotate(-90deg)"><circle cx=19 cy=19 r=16 fill="#10151c99" stroke="#ffffff30" stroke-width=3.5 /><circle cx=19 cy=19 r=16 fill=none stroke="{col}" stroke-width=3.5 stroke-dasharray="{c*v} {c}"/></svg>'+f'<img src="ic/{k}.png" style="position:absolute;left:9px;top:9px;width:20px">')
def drive(dots=True):
    h=rnd('left',205,552,52)+rnd('right',392,552,52)+rnd('horn',392,655,27)
    for i,(k,o) in enumerate((('lamp',True),('radio',False),('cam',False))): h+=sq(k,28,472+i*58,on=o)
    h+=rnd('dots',1110,392,33,True)+ped(1062,520,66,38,82,6)+ped(962,622,50,76,52,3)+rnd('park',912,528,34)+rnd('door',1216,520,34)
    h+=ring('fuel',538,692,.69,'#7ee2a0')+ring('fix',742,692,.8,'#ffc93c')
    n=''.join(f'<rect x="{i*6}" y="0" width="4" height="7" fill="{"#7ee2a0" if i<7 else "#ffffff55"}"/>' for i in range(20))
    h+=at(570,664,140,40,'<span style="font-size:38px;line-height:40px">33</span><span style="font-size:14px;margin-left:8px">كم/س</span>','tx','display:flex;align-items:center;justify-content:center')+at(580,706,120,8,f'<svg width=120 height=8>{n}</svg>')
    return h
Q=[('gun','24'),('can','1'),('med','3'),('tool','2'),('plus','')]
if __name__=='__main__':
    W='m_wheel_c.jpg'
    page('a1',W,base()+walk(),'<i>1</i>  المشي: كلشي أصغر ومرتب، والجنطة الصغيرة تحت أيقونة الخطوط')
    page('a2','m_drive_c.jpg',base()+drive(),'<i>2</i>  السياقة: السرعة صغيرة بالنص، والبانزين والتصليح على جوانبها')
    page('a3','m_drive_c.jpg',base(True)+drive()+slots(Q,618),'<i>3</i>  السياقة والجنطة مفتوحة: المربعات فوگ العداد')
    page('a4',W,base(True)+walk()+slots(Q,670),'<i>4</i>  المشي والجنطة مفتوحة: 5 مربعات أسفل النص')
    page('a5',W,base()+walk(False,True)+wheel(850,330),'<i>5</i>  دائرة النقاط: أيقونة شخص وتحتها «إضافة صديق» بدون اسم')
    rows=''.join(f'<div class=rw>{ic("user",32)}{n}<span dir=rtl>{d} متر</span><em>إضافة</em></div>' for n,d in (('علاوي',3),('سجاد',4),('زهراء',5)))
    page('a6',W,base()+walk()+f'<div class=pn><h2>{ic("user",30)}إضافة صديق</h2><small>اللاعبين القريبين</small>{rows}</div>','<i>6</i>  تضغطها: قائمة القريبين، تضغط على الاسم وتوصله الدعوة')
    page('a7','m_dance_c.jpg',base()+walk()+pill('dance','رقص مع علاوي',1060,392),'<i>7</i>  الرقص سوا: يطلع بس إذا هو قريب، 3 متر أو أقل')
    page('a8','m_shake3_c.jpg',base()+walk()+pill('shake','سلّم على علاوي',1060,392),'<i>8</i>  السلام: يطلع بس إذا هو قدامك، مترين أو أقل')
