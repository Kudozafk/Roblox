import numpy as np, subprocess
from scipy.io import wavfile
from scipy.signal import butter,sosfilt,fftconvolve
R=44100; LEN=89.0; N=int(R*LEN); rng=np.random.default_rng(5); T=np.arange(N)/R
def bp(x,lo,hi,o=2): return sosfilt(butter(o,[lo,hi],'bandpass',fs=R,output='sos'),x)
def lp(x,f,o=2): return sosfilt(butter(o,f,'lowpass',fs=R,output='sos'),x)
def hp(x,f,o=2): return sosfilt(butter(o,f,'highpass',fs=R,output='sos'),x)
hz=lambda m:440*2**((m-69)/12)
def put(b,x,at,g=1,pan=0):
    i=int(at*R); n=min(len(x),N-i)
    if n<=0 or i<0: return
    a=(pan+1)*np.pi/4; b[0][i:i+n]+=x[:n]*g*np.cos(a)*1.3; b[1][i:i+n]+=x[:n]*g*np.sin(a)*1.3
def curve(pts): return np.interp(T,[p[0] for p in pts],[p[1] for p in pts])
def reverb(b,sec=2.6,wet=.3,dark=5200):
    n=int(sec*R); out=[]
    for c in range(2):
        ir=np.random.default_rng(20+c).normal(size=n)*np.exp(-np.arange(n)/R*6.2/sec); ir[:int(.012*R)]=0; ir=lp(ir,dark); ir/=np.sqrt((ir**2).sum()); out.append(b[c]+wet*fftconvolve(b[c],ir)[:N])
    return np.array(out)
def adsr(n,a,d,s,r):
    t=np.arange(n)/R; L=n/R; e=np.minimum(1,t/a)*(s+(1-s)*np.exp(-np.maximum(0,t-a)/d)); return e*np.clip((L-t)/r,0,1)
def pluck(m,dur=2.4,bright=.5):
    f=hz(m); n=int(dur*R); t=np.arange(n)/R; x=np.zeros(n)
    for k in range(1,14):
        if f*k>12000: break
        x+=np.sin(2*np.pi*f*k*(1+.00012*k*k)*t+k)*(bright**(k-1))/k**.35*np.exp(-t*(1.6+.9*k*(f/440)**.4))
    return x*np.minimum(1,t/.003)*np.clip((dur-t)/.2,0,1)
def pad(m,dur,a=1.2,r=1.6,br=900):
    f=hz(m); n=int(dur*R); t=np.arange(n)/R; x=np.zeros(n)
    for d in(-.006,-.0025,.003,.0065):
        ph=2*np.pi*f*(1+d)*t+rng.uniform(0,6)
        for k in range(1,7): x+=np.sin(ph*k)/k**1.5
    return lp(x,br)*adsr(n,a,3,.85,r)*.2
def flute(notes,b,g=.2,breath=.25,pan=0,vib=.007): # notes: (at,midi,dur)
    for at,m,d in notes:
        n=int((d+.25)*R); t=np.arange(n)/R; f=hz(m)*(1+vib*np.clip((t-.25)/.4,0,1)*np.sin(2*np.pi*5.1*t)-.02*np.exp(-t/.05)); ph=2*np.pi*np.cumsum(f)/R
        x=np.sin(ph)+.32*np.sin(2*ph)+.12*np.sin(3*ph)+.05*np.sin(4*ph); e=np.minimum(1,t/.09)*np.clip((d+.25-t)/.28,0,1); w=bp(rng.normal(size=n),hz(m)*.9,min(9000,hz(m)*3.2)); put(b,(x*.8+breath*w)*e*(.85+.15*np.sin(2*np.pi*.5*t)),at,g,pan)
def drum(f=62,d=.5,snap=.4):
    n=int(1.4*R); t=np.arange(n)/R; ph=2*np.pi*(f*t+f*1.1*.045*(1-np.exp(-t/.045))); return np.sin(ph)*np.exp(-t/d)+.35*np.sin(1.6*ph)*np.exp(-t/(d*.35))+snap*bp(rng.normal(size=n),180,2600)*np.exp(-t/.035)
