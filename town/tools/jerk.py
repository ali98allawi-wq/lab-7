import pickle,numpy as np
from scipy.spatial.transform import Rotation as Ro
P=pickle.load(open('/tmp/ch/anim6.pkl','rb')); nm=[b[0] for b in P['bones']]
for k,a in P['A'].items():
    Q=a['Q']; 
    if a['loop']: Q=np.concatenate([Q,Q[1:3]])
    w=np.array([[ (Ro.from_quat(Q[i][j]).inv()*Ro.from_quat(Q[i+1][j])).magnitude() for j in range(len(nm))] for i in range(len(Q)-1)])*57.3
    d=np.abs(np.diff(w,axis=0)); i,j=np.unravel_index(d.argmax(),d.shape); print(k,'max deg/frame %.0f'%w.max(),'biggest jump %.0f at frame %d %s'%(d.max(),i,nm[j]), 'count>12:',(d>12).sum())
