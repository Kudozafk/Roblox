"""Every sound of the Aqua Exo-Suit, synthesised here from noise and oscillators (no samples). One-shots share ExoHits.ogg (slots printed),
loops are files of their own, seamless."""
import numpy as np, subprocess, json, os
from scipy.signal import butter, sosfilt, sosfiltfilt, fftconvolve
R = 44100; O = os.path.dirname(os.path.abspath(__file__)) + '/audio/'; rng = np.random.default_rng(12)
t_ = lambda d: np.arange(int(d * R)) / R
def noise(d): return rng.standard_normal(int(d * R))
def bp(x, a, b, o=2): return sosfilt(butter(o, [max(a, 15), min(b, R / 2 - 200)], 'band', fs=R, output='sos'), x)
def lp(x, a, o=2): return sosfilt(butter(o, a, 'low', fs=R, output='sos'), x)
def hp(x, a, o=2): return sosfilt(butter(o, a, 'high', fs=R, output='sos'), x)
def env(d, *p):
    t = t_(d); return np.interp(t, [q[0] for q in p], [q[1] for q in p])
def dec(d, k, a=.002): t = t_(d); return np.minimum(1, t / a) * np.exp(-t * k)
def gl(d, *p, ph=0.):
    """oscillator phase for a pitch that glides through the points (time, Hz)"""
    t = t_(d); f = np.exp(np.interp(t, [q[0] for q in p], [np.log(q[1]) for q in p])); return 2 * np.pi * np.cumsum(f) / R + ph
