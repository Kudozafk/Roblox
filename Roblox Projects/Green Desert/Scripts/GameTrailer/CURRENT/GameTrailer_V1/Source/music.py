# the trailer's own score: 96 bpm, D major, 18 bars + a final chord. Every cut of the film sits on one of its beats.
exec(open('syn.py').read())
B=60/96; BAR=4*B; M=np.zeros((2,N)); P=np.zeros((2,N)); t0=0.0
def at(bar,beat=0): return t0+bar*BAR+beat*B
def strings(ms,bar,bars,g=.2,br=1600,a=.35): 
    for m in ms: put(M,pad(m,bars*BAR+.7,a,.9,br),at(bar),g,(m%5-2)*.22)
def stac(m,tm,g=.16,d=.22,pan=0):
    n=int((d+.15)*R); t=np.arange(n)/R; f=hz(m); x=sum(np.sin(2*np.pi*f*(1+e)*k*t+k)/k**1.1 for e in(-.004,.003) for k in range(1,11)); put(M,lp(x,2600+m*22)*np.minimum(1,t/.008)*np.exp(-t/(d*.55)),tm,g*.35,pan)
def taiko(tm,g,f=58,d=.5): put(P,drum(f,d,.5),tm,g)
def clap(tm,g): n=int(.35*R); t=np.arange(n)/R; put(P,bp(rng.normal(size=n),900,5200)*(np.exp(-t/.05)+.6*np.exp(-np.abs(t-.018)/.006)),tm,g,.1)
def shaker(tm,g,pan): n=int(.09*R); t=np.arange(n)/R; put(P,hp(rng.normal(size=n),6000)*np.sin(np.pi*t/t[-1])**2,tm,g,pan)
def cym(tm,g,d=2.6,rev=False):
    n=int(d*R); t=np.arange(n)/R; x=hp(rng.normal(size=n),3800)*np.exp(-t/(d*.3)); x=x[::-1] if rev else x; put(P,x,tm-(d if rev else 0),g)
def sub(tm,g=.5,f0=70,f1=30,d=2.2): n=int(d*R); t=np.arange(n)/R; put(P,np.sin(2*np.pi*(f1*t+(f0-f1)*.35*(1-np.exp(-t/.35))))*np.exp(-t/.8),tm,g)
def riser(tm,d,g): n=int(d*R); t=np.linspace(0,1,n); x=rng.normal(size=n); y=np.zeros(n); k=8
for_=None
def lead(notes,bar,g=.15,oct=0): # a horn and a violin line together
    for b,m,d in notes:
        put(M,brass(m+oct,d*B+.25,.06),at(bar,b),g*1.25,-.15); n=int((d*B+.3)*R); t=np.arange(n)/R; f=hz(m+12+oct)*(1+.006*np.clip((t-.2)/.3,0,1)*np.sin(2*np.pi*5.4*t)); ph=2*np.pi*np.cumsum(f)/R; x=sum(np.sin(k*ph)/k**1.25 for k in range(1,9)); put(M,lp(x,5200)*adsr(n,.07,2,.9,.22),at(bar,b),g*.34,.25)
C={'D':(50,57,62,66,69),'Bm':(47,54,59,62,66),'G':(43,50,55,59,62),'A':(45,52,57,61,64),'Em':(40,47,55,59,64),'F#m':(42,49,54,57,61),'Gm':(43,50,55,58,62),'Bb':(46,53,58,62,65)}
# bars 0-1: dead desert. a low drone, one lonely flute
dr=sum(np.sin(2*np.pi*hz(m)*T*(1+d))/(i*.5+1) for i,(m,d) in enumerate(((26,0),(38,.002),(38,-.0025),(45,.001)))); M+=np.array([dr,np.roll(dr,300)])*curve([(0,0),(1.2,.07),(4.6,.07),(5.6,0),(50,0)])
flute([(at(0,1.0),69,1.1),(at(0,2.8),70,.35),(at(0,3.4),69,.6),(at(1,.4),66,.8),(at(1,1.8),62,1.3)],M,.16,.5,-.1,.011)
taiko(at(0),.35,44,.9); taiko(at(1),.35,44,.9)
# bar 2: the first drop. harp runs up, strings open
for i,m in enumerate((62,66,69,74,76,78,81,86)): put(M,pluck(m,2.8,.55),at(2)+i*.075,.20,-.5+.14*i)
put(M,bell(86,4),at(2),.10,.2); strings((50,57,62,66),2,1,.24,1200,.6); cym(at(3),.16,2.2,True)
for i in range(8): taiko(at(2,2+i*.25),.06+.045*i,80,.14)
# A: bars 3-6, the theme, drive. B: 7-9, mystery and storm. C: 10-12, rides, faster. D: 13-16, the great turn. 17: end
prog={3:'D',4:'A',5:'Bm',6:'G',7:'Em',8:'Bb',9:'A',10:'D',11:'Bm',12:'G',13:'A',14:'D',15:'A',16:'Bm',17:'G'}
for b in range(3,18):
    c=C[prog[b]]; hot=1.0 if b>=10 else .8; dark=b in(7,8)
    put(M,pad(c[0]-12,BAR+.3,.03,.3,420),at(b),.5*hot); 
    strings(c[1:],b,1,.15*hot,1300 if dark else 1900+80*b,.08)
    for i in range(16): # the string engine
        m=c[(0,2,1,2,3,2,1,2)[i%8]]+12; stac(m,at(b,i*.25),(.30 if i%4==0 else .20)*hot,.2,(-.4 if i%2 else .4))
    kit=[(0,.9),(1.5,.5),(2,.55),(2.75,.45),(3.5,.5)] if not dark else [(0,.8),(.75,.5),(1.5,.6),(2.25,.5),(3,.7),(3.5,.5),(3.75,.5)]
    for bt,v in kit: taiko(at(b,bt),.62*v*hot,54 if bt in(0,2) else 76,.45)
    if not dark:
        for bt in(1,3): clap(at(b,bt),.26*hot)
    for i in range(8): shaker(at(b,i*.5+(0 if i%2==0 else .03)),.05*hot,.5 if i%2 else -.5)
