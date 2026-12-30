exec(open('/home/claude/work/shake2.py').read().split("if __name__")[0])
b=None
for its in (4,6):
    r=go(.25,0,0,.45,.8,its=its); print(its,'in %.1f n %d touch %d gap %.1f'%r[2:6],flush=True)
    c=r[2]+r[3]*.05
    if b is None or c<b[0]: b=(c,r)
s,x=b[1][0],b[1][1]; M,t=s.xf(x); wr=t-M@s.pc; print('WR',wr.round(4).tolist(),'F',(M@[-1.,0,0]).round(3).tolist(),'N',(M@[0,-1.,0]).round(3).tolist()); print('Q',x[6:].round(2).tolist())
