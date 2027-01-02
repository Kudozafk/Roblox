"""Pictures for the suit's effects, all computed here. fx/*.png"""
import numpy as np
from PIL import Image, ImageFilter, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates
rng = np.random.default_rng(7); O = 'fx/'
def tile_noise(h, w, k, per=1):
    """smooth noise that tiles both ways"""
    f = np.fft.fft2(rng.standard_normal((h, w))); y, x = np.meshgrid(np.fft.fftfreq(h) * h, np.fft.fftfreq(w) * w, indexing='ij'); n = np.fft.ifft2(f * np.exp(-((y / k[0]) ** 2 + (x / k[1]) ** 2))).real; return (n - n.min()) / (n.max() - n.min())
def save(n, rgb, a): Image.fromarray((np.dstack([*(np.clip(c, 0, 1) for c in rgb), np.clip(a, 0, 1)]) * 255).astype(np.uint8)).save(O + n + '.png')
def tint(v, lo=(.02, .30, .92), hi=(.86, .99, 1.)): return [l + (h - l) * np.clip(v, 0, 1) for l, h in zip(lo, hi)]
# flowing water for the ribbon meshes: u (x) runs along the flow and tiles, v (y) across it with soft torn edges
H, W = 512, 1024; y, x = np.mgrid[0:H, 0:W]; v = y / H; n1, n2, n3 = tile_noise(H, W, (16, 7)), tile_noise(H, W, (60, 14)), tile_noise(H, W, (7, 9))
r1 = 1 - np.abs(n1 - .5) * 2; r2 = 1 - np.abs(n2 - .5) * 2; line = np.clip((r1 - .90) / .10, 0, 1) ** 1.2; fine = np.clip((r2 - .88) / .12, 0, 1)
body = .28 + .5 * n3 + .25 * n2; edge = np.minimum(v, 1 - v) * 2; ragged = np.clip((edge - .10 - .26 * n2) / .16, 0, 1); foam = np.clip(1 - np.abs(edge - .30 - .2 * n2) / .12, 0, 1)
save('Flow', tint(.22 * body + .9 * line + .5 * fine + .65 * foam), ragged * np.clip(.50 + .3 * body + .8 * line + .5 * foam, 0, 1)); save('FlowGlow', [ragged * np.clip(.35 + .9 * line + .6 * foam, 0, 1)] * 3, np.ones_like(v))
# beam skins: y runs along the beam and tiles
H, W = 512, 256; y, x = np.mgrid[0:H, 0:W]; u = (x + .5) / W * 2 - 1; n = tile_noise(H, W, (4, 13)); n2 = tile_noise(H, W, (7, 34)); wob = (tile_noise(H, W, (3, 1)) - .5) * .5
r = 1 - np.abs(n - .5) * 2; fil = np.clip((r - .84) / .16, 0, 1) ** 1.3; r = 1 - np.abs(n2 - .5) * 2; fil2 = np.clip((r - .86) / .14, 0, 1); env = np.clip(1 - np.abs(u + wob * .3) ** 2.2, 0, 1)
save('BeamSkin', tint(.35 + .9 * fil + .5 * fil2), env * np.clip(.16 + .95 * fil + .55 * fil2, 0, 1)); core = np.exp(-(u / .42) ** 2) * (.82 + .18 * n); save('BeamCore', tint(.55 + .6 * np.exp(-(u / .26) ** 2), (.10, .60, 1.)), core)
# liquid: blobs thrown from a point, drawn as one skin with a light on it. 16 frames in a 4 x 4 book
def liquid(name, up, N=150, size=256, G=1.25, spread=1.1, seed=1, oy=.86):
    g = np.random.default_rng(seed); sheet = np.zeros((size * 4, size * 4, 4)); tex = tile_noise(size, size, (20, 20)); tex2 = np.clip((1 - np.abs(tile_noise(size, size, (11, 11)) - .5) * 2 - .82) / .18, 0, 1); yy, xx = (np.mgrid[0:size, 0:size] + .5) / size
    a = (-np.pi / 2 + g.normal(0, .42 * spread, N)) if up else g.uniform(0, 2 * np.pi, N); sp = g.uniform(.25, 1, N) ** .7 * (1.75 if up else .70); rad = g.uniform(.012, .034, N) * (1.25 - .5 * sp); tail = g.integers(3, 7, N)
    for f in range(16):
        t = (f + .7) / 16; F = np.zeros((size, size))
        for i in range(N):
            for k in range(tail[i]):
                q = max(0, t - k * .018 * (1 - t * .4)); drag = 1 - np.exp(-2.6 * q); px = .5 + np.cos(a[i]) * sp[i] * drag * (.50 if up else .78); py = (oy if up else .5) + np.sin(a[i]) * sp[i] * drag * (.74 if up else .78) + (.5 * G * q * q if up else .12 * q * q)
                R = rad[i] * (1 - k / tail[i] * .62) * (1.15 - t * .85) * (1.25 if t < .25 else 1)
                if R < .002: continue
                x0, x1, y0, y1 = [int(np.clip(c * size, 0, size)) for c in (px - 4 * R, px + 4 * R, py - 4 * R, py + 4 * R)]
                if x1 <= x0 or y1 <= y0: continue
                s = np.s_[y0:y1, x0:x1]; d = ((xx[s] - px) ** 2 + (yy[s] - py) ** 2) / (R * R); F[s] += np.clip(1 - d / 9, 0, 1) ** 3 * 1.5
        al = np.clip((F - .42) * 5, 0, 1); hgt = gaussian_filter(np.clip(F, 0, 3.4) + tex * .9, 1.3); gy, gx = np.gradient(hgt); nz = 1 / np.sqrt(1 + (gx * 9) ** 2 + (gy * 9) ** 2); L = np.clip((-gx * 9 * -.5 - gy * 9 * .7) * nz * .8 + .3 * nz, 0, 1); rim = np.clip(1 - nz, 0, 1)
        val = .10 + .5 * rim + .9 * L ** 3 + .7 * tex2 * np.clip(F - .8, 0, 1); al *= np.clip(.62 + .5 * rim + L ** 3, 0, 1) * np.clip((1 - t) * 5, 0, 1); r_, c_ = divmod(f, 4)
        sheet[r_ * size:(r_ + 1) * size, c_ * size:(c_ + 1) * size] = np.dstack([*[np.clip(q, 0, 1) for q in tint(val, (.05, .42, .95))], al])
    Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8)).save(O + name + '.png')
