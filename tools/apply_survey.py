#!/usr/bin/env python3
"""Put the woods and roads traced from the survey of 1852-53 into the scenario.

Usage:  python3 tools/apply_survey.py      (then make_map.py and make_ground.py redraw the pictures)

Reads data/survey_1852.json (outlines and road lines, in km on the game's map) and rewrites
"woods" and "roads" in data/koniggratz.json. A wood carries its outlines, which both the rules
and the picture use, and a middle point and half-extents, which only name and find it (written
orders, "the north edge of the Swiepwald"). Standard library only.
"""
import json
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
PATH = os.path.join(ROOT, "data", "koniggratz.json")


def area(ring):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(ring, ring[1:] + ring[:1])) / 2.0


def inside(p, ring):
    odd = False
    for a, b in zip(ring, ring[1:] + ring[:1]):
        if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < a[0] + (p[1] - a[1]) * (b[0] - a[0]) / (b[1] - a[1]):
            odd = not odd
    return odd


def middle(ring):
    """The centre of gravity, or if that falls outside the wood, the inside point nearest to it."""
    s = area(ring)
    c = [sum((a[k] + b[k]) * (a[0] * b[1] - b[0] * a[1]) for a, b in zip(ring, ring[1:] + ring[:1])) / (6.0 * s) for k in (0, 1)]
    if inside(c, ring):
        return c
    xs, ys = [p[0] for p in ring], [p[1] for p in ring]
    grid = [(min(xs) + i * 0.02, min(ys) + j * 0.02)
            for i in range(int((max(xs) - min(xs)) / 0.02) + 1) for j in range(int((max(ys) - min(ys)) / 0.02) + 1)]
    return min((g for g in grid if inside(g, ring)), key=lambda g: (g[0] - c[0]) ** 2 + (g[1] - c[1]) ** 2)


def main():
    S = json.load(open(PATH, encoding="utf-8"))
    survey = json.load(open(os.path.join(ROOT, "data", "survey_1852.json"), encoding="utf-8"))
    S["woods"] = []
    for w in survey["woods"]:
        rings = sorted(w["outlines"], key=lambda r: -abs(area(r)))      # the main body first
        main_ring = rings[0]
        at = middle(main_ring)
        S["woods"].append({
            "name": w["name"], "at": [round(v, 2) for v in at],
            "radius_km": [round((max(p[k] for p in main_ring) - min(p[k] for p in main_ring)) / 2.0, 2) for k in (0, 1)],
            "outlines": rings,
            "source": "data/survey_1852.json, %d ha" % round(sum(abs(area(r)) for r in rings) * 100.0)})
    S["roads"] = [{"kind": r["kind"], "name": r["name"], "line": r["line"], "source": "data/survey_1852.json"} for r in survey["roads"]]
    S["note"] = S["note"].replace(
        "Woods are ellipses, roads are schematic lines between villages,",
        "Woods and roads are traced from the military survey of 1852-53 (data/survey_1852.json),")
    json.dump(S, open(PATH, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    for w in S["woods"]:
        print("%-18s %s  %s  %s" % (w["name"], w["at"], w["radius_km"], w["source"]))


if __name__ == "__main__":
    main()
