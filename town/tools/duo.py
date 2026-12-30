import json,math
L={n:[json.loads(l) for l in open(f'/tmp/duo_{n}.jsonl') if l.strip().endswith('}')] for n in 'ab'}
def at(l,t):
    import bisect; k=bisect.bisect([x['t'] for x in l],t); return l[min(max(k,0),len(l)-1)]
for n in 'ab':
    m='b' if n=='a' else 'a'; X=L[n]; Y=L[m]; T=[y['t'] for y in Y]; import bisect
    print(f"== {n} يشوف {m}: fps {min(x['fps'] for x in X[20:]):.0f}..{max(x['fps'] for x in X):.0f}")
    for nm,a,b in [('walk',3,9),('same spot',11,12.4),('drive',34,47),('ride',34,47),('fight',54,60),('boat',70,75),('back',81,84)]:
        e=[];g=[];md={};jump=0;pp=None;miss=0;td=[]
        for x in X:
            if not a<=x['t']<=b: continue
            o=x.get('o')
            if not o: miss+=1; continue
            y=Y[min(bisect.bisect(T,x['t']-o['td']),len(Y)-1)]; td.append(o['td'])
            e.append(math.dist([o['p'][0],o['p'][2]],[y['s'][1],y['s'][3]])); g.append(x.get('gap',9)); md[o['m']]=md.get(o['m'],0)+1
            if pp: jump=max(jump,math.dist(pp[1],o['p'])/max(.02,x['t']-pp[0]))
            pp=(x['t'],o['p'])
        if e: e.sort(); print(f"  {nm:10} خطأ وسط {e[len(e)//2]:.2f} م، أقصى {e[-1]:.2f}، تأخير {max(td):.2f} ث، أسرع حركة {jump:.1f} م/ث، أقرب مسافة {min(g):.2f}، حالات {md}، مفقود {miss}")
        else: print('  ',nm,'ماكو',miss)
    A={};
    for x in X:
        o=x.get('o')
        if o: 
            for k in ['act','gun','ttl','n']: A.setdefault(k,[]); (A[k].append(o[k]) if (not A[k] or A[k][-1]!=o[k]) else 0)
    print('  شاف:',{k:v[:14] for k,v in A.items()}); print('  صحتي:',sorted({round(x['hp']) for x in X}))
