# The outro's music, sounds and voice: made from nothing here, cut to OutroConfig's times. Instruments: the intro's own (same score, same theme).
import re,json
src=open('/tmp/verify2/Roblox Projects/Green Desert/Scripts/IntroCutscene/CURRENT/IntroCutscene_V1/Audio/make_music_and_sounds.py').read()
exec(src.split('# ---------------- MUSIC')[0].replace('LEN=89.0','LEN=126.5'))
from scipy.signal import resample_poly
W0,W1=N,LEN
def strings(m,dur,a=.35,r=.8,br=2600,trem=0):
    x=pad(m,dur,a,r,br)
    if trem: x=x*(1-trem+trem*np.sin(2*np.pi*9*np.arange(len(x))/R))
    return x
def choir(m,dur,a=1.4,r=2.0): # "aah": a pad through three formants
    f=hz(m); n=int(dur*R); t=np.arange(n)/R; x=np.zeros(n)
    for d in(-.005,0,.0045):
        ph=2*np.pi*f*(1+d+.0022*np.sin(2*np.pi*4.7*t+d*900))*t if 0 else 2*np.pi*np.cumsum(f*(1+d+.004*np.sin(2*np.pi*(4.6+d*40)*t+d*900)))/R
        for k in range(1,16):
            if f*k<7000: x+=np.sin(ph*k)/k**.9
    return (bp(x,600,900)*1.0+bp(x,1050,1350)*.7+bp(x,2500,3100)*.25+lp(x,420)*.35)*adsr(n,a,3,.9,r)*.16
def pizz(m): n=int(.5*R); t=np.arange(n)/R; f=hz(m); return (np.sin(2*np.pi*f*t)+.4*np.sin(2*np.pi*2*f*t)+.15*np.sin(2*np.pi*4*f*t))*np.exp(-t/.09)*np.minimum(1,t/.002)
def crash(d=2.6): n=int(d*2*R); t=np.arange(n)/R; return hp(rng.normal(size=n),3800)*np.exp(-t/(d*.4))*np.minimum(1,t/.004)
def swell(d): n=int(d*R); t=np.linspace(0,1,n); return hp(rng.normal(size=n),2600)*t**3.2
def brassm(ms,at,d,g): [put(M,brass(m,d,.18),at,g,(m%5-2)*.18) for m in ms]
M=np.zeros((2,N)); B=60/88; bar=4*B
D_,G_,A_,Bm,Em,F_=(50,57,62,66,69),(43,55,59,62,71),(45,57,61,64,69),(47,54,59,62,66),(40,52,55,59,64),(42,54,57,62,66)
def harpbar(c,t0,g,up=12,step=.5,cnt=8):
    for i in range(cnt): p=(0,1,2,3,4,3,2,1)[i%8]; put(M,pluck(c[p]+up*(p>0),2.4),t0+i*step*B,g*(1.15 if i==0 else .85),-.4+.12*p)
def bed(c,t0,d,g,br=1100): 
    for m in c[1:4]: put(M,pad(m,d+1.2,.7,1.2,br),t0,g,(m%3-1)*.4)
    put(M,pad(c[0]-12,d+1,.4,1.1,420),t0,g*1.5)
# A 0..31 the green land, then the animals: the intro's theme, awake and playful
seq=[D_,Bm,G_,A_,D_,F_,G_,A_,D_,Bm,G_,A_]
for i,c in enumerate(seq):
    t0=.4+i*bar
    if t0>30: break
    harpbar(c,t0,.12); bed(c,t0,bar,.18 if i<3 else .15)
    if i>=3 and t0+bar<31.5: # little feet
        for j,(p,o) in enumerate(((0,0),(2,12),(3,12),(2,12),(4,12),(3,12),(2,12),(3,12))): put(M,pizz(c[p]+o),t0+j*B*.5,.17,(-1)**j*.25)
