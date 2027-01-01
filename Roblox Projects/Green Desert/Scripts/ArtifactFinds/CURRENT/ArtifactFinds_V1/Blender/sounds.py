"""Original sounds of the five finds (2027-01-01), synthesised, each timed to its scene (Shared.Artifacts.FindConfig). No samples."""
import numpy as np, subprocess, wave, os
os.chdir(os.path.dirname(os.path.abspath(__file__))); SR = 44100; rng = np.random.default_rng(12)
from scipy.signal import fftconvolve, butter, sosfilt
def T(s): return np.arange(int(SR * s)) / SR
def noise(n): return rng.standard_normal(n)
def bp(x, lo, hi): return sosfilt(butter(2, [lo, hi], 'bandpass', fs=SR, output='sos'), x)
def lp(x, f): return sosfilt(butter(2, f, fs=SR, output='sos'), x)
def osc(f): return np.sin(2 * np.pi * np.cumsum(np.asarray(f, float)) / SR)
N = {n: i for i, n in enumerate(['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'])}
def hz(n): return 440 * 2 ** ((N[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12)
class Mix:
    def __init__(s, sec): s.x = np.zeros((int(SR * sec), 2)); s.sec = sec
    def add(s, at, y, g=1, pan=0):
        i = int(at * SR); y = y[:max(0, len(s.x) - i)]; s.x[i:i + len(y), 0] += y * g * np.sqrt((1 - pan) / 2) * 1.414; s.x[i:i + len(y), 1] += y * g * np.sqrt((1 + pan) / 2) * 1.414
    def room(s, sec=1.6, wet=.25):
        n = int(SR * sec); t = np.arange(n) / SR
        for c in (0, 1): ir = noise(n) * np.exp(-t * 5.5 / sec) * np.clip(t / .012, 0, 1); ir /= np.sqrt((ir ** 2).sum()); s.x[:, c] += wet * fftconvolve(s.x[:, c], lp(ir, 6500))[:len(s.x)]
    def save(s, name, peak=.9, fade=.3):
        f = int(SR * fade); s.x[-f:] *= np.linspace(1, 0, f)[:, None]; x = s.x / np.abs(s.x).max(); x = np.tanh(x * 1.5); x = x / np.abs(x).max() * peak
        w = wave.open(f'out/{name}.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f'out/{name}.wav', '-c:a', 'libvorbis', '-q:a', '5', f'out/{name}.ogg'], check=True); os.remove(f'out/{name}.wav')
def bell(f, d=1.2, b=1.): t = T(d); return sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * k / d * 4) for r, a, k in ((1, 1, 1), (2.0, .45 * b, 1.5), (3.01, .25 * b, 2.2), (4.2, .18 * b, 3.2), (6.8, .08 * b, 5))) * np.clip(t / .003, 0, 1)
def pluck(f, d=.7): # an oud-like string
    n = int(SR / f); buf = lp(noise(n * 4), 5000)[-n:]; out = np.empty(int(SR * d)); 
    for i in range(0, len(out), n): m = min(n, len(out) - i); out[i:i + m] = buf[:m]; buf = .996 * .5 * (buf + np.roll(buf, 1))
    return out / np.abs(out).max() * np.clip((d - T(d)) / .08, 0, 1)[:len(out)]
def brass(f, d, soft=.05): t = T(d); v = 1 + .004 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t - .25, 0, 1); e = np.clip(t / soft, 0, 1) * np.clip((d - t) / .15, 0, 1) * (.75 + .25 * np.exp(-t * 5)); return sum(osc(f * v * k * (1 + .0015 * (k % 3 - 1))) * .9 ** k / k ** .75 * np.clip(t / (soft * k * .5), 0, 1) for k in range(1, 11)) * e * .5
def choir(f, d, att=.6): # many soft voices, "ah"
    t = T(d); y = np.zeros(len(t))
    for k in range(6): dt = 1 + rng.uniform(-.006, .006); ph = rng.uniform(0, 6); vib = 1 + .005 * np.sin(2 * np.pi * rng.uniform(4.6, 5.8) * t + ph); saw = sum(np.sin(2 * np.pi * np.cumsum(f * dt * vib) * h / SR + ph * h) / h for h in range(1, 13) if f * h < 7000); y += bp(saw, 550, 1250) * 1.3 + bp(saw, 2300, 3200) * .35 + lp(saw, 500) * .5
    return y / 6 * np.clip(t / att, 0, 1) ** 1.2 * np.clip((d - t) / .5, 0, 1)
