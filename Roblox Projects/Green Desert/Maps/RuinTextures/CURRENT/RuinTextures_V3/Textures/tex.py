import numpy as np, cv2, sys
N=1024
def tn(seed,cells,oct=5,per=.55,ax=1.0,ay=1.0):
    """tileable fbm, 0..1. ax/ay: stretch (integers of cells multiply)"""
    r=np.random.default_rng(seed); out=np.zeros((N,N),np.float32); a=1; tot=0
    for o in range(oct):
        cx,cy=int(cells*ax*2**o),int(cells*ay*2**o)
        cx,cy=max(cx,1),max(cy,1)
        if cx>N//2 or cy>N//2: break
        g=r.random((cy,cx),np.float32); g=np.pad(g,2,mode='wrap')
        big=cv2.resize(g,None,fx=N/cx,fy=N/cy,interpolation=cv2.INTER_CUBIC)
        px,py=int(round(2*N/cx)),int(round(2*N/cy))
        big=big[py:py+N,px:px+N]
        if big.shape!=(N,N): big=cv2.resize(big,(N,N))
        out+=a*big; tot+=a; a*=per
    out/=tot; return np.clip((out-.5)*1.9+.5,0,1)
def blur(a,s): 
    p=int(s*3)+1; b=np.pad(a,p,mode='wrap'); return cv2.GaussianBlur(b,(0,0),s)[p:-p,p:-p]
def warp(img,dx,dy):
    y,x=np.mgrid[0:N,0:N].astype(np.float32)
    P=64; im=np.pad(img,P,mode='wrap')
    return cv2.remap(im.astype(np.float32),np.mod(x+dx,N)+P,np.mod(y+dy,N)+P,cv2.INTER_LINEAR)
def streaks(seed,cells):
    r=np.random.default_rng(seed); a=tn(seed,cells,4,ax=1,ay=1); k=np.fft.rfft(a,axis=0); f=np.arange(k.shape[0]); k*=np.exp(-(f/2.2)**2)[:,None]; o=np.fft.irfft(k,N,axis=0); o=(o-o.min())/(o.max()-o.min()); return o.astype(np.float32)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def cracks(seed,n,length,width,branch=.35,drift=(0,0)):
    r=np.random.default_rng(seed); m=np.zeros((N*3,N*3),np.uint8)
    def walk(x,y,a,L,w):
        a0=a; T=L; W=w
        while L>0 and w>.4:
            s=r.uniform(9,30); a=a0+r.normal(0,.55); a0+=r.normal(0,.09); nx,ny=x+np.cos(a)*s,y+np.sin(a)*s
            cv2.line(m,(int(x*8),int(y*8)),(int(nx*8),int(ny*8)),255,max(1,int(round(w))),cv2.LINE_AA,3)
            if r.random()<.06*branch*4: walk(nx,ny,a+r.choice([-1,1])*r.uniform(.5,1.1),L*.45,w*.7)
            x,y=nx,ny; L-=s; w=W*max(L/T,.12)
    for _ in range(n): walk(N+r.uniform(0,N),N+r.uniform(0,N),r.uniform(0,6.28),r.uniform(.4,1)*length,r.uniform(.5,1)*width)
    out=np.zeros((N,N),np.float32)
    for i in range(3):
        for j in range(3): out=np.maximum(out,m[i*N:(i+1)*N,j*N:(j+1)*N]/255.)
    return out
def normal(h,k):
    hx=np.roll(h,-1,1)-np.roll(h,1,1); hy=np.roll(h,-1,0)-np.roll(h,1,0)
    n=np.dstack([-hx*k,hy*k,np.ones_like(h)]); n/=np.linalg.norm(n,axis=2,keepdims=True)
    return ((n*.5+.5)*255).astype(np.uint8)
def hexc(h): return np.array([int(h[i:i+2],16) for i in (0,2,4)],np.float32)/255
def ramp(t,stops):
    t=np.clip(t,0,1); xs=[s[0] for s in stops]; c=[hexc(s[1]) for s in stops]
    return np.dstack([np.interp(t,xs,[k[i] for k in c]) for i in range(3)]).astype(np.float32)
def mix(a,b,m): return a*(1-m[...,None])+b*m[...,None]
def save(name,rgb): cv2.imwrite(f"out/{name}.png",(np.clip(rgb,0,1)*255).astype(np.uint8)[...,::-1])
def savemaps(name,col,h,k,rough):
    save(name+"_col",col); cv2.imwrite(f"out/{name}_nrm.png",normal(h,k)[...,::-1]); cv2.imwrite(f"out/{name}_rgh.png",(np.clip(rough,0,1)*255).astype(np.uint8))
