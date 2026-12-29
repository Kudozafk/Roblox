from kokoro_onnx import Kokoro
import soundfile as sf, numpy as np, json
from scipy.signal import resample_poly
k=Kokoro('kokoro-v1.0.onnx','voices-v1.0.bin'); g=k.get_voice_style('bm_george'); l=k.get_voice_style('am_onyx'); mix=(g*.72+l*.28).astype(np.float32)
L=[("green","Long ago, this land was green.",.80),
("walk","The god Solar walked upon it, and life grew where he stepped.",.84),
("power","His strength came from the green itself.",.82),
("dark","Then, one day, the sky turned dark.",.80),
("storm","A great sandstorm swept over the land.",.84),
("held","Solar raised his staff, and he held it back!",.88),
("fade","But as the green was buried, his power began to fade.",.80),
("gone","When the storm had passed, Solar was gone.",.76),
("ruins","Only ruins remained. And two, who would not forget him.",.80),
("plant","So they planted again. One shoot at a time.",.82),
("home","They built a home here, and kept his memory alive.",.84),
("hope","If the green returns, so will he.",.78),
("title","Bring Solar back.",.72)]
d={}
for n,t,s in L:
    a,sr=k.create(t,voice=mix,speed=s,lang='en-gb'); e=np.abs(a); w=np.where(e>.012)[0]; a=a[max(0,w[0]-600):w[-1]+2400]
    a=resample_poly(a,107,100) # a touch lower and slower: older, bigger
    sf.write(f'l_{n}.wav',a.astype(np.float32),sr); d[n]=round(len(a)/sr,2)
print(d,sum(d.values())); json.dump(d,open('dur.json','w'))
