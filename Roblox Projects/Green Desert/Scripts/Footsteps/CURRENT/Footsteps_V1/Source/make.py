import subprocess,glob,numpy as np,os,scipy.signal as S,scipy.io.wavfile as W,json
SR=44100; rng=np.random.default_rng(7)
def load(f):
    return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar','44100','-f','f32le','-'],capture_output=True).stdout,np.float32).astype(float)
def env(x,ms=5):
    n=int(SR*ms/1000); return np.sqrt(np.convolve(x**2,np.ones(n)/n,'same'))
def filt(x,kind,f,o=2): return S.sosfilt(S.butter(o,f,kind,fs=SR,output='sos'),x)
def shelf(x,f,db): # high shelf
    lo=filt(x,'low',f,1); return lo+(x-lo)*10**(db/20)
# K-ish loudness of one step: high-passed, lifted above 1.5 kHz, energy over 150 ms
def loud(x):
    y=filt(shelf(x,1500,4),'high',60); e=np.convolve(y**2,np.ones(int(.12*SR))/(.12*SR),'full'); return 10*np.log10(e.max()+1e-12)
def split(x):
    e=env(x,8); on=e>10**(-66/20); segs=[]; i=0; idx=np.flatnonzero(np.diff(np.r_[0,on.astype(int),0]))
    for a,b in idx.reshape(-1,2):
        if segs and a-segs[-1][1]<.12*SR: segs[-1][1]=b
        else: segs.append([a,b])
    return [x[a:b] for a,b in segs if b-a>.12*SR]
def trim(x,L=.37,fade=.2):
    e=env(x,3); pk=e.max(); s=np.flatnonzero(e>pk*10**(-22/20))[0]; s=max(0,s-int(.004*SR)); x=x[s:s+int(L*SR)].copy()
    x=np.r_[x,np.zeros(int(L*SR)-len(x))]; n=int(.003*SR); x[:n]*=np.linspace(0,1,n)**2
    m=int(fade*SR); x[-m:]*=np.cos(np.linspace(0,np.pi/2,m))**2; return x
def late(x): # how loud a second hit after 130 ms is
    e=env(x,6); return 20*np.log10(e[int(.13*SR):].max()/e[:int(.11*SR)].max()+1e-9)
def best(segs,n,L=.37,maxlate=-5):
    c=[trim(s,L) for s in segs]; lv=np.array([loud(a) for a in c]); la=np.array([late(a) for a in c]); X=[]
    for a in c:
        P=np.abs(np.fft.rfft(a,32768))**2; f=np.fft.rfftfreq(32768,1/SR); X.append([10*np.log10(P[(f>=p)&(f<q)].sum()/P.sum()+1e-9) for p,q in((60,200),(200,800),(800,3000),(3000,12000))])
    X=np.array(X); d=np.abs(X-np.median(X,0)).mean(1)+.5*np.abs(lv-np.median(lv))+2*np.maximum(0,la-maxlate)
    o=np.argsort(d)[:n]; return [c[i] for i in sorted(o)]
def body(x,amt,f0=120,f1=68,tau=.032):
    t=np.arange(len(x))/SR; f=f1+(f0-f1)*np.exp(-t/.02); b=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/tau)*np.minimum(1,t/.004)
    e=env(x,3); at=int(np.argmax(e[:int(.09*SR)])*.6); b=np.r_[np.zeros(at),b][:len(x)]; return x+b*abs(x).max()*amt*rng.uniform(.85,1.15)
def add(a,b,g,at=0): # b under a, at `at` seconds, g relative loudness in dB
    b=np.r_[np.zeros(int(at*SR)),b][:len(a)]; b=np.r_[b,np.zeros(len(a)-len(b))]; return a+b*10**((loud(a)-loud(b)+g)/20)
def comp(x,amt=.45): # tame the peak, lift the grain a little
    e=env(x,4)+1e-5; g=(e/e.max())**(-amt*.35); g=np.minimum(g,2.2); return x*g/1.0
