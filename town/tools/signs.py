import asyncio,base64
from playwright.sync_api import sync_playwright
S=[('market','أسواق الندى','#0d7a3e','#fff'),('pharm','صيدلية الشفاء','#ffffff','#0a8f4a'),('clinic','عيادة النور الطبية','#0f6f8c','#fff'),('clothes','أزياء الرافدين','#111315','#f4e3c1'),('food','مطعم شط العرب','#a3271b','#fff3d6'),('hotel','فندق باب الشرجي','#1a1410','#e8c27a'),('cars','معارض الحبيبية للسيارات','#101820','#ffffff'),('fix','الفيتر حمودي بلايس','#e0a010','#17130a'),('tune','الحجي المحترف للتعديل','#2a1450','#ffd84a'),('wash','غسل وتشحيم','#0b66c3','#fff'),('cafe','كوفي الضفة','#3b2417','#f3e2c8'),('jobs','مكتب التوصيل','#c4541a','#fff'),('phone','موبايلات الأفق','#0e2f6e','#fff'),('book','مكتبة الحكمة','#5b2d18','#ffe9bf'),('sweet','حلويات العائلة','#8c1846','#fff'),('gym','نادي القوة الرياضي','#151515','#ff5a2a')]
F='/home/claude/repo/mazad/font.ttf'
def go():
    b=base64.b64encode(open(F,'rb').read()).decode()
    H="<style>@font-face{font-family:M;src:url(data:font/ttf;base64,%s)}body{margin:0}.s{width:1024px;height:256px;display:flex;align-items:center;justify-content:center;font:700 128px M;box-sizing:border-box;gap:34px;position:relative;white-space:nowrap}.s span{line-height:1}.s i{position:absolute;inset:10px;border:5px solid currentColor;opacity:.35;border-radius:10px}</style>"%b
    for k,t,bg,fg in S:
        sz=min(140,int(1500/max(len(t),8)));ic='<svg width=120 height=120 viewBox="0 0 24 24"><path fill="#0a8f4a" d="M9 2h6v7h7v6h-7v7H9v-7H2V9h7z"/></svg>' if k=='pharm' else ''
        H+=f'<div class=s dir=rtl style="background:{bg};color:{fg};font-size:{sz}px"><i></i>{ic}<span>{t}</span></div>'
    with sync_playwright() as p:
        br=p.chromium.launch(executable_path='/usr/bin/google-chrome');pg=br.new_page(viewport={'width':1024,'height':1024});pg.set_content(H);pg.wait_for_timeout(500)
        for i in range(-(-len(S)//4)):pg.screenshot(path=f'sg/s{i}.png',clip=dict(x=0,y=i*1024,width=1024,height=1024),full_page=True)
        br.close()
if __name__=='__main__':go()
