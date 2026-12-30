import cv2,glob,sys,subprocess,os,numpy as np
from PIL import Image,ImageDraw,ImageFont
FT=sys.argv[1]
T=[('01','المشي: يبدي، يمشي، يوگف'),('02','الهرولة'),('03','الركض الخفيف'),('04','الركض السريع'),('05','اللفة: يسار، يمين، ورة'),('06','صعود الدرج'),('07','نزول الدرج'),('08','المسدس'),('09','البندقية'),('10','الحضن'),('11','السلام بالإيد'),('15','السلام بالإيد على الصدر'),('12','الرقص'),('13','سياقة السيارة'),('14','الماطور'),('16','الدشداشة تتحرك ويه المشي')]
W,H=480,640; out='/tmp/mv.mp4'; p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r','30','-i','-','-c:v','libx264','-crf','19','-pix_fmt','yuv420p','-movflags','+faststart',sys.argv[2]],stdin=subprocess.PIPE)
f1=ImageFont.truetype(FT,27); f2=ImageFont.truetype(FT,24); tot=0
for n,(d,t) in enumerate(T,1):
    F=sorted(glob.glob(f'/tmp/fr/{d}/*.jpg')); 
    if not F: print('missing',d); continue
    if d in('02','03','04'): F=F[14:-14]
    ov=Image.new('RGBA',(W,H),(0,0,0,0)); g=ImageDraw.Draw(ov); w=g.textlength(t,font=f1,direction='rtl',language='ar'); bw=w+84; x1=W-18; g.rounded_rectangle((x1-bw,18,x1,70),16,fill=(14,18,26,205)); g.ellipse((x1-46,26,x1-10,62),fill=(255,194,51,255)); s=str(n); g.text((x1-28,44),s,font=f2,fill=(20,20,24,255),anchor='mm'); g.text((x1-58,44),t,font=f1,fill=(243,245,247,255),anchor='rm',direction='rtl',language='ar')
    for i,x in enumerate(F):
        im=Image.open(x).convert('RGBA'); im.alpha_composite(ov); p.stdin.write(im.convert('RGB').tobytes()); tot+=1
p.stdin.close(); p.wait(); print('sec',tot/30)