def boom(d=1.6, f=42, k=3): t = T(d); return osc(f + 110 * np.exp(-t * 22)) * np.exp(-t * k) + bp(noise(len(t)), 60, 900) * np.exp(-t * 9) * .5
def frame_drum(hi=0): t = T(.45); return osc((150 if hi else 82) * (1 + .6 * np.exp(-t * 40))) * np.exp(-t * (16 if hi else 11)) + bp(noise(len(t)), 900 if hi else 300, 6000 if hi else 2000) * np.exp(-t * (38 if hi else 24)) * (.8 if hi else .35)
def dirt(d=.5, g=1): # clods and sand
    t = T(d); y = bp(noise(len(t)), 500, 5200) * np.exp(-t * 9) * .7 + lp(noise(len(t)), 260) * np.exp(-t * 14) * 1.6
    for _ in range(10): i = rng.integers(0, int(len(t) * .7)); m = int(SR * rng.uniform(.01, .03)); m = min(m, len(t) - i); y[i:i + m] += bp(noise(m + 200), 800, 3000)[200:] * np.hanning(m) * rng.uniform(.5, 1.6)
    return y * g
def whoosh(d, lo=300, hi=3800, mid=.5): t = T(d); u = t / d; e = np.exp(-((u - mid) / .2) ** 2); n = noise(len(t)); a = bp(n, lo, lo * 3); b = bp(n, hi * .5, hi); return (a * (1 - e) + b * e) * e
def riser(d, f0=110, f1=880): t = T(d); u = t / d; y = sum(osc(f0 * (f1 / f0) ** (u ** 1.4) * k) / k for k in (1, 1.005, 2.01, 3)) * u ** 2 * .5; n = noise(len(t)); return y * (.6 + .4 * np.sin(2 * np.pi * np.cumsum(5 + 16 * u) / SR)) + bp(n, 2000, 9000) * u ** 3 * .7
def sparkle(m, at, d, notes, g=.12, n=30):
    for _ in range(n): u = rng.random() ** 1.2; m.add(at + u * d, bell(hz(notes[rng.integers(len(notes))]), .5), g * (1 - u * .6) * rng.uniform(.5, 1), rng.uniform(-.8, .8))
