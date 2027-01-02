import numpy as np, subprocess
from scipy.io import wavfile
from scipy.signal import butter,sosfilt,fftconvolve
R=44100; LEN=50.0; N=int(R*LEN); rng=np.random.default_rng(5); T=np.arange(N)/R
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
