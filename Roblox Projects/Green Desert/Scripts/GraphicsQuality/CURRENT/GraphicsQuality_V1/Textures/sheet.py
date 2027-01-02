# a lit preview of the sets: 2x2 tiles each, sun from the upper left
import numpy as np, sys
from PIL import Image
L=np.array([-.55,.55,.63]); ims=[]
for n in sys.argv[2:]:
    c=np.asarray(Image.open(f'tex/{n}_Color_1k.png')).astype(float)/255; m=np.asarray(Image.open(f'tex/{n}_Normal_1k.png')).astype(float)/255*2-1
    lit=np.clip((m*L).sum(-1),0,1)[...,None]*1.05*np.array([1,.95,.85])+.32*np.array([.85,.92,1.1]); i=np.clip(c*lit,0,1); ims.append(np.tile(i,(2,2,1))[:1400,:1400])
w=2 if len(ims)>1 else 1; rows=[np.concatenate(ims[k:k+w]+[np.zeros_like(ims[0])]*(w-len(ims[k:k+w])),1) for k in range(0,len(ims),w)]
a=np.concatenate(rows,0); Image.fromarray((a*255).astype(np.uint8)).resize((a.shape[1]//2,a.shape[0]//2),Image.LANCZOS).save(sys.argv[1],quality=88)