# ---------- Common, 1.5 s: earth, one soft glint
m = Mix(2.2); m.add(0, dirt(.5), .8); m.add(.12, dirt(.4), .4, .3); m.add(.52, bell(hz('E6'), .9), .35, -.2); m.add(.62, bell(hz('B6'), 1.0), .25, .25); m.add(.95, pluck(hz('E4'), .8), .4); m.add(1.06, pluck(hz('B4'), .9), .35); m.room(.9, .2); m.save('Find_Common', .8)
# ---------- Uncommon, 2.5 s: a swirl, two flashes, a cheerful turn
m = Mix(3.3); m.add(0, dirt(.5), .8); m.add(.15, whoosh(1.0, 400, 3000, .6), .5)
for i, n in enumerate(('D5', 'F#5', 'A5', 'D6')): m.add(.35 + i * .11, bell(hz(n), .9), .3, -.5 + i * .33)
for t in (.88, 1.10): m.add(t, bell(hz('A6'), .8), .42); m.add(t, frame_drum(1), .5)
for i, (t, n) in enumerate(((1.12, 'D4'), (1.28, 'A4'), (1.44, 'D5'), (1.60, 'F#5'), (1.76, 'A5'))): m.add(t, pluck(hz(n), .9), .55, (-1) ** i * .3); m.add(t, frame_drum(i % 2), .55)
m.add(1.76, brass(hz('D4'), .9), .3); m.add(1.76, brass(hz('F#4'), .9), .25); m.add(1.76, brass(hz('A4'), .9), .25); sparkle(m, 1.76, .9, ('D6', 'F#6', 'A6'), .12, 14); m.room(1.1, .22); m.save('Find_Uncommon')
# ---------- Rare, 3.5 s: springs up, a ring of light, an arpeggio over a drum
m = Mix(4.6); m.add(0, dirt(.5), .9); m.add(.05, whoosh(.55, 300, 5000, .7), .8); m.add(.32, boom(1.0, 55, 5), .5); scale = ('A3', 'C#4', 'E4', 'A4', 'C#5', 'E5', 'A5', 'C#6', 'E6')
for i, n in enumerate(scale): m.add(.42 + i * .085, bell(hz(n), 1.1, .8), .3, np.sin(i) * .6)
m.add(.45, choir(hz('A4'), 1.6, .5), .35, -.3); m.add(.45, choir(hz('E5'), 1.6, .5), .25, .3)
for i, t in enumerate((1.18, 1.36, 1.52, 1.70, 1.93, 2.20)): m.add(t, frame_drum(i % 2), .7); m.add(t, pluck(hz(('A3', 'E4', 'C#4', 'E4', 'A4', 'E4')[i]), .6), .5, (-1) ** i * .3)
m.add(1.6, whoosh(.7, 500, 4000, .5), .45, .4); m.add(2.34, boom(1.4, 60, 4), .9)
for n, g in (('A3', .4), ('C#4', .34), ('E4', .34), ('A4', .34), ('E5', .22)): m.add(2.36, brass(hz(n), 1.5), g)
m.add(2.36, choir(hz('A5'), 1.7, .1), .25); sparkle(m, 2.36, 1.5, ('A6', 'C#6', 'E6', 'E7'), .15, 34)
for t in (2.56, 2.72, 2.90): m.add(t, frame_drum(1), .6)
m.room(1.4, .26); m.save('Find_Rare')
# ---------- Legendary, 5 s: the ground cracks, it circles, holds its breath, then a fanfare with a beat to dance to
m = Mix(7.0); t = T(.9); m.add(0, lp(noise(len(t)), 120) * np.clip(t / .3, 0, 1) * np.clip((.9 - t) / .3, 0, 1), 2.2)
for c in (.05, .17, .26, .38): m.add(c, dirt(.35), .9, rng.uniform(-.5, .5))
m.add(.1, riser(.45, 90, 500), .5); m.add(.50, boom(1.6, 46, 3), 1.0); m.add(.5, bell(hz('D6'), 1.6), .3)
for k, s in enumerate((.62, 1.32)): m.add(s, whoosh(.8, 300, 4200, .5), .9, -.8 if k == 0 else .8)
for i, n in enumerate(('D4', 'D#4', 'F#4', 'G4', 'A4', 'A#4', 'C5', 'D5', 'D#5', 'F#5', 'G5', 'A5')): m.add(.62 + i * .125, pluck(hz(n), .7), .42, np.sin(i * .9) * .7)
m.add(.6, choir(hz('D4'), 1.7, .9), .5); m.add(.6, choir(hz('A4'), 1.7, .9), .35); m.add(1.5, riser(.62, 146, 1174), .45); m.add(2.14, boom(1.8, 48, 3), 1.25)
for n, g in (('D3', .5), ('A3', .4), ('D4', .42), ('F#4', .38), ('A4', .38), ('D5', .32)): m.add(2.15, brass(hz(n), .55, .02), g)
m.add(2.15, bell(hz('D6'), 2.2), .4); m.add(2.15, bell(hz('A6'), 2.0), .3); sparkle(m, 2.15, 1.4, ('D6', 'F#6', 'A6', 'D7'), .14, 30)
for i in range(12): m.add(2.40 + i * .11, frame_drum(i % 2), .95 if i % 2 == 0 else .6, .15 * (-1) ** i)
for i, n in enumerate(('D5', 'D5', 'F#5', 'A5', 'G5', 'F#5', 'D#5', 'D5')): m.add(2.40 + i * .11, pluck(hz(n), .45), .65, .2)
for s, ns in ((3.28, ('G3', 'D4', 'G4', 'B4')), (3.60, ('A3', 'E4', 'A4', 'C#5'))):
    m.add(s, boom(.6, 60, 7), .8)
    for n in ns: m.add(s + .02, brass(hz(n), .28, .015), .4)
m.add(3.9, whoosh(.66, 400, 6000, .5), .9); m.add(3.92, riser(.62, 220, 1760), .35); m.add(4.56, boom(2.2, 44, 2.6), 1.4)
for n, g in (('D3', .55), ('A3', .45), ('D4', .45), ('F#4', .42), ('A4', .42), ('D5', .36), ('F#5', .2)): m.add(4.58, brass(hz(n), 1.9, .03), g)
m.add(4.58, choir(hz('D5'), 2.2, .08), .4, -.3); m.add(4.58, choir(hz('A4'), 2.2, .08), .4, .3); sparkle(m, 4.6, 2.0, ('D6', 'F#6', 'A6', 'D7', 'F#7'), .15, 44); m.room(1.9, .26); m.save('Find_Legendary')
# ---------- One of a Kind, 11.4 s: tremble, burst, two orbits, ascent, silence, the beam, the reveal, a celebration, peace
m = Mix(13.4); t = T(1.25); m.add(0, lp(noise(len(t)), 95) * np.clip(t / .8, 0, 1) ** 1.5 * np.clip((1.25 - t) / .1, 0, 1), 3.4); m.add(0, osc(36 + 6 * np.sin(2 * np.pi * 9 * t)) * np.clip(t / .9, 0, 1) ** 2, .7)
for c in (.2, .42, .55, .68, .78, .88, .95): m.add(c, dirt(.3), .5 + c * .6, rng.uniform(-.7, .7))
m.add(.3, riser(.75, 60, 420), .5); m.add(1.03, boom(2.6, 38, 1.9), 1.5); m.add(1.03, dirt(.9), 1.2); m.add(1.05, bell(hz('B5'), 2.4, 1.4), .35, -.4); m.add(1.12, bell(hz('F#6'), 2.2, 1.4), .3, .4)
B = (('B2', 'F#3', 'B3', 'D4'), 1.1, 3.4), (('G2', 'D3', 'B3', 'D4'), 3.9, 1.7), (('A2', 'E3', 'A3', 'C#4'), 5.3, .9)
for ns, s, d in B:
    for i, n in enumerate(ns): m.add(s, choir(hz(n), d, .8), .5 if i < 2 else .36, (-.5, .5, -.2, .2)[i])
