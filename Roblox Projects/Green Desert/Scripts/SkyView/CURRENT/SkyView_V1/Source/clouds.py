# soft painted cloud puffs: many little spheres, lit from above, 3 shapes side by side is not needed: one picture each
import numpy as np
from PIL import Image, ImageFilter
def cloud(seed,N=512):
    r=np.random.default_rng(seed); y,x=np.mgrid[0:N,0:N].astype(np.float32)/N*2-1
    a=np.zeros((N,N),np.float32); light=np.zeros((N,N),np.float32); wsum=np.full((N,N),1e-4,np.float32)
    balls=[(r.uniform(-.5,.5),r.uniform(-.12,.2),r.uniform(.2,.34)) for _ in range(16)]+[(r.uniform(-.74,.74),r.uniform(0,.26),r.uniform(.09,.2)) for _ in range(44)]+[(r.uniform(-.42,.42),r.uniform(-.36,.0),r.uniform(.11,.22)) for _ in range(20)]
    for cx,cy,R in balls:
        d2=((x-cx)**2+(y-cy)**2*1.15)/(R*R); h=np.clip(1-d2,0,1); z=np.sqrt(h)
        lit=.5+.5*(-(y-cy)/R*.75+z*.65); w=h**1.2*(1.2-cy)
        a=1-(1-a)*(1-np.clip(h*1.5,0,1)**1.4*.8); light+=lit*w; wsum+=w
    l=np.clip(light/wsum,0,1); edge=np.clip((1-np.maximum(abs(x),abs(y)))*6,0,1); a=a*edge
    lo=np.array([196,206,232]); hi=np.array([255,252,244]); rgb=lo+(hi-lo)*np.clip(l*1.25-.2,0,1)[...,None]
    im=Image.fromarray(np.dstack([rgb,a*255]).astype(np.uint8),'RGBA')
    A=im.getchannel('A').filter(ImageFilter.GaussianBlur(5)); C=im.convert('RGB').filter(ImageFilter.GaussianBlur(3)); C.putalpha(A); return C
for i,s in enumerate((3,11,29)): cloud(s).save(f'SkyCloud{i+1}.png')
b=Image.new('RGB',(1536,512),(80,170,200))
for i in range(3): c=Image.open(f'SkyCloud{i+1}.png'); b.paste(c,(i*512,0),c)
b.save('prev.png')
