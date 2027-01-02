import numpy as np, cv2
N=1024; rng=np.random.default_rng(7)
R=N*0.25                       # disc radius: the rest is glow
yy,xx=np.mgrid[0:N,0:N].astype(np.float32); x=(xx-N/2+.5)/R; y=(yy-N/2+.5)/R
r=np.sqrt(x*x+y*y); z=np.sqrt(np.clip(1-r*r,0,1))
def noise(f,seed,o=5):
    g=np.random.default_rng(seed); out=np.zeros((N,N),np.float32); a=1
    for i in range(o):
        n=int(f*2**i)+3; out+=a*cv2.resize(g.standard_normal((n,n)).astype(np.float32),(N,N),interpolation=cv2.INTER_CUBIC); a*=.5
    return out/out.std()
H=np.zeros((N,N),np.float32); ray=np.zeros((N,N),np.float32)
# maria: big soft dark seas
sea=np.zeros((N,N),np.float32)
for cx,cy,s in [(-.38,-.36,.34),(-.05,-.42,.24),(.25,-.25,.26),(.42,-.02,.22),(-.52,.05,.26),(-.2,.02,.2),(.62,-.32,.15),(-.3,.38,.17)]:
    sea=np.maximum(sea,np.clip(1.25-np.hypot(x-cx,y-cy)/s+0.16*noise(9,3),0,1))
sea=cv2.GaussianBlur(np.clip(sea*1.6,0,1),(0,0),3)
# craters
C=[(.12,.62,.13,1),(-.12,.2,.075,1),(.5,.38,.1,1),(-.55,.5,.09,1),(.3,.2,.06,1),(-.62,-.12,.05,1),(.05,-.1,.045,1),(.68,.12,.06,1)]
for _ in range(170):
    a=rng.uniform(0,6.283); d=np.sqrt(rng.uniform(0,.92)); C.append((d*np.cos(a),d*np.sin(a),.012+.05*rng.power(.35)*rng.random(),.8))
for cx,cy,s,k in C:
    f=np.sqrt(max(.15,1-cx*cx-cy*cy)); q=np.hypot(cx,cy)+1e-6; ux,uy=cx/q,cy/q
    dx,dy=x-cx,y-cy; rad=(dx*ux+dy*uy)/f; tan=-dx*uy+dy*ux
    d=np.hypot(rad,tan)/s
    bowl=np.where(d<1.1,-.42*(1-np.clip((d-.55)/.5,0,1)**2*(3-2*np.clip((d-.55)/.5,0,1))),0); rim=np.exp(-((d-1.12)/.24)**2)*.17
    H+=k*s*(bowl+rim)
for cx,cy,s in [(.12,.62,.13),(-.62,-.12,.05)]:
    dx,dy=x-cx,y-cy; d=np.hypot(dx,dy); an=np.arctan2(dy,dx)
    st=np.clip(np.sin(an*9+1.3)*.5+np.sin(an*23)*.5,0,1)**1.5
    ray+=st*np.exp(-d/(s*3.2))*(d>s)*.8
H=cv2.GaussianBlur(H,(0,0),1.3)+.004*noise(24,5)*(1-.6*sea)
gx=cv2.Sobel(H,cv2.CV_32F,1,0)/8*R; gy=cv2.Sobel(H,cv2.CV_32F,0,1)/8*R
nx,ny,nz=x-gx*.9,y-gy*.9,z+.35; l=np.sqrt(nx*nx+ny*ny+nz*nz)
Lx,Ly,Lz=-.42,-.42,.80
sh=np.clip((nx*Lx+ny*Ly+nz*Lz)/l,0,1)
alb=.86-.36*sea+.05*noise(14,9)*.6+.16*ray
v=np.clip(alb*(.30+.86*sh**.8),0,1)
hi=np.array([255,248,226],np.float32); lo=np.array([112,128,178],np.float32)
disc=(lo*(1-v[...,None])+hi*v[...,None])*np.clip(.42+.72*v,0,1)[...,None]
rim=np.clip((r-.8)/.2,0,1)[...,None]**2; disc=disc*(1-.45*rim)+np.array([196,212,255],np.float32)*.45*rim
m=np.clip((1.0-r)*R/1.6+.5,0,1)[...,None]
# glow: tight bright corona, then a wide blue halo, zero at the edge
e=np.clip(1-(r-1)/1.0,0,1); out=np.clip(r-1,0,None)
g=(.55*np.exp(-out/.07)+.34*np.exp(-out/.33))*e*e
halo=g[...,None]*np.array([176,200,255],np.float32)
rgb=np.clip(disc*m+halo*(1-m),0,255)
al=np.clip(m[...,0]+g*(1-m[...,0]),0,1)
cv2.imwrite('add.png',rgb[...,::-1].astype(np.uint8))               # black = nothing (additive)
gl=np.array([176,200,255],np.float32); st=disc*m+gl*(1-m)
cv2.imwrite('Moon.png',np.dstack([np.clip(st,0,255)[...,::-1],al*255]).astype(np.uint8))
sky=np.full((N,N,3),(24,12,8),np.float32); comp=sky*(1-al[...,None])+np.clip(st,0,255)[...,::-1]*al[...,None]
cv2.imwrite('prev.png',comp.astype(np.uint8))