liquid('SplashUp', True, 170, seed=3); liquid('SplashOut', False, 190, seed=5)
# ink: what one frame of an impact is drawn with (white; the game tints it)
def ink(name, n, hole, seed, jag=.35):
    g = np.random.default_rng(seed); S = 1024; im = Image.new('L', (S * 2, S * 2)); d = ImageDraw.Draw(im); c = S
    for i in range(n):
        a = g.uniform(0, 2 * np.pi); w = g.uniform(.004, .05) ** 1 * (1.5 if g.random() < .2 else 1); r0 = S * (hole + g.uniform(0, jag) ** 1.3); r1 = S * 1.5; pts = []
        for k in range(7): q = k / 6; rr = r0 + (r1 - r0) * q; ww = w * q ** .8 * (1 + g.uniform(-.25, .25)); pts.append((rr, a + ww)); pts.insert(0, (rr, a - ww))
        d.polygon([(c + np.cos(b) * rr, c + np.sin(b) * rr) for rr, b in pts], fill=255)
    a = np.asarray(im.resize((S, S), Image.LANCZOS)) / 255.; Image.fromarray(np.dstack([np.full((S, S, 3), 255, np.uint8), (a * 255).astype(np.uint8)])).save(O + name + '.png')
ink('Ink1', 120, .30, 2); ink('Ink2', 90, .22, 9, .5)
def star(name, n, seed, inner=.16):
    g = np.random.default_rng(seed); S = 1024; im = Image.new('L', (S * 2, S * 2)); d = ImageDraw.Draw(im); pts = []; m = n * 2
    for i in range(m): a = 2 * np.pi * (i + g.uniform(-.3, .3)) / m; r = S * (g.uniform(.45, .98) if i % 2 == 0 else inner * g.uniform(.7, 1.4)); pts.append((S + np.cos(a) * r, S + np.sin(a) * r))
    d.polygon(pts, fill=255)
    for i in range(70): a = g.uniform(0, 2 * np.pi); r = S * g.uniform(.5, .97); q = g.uniform(3, 15); d.ellipse([S + np.cos(a) * r - q, S + np.sin(a) * r - q, S + np.cos(a) * r + q, S + np.sin(a) * r + q], fill=255)
    a = np.asarray(im.resize((S, S), Image.LANCZOS)); Image.fromarray(np.dstack([np.full((S, S, 3), 255, np.uint8), a])).save(O + name + '.png')
