#!/usr/bin/env python3
"""Paints the ground of the Koniggratz map as it looks from the air, for the 3D view.

Output:
  assets/ground.jpg   colour of the ground: strip fields, meadows along the streams, wood floor,
                      village plots. No relief shading and no map signs (the engine lights the
                      ground and draws contours, trees, houses, roads and water itself).

What is real and what is not: meadows follow the surveyed streams, woods and villages lie where
the scenario puts them. The fields are NOT surveyed. They are a pattern of long strips in the
crops of a Bohemian July (the corn stood high on 3 July 1866), laid out by a seeded generator, so
the picture says "open arable land" and no more. No rule reads this picture.

Run from anywhere:  python3 tools/make_ground.py     (needs numpy, scipy and Pillow; no network)
"""
import json, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.spatial import cKDTree
from scipy import ndimage

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
S = json.load(open(os.path.join(ROOT, "data", "koniggratz.json"), encoding="utf-8"))
M = S["map"]
W_KM, H_KM = M["width_km"], M["height_km"]
PX = 146                                        # pixels per km: about 7 m a pixel
tw, th = W_KM * PX, H_KM * PX
rng = np.random.default_rng(1866)

xs = (np.arange(tw, dtype=np.float32) + 0.5) / PX
ys = H_KM - (np.arange(th, dtype=np.float32) + 0.5) / PX      # row 0 = north
X, Y = np.meshgrid(xs, ys)


def smooth_noise(scale_km, seed):
    """Soft noise in 0..1 with features about scale_km across."""
    r = np.random.default_rng(seed)
    small = r.random((max(2, int(H_KM / scale_km) + 2), max(2, int(W_KM / scale_km) + 2))).astype(np.float32)
    im = Image.fromarray((small * 255).astype("uint8")).resize((tw, th), Image.BICUBIC)
    return np.asarray(im, dtype=np.float32) / 255.0


# ---- fields: blocks of parallel strips -------------------------------------
BLOCK_KM = 0.42
gx, gy = np.meshgrid(np.arange(-1, W_KM / BLOCK_KM + 1), np.arange(-1, H_KM / BLOCK_KM + 1))
seeds = np.stack([gx.ravel(), gy.ravel()], 1) * BLOCK_KM + rng.uniform(0, BLOCK_KM, (gx.size, 2))
pts = np.stack([X.ravel(), Y.ravel()], 1)
dist, idx = cKDTree(seeds).query(pts, k=2, workers=-1)
block = idx[:, 0]
edge = (dist[:, 1] - dist[:, 0]).reshape(th, tw).astype(np.float32)   # small on the line between two blocks
del idx, dist

angle = rng.uniform(0, np.pi, seeds.shape[0]).astype(np.float32)      # each block's strips run their own way
width = rng.uniform(0.03, 0.09, seeds.shape[0]).astype(np.float32)   # strips 30 to 90 m wide
d = pts - seeds[block]
strip = np.floor((d[:, 0] * np.cos(angle[block]) + d[:, 1] * np.sin(angle[block])) / width[block]).astype(np.int64)
del d, pts

# crops of early July: ripening rye and wheat, greener oats and barley, clover, roots, fallow
CROPS = np.array([
    [204, 170, 78], [214, 184, 92], [192, 160, 72],       # rye, wheat (standing, turning gold)
    [168, 172, 88], [150, 166, 82],                       # oats, barley (still greenish)
    [88, 132, 60], [100, 142, 66],                        # clover, fodder
    [78, 114, 58],                                        # potatoes, beet
    [136, 106, 76], [148, 120, 88],                       # fallow, ploughed
    [182, 170, 104],                                      # hay cut and lying
], np.float32)
h = (block.astype(np.int64) * 7919 + strip * 104729) & 0x7FFFFFFF
crop = (h * 2654435761 >> 7) % len(CROPS)
tone = 0.96 + 0.08 * (((h * 40503) >> 5) % 97).astype(np.float32) / 96.0
MEAN = np.array([138, 134, 84], np.float32)             # seen from a height the strips run together
# each block leans to one crop, and its strips differ a little among themselves
lean = CROPS[(block.astype(np.int64) * 2654435761 >> 9) % len(CROPS)]
# Seen close, each strip shows its own crop; the mean keeps the whole from looking like a quilt.
img = ((CROPS[crop] * 0.86 * 0.46 + lean * 0.86 * 0.26 + MEAN * 0.28) * tone[:, None]).reshape(th, tw, 3)
del lean
del h, crop, tone, strip, block

# balks and field tracks between the blocks; soft unevenness over everything
balk = np.clip(1.0 - edge / 0.014, 0, 1)[..., None]
img = img * (1 - 0.6 * balk) + np.array([96, 112, 66], np.float32) * 0.6 * balk
img *= (0.90 + 0.20 * smooth_noise(1.6, 11))[..., None]
img *= (0.96 + 0.08 * smooth_noise(0.12, 12))[..., None]
del balk, edge


def blend(weight, colour):
    global img
    w = np.clip(weight, 0, 1)[..., None]
    img = img * (1 - w) + np.array(colour, np.float32) * w


def P(p):
    return (p[0] * PX, (H_KM - p[1]) * PX)


# ---- meadows in the stream bottoms -----------------------------------------
mask = Image.new("L", (tw, th), 0)
dr = ImageDraw.Draw(mask)
for r in S["relief"]["streams"]:
    dr.line([P(p) for p in r["line"]], fill=255, width=2)
to_stream = ndimage.distance_transform_edt(np.asarray(mask) == 0).astype(np.float32) / PX      # km
reach = 0.07 + 0.16 * smooth_noise(0.5, 21)                                                   # 70 to 230 m each side
meadow = np.clip((reach - to_stream) / 0.04, 0, 1)
blend(meadow * 0.9, (96, 124, 66))
img *= (1.0 - 0.10 * meadow * smooth_noise(0.08, 22))[..., None]
del to_stream, reach, meadow

# ---- wood floor (the trees themselves are drawn by the engine) --------------
for wd in S["woods"]:
    cx, cy = wd["at"]; rx, ry = wd["radius_km"]
    q = np.sqrt(((X - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2) - 0.15 * np.sin(9 * X + 7 * Y) * 0.5
    blend((1.0 - q) / 0.06 + 0.5, (54, 74, 44))

# ---- village plots: gardens, orchards and trodden yards ---------------------
for pl in S["places"]:
    n = {"village": 5, "town": 9, "fortress": 14}[pl["kind"]]
    sigma = n * 0.02 * 1.9
    q = np.sqrt((X - pl["at"][0]) ** 2 + (Y - pl["at"][1]) ** 2) / sigma
    near = np.clip(1.6 - q, 0, 1)
    blend(near * 0.8, (108, 126, 76))
    blend(np.clip(1.0 - q, 0, 1) * smooth_noise(0.05, 31 + n) * 0.9, (150, 136, 108))

im = Image.fromarray(np.clip(img, 0, 255).astype("uint8"), "RGB").filter(ImageFilter.GaussianBlur(0.6))
im.save(os.path.join(ROOT, "assets", "ground.jpg"), quality=88)
print("ground", im.size)