def blocks(seed,rows,wmin,wmax):
    """distance to the block edge (px) and a random id per block"""
    r=np.random.default_rng(seed); edge=np.zeros((N,N),np.float32); idv=np.zeros((N,N),np.float32); idw=np.zeros((N,N),np.float32); topd=np.zeros((N,N),np.float32)
    hs=r.uniform(.82,1.2,rows); hs=hs/hs.sum()*N; y=0; ys,xs=np.mgrid[0:N,0:N].astype(np.float32)
    for i in range(rows):
        y1=y+hs[i]; cuts=[]; t=0
        while t<N: w=r.uniform(wmin,wmax); cuts.append(w); t+=w
        cuts=np.array(cuts); cuts*=N/cuts.sum(); off=r.uniform(0,N); x=off
        rowm=(ys>=y)&(ys<y1)
        for w in cuts:
            u=np.mod(xs-x,N); m=rowm&(u<w)
            e=np.minimum(np.minimum(u,w-u),np.minimum(ys-y,y1-ys)); edge[m]=e[m]; idv[m]=r.random(); idw[m]=r.random(); topd[m]=(y1-ys)[m]
            x+=w
        y=y1
    return edge,idv,idw,topd
def stone_blocks():
    dx=(tn(1,7,4)-.5)*34; dy=(tn(2,7,4)-.5)*30
    e,i1,i2,td=blocks(5,7,150,330)
    e=warp(e,dx,dy); y,x=np.mgrid[0:N,0:N].astype(np.float32); near=lambda a: cv2.remap(np.pad(a,64,mode='wrap'),np.mod(x+dx,N)+64,np.mod(y+dy,N)+64,cv2.INTER_NEAREST)
    i1,i2=near(i1),near(i2)
    n1,n2,n3,n4=tn(3,5,6),tn(4,18,5),tn(6,48,3),tn(7,3,4)
    wear=e+ (n2-.5)*17+(n1-.5)*9
    body=ss(2,20,wear)                       # rounded, chewed edges
    chip=ss(.62,.70,tn(8,11,5))*ss(60,10,e)  # bites out of the edges
    broken=(i2>.86).astype(np.float32); broken=blur(broken,3)*ss(.35,.6,n1+.15)
    cr=cracks(11,6,520,4.2); cr=np.clip(blur(cr,.8)*1.5,0,1); fine=np.clip(cracks(12,22,230,1.8),0,1)*.8
    pits=ss(.70,.80,tn(9,60,2))*ss(.45,.65,n2)
    h=body*.80+(i1-.5)*.16*body+n1*.16+n2*.10+n3*.035-chip*.28-broken*.34-cr*.36-fine*.12-pits*.12
    h=blur(h,.7)
    t=.52+(i1-.5)*.34+(n1-.5)*.55+(n3-.5)*.14
    col=ramp(t,[(0,'8a5a33'),(.3,'b98a52'),(.55,'d9b57c'),(.8,'ecd3a0'),(1,'f6e6c0')])
    rust=ss(.55,.78,n4)*.55*ss(.2,.7,n1); col=mix(col,ramp(n1,[(0,'8f4a22'),(1,'cf8a4c')]),rust)
    streak=ss(.52,.85,streaks(13,24))*ss(.35,.75,tn(14,4,3)); col*= (1-.30*streak)[...,None]
    col=mix(col,hexc('e9d3a4')*np.ones((N,N,3),np.float32),np.clip(chip*.55+broken*.35,0,1)*ss(.3,.7,n3))  # fresh break is paler
    cav=np.clip(blur(h,7)-h,0,.4)/.4; col*=(1-.62*ss(.03,.42,cav))[...,None]
    edgeL=np.clip(h-blur(h,4),0,.15)/.15; col=np.clip(col*(1+.22*edgeL)[...,None],0,1)
    joint=1-body; sand=joint*ss(.55,.72,tn(15,6,4)); col=mix(col,ramp(n3,[(0,'c08a4e'),(1,'e6bd80')]),sand*.85); h=h+sand*.28; col*=(1-.45*ss(.25,.9,joint)*(1-sand))[...,None]
    col*= (1-.45*np.clip(cr*1.1+fine*.5,0,1))[...,None]
    savemaps("AncientBlocks",col,h,7.5,.80+.16*n2)
    sh=np.clip(col**1.12*np.array([.66,.60,.56],np.float32),0,1); save("AncientBlocksShade_col",sh)