raw={n:split(load(f'raw/{n}.wav')) for n in('sand-walk','sand-run','grass-walk','gravel-walk','mud-walk','rock-walk','tile-walk','wood-walk','tall-grass-rustle')}
print({k:len(v) for k,v in raw.items()})
isl=lambda k:[load(f) for f in sorted(glob.glob(f'island/public/assets/audio/step_{k}_*.ogg'))]
cc='chatgpt-skills/secondquest/public/shared/sfx/cc0/'
ken=lambda k:[load(f) for f in sorted(glob.glob(cc+f'kenney_impact/footstep_{k}_*.ogg'))]
clo=[load(f) for f in sorted(glob.glob(cc+'haeldb_footsteps/step_cloth*.ogg'))]
N=6
sand=best(raw['sand-walk'],N+2); grass=best(raw['grass-walk'],N+2,maxlate=-8); grav=best(raw['gravel-walk'],8,.36); rock=best(raw['rock-walk'],N+2); tile=best(raw['tile-walk'],8,.36,-3)
wood=best(raw['wood-walk'],7,.36); rust=[trim(filt(r[int(.25*SR):],'high',900),.34,.22) for r in raw['tall-grass-rustle']]; mud=best(raw['mud-walk'],8,.34)
splash=[trim(filt(load(f'valle-morta/public/assets/audio/step_water_{i}.mp3'),'high',90),.5,.3) for i in(1,2)]; wisl=[trim(x,.4) for x in isl('water')]; iw=[trim(x,.36,.12) for x in isl('wood')]; ist=[trim(x,.36) for x in isl('stone')]
G={}
G['sand']=[body(shelf(comp(filt(x,'high',70)),5200,-3.5),.30) for x in sand]
G['shore']=[body(add(shelf(comp(filt(x,'high',70)),2300,-9),filt(mud[i%8],'low',4200),-5,.01),.42,110,62,.04) for i,x in enumerate(sand[::-1])]
G['grass']=[body(add(shelf(filt(x,'high',60),6000,-3),rust[i%len(rust)],-5,.012),.22) for i,x in enumerate(grass)]
G['dirt']=[body(add(filt(sand[(i+3)%8],'low',3000),filt(grav[i],'high',300),-3,.004),.5,115,66,.036) for i in range(8)]
G['rock']=[body(add(filt(x,'high',70),shelf(filt(sand[(i+2)%8],'high',700),4500,-4),-6,.008),.25) for i,x in enumerate(rock)]
G['stone']=[body(add(add(filt(x,'high',70),trim(ist[i%4],.36),-4,.0),filt(grav[(i+1)%8],'high',1600),-13,.015),.22,140,85,.028) for i,x in enumerate(tile)]
G['wood']=[body(add(filt(wood[i%7],'high',60),iw[(i+1)%4],-3,.0),.22,135,88,.045) for i in range(8)]
G['cloth']=[body(add(filt(trim(clo[i%4],.3,.12),'low',3800),trim(ken('carpet')[i%5],.3,.12),-2,.0),.25,100,62,.035) for i in range(8)]
G['water']=[body(add(wisl[i%4],S.resample(splash[i%2],int(len(splash[i%2])*(.86+.05*i))),-1 if i%2 else 1,.012),.12) for i in range(8)]
SLOT=.6; ORDER=['sand','shore','grass','dirt','rock','stone','wood','cloth','water']
out=[]; rep={}
TARGET=-20
for k in ORDER:
    v=[np.r_[x,np.zeros(max(0,int(.5*SR)-len(x)))][:int(.5*SR)] for x in G[k]]; steps=v[:N]
    lands=[]
    for j in range(2):
        a,b=v[(j*2+1)%8],v[(j*3+4)%8]; y=S.resample(a,int(len(a)*1.14))[:int(.5*SR)]; y=np.r_[y,np.zeros(int(.5*SR)-len(y))]; y=add(y,b,-2.5,.028); lands.append(body(y,.5,105,52,.06))
    med=np.median([loud(x) for x in steps]); r=[]
    for x,l in [(x,0) for x in steps]+[(x,3) for x in lands]:
        d=loud(x)-med; g=10**((TARGET+l+np.clip(d,-1.2,1.2)*(l==0)-loud(x))/20); y=x*g; r.append(y)
    rep[k]=r
    for y in r: out.append(np.r_[y,np.zeros(int(round(SLOT*SR))-len(y))])
x=np.concatenate(out); pk=abs(x).max(); print('peak before limiter',pk)
# soft limiter, then to -1.5 dB
x=np.tanh(x/pk*1.6)/np.tanh(1.6)*.84
W.write('Footsteps.wav',SR,(x*32767).astype(np.int16)); subprocess.run(['ffmpeg','-v','error','-y','-i','Footsteps.wav','-c:a','libvorbis','-q:a','7','Footsteps_Terrain.ogg'])
print('len',len(x)/SR,os.path.getsize('Footsteps_Terrain.ogg'))
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as P
fig,ax=P.subplots(9,2,figsize=(18,20),gridspec_kw={'width_ratios':[1,1]})
for i,k in enumerate(ORDER):
    s=x[int(i*8*SLOT*SR):int((i+1)*8*SLOT*SR)]; ax[i,0].plot(np.arange(len(s))/SR,s,lw=.4); ax[i,0].set_title(k); ax[i,0].set_ylim(-1,1); ax[i,1].specgram(s+1e-6*rng.normal(size=len(s)),1024,SR,noverlap=512,vmin=-120,vmax=-40); ax[i,1].set_ylim(0,12000)
    f=[]; 
    for j in range(8):
        y=s[int(j*SLOT*SR):int((j+1)*SLOT*SR)]; X=np.abs(np.fft.rfft(y))**2; fr=np.fft.rfftfreq(len(y),1/SR); f.append(int(fr[np.searchsorted(np.cumsum(X)/X.sum(),.5)]))
    print(k,'loud',[round(loud(s[int(j*SLOT*SR):int((j+1)*SLOT*SR)]),1) for j in range(8)],'centre',f)
P.tight_layout(); P.savefig('steps.png',dpi=50)