theme=[(0,78,1.5),(1.5,76,.5),(2,74,1),(3,69,1),(4,71,1.5),(5.5,74,.5),(6,76,2),(8,78,1),(9,81,1.5),(10.5,80,.5),(11,78,1),(12,76,1.5),(13.5,74,.5),(14,76,2.2)]
flute([(.4+bar*.5+a*B,m,d*B) for a,m,d in theme],M,.10,.2,.15)
flute([(.4+4.5*bar+a*B*.5,m,d*B*.5) for a,m,d in theme],M,.075,.18,-.25); flute([(.4+4.5*bar+a*B*.5,m+12,d*B*.5) for a,m,d in theme],M,.03,.15,.35)
flute([(.4+7*bar+a*B,m,d*B) for a,m,d in((0,81,1),(1,83,.5),(1.5,81,.5),(2,78,1.5),(3.5,76,.5),(4,74,1),(5,76,1),(6,78,1.5),(7.5,81,.5),(8,83,2.4))],M,.085,.2,.1)
# B 31..39.8 one place left: a held breath, then it trembles
for at,ms,d in((31.0,(40,52,59,64,67),4.4),(35.2,(45,52,57,62,64),4.8)):
    for m in ms: put(M,pad(m,d,1.0,1.0,900),at,.20,(m%3-1)*.4)
for i,(at,m) in enumerate(((31.6,76),(32.8,79),(34.0,83),(35.4,81),(36.3,86),(37.0,88))): put(M,pluck(m,3,.5),at,.11,-.3+.12*i)
for m in(57,62,64,69): put(M,strings(m,4.6,3.8,.1,2600,.4),35.4,.24,(m%5-2)*.2)
put(M,swell(3.4),36.45,.10); at=36.2
while at<39.7: put(M,drum(50,.4,.2),at,.10+.10*(at-36.2)); at+=max(.09,.5-.12*(at-36.2))
# C 39.8..58 the water comes: drums, brass and strings, the theme large; then calm on the full lake
st=39.8; cc=[D_,G_,Bm,A_,D_,G_,A_,D_]; b2=60/104; br2=4*b2
put(M,crash(3),st,.13); put(M,drum(44,1.1,.3),st,.8)
for i,c in enumerate(cc):
    t0=st+i*br2
    for m in c[1:]: put(M,strings(m,br2+.5,.12,.5,3200),t0,.22,(m%5-2)*.25)
    for m in c[:3]: put(M,brass(m,br2+.1,.10),t0,.15,(m%5-2)*.2)
    put(M,pad(c[0]-12,br2+.4,.1,.5,500),t0,.4)
    for j,v in((0,1),(1.5,.45),(2,.8),(3,.6),(3.5,.5)): put(M,drum(56 if j in(0,2) else 80,.4,.4),t0+j*b2,v*.42,(j-1.5)*.15)
    for j in range(8): p=(0,2,3,4,3,4,3,2)[j]; put(M,pluck(c[p]+12*(p>0),2),t0+j*b2*.5,.11,-.4+.12*j)
for a,m,d in theme+[(16,78,1.5),(17.5,81,.5),(18,83,2),(20,81,1.5),(21.5,78,.5),(22,76,1.5),(23.5,78,.5),(24,74,3),(28,81,3.6)]:
    put(M,strings(m,d*b2+.25,.08,.25,4200),st+a*b2,.34,.1); put(M,strings(m-12,d*b2+.25,.08,.25,3000),st+a*b2,.26,-.2); put(M,brass(m-12,d*b2+.15,.07),st+a*b2,.22,.05)
put(M,crash(2.4),st+4*br2,.10); put(M,crash(2.6),st+7*br2,.08)
t1=st+8*br2 # 58.3
for i,c in enumerate((G_,D_,G_)): t0=t1+i*bar; harpbar(c,t0,.11 if i<2 else .08,cnt=8); bed(c,t0,bar,.16)
flute([(t1+.3+a*B,m,d*B) for a,m,d in((0,78,1.5),(1.5,81,.5),(2,83,1.8),(4,81,1.5),(5.5,78,.5),(6,76,2),(8,74,2))],M,.08,.22,.2)
# D 65.5..76 the sky begins to glow: voices rise, step by step
for at,ms,d in((65.4,(50,57,62,66),4.0),(68.6,(52,59,64,67),3.4),(71.2,(54,61,66,69),3.0),(73.4,(57,64,69,73),2.7)):
    for m in ms: put(M,choir(m,d,.9,.7),at,.30+.12*(at-65)/8,(m%5-2)*.25)
    for m in ms[1:]: put(M,strings(m+12,d,.8,.4,3000,.35),at,.10+.02*(at-65),(m%3-1)*.4)
    put(M,pad(ms[0]-12,d,.6,.6,420),at,.35)
