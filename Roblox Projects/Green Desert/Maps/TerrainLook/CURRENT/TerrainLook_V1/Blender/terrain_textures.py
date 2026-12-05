
# terrain_textures.py (2026-12-05): tileable PBR terrain textures for Green Desert, made to match the owner's
# reference photos (layered salmon sandstone, pale peach sand, orange weathered granite, red Bayanzag clay, dry ground).
# Pure numpy, periodic (FFT) noise, so every map tiles seamlessly. Writes <Name>_Color/_Normal/_Roughness.png (1024).
# Run inside Blender: exec(open(path).read()); build_all(out_dir)
import numpy as np, os

N = 1024

def _norm(a):
    a = a - a.min()
    return a / max(a.max(), 1e-9)

def fnoise(rng, beta=1.8, fmin=0.0, fmax=0.5, ax=1.0, ay=1.0):
    w = rng.standard_normal((N, N))
    fy = np.fft.fftfreq(N)[:, None] * ay
    fx = np.fft.fftfreq(N)[None, :] * ax
    f = np.sqrt(fx * fx + fy * fy)
    f[0, 0] = 1.0
    filt = f ** (-beta)
    filt *= np.exp(-(f / fmax) ** 2)
    if fmin > 0:
        filt *= 1 - np.exp(-(f / fmin) ** 2)
    filt[0, 0] = 0
    return _norm(np.real(np.fft.ifft2(np.fft.fft2(w) * filt)))

def sample(img, xs, ys):
    x0 = np.floor(xs).astype(int); y0 = np.floor(ys).astype(int)
    fx = xs - x0; fy = ys - y0
    x0 %= N; y0 %= N; x1 = (x0 + 1) % N; y1 = (y0 + 1) % N
    if img.ndim == 3:
        fx = fx[..., None]; fy = fy[..., None]
    a = img[y0, x0] * (1 - fx) + img[y0, x1] * fx
    b = img[y1, x0] * (1 - fx) + img[y1, x1] * fx
    return a * (1 - fy) + b * fy

YY, XX = np.mgrid[0:N, 0:N].astype(np.float64)

def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)

def lerpc(c0, c1, t):
    c0 = np.array(c0, float) / 255; c1 = np.array(c1, float) / 255
    return c0 + (c1 - c0) * t[..., None]

