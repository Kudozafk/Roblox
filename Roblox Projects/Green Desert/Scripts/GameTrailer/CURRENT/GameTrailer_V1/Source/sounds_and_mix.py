exec(open('syn.py').read())
import numpy as np
sr,m=wavfile.read('music.wav'); m=m.T.astype(float)/32767; X=np.zeros((2,N)); B=.625
def whoosh(d=.8,f0=300,f1=2600): n=int(d*R); t=np.linspace(0,1,n); return bp(rng.normal(size=n),f0,f1)*np.sin(np.pi*t**1.6)**1.5
def splash(d=1.1,br=5200): 
    n=int(d*R); t=np.arange(n)/R; x=bp(rng.normal(size=n),500,br)*np.exp(-t/.3)*np.minimum(1,t/.012)
    for _ in range(26): a=int(rng.uniform(0,.6)*n); k=int(.05*R); u=np.arange(k)/R; f=rng.uniform(500,1700); q=np.sin(2*np.pi*(f*u+f*4*u*u))*np.exp(-u/.014)*.35; x[a:a+k]+=q[:max(0,min(k,n-a))]
    return x
def boom(d=1.4): n=int(2.6*R); t=np.arange(n)/R; return np.sin(2*np.pi*(38*t+18*.12*(1-np.exp(-t/.12))))*np.exp(-t/.55)+lp(rng.normal(size=n),240)*3*np.exp(-t/d*2)
def spark(at,n=9,base=86,g=.03,st=.05):
    for i in range(n): put(X,bell(base+(0,4,7,12,16,19,24,28,31)[i%9],1.4),at+i*st,g,-.6+.15*i)
b=lambda x:x*B
put(X,splash(1.5,3800),b(6.5)+.45,.26); spark(b(8),9,86,.035)
for k in(10,12,14): put(X,splash(.9),b(k)+.06,.30,.1)
put(X,whoosh(1.0,200,3800),b(16)+.0,.5); put(X,splash(1.0,7000),b(16)+.25,.36)
for k in(18.3,19,19.7,20.4): put(X,splash(.6,6000),b(k),.16,.2); 
spark(b(19),9,88,.02)
put(X,lp(rng.normal(size=int(1.25*R)),700)*(.6+.4*np.sin(2*np.pi*46*np.arange(int(1.25*R))/R))*np.hanning(int(1.25*R)),b(22),.5,-.2)
put(X,boom(.8),b(28)+.15,.45); put(X,boom(1),b(29.5),.5); spark(b(29.5),9,84,.03); spark(b(31.5),9,88,.04,.06); put(X,boom(1),b(31.5)+.2,.45)
n=int(4.0*R); t=np.arange(n)/R; put(X,bp(rng.normal(size=n),180,1400)*(.6+.4*np.sin(2*np.pi*.7*t))*np.hanning(n)**.5,b(33.6),.34)
spark(b(36)+.1,5,90,.03,.12)
n=int(1.6*R); t=np.arange(n)/R; put(X,bp(rng.normal(size=n),60,2600)*np.exp(-t/.25)+lp(rng.normal(size=n),120)*4*np.exp(-t/.7),b(39)+.12,.6,.1)
for k in range(8): put(X,drum(90,.06,.5),b(40)+.02+k*.155,.16,-.2)
for k in(42,44,46): put(X,whoosh(.7),b(k)-.25,.34)
n=int(2.4*R); t=np.arange(n)/R; put(X,bp(rng.normal(size=n),300,5000)*np.minimum(1,t/.2)*np.clip((2.4-t)/.3,0,1),b(46),.20)
put(X,whoosh(1.2,150,2200),b(50),.5); put(X,splash(1.4),b(50)+.7,.34); put(X,boom(1.2),b(50)+2.05,.85); put(X,splash(1.2),b(50)+2.1,.3)
for i,f in enumerate((220,330,440)): put(X,np.sin(2*np.pi*f*np.arange(R)/R)*np.hanning(R),b(54.4),.07)
put(X,whoosh(1.5,200,5200),b(56)-.35,.6); put(X,whoosh(.9,300,4200),b(59)-.2,.5)
n=int(1.25*R); t=np.arange(n)/R; put(X,(bp(rng.normal(size=n),400,6500)+.5*np.sin(2*np.pi*70*t))*np.minimum(1,t/.08)*np.clip((1.25-t)/.15,0,1),b(61),.30)
put(X,boom(1.2),b(63)+.02,.7); put(X,boom(1.6),b(63)+1.1,.95); put(X,splash(1.6,6500),b(63)+1.12,.42)
put(X,whoosh(.9),b(66)-.3,.35); 
def firework(at,g,pan): 
    put(X,boom(.5),at,g,pan); n=int(.9*R); t=np.arange(n)/R; put(X,hp(rng.normal(size=n),3500)*np.exp(-t/.25)*(rng.random(n)>.985)*3,at+.12,g*.5,pan)
for at,g,p in((b(69)+.2,.22,-.4),(b(70.4),.2,.5),(b(72)+.5,.3,-.5),(b(72)+1.25,.26,.5),(b(72)+2.0,.24,0),(b(72)+2.8,.18,-.3)): firework(at,g,p)
spark(b(72)+.1,9,86,.03,.07)
mu=m[:,:N]; duck=np.ones(N)
for k in(63*B+1.1,50*B+2.05): i=int(k*R); w=int(.6*R); duck[i:i+w]*=1-.35*np.exp(-np.arange(w)/R/.2)
Y=mu*.80*duck+X*.55; Y=np.tanh(Y*1.05)/np.tanh(1.05); Y*=np.clip((49.9-T)/.8,0,1); Y/=np.abs(Y).max()/.9; wavfile.write('mix0.wav',R,(Y.T*32767).astype(np.int16))