for i in range(44): put(M,bell(74+[0,2,4,7,9,12,14,16][i%8],1.4),67+i*.2,.008+.0005*i,-.7+1.4*((i*.37)%1))
put(M,swell(4.6),71.4,.17); at=71.5
while at<75.95: put(M,drum(46,.5,.2),at,.14+.09*(at-71.5)); at+=max(.10,.62-.12*(at-71.5))
# E 76..86 he takes shape
put(M,crash(4),76.0,.20); put(M,drum(40,1.6,.3),76.0,1.0); put(M,bell(62,7),76.0,.16); put(M,bell(74,6),76.03,.12,.3)
for at,ms,d in((76.0,(38,50,57,62,66,69,74),4.6),(79.8,(43,50,55,59,62,67,71),3.8),(82.95,(38,50,57,62,66,69,74,78),4.6)):
    for m in ms: put(M,choir(m,d,.15 if at!=79.8 else .8,1.4),at,.27,(m%5-2)*.25); put(M,strings(m,d,.2,1.2,2400),at,.14,(m%3-1)*.4)
    put(M,brass(ms[0]+12,d*.8,.2),at,.25)
put(M,swell(2.6),80.4,.10); put(M,crash(3),82.98,.13); put(M,drum(42,1.2,.3),82.98,.75)
for i,m in enumerate((62,66,69,74,78,81,86,90)): put(M,pluck(m,3.6,.55),83.0+i*.08,.16,-.5+.14*i)
# F 86..113 under his words: harp and soft voices, the theme in pieces between the lines
st=86.4; q=[D_,G_,Bm,A_,D_,F_,G_,A_,D_,G_]
for i,c in enumerate(q):
    t0=st+i*bar
    if t0>111: break
    harpbar(c,t0,.085); bed(c,t0,bar,.14,900)
    for m in c[2:]: put(M,choir(m,bar+1.4,1.2,1.4),t0,.085,(m%3-1)*.4)
flute([(91.6+a*B,m,d*B) for a,m,d in((0,78,1),(1,81,1))],M,.07,.2,.2); flute([(98.4+a*B,m,d*B) for a,m,d in((0,76,.75),(.75,78,.75),(1.5,81,1.2))],M,.07,.2,.2)
flute([(105.9+a*B,m,d*B) for a,m,d in((0,83,.8),(.8,81,1.4))],M,.07,.2,.2); put(M,swell(2.2),112.9,.10)
for i in range(8): put(M,drum(50,.5,.2),113.3+i*.22,.08+.05*i)
# G 115..126 everything sings
st=115.1; b3=60/96; put(M,crash(3.4),st,.18); put(M,drum(42,1.3,.3),st,.95)
for i,(c,t0,d) in enumerate(((D_,st,2*b3),(G_,st+2*b3,2*b3),(A_,st+4*b3,2*b3),(D_,st+6*b3,7))):
    for m in c[1:]+(c[2]+12,): put(M,strings(m,d+.6,.08,2.2 if i==3 else .5,3400),t0,.24,(m%5-2)*.25); put(M,choir(m,d+.6,.12,2.4 if i==3 else .5),t0,.17,(m%3-1)*.4)
    for m in c[:4]: put(M,brass(m,(d if i<3 else 3.6)+.2,.08),t0,.20,(m%5-2)*.2)
    put(M,pad(c[0]-12,d+.5,.05,2.0 if i==3 else .4,520),t0,.45); put(M,drum(52,.6,.35),t0,.7); put(M,drum(74,.4,.4),t0+b3,.4,.2)