star('InkStar', 26, 4)
# a shock ring: one hard front and the ripples behind it
S = 1024; y, x = (np.mgrid[0:S, 0:S] + .5) / S * 2 - 1; r = np.hypot(x, y); th = np.arctan2(y, x); wv = sum(np.sin(th * k + p) * a for k, p, a in ((5, 1, .006), (11, 2, .005), (23, .4, .003), (41, 3, .002))); q = r + wv
fr = np.exp(-((q - .90) / .016) ** 2) + np.clip((q - .60) / .30, 0, 1) ** 3 * (q < .90) * .55 + .35 * np.exp(-((q - .74) / .012) ** 2) + .2 * np.exp(-((q - .62) / .010) ** 2); save('Ring', tint(fr, (.15, .65, 1.)), fr * (q < .97))
# cracks in the ground, lit from below
im = Image.new('L', (S, S)); g = np.random.default_rng(11); d = ImageDraw.Draw(im)
def crack(px, py, a, L, w, depth):
    for _ in range(int(L / 14)):
        a += g.normal(0, .30); nx, ny = px + np.cos(a) * 14, py + np.sin(a) * 14; d.line([px, py, nx, ny], fill=255, width=max(1, int(w))); px, py = nx, ny; w *= .955
        if depth and g.random() < .20: crack(px, py, a + g.choice([-1, 1]) * g.uniform(.5, 1.1), L * .45, w * .75, depth - 1)
for i in range(13): crack(S / 2, S / 2, i / 13 * 2 * np.pi + g.normal(0, .15), g.uniform(330, 480), g.uniform(9, 15), 2)
a = np.asarray(im).astype(float) / 255; gl = gaussian_filter(a, 7) * 1.5 + gaussian_filter(a, 22) * 1.6; fade = np.clip((1 - r) * 3.2, 0, 1); save('Cracks', tint(a * 1.0 + gl * .25, (.02, .55, 1.)), np.clip(a + gl * .75, 0, 1) * fade)
# small things
N = 256; y, x = (np.mgrid[0:N, 0:N] + .5) / N * 2 - 1; r = np.hypot(x, y); save('Glow', [np.ones((N, N))] * 3, np.clip(1 - r, 0, 1) ** 2.2); f = sum(np.exp(-np.abs(c) * 26) * np.exp(-np.abs(s) * 2.6) for c, s in ((x, y), (y, x))) * .8 + np.exp(-(r / .12) ** 2) + .35 * np.clip(1 - r, 0, 1) ** 4; save('Flare', [np.ones((N, N))] * 3, f * np.clip((1 - r) * 4, 0, 1))
n = tile_noise(N, N, (5, 5)) * .6 + tile_noise(N, N, (13, 13)) * .4; save('Foam', [np.ones((N, N))] * 3, np.clip(1 - r, 0, 1) ** 1.1 * np.clip((n - .30) * 2.6, 0, 1))
y, x = (np.mgrid[0:256, 0:64] + .5); sx = (x / 64 * 2 - 1); sy = y / 256 * 2 - 1; save('Streak', [np.ones((256, 64))] * 3, np.exp(-(sx / (.30 * (1 - sy ** 2) + .02)) ** 2) * (1 - sy ** 2) ** 1.2)
# the bomb: caustics on a ball
H, W = 512, 1024; n1, n2 = tile_noise(H, W, (9, 9)), tile_noise(H, W, (22, 22)); c = np.clip((1 - np.abs(n1 - .5) * 2 - .88) / .12, 0, 1) + .6 * np.clip((1 - np.abs(n2 - .5) * 2 - .9) / .1, 0, 1); save('Orb', tint(.25 + .25 * n1 + c, (.02, .36, .95)), np.clip(.55 + c * .5, 0, 1)); save('OrbGlow', [np.clip(.35 + c, 0, 1)] * 3, np.ones((H, W)))
