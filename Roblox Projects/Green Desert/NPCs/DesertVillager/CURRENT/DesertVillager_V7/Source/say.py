# Desert Villager and Treasure Keeper: every spoken line of the game, made with Kokoro-82M (Apache 2.0), a neural voice, phrase by phrase.
from kokoro_onnx import Kokoro
import soundfile as sf, numpy as np, json, re, hashlib
from scipy.signal import butter,sosfilt,resample_poly,fftconvolve
k=Kokoro('kokoro-v1.0.onnx','voices-v1.0.bin'); g=k.get_voice_style
MAN=(g('bm_fable')*.65+g('bm_george')*.35).astype(np.float32); LADY=g('af_heart')
# text as in the game (the key) , [(phrase, speed, pause after)] as spoken
V=[("Peace, traveler. Have a look at my wares.",[("Peace, traveler.",.84,.34),("Have a look at my wares.",.93,0)]),
("Fill your bottle at the pond, then pour it on the dry sand. A better tool waters more.",[("Fill your bottle at the pond, then pour it on the dry sand.",.95,.38),("A better tool... waters more.",.92,0)]),
("Every drop counts. The more you restore, the more the land gives back.",[("Every drop counts.",.86,.36),("The more you restore, the more the land gives back.",.93,0)]),
("This hourglass keeps the sun's time. Day or night, there's always work to do.",[("This hourglass keeps the sun's time.",.90,.40),("Day or night, there's always work to do.",.95,0)]),
("Welcome, welcome! Come closer, see what the oasis has to offer.",[("Welcome, welcome!",.92,.22),("Come closer! See what the oasis has to offer.",.97,0)]),
("Oh! A restorer! The sands have been waiting for you.",[("Oh! A restorer!",.90,.34),("The sands have been waiting for you.",.88,0)]),
("Back again, friend? The desert grows greener every day.",[("Back again, friend?",.96,.30),("The desert grows greener every day.",.92,0)]),
("A fine choice! May it carry much water.",[("A fine choice!",.92,.28),("May it carry much water.",.90,0)]),
("Splendid! The dunes won't know what hit them!",[("Splendid!",.90,.26),("The dunes won't know what hit them!",.98,0)]),
("Stronger already! The desert will thank you.",[("Stronger already!",.95,.28),("The desert will thank you.",.90,0)]),
("Ha! Now that is a proper tool.",[("Ha!",.95,.16),("Now that, is a proper tool.",.92,0)]),
("Not enough coins yet, friend. Restore more ground and come back.",[("Not enough coins yet, friend.",.93,.32),("Restore more ground, and come back.",.94,0)]),
("Patience. Every green patch brings a coin.",[("Patience...",.84,.40),("Every green patch brings a coin.",.93,0)]),
("Safe travels, restorer.",[("Safe travels, restorer.",.88,0)]),
("Mind the sandstorms out there!",[("Mind the sandstorms out there!",.95,0)]),
("Go well. Bring the desert back to life.",[("Go well.",.84,.36),("Bring the desert back to life.",.88,0)])]
K=[("Welcome to the Treasure Tent! Come in, look around.",[("Welcome to the Treasure Tent!",1.0,.24),("Come in, look around.",.97,0)]),
("Come in, come in! Every shelf here has a story.",[("Come in, come in!",1.03,.24),("Every shelf here has a story.",.94,0)]),
("Oh! What did you dig up? Show me!",[("Oh! What did you dig up?",1.0,.18),("Show me!",1.0,0)]),
("I see sand on your hands. You found something!",[("I see sand on your hands.",.95,.30),("You found something!",1.0,0)]),
("Dig up an artifact in the desert and bring it to me. I pay in coins.",[("Dig up an artifact in the desert, and bring it to me.",1.0,.30),("I pay in coins.",.95,0)]),
("Look for glints in the sand. The rarest ones hide the best.",[("Look for glints in the sand.",.95,.30),("The rarest ones hide the best.",.92,0)]),
("The first one of each kind goes on your shelf. Can you find all twelve?",[("The first one of each kind goes on your shelf.",1.0,.28),("Can you find all twelve?",.98,0)]),
("A dark shape on the shelf? That one's still out there.",[("A dark shape on the shelf?",.97,.28),("That one's still out there.",.92,0)]),
("Beautiful! Here are your coins.",[("Beautiful!",.94,.22),("Here are your coins.",1.0,0)]),
("A fine piece. The desert was hiding it well.",[("A fine piece.",.93,.28),("The desert was hiding it well.",.95,0)]),
("Ha! I knew you had a good eye.",[("Ha!",1.0,.14),("I knew you had a good eye.",1.0,0)]),
("A new one! It goes on your shelf right now.",[("A new one!",1.0,.20),("It goes on your shelf right now!",1.02,0)]),
("I've never had one of these. Look at it shine!",[("I've never had one of these.",.95,.26),("Look at it shine!",.95,0)]),
("All twelve! My friend, your collection is complete!",[("All twelve!",.98,.28),("My friend, your collection is complete!",.97,0)]),
("Happy digging!",[("Happy digging!",1.0,0)]),("Come back when your bag is heavy!",[("Come back when your bag is heavy!",.98,0)])]
SR=24000; rng=np.random.default_rng(5)
def trim(a):
    e=np.abs(a); w=np.where(e>.010*max(e.max(),.05)*2)[0]; a=a[max(0,w[0]-240):w[-1]+1700].copy(); a[:120]*=np.linspace(0,1,120); a[-1200:]*=np.linspace(1,0,1200)**1.5; return a
