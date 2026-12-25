import json,base64,sys,copy
from playwright.sync_api import sync_playwright
def P(g,age,race,skin,hair,hc,**k):
    r={"version":1,"editor":"AvatarEditor","name":"","body":{"gender":g,"age":age,"muscle":k.pop('mus',.6),"weight":k.pop('wt',.5),"race":dict(zip(("african","asian","caucasian"),race))},"skin":{"tone":skin,"color":None},"eyes":"brown","face":k.pop('face',{}),"hair":{"style":hair,"color":hc},"eyebrows":k.pop('br',"eyebrow001"),"eyebrowHeight":.8,"moustache":None,"beard":None,"glasses":None,"hat":None,"outfit":None,"top":None,"bottom":None,"shoes":"shoes02","makeup":{"eyeshadow":{"amount":0,"color":"#7a5a8c"},"lips":{"amount":0,"color":"#a8323e"},"nails":{"amount":0,"color":"#b0283a"}}}
    r.update(k);return r
B="#17120f"
R=dict(
 m1=P(1,.45,(.12,.08,.8),.38,"short02",B,beard="paint_beard_short",outfit="male_casualsuit05",mus=.7),
 m2=P(1,.5,(.1,.05,.85),.3,"short04",B,beard="paint_stubble",outfit="male_elegantsuit01",shoes="shoes01"),
 m3=P(1,.4,(.2,.05,.75),.45,"culturalibre_hair_05",B,beard="paint_stubble",outfit="male_casualsuit02",mus=.65),
 m4=P(1,.42,(.1,.1,.8),.35,"short01","#241a14",outfit="male_casualsuit06",beard="paint_beard_short",mus=.8,wt=.45,glasses="spamrakuen_sagerfrogs_glasses_02"),
 w1=P(0,.4,(.08,.12,.8),.22,"long01",B,br="eyebrow010",top="toigo_fisherman_sweater",bottom="toigo_wool_pants",shoes="toigo_ankle_boots_male"),
 w2=P(0,.45,(.08,.12,.8),.25,"ponytail01","#2c1c14",br="eyebrow002",outfit="female_casualsuit01"),
)
R['w1']['makeup']['lips']['amount']=.3
only=sys.argv[1:]
with sync_playwright() as p:
    b=p.chromium.launch(executable_path="/usr/bin/google-chrome",args=["--use-angle=swiftshader","--enable-unsafe-swiftshader","--ignore-gpu-blocklist"])
    pg=b.new_page(viewport=dict(width=400,height=300));pg.on("pageerror",lambda e:print("ERR",e))
    pg.goto("http://127.0.0.1:5299/editor/");pg.wait_for_function("window.avatarEditor",timeout=120000)
    for k,r in R.items():
        if only and k not in only: continue
        s=pg.evaluate("""async r=>{await avatarEditor.applyRecipe(r);const v=await avatarEditor.exportVRM();const u=new Uint8Array(v.buffer??v);let s='';for(let i=0;i<u.length;i+=32768)s+=String.fromCharCode(...u.subarray(i,i+32768));return btoa(s)}""",r)
        d=base64.b64decode(s);open(f"web/out/{k}.vrm","wb").write(d);print(k,len(d)//1024,"KB",flush=True)
    b.close()
