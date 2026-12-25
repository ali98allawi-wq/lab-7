exec(open('ship2.py').read().split('from bake')[0])
def ray(T,o,d):
    A,B,Q=T[:,0],T[:,1],T[:,2];e1=B-A;e2=Q-A;h=np.cross(d,e2);a=(e1*h).sum(1);ok=abs(a)>1e-10;f=np.where(ok,1/np.where(ok,a,1),0);s=o-A;u=f*(s*h).sum(1);qq=np.cross(s,e1);v=f*(qq@d);t=f*(e2*qq).sum(1);m=ok&(u>=-1e-6)&(v>=-1e-6)&(u+v<=1+1e-6)&(t>0);return t[m].min() if m.any() else 99
dn=np.array([0,-1.,0])
print('ارتفاع السطح: تصادم')
xs=np.arange(-3,3.1,.33)
print('x    ',xs.round(1))
for z in np.arange(-15.5,-7,.4):print(round(z,1),[round(7.0-ray(C,np.array([x,7.0,z]),dn),1) for x in xs])
print('بوابة');
for z in(-14.1,-13.8,-13.45,-13.1,-12.8):print(z,[round(3.0+ray(C,np.array([3.0,y,z]),np.array([1.,0,0])),2) for y in(4.0,4.1,4.3,4.6,4.9,5.4)])
print('درج: فراغ الراس',[(round(z,1),round(ray(C,np.array([1.58,(z+14.8)*.9935+3.66+.1,z]),-dn),2)) for z in np.arange(-14.8,-11.5,.3)])
