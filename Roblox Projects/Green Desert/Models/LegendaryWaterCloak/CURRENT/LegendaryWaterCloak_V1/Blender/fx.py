"""small pictures for the cloak's effects: a stream that tiles, a drop, mist"""
import numpy as np
from PIL import Image, ImageFilter
rng = np.random.default_rng(4); O = 'out/'
W, H = 128, 256; y, x = np.mgrid[0:H, 0:W]; a = np.zeros((H, W)); t = y / H * 2 * np.pi
for i in range(15):
    c = rng.uniform(.14, .86) * W; am = rng.uniform(2, 8); ph = rng.uniform(0, 6.3); n = rng.integers(1, 3); w = rng.uniform(1.0, 3.2); cx = c + am * np.sin(t * n + ph) + am * .4 * np.sin(t * 3 + ph * 2)
    br = .5 + .5 * np.sin(t * rng.integers(1, 3) + rng.uniform(0, 6.3)); a += np.exp(-((x - cx) / w) ** 2) * (br ** 1.6) * rng.uniform(.5, 1)
a += .16 * np.exp(-((x - W / 2) / (W * .26)) ** 2); a *= np.clip(np.minimum(x, W - 1 - x) / (W * .16), 0, 1) ** 1.3; a = np.clip(a, 0, 1)
g = 205 + 50 * a; Image.fromarray(np.dstack([g, g, np.full_like(g, 255), a * 255]).astype(np.uint8)).save(O + 'Stream.png')
N = 128; y, x = (np.mgrid[0:N, 0:N] + .5) / N * 2 - 1; r = np.hypot(x, y); body = np.clip((.86 - r) * 14, 0, 1); rim = np.exp(-((r - .74) / .13) ** 2); hi = np.exp(-(((x + .28) / .2) ** 2 + ((y + .32) / .16) ** 2))
al = body * np.clip(.42 + .5 * rim + hi, 0, 1); v = np.clip(.62 + .38 * rim + hi, 0, 1); Image.fromarray((np.dstack([v, v, np.clip(v + .1, 0, 1), al]) * 255).astype(np.uint8)).save(O + 'Drop.png')
n = np.zeros((N, N))
for s, k in ((6, .5), (12, .3), (24, .2)): n += k * np.asarray(Image.fromarray((rng.random((s, s)) * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)) / 255
al = np.clip(1 - r, 0, 1) ** 1.3 * np.clip(n * 1.7 - .25, 0, 1); o = np.full((N, N), 255.); Image.fromarray(np.dstack([o, o, o, al * 255]).astype(np.uint8)).save(O + 'Mist.png')
