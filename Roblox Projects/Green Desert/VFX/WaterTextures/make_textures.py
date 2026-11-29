"""Stylized water textures for Green Desert, drawn to match the VFX reference images (VFX/water*.png):
cel-shaded cyan water, white highlight edges, darker blue shading, bubbles and splash blobs.
Every texture is drawn at 4x and downsampled for smooth edges. Output: RGBA PNGs with transparent backgrounds."""
import math, sys, os
import numpy as np
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "out"
os.makedirs(OUT, exist_ok=True)
SS = 4
rng = np.random.default_rng(7)

DEEP = np.array([22, 104, 214]) / 255
MID = np.array([46, 178, 255]) / 255
LIGHT = np.array([126, 232, 255]) / 255
WHITE = np.array([1.0, 1.0, 1.0])


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def save(name, rgb, alpha, w, h):
    rgb = np.clip(rgb, 0, 1)
    alpha = np.clip(alpha, 0, 1)
    img = np.dstack([rgb * 255, alpha[..., None] * 255]).astype(np.uint8)
    im = Image.fromarray(img, "RGBA").resize((w, h), Image.LANCZOS)
    im.save(os.path.join(OUT, name))
    print("wrote", name, w, h)


def mix(a, b, t):
    t = t[..., None]
    return a * (1 - t) + b * t


# ---------- 1. Ribbon: a flowing band for Trails and Beams (tiles along its length) ----------
def ribbon():
    W, H = 512, 128
    w, h = W * SS, H * SS
    u = np.linspace(0, 1, w, endpoint=False)[None, :].repeat(h, 0)
    v = np.linspace(0, 1, h)[:, None].repeat(w, 1)
    tau = 2 * math.pi
    top = 0.2 + 0.05 * np.sin(tau * 2 * u) + 0.025 * np.sin(tau * 5 * u + 1.3)
    bot = 0.8 + 0.05 * np.sin(tau * 3 * u + 2.0) + 0.02 * np.sin(tau * 7 * u)
    inside = smooth(top - 0.02, top + 0.02, v) * (1 - smooth(bot - 0.02, bot + 0.02, v))
    across = np.clip((v - top) / (bot - top), 0, 1)  # 0 at the top edge, 1 at the bottom edge
    col = mix(LIGHT[None, None, :].repeat(h, 0).repeat(w, 1), MID[None, None, :] * np.ones((h, w, 1)), smooth(0.15, 0.55, across))
    col = mix(col, DEEP * np.ones((h, w, 1)), smooth(0.6, 1.0, across))
    # a dark current running inside
    dark = np.exp(-((across - (0.68 + 0.08 * np.sin(tau * 2 * u + 0.7))) / 0.05) ** 2)
    col = mix(col, DEEP * 0.8 * np.ones((h, w, 1)), 0.55 * dark)
    # white highlight at the top edge and two broken streaks
    hi = np.exp(-((across - 0.06) / 0.045) ** 2)
    s1 = np.exp(-((across - (0.32 + 0.07 * np.sin(tau * 3 * u + 0.4))) / 0.022) ** 2) * (np.sin(tau * 4 * u + 0.9) > -0.2)
    s2 = np.exp(-((across - (0.5 + 0.06 * np.sin(tau * 2 * u + 2.4))) / 0.016) ** 2) * (np.sin(tau * 6 * u + 2.0) > 0.1)
    white = np.clip(hi + 0.95 * s1 + 0.8 * s2, 0, 1)
    col = mix(col, WHITE * np.ones((h, w, 1)), white)
    # soft glow outside the band
    dist = np.maximum(top - v, v - bot)
    glow = 0.35 * np.exp(-np.maximum(dist, 0) / 0.05) * (1 - inside)
    alpha = np.clip(inside * (0.82 + 0.18 * white) + glow, 0, 1)
    col = mix(col, LIGHT * np.ones((h, w, 1)), (1 - inside))
    save("GD_WaterRibbon.png", col, alpha, W, H)


