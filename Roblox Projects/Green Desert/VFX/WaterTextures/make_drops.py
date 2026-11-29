"""Two droplet HUD textures with the same silhouette: an empty glass drop and a full water drop."""
import math, sys, os
import numpy as np
from PIL import Image, ImageFilter
OUT = sys.argv[1]
SS = 4
W, H = 256, 320
w, h = W * SS, H * SS
y, x = np.mgrid[0:h, 0:w].astype(float)
x = x / w - 0.5           # -0.5..0.5
y = y / h                  # 0 top .. 1 bottom
def smooth(a, b, t):
    t = np.clip((t - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
# silhouette: a circle at the bottom (centre y .64, radius .3 of width) and a curved tip to y .04
cy, R = 0.635, 0.36
ry = R * w / h
d = np.sqrt((x / R) ** 2 + ((y - cy) / ry) ** 2)
body = d <= 1
t = np.clip((cy - y) / (cy - 0.04), 0, 1)           # 0 at circle centre .. 1 at tip
half = R * np.sqrt(np.clip(1 - t, 0, 1)) ** 1.25 * (1 - 0.15 * t)
tip = (y < cy) & (y > 0.04) & (np.abs(x) <= half)
m = np.clip(body.astype(float) + tip.astype(float), 0, 1)
m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(SS * 1.2))) / 255
mask = smooth(0.45, 0.55, m)
# distance to the edge, roughly, from a blurred mask
soft = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(SS * 7))) / 255
rim = mask * (1 - smooth(0.55, 0.8, soft))          # a band just inside the edge
def mix(a, b, k): return a * (1 - k[..., None]) + np.array(b) * k[..., None]
WHITE = [1, 1, 1]
hl = (1 - smooth(0.04, 0.06, np.sqrt(((x + 0.13) / 1.0) ** 2 + ((y - 0.5) / 1.6) ** 2))) * mask   # tall highlight
dot = (1 - smooth(0.02, 0.03, np.sqrt((x + 0.1) ** 2 + ((y - 0.68) * 0.8) ** 2))) * mask
# glass (empty): dark blue, see-through, white rim
g = np.zeros((h, w, 3)) + np.array([0.05, 0.15, 0.32])
g = mix(g, [0.1, 0.26, 0.48], smooth(0.2, 0.9, y))
g = mix(g, WHITE, np.clip(rim * 1.0, 0, 1))
g = mix(g, WHITE, np.clip(hl * 0.55 + dot * 0.6, 0, 1))
ga = np.clip(mask * 0.8 + rim * 0.2 + hl * 0.2, 0, 1)
# water (full): cyan to deep blue, highlights, a light rim
c = np.zeros((h, w, 3)) + np.array([0.55, 0.92, 1.0])
c = mix(c, [0.18, 0.62, 1.0], smooth(0.15, 0.7, y))
c = mix(c, [0.08, 0.38, 0.86], smooth(0.65, 1.0, y))
c = mix(c, [0.85, 0.98, 1.0], np.clip(rim * 0.6, 0, 1))
c = mix(c, WHITE, np.clip(hl + dot, 0, 1))
ca = mask
def save(name, rgb, a):
    img = np.dstack([np.clip(rgb, 0, 1) * 255, np.clip(a, 0, 1)[..., None] * 255]).astype(np.uint8)
    Image.fromarray(img, "RGBA").resize((W, H), Image.LANCZOS).save(os.path.join(OUT, name)); print("wrote", name)
save("GD_DropGlass.png", g, ga)
save("GD_DropWater.png", c, ca)
