"""The one scarab emblem shape (shrine and saddle). Unit: about 1 tall, centred."""
import math
from shapely.geometry import Polygon, LineString, Point, box
from shapely.ops import unary_union
from shapely import affinity
def ell(cx, cy, rx, ry, n=56): return Polygon([(cx + rx * math.cos(math.tau * i / n), cy + ry * math.sin(math.tau * i / n)) for i in range(n)])
def horn(s, scale=1.0):
    """a crescent from the head, curling inward"""
    P = [(.105, .39), (.315, .44), (.315, .66), (.120, .765)]; out, inn = [], []
    for i in range(17):
        t = i / 16; u = 1 - t
        x, y = (u**3 * P[0][k] + 3*u*u*t * P[1][k] + 3*u*t*t * P[2][k] + t**3 * P[3][k] for k in (0, 1))
        dx, dy = (3*u*u*(P[1][k]-P[0][k]) + 6*u*t*(P[2][k]-P[1][k]) + 3*t*t*(P[3][k]-P[2][k]) for k in (0, 1))
        n = math.hypot(dx, dy); w = .047 * (1 - t) ** .7 + .002
        out.append((x - dy / n * w, y + dx / n * w)); inn.append((x + dy / n * w, y - dx / n * w))
    p = affinity.scale(Polygon(out + inn[::-1]).buffer(0), scale, scale, origin=(.105, .39))
    return affinity.scale(p, s, 1, origin=(0, 0))
def build(line=.034, big=False):
    body = ell(0, -.10, .325, .43)
    head = ell(0, .27, .235, .17)
    shape = unary_union([body, head])
    # the wing split: two shoulders falling to the seam, and the seam
    pts = [(-.34, .16)] + [(-.30 + .30 * t, .165 - .13 * t ** 1.6) for t in [i / 8 for i in range(9)]]
    left = LineString(pts); right = LineString([(-x, y) for x, y in pts]); seam = LineString([(0, .06), (0, -.60)])
    lines = unary_union([left.buffer(line * .8), right.buffer(line * .8), seam.buffer(line * .85)]).intersection(shape)
    ring = shape.buffer(line * .9).difference(shape.buffer(-line * .75))
    neck = LineString([(-.2, .30), (0, .345), (.2, .30)]).buffer(line * .55).intersection(shape)
    horns = unary_union([horn(1, 1.15 if big else 1), horn(-1, 1.15 if big else 1)])
    frame = unary_union([ring, lines, neck, horns]).buffer(.004).buffer(-.004)
    rays = []
    for s in (1, -1):
        for ang, y, L in ((24, .16, .27), (0, -.07, .27), (-24, -.30, .25)):
            a = math.radians(ang); x0 = .49 + (.015 if ang == 0 else 0)
            p = LineString([(x0, y), (x0 + math.cos(a) * L, y + math.sin(a) * L)]).buffer(.036)
            rays.append(affinity.scale(p, s, 1, origin=(0, 0)))
    cells = shape.difference(frame.buffer(.012))
    polys = lambda g: [g] if g.geom_type == 'Polygon' else [q for q in g.geoms if q.area > .002]
    crest = []
    if big:   # the One of a Kind's golden wing guards
        for s in (1, -1):
            g = []
            for i in range(20):
                a = math.radians(62 - 128 * i / 19); g.append((.405 * math.cos(a) * 1.0, -.10 + .52 * math.sin(a)))
            band = LineString(g).buffer(.030)
            sp = []
            for a0, L in ((48, .15), (26, .17), (4, .15), (-18, .12), (-40, .09)):
                a = math.radians(a0); c = (.405 * math.cos(a), -.10 + .52 * math.sin(a)); d = math.radians(a0 + 34)
                n = (-math.sin(d) * .045, math.cos(d) * .045)
                sp.append(Polygon([(c[0] - n[0], c[1] - n[1]), (c[0] + math.cos(d) * L, c[1] + math.sin(d) * L), (c[0] + n[0], c[1] + n[1])]))
            u = unary_union([band] + sp).buffer(.006).buffer(-.004).difference(frame.buffer(.008))
            crest.append(affinity.scale(u, s, 1, origin=(0, 0)))
        crest = polys(unary_union(crest)); rays = [r.difference(unary_union(crest).buffer(.03)) for r in [affinity.translate(q, (.12 if q.centroid.x > 0 else -.12), 0) for q in rays]]
    return dict(frame=polys(frame), cells=polys(cells), rays=[q for r in rays for q in polys(r)], crest=crest)
