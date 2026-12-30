import json,math,collections
A,B=[[json.loads(l) for l in open(f'/tmp/npc_{n}.jsonl')] for n in 'ab']
import bisect
tb=[x['t'] for x in B]
def near(t):
    i=bisect.bisect(tb,t); return min(B[max(0,i-1):i+1],key=lambda x:abs(x['t']-t))
for lo,hi in ((8,25),(28,45),(47,58)):
    S=collections.defaultdict(list)
    for a in A:
        if not lo<a['t']<hi: continue
        b=near(a['t'])
        if abs(b['t']-a['t'])>.15: continue
        S['wx'].append(a['wx']==b['wx']); S['hour'].append(abs(a['h']-b['h']))
        for k,R in (('c',170),('f',70)):
            for x,y in ((a,b),(b,a)):
                for i,q in x[k].items():
                    if all(math.hypot(q[0]-z['me'][0],q[2]-z['me'][1])<R for z in (a,b)):
                        S[k+'_same'].append(i in y[k])
                        if i in y[k] and x is a:
                            r=y[k][i]; S[k+'_gap'].append(math.dist(q[:3],r[:3])); S[k+'_kind'].append(q[4]==r[4]); S[k+'_oneowner'].append(q[3]!=r[3])
        S['rab'].append(max(math.dist(p,q) for p,q in zip(a['r'],b['r'])))
        S['n'].append(len(a['c']))
    print(f'-- {lo}-{hi}')
    for k,v in S.items():
        v=[float(z) for z in v]; w=sorted(v); print(f'  {k:10} mean {sum(v)/len(v):.3f} median {w[len(w)//2]:.2f} p95 {w[int(len(w)*.95)]:.2f} max {w[-1]:.2f} n {len(v)}')
print('msgs/s',(A[-1]['sent']-A[0]['sent'])/(A[-1]['t']-A[0]['t']))