ir=np.zeros(int(.22*SR)); n=len(ir); t=np.arange(n)/SR; ir=rng.standard_normal(n)*np.exp(-t/.045); ir[:int(.006*SR)]=0; ir=sosfilt(butter(2,[300,3800],'band',fs=SR,output='sos'),ir); ir/=np.sqrt((ir**2).sum())
def finish(a,man):
    a=sosfilt(butter(2,75 if man else 120,'high',fs=SR,output='sos'),a)
    low=sosfilt(butter(1,240,'low',fs=SR,output='sos'),a); a=a+low*(.22 if man else .06)                     # warmth
    hi=sosfilt(butter(1,6200,'high',fs=SR,output='sos'),a); a=a-hi*.30                                        # the thin, digital top of the voice, softened
    env=np.sqrt(sosfilt(butter(1,9,'low',fs=SR,output='sos'),a*a).clip(1e-9)); ref=np.percentile(env,85); a=a*np.clip((env/ref),.25,None)**-.22   # gentle levelling
    a=np.concatenate([a,np.zeros(n)]); a=a+.075*fftconvolve(a,ir)[:len(a)]                                     # a tent round him, not a studio
    return a
def loud(a): import pyloudnorm as pl; m=pl.Meter(SR,block_size=.2); a=a*10**((-17-m.integrated_loudness(a))/20); return np.tanh(a*1.05)/1.05 if np.abs(a).max()>.95 else a
if __name__=='__main__':
    out={}
    for who,L,voice,lang in(('villager',V,MAN,'en-gb'),('keeper',K,LADY,'en-us')):
        buf=[np.zeros(int(.3*SR))]; pos=.3; idx=[]
        for key,ph in L:
            p=[]
            for t_,s,gap in ph: a,_=k.create(t_,voice=voice,speed=s,lang=lang); p+=[trim(a.astype(np.float64)),np.zeros(int(gap*SR))]
            a=loud(finish(np.concatenate(p),who=='villager')); sf.write(f'lines_{who}_{len(idx):02d}.wav',a.astype(np.float32),SR); d=len(a)/SR; idx.append([key,round(pos,3),round(d,3)]); buf+=[a,np.zeros(int(.5*SR))]; pos=sum(map(len,buf))/SR
        w=np.concatenate(buf); w48=resample_poly(w,2,1); sf.write(f'{who}.wav',w48.astype(np.float32),48000); out[who]=idx; print(who,round(len(w)/SR,1),'peak',round(float(np.abs(w).max()),2))
    json.dump(out,open('index.json','w'),indent=0)
