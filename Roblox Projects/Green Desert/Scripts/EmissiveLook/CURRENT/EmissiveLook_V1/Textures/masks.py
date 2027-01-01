# Emissive masks (2027-01-01) from the props' own colour maps: only the coloured shell / enamel / ember glows, metal and dirt stay dark.
import numpy as np, sys
from PIL import Image, ImageFilter
U='/mnt/user-data/uploads/GreenDesert_Uploads/'
def hsv(im): a=np.asarray(im.convert('HSV')).astype(float); return a[...,0]*360/255,a[...,1]/255,a[...,2]/255
def s(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def hue(h,lo,hi,soft=12): return s(h,lo-soft,lo)*(1-s(h,hi,hi+soft))
JOBS={'Scarab_Common':[(85,150,.45,.25,.95)],'Scarab_Uncommon':[(8,28,.62,.42,1)],'Scarab_Rare':[(195,225,.5,.38,.95)],'Scarab_Legendary':[(38,56,.55,.55,1)],
 'Scarab_OneOfAKind':[(170,310,.3,.28,.9)],'Teleporter':[(140,185,.35,.3,.95)],'Torch':[(8,34,.72,.45,.95)]}
for n,rules in JOBS.items():
    im=Image.open(U+n+'_Color.png').convert('RGB'); h,sa,v=hsv(im); m=np.zeros(h.shape)
    for lo,hi,smin,v0,v1 in rules: m=np.maximum(m,hue(h,lo,hi)*s(sa,smin-.12,smin+.08)*s(v,v0,v1))
    o=Image.fromarray((m*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(im.width/1400)).resize((512,512),Image.LANCZOS)
    o.save(n+'_Glow.png'); print(n,round(float(m.mean()),3))
Image.new('L',(16,16),255).save('White_Glow.png')
S=Image.new('L',(7*280,280))
for i,n in enumerate(JOBS): S.paste(Image.open(n+'_Glow.png').resize((276,276)),(i*280,0))
S.save('/tmp/claude-0/s/158557298287/scratchpad/masks.jpg')