# ---------- 2. Swirl: a crescent swoosh for spinning particles ----------
def swirl():
    S = 256
    s = S * SS
    y, x = np.mgrid[0:s, 0:s] / s - 0.5
    r = np.sqrt(x * x + y * y)
    ang = (np.arctan2(y, x) + 2 * math.pi) % (2 * math.pi)  # 0..2pi
    sweep = math.radians(230)
    t = np.clip(ang / sweep, 0, 1)  # along the arc: 0 tail, 1 head
    on = ang <= sweep
    thick = 0.075 * np.sin(np.pi * np.clip(t, 0, 1)) ** 0.6 * (0.35 + 0.65 * t)
    radius = 0.33 + 0.04 * t
    d = (r - radius) / np.maximum(thick, 1e-4)  # -1 inner edge, +1 outer edge
    band = on * (1 - smooth(0.85, 1.0, np.abs(d)))
    col = mix(MID * np.ones((s, s, 1)), DEEP * np.ones((s, s, 1)), smooth(-0.2, -1.0, d))
    col = mix(col, LIGHT * np.ones((s, s, 1)), smooth(0.0, 0.5, d))
    col = mix(col, WHITE * np.ones((s, s, 1)), smooth(0.45, 0.8, d))
    fade = smooth(0.0, 0.45, t)
    glow = 0.3 * np.exp(-np.abs(r - radius) / 0.03) * on * fade
    alpha = np.clip(band * fade + glow * (1 - band), 0, 1)
    save("GD_WaterSwirl.png", col, alpha, S, S)


# ---------- 3. Splash ring: a foamy ring for ground ripples ----------
def splash_ring():
    S = 256
    s = S * SS
    y, x = np.mgrid[0:s, 0:s] / s - 0.5
    r = np.sqrt(x * x + y * y)
    ang = np.arctan2(y, x)
    jag = 0.018 * np.sin(7 * ang) + 0.012 * np.sin(13 * ang + 1.1) + 0.008 * np.sin(23 * ang + 2.3)
    outer = 0.4 + jag
    inner = 0.31 + 0.6 * jag
    ringm = smooth(inner - 0.012, inner + 0.012, r) * (1 - smooth(outer - 0.012, outer + 0.012, r))
    across = np.clip((r - inner) / (outer - inner), 0, 1)
    col = mix(MID * np.ones((s, s, 1)), LIGHT * np.ones((s, s, 1)), smooth(0.2, 0.7, across))
    col = mix(col, WHITE * np.ones((s, s, 1)), smooth(0.7, 0.95, across))
    col = mix(col, DEEP * np.ones((s, s, 1)), smooth(0.25, 0.0, across) * 0.6)
    # foam blobs just outside
    blobs = np.zeros((s, s))
    for i in range(14):
        a = i / 14 * 2 * math.pi + rng.uniform(-0.15, 0.15)
        rr = 0.43 + rng.uniform(0, 0.04)
        cx, cy = math.cos(a) * rr, math.sin(a) * rr
        size = rng.uniform(0.012, 0.026)
        blobs = np.maximum(blobs, 1 - smooth(size * 0.8, size, np.sqrt((x - cx) ** 2 + (y - cy) ** 2)))
    col = mix(col, WHITE * np.ones((s, s, 1)), blobs * (1 - ringm))
    inner_fill = 0.12 * smooth(0.05, inner.mean(), r) * (r < inner)
    col = mix(col, LIGHT * np.ones((s, s, 1)), (r < inner).astype(float))
    alpha = np.clip(np.maximum(np.maximum(ringm, blobs), inner_fill), 0, 1)
    save("GD_SplashRing.png", col, alpha, S, S)