def sweepnoise(d, *p, q=1.6, blocks=220):
    """noise through a band that moves"""
    n = noise(d); N = len(n); out = np.zeros(N); w = N // blocks * 2; win = np.hanning(w); t = np.arange(N) / R
    f = np.exp(np.interp(t, [a[0] for a in p], [np.log(a[1]) for a in p]))
    for s in range(0, N - w, w // 2):
        seg = n[s:s + w] * win; F = np.fft.rfft(seg, w * 2); fr = np.fft.rfftfreq(w * 2, 1 / R); c = f[s + w // 2]; G = np.exp(-(np.log(np.maximum(fr, 1) / c) * q) ** 2); y = np.fft.irfft(F * G)[:w * 2]; e = min(N, s + w * 2); out[s:e] += y[:e - s]
    return out / (np.abs(out).max() + 1e-9)
def add(x, y, at=0., g=1.):
    i = int(at * R); n = min(len(y), len(x) - i)
    if n > 0: x[i:i + n] += y[:n] * g
    return x
def sat(x, k=1.): return np.tanh(x * k) / np.tanh(k)
def room(x, d=.5, g=.18, c=3000): ir = lp(noise(d), c) * np.exp(-t_(d) * 7 / d); ir /= np.sqrt((ir ** 2).sum()); y = fftconvolve(x, ir) * g; y[:len(x)] += x; return y
def metal(d, f0, k, parts=(1, 1.51, 2.27, 2.93, 3.86, 5.1, 6.3), br=1.):
    t = t_(d); return sum(np.sin(2 * np.pi * f0 * p * (1 + .004 * rng.standard_normal()) * t + rng.uniform(0, 6)) * np.exp(-t * k * (1 + i * .55)) / (1 + i * .6) for i, p in enumerate(parts)) * br
def drops(d, n, a=900, b=3800, k=60):
    x = np.zeros(int(d * R))
    for _ in range(n):
        f = np.exp(rng.uniform(np.log(a), np.log(b))); L = .07; t = t_(L); add(x, np.sin(2 * np.pi * (f * t + f * 2.2 * t * t)) * np.exp(-t * k) * np.minimum(1, t / .002), rng.uniform(0, d - .08) ** 1.0, rng.uniform(.2, 1))
    return x
def splash(d, k, big=1.): n = noise(d); e = dec(d, k, .006); return (lp(n, 900) * 2.2 * big + bp(n, 900, 4200) * 1.1 + hp(n, 4200) * .30) * e * (1 + .5 * lp(noise(d), 28) / .03 * .03)
def boom(d, f0, f1, k): return np.sin(gl(d, (0, f0), (.09, f1 * 1.5), (d, f1))) * dec(d, k, .003)
def latch(f=700, d=.22):
    """a plate locking on: servo zip, click, ring"""
    z = np.sin(gl(.09, (0, 260), (.09, 900))) * env(.09, (0, 0), (.02, .5), (.08, .4), (.09, 0)) + bp(noise(.09), 1800, 5200) * .25 * env(.09, (0, 0), (.06, 1), (.09, 0)); x = np.zeros(int((d + .1) * R)); add(x, z, 0, .35)
    c = bp(noise(.03), 1200, 7000) * dec(.03, 190, .0005) * 2.2; add(x, c, .085, 1); add(x, metal(d, f, 24), .085, .30); add(x, boom(.16, 190, 75, 26), .083, .9); return x
def norm(x, p=.89): return x / np.abs(x).max() * p
def loud(x, rms, p=.95): x = x * (rms / np.sqrt((x ** 2).mean())); m = np.abs(x).max(); return sat(x / m * 1.25, 1.1) * min(p, m) if m > p else x
def loop(make, d, x=.35):
    """seamless: the end is cross-faded into the start"""
    y = make(d + x); n = int(x * R); a = y[:n] * np.sqrt(np.linspace(0, 1, n)) + y[-n:] * np.sqrt(np.linspace(1, 0, n)); return np.concatenate([a, y[n:-n]])
# ------------------------------------------------------------------ one-shots
H = {}
def whine(d, *p, k=1.):
    """the suit's voice: a turbine with two detuned rotors and a formant that is its own, not a pure sine whistle"""
    a = gl(d, *p); b = gl(d, *[(t, f * 1.503) for t, f in p], ph=1); return (np.sin(a + 1.7 * k * np.sin(a * .5)) + .55 * np.sin(b + .9 * np.sin(a)) + .28 * np.sin(2.01 * a + 2.2 * np.sin(b * .5)))
# suit-up, 3.9 s, cut to the animation
x = np.zeros(int(4.3 * R)); add(x, sweepnoise(2.0, (0, 180), (.5, 420), (1.4, 900), (1.78, 2600), q=1.0) * env(2.0, (0, 0), (.06, .55), (.5, .5), (1.4, .8), (1.76, 1), (1.86, 0), (2, 0)), 0, .62)
add(x, boom(.7, 130, 42, 6) + splash(.7, 7) * .35, .10, .75); add(x, whine(1.8, (0, 62), (.5, 92), (1.3, 150), (1.74, 420)) * env(1.8, (0, 0), (.3, .35), (1.3, .6), (1.72, 1), (1.79, 0), (1.8, 0)), .06, .17)
for i, (at, f) in enumerate(((.34, 420), (.42, 455), (.54, 500), (.62, 520), (.74, 560), (.84, 610), (.95, 640), (1.05, 690), (1.16, 740), (1.26, 760), (1.38, 830), (1.50, 980))): add(x, latch(f), at - .085, .42 + .022 * i)
add(x, hp(noise(.20), 3000) * env(.20, (0, 0), (.02, 1), (.2, 0)), 1.50, .22)        # the helmet seals
add(x, boom(1.5, 210, 30, 3.0) * 1.5 + lp(noise(1.5), 240) * dec(1.5, 5) * 2.4, 1.955, 1.); add(x, splash(1.5, 3.6, 1.2), 1.96, .62); add(x, metal(1.1, 168, 5.5), 1.955, .42); add(x, bp(noise(.9), 300, 1800) * dec(.9, 7) * (rng.random(int(.9 * R)) > .55), 2.02, .35)
add(x, drops(1.1, 60), 2.15, .16); on = whine(.95, (0, 74), (.25, 148), (.5, 296), (.95, 300)) * env(.95, (0, 0), (.2, .5), (.42, 1), (.6, .5), (.95, 0)); add(x, on, 2.60, .30)
for i, f in enumerate((587, 880, 1319)): add(x, np.sin(2 * np.pi * f * t_(.45) + 1.2 * np.sin(2 * np.pi * f * .5 * t_(.45))) * dec(.45, 9, .004), 2.66 + i * .075, .13)
add(x, latch(360), 3.12, .5); H['SuitUp'] = sat(norm(room(x, .6, .2), 1.5), 1.1)
x = np.zeros(int(1.2 * R)); add(x, whine(.7, (0, 300), (.25, 330), (.7, 52)) * env(.7, (0, 0), (.05, .8), (.3, .7), (.7, 0)), 0, .22)
for i, (at, f) in enumerate(((.18, 820), (.25, 700), (.32, 620), (.40, 520), (.47, 450))): add(x, latch(f), at, .42)
add(x, boom(.5, 150, 44, 8), .36, .8); add(x, splash(.8, 5.5), .37, .6); add(x, drops(.6, 30), .5, .2); H['SuitDown'] = norm(room(x, .4, .16))
# beam: charge, discharge, end
d = .62; x = whine(d, (0, 88), (.14, 130), (.36, 330), (.50, 880), (.62, 930), k=1.1) * env(d, (0, 0), (.05, .35), (.36, .75), (.49, 1), (.53, .12), (.56, 0), (.62, 0)) * .5
x += sweepnoise(d, (0, 4200), (.25, 2400), (.5, 700), (.62, 600), q=1.4) * env(d, (0, 0), (.2, .35), (.48, .9), (.52, 0), (.62, 0)) * .5; cr = np.zeros(len(x))
for _ in range(26): add(cr, bp(noise(.014), 1500, 8000) * dec(.014, 320, .0004), rng.uniform(.05, .48) ** .8 * .9, rng.uniform(.2, .8))
H['BeamCharge'] = norm(x + cr * .35 + np.sin(gl(d, (0, 46), (.5, 62), (.62, 40))) * env(d, (0, 0), (.45, .8), (.52, 0), (.62, 0)) * .45, .8)
d = 1.25; z = np.sin(gl(d, (0, 2100), (.035, 760), (.12, 300), (.5, 120), (d, 90)) + 2.4 * np.sin(gl(d, (0, 900), (.1, 240), (d, 61)))) * env(d, (0, 0), (.004, 1), (.10, .7), (.35, .28), (d, 0))
c = z + .6 * np.concatenate([np.zeros(int(.0041 * R)), z[:-int(.0041 * R)]]) - .45 * np.concatenate([np.zeros(int(.0107 * R)), z[:-int(.0107 * R)]])
x = c * .62 + boom(d, 240, 36, 4.2) * 1.25 + splash(d, 4.4) * .55 + bp(noise(d), 180, 900) * dec(d, 9) * 1.3; H['BeamFire'] = sat(norm(room(x, .5, .17), 1.5), 1.15)
d = .95; x = whine(d, (0, 620), (.12, 420), (.5, 130), (d, 58)) * env(d, (0, .9), (.1, .7), (.5, .3), (d, 0)) * .32 + splash(d, 6) * .55 + drops(d, 46) * .22 * env(d, (0, 0), (.15, 1), (d, .3)) + boom(d, 120, 48, 7) * .6; H['BeamEnd'] = norm(room(x, .35, .14), .8)
# bombs
d = .62; x = sweepnoise(d, (0, 500), (.14, 1400), (.2, 2600), (d, 700), q=1.3) * env(d, (0, 0), (.14, .5), (.19, 1), (.3, .4), (d, 0)) * .7 + np.roll(boom(d, 260, 60, 10), int(.18 * R)) * env(d, (0, 0), (.17, 0), (.18, 1), (d, 1)) * 1.1 + np.sin(gl(d, (0, 180), (.18, 420), (.24, 900), (d, 220)) + np.sin(gl(d, (0, 31), (d, 50)))) * env(d, (0, 0), (.16, .5), (.2, .8), (d, 0)) * .22
H['BombThrow'] = norm(room(x, .25, .12))
for i, (f0, f1) in enumerate(((300, 28), (250, 33))):
    d = 2.1; x = boom(d, f0, f1, 2.5) * 1.7 + lp(noise(d), 170) * dec(d, 3.6) * 2.4 + splash(d, 2.9, 1.5) * .95 + bp(noise(d), 260, 1100) * dec(d, 8) * 1.1; add(x, splash(1.3, 4) * .5, .18); add(x, drops(1.5, 120, 700, 3000), .45, .2)
    z = np.sin(gl(.5, (0, 1500 - 200 * i), (.06, 380), (.5, 70)) + 2 * np.sin(gl(.5, (0, 400), (.5, 55)))) * dec(.5, 8); add(x, z, 0, .5); H['Bomb' + str(i + 1)] = sat(norm(room(x, .8, .22), 1.7), 1.2)
# flight
d = 1.25; x = sweepnoise(d, (0, 240), (.16, 420), (.24, 1900), (.6, 900), (d, 420), q=.9) * env(d, (0, 0), (.15, .3), (.22, 1), (.5, .6), (d, 0)) * .9 + np.roll(boom(d, 190, 38, 4), int(.19 * R)) * (t_(d) > .19) * 1.3 + whine(d, (0, 70), (.18, 110), (.35, 360), (d, 240)) * env(d, (0, 0), (.16, .5), (.3, .9), (d, 0)) * .2; H['TakeOff'] = sat(norm(room(x, .4, .15), 1.3), 1.1)
d = 1.35; x = np.roll(boom(d, 330, 34, 3.6), int(.13 * R)) * (t_(d) > .13) * 1.5 + sweepnoise(d, (0, 900), (.12, 3800), (.3, 1600), (d, 500), q=.9) * env(d, (0, 0), (.11, .5), (.14, 1), (.4, .5), (d, 0)) * .85 + np.roll(bp(noise(d), 120, 700) * dec(d, 7), int(.13 * R)) * (t_(d) > .13) * 1.5 + whine(d, (0, 180), (.12, 260), (.3, 620), (d, 430)) * env(d, (0, 0), (.1, .6), (.3, .8), (d, 0)) * .18; H['Boost'] = sat(norm(room(x, .5, .2), 1.5), 1.2)
d = 1.3; x = boom(d, 230, 30, 3.4) * 1.6 + metal(d, 150, 6) * .42 + lp(noise(d), 260) * dec(d, 6) * 2.2 + splash(d, 5) * .4 + bp(noise(d), 400, 2200) * dec(d, 9) * (rng.random(int(d * R)) > .5) * .5; H['LandHard'] = sat(norm(room(x, .6, .2), 1.4), 1.15)
x = np.zeros(int(.5 * R)); add(x, boom(.4, 150, 52, 12), 0, 1.1); add(x, metal(.35, 240, 16), .004, .28); add(x, bp(noise(.3), 300, 2400) * dec(.3, 20), 0, .7); add(x, latch(520), .1, .25); H['Land'] = norm(x, .8)
for i, f in enumerate((232, 207, 251)): x = np.zeros(int(.3 * R)); add(x, boom(.25, 130, 58, 22), 0, 1.); add(x, metal(.22, f, 26), .003, .22); add(x, bp(noise(.16), 350, 3200) * dec(.16, 34), 0, .55); add(x, np.sin(gl(.1, (0, 500), (.1, 260))) * env(.1, (0, 0), (.03, 1), (.1, 0)), .07, .07); H['Step' + str(i + 1)] = norm(x, .62)
x = np.zeros(int(.8 * R))
for i, f in enumerate((440, 660, 990)): add(x, np.sin(2 * np.pi * f * t_(.5) + 1.3 * np.sin(2 * np.pi * f * 1.5 * t_(.5))) * dec(.5, 7, .004), i * .09, .4)
add(x, drops(.5, 14), .1, .3); H['Full'] = norm(x, .6)
d = .8; x = whine(d, (0, 240), (.15, 250), (.4, 120), (d, 60)) * env(d, (0, 0), (.02, .8), (.15, .5), (.2, .9), (d, 0)) * .5 + bp(noise(d), 500, 1800) * env(d, (0, .3), (d, 0)) * .5; H['Empty'] = norm(x, .6)
x = np.zeros(int(.25 * R)); add(x, np.sin(gl(.2, (0, 340), (.12, 760), (.2, 620)) + .8 * np.sin(gl(.2, (0, 170), (.2, 380)))) * env(.2, (0, 0), (.03, 1), (.16, .6), (.2, 0)), 0, .6); add(x, bp(noise(.03), 1500, 6000) * dec(.03, 200), .18, .7); H['Servo'] = norm(x, .45)
for n in H:       # small speakers: more body above the sub-bass; then an even ceiling
    top = np.abs(H[n]).max(); y = H[n] + .55 * bp(H[n], 260, 1500, 1); H[n] = norm(y, min(.93, top))
slots, buf, at = {}, [], .15
buf.append(np.zeros(int(.15 * R)))
for n, y in H.items():
    f = int(.02 * R); y = y.copy(); y[-f:] *= np.linspace(1, 0, f); slots[n] = (round(at, 3), round(len(y) / R, 3)); buf += [y, np.zeros(int(.25 * R))]; at += len(y) / R + .25
def write(n, x):
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '6', O + n + '.ogg'], stdin=subprocess.PIPE); p.communicate(x.astype(np.float32).tobytes()); print(n, round(len(x) / R, 2), 's rms', round(float(np.sqrt((x ** 2).mean())), 3))
write('ExoHits', np.concatenate(buf)); json.dump(slots, open(O + 'slots.json', 'w')); print(slots)
# ------------------------------------------------------------------ loops
def tone(d, f, L): return np.sin(2 * np.pi * round(f * L) / L * t_(d))        # whole turns in the loop
def beam(d, L=2.4):
    t = t_(d); n = noise(d); p = .72 + .28 * np.sin(2 * np.pi * round(31 * L) / L * t) * (.7 + .3 * np.sin(2 * np.pi * round(3 * L) / L * t)); w = bp(n, 220, 1500) * 1.5 * p + bp(n, 1500, 5200) * .75 * (1.3 - p * .5) + hp(n, 5200) * .25
    b = tone(d, 55, L) * .8 + tone(d, 82.5, L) * .4; a = tone(d, 220, L); v = np.sin(np.arcsin(np.clip(a, -1, 1)) * 1 + 2.1 * tone(d, 110, L)) * .5 + np.sin(2 * np.pi * round(331 * L) / L * t + 1.6 * tone(d, 110, L)) * .34 + np.sin(2 * np.pi * round(662 * L) / L * t + 1.2 * tone(d, 31, L)) * .12
    return sat(w * .55 + b * .42 + v * .34 * (.8 + .2 * p), 1.2)