def bell(m,dur=4):
    n=int(dur*R); t=np.arange(n)/R; f=hz(m); return sum(a*np.sin(2*np.pi*f*k*t)*np.exp(-t*q) for k,a,q in((1,1,1.0),(2.0,.5,1.6),(2.76,.32,2.2),(5.4,.16,3.8),(8.9,.06,6)))*np.minimum(1,t/.002)
def brass(m,dur,a=.5):
    n=int(dur*R); t=np.arange(n)/R; f=hz(m); x=sum(np.sin(2*np.pi*f*k*t*(1+.001*np.sin(5*t)))/k for k in range(1,12)); e=adsr(n,a,2,.9,.5); return lp(x,350+900*(m/60))*e*.35
# ---------------- MUSIC
M=np.zeros((2,N)); B=60/84
# A 0..21: D major with a raised fourth here and there; harp, pad, flute
ch=[(50,57,62,66,69),(47,54,62,66,71),(43,55,59,62,69),(45,57,61,64,69)]
def harp(t0,bars,g,up=0,chords=ch,step=.5):
    for b_ in range(bars):
        c=chords[b_%len(chords)]; pat=[0,1,2,3,4,3,2,1]
        for i,p in enumerate(pat): put(M,pluck(c[p]+up+(12 if p==0 and 0 else 0),2.6),t0+(b_*4*step*2+i*step)*B*1.0,g*(1.15 if i==0 else .85),(-.35+.1*p))
bar=4*B
for b_ in range(8):
    if b_*bar*1.0<20.5:
        c=ch[b_%4]
        for i,p in enumerate((0,1,2,3,4,3,2,1)): put(M,pluck(c[p]+12*(p>0),2.6),.6+b_*bar+i*B*.5,.13*(1.15 if i==0 else .85),-.4+.12*p)
        for m in c[1:4]: put(M,pad(m,bar+1.4,1.0,1.4),.3+b_*bar,.20,(m%3-1)*.4)
        put(M,pad(c[0]-12,bar+1,.6,1.2,400),.3+b_*bar,.34)
theme=[(0,78,1.5),(1.5,76,.5),(2,74,1),(3,69,1),(4,71,1.5),(5.5,74,.5),(6,76,2),(8,78,1),(9,81,1.5),(10.5,80,.5),(11,78,1),(12,76,1.5),(13.5,74,.5),(14,76,2.2)]
flute([(3.4+a*B,m,d*B) for a,m,d in theme],M,.10,.22,.15)
flute([(14.9+a*B,m,d*B) for a,m,d in((0,81,1),(1,83,.5),(1.5,81,.5),(2,78,1.5),(3.5,76,.5),(4,74,2.6))],M,.085,.22,.15)
# B 20.5..30: the light goes. low drone, clashing strings, slow heart beats
g=curve([(0,0),(20.3,0),(24,.6),(30,1),(46,1.15),(46.01,0),(89,0)])
dr=sum(np.sin(2*np.pi*hz(m)*T*(1+d))/(i*.6+1) for i,(m,d) in enumerate(((26,0),(38,.002),(38,-.0025),(33,.001)))); dr=dr*(.8+.2*np.sin(2*np.pi*.23*T)); M+=np.array([dr,np.roll(dr,300)])*g*.085
for at,m,d in((21.5,62,4.5),(21.5,63,4.5),(25.5,65,4.5),(25.5,66,4.8),(25.5,57,4.8)):
    x=pad(m,d,1.8,.5,2200); tr=.65+.35*np.sin(2*np.pi*9*np.arange(len(x))/R); put(M,x*tr,at,.30,(m%3-1)*.6)
for i,at in enumerate((21.2,22.9,24.6,26.1,27.4,28.5,29.4)): put(M,drum(48,.55,.15),at,.30+.05*i)
# C 30..46: the storm. drums, brass in a dark scale
q=60/132/2; k=0; at=30.0
while at<45.9:
    s=k%16; v={0:1,3:.6,6:.8,8:.9,11:.6,12:.55,14:.75}.get(s,.22 if at>35 else .10); put(M,drum(58 if s in(0,8) else 84+6*(s%3),.34 if s in(0,8) else .16,.45),at,v*(.34+.14*(at-30)/16),(-.5+.0625*s)); at+=q; k+=1
