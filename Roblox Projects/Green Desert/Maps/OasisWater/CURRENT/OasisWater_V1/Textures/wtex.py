from tex import *
def fft_noise(seed,sx,sy,p=1.0):
    """tileable noise: smooth over sx px across, sy px down"""
    r=np.random.default_rng(seed); k=np.fft.rfft2(r.standard_normal((N,N)).astype(np.float32))
    fy=np.fft.fftfreq(N)[:,None]; fx=np.fft.rfftfreq(N)[None]
    k*=np.exp(-2*np.pi**2*((fx*sx)**2+(fy*sy)**2)); o=np.fft.irfft2(k,(N,N)); o=(o-o.mean())/o.std(); return (np.clip(o/5+.5,0,1)).astype(np.float32)
def rgba(name,rgb,a,size):
    im=np.dstack([np.clip(rgb,0,1)[...,::-1],np.clip(a,0,1)]); im=cv2.resize((im*255).astype(np.uint8),size,interpolation=cv2.INTER_AREA); cv2.imwrite(f"out/{name}.png",im); return im
y,x=np.mgrid[0:N,0:N].astype(np.float32)
ex=np.minimum(x,N-1-x)/N     # beams do not repeat across: the sides thin out raggedly
def side(seed,w=.16,rag=.13):
    return ss(0,w,ex-rag*fft_noise(seed,20,60)*1.0+.05)
bend=(fft_noise(50,60,120)-.5)*70
# A: the body of the fall, deep blue between bright ribbons
a1,a2,a3=[warp(fft_noise(s,q,w),bend,0*bend) for s,q,w in((51,16,170),(52,6,110),(53,2.2,60))]
v=.5*a1+.33*a2+.17*a3; v=(v-v.min())/(v.max()-v.min())
body=ramp(v,[(0,'2f8fae'),(.38,'62bcd2'),(.6,'a9e2ec'),(.78,'e6fafd'),(1,'ffffff')])
A=(.62+.38*ss(.35,.75,v))*side(54,.12,.12)
i1=rgba("FallBody",body,A,(512,1024))
# B: loose white strands with gaps, falling faster
b1,b2,b3=[warp(fft_noise(s,q,w),bend*1.2,0*bend) for s,q,w in((61,9,90),(62,3.5,55),(63,1.6,26))]
s_=.45*b1+.35*b2+.2*b3; s_=(s_-s_.min())/(s_.max()-s_.min())
al=ss(.52,.70,s_)*(.55+.45*b2)*side(64,.10,.16)
i2=rgba("FallStrands",np.ones((N,N,3),np.float32)*np.array([.97,1,1],np.float32),al,(512,1024))
# C: churned foam (for the pool, the lip and the river's bank)
def worley(seed,n):
    r=np.random.default_rng(seed); p=r.uniform(0,N,(n,2)).astype(np.float32); d1=np.full((N,N),1e9,np.float32); d2=d1.copy()
    for px,py in p:
        dx=np.abs(x-px); dx=np.minimum(dx,N-dx); dy=np.abs(y-py); dy=np.minimum(dy,N-dy); d=np.sqrt(dx*dx+dy*dy); m=d<d1; d2=np.where(m,d1,np.minimum(d2,d)); d1=np.where(m,d,d1)
    return d1,d2
d1,d2=worley(71,150); wx,wy=(tn(72,8,4)-.5)*60,(tn(73,8,4)-.5)*60
cell=warp(d2-d1,wx,wy); lace=ss(17,3,cell); e1,e2=worley(74,520); lace2=ss(9,1.5,warp(e2-e1,wx*.6,wy*.6))
mask=tn(75,4,5); f=np.clip(lace*ss(.30,.6,mask)+lace2*.7*ss(.45,.75,mask)+ss(.68,.85,mask)*.8,0,1)
i3=rgba("FoamLace",np.ones((N,N,3),np.float32),f*.95,(512,512))
# D: a ring of foam, for ripples round a swimmer and the plunge pool
r_=np.sqrt((x-N/2)**2+(y-N/2)**2)/(N/2); ang=np.arctan2(y-N/2,x-N/2)
rag=(tn(81,6,4)-.5)*.16; rr=r_+rag*.6
ring=np.exp(-((rr-.78)/.045)**2)+.45*np.exp(-((rr-.60)/.035)**2)+.2*np.exp(-((rr-.42)/.03)**2)
ring*=(.55+.45*ss(.35,.65,tn(82,10,3)))*ss(1,.93,r_)
i4=rgba("RippleRing",np.ones((N,N,3),np.float32),ring*.9,(256,256))
# E: mist puff
m=ss(1,.05,r_+(tn(91,3,5)-.5)*.55)*(.45+.55*tn(92,4,5)); i5=rgba("MistPuff",np.ones((N,N,3),np.float32),m*.75,(256,256))
bg=lambda im,s=(256,512):(lambda q:(q[...,:3]*(q[...,3:]/255.)+np.array([90,110,60])*(1-q[...,3:]/255.)).astype(np.uint8))(cv2.resize(im,s).astype(np.float32))
cv2.imwrite("out/wprev.png",np.hstack([bg(i1),bg(i2),bg(i3,(512,512)),np.vstack([bg(i4,(256,256)),bg(i5,(256,256))])]))