write('BeamLoop', loud(loop(beam, 2.4), .20))
def hit(d): n = noise(d); m = 1 + .6 * lp(noise(d), 14) / np.abs(lp(noise(d), 14)).max(); return (bp(n, 300, 2600) * 1.4 + hp(n, 2600) * .7 + lp(n, 260) * 2.) * m + drops(d, 90) * .5
write('HitLoop', loud(loop(hit, 1.8), .16))
def jet(d, L=2.8): t = t_(d); n = noise(d); p = .8 + .2 * np.sin(2 * np.pi * round(23 * L) / L * t); return bp(n, 110, 620) * 2.1 * p + bp(n, 620, 2600) * .7 + hp(n, 3200) * .16 + tone(d, 47, L) * .35 + np.sin(2 * np.pi * round(188 * L) / L * t + 1.4 * tone(d, 94, L)) * .11
write('JetLoop', loud(loop(jet, 2.8), .17))
def wind(d): n = noise(d); m = lp(noise(d), 1.5); m = .75 + .45 * m / np.abs(m).max(); return bp(n, 260, 1100) * 1.4 * m + bp(n, 1100, 4200) * .5 * m ** 2 + lp(n, 120) * 1.2
write('WindLoop', loud(loop(wind, 4.0, .8), .15))
def fill(d, L=2.2): t = t_(d); n = noise(d); return bp(n, 400, 2200) * (.7 + .3 * np.sin(2 * np.pi * round(7 * L) / L * t)) + drops(d, 120, 500, 2200) * .8 + np.sin(2 * np.pi * round(147 * L) / L * t + 1.5 * np.sin(2 * np.pi * round(5 * L) / L * t)) * .18
write('FillLoop', loud(loop(fill, 2.2), .13))