for at,ms,d in((30,(38,45,50),3.5),(33.6,(39,46,51),3.5),(37.2,(41,48,53),2.7),(40,(42,49,54),2.7),(42.8,(44,51,56,62),3.2)):
    for m in ms: put(M,brass(m,d),at,.22,(m%5-2)*.2)
for at,m,d in((37.4,74,1.4),(38.8,75,1.1),(39.9,78,1.6),(41.5,79,1.0),(42.5,81,3.4)): x=pad(m,d+.2,.12,.2,4200); put(M,x*(.7+.3*np.sin(2*np.pi*10*np.arange(len(x))/R)),at,.55,.1)
M[:,int(46*R):]=0
# D 48..60: empty. one reed flute
flute([(50.2,69,1.7),(51.9,70,.5),(52.4,69,.9),(53.3,66,2.2),(56.2,67,.9),(57.1,66,.5),(57.6,63,.8),(58.4,62,2.4)],M,.115,.5,-.1,.011)
for at,m in((49.5,38),(49.8,45),(55.2,38),(55.5,43)): put(M,pad(m,6.2,2,2,500),at,.20)
# E 60..74: work and hope, it grows
st=60.6; c2=[(50,57,62,66,69),(43,55,59,62,71),(47,54,59,62,66),(45,57,61,64,69)]; n=0
while st+n*2*B<74.2:
    c=c2[(n//2)%4]; w=min(1,n/7)
    for i,p in enumerate((0,2,3,4) if n%2==0 else (1,3,2,3)): put(M,pluck(c[p]+12*(p>0),2.2),st+n*2*B+i*B*.5,.10+.05*w,-.4+.2*i)
    if n%2==0:
        for m in c[1:4]: put(M,pad(m,4*B+1.2,.8,1.2,900+900*w),st+n*2*B,.14+.12*w,(m%3-1)*.4)
        put(M,pad(c[0]-12,4*B+1,.4,1,420),st+n*2*B,.22+.12*w)
    if n>=2:
        for i,v in((0,.30),(1.5,.16),(2,.2),(3.5,.14)): put(M,drum(66,.22,.3),st+n*2*B+i*B*.5,v*(.5+.7*w),.1)
    n+=1
flute([(66.2+a*B,m,d*B) for a,m,d in((0,74,1),(1,76,1),(2,78,1.5),(3.5,79,.5),(4,81,2),(6,78,1),(7,81,1),(8,83,1.3),(9.3,85,.7),(10,86,1.4))],M,.09,.22,.15)
# F 74..88.5: the theme again, small, then the title
for at,c,d in((74.6,(50,57,62,66),4),(78.2,(47,54,59,62),3.9),):
    for m in c: put(M,pad(m,d+1,1,1.4),at,.24,(m%3-1)*.4)
    for i,p in enumerate((0,1,2,3,2,1)): put(M,pluck(c[p]+12,2.6),at+i*B*.75,.12,-.3+.15*i)
flute([(75.0,78,1.5*B),(75.0+1.5*B,76,.5*B),(75.0+2*B,74,B),(75.0+3*B,69,1.6*B),(78.5,71,1.5*B),(78.5+1.5*B,74,.5*B),(78.5+2*B,76,2.2*B)],M,.10,.25,.1)
for m in(38,45,50,57,62,66,69,74): put(M,pad(m,6.2,.5,3,1500),82.0,.27,(m%5-2)*.25); 
for i,m in enumerate((62,66,69,74,78,81,86)): put(M,pluck(m,3.6,.55),82.0+i*.09,.17,-.5+.16*i)
put(M,drum(44,1.0,.12),82.0,.55); put(M,bell(74,6),82.05,.10,.2); put(M,bell(86,5),82.5,.06,-.3)
tail=curve([(0,1),(86.2,1),(88.4,0),(89,0)]); M=reverb(M,2.9,.42); M*=tail; M*=curve([(0,0),(.6,1),(46,1),(46.35,.0),(48,0),(48.6,1),(89,1)])
# ---------------- SOUNDS
X=np.zeros((2,N)); no=[rng.normal(size=N),rng.normal(size=N)]
def bed(fn,g): 
    for c in range(2): X[c]+=fn(no[c])*g
bed(lambda x:bp(x,500,3200)*(1+.6*np.sin(2*np.pi*.9*T)*np.sin(2*np.pi*.37*T)),curve([(0,0),(1,.10),(7,.06),(14,.03),(20.5,.02),(23,0),(66,0),(70,.05),(74,.04),(80,0),(89,0)])) # brook
for i in range(420): # bubbles in it
    at=rng.uniform(.5,13) if i<300 else rng.uniform(67,75); n=int(.07*R); t=np.arange(n)/R; f=rng.uniform(500,1500); put(X,np.sin(2*np.pi*(f*t+f*3*t*t))*np.exp(-t/.018),at,rng.uniform(.01,.045),rng.uniform(-.7,.7))
def bird(kind):
    n=int((.5+.25*kind)*R); t=np.arange(n)/R
    if kind==0: f=3300+700*np.sin(2*np.pi*11*t); e=(np.sin(2*np.pi*5.5*t)**2)
    elif kind==1: f=2500+1500*np.exp(-((t%.16)/.05)); e=np.exp(-(t%.16)/.05)
    else: f=2100+500*np.sin(2*np.pi*2.2*t)+120*np.sin(2*np.pi*28*t); e=np.sin(np.pi*np.clip(t/(n/R),0,1))
    return np.sin(2*np.pi*np.cumsum(f)/R)*e
at=1.0
while at<20.2: put(X,bird(rng.integers(0,3)),at,rng.uniform(.06,.13),rng.uniform(-.9,.9)); at+=rng.uniform(.35,1.1)
for at in(68.5,70.4,72.0,73.1,75.5): put(X,bird(rng.integers(0,3)),at,.09,rng.uniform(-.8,.8))
sw=.6+.4*np.sin(2*np.pi*.21*T+1)*np.sin(2*np.pi*.083*T); hw=.55+.45*np.sin(2*np.pi*.47*T)*np.sin(2*np.pi*.19*T+2)
bed(lambda x:bp(x,140,900)*sw,curve([(0,.03),(20,.03),(24,.14),(30,.40),(33,.62),(44,.85),(46,.95),(46.005,0),(48,0),(50,.13),(59,.11),(66,.05),(74,.05),(79,.09),(84,.07),(88.5,0),(89,0)]))
bed(lambda x:hp(x,2400)*hw,curve([(0,0),(27,0),(31,.07),(44,.16),(46,.18),(46.005,0),(89,0)])) # hissing sand
bed(lambda x:lp(x,70,3)*6,curve([(0,0),(20.5,0),(25,.16),(30,.34),(45.9,.55),(46.005,0),(89,0)])) # rumble
for c in range(2): # howl
    f=330+130*np.sin(2*np.pi*.17*T+c)+60*np.sin(2*np.pi*.53*T); y=np.sin(2*np.pi*np.cumsum(f)/R)*(.5+.5*np.sin(2*np.pi*.31*T+c)); X[c]+=lp(y,900)*curve([(0,0),(29,0),(33,.035),(45.9,.075),(46.005,0),(50,0),(52,.012),(58,.012),(60,0),(89,0)])
def boom(d=1.6): 
    n=int(3*R); t=np.arange(n)/R; return lp(rng.normal(size=n),160)*5*np.exp(-t/d)*np.minimum(1,t/.02)+np.sin(2*np.pi*42*t)*np.exp(-t/.6)
for at,g_ in((22.6,.10),(26.2,.16),(29.8,.38),(34.4,.3),(38.6,.34),(43.0,.42)): put(X,boom(),at,g_,rng.uniform(-.4,.4))
def whoosh(d=1.1,f0=300,f1=1800):
    n=int(d*R); t=np.linspace(0,1,n); x=rng.normal(size=n); return (bp(x,f0,f1))*np.sin(np.pi*t)**1.6
for at,g_ in((30.2,.5),(32.6,.35),(35.9,.4),(39.5,.4),(42.7,.55),(44.6,.6)): put(X,whoosh(1.4),at,g_,rng.uniform(-.6,.6))
def flick(): n=int(.5*R); t=np.arange(n)/R; return (np.sin(2*np.pi*880*t)+.6*np.sin(2*np.pi*1320*t))*np.exp(-t/.12)*(.5+.5*np.sin(2*np.pi*31*t))
for at in(36.3,37.6,39.1,40.6,41.7,42.6): put(X,flick(),at,.10-.008*(at-36),.1)
# hum of his shield
y=sum(np.sin(2*np.pi*f*T)/i for i,f in enumerate((220,277.2,329.6,440),1)); X+=y*curve([(0,0),(35.6,0),(36.6,.05),(39,.045),(41,.028),(42.6,.018),(43.4,0),(89,0)])*(.7+.3*np.sin(2*np.pi*13*T*np.clip((T-36)/6,0,1)))
def dig(): n=int(.35*R); t=np.arange(n)/R; return bp(rng.normal(size=n),500,4500)*np.exp(-t/.07)*np.minimum(1,t/.01)
for at in(56.0,56.9,57.9,58.8,61.6,62.2,62.9,63.6,64.2): put(X,dig(),at,.22,rng.uniform(-.5,.5))
def knock(): n=int(.2*R); t=np.arange(n)/R; q=rng.uniform(.9,1.15); return sum(a*np.sin(2*np.pi*f*q*t)*np.exp(-t/d) for f,a,d in((310,1,.04),(720,.6,.022),(1450,.3,.01)))
at=68.4
while at<73.6: put(X,knock(),at,.16,rng.uniform(-.6,.6)); at+=rng.choice([.17,.17,.34,.26])
def pop(f=520): n=int(.22*R); t=np.arange(n)/R; return np.sin(2*np.pi*(f*t+f*2.4*t*t))*np.exp(-t/.06)
for i,at in enumerate((62.4,63.0,63.5,64.0,64.4,64.8,65.2,65.6,66.0,66.4,66.8)): put(X,pop(420+40*i),at,.09,rng.uniform(-.6,.6))
for at in(68.3,69.9,71.4): put(X,boom(.5),at,.20); put(X,whoosh(.7,200,1200),at-.35,.22)
for i in range(16): put(X,bell(90+[0,4,7,11,14][i%5],1.6),80.6+i*.085,.022,-.6+.08*i)
put(X,whoosh(1.6,500,5000),80.3,.10)

# ---- 2026-12-29 second cut: his staff, his power, the shield breaking, the buildings coming down
def strike(big=1.0): # the staff on the ground: a deep blow, a rising shine
    n=int(3.2*R); t=np.arange(n)/R; x=np.sin(2*np.pi*(46*t+3.2*(1-np.exp(-t/.05))))*np.exp(-t/.55)*1.1+lp(rng.normal(size=n),300)*4*np.exp(-t/.16)
    for i,m in enumerate((62,69,74,78,81,86)): f=hz(m); x+=.13*np.sin(2*np.pi*f*t)*np.exp(-np.maximum(0,t-i*.045)/.9)*(t>i*.045)
    return x*big
put(X,strike(.7),15.3,.34); put(X,strike(1.3),36.15,.62); put(X,whoosh(1.2,400,2600),35.75,.45,.2)
y=sum(np.sin(2*np.pi*f*T*(1+.002*np.sin(2*np.pi*.7*T+i)))/(i+1.5) for i,f in enumerate((146.8,220,293.7,440,587.3))); X+=y*curve([(0,0),(7.4,0),(9,.012),(14.6,.014),(15.4,.05),(18.5,.03),(20.5,.012),(24,0),(36,0),(36.4,.085),(39,.06),(42.8,.03),(43.3,0),(89,0)])
for i in range(26): put(X,bell(74+[0,2,4,7,9,12,14][int(rng.integers(0,7))],1.8),15.4+i*.11,.018,rng.uniform(-.8,.8))
def crack(d=.5): n=int(1.6*R); t=np.arange(n)/R; x=np.zeros(n); 
def tumble(d=2.2): # stone falling: many knocks and a rumble
    n=int(d*R); t=np.arange(n)/R; x=lp(rng.normal(size=n),240)*3.2*np.sin(np.pi*np.clip(t/d,0,1))**.7
    for _ in range(int(16*d)):
        i=int(rng.uniform(0,n*.8)); m=min(n-i,int(.18*R)); q=np.arange(m)/R; x[i:i+m]+=bp(rng.normal(size=int(.18*R)),180,1500)[:m]*np.exp(-q/.035)*rng.uniform(.4,1.6)
    return x
for at,g_,p_ in((34.2,.16,-.5),(37.4,.26,.5),(39.6,.30,-.4),(41.2,.34,.3),(42.6,.36,-.2)): put(X,tumble(),at,g_,p_)
n=int(1.6*R); t=np.arange(n)/R; sh=hp(rng.normal(size=n),2600)*np.exp(-t/.10)*1.2
for _ in range(30): i=int(rng.uniform(0,.7)**1.5*R); f=rng.uniform(1800,5200); q=np.arange(n-i)/R; sh[i:]+=.25*np.sin(2*np.pi*f*q)*np.exp(-q/.10)
put(X,sh,43.2,.30,.1); put(X,strike(.8)[::1]*1,43.2,.25)
for i in range(14): put(X,lp(rng.normal(size=int(.16*R)),420)*np.exp(-np.arange(int(.16*R))/R/.03),7.9+i*.86,.30,(-1)**i*.12) # slow heavy steps on grass
X=reverb(X,1.8,.16,6000); X[:,int(46.0*R):int(46.0*R)+int(1.6*R)]*=np.linspace(.25,0,int(1.6*R))**2; X*=curve([(0,0),(.8,1),(87,1),(88.6,0),(89,0)])
VOX={'green':2.0,'walk':7.6,'power':14.6,'dark':21.2,'storm':30.4,'held':35.6,'fade':39.4,'gone':49.6,'ruins':54.4,'plant':61.2,'home':67.0,'hope':75.0,'title':82.6}; import json
from scipy.signal import resample_poly
DUR=json.load(open('voice/dur.json')); V=np.zeros((2,N)); duck=np.ones(N)
for k_,at in VOX.items():
    sr,x=wavfile.read(f'voice/l_{k_}.wav'); x=x.astype(float); x=resample_poly(x,441,sr//100); x/=np.sqrt((x**2).mean()); x=hp(x,70); lo_=lp(x,220); x=x+.55*lo_; e=np.sqrt(np.convolve(x**2,np.ones(1800)/1800,'same')+1e-6); x=x/(e**.35); x/=np.sqrt((x**2).mean()); put(V,x,at,.77/1.0)
    a,z=int((at-.35)*R),int((at+DUR[k_]+.5)*R); w=np.ones(N); r_=int(.35*R); w[a:z]=0; w=np.convolve(w,np.ones(r_)/r_,'same'); duck=np.minimum(duck,w)
V=reverb(V,2.2,.13,3800); gd=.42+.58*duck; M*=gd; X*=.62+.38*duck
for nm,b,tg in(('Intro_Music',M,.105),('Intro_Sounds',X,.095),('Intro_Voice',V,.10)):
    b=hp(b,28); r=np.sqrt((b**2).mean()); b=b*tg/r; b=np.tanh(b*1.05)/1.05; b*=.93/max(.93,abs(b).max()); wavfile.write(f'intro/{nm}.wav',R,(b.T*32767).astype(np.int16)); subprocess.run(f'ffmpeg -y -loglevel error -i intro/{nm}.wav -c:a libvorbis -q:a 5 intro/{nm}.ogg',shell=True,check=True)
    print(nm,[round(float(np.sqrt((b[:,int(a*R):int(z*R)]**2).mean())),3) for a,z in((0,7),(7,20),(21,30),(30,46),(46.4,48),(50,60),(61,74),(75,81),(82,87))],abs(b).max())
