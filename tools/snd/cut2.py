import re
src=open('cut.py').read();exec(src[:src.index("wr('rain'")])
def comp(x,t=.25,r=.35):
    x=x/abs(x).max();m=abs(x);return np.where(m>t,np.sign(x)*(t+(m-t)*r),x)
s=rd('877181');k=int(7.6*SR);k+=np.argmax(abs(s[k:k+int(.4*SR)]));wr('switch',fade(norm(hp(s[k-90:k+int(.09*SR)],200)),.001,.03))
wr('door_close_c',fade(norm(rd('778421')),.001,.08))
wr('thunder3',fade(norm(comp(hp(seg(rd('744723'),3.22,10.5),35),.3,.45)),.01,3))
q=rd('71737');wr('skid1',fade(norm(comp(hp(seg(q,4.05,4.95),300),.5,.5)),.03,.25));wr('skid2',fade(norm(comp(hp(seg(q,5.86,6.45),300),.5,.5)),.02,.2))
wr('start_c',fade(norm(comp(hp(seg(rd('708649'),.66,4.6),35),.35,.4)),.002,.6))
h=hp(rd('680577'),330);e=np.sqrt(np.convolve(hp(h,1500)**2,np.ones(882)/882,'same'));a=int(16.0*SR);z=e[a:a+int(2.2*SR)];on=np.where(z>z.max()*.35)[0];g=np.split(on,np.where(np.diff(on)>900)[0]+1);print([(round(16+i[0]/SR,2),round(16+i[-1]/SR,2)) for i in g if len(i)>2000])
b=max((i for i in g),key=len);H=lp(h[a+b[0]-200:a+b[-1]+200],6500);wr('horn_new',fade(norm(comp(H,.5,.5)),.012,.05))
wr('land2',fade(norm(comp(hp(seg(rd('646664'),.513,.78),45),.45,.45)),.001,.08))
wr('river',norm(loop(hp(seg(rd('641340'),16,38.5),80),2),-24))
c=hp(rd('637735'),90);wr('cash_new',fade(norm(comp(seg(c,14.35,16.15),.12,.25)),.005,.15))
m=rd('bfcmusic-middle-east-ramadan-536683')
f=lp(abs(m),30)[::441];f=f-f.mean();N=len(f);F=f[:3100]
r=[(np.dot(F[l:],F[:len(F)-l])/np.sqrt((F[l:]**2).sum()*(F[:len(F)-l]**2).sum()),l/100) for l in range(100,2600)]
print(sorted(r,reverse=True)[:12])
