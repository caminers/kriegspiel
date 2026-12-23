#!/usr/bin/env python3
"""Builds the Koniggratz ground from survey data.

Outputs:
  data/height.bin   float32 little-endian heights in metres above sea level, row 0 = north edge,
                    one sample every map.cell_m metres (edges included)
  assets/topo.png   topographic map texture (tints, shading, contours, streams, woods, roads)

Heights are the Czech laser-scanned ground model DMR 5G (2009-2013; stated error 0.18 m in the
open, 0.3 m under trees), fetched from the Land Survey Office's public service: (c) CUZK, open
data, CC BY 4.0. It is today's bare ground: motorway and railway embankments, quarries and
straightened stream beds made since 1866 are still in it (research/accurate-map-koniggratz-1866.md).
Villages, woods, roads and streams are drawn from data/koniggratz.json.

Run from anywhere:  python3 tools/make_map.py        (needs numpy and Pillow, and the network once;
downloads are kept in $KRIEGSPIEL_MAP_CACHE, by default /tmp/kriegspiel-map-cache)
"""
import json, os
import numpy as np
from PIL import Image, ImageDraw
import map_frame as F

Image.MAX_IMAGE_PIXELS = None
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
S = json.load(open(os.path.join(ROOT, "data", "koniggratz.json"), encoding="utf-8"))
M = S["map"]
W_KM, H_KM, CELL = M["width_km"], M["height_km"], M["cell_m"]
assert (W_KM, H_KM, CELL, M["origin_m"]) == (F.W_KM, F.H_KM, F.CELL_M, [F.X0, F.Y0]), "scenario and tools/map_frame.py disagree"

# ---- height grid for the engine -------------------------------------------
nx, ny = W_KM * 1000 // CELL + 1, H_KM * 1000 // CELL + 1
Hm = F.ground(nx, ny, "dmr5g_%dm" % CELL).astype("<f4")
assert Hm.shape == (ny, nx) and Hm.min() > 100, "the survey service returned no data for part of the frame"
Hm.tofile(os.path.join(ROOT, "data", "height.bin"))
print("height grid", nx, "x", ny, "min %.0f max %.0f m" % (Hm.min(), Hm.max()))

# ---- topo texture ----------------------------------------------------------
PX = 110                                       # pixels per km
tw, th = W_KM * PX, H_KM * PX
H = F.ground(tw, th, "dmr5g_texture_%d" % PX)
xs = np.linspace(0, W_KM, tw)
ys = np.linspace(H_KM, 0, th)                  # row 0 = north
X, Y = np.meshgrid(xs, ys)
lo, hi = 220.0, 360.0                          # the battlefield lies between these; the northern ridge runs off the scale
t = np.clip((H - lo) / (hi - lo), 0, 1)[..., None]
stops = np.array([[196, 214, 170], [226, 228, 190], [236, 222, 178], [222, 196, 150], [200, 166, 124]], float)
pos = t * (len(stops) - 1)
i0 = np.clip(pos.astype(int), 0, len(stops) - 2)
img = stops[i0[..., 0]] * (1 - (pos - i0)) + stops[i0[..., 0] + 1] * (pos - i0)
del t, pos, i0

# light from the north-west, gentle, so that the folds too small for a contour still show
gy, gx = np.gradient(H, 1000.0 / PX)
shade = (1.0 + 5.0 * (gx - gy) / np.sqrt(2.0)) / np.sqrt(1.0 + 25.0 * (gx * gx + gy * gy))
img *= np.clip(0.80 + 0.20 * shade, 0.6, 1.1)[..., None]
del gy, gx, shade


def blend(mask, colour, a):
    img[mask] = img[mask] * (1 - a) + np.array(colour, float) * a


# woods: soft green patches with a stipple
rng = np.random.default_rng(1866)
stipple = rng.random(H.shape) < 0.10
for wd in S["woods"]:
    m = Image.new("L", (tw, th), 0)
    for ring in wd["outlines"]:
        ImageDraw.Draw(m).polygon([(p[0] * PX, (H_KM - p[1]) * PX) for p in ring], fill=255)
    inside = np.asarray(m) > 0
    blend(inside, (150, 186, 128), 0.75)
    blend(inside & stipple, (70, 120, 70), 0.8)
del X, Y, stipple

# contours: 10 m, index every 50 m
def contour(step):
    k = np.floor(H / step)
    e = np.zeros(H.shape, bool)
    e[:, 1:] |= k[:, 1:] != k[:, :-1]
    e[1:, :] |= k[1:, :] != k[:-1, :]
    return e
c10, c50 = contour(10), contour(50)
thick = c50.copy(); thick[:, 1:] |= c50[:, :-1]; thick[1:, :] |= c50[:-1, :]
blend(c10, (150, 104, 62), 0.45)
blend(thick, (120, 74, 40), 0.8)

# 1 km grid
g = np.zeros(H.shape, bool); g[:, ::PX] = True; g[::PX, :] = True
blend(g, (60, 60, 60), 0.18)

im = Image.fromarray(np.clip(img, 0, 255).astype("uint8"), "RGB")
d = ImageDraw.Draw(im)
def P(p): return (p[0] * PX, (H_KM - p[1]) * PX)
for r in S["relief"]["streams"]:
    d.line([P(p) for p in r["line"]], fill=(70, 120, 180), width=r["draw_px"], joint="curve")
for rd in S["roads"]:
    pts = [P(p) for p in rd["line"]]
    d.line(pts, fill=(90, 60, 40), width=7 if rd["kind"] == "chaussee" else 4, joint="curve")
    d.line(pts, fill=(250, 240, 220) if rd["kind"] == "chaussee" else (230, 215, 190), width=3 if rd["kind"] == "chaussee" else 2, joint="curve")
for pl in S["places"]:
    x, y = P(pl["at"]); n = {"village": 5, "town": 9, "fortress": 14}[pl["kind"]]
    for _ in range(n * 3):
        ox, oy = rng.normal(0, n * 2.2, 2); s = rng.integers(3, 6)
        d.rectangle([x + ox - s, y + oy - s, x + ox + s, y + oy + s], fill=(150, 50, 40), outline=(60, 20, 20))
    if pl["kind"] == "fortress":
        r = 62
        d.regular_polygon((x, y, r), 8, rotation=22, outline=(60, 20, 20), width=5)
im.save(os.path.join(ROOT, "assets", "topo.png"))
print("topo", im.size)
