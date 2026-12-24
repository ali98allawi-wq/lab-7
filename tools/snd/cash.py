# صوت الفلوس: جرس صغير وناصي
import numpy as np
from scipy.io import wavfile
SR=32000;L=.5;q=np.arange(int(L*SR))/SR;x=np.zeros(len(q))
for f,at,g in((2093,0,.8),(2637,.07,1)):
    a=int(at*SR);t=q[:len(q)-a];x[a:]+=g*sum(k*np.sin(2*np.pi*f*m*t)*np.exp(-t*d) for m,k,d in((1,1,10),(2.01,.45,15),(2.76,.3,20),(4.07,.12,30)))*np.minimum(1,t/.002)
n=int(.1*SR);x[-n:]*=np.linspace(1,0,n);x*=.38/abs(x).max();wavfile.write('/home/claude/snd/out/cash_new.wav',SR,(x*32767).astype('int16'));print(L)
