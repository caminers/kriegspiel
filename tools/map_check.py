#!/usr/bin/env python3
"""Measures how far the game's Koniggratz map is from the real ground.

Research aid for research/accurate-map-koniggratz-1866.md; it changes nothing in the game. The
research's figures are this script run on the hand-built placeholder map (commit 2b8c4f9, with
the frame corner at E 536400, N 5558000); on the surveyed map it should report next to nothing.
Fetches (and caches in a folder you name) the Czech laser-survey ground model DMR 5G and
village reference points from the Land Survey Office's public services (c) CUZK, CC BY 4.0,
then compares them with data/koniggratz.json and data/height.bin.

  python3 tools/map_check.py /tmp/mapcache            # needs numpy, Pillow
"""
import json, os, sys, urllib.parse, urllib.request
import numpy as np
from PIL import Image
import map_frame as F

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
CACHE = sys.argv[1] if len(sys.argv) > 1 else "/tmp/mapcache"
os.makedirs(CACHE, exist_ok=True)
AGS = "https://ags.cuzk.cz"
# The frame: south-west corner in UTM zone 33N (EPSG:32633); compared on 20 m samples.
X0, Y0, W_M, H_M, CELL = F.X0, F.Y0, F.W_KM * 1000, F.H_KM * 1000, 20
# 1866 German name in the scenario -> today's Czech name in the survey data
NAMES = {"Sadowa": "Sadová", "Chlum": "Chlum", "Lipa": "Lípa", "Maslowed": "Máslojedy", "Benatek": "Benátky",
    "Cistowes": "Čistěves", "Horenowes": "Hořiněves", "Nedelist": "Neděliště", "Dub": "Dub", "Dohalitz": "Dohalice",
    "Mokrowous": "Mokrovousy", "Langenhof": "Dlouhé Dvory", "Rosberitz": "Rozběřice", "Problus": "Probluz",
    "Stresetitz": "Střezetice", "Wsestar": "Všestary", "Sweti": "Světí", "Nieder Prim": "Dolní Přím",
    "Hradek": "Hrádek", "Stezer": "Stěžery", "Sendrasitz": "Sendražice", "Racitz": "Račice nad Trotinou",
    "Lochenitz": "Lochenice", "Predmeritz": "Předměřice nad Labem", "Cerekwitz": "Cerekvice nad Bystřicí",
    "Milowitz": "Milovice u Hořic", "Wrchownitz": "Vrchovnice", "Zizelowes": "Žíželeves", "Tresowitz": "Třesovice",
    "Popowitz": "Popovice", "Charbusitz": "Charbuzice", "Ober Dohalitz": "Horní Dohalice"}


def get(url, params):
    return urllib.request.urlopen(url + "?" + urllib.parse.urlencode(params), timeout=180).read()


def real_places():
    path = os.path.join(CACHE, "places.json")
    if not os.path.exists(path):
        out = {}
        for german, czech in NAMES.items():
            d = json.loads(get(AGS + "/arcgis/rest/services/ZABAGED_POLOHOPIS/MapServer/3/query", {
                "where": "nazev='%s'" % czech, "outFields": "nazev", "outSR": 32633, "f": "json", "inSR": 32633,
                "geometry": "%d,%d,%d,%d" % (X0, Y0, X0 + W_M, Y0 + H_M), "geometryType": "esriGeometryEnvelope"}))
            pts = [(f["geometry"]["x"], f["geometry"]["y"]) for f in d.get("features", [])]
            if len(pts) == 1:
                out[german] = pts[0]
        json.dump(out, open(path, "w"))
    return json.load(open(path))


