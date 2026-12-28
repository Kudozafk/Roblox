
# Green Desert - Colosseum seamless texture sets (Phase 4). All maps tile perfectly (FFT / modular construction).
import numpy as np, os, bpy
N = 1024
OUT = r"C:\Users\darkh\OneDrive\Documentos\Roblox Projects\Green Desert\Colosseum\Textures"
os.makedirs(OUT, exist_ok=True)
F = np.fft.fftfreq(N)
def fnoise(beta, seed, su=1.0, sv=1.0, lo=0.0):
    r = np.random.default_rng(seed)
    kv = F[:, None] * sv; ku = F[None, :] * su
    k = np.sqrt(ku * ku + kv * kv); k[0, 0] = 1.0
    amp = k ** (-beta / 2.0); amp[0, 0] = 0.0
    if lo: amp[k < lo] = 0.0
    x = np.fft.ifft2(amp * (r.standard_normal((N, N)) + 1j * r.standard_normal((N, N)))).real
    return (x - x.mean()) / (x.std() + 1e-9)
def blur(x, sigma):
    kv = F[:, None]; ku = F[None, :]
    g = np.exp(-2 * (np.pi ** 2) * (sigma ** 2) * (ku * ku + kv * kv))
    return np.fft.ifft2(np.fft.fft2(x) * g).real
def sstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def normal_from(h, strength):
    du = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    dv = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength   # rows go bottom -> top (Blender pixel order)
    n = np.stack([-du, -dv, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5                                             # OpenGL (Y+) tangent space, as Roblox expects
def ao_from(h, k=3.0):
    return np.clip(1.0 + k * (blur(h, 1.2) - blur(h, 14.0)) + 0.15 * k * (blur(h, 1.2) - blur(h, 4.0)), 0.62, 1.0)
def save(name, arr, gray=False):
    if arr.ndim == 2: arr = np.repeat(arr[:, :, None], 3, -1)
    rgba = np.concatenate([np.clip(arr, 0, 1), np.ones((N, N, 1))], -1).astype(np.float32)
    img = bpy.data.images.get(name) or bpy.data.images.new(name, N, N, alpha=False)
    if img.size[0] != N: img.scale(N, N)
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = os.path.join(OUT, name + ".png"); img.file_format = 'PNG'; img.save()
    return img
def cracks(seed, freq_lo, width, mask_thr):
    n = fnoise(2.6, seed, lo=freq_lo)
    line = 1.0 - sstep(0.0, width, np.abs(n))
    m = sstep(mask_thr, mask_thr + 0.5, fnoise(3.0, seed + 1))
    return line * m
def pits(seed, count, rmin, rmax, stretch=2.2):
    r = np.random.default_rng(seed); out = np.zeros((N, N))
    yy, xx = np.mgrid[0:N, 0:N]
    for _ in range(count):
        cx, cy = r.uniform(0, N), r.uniform(0, N); rx = r.uniform(rmin, rmax); ry = rx / stretch * r.uniform(0.7, 1.3)
        x0, x1 = int(cx - rx - 2), int(cx + rx + 3); y0, y1 = int(cy - ry - 2), int(cy + ry + 3)
        ys = np.arange(y0, y1) % N; xs = np.arange(x0, x1) % N
        gy, gx = np.meshgrid(np.arange(y0, y1), np.arange(x0, x1), indexing='ij')
        d = ((gx - cx) / rx) ** 2 + ((gy - cy) / ry) ** 2
        v = np.clip(1.0 - d, 0, 1) ** 0.6
        sub = out[np.ix_(ys, xs)]; out[np.ix_(ys, xs)] = np.maximum(sub, v)
    return out

# ---------- palette (sRGB): muted travertine / limestone, no orange ----------
PAL = np.array([[0.76, 0.69, 0.57], [0.69, 0.62, 0.51], [0.64, 0.60, 0.53], [0.72, 0.63, 0.50], [0.60, 0.55, 0.47]])

# ---------- 1. Travertine ashlar (16 x 16 studs per tile; 8 courses of 2 studs) ----------
def ashlar(seed, courses=8, joint=3.0):
    r = np.random.default_rng(seed)
    ch = N // courses
    bid = np.zeros((N, N), np.int32); edge = np.full((N, N), 99.0)
    yy, xx = np.mgrid[0:N, 0:N]
    nb = 0
    for c in range(courses):
        y0 = c * ch; off = r.uniform(0, N)
        cuts = [0.0]
        while cuts[-1] < N - 150:
            cuts.append(cuts[-1] + r.uniform(170, 330))
        cuts[-1] = N
        cuts = [(x + off) % N for x in cuts[:-1]]
        cuts.sort()
        rows = slice(y0, y0 + ch)
        xr = xx[rows]; yr = yy[rows] - y0
        dy = np.minimum(yr, ch - 1 - yr).astype(float)
        dx = np.full(xr.shape, 1e9)
        idx = np.zeros(xr.shape, np.int32)
        for j, cx in enumerate(cuts):
            d = np.abs(((xr - cx + N / 2) % N) - N / 2)
            dx = np.minimum(dx, d)
            nxt = cuts[(j + 1) % len(cuts)]
            span = (nxt - cx) % N or N
            inside = ((xr - cx) % N) < span
            idx[inside] = nb + j
        nb += len(cuts)
        bid[rows] = idx; edge[rows] = np.minimum(dx, dy)
    return bid, edge, nb
def make_ashlar(prefix, seed, dark=False):
    bid, edge, nb = ashlar(seed)
    r = np.random.default_rng(seed + 7)
    tint = PAL[r.integers(0, len(PAL), nb)] * 0.55 + PAL.mean(0) * 0.45; tint = tint * r.uniform(0.93, 1.06, (nb, 1))
    bulge = r.uniform(0.6, 1.0, nb)
    fine = fnoise(1.2, seed + 1); med = fnoise(2.4, seed + 2); big = fnoise(3.2, seed + 3)
    streak = fnoise(2.2, seed + 4, su=1.0, sv=7.0)
    joint = 1.0 - sstep(1.0, 4.5, edge)
    bevel = sstep(2.0, 16.0, edge) * bulge[bid]
    chip = (1.0 - sstep(4.0, 22.0, edge)) * sstep(0.35, 1.0, fnoise(1.8, seed + 5))
    cr = cracks(seed + 6, 0.004, 0.035, 0.55)
    pt = pits(seed + 8, 260, 2.5, 8.0)
    bed = fnoise(2.0, seed + 9, su=0.12, sv=1.0)
    h = 0.55 * bevel - 0.9 * joint + 0.04 * fine + 0.18 * med + 0.10 * big + 0.06 * bed - 0.5 * pt - 0.4 * cr - 0.45 * chip
    h = h - h.min(); h = h / h.max()
    ao = ao_from(h)
    col = tint[bid] * (0.93 + 0.05 * med[..., None] + 0.015 * fine[..., None] + 0.035 * bed[..., None])
    grime = np.clip(0.5 + 0.5 * streak, 0, 1)
    col *= (1.0 - 0.16 * sstep(0.45, 1.0, grime))[..., None]
    mortar = np.array([0.55, 0.49, 0.40])
    col = col * (1 - 0.8 * joint[..., None]) + mortar * 0.8 * joint[..., None]
    col = col * (1 - 0.32 * pt[..., None]) * (1 - 0.3 * cr[..., None]) * (1 - 0.1 * chip[..., None])
    col *= ao[..., None]
    if dark:
        g = col.mean(-1, keepdims=True); col = (col * 0.55 + g * 0.45 * np.array([0.98, 0.97, 0.95])) * 0.62
    rough = np.clip(0.82 + 0.06 * med + 0.1 * joint + 0.05 * pt - 0.06 * bevel * (1 - joint), 0.6, 1.0)
    save(prefix + "_Color", col); save(prefix + "_Normal", normal_from(h, 22.0)); save(prefix + "_Roughness", rough)
    save(prefix + "_Height", h); save(prefix + "_AO", ao)
make_ashlar("Travertine_Ashlar", 11)
make_ashlar("Travertine_Ashlar_Shade", 11, dark=True)

# ---------- 2. Smooth travertine for columns, cornices, mouldings (12 studs per tile) ----------
def make_trim(prefix, seed):
    fine = fnoise(1.1, seed); med = fnoise(2.4, seed + 1); band = fnoise(2.0, seed + 2, su=6.0, sv=1.0)
    streak = fnoise(2.2, seed + 3, su=1.0, sv=8.0)
    pt = pits(seed + 4, 330, 1.8, 6.5, 3.0); cr = cracks(seed + 5, 0.004, 0.03, 0.75)
    h = 0.03 * fine + 0.15 * med + 0.08 * band - 0.5 * pt - 0.35 * cr
    h = (h - h.min()) / (h.max() - h.min()); ao = ao_from(h, 2.5)
    base = np.array([0.78, 0.72, 0.61])
    col = base * (0.94 + 0.04 * med[..., None] + 0.03 * band[..., None])
    col *= (1.0 - 0.14 * sstep(0.4, 1.0, 0.5 + 0.5 * streak))[..., None]
    col *= (1 - 0.3 * pt[..., None]) * (1 - 0.3 * cr[..., None]) * ao[..., None]
    rough = np.clip(0.76 + 0.06 * med + 0.08 * pt, 0.55, 1.0)
    save(prefix + "_Color", col); save(prefix + "_Normal", normal_from(h, 16.0)); save(prefix + "_Roughness", rough)
    save(prefix + "_Height", h); save(prefix + "_AO", ao)
make_trim("Travertine_Trim", 31)

# ---------- 3. Exposed rubble core (opus caementicium) for broken walls (8 studs per tile) ----------
def make_core(prefix, seed):
    r = np.random.default_rng(seed); cell = 42; G = N // cell
    pts = r.uniform(0, cell, (G, G, 2)); tint = r.uniform(0.75, 1.1, (G, G)); rad = r.uniform(0.55, 0.85, (G, G))
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    cy = (yy // cell).astype(int); cx = (xx // cell).astype(int)
    best = np.full((N, N), 1e9); second = np.full((N, N), 1e9); who = np.zeros((N, N, 2), int)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            gy = (cy + oy) % G; gx = (cx + ox) % G
            py = (cy + oy) * cell + pts[gy, gx, 0]; px = (cx + ox) * cell + pts[gy, gx, 1]
            d = np.hypot(yy - py, xx - px)
            closer = d < best
            second = np.where(closer, best, np.minimum(second, d)); best = np.where(closer, d, best)
            who[..., 0] = np.where(closer, gy, who[..., 0]); who[..., 1] = np.where(closer, gx, who[..., 1])
    gap = second - best
    stone = sstep(2.0, 9.0, gap) * sstep(0.0, 1.0, rad[who[..., 0], who[..., 1]] * cell * 0.5 - best * 0.4 + 6)
    fine = fnoise(1.2, seed + 1); med = fnoise(2.5, seed + 2)
    h = 0.75 * stone * (0.9 + 0.1 * fine) + 0.12 * med + 0.02 * fine
    h = (h - h.min()) / (h.max() - h.min()); ao = ao_from(h, 1.6)
    mortar = np.array([0.58, 0.52, 0.44]); st = np.array([0.66, 0.59, 0.49]) * tint[who[..., 0], who[..., 1]][..., None]
    col = mortar * (1 - stone[..., None]) + st * stone[..., None]
    col *= (0.92 + 0.06 * med[..., None]) * ao[..., None]
    rough = np.clip(0.9 + 0.05 * (1 - stone) + 0.03 * med, 0.7, 1.0)
    save(prefix + "_Color", col); save(prefix + "_Normal", normal_from(h, 26.0)); save(prefix + "_Roughness", rough)
    save(prefix + "_Height", h); save(prefix + "_AO", ao)
make_core("Rubble_Core", 51)

# ---------- 4. Desert sand (24 studs per tile) ----------
def make_sand(prefix, seed):
    warp = fnoise(3.0, seed); warp2 = fnoise(2.6, seed + 1)
    yy, xx = np.mgrid[0:N, 0:N] / N
    rip = np.sin(2 * np.pi * (14 * yy + 3 * xx + 0.9 * warp + 0.25 * warp2))
    rip = np.sign(rip) * np.abs(rip) ** 0.7
    amp = sstep(-0.6, 0.8, fnoise(3.2, seed + 2))
    grain = fnoise(0.6, seed + 3); med = fnoise(2.6, seed + 4)
    peb = pits(seed + 5, 260, 2.0, 6.0, 1.3)
    h = 0.30 * rip * amp + 0.04 * grain + 0.20 * med + 0.35 * peb
    h = (h - h.min()) / (h.max() - h.min()); ao = ao_from(h, 0.8)
    base = np.array([0.80, 0.69, 0.52])
    col = base * (0.95 + 0.035 * med[..., None] + 0.012 * grain[..., None] + 0.045 * (rip * amp)[..., None])
    col = col * (1 - 0.7 * peb[..., None]) + np.array([0.62, 0.57, 0.50]) * 0.7 * peb[..., None]
    col *= ao[..., None]
    rough = np.clip(0.93 + 0.04 * grain, 0.8, 1.0)
    save(prefix + "_Color", col); save(prefix + "_Normal", normal_from(h, 10.0)); save(prefix + "_Roughness", rough)
    save(prefix + "_Height", h); save(prefix + "_AO", ao)
make_sand("Desert_Sand", 71)
