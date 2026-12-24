#!/usr/bin/env python3
"""يجمع الأصوات المقصوصة بملف art/snd.m3d (SND1: فهرس + ogg)، وكل أغنية بملف art/mus_*.m3d"""
import json,os,struct,subprocess,sys
S='/home/claude/snd/';A=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../art/')
def ogg(src,sr,q=2,ch=1,af=None):
    c=['ffmpeg','-v','error','-y','-i',src,'-vn','-map_metadata','-1','-ac',str(ch),'-ar',str(sr)]+(['-af',af] if af else [])+['-c:a','libvorbis','-q:a',str(q),'/tmp/x.ogg']
    subprocess.check_call(c);return open('/tmp/x.ogg','rb').read()
L=[(n,n,sr,lp) for n,sr,lp in [('start_b',32000,0),('start_c',32000,0),('stop_a',22050,0),('idle',22050,1),('truck',22050,1),('door_open_a',32000,0),('door_close_b',32000,0),('door_close_c',32000,0),('crash',32000,0),('bump',32000,0),('skid1',32000,0),('skid2',32000,0),('jump',32000,0),('land2',32000,0),('cash_new',32000,0),('switch',32000,0),('click',44100,0),('rain',22050,1),('thunder1',22050,0),('thunder2',22050,0),('thunder3',22050,0),('city',22050,1),('night',22050,1),('river',22050,1)]]
L+=[('walk%d'%i,'walk%d'%i,22050,0) for i in range(1,7)]+[('run%d'%i,'run%d'%i,22050,0) for i in range(1,7)]
R={'start_b':'start1','start_c':'start2','stop_a':'stop','door_open_a':'door_open','door_close_b':'door_close','door_close_c':'door_truck','land2':'land','cash_new':'cash','horn':'horn'}
idx={};b=b''
for name,f,sr,lp in L+[('horn','../mus/horn',32000,0)]:
    d=ogg(S+'out/'+f+'.wav',sr,1 if lp or 'thunder' in f else 3);idx[R.get(name,name)]=[len(b),len(d),lp];b+=d
j=json.dumps(idx).encode();open(A+'snd.m3d','wb').write(b'SND1'+struct.pack('<I',len(j))+j+b);print('snd',len(b)//1024,'KB')
for n,src,af in [] if 'sfx' in sys.argv else [('menu',S+'mus/menu.wav',None),('oud',S+'mus/jorjina.wav',None),('dabke',S+'mus/dabke.wav',None),('drive',S+'mus/drive.wav',None),('night',S+'mus/night_fm.wav',None),('sad',S+'mus/sad.mp3','volume=-1dB'),('east',S+'out/menu.wav',None),('old','snd/radio.wav',None)]:
    d=ogg(src,32000 if n!='old' else 22050,1,1 if n=='old' else 2,af);open(A+'mus_%s.m3d'%n,'wb').write(d);print(n,len(d)//1024,'KB')
