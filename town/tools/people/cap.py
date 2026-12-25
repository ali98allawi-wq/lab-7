from playwright.sync_api import sync_playwright
with sync_playwright() as p:
    b=p.chromium.launch(executable_path="/usr/bin/google-chrome",args=["--use-angle=swiftshader","--enable-unsafe-swiftshader","--ignore-gpu-blocklist"])
    pg=b.new_page(viewport=dict(width=1800,height=900));pg.on("pageerror",lambda e:print("ERR",e));pg.on("console",lambda e:print(e.text[:200]) if e.type=="error" else 0)
    pg.goto("http://127.0.0.1:5299/show.html");pg.wait_for_function("window.ok",timeout=120000);print("tri",pg.evaluate("tri"))
    pg.evaluate("shot([0,1.25,8.6],[0,.9,0],16.5)");pg.screenshot(path="all.png",timeout=120000)
    for n in("m1","w1","m2","m3","w2","m4"):
        h=pg.evaluate(f"head('{n}')");pg.evaluate("([a,b])=>shot(a,b,26)",[[h[0]+.35,h[1]+.08,h[2]+1.25],[h[0],h[1]+.0,h[2]]]);pg.screenshot(path=f"f_{n}.png",timeout=120000,clip=dict(x=600,y=50,width=600,height=800))
    b.close()
