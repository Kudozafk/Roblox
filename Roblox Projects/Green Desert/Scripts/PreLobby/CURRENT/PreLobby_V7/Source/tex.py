import sys; sys.argv=['x']; src=open('/home/claude/world/tex.py').read()
import re,numpy as np,cv2,os
os.chdir('/home/claude/sky')
# only the helper part of the old texture script
cut=src.index('def blocks('); exec(src[:cut])
def grid_tiles(n,gap,seed,jit=.0):
    """n x n square slabs: distance to joint (px) and a random value per slab"""
    r=np.random.default_rng(seed); s=N/n; y,x=np.mgrid[0:N,0:N].astype(np.float32); ix=(x//s).astype(int); iy=(y//s).astype(int)
    fx=x-ix*s; fy=y-iy*s; d=np.minimum(np.minimum(fx,s-fx),np.minimum(fy,s-fy)); v=r.random((n,n)).astype(np.float32)
    return d,v[iy,ix],ix,iy
def desc(name,metal=None):
    if metal is not None: cv2.imwrite(f"out/{name}_met.png",(np.clip(metal,0,1)*255).astype(np.uint8))
# --- warm plaster (tadelakt: polished lime, soft clouds and trowel marks)
a=tn(1,3,5); b=tn(2,9,5); c=tn(3,40,3); tw=blur(warp(tn(4,14,3,ax=.35),*(40*(tn(5,3,3)-.5),40*(tn(6,3,3)-.5))),1.2)
t=.5*a+.3*b+.2*tw; col=ramp(t,[(0,'e2d6c2'),(.5,'f1e8d8'),(1,'fbf5ea')]); col*=(1-.05*ss(.6,.9,c))[...,None]
savemaps('SkyPlaster',col,blur(.6*tw+.25*b+.1*c,.8),2.2,.62+.16*(b-.5))
# --- honed travertine slabs, 4 x 4 to a tile, fine dark joints, soft veins and small filled pores
d,v,ix,iy=grid_tiles(4,3,11); big=N//4
vein=np.zeros((N,N),np.float32)
for i in range(4):
    for j in range(4):
        h=tn(100+i*4+j,2,6,ax=1,ay=7) if (i+j)%2 else tn(100+i*4+j,2,6,ax=1,ay=7).T
        vein[iy.__eq__(i)&ix.__eq__(j)]=h[(iy==i)&(ix==j)]
pore=.6*ss(.80,.9,tn(31,110,2,ax=.4))*ss(.55,.75,vein); joint=1-ss(1.2,3.2,d)
t=np.clip(.62*vein+.38*v,0,1); col=ramp(t,[(0,'c9b392'),(.35,'dccbad'),(.7,'eadfc8'),(1,'f4ecdc')]); col*=(1-.22*pore)[...,None]; col=mix(col,np.ones_like(col)*hexc('9b8668'),joint*.85)
h=.12*vein-.35*pore-1.0*joint+ss(0,7,d)*.4; savemaps('SkyTravertine',col,blur(h,.7),3.0,np.clip(.36+.18*(1-v)+.3*pore+.4*joint,0,1))
# --- zellige: small hand-cut glazed tiles, 16 x 16, sea green to turquoise, each a little tilted
d,v,ix,iy=grid_tiles(16,2,21); r=np.random.default_rng(5); s=N/16; y,x=np.mgrid[0:N,0:N].astype(np.float32)
tx,ty=r.uniform(-1,1,(16,16)),r.uniform(-1,1,(16,16)); tilt=((x%s)/s-.5)*tx[iy,ix]+((y%s)/s-.5)*ty[iy,ix]
gl=tn(22,30,3); joint=1-ss(1.0,2.6,d+1.4*(tn(23,60,2)-.5)); t=np.clip(v*.8+.25*(gl-.5)+.1,0,1)
col=ramp(t,[(0,'0f6f74'),(.35,'188e90'),(.65,'2fb3ab'),(.88,'7fd3c6'),(1,'d9efe4')]); col=mix(col,np.ones_like(col)*hexc('d8cbb0'),joint)
savemaps('SkyZellige',col,.55*tilt+ss(0,6,d)*.7+.10*gl-.5*joint,3.2,np.clip(.12+.12*gl+.6*joint,0,1))
# --- brushed bronze
a=tn(41,6,4); st=blur(tn(42,4,6,ax=.25,ay=24),.6); t=.75*a+.25*tn(43,150,2,ax=.1); col=ramp(t,[(0,'a5753c'),(.5,'bd8b4c'),(1,'d3a462')]); savemaps('SkyBronze',col,.25*st+.1*a,1.2,.30+.16*st); desc('SkyBronze',np.ones((N,N),np.float32))
# --- woven linen (tinted by the part's colour)
y,x=np.mgrid[0:N,0:N]; w=2*np.pi*64/N; p=(np.sin(x*w)*.5+.5)*((np.sign(np.sin(y*w/1))+1)/2)+(np.sin(y*w)*.5+.5)*(1-(np.sign(np.sin(y*w/1))+1)/2); th=tn(51,60,2,ax=.1); tv=tn(52,60,2,ay=.1)
t=np.clip(.55*p+.25*th+.25*tv,0,1).astype(np.float32); savemaps('SkyLinen',ramp(t,[(0,'c9c4ba'),(.6,'eeeae2'),(1,'ffffff')]),blur(t,.6),2.4,np.full((N,N),.88,np.float32))
# --- star mosaic for the ring round the fountain (tiles along the ring; 1024 x 1024 = two eight-pointed stars deep)
S=2048; img=np.zeros((S,S),np.uint8) # palette index
def poly(im,pts,c): cv2.fillPoly(im,[np.round(np.array(pts)*16).astype(np.int32)],int(c),cv2.LINE_8,4)
def star(cx,cy,R,rr,n,rot): return [(cx+(R if k%2==0 else rr)*np.cos(rot+k*np.pi/n),cy+(R if k%2==0 else rr)*np.sin(rot+k*np.pi/n)) for k in range(2*n)]
c=S//2; G=9
img[:]=1
for i in range(-1,4):
    for j in range(-1,4):
        cx,cy=i*c+c/2,j*c+c/2
        poly(img,star(cx,cy,c*.70,c*.38,4,0),2); poly(img,star(cx,cy,c*.70,c*.38,4,np.pi/4),2)
        poly(img,star(cx,cy,c*.47,c*.36,8,np.pi/8),6)
        poly(img,star(cx,cy,c*.44,c*.337,8,np.pi/8),3)
        poly(img,star(cx,cy,c*.30,c*.23,8,0),6); poly(img,star(cx,cy,c*.275,c*.21,8,0),4); poly(img,star(cx,cy,c*.13,c*.10,8,np.pi/8),5)
        X,Y=i*c,j*c
        poly(img,star(X,Y,c*.30,c*.145,4,np.pi/4),6); poly(img,star(X,Y,c*.27,c*.13,4,np.pi/4),7); poly(img,star(X,Y,c*.10,c*.075,8,0),5)
pal={1:'efe4cf',2:'1a7f86',3:'f6eedd',4:'0f5f6b',5:'d9a24a',6:'b98546',7:'c8643c'}
idx=img; e=(cv2.morphologyEx(idx,cv2.MORPH_GRADIENT,np.ones((3,3),np.uint8))>0).astype(np.uint8)*255
idx=cv2.resize(idx,(N,N),interpolation=cv2.INTER_NEAREST); col=np.zeros((N,N,3),np.float32); met=np.zeros((N,N),np.float32)
big=np.zeros((S,S,3),np.float32); bm=np.zeros((S,S),np.float32)
for k,hx in pal.items(): big[img==k]=hexc(hx); bm[img==k]=1. if k in(5,6) else 0.
col=cv2.resize(big,(N,N),interpolation=cv2.INTER_AREA); met=cv2.resize(bm,(N,N),interpolation=cv2.INTER_AREA); g=blur(cv2.resize(e,(N,N),interpolation=cv2.INTER_AREA).astype(np.float32)/255,.7)
# little tesserae inside every shape
d,v,ix,iy=grid_tiles(64,1,71); joint=(1-ss(.5,1.6,d))*(1-met); var=.86+.24*v+.08*(tn(72,5,4)-.5); col*=np.where(met>.5,1,var)[...,None]; col=mix(col,np.ones_like(col)*hexc('cdbf a4'.replace(' ','')),joint*.55); col*=(1-.35*g)[...,None]
savemaps('SkyMosaic',col,.4*(1-joint)-.5*g+.12*v,2.4,np.where(met>.5,.28,.26+.25*joint)); desc('SkyMosaic',met)
# --- soft cloud card (RGBA) 
y,x=np.mgrid[0:N,0:N].astype(np.float32); rr=np.hypot((x-N/2)/(N/2),(y-N/2)/(N/2)); f=tn(81,3,6,per=.55); f2=tn(82,7,5); al=np.clip(ss(0,.75,(1-rr)*1.25-(1-f)*.75)*(.55+.6*f2),0,1)*ss(1,.80,rr)
al=np.clip(ss(.0,.7,(1.25-rr)*1.3-(1-f)*1.0),0,1)*(1-ss(.72,.99,rr)); sh=.90+.10*f2
rgba=np.dstack([np.clip(sh*.99,0,1),np.clip(sh*.985,0,1),np.clip(sh,0,1),al*.92]); cv2.imwrite('out/SkyCloud.png',cv2.resize((rgba[...,[2,1,0,3]]*255).astype(np.uint8),(512,512),interpolation=cv2.INTER_AREA))
ims=[cv2.resize(cv2.imread(f'out/{n}_col.png'),(400,400),interpolation=cv2.INTER_AREA) for n in('SkyPlaster','SkyTravertine','SkyZellige','SkyBronze','SkyLinen','SkyMosaic')]
cl=cv2.imread('out/SkyCloud.png',-1); cl=cv2.resize(cl,(400,400)); a=cl[...,3:]/255.; ims.append((cl[...,:3]*a+np.array([200,140,80])*(1-a)).astype(np.uint8)); ims.append(np.zeros((400,400,3),np.uint8))
cv2.imwrite('out/prev.png',np.vstack([np.hstack(ims[:4]),np.hstack(ims[4:])]))
