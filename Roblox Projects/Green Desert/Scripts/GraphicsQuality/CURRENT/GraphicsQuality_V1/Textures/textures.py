# textures.py (GraphicsV1, 2027-01-01): the enhanced desert's ground and rock textures for Balanced and Ultra.
# Every set starts from a real height field (layers, joints, chips, ripples), from which come the normal map, the baked shade in the
# crevices (several sizes), the light edges and the dust that lies where it is flat. Everything tiles. 2048 px, and 1024 px copies.
# python3 textures.py [name ...]
import numpy as np, sys, os
from scipy import fft as sf
from scipy.ndimage import map_coordinates, gaussian_filter
from scipy.spatial import cKDTree
from PIL import Image
N = 2048
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tex')
YY, XX = np.mgrid[0:N, 0:N].astype(np.float32) / N
FY = sf.fftfreq(N, 1 / N)[:, None].astype(np.float32); FX = sf.rfftfreq(N, 1 / N)[None, :].astype(np.float32)

def norm(a, tails=.5):
    lo, hi = np.percentile(a[::4, ::4], [tails, 100 - tails]); t = (a - lo) / (hi - lo)
    return np.where(t > .9, .9 + .1 * np.tanh((t - .9) * 10), np.where(t < .1, .1 - .1 * np.tanh((.1 - t) * 10), t)).astype(np.float32)
def noise(seed, lo, hi, beta=1.0, ax=1.0, ay=1.0):
    """smooth noise with waves between lo and hi per tile; ax, ay > 1 stretch it along x or y"""
    w = np.random.default_rng(seed).standard_normal((N, N)).astype(np.float32)
    f = np.sqrt((FX * ax) ** 2 + (FY * ay) ** 2); f[0, 0] = 1
    k = f ** -beta * np.exp(-(f / hi) ** 2) * (1 - np.exp(-(f / lo) ** 2)); k[0, 0] = 0
    return norm(sf.irfft2(sf.rfft2(w, workers=2) * k, s=(N, N), workers=2))
def blur(a, s): return gaussian_filter(a, s, mode='wrap')
def warp(a, dx, dy): return map_coordinates(a, [(YY + dy) * N, (XX + dx) * N], order=1, mode='grid-wrap')
def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def cells(seed, nx, ny, x, y, jitter=0.9, k=2, sx=1.0):
    """periodic Voronoi on a jittered nx * ny grid: index of the nearest cell, and the distance to the border between the two nearest"""
    r = np.random.default_rng(seed); gx, gy = np.meshgrid(np.arange(nx), np.arange(ny))
    p = np.stack([(gx + .5 + (r.random(gx.shape) - .5) * jitter) / nx, (gy + .5 + (r.random(gx.shape) - .5) * jitter) / ny], -1).reshape(-1, 2)
    n = len(p); q = np.concatenate([p + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)]); q[:, 0] *= sx
    at = np.stack([(x % 1) * sx, y % 1], -1).reshape(-1, 2)
    d, i = cKDTree(q).query(at, k=2, workers=2)
    a, b = q[i[:, 0]], q[i[:, 1]]; edge = (((a + b) / 2 - at) * (b - a)).sum(1) / np.linalg.norm(b - a, axis=1)
    off = at - a
    return (i[:, 0] % n).reshape(N, N), edge.reshape(N, N).astype(np.float32), off.reshape(N, N, 2).astype(np.float32), n
def col(*c): return np.array(c, np.float32) / 255
def ramp(t, stops):
    xs = [s[0] for s in stops]; return np.stack([np.interp(t, xs, [s[1][c] / 255 for s in stops]) for c in range(3)], -1).astype(np.float32)
def mix(a, b, t): return a + (b - a) * t[..., None]

