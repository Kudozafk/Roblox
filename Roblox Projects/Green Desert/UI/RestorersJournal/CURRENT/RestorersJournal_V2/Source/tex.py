# Restorer's Journal: painted textures (numpy) for the weathered book. All noise is seeded.
import numpy as np, scipy.ndimage as N
from PIL import Image,ImageDraw,ImageFont,ImageFilter
R=np.random.default_rng(11)
def noise(h,w,cell,oct=5,p=.5,seed=0):
    r=np.random.default_rng(seed); o=np.zeros((h,w)); a=1;t=0
    for i in range(oct):
        c=max(2,cell/2**i); gh,gw=int(h/c)+4,int(w/c)+4; g=r.random((gh,gw)); y=np.linspace(1,1+h/c,h); x=np.linspace(1,1+w/c,w); o+=a*N.map_coordinates(g,np.meshgrid(y,x,indexing='ij'),order=3,mode='reflect'); t+=a; a*=p
    o/=t; return (o-o.min())/(o.max()-o.min())
def mix(a,b,t): t=np.clip(t,0,1)[...,None]; return a*(1-t)+b*t
hx=lambda s:np.array([int(s[i:i+2],16) for i in(0,2,4)],float)
def page(side,S=1400,seed=1):
    h=w=S; Y,X=np.mgrid[0:h,0:w]/S; n1=noise(h,w,420,5,.55,seed); n2=noise(h,w,60,5,.6,seed+1); n3=noise(h,w,7,2,.6,seed+2); fib=N.gaussian_filter(np.random.default_rng(seed+3).random((h,w)),(.7,9)); fib=(fib-fib.mean())/fib.std()
    c=mix(np.broadcast_to(hx('f7e4b6'),(h,w,3)),hx('e6c78a'),(n1-.42)*1.9); c=mix(c,hx('fdf2d2'),(n2-.58)*1.8); c+=fib[...,None]*1.7+(n3-.5)[...,None]*8
    e=np.minimum(np.minimum(Y,1-Y),(1-X) if side=='R' else X)       # distance from the three outer edges
    ed=e+.05*(n1-.5)+.045*(n2-.5); c=mix(c,hx('b07b3c'),1-ed/.085); c=mix(c,hx('7c4c20'),(1-ed/.034)*.95); c=mix(c,hx('4a2a12'),(1-ed/.010)*.6)
    ht=n2*.5+n1*.6
    rr=np.random.default_rng(seed+9)
    for k in range(3):                                                # water and tea stains: a dark tide line round a pale middle
        cx,cy=rr.uniform(.05,.95),rr.choice([rr.uniform(.0,.08),rr.uniform(.9,1.0)]); rad=rr.uniform(.06,.17); d=np.hypot(X-cx,Y-cy)*(1+.55*(n1-.5)+.25*(n2-.5))/rad; ring=np.exp(-((d-1)/.045)**2)*(.35+.65*n2); c=mix(c,hx('9a6a34'),ring*.55); c=mix(c,hx('c4965a'),np.clip(1-d,0,1)**.5*.30*(d<1))
    sp=np.zeros((h,w))
    for k in range(150): x,y,r=rr.integers(0,w),rr.integers(0,h),rr.choice([1,1,2,2,3,5]); sp[max(0,y-r):y+r,max(0,x-r):x+r]=rr.uniform(.2,.75)
    c=mix(c,hx('84562a'),N.gaussian_filter(sp,1.3)*.9)                # foxing
    im=Image.new('L',(w,h),0); d=ImageDraw.Draw(im)                  # creases: folded once in four, and crumpled at the corners
    def crease(p,q,j=5,wd=2):
        m=26; pts=[(p[0]+(q[0]-p[0])*i/m+rr.normal(0,j),p[1]+(q[1]-p[1])*i/m+rr.normal(0,j)) for i in range(m+1)]; d.line(pts,fill=255,width=wd)
    crease((0,h*.52),(w,h*.505),2.0,3)
    for k in range(9): a=rr.choice([0,1]); x=rr.uniform(0,w); y=0 if a else h; crease((x,y),(x+rr.uniform(-.25,.25)*w,y+(1 if a else -1)*rr.uniform(.08,.26)*h),3,2)
    cr=N.gaussian_filter(np.asarray(im)/255.,1.0); c=mix(c,hx('8f6330'),cr*.62); c=mix(c,hx('fff3cf'),np.roll(N.gaussian_filter(np.asarray(im)/255.,1.3),(3,2),(0,1))*.55); ht-=cr*.5
    ink=Image.new('L',(w*2,h*2),0); d=ImageDraw.Draw(ink); f=ImageFont.truetype
    def wob(pts,wd=5,a=255): d.line([(x*2*w+rr.normal(0,1.6),y*2*h+rr.normal(0,1.6)) for x,y in pts],fill=a,width=wd,joint='curve')
    def circ(cx,cy,r,wd=4,a=255,n=60): wob([(cx+r*np.cos(t),cy+r*np.sin(t)) for t in np.linspace(0,2*np.pi,n)],wd,a)
    if side=='L':                                                    # a compass rose drawn faintly in the lower half, and dunes at the foot
        cx,cy=.76,.70
        circ(cx,cy,.150,5);circ(cx,cy,.138,3);circ(cx,cy,.05,3)
        for k in range(16):
            t=k*np.pi/8; r=.19 if k%4==0 else .132 if k%2==0 else .10; b=.028; q=t+np.pi/2; tip=(cx+r*np.sin(t),cy-r*np.cos(t)); l=(cx+b*np.sin(t+.8),cy-b*np.cos(t+.8)); rgt=(cx+b*np.sin(t-.8),cy-b*np.cos(t-.8)); wob([l,tip,rgt],4)
            if k%2==0: d.polygon([(p[0]*2*w,p[1]*2*h) for p in(tip,l,(cx,cy))],fill=150)
        for k in range(4): wob([(x,.93-.018*k-.03*np.sin(x*7+k*1.3)-.012*np.sin(x*17+k)) for x in np.linspace(.08,.86,50)],4,220-40*k)
    else:                                                            # contour lines of a map
        g=noise(h//4,w//4,130,3,.45,77)
        for lv in np.linspace(.2,.8,9):
            m=(g>lv).astype(float); ed_=np.abs(N.sobel(m,0))+np.abs(N.sobel(m,1)); L=Image.fromarray(((ed_>0)*110).astype(np.uint8)).resize((2*w,2*h),Image.BICUBIC); ink=Image.fromarray(np.maximum(np.asarray(ink),np.asarray(L)))
    I=np.asarray(ink.resize((w,h),Image.LANCZOS))/255.; I=I*(.55+.9*n2)*(.7+.6*(n3)); c=mix(c,hx('6d4420'),I*(.30 if side=='L' else .17))
    Image.fromarray(np.clip(c,0,255).astype(np.uint8)).save(f'page{side}.png'); Image.fromarray((np.clip(N.gaussian_filter(ht,1.2)/1.3,0,1)*65535).astype(np.uint16)).save(f'page{side}_h.png')
def leather(w=2400,h=1222):
    Y,X=np.mgrid[0:h,0:w]; n1=noise(h,w,380,5,.55,31); n2=noise(h,w,46,5,.62,32); n3=noise(h,w,11,3,.6,33); d=np.minimum(np.minimum(X,w-X),np.minimum(Y,h-Y)).astype(float)
    ce=np.random.default_rng(8).random((h//13,w//13)); pts=np.argwhere(np.ones_like(ce))*13+np.random.default_rng(9).uniform(0,13,(ce.size,2)); from scipy.spatial import cKDTree; t=cKDTree(pts); q,_=t.query(np.c_[Y.ravel(),X.ravel()],k=2); cr=(q[:,1]-q[:,0]).reshape(h,w); grain=np.clip(cr/4,0,1)
    c=mix(np.broadcast_to(hx('6b3a1b'),(h,w,3)),hx('43220f'),(n1-.35)*1.7); c=mix(c,hx('8a5128'),(n2-.55)*1.6); c=mix(c,hx('2a1408'),(1-grain)*.65)
    rub=np.clip(1.25-d/36+.9*(n2-.5)+.6*(n1-.5),0,1); c=mix(c,hx('b98550'),rub*.78); c=mix(c,hx('d9b27c'),np.clip(1.1-d/12+.9*(n3-.5),0,1)*.7)
    im=Image.new('L',(w,h),0); dr=ImageDraw.Draw(im); rr=np.random.default_rng(5)
    for k in range(120): x,y=rr.uniform(0,w),rr.uniform(0,h); a=rr.uniform(0,6.28); l=rr.uniform(10,90); dr.line([(x,y),(x+l*np.cos(a),y+l*np.sin(a)*.5)],fill=int(rr.uniform(90,220)),width=int(rr.choice([1,1,2,3])))
    s=N.gaussian_filter(np.asarray(im)/255.,.8); c=mix(c,hx('c99a63'),s*.7); dust=noise(h,w,200,5,.6,44); c=mix(c,hx('d8b06e'),(dust-.62)*1.9)
    Image.fromarray(np.clip(c,0,255).astype(np.uint8)).save('leather.png'); Image.fromarray((np.clip(grain*.55+n2*.35-s*.15,0,1)*65535).astype(np.uint16)).save('leather_h.png')
if __name__=='__main__': page('L',seed=3); page('R',seed=21); leather()