def stone_plain():
    n1,n2,n3,n4=tn(21,4,6),tn(22,14,5),tn(23,50,3),tn(24,3,4)
    flake=ss(.50,.535,warp(tn(25,5,5),(n2-.5)*20,(n1-.5)*20)); cr=np.clip(blur(cracks(26,5,560,3.8),.8)*1.5,0,1); fine=cracks(27,16,240,1.7)*.8
    pits=ss(.66,.78,tn(28,44,2))*ss(.45,.6,n2); big=ss(.74,.80,tn(29,16,3))
    h=blur(n1*.22+n2*.16+n3*.05-flake*.16-cr*.34-fine*.10-pits*.18-big*.22,.7)
    t=.62+(n1-.5)*.55+(n3-.5)*.14-flake*.12
    col=ramp(t,[(0,'94683f'),(.3,'c09560'),(.55,'dfc08a'),(.8,'f0dbae'),(1,'faeccb')])
    col=mix(col,ramp(n2,[(0,'9a5328'),(1,'d59458')]),ss(.58,.8,n4)*.45)
    streak=ss(.5,.85,streaks(30,22))*ss(.4,.75,tn(31,4,3)); col*=(1-.26*streak)[...,None]
    cav=np.clip(blur(h,6)-h,0,.3)/.3; col*=(1-.60*ss(.03,.45,cav))[...,None]
    ed=np.clip(h-blur(h,4),0,.12)/.12; col=np.clip(col*(1+.2*ed)[...,None],0,1); col*=(1-.4*np.clip(cr+fine*.4,0,1))[...,None]
    savemaps("AncientStone",col,h,7,.80+.16*n2)
def wood(name,vertical):
    # grain runs along x here
    n1=tn(41,3,5,ax=.35,ay=3); g=tn(42,7,5,.7,ax=.3,ay=9); g2=tn(43,20,3,.6,ax=.12,ay=8); n4=tn(44,4,4); n3=tn(45,40,3)
    w=(tn(46,4,3,ax=.7)-.5)*46; g=warp(g,0*w,w); g2=warp(g2,0*w,w)
    r=np.random.default_rng(4); y,x=np.mgrid[0:N,0:N].astype(np.float32); kn=np.zeros((N,N),np.float32); ring=np.zeros((N,N),np.float32)
    for _ in range(5):
        cx,cy=r.uniform(0,N,2); dx=np.mod(x-cx+N/2,N)-N/2; dy=np.mod(y-cy+N/2,N)-N/2; s=r.uniform(12,22); d=np.sqrt((dx/1.7)**2+dy**2)/s+(n3-.5)*.3
        kn=np.maximum(kn,ss(1,.6,d)); ring=np.maximum(ring,ss(2.6,1,d)*(.5+.5*np.sin(d*9)))
    sp=np.zeros((N,N),np.float32)
    for k in range(30):   # long splits along the grain
        x0,y0,L=r.uniform(0,N),r.uniform(0,N),r.uniform(120,620); pts=[]; yy=y0
        for q in range(12): yy+=r.normal(0,1.6); pts.append((x0+L*q/11,yy))
        wd=r.uniform(1,5.2)
        for ox in(-N,0,N):
            for oy in(-N,0,N):
                m=np.zeros((N,N),np.uint8)
                for q in range(11): 
                    ww=max(1,int(round(wd*np.sin(np.pi*(q+.5)/11)))); cv2.line(m,(int((pts[q][0]+ox)*8),int((pts[q][1]+oy)*8)),(int((pts[q+1][0]+ox)*8),int((pts[q+1][1]+oy)*8)),255,ww,cv2.LINE_AA,3)
                sp=np.maximum(sp,m/255.)
    h=blur(g*.30+g2*.22+n1*.14+n3*.04-sp*.55-kn*.12+ring*.08,.6)
    t=.50+(g-.5)*.55+(g2-.5)*.40+(n4-.5)*.45
    col=ramp(t,[(0,'3b2618'),(.28,'6a4a30'),(.55,'94714c'),(.8,'b99a72'),(1,'d6c09a')])
    grey=ss(.42,.72,tn(47,3,4)); col=mix(col,ramp(t,[(0,'4a4038'),(.5,'9a8c78'),(1,'cfc3ab')]),grey*.6)   # sun bleached
    col=mix(col,hexc('d9b47c')*np.ones((N,N,3),np.float32),ss(.62,.8,tn(48,8,4))*.35)                       # dust
    col*=(1-.72*np.clip(sp*1.2,0,1))[...,None]; col*=(1-.5*kn)[...,None]; cav=np.clip(blur(h,5)-h,0,.25)/.25; col*=(1-.45*cav)[...,None]
    R=.82+.12*g
    if vertical: col,h,R=[np.ascontiguousarray(np.rot90(a)) for a in(col,h,R)]
    savemaps(name,col,h,6.5,R)
if __name__=="__main__":
    stone_blocks(); stone_plain(); wood("WornWood",False)
    ims=[cv2.resize(cv2.imread(f"out/{n}_col.png"),(512,512)) for n in("AncientBlocks","AncientStone","WornWood")]
    cv2.imwrite("out/prev.png",np.vstack([np.hstack(ims),np.hstack([cv2.resize(cv2.imread(f"out/{n}_nrm.png"),(512,512)) for n in("AncientBlocks","AncientStone","WornWood")])]))