def normal_map(h, s):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * N
    gr = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * N
    n = np.stack([-gx * s, gr * s, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5

def save(name, arr, out, bpy):
    if arr.ndim == 2:
        arr = np.repeat(arr[..., None], 3, -1)
    rgba = np.concatenate([np.clip(arr, 0, 1), np.ones((N, N, 1))], -1)[::-1].astype(np.float32)
    im = bpy.data.images.get(name) or bpy.data.images.new(name, N, N, alpha=False)
    if im.size[0] != N:
        im.scale(N, N)
    im.colorspace_settings.name = 'sRGB' if name.endswith('_Color') else 'Non-Color'
    im.pixels.foreach_set(rgba.ravel())
    im.filepath_raw = os.path.join(out, name + '.png')
    im.file_format = 'PNG'
    im.save()

# ---------- sandstone: layered bands, cross-bedding, tafoni pits, desert varnish ----------
def sandstone(seed=11):
    rng = np.random.default_rng(seed)
    K = 14
    th = rng.uniform(0.4, 1.6, K); edges = np.concatenate([[0], np.cumsum(th / th.sum())])
    # (v2) softer palette: in-game the full-contrast bands read as zebra stripes on big slopes
    pal = np.array([(230, 198, 162), (222, 174, 134), (212, 148, 108), (200, 128, 88), (190, 116, 78),
                    (234, 206, 172), (218, 162, 120), (204, 136, 96)], float) / 255
    lay = rng.integers(0, len(pal), K); hard = rng.uniform(0, 1, K)
    warp = fnoise(rng, 2.2, fmax=0.01) - 0.5
    warp2 = fnoise(rng, 2.0, fmax=0.04) - 0.5
    t = (YY / N + warp * 0.10 + warp2 * 0.015) % 1.0
    idx = np.clip(np.searchsorted(edges, t, side='right') - 1, 0, K - 1)
    within = (t - edges[idx]) / (edges[idx + 1] - edges[idx])
    col = pal[lay[idx]]
    # cross-bedding: thin diagonal laminae inside each layer
    lam = np.sin(2 * np.pi * (XX / N * 6 + within * 7 + idx * 1.7 + warp2 * 3))
    col = col * (1 + 0.03 * lam[..., None])
    fine = fnoise(rng, 1.2, fmax=0.5)
    mid = fnoise(rng, 1.8, fmax=0.06)
    col = col * (0.88 + 0.22 * fine[..., None]) * (0.9 + 0.18 * mid[..., None])
    # tafoni / honeycomb pits on soft layers
    pits = fnoise(rng, 1.0, fmin=0.02, fmax=0.06)
    soft = (hard[idx] < 0.45).astype(float)
    hole = smooth((pits - 0.72) / 0.08) * soft
    col = col * (1 - 0.45 * hole[..., None])
    # vertical varnish streaks
    streak = fnoise(rng, 1.6, fmax=0.2, ax=1.0, ay=14.0)  # vertical (slow in y)
    col = col * (0.93 + 0.1 * streak[..., None])
    ledge = hard[idx] * 0.6 + 0.4 * (1 - np.abs(within - 0.5) * 2) ** 0.5 * (0.4 + hard[idx])
    h = 0.55 * ledge + 0.15 * mid + 0.06 * fine + 0.05 * lam - 0.35 * hole
    rough = np.clip(0.82 + 0.1 * fine + 0.1 * hole, 0, 1)
    return col, normal_map(h, 1.0 / N * 6), rough

# ---------- sand: pale peach with wind ripples and grains ----------
def sand(seed=21):
    rng = np.random.default_rng(seed)
    warp = fnoise(rng, 2.2, fmax=0.015) - 0.5
    w2 = fnoise(rng, 2.0, fmax=0.05) - 0.5
    ph = XX / N * 22 + YY / N * 3 + warp * 2.2 + w2 * 0.6
    rip = 0.5 + 0.5 * np.sin(2 * np.pi * ph) ; rip = rip ** 1.6
    big = fnoise(rng, 2.0, fmax=0.02)
    grain = rng.random((N, N))
    col = lerpc((214, 176, 136), (236, 208, 172), smooth(big * 0.8 + rip * 0.35))
    col *= (0.94 + 0.08 * grain[..., None])
    dark = (rng.random((N, N)) > 0.992); light = (rng.random((N, N)) > 0.99)
    col[dark] *= 0.72; col[light] = np.minimum(col[light] * 1.15, 1)
    h = 0.6 * rip + 0.25 * big + 0.08 * grain
    return col, normal_map(h, 0.9 / N * 6), np.clip(0.9 + 0.08 * grain, 0, 1)

# ---------- rock: weathered orange granite with cracks (boulder piles) ----------
def rock(seed=31):
    rng = np.random.default_rng(seed)
    big = fnoise(rng, 2.0, fmax=0.03); mid = fnoise(rng, 1.7, fmax=0.12); fine = fnoise(rng, 1.0, fmax=0.5)
    cr = fnoise(rng, 2.0, fmax=0.04); cr2 = fnoise(rng, 2.0, fmax=0.09)
    crack = np.maximum(1 - np.abs(cr - 0.5) / 0.012, 0) + 0.6 * np.maximum(1 - np.abs(cr2 - 0.5) / 0.008, 0)
    crack = np.clip(crack, 0, 1)
    col = lerpc((170, 98, 58), (222, 158, 104), smooth(big * 0.7 + mid * 0.5 - 0.1))
    speck = rng.random((N, N))
    col *= (0.86 + 0.22 * fine[..., None])
    col[speck > 0.985] *= 0.6; col[speck < 0.01] = np.minimum(col[speck < 0.01] * 1.25, 1)
    col *= (1 - 0.55 * crack[..., None])
    h = 0.5 * big + 0.3 * mid + 0.1 * fine - 0.5 * crack
    return col, normal_map(h, 1.4 / N * 6), np.clip(0.78 + 0.15 * fine + 0.1 * crack, 0, 1)

# ---------- badlands: red Bayanzag clay with vertical erosion runnels ----------
def badlands(seed=41):
    rng = np.random.default_rng(seed)
    run = fnoise(rng, 1.0, fmin=0.012, fmax=0.45, ax=1.0, ay=10.0)  # vertical runnels
    big = fnoise(rng, 2.0, fmax=0.025); fine = fnoise(rng, 1.0, fmax=0.5)
    band = 0.5 + 0.5 * np.sin(2 * np.pi * (YY / N * 5 + (big - 0.5) * 0.8))
    col = lerpc((184, 90, 52), (226, 150, 100), smooth(big * 0.55 + band * 0.12 + run * 0.5 - 0.1))
    col *= (0.88 + 0.2 * fine[..., None])
    gully = smooth((run - 0.6) / 0.25)
    col *= (1 - 0.3 * gully[..., None])
    h = 0.5 * (1 - gully) + 0.25 * band + 0.15 * big + 0.05 * fine
    return col, normal_map(h, 1.3 / N * 6), np.clip(0.86 + 0.1 * fine, 0, 1)

# ---------- ground: dry tan earth with pebbles and cracks ----------
def ground(seed=51):
    rng = np.random.default_rng(seed)
    big = fnoise(rng, 2.0, fmax=0.03); fine = fnoise(rng, 1.0, fmax=0.5)
    col = lerpc((176, 132, 94), (214, 176, 134), smooth(big * 0.9 + fine * 0.2 - 0.05))
    h = 0.4 * big + 0.08 * fine
    peb = np.zeros((N, N)); pcol = np.zeros((N, N, 3))
    for _ in range(650):
        cx, cy = rng.uniform(0, N, 2); r = rng.uniform(3, 11) * rng.choice([1, 1, 1, 1.8])
        tone = rng.choice([0.7, 0.85, 1.05, 1.15])
        x0, y0 = int(cx - r - 1), int(cy - r - 1); size = int(2 * r + 3)
        ys = (np.arange(y0, y0 + size) % N); xs = (np.arange(x0, x0 + size) % N)
        gy, gx = np.meshgrid(np.arange(y0, y0 + size) - cy, np.arange(x0, x0 + size) - cx, indexing='ij')
        d = np.sqrt((gx / r) ** 2 + (gy / (r * rng.uniform(0.6, 1))) ** 2)
        dome = np.clip(1 - d * d, 0, 1)
        sub = peb[np.ix_(ys, xs)]
        peb[np.ix_(ys, xs)] = np.maximum(sub, dome)
        m = dome > 0
        blk = pcol[np.ix_(ys, xs)]; blk[m] = tone; pcol[np.ix_(ys, xs)] = blk
    pm = (peb > 0)[..., None]
    col = np.where(pm, col * np.where(pcol > 0, pcol, 1) * (0.85 + 0.25 * peb[..., None]), col)
    cr = fnoise(rng, 2.0, fmax=0.05)
    crack = np.clip(np.maximum(1 - np.abs(cr - 0.5) / 0.006, 0), 0, 1) * (peb == 0)
    col *= (1 - 0.35 * crack[..., None])
    h = h + 0.5 * peb - 0.3 * crack
    return col, normal_map(h, 1.2 / N * 6), np.clip(0.9 - 0.15 * peb, 0, 1)

SETS = {'GDT_Sandstone': sandstone, 'GDT_Sand': sand, 'GDT_Rock': rock, 'GDT_Badlands': badlands, 'GDT_Ground': ground}

def build_all(out, bpy, only=None):
    done = []
    for name, fn in SETS.items():
        if only and name not in only:
            continue
        c, n, r = fn()
        save(name + '_Color', c, out, bpy); save(name + '_Normal', n, out, bpy); save(name + '_Roughness', r, out, bpy)
        done.append(name)
    return done
