# teleporter sounds: a swing that charges (1.05 s) and the leap (1.9 s), one file each. Desert harp, sand and air.
import numpy as np, soundfile as sf
R=44100; rg=np.random.default_rng(5)
def T(s): return np.arange(int(R*s))/R
def band(x,lo,hi):
    f=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/R); g=1/(1+(lo/np.maximum(q,1))**4)/(1+(q/hi)**4); return np.fft.irfft(f*g,len(x))
def sweepnoise(n,f0,f1,w=.5,env=None):
    out=np.zeros(n); K=24; x=rg.standard_normal(n); t=np.linspace(0,1,n)
    for k in range(K):
        c=f0*(f1/f0)**(k/(K-1)); b=band(x,c*(1-w/2),c*(1+w/2)); out+=b*np.exp(-((t-k/(K-1))*K/2.2)**2)
    return out/np.abs(out).max()
def pluck(f,s,br=.5):   # harp-like string
    n=int(R*s); p=int(R/f); b=band(rg.standard_normal(p*4),80,6000)[:p]; o=np.zeros(n); buf=b.copy()
    for i in range(0,n,p):
        m=min(p,n-i); o[i:i+m]=buf[:m]; buf=.996*(br*buf+(1-br)*np.roll(buf,1))
    return o*np.exp(-T(s)[:n]*2.2)
def put(a,b,at,g=1): i=int(at*R); m=min(len(b),len(a)-i); a[i:i+m]+=b[:m]*g
def room(x,s=.7,g=.28):
    n=int(R*s); ir=rg.standard_normal(n)*np.exp(-np.arange(n)/R*6.5); ir=band(ir,250,5000); L=len(x)+n; y=np.fft.irfft(np.fft.rfft(x,L)*np.fft.rfft(ir,L),L); y/=np.abs(y).max()+1e-9; o=np.zeros(L); o[:len(x)]=x; return o+y*g*np.abs(x).max()
def fin(x,s,name,pk=.8):
    n=int(R*s); x=np.pad(x,(0,max(0,n-len(x))))[:n]; f=int(.05*R); x[-f:]*=np.linspace(1,0,f); x[:60]*=np.linspace(0,1,60); x=np.tanh(x/np.abs(x).max()*1.3); x=x/np.abs(x).max()*pk; sf.write(name,x.astype(np.float32),R,format='OGG',subtype='VORBIS')
# swing
a=np.zeros(int(R*1.1)); w=sweepnoise(int(R*.42),420,2300); e=np.sin(np.linspace(0,np.pi,len(w)))**1.6; put(a,w*e,.20,.55)
t=T(1.0); g=np.sin(2*np.pi*(170*t+130*t**2))*.5+np.sin(2*np.pi*(255*t+195*t**2))*.3; put(a,g*(t**1.8)*np.minimum(1,(1.0-t)*18),0,.33)
for i,f in enumerate([293.66,369.99,440,554.37,587.33,739.99]): p=pluck(f*1.0,.7); put(a,p/np.abs(p).max(),.30+i*.105,.20+.035*i)
fin(room(a,.5,.2),1.15,'Teleport_Swing.ogg',.75)
# leap
b=np.zeros(int(R*1.9)); t=T(.5); th=np.sin(2*np.pi*(95*t-55*t**2))*np.exp(-t*9); put(b,th,0,.9)
w=sweepnoise(int(R*.75),3800,300,.7); put(b,w*np.exp(-np.linspace(0,1,len(w))*3.4),0,.5)
sand=band(rg.standard_normal(int(R*1.1)),2600,7500)*np.exp(-T(1.1)*3.6)*(1+.5*np.sin(2*np.pi*11*T(1.1))); put(b,sand/np.abs(sand).max(),.12,.13)
for i,f in enumerate([1174.66,880,739.99,587.33,880,1174.66]): p=pluck(f,1.3,.6); put(b,p/np.abs(p).max(),.04+i*.07,.24-.02*i)
t=T(1.5); c=sum(np.sin(2*np.pi*f*t+k)*np.exp(-t*2.4)*g for k,(f,g) in enumerate([(587.33,.5),(880,.35),(1174.66,.2),(293.66,.45)])); put(b,c*np.minimum(1,t*40),.05,.20)
fin(room(b,.9,.3),2.0,'Teleport_Leap.ogg',.8)
