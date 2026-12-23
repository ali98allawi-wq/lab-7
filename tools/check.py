#!/usr/bin/env python3
"""فحص سريع للكود بدون Godot: أقواس، أسماء مكررة، دوال ناقصة."""
import re,glob,os
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); bad=0
src={f:open(f).read() for f in glob.glob('*.gd')}
nm=lambda f:set(re.findall(r'^(?:static )?(?:var|func|const) (\w+)',src[f],re.M))
def p(*a):
    global bad; bad+=1; print(*a)
for f,s in src.items():
    t=re.sub(r'"(?:[^"\\]|\\.)*"','""',re.sub(r'const \w+_SHADER := "[^"]*"','',s)); t='\n'.join(l.split('#')[0] for l in t.split('\n'))
    for q in('()','[]','{}'):
        if t.count(q[0])!=t.count(q[1]): p('BRACKET',f,q)
    d=re.findall(r'^(?:static )?func (\w+)',s,re.M)
    for x in set(d):
        if d.count(x)>1: p('DUP FUNC',f,x)
    for x in set(re.findall(r'(?<![\w.])(_\w+)\(',t))-nm(f): p('NO FUNC',f,x)
    mem=set(re.findall(r'^(?:var|const) (\w+)',s,re.M)); st=[]
    for n,l in enumerate(s.split('\n'),1):
        if not l.strip() or l.strip().startswith('#'): continue
        ind=len(l)-len(l.lstrip('\t')); st=[x for x in st if x[0]<=ind]
        m=re.match(r'(?:static )?func (\w+)\((.*?)\)(?: ->|:)',l)
        if m: st=[(1,a.split(':')[0].strip()) for a in m[2].split(',') if a.strip()]; continue
        new=[(ind,x) for x in re.findall(r'^\t+var (\w+)',l)]+[(ind+1,x) for x in re.findall(r'^\t+for (\w+)',l)]
        for i,v in new:
            if any(x[1]==v for x in st): p('REDECL',f,n,v)
            if v in mem: p('SHADOW',f,n,v)
            st.append((i,v))
        for lp in re.findall(r'func\(([^)]*)\)',l):
            for a in lp.split(','):
                a=a.split(':')[0].strip()
                if a and any(x[1]==a for x in st): p('LAMBDA',f,n,a)
        if re.search(r'var \w+ := [^\n]*(\w\[|\.get\()',l) and not re.search(r':= (Vector|Color|Rect|Packed)',l): p('INFER?',f,n,l.strip())
for o,f in(('game','main.gd'),('sounds','sounds.gd'),('menus','menus.gd'),('trade','trade.gd'),('cars','cars.gd'),('city','city.gd'),('nav','nav.gd'),('net','net.gd'),('updater','updater.gd'),('shops','shops.gd'),('cart','cart.gd'),('wash','wash.gd'),('music','music.gd'),('jobs','jobs.gd'),('Talk','talk.gd'),('Cars','cars.gd'),('Store','store.gd'),('People','people.gd')):
    for g,s in src.items():
        for x in set(re.findall(r'(?<![\w."/])'+o+r'\.(\w+)',s))-nm(f): p('NO MEMBER',g,o+'.'+x)
print('ok' if not bad else f'{bad} مشكلة')