for a,m,d in((0,78,1),(1,81,1),(2,83,1.5),(3.5,86,.5),(4,85,1),(5,81,1),(6,86,5)): put(M,strings(m,d*b3+.4,.06,.4 if a<6 else 2.4,4600),st+a*b3,.32,.1); put(M,brass(m-12,d*b3+.2,.06),st+a*b3,.22,-.1)
put(M,crash(3.6),st+6*b3,.16); put(M,bell(74,6),st+6*b3,.12,.2); put(M,bell(86,5),st+6*b3+.4,.07,-.3)
for i in range(18): put(M,pluck((62,66,69,74,78,81,86,90,93)[i%9],3,.5),st+6*b3+i*.10,.12,-.6+.07*i)
M=reverb(M,3.0,.40); M*=curve([(0,0),(.6,1),(123,1),(126,0),(126.5,0)])
# ---------------- SOUNDS
X=np.zeros((2,N)); no=[rng.normal(size=N),rng.normal(size=N)]
exec(src.split("X=np.zeros((2,N)); no=")[1].split('\n',1)[1].split("bed(lambda x:bp(x,500,3200)")[0].replace('def bed(','def layer('))
exec('def bird(kind):'+src.split('def bird(kind):')[1].split('\nat=1.0')[0]); 
exec('def boom(d=1.6):'+src.split('def boom(d=1.6):')[1].split('\nfor at,g_')[0]); exec('def whoosh('+src.split('def whoosh(')[1].split('\nfor at,g_')[0]); exec('def strike('+src.split('def strike(')[1].split('\nput(X')[0]); exec('def tumble('+src.split('def tumble(')[1].split('\nfor at,g_')[0]); exec('def pop('+src.split('def pop(')[1].split('\nfor i,at')[0])
layer(lambda x:bp(x,180,1100)*(.7+.3*np.sin(2*np.pi*.17*T)),curve([(0,.05),(31,.04),(35,.02),(66,.03),(80,.02),(126,.03)])) # soft air
at=.6
while at<125: # the birds: more and more of them
    dens=np.interp(at,[0,8,14,30,31,39,58,65,76,113,125],[1.0,.45,.4,.55,2.2,3,1.0,.6,2.4,1.2,.5]); put(X,bird(rng.integers(0,3)),at,rng.uniform(.05,.12),rng.uniform(-.9,.9)); at+=rng.uniform(.4,1.3)*dens
def flap(): n=int(.13*R); t=np.linspace(0,1,n); return bp(rng.normal(size=n),250,1700)*np.sin(np.pi*t)**2
for a,z,r,g_ in((2.2,6.2,.105,.18),(9.0,13.4,.13,.13),(57.5,61.2,.16,.22),(115.3,120,.10,.20)): # flocks of wings
    at=a
    while at<z: put(X,flap(),at,g_*np.sin(np.pi*(at-a)/(z-a)),rng.uniform(-.8,.8)); at+=r*rng.uniform(.7,1.2)