def finish(name, c, h, rough, studs, depth, ao=1.0, edge=1.0, aotint=(0.62, 0.30, 0.20), sizes=(3, 9, 26, 70), gain=1.0, bump=.6, save=True):
    """h: 0..1 = `depth` studs of height over a tile of `studs`; baked crevice shade, light edges, normal map"""
    occ = np.zeros_like(h); lit = np.zeros_like(h)
    for i, s in enumerate(sizes):
        d = (blur(h, s) - h) * depth / (studs * s / N)          # slope-like: how deep under its surroundings
        occ += np.clip(d, 0, 1.4) * (0.34 if i else 0.2); lit += np.clip(-d, 0, 1.2) * (0.5 if i < 2 else 0.12)
    occ = np.clip(occ * ao, 0, 0.85); lit = np.clip(lit * edge, 0, 0.7)
    tint = np.array(aotint, np.float32)
    c = c * (1 - occ[..., None] * (1 - tint * 0.55)); c = c + (np.minimum(c * 1.35 + 0.06, 1) - c) * lit[..., None]
    c = np.clip(c * gain, 0, 1)
    k = depth / studs * N * 0.5 * bump; h = blur(h, .8)
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    n = np.stack([-gx, gy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    rough = np.clip(rough + occ * 0.12 - lit * 0.1, 0.3, 1)
    print(name, 'mean', (c.reshape(-1, 3).mean(0) * 255).round(), 'rough', rough.mean().round(2), 'slope', np.abs(gx).mean().round(3))
    if save:
        for suffix, a in (('Color', c), ('Normal', n * 0.5 + 0.5), ('Roughness', np.repeat(rough[..., None], 3, -1))):
            im = Image.fromarray((a * 255 + 0.5).clip(0, 255).astype(np.uint8)); im.save(f'{OUT}/{name}_{suffix}_2k.png')
            im.resize((1024, 1024), Image.BOX).save(f'{OUT}/{name}_{suffix}_1k.png')
    return c, n, h, rough

def strata(name, seed, K, palette, studs=56, depth=3.4, dust=(244, 208, 150), pale=False):
    """a cliff: layers of hard and soft sandstone that stick out and fall back, joints, flutes the rain cut, pits, varnish, sand on the ledges"""
    r = np.random.default_rng(seed)
    w1 = noise(seed + 1, 1, 3, 1.6) - .5; w2 = noise(seed + 2, 4, 14, 1.3) - .5; w3 = noise(seed + 3, 20, 70, 1) - .5
    t = (YY + w1 * .05 + w2 * .014 + w3 * .004) % 1
    th = r.uniform(.45, 1.7, K); e = np.concatenate([[0], np.cumsum(th / th.sum())])
    i = np.clip(np.searchsorted(e, t, side='right') - 1, 0, K - 1); hard = np.tile([.9, .25, .65, .1], K)[:K] + r.uniform(-.12, .12, K)
    inside = (t - e[i]) * N; left = (e[i + 1] - t) * N; near = np.minimum(inside, left)
    # soft step from one layer to the next
    def smooth_layers(v, s):
        up, dn = v[(i - 1) % K], v[(i + 1) % K]; a = v[i]
        return np.where(inside < left, a + (up - a) * .5 * (1 - sm(0, s, inside)), a + (dn - a) * .5 * (1 - sm(0, s, left)))
    base = smooth_layers(hard, 26).astype(np.float32)
    belly = np.sqrt(np.clip(1 - (2 * inside / (inside + left) - 1) ** 2, 0, 1))
    # blocks: joints run up through the hard layers, each block a little in or out and turned
    jx = XX + w2 * .035 + w3 * .004 + (i * i * .618) % 1; row = 0
    ids, edge, off, n = cells(seed + 5, 9, 1, jx + row * 3.3, np.full_like(XX, .5), 1.0)
    lid = (ids + i * 31) % 997; rb = r.random(997).astype(np.float32); rt = (r.random((997, 2)) - .5).astype(np.float32)
    ledge = np.clip(smooth_layers(hard, 8), 0, 1).astype(np.float32); strong = sm(.35, .7, ledge)
    joint = (1 - sm(0, .0035 + .004 * rb[lid], edge + w3 * .003)) * strong * (rb[lid] > .35)
    block = (rb[lid] - .5) * .22 + off[..., 0] * rt[lid, 0] * 2.2
    # chips: broken faces
    ci, ce, co, cn = cells(seed + 6, 16, 22, XX + w3 * .02 + w2 * .03, t + w3 * .01, .95); cr = np.random.default_rng(seed + 7); ct = (cr.random((cn, 3)) - .5).astype(np.float32)
    chip = ct[ci, 0] * .10 + co[..., 0] * ct[ci, 1] * 3.2 + co[..., 1] * ct[ci, 2] * 3.2
    lam = (np.sin(2 * np.pi * (t * 60 + w2 * 1.2 + w1 * 1.5)) * .5 + .5) * (.3 + .7 * noise(seed + 14, 2, 9, 1, .4, 2)); lam2 = np.sin(2 * np.pi * (t * 131 + w2 * 1.5)) * .5 + .5
    flute = noise(seed + 8, 5, 26, 1.0, 1, 5); gully = sm(.55, .95, flute)
    fine = noise(seed + 9, 40, 500, .55); mid = noise(seed + 10, 8, 40, .9)
    pit = noise(seed + 11, 22, 60, .2, 1, 1.5); hole = sm(.80, .93, pit) * (1 - strong) * sm(0, 30, near)
    h = .46 * base + .12 * belly + (block + chip * .9) * (.35 + .65 * strong) * .5 + .030 * lam * (1.25 - strong) + .007 * lam2 - .11 * gully * (.5 + .5 * (1 - strong)) + .06 * mid + .008 * fine - .20 * joint - .15 * hole
    h = norm(h)
    pal = np.array(palette, np.float32) / 255; order = []
    while len(order) < K:
        for p in r.permutation(len(pal)):
            if not order or order[-1] != p: order.append(p)
    c = pal[np.array(order[:K])[i]]
    # the colour of a layer runs a little into the next, and changes along it
    soft = warp(c[..., 0], w3 * .004, w3 * .012), warp(c[..., 1], w3 * .004, w3 * .012), warp(c[..., 2], w3 * .004, w3 * .012)
    c = np.stack(soft, -1); along = noise(seed + 12, 2, 9, 1, .5, 2)
    c = c * (.86 + .26 * along[..., None]) * (.96 + .07 * fine[..., None]) * (.95 + .09 * lam[..., None]) * (1 + (rb[lid] - .5)[..., None] * .16 * strong[..., None])
    # desert varnish: dark streaks that run down from the ledges
    lip = np.clip(np.roll(blur(h, 4), 14, 0) - blur(h, 4), 0, 1); run = lip.copy()
    for s in (16, 32, 64, 128): run = np.maximum(run, np.roll(run, s, 0) * .9)
    streak = sm(.45, .8, noise(seed + 13, 18, 160, .6, 1, 24)) * np.clip(run * 7, 0, 1)
    c = mix(c, c * np.array([.62, .46, .42], np.float32), streak * (.38 if pale else .62))
    # sand and sun on the ledges' upper sides
    top = np.clip((blur(h, 3) - np.roll(blur(h, 3), 7, 0)) * 9, 0, 1) * (.35 + .65 * mid)
    c = mix(c, col(*dust), np.clip(top * .85, 0, .8)); c *= (1 - .55 * joint)[..., None]
    rough = .80 + .12 * fine - .14 * strong * (1 - fine) + .08 * top - .10 * streak
    return finish(name, c, h, rough, studs, depth, ao=.95, edge=.8)

def cliff(name='GDX_Cliff'):   # the cliffs: rust, orange, amber, cream
    return strata(name, 110, 15, [(190, 84, 44), (214, 112, 58), (226, 138, 74), (236, 166, 98), (172, 70, 38), (240, 190, 130), (204, 98, 50)])
def pale(name='GDX_PaleCliff'):   # where the sand stands upright: cream and honey layers
    return strata(name, 230, 13, [(238, 198, 142), (230, 180, 120), (244, 212, 160), (222, 164, 102), (236, 190, 128)], dust=(250, 226, 178), pale=True)

def slick(name='GDX_Slickrock', seed=340, studs=44, depth=2.3):   # the top of the sandstone: worn smooth, cracked in plates, sand in the hollows
    w1 = noise(seed, 1, 3, 1.5) - .5; w2 = noise(seed + 1, 4, 16, 1.2) - .5; w3 = noise(seed + 2, 20, 80, 1) - .5
    i, e, o, n = cells(seed + 3, 4, 4, XX + w2 * .07 + w3 * .004, YY + w1 * .05 + w2[::-1] * .07 + w3 * .004, .95)
    i2, e2, o2, n2 = cells(seed + 4, 12, 12, XX + w2 * .05 + w3 * .006, YY + w3 * .006 - w2 * .05, .95)
    r = np.random.default_rng(seed + 5); a = r.random(n).astype(np.float32); tl = (r.random((n, 2)) - .5).astype(np.float32); a2 = r.random(n2).astype(np.float32); t2 = (r.random((n2, 2)) - .5).astype(np.float32)
    open_ = sm(.48, .74, noise(seed + 6, 2, 7)); wide = .002 + .006 * open_; crack = (1 - sm(0, wide, e)) * open_; round_ = 1 - (1 - sm(0, .06, e) ** .6) * (.25 + .75 * open_)
    part = sm(.55, .7, noise(seed + 7, 2, 7)); small = (1 - sm(0, .003, e2)) * part * .5
    bed = (YY * 9 + w1 * 2.6 + w2 * .7) % 1; line = np.abs(bed - .5) * 2
    big = noise(seed + 8, 2, 8, 1.1); fine = noise(seed + 9, 40, 500, .55); mid = noise(seed + 10, 10, 50, .9)
    pits = sm(.88, .97, noise(seed + 11, 18, 45, .2))
    h = .30 * round_ + .22 * big + .12 * a[i] + (o[..., 0] * tl[i, 0] + o[..., 1] * tl[i, 1]) * 1.0 + .07 * line + (a2[i2] * .07 + (o2[..., 0] * t2[i2, 0] + o2[..., 1] * t2[i2, 1]) * 1.4) * part + .05 * mid + .006 * fine - .22 * crack - .07 * small - .10 * pits
    h = norm(h)
    c = ramp(np.clip(.55 * line + .3 * big + .25 * a[i] - .05, 0, 1), [(0, (196, 98, 52)), (.35, (216, 124, 68)), (.7, (230, 152, 90)), (1, (238, 178, 116))])
    wash = noise(seed + 13, 1, 4, 1.3, 1, 1.9)   # broad stains: iron-red here, bleached there, so a far slope is never one colour
    c = mix(c, c * np.array([.80, .66, .56], np.float32), sm(.52, .82, wash) * .8); c = mix(c, col(244, 196, 138), sm(.48, .16, wash) * .55)
    c = c * (.95 + .08 * fine[..., None]) * (1 + (a2[i2] - .5)[..., None] * .12 * part[..., None]); c *= (1 - .36 * crack - .22 * small)[..., None]
    low = np.clip((blur(h, 90) - blur(h, 8)) * 3.4, -1, 1); sand = sm(.10, .5, low + .34 * (big < .5) * (1 - big) + .24 * (mid - .5)) * (1 - .35 * crack)
    grain = noise(seed + 12, 200, 900, .1); hs = np.minimum(h + sand * .10, 1)
    sc = ramp(.5 + .5 * np.sin(2 * np.pi * (XX * 30 + w2 * 3 + w1 * 2)) * .5 + .2 * grain - .1, [(0, (226, 176, 112)), (1, (246, 212, 152))])
    c = mix(c, sc, sand * .92); h = h * (1 - sand) + (blur(h, 24) + .05 + .006 * grain) * sand
    return finish(name, c, h, .78 + .12 * fine + .14 * sand - .08 * round_ * (1 - sand), studs, depth, ao=.62, edge=.7)

def rock(name='GDX_Rock', seed=450, studs=26, depth=2.6):   # broken rock: flat faces knocked off at angles, cracks, lichen-dark hollows
    w2 = noise(seed, 3, 12, 1.2) - .5; w3 = noise(seed + 1, 16, 70, 1) - .5; w4 = noise(seed + 2, 3, 12, 1.2) - .5
    h = np.zeros((N, N), np.float32); tone = np.zeros((N, N), np.float32); gap = np.zeros((N, N), np.float32)
    for o_, (m, amp, tilt, width) in enumerate(((5, .5, 1.7, .006), (11, .2, 1.9, .0035), (26, .07, 1.6, 0))):
        i, e, o, n = cells(seed + 10 + o_, m, m, XX + w2 * .06 + w3 * .008, YY + w4 * .06 - w3 * .008, .98); r = np.random.default_rng(seed + 20 + o_)
        a, tl = r.random(n).astype(np.float32), (r.random((n, 2)) - .5).astype(np.float32)
        h += amp * (a[i] * .7 + (o[..., 0] * tl[i, 0] + o[..., 1] * tl[i, 1]) * tilt * m * .5); tone += amp * a[i]
        if width: gap = np.maximum(gap, (1 - sm(0, width * (.4 + 1.2 * noise(seed + 30 + o_, 3, 10)), e)) * sm(.5, .68, noise(seed + 40 + o_, 2, 8)))
    h = blur(h, 2.2); big = noise(seed + 3, 2, 7, 1.1); mid = noise(seed + 4, 10, 50, .8); fine = noise(seed + 5, 40, 500, .5)
    scratch = sm(.7, .95, noise(seed + 6, 40, 300, .3, 1, 7)); h = norm(h + .10 * big + .04 * mid + .008 * fine - .17 * gap - .012 * scratch)
    c = ramp(np.clip(.55 * norm(tone) + .35 * big + .2 * mid - .08, 0, 1), [(0, (166, 84, 48)), (.35, (196, 108, 62)), (.7, (216, 136, 82)), (1, (232, 168, 112))])
    c = c * (.94 + .10 * fine[..., None]); c *= (1 - .55 * gap)[..., None]; c = mix(c, c * np.array([.70, .60, .58], np.float32), sm(.55, .85, noise(seed + 7, 4, 18, .9)) * .5)
    return finish(name, c, h, .74 + .16 * fine + .1 * mid - .06, studs, depth, ao=1.0, edge=1.0)

def ripples(seed, waves, angle, spread, turn):
    """wind ripples that fork and fade like real ones: noise kept to one direction and wavelength; its phase gives an uneven wave, gentle to windward, steep to lee"""
    w = np.random.default_rng(seed).standard_normal((N, N)).astype(np.float32); f = np.fft.fft2(w); fy = np.fft.fftfreq(N, 1 / N)[:, None]; fx = np.fft.fftfreq(N, 1 / N)[None, :]
    kx, ky = waves * np.cos(angle), waves * np.sin(angle); al = ((fx - kx) * np.cos(angle) + (fy - ky) * np.sin(angle)) / spread; ac = (-(fx - kx) * np.sin(angle) + (fy - ky) * np.cos(angle)) / turn
    z = np.fft.ifft2(f * np.exp(-.5 * (al ** 2 + ac ** 2))); ph = (np.angle(z) / (2 * np.pi)) % 1; amp = norm(np.abs(z))
    return np.where(ph < .68, sm(0, .68, ph), 1 - sm(.68, 1, ph)).astype(np.float32), amp
def sand(name='GDX_Sand', seed=560, studs=36, depth=1.15):   # wind-blown sand: big low waves, ripples over them, grains, darker in the hollows
    a = 1.32; r1, a1 = ripples(seed, 24, a, 3.2, 3.4); r0, a0 = ripples(seed + 1, 5, a + .22, 1.3, 1.5); r2, a2 = ripples(seed + 2, 58, a - .35, 8, 9)
    big = noise(seed + 3, 1, 5, 1.2); mid = noise(seed + 4, 6, 24, .9); fine = noise(seed + 5, 120, 900, .15); r = np.random.default_rng(seed + 6)
    k1 = (.30 + .70 * sm(.05, .55, a1)) * (.45 + .55 * sm(.25, .6, mid)); calm = sm(.55, .85, big)
    h = .34 * blur(r0 * (.5 + .5 * a0), 10) + .22 * big + .17 * blur(r1, 1.2) * k1 * (1 - .55 * calm) + .05 * blur(r2, 1) * a2 * (1 - k1) + .05 * mid + .004 * fine
    h = norm(h); crest = blur(r1, 1.2) * k1 * (1 - .55 * calm)
    far = noise(seed + 8, 1, 3, 1.5)
    t = np.clip(.02 + .34 * blur(r0, 14) * (.4 + .6 * a0) + .30 * big + .34 * far + .22 * crest + .08 * (fine - .5), 0, 1)
    c = ramp(t, [(0, (194, 140, 92)), (.3, (216, 168, 112)), (.6, (231, 190, 136)), (.85, (242, 210, 160)), (1, (249, 225, 182))])
    dust = sm(.55, .9, noise(seed + 7, 3, 10, 1)); c = mix(c, c * np.array([1.0, .90, .80], np.float32), dust * .55)
    g = r.random((N // 2, N // 2)).astype(np.float32).repeat(2, 0).repeat(2, 1); c[g > .9965] *= .72; c[g < .003] = np.minimum(c[g < .003] * 1.16, 1)
    c = c * (.955 + .09 * fine[..., None])
    return finish(name, c, h, .86 + .1 * fine - .10 * crest, studs, depth, ao=.48, edge=.42, aotint=(.88, .60, .40), sizes=(4, 10, 30, 90), bump=.66)

def clay(name='GDX_Clay', seed=670, studs=34, depth=1.5, tones=((176, 86, 50), (204, 114, 68), (226, 150, 98)), dust=((222, 168, 106), (244, 206, 146))):   # the red clay round the ruins: dried in plates that curl, sand in the cracks
    w2 = noise(seed, 4, 16, 1.2) - .5; w3 = noise(seed + 1, 20, 80, 1) - .5; w1 = noise(seed + 2, 4, 16, 1.2) - .5
    i, e, o, n = cells(seed + 3, 9, 9, XX + w2 * .05 + w3 * .01, YY + w1 * .05 + w3 * .01, .92); i2, e2, o2, n2 = cells(seed + 4, 26, 26, XX + w2 * .05, YY + w1 * .05 + w3 * .01, .92)
    r = np.random.default_rng(seed + 5); a = r.random(n).astype(np.float32); a2 = r.random(n2).astype(np.float32); part = sm(.35, .6, noise(seed + 6, 2, 7))
    big = noise(seed + 7, 1, 5, 1.2); mid = noise(seed + 8, 8, 40, .9); fine = noise(seed + 9, 60, 700, .4)
    crack = 1 - sm(0, .0035 + .006 * mid, e); small = (1 - sm(0, .0022, e2)) * part * .6; crack = crack * sm(.3, .6, noise(seed + 12, 2, 7)); curl = np.exp(-e / .010) * (1 - crack)
    h = .30 * big + .14 * a[i] + .06 * a2[i2] * part + .16 * curl + .06 * mid + .006 * fine - .24 * crack - .09 * small; h = norm(h)
    c = ramp(np.clip(.5 * big + .3 * a[i] + .25 * mid - .05, 0, 1), list(zip((0, .5, 1), tones))) * (.91 + .16 * fine[..., None]) * (1 + (a2[i2] - .5)[..., None] * .1 * part[..., None])
    low = (blur(h, 80) - blur(h, 6)) * 2.4; s = np.clip(sm(.05, .5, low + .5 * (big - .5) + .3 * (mid - .5)) + crack * .5, 0, 1)
    c *= (1 - .5 * crack - .35 * small)[..., None]; c = mix(c, ramp(.3 + .6 * fine, list(zip((0, 1), dust))), s * .85)
    return finish(name, c, h * (1 - .5 * s) + blur(h, 20) * .5 * s, .84 + .1 * fine, studs, depth, ao=.85, edge=.6)

def crust(name='GDX_Crust'):   # the pale crust of the dried lake and the cream stone's top
    return clay(name, 910, 40, 1.1, ((214, 176, 128), (232, 202, 156), (246, 226, 188)), ((236, 204, 156), (250, 232, 196)))

def earth(name='GDX_Earth', seed=780, studs=24, depth=1.3):   # dry river-bed earth: gravel half sunk in tan silt
    w2 = noise(seed, 4, 16, 1.2) - .5; w3 = noise(seed + 1, 20, 90, 1) - .5; big = noise(seed + 2, 1, 5, 1.2); mid = noise(seed + 3, 8, 40, .9); fine = noise(seed + 4, 60, 700, .4)
    h = .25 * big + .10 * mid + .008 * fine; c = ramp(np.clip(.7 * big + .3 * mid, 0, 1), [(0, (184, 132, 84)), (.5, (208, 160, 106)), (1, (228, 188, 134))]) * (.91 + .16 * fine[..., None])
    for m, size, keep, sd in ((13, .40, .45, 1), (30, .42, .5, 2), (64, .42, .55, 3)):
        i, e, o, n = cells(seed + 10 * sd, m, m, XX + w3 * .012, YY + w2 * .01, .7); r = np.random.default_rng(seed + 10 * sd + 1); on, a = r.random(n).astype(np.float32), r.random(n).astype(np.float32); th = r.random(n) * 3.14; q = (.6 + .4 * r.random(n)).astype(np.float32)
        u = o[..., 0] * np.cos(th)[i] + o[..., 1] * np.sin(th)[i]; v = -o[..., 0] * np.sin(th)[i] + o[..., 1] * np.cos(th)[i]
        d = np.sqrt(u * u + (v / q[i]) ** 2) * m / (size * (.55 + .45 * a[i])); here = (on[i] < keep * (.5 + big)) & (d < 1)
        dome = np.sqrt(np.clip(1 - d ** 2.6, 0, 1)) * here; h = np.maximum(h, h * .8 + dome * (2.4 / m + .02)); stone = ramp(a[i], [(0, (150, 82, 52)), (.4, (196, 122, 76)), (.75, (222, 166, 112)), (1, (236, 204, 160))]) * (.88 + .2 * fine[..., None])
        c = mix(c, stone, here * sm(0, .25, dome)); c *= (1 - .35 * (here & (dome < .3)))[..., None]
    return finish(name, c, norm(h), .88 + .08 * fine, studs, depth, ao=.9, edge=.5)

SETS = dict(cliff=cliff, pale=pale, slick=slick, rock=rock, sand=sand, clay=clay, crust=crust, earth=earth)
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for k in sys.argv[1:] or SETS: SETS[k]()
