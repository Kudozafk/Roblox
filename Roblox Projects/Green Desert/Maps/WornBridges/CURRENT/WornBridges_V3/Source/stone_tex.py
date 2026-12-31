import sys,numpy as np; from PIL import Image; import scipy.ndimage as N
T=sys.argv[1]; rng=np.random.default_rng(11)
base=np.asarray(Image.open(T+'/AncientStone_col.png').convert('RGB')).astype(np.float32)/255
def noise(h,w,cells,oct=4): # tileable value noise -1..1; cells = features across the width
    out=np.zeros((h,w),np.float32); amp=1; tot=0
    for o in range(oct):
        cx=cells*2**o; cy=max(1,round(cells*h/w))*2**o; g=rng.uniform(-1,1,(cy,cx)); gg=np.pad(g,((3,4),(3,4)),mode='wrap')
        y=(np.arange(h)+.5)/h*cy-.5+3; x=(np.arange(w)+.5)/w*cx-.5+3; out+=amp*N.map_coordinates(gg,np.meshgrid(y,x,indexing='ij'),order=3,mode='nearest').astype(np.float32); tot+=amp; amp*=.5
    return out/tot*1.6
def make(w,h,ppsX,ppsY,rows,wid,joint,wob,name,dirt=.5):
    # rows: course heights in studs (sum = h/ppsY). wid: range of stone lengths in studs. All of it tiles.
    W,H=w/ppsX,h/ppsY; yy,xx=np.meshgrid((np.arange(h)+.5)/ppsY,(np.arange(w)+.5)/ppsX,indexing='ij'); yy=yy.astype(np.float32); xx=xx.astype(np.float32)
    wx=xx+wob*noise(h,w,int(W*.9),3); wy=yy+wob*noise(h,w,int(W*.9),3)
    d=np.full((h,w),9,np.float32); idm=np.zeros((h,w),np.int32); y0=0; k=0; E=np.cumsum([0]+list(rows))
    for r,rh in enumerate(rows):
        m=(np.mod(wy,H)>=E[r])&(np.mod(wy,H)<E[r+1]); cuts=[rng.uniform(0,2)]
        n=max(2,round(W/np.mean(wid))); ls=rng.uniform(*wid,n); ls*=W/ls.sum(); c=cuts[0]+np.cumsum(np.r_[0,ls[:-1]])
        X=np.mod(wx-c[0],W); cc=np.r_[0,np.cumsum(ls)]; j=np.clip(np.searchsorted(cc,X,side='right')-1,0,n-1); dx=np.minimum(X-cc[j],cc[j+1]-X); Y=np.mod(wy,H); dy=np.minimum(Y-E[r],E[r+1]-Y)
        rr=.35; a=np.maximum(rr-dx,0); b=np.maximum(rr-dy,0); dd=np.where((dx<rr)&(dy<rr),rr-np.hypot(a,b),np.minimum(dx,dy)); d[m]=dd[m]; idm[m]=(k+j)[m]; k+=n
    # each stone shows its own patch of the old stone, a touch lighter or darker
    ox,oy=rng.integers(0,1024,k),rng.integers(0,1024,k); fl=rng.integers(0,2,k)*2-1; sc=85.3
    u=(xx*sc*fl[idm]+ox[idm]); v=(yy*sc+oy[idm]); u8=np.mod(u,1024); v8=np.mod(v,1024)
    soft=np.stack([N.gaussian_filter(base[...,c],.8,mode='wrap') for c in range(3)],-1); mean=soft.mean((0,1)); low=np.stack([N.gaussian_filter(base[...,c],55,mode='wrap') for c in range(3)],-1); soft=mean+(soft-low)*.8+(low-mean)*.22 # the stains go, the grain stays
    col=np.stack([N.map_coordinates(soft[...,c],[v8,u8],order=1,mode='grid-wrap') for c in range(3)],-1)
    tone=1+rng.uniform(-.028,.028,k); warm=rng.uniform(-.012,.012,k); col*=tone[idm][...,None]; col[...,0]*=1+warm[idm]; col[...,2]*=1-warm[idm]
    big=noise(h,w,max(2,int(W*.2)),4); col*=1+.075*big[...,None]; hue=noise(h,w,max(2,int(W*.16)),3); col[...,0]*=1+.03*hue; col[...,2]*=1-.05*hue # stains that run on over many stones
    # joints: narrow, sand-filled, fading in and out, never black
    j=joint*(1+.5*noise(h,w,int(W*1.5),3)); s=1-np.clip(d/np.maximum(j,.03),0,1); s=s*s*(3-2*s); fade=np.clip(.62+.5*noise(h,w,max(2,int(W*.25)),3),.18,1)
    J=np.array([.60,.44,.27],np.float32); a=(s*fade*.62)[...,None]; col=col*(1-a)+J*a
    rim=np.exp(-((d-joint*1.5)/(joint*.7))**2)*.045*fade; col*=1+rim[...,None]
    # drifted sand lies over it all and hides some joints altogether
    sd=np.clip((noise(h,w,max(2,int(W*.22)),5)-.05)*1.4,0,1)*dirt; S=np.array([.90,.74,.50],np.float32)*(1+.03*noise(h,w,int(W*6),2))[...,None]; col=col*(1-sd[...,None])+S*sd[...,None]
    Image.fromarray((np.clip(col,0,1)*255).astype(np.uint8)).save(name+'.png'); print(name,col.mean((0,1)),k)
# the deck: 4 slabs x 4 slabs; the parapets: 4 pieces long
make(2048,2048,2048/28.16,2048/32.16,[3.3,2.9,3.6,3.0,3.4,2.8,3.5,3.1,3.4,3.16],(3.0,5.2),.15,.10,'BridgePaving')
make(2048,512,2048/32.08,512/6.4,[1.7,1.5,1.7,1.5],(2.4,4.4),.12,.07,'BridgeWall',.3)
p=Image.open('BridgePaving.png').resize((700,800)); q=Image.open('BridgeWall.png').resize((700,140)); c=Image.new('RGB',(1500,800)); c.paste(p,(0,0)); c.paste(q,(750,0)); c.paste(q.resize((700,140)),(750,150)); c.paste(Image.open('BridgePaving.png').crop((0,0,700,480)),(750,310)); c.save('prev.png')
