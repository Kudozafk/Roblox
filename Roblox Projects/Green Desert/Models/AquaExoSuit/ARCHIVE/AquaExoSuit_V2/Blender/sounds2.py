"""The charged bomb's sounds: ExoBombs.ogg (one-shots, slots printed) and BombHold.ogg (loop). Same workshop as sounds.py."""
src = open(__file__.replace('sounds2', 'sounds')).read(); exec(src.split('# ------------------------------------------------------------------ one-shots')[0]); rng = np.random.default_rng(44); H = {}
exec(src[src.index('def whine'):src.index('# suit-up, 3.9 s')]); exec(src[src.index('def write('):src.index("write('ExoHits'")]); exec(src[src.index('def tone('):src.index('def beam(')])
roll = lambda x, s: np.concatenate([np.zeros(int(s * R)), x])[:len(x)]
# charge: 1.5 s from the first drop to a full bomb; pitch, pull and pulse all rise
d = 1.75; t = t_(d); up = np.clip(t / 1.5, 0, 1); pu = np.sin(gl(d, (0, 4), (1.5, 21), (d, 22))); g = env(d, (0, 0), (.05, .35), (1.5, 1), (1.6, .8), (d, 0))
x = whine(d, (0, 58), (.4, 82), (1.0, 168), (1.5, 430), (d, 440), k=1.05) * g * .34 * (1 + .25 * pu) + sweepnoise(d, (0, 2600), (.5, 900), (1.1, 1500), (1.5, 4200), (d, 4600), q=1.2) * g * .5 * (1 + .45 * pu) + np.sin(gl(d, (0, 34), (1.5, 74), (d, 74))) * g * .6 * (1 + .3 * pu) + drops(d, 90, 500, 2600) * (1 - up) * .28 + splash(d, 3.5) * .4
H['BombCharge'] = norm(room(x, .4, .14), .84)
# full: it locks with a deep bell and a shimmer
d = 1.1; x = metal(d, 196, 4.2, (1, 2.01, 3.02, 4.2, 5.4)) * .42 + boom(d, 150, 62, 6) * .9 + sum(np.sin(2 * np.pi * f * t_(d) + 1.1 * np.sin(2 * np.pi * f * .5 * t_(d))) * dec(d, 5, .01) for f in (784, 1175, 1568)) * .12 + hp(noise(d), 4500) * dec(d, 9) * .12; H['BombReady'] = norm(room(x, .6, .2), .72)
# the throw of something heavy
d = 1.0; x = sweepnoise(d, (0, 220), (.13, 700), (.2, 2400), (.5, 900), (d, 380), q=1.0) * env(d, (0, 0), (.12, .5), (.19, 1), (.42, .5), (d, 0)) * .95 + roll(boom(d, 300, 40, 5), .17) * 1.5 + roll(splash(d, 7), .18) * .6 + np.sin(gl(d, (0, 430), (.17, 760), (.3, 300), (d, 90)) + 1.8 * np.sin(gl(d, (0, 210), (d, 47)))) * env(d, (0, .5), (.16, .9), (.5, .3), (d, 0)) * .22; H['BombHurl'] = sat(norm(room(x, .4, .15), 1.3), 1.15)
# the blast: a breath in, the crack, the floor of it, the tower falling back as rain
d = 4.4; x = np.zeros(int(d * R)); q = .11; add(x, sweepnoise(.16, (0, 6000), (.11, 900), (.16, 700), q=1) * env(.16, (0, 0), (.10, 1), (.115, 0), (.16, 0)), 0, .55)
add(x, boom(3.2, 380, 24, 1.55), q, 2.1); add(x, boom(1.2, 190, 52, 4.5), q + .005, 1.2); add(x, lp(noise(3.4), 150) * dec(3.4, 1.9), q, 3.1); add(x, bp(noise(1.2), 300, 2600) * dec(1.2, 11, .0008), q, 2.0); add(x, splash(3.2, 1.7, 1.6) * env(3.2, (0, 0), (.02, .8), (.5, 1), (3.2, .5)), q, .95)
z = np.sin(gl(.8, (0, 2400), (.05, 520), (.3, 130), (.8, 48)) + 2.6 * np.sin(gl(.8, (0, 700), (.8, 41)))) * dec(.8, 5.5); add(x, z, q, .75); add(x, splash(2.4, 1.9, .7) * env(2.4, (0, 0), (.45, 1), (2.4, .6)), .85, .6); add(x, boom(1.4, 88, 30, 3) + lp(noise(1.4), 120) * dec(1.4, 3.5) * 1.4, 1.02, .8); add(x, drops(2.8, 420, 600, 3200), 1.0, .24)
H['BombBlast'] = sat(norm(room(x, 1.2, .24, 2400), 2.0), 1.25)
# let go without throwing
d = .8; H['BombDrop'] = norm(splash(d, 7) * .7 + whine(d, (0, 300), (.3, 120), (d, 60)) * env(d, (0, .8), (.3, .3), (d, 0)) * .3 + drops(d, 40) * .3, .6)
for n in H: top = np.abs(H[n]).max(); y = H[n] + .55 * bp(H[n], 260, 1500, 1); H[n] = norm(y, min(.93, top))
slots, buf, at = {}, [np.zeros(int(.15 * R))], .15
for n, y in H.items(): f = int(.02 * R); y = y.copy(); y[-f:] *= np.linspace(1, 0, f); slots[n] = (round(at, 3), round(len(y) / R, 3)); buf += [y, np.zeros(int(.25 * R))]; at += len(y) / R + .25
write('ExoBombs', np.concatenate(buf)); json.dump(slots, open(O + 'slots2.json', 'w')); print(slots)
def hold(d, L=1.6):
    t = t_(d); p = .6 + .4 * np.sin(2 * np.pi * round(10 * L) / L * t); n = noise(d); return (bp(n, 300, 1900) * .9 + hp(n, 3000) * .18) * p + tone(d, 72.5, L) * .6 * (.7 + .3 * p) + np.sin(2 * np.pi * round(430 * L) / L * t + 1.5 * tone(d, 215, L)) * .2 * p + np.sin(2 * np.pi * round(646 * L) / L * t + 1.1 * tone(d, 72.5, L)) * .09 + drops(d, 40, 500, 1800) * .2
write('BombHold', loud(loop(hold, 1.6), .15))
