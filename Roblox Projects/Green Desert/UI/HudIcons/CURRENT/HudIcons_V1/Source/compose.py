from PIL import Image; import numpy as np, scipy.ndimage as N
f=Image.open('meter_front.png').convert('RGBA'); w,h=f.size; a=np.asarray(f).astype(float); pad=14
A=np.zeros((h,w,4)); A[:]=a; al=A[...,3]/255; A[...,:3]=np.clip(255*(A[...,:3]/255)**.92*1.05,0,255)
S=640/3.3; cx,cy=w/2,320+.12*S; yy,xx=np.mgrid[0:h,0:w]; r=np.hypot(xx-cx,yy-cy); Ri=(1-.115)*S
ink=np.array([24,14,6]); d=N.distance_transform_edt(al<.5); o=np.clip(9-d+1,0,1); o=np.maximum(o,al)
rgb=A[...,:3]*al[...,None]+ink*(1-al[...,None])
# glass: a bright curved shine top left, a small one bottom right, a soft light edge
def soft(m,s): return N.gaussian_filter(m.astype(float),s)
ang=np.degrees(np.arctan2(yy-cy,xx-cx)); R=Ri-9
sh=soft((np.abs(r-R*.80)<11)&(ang>-165)&(ang<-112),2.2)*.75+soft((np.abs(r-R*.80)<10)&(ang>-103)&(ang<-94),2)*.7+soft((np.abs(r-R*.86)<6)&(ang>22)&(ang<58),3)*.35
edge=np.clip((r-R*.86)/(R*.14),0,1)**2*(r<R+4)*.16; g=np.clip(sh+edge,0,1)*(r<Ri)
fa=np.maximum(o,0); out=np.zeros((h,w,4)); oa=fa+g*(1-fa); out[...,:3]=(rgb*fa[...,None]+255*(g*(1-fa))[...,None])/np.maximum(oa,1e-6)[...,None]; out[...,3]=oa*255; Image.fromarray(out.round().astype(np.uint8)).save('Meter_Front.png')
def disc(rad,colf):
    m=np.clip(rad-r+.5,0,1); c=colf(); return Image.fromarray(np.dstack([np.clip(c,0,255),m*255]).round().astype(np.uint8))
t=np.clip((yy-(cy-Ri))/(2*Ri),0,1)[...,None]; q=np.clip(r/Ri,0,1)[...,None]
b=np.array([20,72,78])*(1-t)+np.array([10,44,58])*t; b=b*(1-.45*q**4)+np.array([120,200,190])*.10*(1-q)
i=disc(Ri+5,lambda:b); B=np.asarray(i).copy(); B[...,3]=(B[...,3]*.9).astype(np.uint8); Image.fromarray(B).save('Meter_Back.png')
rng=np.random.default_rng(5); n=N.gaussian_filter(rng.normal(size=(h,w)),(9,26)); n/=abs(n).max()
c=np.array([86,214,255])*(1-t)+np.array([14,112,232])*t; c=c*(1-.28*q**5)+n[...,None]*16+np.array([60,40,10])*np.exp(-(((xx-cx)/(Ri*.55))**2+((yy-cy-Ri*.62)/(Ri*.3))**2))[...,None]
for bx,by,br in((-.45,.35,9),(.5,.1,7),(.2,.6,11),(-.1,.05,6),(.38,.5,5),(-.3,.7,6)):
    rr=np.hypot(xx-cx-bx*Ri,yy-cy-by*Ri); c+=((np.abs(rr-br)<1.6)*60+(rr<br)*18)[...,None]
disc(Ri+4,lambda:c).save('Meter_Water.png')
W=Image.new('RGBA',(256,48)); y,x=np.mgrid[0:48,0:256]; e=np.sqrt(((x-127.5)/126)**2+((y-23.5)/22)**2); m=np.clip((1-e)*22,0,1); k=np.clip((e-.72)/.2,0,1)[...,None]; cc=np.array([140,232,255])*(1-k)+np.array([225,252,255])*k
Image.fromarray(np.dstack([cc,m*255]).round().astype(np.uint8)).save('Meter_Surface.png')
print(w,h,'centre',cx/w,cy/h,'r',Ri/h)
P=Image.new('RGB',(1240,420),(112,120,60)); 
for j,fr in enumerate((1,.55,.12,0)):
    F=Image.new('RGBA',(w,h)); F.alpha_composite(Image.open('Meter_Back.png'));
    if fr>0:
        wt=np.asarray(Image.open('Meter_Water.png')).copy(); lev=int(cy+Ri-2*Ri*fr); wt[:lev,:,3]=0; F.alpha_composite(Image.fromarray(wt))
        if fr<1: hw=np.sqrt(max(0,Ri**2-(lev-cy)**2)); s=Image.open('Meter_Surface.png').resize((int(2*hw),int(20*hw/Ri)+8)); F.alpha_composite(s,(int(cx-hw),lev-s.height//2))
    F.alpha_composite(Image.open('Meter_Front.png')); g=F.resize((w*6//10,h*6//10)); P.paste(g,(j*300+5,15),g)
P.save('meter_prev.png')