for k in range(4): m.add(2.0 + k * .5, whoosh(.62, 260, 4600, .5), .85, (-.85, .85)[k % 2])
for i, n in enumerate(('B4', 'D5', 'F#5', 'B5', 'F#5', 'D5', 'C#5', 'D5', 'B4', 'D5', 'F#5', 'B5', 'D6', 'B5', 'F#5', 'B5')): m.add(2.0 + i * .125, bell(hz(n), 1.1), .22, np.sin(i * np.pi / 4) * .9)
for i, n in enumerate(('B4', 'C#5', 'D5', 'E5', 'F#5', 'G5', 'A5', 'B5', 'C#6', 'D6', 'E6', 'F#6', 'G6', 'A6', 'B6')): m.add(4.0 + 1.35 * (i / 14) ** .8, bell(hz(n), 1.2), .26, np.sin(i * .8) * .8)
m.add(3.9, riser(1.6, 123, 1480), .6); m.add(5.5, bell(hz('B6'), 2.4), .3)
for s in (5.72, 6.02, 6.32, 6.56, 6.76, 6.91): m.add(s, boom(.35, 50, 12), .85); m.add(s + .13, boom(.3, 46, 14), .5) # a heart, quicker and quicker
m.add(6.0, riser(1.02, 185, 2960), .75); t = T(.14); m.x[int(6.98 * SR):int(7.04 * SR)] *= .15
m.add(7.05, boom(3.2, 36, 1.6), 1.9); m.add(7.05, bp(noise(int(SR * 2.2)), 3000, 12000) * np.exp(-T(2.2) * 2.6), .7)
for ns, s, d in ((('D3', 'A3', 'D4', 'F#4', 'A4', 'D5', 'F#5'), 7.06, .95), (('G3', 'B3', 'D4', 'G4', 'B4', 'D5'), 7.98, .62), (('A3', 'C#4', 'E4', 'A4', 'C#5', 'E5'), 8.60, .64), (('B3', 'D4', 'F#4', 'B4', 'D5'), 9.24, .62), (('G3', 'D4', 'G4', 'B4'), 9.86, .32), (('A3', 'E4', 'A4', 'C#5', 'E5'), 10.18, .74), (('D3', 'A3', 'D4', 'F#4', 'A4', 'D5', 'F#5', 'A5'), 10.95, 1.7)):
    for n in ns: m.add(s, brass(hz(n), d, .02), .42, rng.uniform(-.4, .4))
    for n in ns[-3:]: m.add(s, choir(hz(n), d + .35, .06), .34, rng.uniform(-.6, .6))
    m.add(s, boom(.9, 48, 5), .9)
beat = .16; 
for i in range(24): m.add(7.34 + i * beat, frame_drum(i % 2), .95 if i % 4 == 0 else .6, .2 * (-1) ** i)
for i, n in enumerate(('A5', 'F#5', 'D5', 'F#5', 'B5', 'G5', 'D5', 'G5', 'C#6', 'A5', 'E5', 'A5', 'D6', 'B5', 'F#5', 'B5', 'B5', 'G5', 'E6', 'C#6', 'A5', 'C#6', 'E6')): m.add(7.34 + i * beat, pluck(hz(n), .5), .6, .35 * np.sin(i)); m.add(7.34 + i * beat, bell(hz(n), .5), .12)
for s, d in ((7.98, .6), (9.24, .6), (10.18, .76)): m.add(s, whoosh(d + .05, 400, 6500, .5), .9)
m.add(10.95, boom(3, 36, 1.8), 1.6); sparkle(m, 7.05, 2.5, ('D6', 'F#6', 'A6', 'D7', 'A7'), .16, 60); sparkle(m, 10.95, 2.0, ('D6', 'F#6', 'A6', 'D7', 'F#7'), .15, 46); m.add(11.6, bell(hz('D6'), 1.7), .25); m.add(11.9, bell(hz('A6'), 1.4), .2)
m.room(2.4, .30); m.save('Find_OneOfAKind', .92, .6)
# ---------- the card arriving, and a whoosh for what flies by
m = Mix(.5); m.add(0, whoosh(.3, 700, 5000, .5), .5); m.add(.14, pluck(hz('A4'), .35), .6); m.add(.14, bell(hz('E6'), .4), .3); m.save('Find_Card', .7, .1)
