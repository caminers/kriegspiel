#!/usr/bin/env python3
"""Generates the PLACEHOLDER Koniggratz terrain used by the prototype.

Outputs:
  data/height.bin   float32 little-endian heights in metres, row 0 = north edge
  assets/topo.png   topographic map texture (tints, contours, rivers, woods, roads)

The relief is a hand-built approximation from summit heights and stream lines,
NOT survey data. Replace with real elevation data (e.g. SRTM / Copernicus DEM)
before trusting any line of sight or movement result.
Run from the project root:  python3 tools/make_map.py
"""
import json, os
import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
S = json.load(open(os.path.join(ROOT, "data", "koniggratz.json"), encoding="utf-8"))
W_KM, H_KM = S["map"]["width_km"], S["map"]["height_km"]

def seg_dist(x, y, pts):
    d = np.full(x.shape, 1e9)
    for (ax, ay), (bx, by) in zip(pts[:-1], pts[1:]):
        vx, vy = bx - ax, by - ay
        t = np.clip(((x - ax) * vx + (y - ay) * vy) / (vx * vx + vy * vy), 0, 1)
        d = np.minimum(d, np.hypot(x - ax - t * vx, y - ay - t * vy))
    return d

def height(x, y):
    """x east, y north, in km. Returns metres above sea level."""
    h = 268.0 - 2.2 * (x - 12.0) + 0.6 * (y - 11.0)          # gentle fall towards the Elbe
    for hill in S["relief"]["hills"]:
        cx, cy = hill["at"]
        h = h + hill["rise_m"] * np.exp(-((x - cx) ** 2 + (y - cy) ** 2) / (2 * hill["spread_km"] ** 2))
    for r in S["relief"]["streams"]:
        d = seg_dist(x, y, r["line"])
        h = h - r["cut_m"] * np.exp(-(d ** 2) / (2 * r["valley_km"] ** 2))
    # low rolling ground so the slopes are not perfectly smooth
    h = h + 3.5 * np.sin(1.9 * x + 0.7 * y) * np.cos(1.3 * y - 0.4 * x) + 2.0 * np.sin(4.1 * x - 2.3 * y + 1.0)
    return h

def grid(nx, ny):
    xs = np.linspace(0, W_KM, nx)
    ys = np.linspace(H_KM, 0, ny)            # row 0 = north
    return np.meshgrid(xs, ys)

# ---- height grid for the engine -------------------------------------------
cell_m = S["map"]["cell_m"]
nx, ny = int(W_KM * 1000 / cell_m) + 1, int(H_KM * 1000 / cell_m) + 1
X, Y = grid(nx, ny)
Hm = height(X, Y).astype("<f4")
Hm.tofile(os.path.join(ROOT, "data", "height.bin"))
print("height grid", nx, "x", ny, "min %.0f max %.0f m" % (Hm.min(), Hm.max()))

# ---- topo texture ----------------------------------------------------------
PX = 110                                       # pixels per km
tw, th = W_KM * PX, H_KM * PX
X, Y = grid(tw, th)
H = height(X, Y)
lo, hi = 200.0, 345.0
t = np.clip((H - lo) / (hi - lo), 0, 1)[..., None]
stops = np.array([[196, 214, 170], [226, 228, 190], [236, 222, 178], [222, 196, 150], [200, 166, 124]], float)
pos = t * (len(stops) - 1)
i0 = np.clip(pos.astype(int), 0, len(stops) - 2)
img = stops[i0[..., 0]] * (1 - (pos - i0)) + stops[i0[..., 0] + 1] * (pos - i0)

def blend(mask, colour, a):
    global img
    m = (mask * a)[..., None]
    img = img * (1 - m) + np.array(colour, float) * m

# woods: soft green patches with a stipple
rng = np.random.default_rng(1866)
stipple = rng.random(H.shape) < 0.10
for wd in S["woods"]:
    cx, cy = wd["at"]; rx, ry = wd["radius_km"]
    inside = (((X - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2) < 1 + 0.15 * np.sin(9 * X + 7 * Y)
    blend(inside, (150, 186, 128), 0.75)
    blend(inside & stipple, (70, 120, 70), 0.8)

# contours: 10 m, index every 50 m
def contour(step):
    k = np.floor(H / step)
    e = np.zeros(H.shape, bool)
    e[:, 1:] |= k[:, 1:] != k[:, :-1]
    e[1:, :] |= k[1:, :] != k[:-1, :]
    return e
c10, c50 = contour(10), contour(50)
thick = c50.copy(); thick[:, 1:] |= c50[:, :-1]; thick[1:, :] |= c50[:-1, :]
blend(c10, (150, 104, 62), 0.55)
blend(thick, (120, 74, 40), 0.9)

# 1 km grid
g = np.zeros(H.shape, bool); g[:, ::PX] = True; g[::PX, :] = True
blend(g, (60, 60, 60), 0.18)

im = Image.fromarray(np.clip(img, 0, 255).astype("uint8"), "RGB")
d = ImageDraw.Draw(im)
def P(p): return (p[0] * PX, (H_KM - p[1]) * PX)
for rd in S["roads"]:
    pts = [P(p) for p in rd["line"]]
    d.line(pts, fill=(90, 60, 40), width=7 if rd["kind"] == "chaussee" else 4, joint="curve")
    d.line(pts, fill=(250, 240, 220) if rd["kind"] == "chaussee" else (230, 215, 190), width=3 if rd["kind"] == "chaussee" else 2, joint="curve")
for r in S["relief"]["streams"]:
    d.line([P(p) for p in r["line"]], fill=(70, 120, 180), width=r["draw_px"], joint="curve")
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
