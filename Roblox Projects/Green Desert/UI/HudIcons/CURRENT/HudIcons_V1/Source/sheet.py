import sys,glob,os; from PIL import Image,ImageDraw,ImageFilter
import numpy as np, scipy.ndimage as N
def finish(p,size=512,out=22,edge=(30,15,7)):
    im=Image.open(p).convert('RGBA'); s=im.size[0]; k=size-2*out-8; im=im.resize((k,k),Image.LANCZOS); W=Image.new('RGBA',(size,size)); W.paste(im,((size-k)//2,)*2); a=np.asarray(W).astype(float); al=a[...,3]/255
    d=N.distance_transform_edt(al<.5); o=np.clip(out*.62-d+1,0,1); o=np.maximum(o,al)
    a[...,:3]=np.clip(255*(a[...,:3]/255)**.92*1.04,0,255); rgb=a[...,:3]*al[...,None]+np.array(edge)*(1-al[...,None]); r=np.dstack([rgb,o*255]).round().astype(np.uint8); return Image.fromarray(r)
if __name__=='__main__':
    os.makedirs('fin',exist_ok=True); fs=sorted(glob.glob('out/*.png')); C=8; S=170; R=-(-len(fs)//C); W=Image.new('RGB',(C*S,R*S+80*0),(74,35,17)); d=ImageDraw.Draw(W)
    for i,p in enumerate(fs):
        n=os.path.basename(p)[:-4]; f=finish(p); f.save(f'fin/{n}.png'); x,y=i%C*S,i//C*S
        d.rectangle((x+6,y+6,x+S-6,y+S-6),fill=[(146,90,60),(32,132,240),(83,189,43),(150,70,220)][(i//C+i)%4]); g=f.resize((120,120),Image.LANCZOS); W.paste(g,(x+8,y+16),g); g=f.resize((40,40),Image.LANCZOS); W.paste(g,(x+124,y+20),g); d.text((x+10,y+S-22),n,fill='white')
    W.save('sheet.png')
