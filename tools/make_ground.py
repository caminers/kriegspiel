#!/usr/bin/env python3
"""Paints the ground of the Koniggratz map as it looks from the air, for the 3D view.

Output:
  assets/ground.jpg   colour of the ground: strip fields, meadows along the streams, wood floor,
                      village plots. No relief shading and no map signs (the engine lights the
                      ground and draws contours, trees, houses, roads and water itself).

What is real and what is not: meadows follow the surveyed streams, woods and villages lie where
the scenario puts them. The fields are NOT surveyed. They are a pattern of strips and plots in the
crops of a Bohemian July (the corn stood high on 3 July 1866), laid out by a seeded generator in
the manner of the old Czech field systems, so the picture says "open arable land" and no more. No rule reads this picture.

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
PX = 200                                        # pixels per km: 5 m a pixel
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


# ---- fields: irregular blocks of narrow strips, plots and a few great fields -------------
# The kind of pattern, not the place of any field, follows Fanta et al., "Ecological and
# historical factors behind the spatial structure of the historical field patterns in the Czech
# Republic", Scientific Reports 12 (2022), https://www.nature.com/articles/s41598-022-12612-8:
# on flat, fertile ground "narrow and medium-length strips parallel to each other, arranged into
# large irregular blocks", mixed with "irregular, blocky" plots. They give no widths.
# The sizes come from the real plots of 1840 that Holas maps east of the Swiepwald (Archaeologia
# Polona 61, 2023, Fig. 3, measured off the page): strips about 25 to 40 m wide and 170 to 370 m
# long. One corner of the field stands for all of it. The shares of each kind and the strips
# running along the slope are guesses of this script.
def nrm(a):
    return (a - 0.5) * 2.0


# Nothing in the country is ruled straight: the ground is bent before the fields are laid on it.
Xw = X + 0.055 * nrm(smooth_noise(0.55, 41)) + 0.016 * nrm(smooth_noise(0.14, 42))
Yw = Y + 0.055 * nrm(smooth_noise(0.55, 43)) + 0.016 * nrm(smooth_noise(0.14, 44))

# Blocks of very uneven size: seeds thrown at random, thicker near the villages.
n_seed = int(W_KM * H_KM * 7.0)
seeds = np.stack([rng.uniform(-0.5, W_KM + 0.5, n_seed), rng.uniform(-0.5, H_KM + 0.5, n_seed)], 1)
near = [np.array(pl["at"]) + rng.normal(0, 0.45, (26, 2)) for pl in S["places"]]
seeds = np.concatenate([seeds] + near).astype(np.float32)
N = len(seeds)

# each block lies along the slope where there is one, give or take, and is longer that way
CELL = M["cell_m"] / 1000.0
hw = int(round(W_KM / CELL)) + 1
H = np.fromfile(os.path.join(ROOT, "data", "height.bin"), dtype="<f4").reshape(-1, hw)
gy_, gx_ = np.gradient(ndimage.gaussian_filter(H, 5))
ci = np.clip((seeds[:, 0] / CELL).astype(int), 0, hw - 1)
ri = np.clip(((H_KM - seeds[:, 1]) / CELL).astype(int), 0, H.shape[0] - 1)
down = np.arctan2(-gy_[ri, ci], gx_[ri, ci])                      # rows run south, so north is minus
angle = (down + rng.normal(0, 0.45, N)).astype(np.float32)        # across the strips = down the slope
stretch = rng.uniform(1.0, 2.1, N).astype(np.float32)
weight = rng.uniform(0.75, 1.3, N).astype(np.float32)

pts = np.stack([Xw.ravel(), Yw.ravel()], 1).astype(np.float32)
_, idx = cKDTree(seeds).query(pts, k=5, workers=-1)
best = np.full(len(pts), 9.0, np.float32); second = best.copy()
block = np.zeros(len(pts), np.int32)
for j in range(5):
    q = idx[:, j]
    d = pts - seeds[q]
    c, sn = np.cos(angle[q]), np.sin(angle[q])
    across = d[:, 0] * c + d[:, 1] * sn
    along = d[:, 1] * c - d[:, 0] * sn
    far = np.sqrt((across * stretch[q]) ** 2 + (along / stretch[q]) ** 2) * weight[q]
    win = far < best
    second = np.where(win, best, np.minimum(second, far))
    best = np.where(win, far, best)
    block = np.where(win, q, block)
edge = (second - best).reshape(th, tw)
del idx, best, second, far, win, q

d = pts - seeds[block]
c, sn = np.cos(angle[block]), np.sin(angle[block])
across = d[:, 0] * c + d[:, 1] * sn
along = d[:, 1] * c - d[:, 0] * sn
del d, c, sn, pts
kind = rng.choice(3, N, p=[0.62, 0.30, 0.08])                     # strips, blocky plots, one great field
width = np.where(kind == 0, rng.lognormal(np.log(0.026), 0.25, N),
                 np.where(kind == 1, rng.uniform(0.05, 0.12, N), 5.0)).astype(np.float32)
length = np.where(kind == 0, rng.uniform(0.17, 0.40, N),
                  np.where(kind == 1, rng.uniform(0.07, 0.17, N), 5.0)).astype(np.float32)
bow = rng.normal(0, 0.05, N).astype(np.float32)                   # strips bow with the turn of the plough team
ph = rng.uniform(0, 6.28, N).astype(np.float32)
u = (across + bow[block] * along ** 2) / width[block]
u = u + 0.42 * np.sin(1.3 * u + ph[block]) + 0.55 * np.sin(0.47 * u + 2.0 * ph[block])   # no two of a width
strip = np.floor(u).astype(np.int64)
seam = np.minimum(u - strip, 1.0 - (u - strip)) * width[block]    # km to the strip's own edge


def draw(*keys):
    """The same pseudo-random number in 0..1 for the same block, strip and plot."""
    v = np.zeros(len(block), np.uint64)
    for key in keys:
        v = (v ^ (key.astype(np.int64).astype(np.uint64) + np.uint64(0x9E3779B97F4A7C15))) * np.uint64(0xBF58476D1CE4E5B9)
        v ^= v >> np.uint64(29)
    return ((v >> np.uint64(40)).astype(np.float32)) / float(1 << 24)


plot = np.floor(along / length[block] + draw(block, strip)).astype(np.int64)      # strips end at odd places
del u, across, along

# crops of early July, by the turn of the fields: most of a block stands in one kind of crop
CROPS = np.array([
    [192, 162, 84], [202, 174, 96], [180, 156, 82],       # rye, wheat (standing, turning gold)
    [166, 164, 90], [150, 158, 86],                       # oats, barley (still greenish)
    [104, 134, 68], [112, 140, 74], [92, 120, 64],        # clover, fodder, potatoes and beet
    [142, 118, 84], [168, 158, 104],                      # fallow, hay cut and lying
], np.float32)
TURN = [np.array([0, 1, 2]), np.array([3, 4]), np.array([5, 6, 7, 8, 9])]
turn = rng.choice(3, N, p=[0.44, 0.24, 0.32])
main_crop = np.array([rng.choice(TURN[t]) for t in turn])
r1, r2 = draw(block, strip, plot), draw(strip, plot, block)
crop = np.where(r1 < 0.76, main_crop[block], (r2 * len(CROPS)).astype(np.int64) % len(CROPS))
tone = 0.93 + 0.14 * draw(plot, block, strip)
MEAN = np.array([150, 144, 82], np.float32)
lean = CROPS[main_crop[block]]
img = ((CROPS[crop] * 0.42 + lean * 0.26 + MEAN * 0.32) * 0.92 * tone[:, None]).reshape(th, tw, 3)
# the furrow between neighbours, seen only where a strip is wide enough to have one
img *= (1.0 - 0.10 * np.clip(1.0 - seam / 0.0035, 0, 1)).reshape(th, tw)[..., None]
del lean, crop, tone, strip, plot, block, seam, r1, r2

# balks and field tracks between the blocks, here and there grown over or ploughed away
balk = np.clip(1.0 - edge / 0.012, 0, 1) * np.clip(smooth_noise(0.25, 45) * 2.2 - 0.5, 0, 1)
balk = balk[..., None]
img = img * (1 - 0.55 * balk) + np.array([98, 110, 64], np.float32) * 0.55 * balk
# soil, damp and ripeness change from place to place and take no notice of the boundaries
img *= (0.87 + 0.26 * smooth_noise(1.6, 11))[..., None]
img *= (0.92 + 0.16 * smooth_noise(0.22, 13))[..., None]
img *= (0.95 + 0.10 * smooth_noise(0.05, 12))[..., None]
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
    m = Image.new("L", (tw, th), 0)
    for ring in wd["outlines"]:
        ImageDraw.Draw(m).polygon([P(q) for q in ring], fill=255)
    blend(np.asarray(m.filter(ImageFilter.GaussianBlur(3)), dtype=np.float32) / 255.0, (54, 74, 44))

# The Swiepwald's own floor, plot by plot, where Holas maps it (data/swiepwald_1866.json).
FLOOR = {"felled": (120, 104, 72), "meadow": (100, 130, 68), "young_broadleaf": (78, 100, 52), "alder_bushes": (84, 108, 58)}
for plot in json.load(open(os.path.join(ROOT, "data", "swiepwald_1866.json"), encoding="utf-8"))["plots"]:
    if plot["kind"] in FLOOR:
        m = Image.new("L", (tw, th), 0)
        ImageDraw.Draw(m).polygon([P(q) for q in plot["outline"]], fill=255)
        blend(np.asarray(m.filter(ImageFilter.GaussianBlur(1.5)), dtype=np.float32) / 255.0 * 0.85, FLOOR[plot["kind"]])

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
