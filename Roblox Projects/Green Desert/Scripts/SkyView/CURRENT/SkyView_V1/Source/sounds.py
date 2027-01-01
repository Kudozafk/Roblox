import numpy as np, subprocess
from scipy.signal import butter,sosfilt
SR=44100; rng=np.random.default_rng(5)
def noise(n): return rng.standard_normal(n)
def sweep(n,f,q=.9):   # band of wind whose pitch moves: a state variable filter, run per sample in blocks
    x=noise(n); lo=bp=0.; out=np.empty(n); k=1/q
    g=np.tan(np.pi*np.clip(f,20,9000)/SR)
    for i in range(n):
        hp=(x[i]-(k+g[i])*bp-lo)/(1+g[i]*(g[i]+k)); b=hp*g[i]+bp; l=b*g[i]+lo; bp=b+hp*g[i]; lo=l+b*g[i]; out[i]=b
    return out
def env(t,p): return np.interp(t,[a for a,_ in p],[b for _,b in p])
def save(name,L,R,peak):
    s=np.stack([L,R],1); s=s/np.abs(s).max()*peak; (s*32767).astype('<i2').tofile('t.raw')
    subprocess.run(['ffmpeg','-y','-v','error','-f','s16le','-ar',str(SR),'-ac','2','-i','t.raw','-c:a','libvorbis','-q:a','5',name],check=True)
def whoosh(T,fp,ap,name,thump=0,shim=None,peak=.8):
    n=int(T*SR); t=np.arange(n)/SR; f=env(t,fp); a=env(t,ap)**1.5
    c=sweep(n,f); l=c*.75+sweep(n,f*.82)*.5; r=c*.75+sweep(n,f*1.2)*.5
    low=np.sin(2*np.pi*np.cumsum(env(t,[(0,62),(T,38)]))/SR)*np.exp(-t*5)*thump
    L=l*a+low; R=r*a+low
    if shim:
        for i,m in enumerate(shim):   # a few glass notes as the view opens up
            s0=int((.45*T+i*.09)*SR); q=t[:n-s0]; note=np.sin(2*np.pi*m*q)*np.exp(-q*2.6)+.35*np.sin(2*np.pi*m*2.01*q)*np.exp(-q*4)
            pan=.3+.4*(i%2); L[s0:]+=note*.16*(1-pan)*np.minimum(q*60,1); R[s0:]+=note*.16*pan*np.minimum(q*60,1)
    fade=np.clip((T-t)/.15,0,1); save(name,L*fade,R*fade,peak)
whoosh(1.7,[(0,260),(.55,1500),(1.1,900),(1.7,500)],[(0,0),(.1,.35),(.5,1),(1,.45),(1.7,0)],'Sky_Rise.ogg',.5)
whoosh(3.0,[(0,220),(.9,1900),(1.8,1100),(3,600)],[(0,0),(.15,.3),(.85,1),(1.7,.4),(3,0)],'Sky_World.ogg',.6,[587.3,740,880,1174.7,1480,1760])
whoosh(1.8,[(0,700),(.8,2100),(1.35,700),(1.8,200)],[(0,0),(.3,.4),(1,1),(1.35,.5),(1.8,0)],'Sky_Dive.ogg',.0)
T=10;n=T*SR;m=n+SR*2; t=np.arange(m)/SR
def w(ph): return sweep(m,420+170*np.sin(2*np.pi*t/5+ph)+90*np.sin(2*np.pi*t/3.33+ph*2),.7)*(.62+.25*np.sin(2*np.pi*t/5+ph+1))
L,R=w(0),w(1.3)
def loop(x): f=np.linspace(0,1,SR*2); y=x[:n].copy(); y[:SR*2]=x[:SR*2]*np.sqrt(f)+x[n:]*np.sqrt(1-f); return y
save('Sky_Wind.ogg',loop(L),loop(R),.6)
