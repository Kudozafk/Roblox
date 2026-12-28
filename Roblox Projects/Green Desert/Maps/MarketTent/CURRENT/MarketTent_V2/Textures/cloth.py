from tex import *
def weave(k=1): 
    y,x=np.mgrid[0:N,0:N].astype(np.float32); return (.5+.25*np.sin(x*2*np.pi*170*k/N)+.25*np.sin(y*2*np.pi*170*k/N)).astype(np.float32)
y,x=np.mgrid[0:N,0:N].astype(np.float32); U,V=x/N,y/N
CREAM,TERRA,TEAL,GOLD,DARK=[hexc(h) for h in('ead9b4','b5502f','2f7f80','d9a441','5a2c1c')]
full=lambda c: np.ones((N,N,3),np.float32)*c
def age(col,seed,s=1):
    n=tn(seed,5,6); m=tn(seed+1,3,5); col=col*(1-.20*s*(n-.5)*2)[...,None]
    col=mix(col,col*.35+full(hexc('dcc08c'))*.65,ss(.55,.85,m)*.55*s); st=streaks(seed+2,14); return col*(1-.18*s*ss(.55,.9,st))[...,None]
def cloth_save(name,col,h): savemaps(name,col*(.93+.14*weave())[...,None],h+weave()*.03,5,np.full((N,N),.93,np.float32))
# roof: broad stripes from ridge to eave, embroidered hem, seams and a few patches
def roof():
    w=(tn(101,4,4)-.5)*.012; s=np.mod((U+w)*11,1); k=np.floor((U+w)*11)
    col=full(CREAM); stripe=ss(.0,.012,s)*ss(1,.988,s); col=np.where((np.mod(k,2)==0)[...,None],full(TERRA),col)
    thin=np.exp(-((s-.5)/.030)**2)*(np.mod(k,2)==1); col=mix(col,full(TEAL),thin*.95)
    thin2=(np.exp(-((s-.41)/.010)**2)+np.exp(-((s-.59)/.010)**2))*(np.mod(k,2)==1); col=mix(col,full(GOLD),np.clip(thin2,0,1)*.9)
    e=np.minimum(np.minimum(U,1-U),np.minimum(V,1-V)); a=np.where(np.minimum(U,1-U)<np.minimum(V,1-V),V,U)
    hem=ss(.052,.049,e); col=mix(col,full(DARK),hem); d=np.abs(np.mod(a*40,1)-.5)+np.abs(e-.026)/.05; col=mix(col,full(GOLD),hem*ss(.42,.38,d)); col=mix(col,full(TEAL),hem*ss(.20,.16,d)); col=mix(col,full(GOLD),np.exp(-((e-.052)/.0035)**2)+np.exp(-((e-.004)/.004)**2))
    r=np.random.default_rng(3); h=np.zeros((N,N),np.float32)-(1-stripe)*.25
    for _ in range(7):
        cx,cy,sx,sy=r.uniform(.12,.88),r.uniform(.12,.88),r.uniform(.02,.045),r.uniform(.02,.04); q=np.maximum(np.abs(U-cx+(V-cy)*.12)/sx,np.abs(V-cy)/sy); m=ss(1.02,.98,q); c=[hexc('c98f55'),hexc('a4643c'),CREAM*.9][r.integers(3)]
        col=mix(col,full(c),m); st=ss(.10,.05,np.abs(q-.88))*(np.mod((U+V)*180,1)<.55); col=mix(col,full(DARK),st*.8); h=np.where(m>.5,h+.25,h)
    h+=tn(105,6,4)*.5; col=age(col,110); cloth_save("TentRoof",col,h)
def wall():
    s=np.mod(U*8,1); fold=.5+.5*np.sin((U+.01*tn(121,3,3))*2*np.pi*16); col=full(hexc('e6d3a8')); 
    for c,a,b,cc in((.80,.012,0,TERRA),(.84,.018,0,TEAL),(.88,.012,0,TERRA),(.10,.010,0,TERRA),(.13,.010,0,GOLD)): col=mix(col,full(cc),ss(a+.003,a,np.abs(V-c)))
    b=np.abs(V-.93)/.028; d=np.abs(np.mod(U*24,1)-.5)*1.6+b*.6; col=mix(col,full(TERRA),ss(1.05,.98,b)); col=mix(col,full(GOLD),ss(.62,.56,d)*ss(1.05,.98,b)); col=mix(col,full(DARK),ss(.34,.28,d))
    m=np.abs(np.mod(U*6,1)-.5)*1.5+np.abs(V-.46)/.16; col=mix(col,full(TERRA),ss(.50,.48,m)*ss(.40,.42,m)); col=mix(col,full(TEAL),ss(.26,.24,m)); col=mix(col,full(GOLD),ss(.12,.10,m))
    col=age(col,130,1.1); dust=ss(.80,1.0,V+(tn(133,6,4)-.5)*.2); col=mix(col,full(hexc('d3a868')),dust*.55); cloth_save("TentWall",col,tn(134,5,4)*.4)
def kilim():
    col=full(hexc('8f3524')); gx,gy=U,V; e=np.minimum(np.minimum(U*1.0,1-U),np.minimum(V,1-V)); z=np.minimum(np.minimum(U,1-U),np.minimum(V,1-V)); a=np.where(np.minimum(U,1-U)<np.minimum(V,1-V),V,U)
    q=64.; fu,fv=np.floor(U*q*2)/q/2,np.floor(V*q*2)/q/2      # stepped, as woven
    def dia(cx,cy,rx,ry): return np.abs(fu-cx)/rx+np.abs(fv-cy)/ry
    for cy in(.24,.5,.76):
        for cx in(.27,.5,.73):
            D=dia(cx,cy,.115,.13)
            for r_,c in((1,DARK),(.88,GOLD),(.74,TEAL),(.55,CREAM),(.36,TERRA),(.18,DARK)): col=np.where((D<r_)[...,None],full(c),col)
    for cy in(.37,.63):
        for cx in(.385,.615):
            D=dia(cx,cy,.05,.055)
            for r_,c in((1,GOLD),(.65,DARK),(.35,CREAM)): col=np.where((D<r_)[...,None],full(c),col)
    for lo,hi,c in((0,.012,DARK),(.012,.022,GOLD),(.022,.085,CREAM),(.085,.095,GOLD),(.095,.112,DARK)): col=np.where(((z>=lo)&(z<hi))[...,None],full(c),col)
    t=np.abs(np.mod(np.floor(a*q*4)/q/4*20,1)-.5)*2; bz=(z-.022)/.063; tri=(bz>0)&(bz<1)&(bz<t); col=np.where(tri[...,None],full(TERRA),col); tri2=(bz>0)&(bz<1)&(bz<t-.45); col=np.where(tri2[...,None],full(TEAL),col)
    col=age(col,150,1.0); cloth_save("Kilim",col,tn(152,20,3)*.25)
roof(); wall(); kilim()
cv2.imwrite("out/cprev.png",np.hstack([cv2.resize(cv2.imread(f"out/{n}_col.png"),(512,512)) for n in("TentRoof","TentWall","Kilim")]))
