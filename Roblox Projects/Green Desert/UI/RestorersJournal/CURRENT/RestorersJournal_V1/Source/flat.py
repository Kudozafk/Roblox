import numpy as np, scipy.ndimage as N, glob
from PIL import Image,ImageDraw
from tex import noise,mix,hx
def save(c,a,f): Image.fromarray(np.dstack([np.clip(c,0,255),np.clip(a,0,1)*255]).astype(np.uint8)).save(f)
# a scrap of paler paper with torn, burnt edges and a soft shadow: 9-slice
def scrap(f,W=768,H=384,m=26,seed=5):
    Y,X=np.mgrid[0:H,0:W].astype(float); n=noise(H,W,26,4,.6,seed); n1=noise(H,W,190,4,.55,seed+1); n3=noise(H,W,5,2,.6,seed+2); d=np.minimum(np.minimum(X,W-1-X),np.minimum(Y,H-1-Y))-m+10*(n-.5)*2; a=np.clip(d,0,1)
    c=mix(np.broadcast_to(hx('fff3d4'),(H,W,3)),hx('f0d9a6'),(n1-.35)*1.3); c+=(n3-.5)[...,None]*9; c=mix(c,hx('c08f4e'),1-d/13); c=mix(c,hx('8a5a2a'),1-d/3.5)
    sh=N.gaussian_filter(np.roll(a,(5,3),(0,1)),6)*.42; A=a+(1-a)*sh; c=(c*a[...,None]+hx('3a200c')*((1-a)*sh)[...,None])/np.maximum(A,1e-3)[...,None]; save(c,A,f)
# a bar drawn by hand in ink: frame (9-slice), and a painted wash for its fill (tile-stretched)
def bar(f,W=768,H=128,seed=9):
    im=Image.new('L',(W*2,H*2),0); d=ImageDraw.Draw(im); r=np.random.default_rng(seed)
    def ln(p,q,wd):
        k=int(max(abs(q[0]-p[0]),abs(q[1]-p[1]))/22)+2; j=N.gaussian_filter1d(r.normal(0,5,k),1.5); pts=[(p[0]+(q[0]-p[0])*i/(k-1)+(j[i] if p[0]==q[0] else 0),p[1]+(q[1]-p[1])*i/(k-1)+(j[i] if p[1]==q[1] else 0)) for i in range(k)]
        for i in range(k-1): d.line([pts[i],pts[i+1]],fill=255,width=int(wd+r.uniform(-1.5,2)))
    for o,w in((12,9),(20,4)):
        L,T,Rr,B=o,o,2*W-o,2*H-o; ln((L-8,T),(Rr+6,T),w); ln((Rr,T-6),(Rr,B+8),w); ln((Rr+8,B),(L-6,B),w); ln((L,B+6),(L,T-8),w)
    a=np.asarray(im.resize((W,H),Image.LANCZOS))/255.; n=noise(H,W,9,3,.6,2); save(np.broadcast_to(hx('4a2a12'),(H,W,3)),a*(.72+.5*n),f+'Frame.png')
    n1=noise(H,W,60,5,.6,4); n2=noise(H,W,6,3,.6,6); Y,X=np.mgrid[0:H,0:W]; st=N.gaussian_filter(np.random.default_rng(3).random((H,W)),(1.2,40)); st=(st-st.mean())/st.std(); c=mix(np.broadcast_to(hx('8fc24a'),(H,W,3)),hx('4f8f2c'),(n1-.3)*1.3+.10*st); d=np.minimum(Y,H-Y); c=mix(c,hx('3d7422'),1-d/9); save(c,.86+.14*n2,f+'Fill.png')
    n1=noise(H,W,60,5,.6,14); c=mix(np.broadcast_to(hx('c9a261'),(H,W,3)),hx('a87f43'),(n1-.3)*1.2); save(c,np.full((H,W),.55)+.2*n2,f+'Back.png')
# the HUD's icons redrawn as ink and watercolour, 256 px cells of one 1024 sheet
def sketch(src):
    im=np.asarray(Image.open(src).convert('RGBA').resize((236,236),Image.LANCZOS)).astype(float); im=np.pad(im,((10,10),(10,10),(0,0))); a=im[...,3]/255; rgb=im[...,:3]; body=N.binary_erosion(a>.5,iterations=5); lum=rgb@[.3,.59,.11]
    g=N.gaussian_filter(np.where(body,lum,60),1.0); e=np.hypot(N.sobel(g,0),N.sobel(g,1)); e=np.clip((e-46)/150,0,1); out=np.clip(1-np.abs(N.distance_transform_edt(~body)-1.2)/2.2,0,1)
    n=noise(256,256,30,4,.6,7); n2=noise(256,256,5,3,.6,8); wash=N.gaussian_filter(rgb,(2.2,2.2,0)); grey=wash.mean(2,keepdims=True); wash=grey+(wash-grey)*.72; wash=wash*.82+hx('f2d9a4')*.22; wash*= (.90+.22*n)[...,None]
    Y,X=np.mgrid[0:256,0:256]; hatch=np.clip(1.4-np.abs(((X+Y)%9)-4.5)*.9,0,1)*np.clip((92-g)/55,0,1)*body*.55
    ink=np.clip(np.maximum(np.maximum(e*body*.85,out),hatch)*(.72+.55*n2),0,1); wa=N.gaussian_filter(body.astype(float),1.2)*(.80+.2*n); c=mix(wash,hx('3d2110'),ink); return c,np.maximum(wa,ink)
if __name__=='__main__':
    scrap('Scrap.png'); bar('Bar')
    NAMES=['Tree','Colosseum','Ruins','Sun','Spring','Drop','ShoppingCart','Chest','LocationPin','Leaf','Coin','Upgrade','Gift','Cloud','Star','Player']; S=np.zeros((1024,1024,4),np.uint8)
    for i,k in enumerate(NAMES): c,a=sketch(f'/home/claude/icons/fin/{k}.png'); y,x=i//4*256,i%4*256; S[y:y+256,x:x+256]=np.dstack([np.clip(c,0,255),np.clip(a,0,1)*255])
    Image.fromarray(S).save('Sketches.png'); P=Image.new('RGB',(1024,1024),(247,228,182)); P.paste(Image.fromarray(S),(0,0),Image.fromarray(S)); P.save('sk.png')