# ---------- 4. Blob: an irregular cartoon splash blob ----------
def blob():
    S = 128
    s = S * SS
    y, x = np.mgrid[0:s, 0:s] / s - 0.5
    field = np.zeros((s, s))
    centres = [(0, 0, 0.17)] + [(math.cos(a) * rr, math.sin(a) * rr, rng.uniform(0.045, 0.075)) for a, rr in zip(np.linspace(0, 2 * math.pi, 7, endpoint=False) + rng.uniform(0, 1), rng.uniform(0.2, 0.27, 7))]
    centres += [(math.cos(a) * 0.38, math.sin(a) * 0.38, rng.uniform(0.022, 0.035)) for a in rng.uniform(0, 2 * math.pi, 4)]
    for cx, cy, rr in centres:
        field += rr * rr / ((x - cx) ** 2 + (y - cy) ** 2 + 1e-4)
    m = smooth(0.95, 1.1, field)
    from PIL import ImageFilter
    soft = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(SS * 6))) / 255
    gy, gx = np.gradient(soft)
    n = np.sqrt(gx * gx + gy * gy) + 1e-6
    light = np.clip(-(gx + gy) / n, -1, 1) * smooth(0.0, 0.02, n * s)  # facing the top-left light near the edges
    col = mix(MID * np.ones((s, s, 1)), LIGHT * np.ones((s, s, 1)), smooth(0.4, 1.0, soft))
    col = mix(col, DEEP * np.ones((s, s, 1)), smooth(0.1, -0.8, light) * (1 - smooth(0.5, 0.9, soft)))
    edgeband = m * (1 - smooth(0.45, 0.8, soft))
    col = mix(col, WHITE * np.ones((s, s, 1)), np.clip(edgeband * smooth(0.2, 0.7, light), 0, 1))
    spot = 1 - smooth(0.03, 0.045, np.sqrt((x + 0.08) ** 2 + (y + 0.09) ** 2))
    spot2 = 1 - smooth(0.014, 0.022, np.sqrt((x + 0.01) ** 2 + (y + 0.13) ** 2))
    col = mix(col, WHITE * np.ones((s, s, 1)), np.clip(spot + spot2, 0, 1))
    save("GD_WaterBlob.png", col, m, S, S)


# ---------- 5. Droplet: a teardrop with a highlight ----------
def droplet():
    S = 64
    s = S * SS
    y, x = np.mgrid[0:s, 0:s] / s - 0.5
    y = y - 0.08
    r = np.sqrt(x * x + y * y)
    body = r < 0.27
    # the tip: points up
    tip = (y < 0) & (np.abs(x) < (0.27 * (1 - (-y) / 0.42)) * np.sqrt(np.clip(1 - (y / -0.42), 0, 1)) + 0.0) & (y > -0.42)
    m = np.clip(body.astype(float) + tip.astype(float), 0, 1)
    from PIL import ImageFilter
    mi = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(SS * 0.8))
    m = np.asarray(mi) / 255
    m = smooth(0.4, 0.6, m)
    shade = smooth(-0.25, 0.25, x * 0.6 + y * 0.8)
    col = mix(LIGHT * np.ones((s, s, 1)), DEEP * np.ones((s, s, 1)), shade)
    spot = 1 - smooth(0.05, 0.07, np.sqrt((x + 0.1) ** 2 + (y + 0.04) ** 2))
    col = mix(col, WHITE * np.ones((s, s, 1)), spot)
    save("GD_Droplet.png", col, m, S, S)


# ---------- 6. Bubble: a ring with a highlight ----------
def bubble():
    S = 64
    s = S * SS
    y, x = np.mgrid[0:s, 0:s] / s - 0.5
    r = np.sqrt(x * x + y * y)
    ringm = smooth(0.33, 0.36, r) * (1 - smooth(0.42, 0.45, r))
    fill = 0.08 * (r < 0.36)
    ang = np.arctan2(y, x)
    arc = (np.abs(ang + 2.3) < 0.6) * smooth(0.22, 0.25, r) * (1 - smooth(0.29, 0.31, r))
    dot = 1 - smooth(0.035, 0.05, np.sqrt((x - 0.12) ** 2 + (y + 0.14) ** 2))
    col = mix(LIGHT * np.ones((s, s, 1)), WHITE * np.ones((s, s, 1)), np.clip(ringm + arc + dot, 0, 1))
    alpha = np.clip(ringm + fill + arc + dot, 0, 1)
    save("GD_Bubble.png", col, alpha, S, S)


# ---------- 7. Sparkle: a four-point twinkle ----------
def sparkle():
    S = 64
    s = S * SS
    y, x = np.mgrid[0:s, 0:s] / s - 0.5
    ax, ay = np.abs(x), np.abs(y)
    star = (ax ** 0.5 + ay ** 0.5) < 0.42 ** 0.5
    m = star.astype(float)
    from PIL import ImageFilter
    m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(SS))) / 255
    glow = 0.5 * np.exp(-np.sqrt(x * x + y * y) / 0.08)
    alpha = np.clip(m + glow, 0, 1)
    col = np.ones((s, s, 3))
    save("GD_Sparkle.png", col, alpha, S, S)


for f in (ribbon, swirl, splash_ring, blob, droplet, bubble, sparkle):
    f()