def real_ground():
    path = os.path.join(CACHE, "dmr5g_20m.tif")
    if not os.path.exists(path):
        open(path, "wb").write(get(AGS + "/arcgis2/rest/services/dmr5g/ImageServer/exportImage", {
            "bbox": "%d,%d,%d,%d" % (X0, Y0, X0 + W_M, Y0 + H_M), "bboxSR": 32633, "imageSR": 32633,
            "size": "%d,%d" % (W_M // CELL, H_M // CELL), "format": "tiff", "pixelType": "F32",
            "interpolation": "RSP_BilinearInterpolation", "f": "image"}))
    return np.array(Image.open(path)).astype("f4")            # row 0 = north


def slope_deg(h, cell):
    gy, gx = np.gradient(h, cell)
    return np.degrees(np.arctan(np.hypot(gx, gy)))


S = json.load(open(os.path.join(ROOT, "data", "koniggratz.json"), encoding="utf-8"))
m = S["map"]
ph = np.fromfile(os.path.join(ROOT, "data", "height.bin"), "<f4").reshape(
    int(m["height_km"] * 1000 / m["cell_m"]) + 1, int(m["width_km"] * 1000 / m["cell_m"]) + 1)
real, R = real_ground(), real_places()
P = {p["name"]: p["at"] for p in S["places"] if p["name"] in R}
names = sorted(P)
a = np.array([P[n] for n in names]) * 1000.0
b = np.array([R[n] for n in names])

print("== village positions, %d villages" % len(names))
res = b - a - (b - a).mean(0)
d = np.hypot(res[:, 0], res[:, 1])
print("best shift only: rms %.0f m, median %.0f m, worst %.0f m (%s)" % (
    np.sqrt((d ** 2).mean()), np.median(d), d.max(), names[int(d.argmax())]))
A, B = a - a.mean(0), b - b.mean(0)
U, s, Vt = np.linalg.svd(A.T @ B)
rot = (U @ Vt).T
scale = s.sum() / (A ** 2).sum()
r2 = B - scale * (rot @ A.T).T
print("best shift, turn and stretch: real ground is %.3f times larger and turned %.1f degrees; rms left %.0f m" % (
    scale, np.degrees(np.arctan2(rot[1, 0], rot[0, 0])), np.sqrt((r2 ** 2).sum(1).mean())))

print("== heights at the villages (game map at its own spot, real at the real spot)")
hp = np.array([ph[int(round((m["height_km"] - P[n][1]) * 1000 / m["cell_m"])), int(round(P[n][0] * 1000 / m["cell_m"]))] for n in names])
hr = np.array([real[int((Y0 + H_M - R[n][1]) / CELL), int((R[n][0] - X0) / CELL)] for n in names])
print("game map minus real: mean %+.0f m, rms %.0f m, worst %.0f m" % ((hp - hr).mean(), np.sqrt(((hp - hr) ** 2).mean()), abs(hp - hr).max()))
H = dict(zip(names, zip(hp, hr)))
for hi, lo in [("Chlum", "Sadowa"), ("Chlum", "Nedelist"), ("Maslowed", "Benatek"), ("Dub", "Sadowa"), ("Horenowes", "Racitz"), ("Problus", "Popowitz")]:
    print("  %s above %s: game map %+.0f m, real %+.0f m" % (hi, lo, H[hi][0] - H[lo][0], H[hi][1] - H[lo][1]))

print("== slopes over the whole frame")
for label, h, cell in [("game map, %d m grid" % m["cell_m"], ph, m["cell_m"]), ("real, 20 m grid", real, CELL), ("real, sampled at 100 m", real[::5, ::5], 100)]:
    sd = slope_deg(h, cell)
    print("  %-24s steeper than 3 deg: %4.1f%%   5 deg: %4.1f%%   95th percentile %.1f deg" % (label, (sd > 3).mean() * 100, (sd > 5).mean() * 100, np.percentile(sd, 95)))

print("== ground lost by a coarser grid (against the 20 m grid)")
for step in (2, 5):
    coarse = real[::step, ::step]
    up = np.array(Image.fromarray(coarse).resize((real.shape[1], real.shape[0]), Image.BILINEAR))
    print("  %3d m grid: rms %.1f m, 99th percentile %.1f m" % (step * CELL, np.sqrt(((up - real) ** 2).mean()), np.percentile(abs(up - real), 99)))
