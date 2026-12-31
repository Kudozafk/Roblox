# The outro's voices: the intro's narrator, and Soalar himself (deeper, larger, with an echo of his own; added in the mix)
import sys; sys.path.insert(0,'/home/claude/voice')
from kokoro_onnx import Kokoro
import soundfile as sf, numpy as np, json
from scipy.signal import resample_poly
D='/home/claude/voice/'; k=Kokoro(D+'kokoro-v1.0.onnx',D+'voices-v1.0.bin'); v=k.get_voice_style
nar=(v('bm_george')*.72+v('am_onyx')*.28).astype(np.float32); god=(v('bm_lewis')*.45+v('am_onyx')*.30+v('bm_george')*.25).astype(np.float32)
L=[('gone','n',"The sand is gone. The land is green again.",.80),
('home','n',"And one by one, they came home.",.80),
('one','n',"But there was one place the green had not yet woken.",.82),
('river','n',"And the old river remembered the way.",.80),
('glow','n',"Then, the whole sky began to glow.",.80),
('feel','s',"I can feel it. The grass. The water. Every living thing.",.80),
('slept','s',"I slept beneath the sand for so long. And you never gave up on me.",.82),
('carried','s',"You carried the water, one drop at a time. And you turned the desert green.",.83),
('thank','s',"Thank you, my friend. Thank you, from all of us.",.80),
('alive','s',"This land is alive again. And so am I!",.84)]
d={}
for n,who,t,s in L:
    a,sr=k.create(t,voice=nar if who=='n' else god,speed=s*(1 if who=='n' else 1.06),lang='en-gb'); e=np.abs(a); w=np.where(e>.012)[0]; a=a[max(0,w[0]-600):w[-1]+2400]
    a=resample_poly(a,107 if who=='n' else 118,100); sf.write(f'au/l_{n}.wav',a.astype(np.float32),sr); d[n]=round(len(a)/sr,2)
print(d); json.dump(d,open('au/dur.json','w'))