def paw(f=300,d=.03): n=int(.14*R); t=np.arange(n)/R; return lp(rng.normal(size=n),f*3)*np.exp(-t/d)*1.4+.8*np.sin(2*np.pi*f*.35*t)*np.exp(-t/.035)
for at in np.arange(9.2,18.6,.46): put(X,paw(420,.02),at,.13,rng.uniform(-.5,.5)) # rabbits
for at in np.arange(19.0,24.4,.31): put(X,paw(240),at+rng.uniform(-.03,.03),.18,rng.uniform(-.4,.4)) # deer
for at in np.arange(26.5,29,.17): put(X,paw(420,.018),at,.09,-.3)
for at in np.arange(28.6,31.4,.55): put(X,paw(150,.06),at,.34,.2) # the bear
def grunt(): n=int(.7*R); t=np.arange(n)/R; f=95+18*np.sin(2*np.pi*1.4*t); ph=2*np.pi*np.cumsum(f)/R; return lp(sum(np.sin(ph*k)/k for k in range(1,16))*(.7+.3*np.sin(2*np.pi*27*t)),900)*np.sin(np.pi*t/.7)**.8
put(X,grunt(),29.7,.16,.2)
def drip(f=900): n=int(.35*R); t=np.arange(n)/R; return np.sin(2*np.pi*(f*t+f*1.8*t*t*np.exp(-t*4)))*np.exp(-t/.05)
for i,at in enumerate((35.9,36.5,36.95,37.3,37.55,37.8,38.0,38.2,38.35,38.5)): put(X,drip(700+90*(i%4)),at,.20,rng.uniform(-.3,.3))
layer(lambda x:lp(x,75,3)*6,curve([(0,0),(36.4,0),(38.6,.35),(39.8,.75),(42,.45),(47,.28),(58,.14),(66,.06),(72,.20),(75.8,.62),(76.5,.35),(80,.10),(86,.04),(113,.04),(115,.3),(117,.06),(126,0)])) # rumble
for at,g_ in((37.2,.16),(38.3,.26),(39.2,.36),(39.75,.55)): put(X,tumble(1.8),at,g_,rng.uniform(-.3,.3))
put(X,boom(2),39.8,.75); put(X,whoosh(1.6,300,2600),39.3,.6); put(X,boom(1.8),41.3,.70); put(X,whoosh(1.2,200,1500),41.2,.6)
roar=curve([(0,0),(39.6,0),(40.0,.35),(41.4,.72),(47,.60),(50,.42),(58,.24),(65,.15),(76,.10),(86,.07),(113,.07),(118,.12),(126,.10)])
layer(lambda x:bp(x,90,900),roar); layer(lambda x:bp(x,900,6000)*(.8+.2*np.sin(2*np.pi*.7*T)),roar*.42)
layer(lambda x:bp(x,400,3000)*(1+.5*np.sin(2*np.pi*.83*T)*np.sin(2*np.pi*.31*T)),curve([(0,0),(43,0),(47.5,.40),(49.5,.55),(52,.30),(60,.12),(66,.07),(86,.04),(126,.05)])) # the river runs
put(X,whoosh(2.4,250,3200),46.8,.6,.1); put(X,boom(1.2),48.7,.45)
for i in range(160): at=48+17*rng.random(); n=int(.07*R); t=np.arange(n)/R; f=rng.uniform(420,1300); put(X,np.sin(2*np.pi*(f*t+f*3*t*t))*np.exp(-t/.018),at,rng.uniform(.01,.04),rng.uniform(-.7,.7))
def splash(d=.5): n=int(d*2*R); t=np.arange(n)/R; return bp(rng.normal(size=n),500,6000)*np.exp(-t/(d*.35))*np.minimum(1,t/.008)
for at,g_ in((60.4,.28),(60.75,.28),(61.2,.26),(61.9,.18),(62.6,.30),(63.4,.18),(64.2,.28)): put(X,splash(),at,g_,rng.uniform(-.5,.5))
def quack(): n=int(.17*R); t=np.arange(n)/R; f=330-120*t/.17; ph=2*np.pi*np.cumsum(f)/R; return bp(sum(np.sin(ph*k)/k**.5 for k in range(1,18)),700,2600)*np.sin(np.pi*t/.17)**.6
for at in(59.6,59.85,61.6,61.8,62.0,64.6): put(X,quack(),at,.07,rng.uniform(-.4,.4))
# the light: a hum that climbs, sparkles, the flash
f=np.interp(T,[65,76,83,126],[110,220,146.8,146.8]); ph=2*np.pi*np.cumsum(f)/R; X+=sum(np.sin(ph*k)/k for k in(1,1.5,2,3,4))*curve([(0,0),(65.6,0),(70,.03),(75.8,.11),(76.1,.05),(83,.07),(86,.018),(112,.014),(115,.06),(119,.02),(124,0),(126,0)])
for i in range(70): put(X,bell(86+[0,2,4,7,9,12][int(rng.integers(0,6))],1.3),66+9.8*(i/70)**.7,.012+.012*i/70,rng.uniform(-.9,.9))
put(X,strike(1.6),76.0,.75); put(X,boom(2.4),76.0,.8); put(X,whoosh(2.2,400,5200),75.0,.5)
for at in(79.3,80.4,81.4,82.2): put(X,drum(44,.35,.05),at,.55); put(X,drum(40,.3,.05),at+.22,.38) # his heart
put(X,strike(1.3),82.98,.55); put(X,whoosh(1.4,400,3800),82.4,.4)
put(X,strike(1.5),115.05,.6); put(X,whoosh(2.0,300,4000),114.6,.45)
for i in range(26): put(X,bell(86+[0,4,7,11,14][i%5],1.6),118.4+i*.09,.018,-.6+.05*i)
X=reverb(X,1.8,.16,6000); X*=curve([(0,0),(.8,1),(123.5,1),(126,0),(126.5,0)])
VOX={'gone':1.9,'home':9.4,'one':31.2,'river':42.6,'glow':65.7,'feel':86.8,'slept':93.0,'carried':100.0,'thank':107.6,'alive':112.4}
DUR=json.load(open('au/dur.json')); V=np.zeros((2,N)); duck=np.ones(N); talk=np.zeros(N)
GOD=('feel','slept','carried','thank','alive')
for k_,at in VOX.items():
    sr,x=wavfile.read(f'au/l_{k_}.wav'); x=x.astype(float); x=resample_poly(x,441,sr//100); x/=np.sqrt((x**2).mean()); x=hp(x,60); x=x+.55*lp(x,220); e=np.sqrt(np.convolve(x**2,np.ones(1800)/1800,'same')+1e-6); x=x/(e**.35); x/=np.sqrt((x**2).mean())
    if k_ in GOD: # a god: two shadows of his voice, one just under it, one an octave down, and a long hall
        n=len(x); i=np.arange(n); y=np.interp(i-R*.018-90*np.sin(2*np.pi*.6*i/R),i,x,0,0); oc=lp(x,900); ph=np.cumsum(np.ones(n)); lowv=lp(x*np.sign(np.sin(np.pi*np.cumsum(np.abs(np.diff(np.sign(lp(x,260)),prepend=0))/2))+1e-9),240); x=x*.86+.34*y+.20*lowv
        en=np.sqrt(np.convolve(x**2,np.ones(1500)/1500,'same')); s=int(at*R); talk[s:s+n]=en[:N-s]
    put(V,x,at,.77)
    a,z=int((at-.35)*R),int((at+DUR[k_]+.5)*R); w=np.ones(N); r_=int(.35*R); w[a:z]=0; w=np.convolve(w,np.ones(r_)/r_,'same'); duck=np.minimum(duck,w)
god=np.zeros(N); 
for k_ in GOD: god[int((VOX[k_]-.1)*R):int((VOX[k_]+DUR[k_]+.1)*R)]=1
dry=V.copy(); V=reverb(V,2.2,.13,3800); hall=reverb(dry*god,3.6,.55,3000)-dry*god; V+=hall*.6
gd=.42+.58*duck; M*=gd; X*=.6+.4*duck
for nm,b,tg in(('Outro_Music',M,.110),('Outro_Sounds',X,.095),('Outro_Voice',V,.095)):
    b=hp(b,28); r=np.sqrt((b**2).mean()); b=b*tg/r; b=np.tanh(b*1.05)/1.05; b*=.93/max(.93,abs(b).max()); wavfile.write(f'au/{nm}.wav',R,(b.T*32767).astype(np.int16)); subprocess.run(f'ffmpeg -y -loglevel error -i au/{nm}.wav -c:a libvorbis -q:a 5 au/{nm}.ogg',shell=True,check=True)
    print(nm,[round(float(np.sqrt((b[:,int(a*R):int(z*R)]**2).mean())),3) for a,z in((0,9),(9,31),(32,39),(40,48),(48,58),(59,65),(66,75),(76,82),(83,86),(87,112),(115,122))],abs(b).max())
h=int(R/20); lv=talk[:len(talk)//h*h].reshape(-1,h).mean(1); lv=np.clip(lv/np.percentile(lv[lv>.05],90),0,1); s0=int(86*20); s1=int(117*20); mouth=''.join(str(int(round(x*9))) for x in lv[s0:s1]); json.dump({'from':86,'rate':20,'mouth':mouth},open('au/mouth.json','w')); print(len(mouth),mouth[:90])
