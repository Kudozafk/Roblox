# Firework sounds made from scratch (numpy): launches, booms, crackle, glitter, one deep finale. One file, each clip in its own slot.
import numpy as np, soundfile as sf, json
from scipy.signal import butter,sosfilt,fftconvolve
SR=44100; R=np.random.default_rng(12)
def bp(x,a,b,o=2): return sosfilt(butter(o,[a,b],'band',fs=SR,output='sos'),x)
def lp(x,a,o=2): return sosfilt(butter(o,a,'low',fs=SR,output='sos'),x)
def hp(x,a,o=2): return sosfilt(butter(o,a,'high',fs=SR,output='sos'),x)
T=lambda s:np.arange(int(s*SR))/SR
def valley(sec=2.6,seed=1):    # the echo off the canyon walls: a few slaps, then a dark tail
    r=np.random.default_rng(seed); t=T(sec); h=r.standard_normal(len(t))*np.exp(-t/.55); h=lp(h,1500,1)*.05
    for d,g in((.0,1),(.19,.22),(.34,.16),(.52,.12),(.83,.07)): i=int(d*SR); h[i]+=g
    return h
def norm(x,p): return x/np.abs(x).max()*p
def boom(size,seed,sec=3.0):
    r=np.random.default_rng(seed); t=T(sec); n=r.standard_normal(len(t)); f0,f1=(92,34) if size>1 else (125,48); ph=2*np.pi*np.cumsum(f1+(f0-f1)*np.exp(-t/.07))/SR
    x=np.sin(ph)*np.exp(-t/(.24*size))*1.15+lp(n,420*1/size**.4,2)*np.exp(-t/(.20*size))*3.2+bp(n,500,2600,1)*np.exp(-t/.055)*1.1+hp(n,2500,1)*np.exp(-t/.012)*.45
    x*=np.minimum(1,t/.0015); y=fftconvolve(np.tanh(x*1.1),valley(seed=seed))[:len(t)]; y*=np.minimum(1,(t[-1]-t)/.5); return norm(y,.9)
def crackle(sec,rate,seed,lo=1800,hi=9000):
    r=np.random.default_rng(seed); t=T(sec); x=np.zeros(len(t)); env=lambda q:np.interp(q,[0,.10,.45,1],[0,1,.75,0])
    for k in range(int(rate*sec)):
        q=r.random(); 
        if r.random()>env(q): continue
        i=int(q*(len(t)-900)); m=int(r.uniform(90,420)); c=r.standard_normal(m)*np.exp(-np.arange(m)/(m*.22)); x[i:i+m]+=c*r.uniform(.15,1)**1.6
    x=bp(x,lo,hi,1); y=fftconvolve(x,valley(1.2,seed)*np.r_[1,np.full(int(1.2*SR)-1,.6)])[:len(t)]; return norm(y*np.minimum(1,(t[-1]-t)/.3),.6)
def launch(seed,sec=1.5):
    r=np.random.default_rng(seed); t=T(sec); n=r.standard_normal(len(t)); y=np.zeros(len(t)); f=np.interp(t,[0,sec],[700,2300])
    ph=2*np.pi*np.cumsum(f*(1+.012*np.sin(2*np.pi*23*t+r.uniform(0,6))))/SR; wh=(np.sin(ph)+.3*np.sin(2*ph))*np.interp(t,[0,.15,.9,sec],[0,.25,.6,0])*.14
    y=bp(n,350,2400,1)*np.interp(t,[0,.03,.4,sec],[0,1,.45,0])*.7+wh; th=np.sin(2*np.pi*np.cumsum(60+80*np.exp(-t/.03))/SR)*np.exp(-t/.07); return norm(y+th*.9,.55)
clips={'Launch1':launch(1),'Launch2':launch(2,1.3),'Boom1':boom(1,3),'Boom2':boom(1.25,4),'Boom3':boom(.8,5,2.4),'Big':boom(2.1,6,4.2),'Crackle1':crackle(2.2,95,7),'Crackle2':crackle(1.7,150,8,2600,11000),'Glitter':crackle(3.0,230,9,4200,14000)*.8}
buf=[np.zeros(int(.2*SR))]; ix={}
for k,c in clips.items(): ix[k]=[round(sum(map(len,buf))/SR,3),round(len(c)/SR,3)]; buf+=[c,np.zeros(int(.25*SR))]
sf.write('Fireworks.wav',np.concatenate(buf).astype(np.float32),SR); json.dump(ix,open('fw.json','w')); print(ix)
