import subprocess,numpy as np,scipy.signal as S,scipy.io.wavfile as W,glob
SR=44100; rng=np.random.default_rng(3)
def load(f): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','1','-ar','44100','-f','f32le','-'],capture_output=True).stdout,np.float32).astype(float)
def filt(x,k,f,o=2): return S.sosfiltfilt(S.butter(o,f,k,fs=SR,output='sos'),x)
def env(x,ms): n=int(SR*ms/1000); return np.sqrt(np.convolve(x**2,np.ones(n)/n,'same'))
def aloud(x): # A-weighted level, dB
    X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR)+1e-6; f2=f*f
    A=(12194**2*f2**2)/((f2+20.6**2)*np.sqrt((f2+107.7**2)*(f2+737.9**2))*(f2+12194**2))*1.2589
    return 10*np.log10((np.abs(X*A)**2).sum()*2/len(x)**2)
L=int(6*SR); fly=load('dragonfly.mp3')[int(.16*SR):int(2.24*SR)]
fly=filt(filt(fly,'high',260),'low',3600); e=env(fly,5)+1e-4; fly*=np.minimum((e/np.median(e))**-.62,3) # the clicks tamed, the beat kept
fly/=np.sqrt((fly**2).mean())
def lay(src,out,seg,gain,fade=.14): # overlapped random pieces round a loop
    n=int(seg*SR); m=int(fade*SR); w=np.ones(n); r=np.sin(np.linspace(0,np.pi/2,m)); w[:m]=r; w[-m:]=r[::-1]; k=int(round(L/(n-m))); hop=L/k
    for i in range(k):
        a=rng.integers(0,len(src)-n); p=src[a:a+n]*w*gain*rng.uniform(.88,1.1); idx=(int(i*hop)+np.arange(n))%L; out[idx]+=p
x=np.zeros(L); lay(fly,x,.9,1.0)
# soft flaps: feathers and cloth, about ten a second, never evenly
b=filt(load('birdflutter.ogg'),'low',2600); cl=[filt(load(f),'low',2200) for f in sorted(glob.glob('chatgpt-skills/secondquest/public/shared/sfx/cc0/haeldb_footsteps/step_cloth*.ogg'))]
gr=[b[int(a*SR):int((a+.1)*SR)] for a in(.03,.17,.29,.36,.5)]+[c[np.argmax(env(c,8))-int(.03*SR):][:int(.1*SR)] for c in cl]
t=0
while t<6:
    g=gr[rng.integers(len(gr))]; g=g*np.hanning(len(g)); g=g/(np.sqrt((g**2).mean())+1e-9)*rng.uniform(.5,1.0); idx=(int(t*SR)+np.arange(len(g)))%L; x[idx]+=g*1.1; t+=rng.uniform(.075,.125)
s=1+.18*np.sin(2*np.pi*np.arange(L)/SR/3)+.1*np.sin(2*np.pi*np.arange(L)/SR/1.5+1); x*=s
x=np.r_[x,x,x]; x=filt(x,'low',4200,1)[L:2*L]; x=np.tanh(x/3)*3
old=load('oldwings.ogg'); o=aloud(old)+20*np.log10(.32); x/=abs(x).max(); x*=.7
VOL=.3; n=aloud(x)+20*np.log10(VOL); print('old in game %.1f dBA, new at %.2f: %.1f'%(o,VOL,n),'peak',abs(x).max())
W.write('ScarabWings.wav',SR,(x*32767).astype(np.int16)); subprocess.run(['ffmpeg','-v','error','-y','-i','ScarabWings.wav','-c:a','libvorbis','-q:a','6','ScarabWings_Flutter.ogg']); print('seam',abs(x[0]-x[-1]),'max step',abs(np.diff(x)).max())