for b in(3,6.99,10,13.99): cym(at(b),.24,3)
for b in(3,10,14): sub(at(b),.55)
for b in(7,10,14): cym(at(b),.20,1.25,True)
lead([(0,74,1.5),(1.5,73,.5),(2,74,1),(3,69,1)],3); lead([(0,76,1.5),(1.5,74,.5),(2,73,1),(3,69,1)],4); lead([(0,74,1),(1,78,1),(2,81,1.5),(3.5,79,.5)],5); lead([(0,79,1),(1,78,1),(2,76,1),(3,74,.9)],6)
for m in(64,67,71,76): x=pad(m,BAR*1.0,.5,.3,2400); put(M,x*(.65+.35*np.sin(2*np.pi*9*np.arange(len(x))/R)),at(7),.26,(m%3-1)*.5)
for m in(65,70,74,77): x=pad(m,BAR*1.0,.2,.3,3000); put(M,x*(.65+.35*np.sin(2*np.pi*11*np.arange(len(x))/R)),at(8),.28,(m%3-1)*.5)
for m in(46,53,58): put(M,brass(m,BAR),at(8),.30)
lead([(0,69,.5),(.5,73,.5),(1,76,1),(2,79,1),(3,81,.95)],9,.16)
lead([(0,81,1.5),(1.5,78,.5),(2,81,1),(3,86,1)],10,.16); lead([(0,85,.75),(.75,83,.75),(1.5,78,1.5),(3,83,1)],11,.16); lead([(0,83,1),(1,81,.5),(1.5,79,1.5),(3,78,1)],12,.16); lead([(0,76,1),(1,81,1),(2,85,.95)],13,.17)
for i in range(12): taiko(at(13,3-.0+i/12),.10+.05*i,90-2*i,.12)
lead([(0,86,1.5),(1.5,85,.5),(2,86,1),(3,81,1)],14,.18); lead([(0,88,1.5),(1.5,86,.5),(2,85,1),(3,81,1)],15,.18); lead([(0,86,1),(1,90,1),(2,93,1.5),(3.5,91,.5)],16,.17); lead([(0,91,1),(1,90,1),(2,88,1),(3,86,.9)],17,.17)
for b in(14,15,16,17):
    for m in C[prog[b]][:3]: put(M,brass(m,BAR+.1),at(b),.24,(m%3-1)*.4)
    for i in range(8): put(M,bell(C[prog[b]][2+i%3]+24,1.4),at(b,i*.5),.018,-.5+.14*i)
# the last chord, under the logo
e=at(18)
for m in(38,45,50,57,62,66,69,74,81): put(M,pad(m,4.8,.02,2.6,2600),e,.27,(m%5-2)*.25)
for m in(50,57,62,66): put(M,brass(m,2.6),e,.32,(m%3-1)*.4)
for i,m in enumerate((62,66,69,74,78,81,86,90)): put(M,pluck(m,3.6,.55),e+.05+i*.07,.17,-.5+.14*i)
taiko(e,1.0,46,1.0); sub(e,.8); cym(e,.34,4); put(M,bell(86,5),e+.6,.08,.3); put(M,bell(90,4),e+.9,.05,-.3)
M=reverb(M,2.4,.34); P=reverb(P,1.6,.16,4200); X=M*.95+P*.95
# a soft glue, then a limit
env=np.sqrt(np.maximum(lp((X**2).sum(0),6),1e-9)); X*=1/np.maximum(1,(env/.62)**.45); X=np.tanh(X*1.05)
X*=curve([(0,0),(.3,1),(e+3.2,1),(e+4.9,0),(50,0)]); X/=np.abs(X).max()/.92
wavfile.write('music.wav',R,(X.T*32767).astype(np.int16)); print('end',e,'len',e+4.9); print([round(float(np.sqrt((X[:,int(at(b)*R):int(at(b+1)*R)]**2).mean())),3) for b in range(19)])
