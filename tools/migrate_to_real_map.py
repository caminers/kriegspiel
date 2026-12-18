#!/usr/bin/env python3
"""One-off move of the scenario from the hand-built placeholder map to the real ground.

Kept for the record of how every position was moved (research/accurate-map-koniggratz-1866.md,
stage 1). It needs the three files as they were on the placeholder map:

  python3 tools/migrate_to_real_map.py OLD/koniggratz.json OLD/make_scenario.py OLD/koniggratz_1866.json

and rewrites data/koniggratz.json (map frame, places, woods, hills, roads, streams),
tools/make_scenario.py (deployment anchors, placed brigades, works, headquarters) and
tests/history/koniggratz_1866.json (watched places and objectives). Then run make_map.py and
make_scenario.py.

Villages go to their surveyed places. Everything else was sited on the placeholder relative to
the villages near it, so it keeps its compass offset from them: each old position is shifted by
the average shift of the villages, weighted by the inverse square of its distance from each
(nearest villages count most). A facing is turned to point at where the spot 3 km ahead of it
went, so a line that faced Sadowa still faces Sadowa. Field works keep the compass facings the
source gives.
"""
import heapq, json, math, os, re, sys
import numpy as np
import map_frame as F

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")

# 1866 name in the scenario: (today's name, metres east, metres north in EPSG:32633). Reference
# points of the settlements from the Czech survey (ZABAGED "definicni bod casti obce"; RUIAN for
# towns and parts of Hradec Kralove), (c) CUZK. They mark today's village centre, usually within
# 200 m of the 1866 church.
REAL = {
    "Sadowa": ("Sadová", 549850, 5571934), "Chlum": ("Chlum", 553286, 5569787), "Lipa": ("Lípa", 552109, 5569988),
    "Maslowed": ("Máslojedy", 554047, 5571921), "Benatek": ("Benátky", 552406, 5573379),
    "Cistowes": ("Čistěves", 552133, 5571001), "Horenowes": ("Hořiněves", 554637, 5573329),
    "Nedelist": ("Neděliště", 555971, 5569687), "Dub": ("Dub", 547806, 5572645), "Dohalitz": ("Dohalice", 549475, 5570802),
    "Mokrowous": ("Mokrovousy", 548871, 5569436), "Langenhof": ("Dlouhé Dvory", 551863, 5568598),
    "Rosberitz": ("Rozběřice", 553605, 5568582), "Problus": ("Probluz", 551021, 5566040),
    "Nechanitz": ("Nechanice", 545124, 5565215), "Königgrätz": ("Hradec Králové", 559422, 5562226),
    "Stresetitz": ("Střezetice", 551190, 5567594), "Wsestar": ("Všestary", 554164, 5567437),
    "Sweti": ("Světí", 555278, 5567536), "Nieder Prim": ("Dolní Přím", 550523, 5565514),
    "Hradek": ("Hrádek", 548195, 5563150), "Stezer": ("Stěžery", 553388, 5562884),
    "Sendrasitz": ("Sendražice", 556701, 5571162), "Racitz": ("Račice nad Trotinou", 556677, 5574032),
    "Trotina": ("Trotina", 559191, 5571100), "Lochenitz": ("Lochenice", 558356, 5569201),
    "Predmeritz": ("Předměřice nad Labem", 558137, 5567449), "Cerekwitz": ("Cerekvice nad Bystřicí", 551494, 5575934),
    "Milowitz": ("Milovice u Hořic", 544913, 5575487), "Wrchownitz": ("Vrchovnice", 553925, 5574811),
    "Zizelowes": ("Žíželeves", 553977, 5575855), "Tresowitz": ("Třesovice", 549098, 5568331),
    "Popowitz": ("Popovice", 548602, 5567208), "Lubno": ("Lubno", 547262, 5565849),
    "Plotist": ("Plotiště nad Labem", 557279, 5564512), "Kuklena": ("Kukleny", 556615, 5561619),
    "Charbusitz": ("Charbuzice", 553048, 5564113),
}
# Woods whose place and size are read from today's forest outlines (ZABAGED "lesni puda se
# stromy"): centre of the outline, and an ellipse of the same area and proportions.
# name: (metres east, north, half-width km, half-height km, note)
WOODS = {
    "Swiepwald": (552667, 5572165, 0.63, 0.53, "today's Svíb forest, 105 ha"),
    "Holawald": (550721, 5570844, 0.42, 0.30, "today's Holá forest, 40 ha"),
    "Sadowa wood": (551062, 5572475, 0.24, 0.20, "today's wood on the Skalka east of Sadová, 15 ha"),
    "Briza wood": (552405, 5565428, 0.50, 0.56, "today's forest between Probluz and Bříza, 88 ha"),
}
# Positions the general rule leaves wrong, set by hand: old (east, north) -> new (east, north, bearing).
# The 7th Division's anchor stood beside Benatek facing the Swiepwald. Benatek's true place is
# north-north-west of the wood, not north-west, so the anchor goes just north of the village,
# facing the wood.
BY_HAND = {(14.4, 15.1): (16.4, 14.15, 170)}
STREAMS = {"Bistritz": ("Bystřice", 6), "Trotina": ("Trotina", 4), "Elbe": ("Labe", 16)}


def main():
    old_json, old_py, old_hist = sys.argv[1:4]
    S = json.load(open(old_json, encoding="utf-8"))
    src = np.array([p["at"] for p in S["places"]], float)
    dst = np.array([F.km(*REAL[p["name"]][1:]) for p in S["places"]], float)

    def move(at):
        d = np.linalg.norm(src - np.asarray(at, float), axis=1)
        if d.min() < 1e-6:
            return [round(v, 2) for v in dst[int(d.argmin())]]
        w = 1.0 / d ** 2
        out = np.asarray(at, float) + (w[:, None] * (dst - src)).sum(0) / w.sum()
        return [round(float(min(max(out[0], 0.0), F.W_KM)), 2), round(float(min(max(out[1], 0.0), F.H_KM)), 2)]

    def turn(at, bearing):
        b = math.radians(bearing)
        a, c = move(at), move([at[0] + 3.0 * math.sin(b), at[1] + 3.0 * math.cos(b)])
        return int(round(math.degrees(math.atan2(c[0] - a[0], c[1] - a[1])) % 360 / 5.0) * 5) % 360

    # --- the scenario's ground ---
    S["note"] = ("Ground from survey: heights are the Czech laser-scanned ground model DMR 5G and villages stand at "
                 "their surveyed places (© ČÚZK, CC BY 4.0). Woods are ellipses, roads are schematic lines between "
                 "villages, and deployments are patterned around approximate anchors: see each item's \"source\". "
                 "Coordinates are km east and km north of the map's south-west corner. Bearings are compass degrees "
                 "(0 = north, 90 = east). Units are generated by tools/make_scenario.py from the unit stats workbook.")
    S["map"] = {"width_km": F.W_KM, "height_km": F.H_KM, "cell_m": F.CELL_M, "mesh_m": 50, "base_m": 200,
                "crs": "EPSG:32633", "origin_m": [F.X0, F.Y0],
                "heights": "DMR 5G, © ČÚZK, CC BY 4.0; metres above sea level (Baltic datum)"}
    for p in S["places"]:
        modern, e, n = REAL[p["name"]]
        p.update(at=[round(v, 2) for v in F.km(e, n)], today=modern)
    for w in S["woods"]:
        if w["name"] in WOODS:
            e, n, rx, ry, note = WOODS[w["name"]]
            w.update(at=[round(v, 2) for v in F.km(e, n)], radius_km=[rx, ry], source=note + " (© ČÚZK); not yet checked against 1866 maps")
        else:
            w.update(at=move(w["at"]), source="placeholder, moved with the villages round it; not yet found on a map")
    S["relief"]["hills"] = [{"name": h["name"], "at": move(h["at"]), "spread_km": h["spread_km"]} for h in S["relief"]["hills"]]
    S["relief"]["note"] = ("Hills are names for orders only (the ground itself comes from data/height.bin); "
                           "streams are today's courses from the Czech survey (ZABAGED, © ČÚZK).")
    S["relief"]["streams"] = [stream(name, czech, px) for name, (czech, px) in STREAMS.items()]
    for r in S["roads"]:
        r.update(line=[move(p) for p in r["line"]], source="schematic: straight lines between villages")
    json.dump(S, open(os.path.join(ROOT, "data", "koniggratz.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

    # --- deployments in make_scenario.py ---
    py = open(old_py, encoding="utf-8").read()

    def triple(m):
        at = [float(m.group(1)), float(m.group(2))]
        if tuple(at) in BY_HAND:
            return "%s, %s, %d" % BY_HAND[tuple(at)]
        return "%s, %s, %d" % (*move(at), turn(at, int(m.group(3))))

    def work(m):
        return "[%s, %s]" % tuple(move([float(m.group(1)), float(m.group(2))]))

    head, rest = py.split("ANCHORS = [", 1)
    body, tail = rest.split("# Commander ratings", 1)
    body = re.sub(r"(?<=[(\] ])(\d+\.\d+), (\d+\.\d+), (\d+)(?=[),])", triple, body)
    body = re.sub(r"\[(\d+\.\d+), (\d+\.\d+)\]", work, body)
    open(os.path.join(ROOT, "tools", "make_scenario.py"), "w", encoding="utf-8").write(head + "ANCHORS = [" + body + "# Commander ratings" + tail)

    # --- the history test's places and objectives ---
    hist = open(old_hist, encoding="utf-8").read()
    names = {p["name"]: p["at"] for p in S["places"]}
    names.update({w["name"]: w["at"] for w in S["woods"]})
    radius = {w["name"]: round(sum(w["radius_km"]) / 2 + 0.02, 1) for w in S["woods"] if w["name"] in WOODS}

    def watch(m):
        name, at = m.group(1), names.get(m.group(1)) or move([float(m.group(2)), float(m.group(3))])
        r = (', "r_km": %s' % radius[name]) if name in radius else (m.group(4) or "")
        return '{"name": "%s", "at": [%s, %s]%s' % (name, at[0], at[1], r)

    hist = re.sub(r'\{"name": "([^"]+)", "at": \[([\d.]+), ([\d.]+)\](, "r_km": [\d.]+)?', watch, hist)
    hist = re.sub(r'"to": \[([\d.]+), ([\d.]+)\]',
                  lambda m: '"to": [%s, %s]' % tuple(move([float(m.group(1)), float(m.group(2))])), hist)
    hist = hist.replace("They are fitted to the game's placeholder map and its 08:00 deployments, so Prussian march start "
                        "times are set to make arrivals match the record, not to match the real start of each march.",
                        "Objectives were sited on the earlier placeholder map and moved to the surveyed ground with the "
                        "villages round them (tools/migrate_to_real_map.py). Prussian march start times were set on the "
                        "placeholder to make arrivals match the record and have not been re-timed for the true distances.")
    open(os.path.join(ROOT, "tests", "history", "koniggratz_1866.json"), "w", encoding="utf-8").write(hist)


def stream(name, czech, px):
    """Today's course of a stream inside the frame as one line: its pieces joined end to end."""
    feats = F.features(93, "jmeno in ('Bystřice','Trotina','Labe','Orlice')", "streams.json", "jmeno,Shape_Length")
    pieces = [[tuple(q) for q in path] for f in feats if f["attributes"]["jmeno"] == czech for path in f["geometry"]["paths"]]
    # The pieces meet at shared end points. The stream's course is the longest way through them
    # (side channels and mill races drop out): furthest end from any end, then furthest from that.
    node = lambda q: (round(q[0]), round(q[1]))
    links = {}
    for i, p in enumerate(pieces):
        length = sum(math.dist(a, b) for a, b in zip(p, p[1:]))
        links.setdefault(node(p[0]), []).append((node(p[-1]), i, length))
        links.setdefault(node(p[-1]), []).append((node(p[0]), i, length))

    def furthest(start):
        best, queue = {start: (0.0, None, None)}, [(0.0, start)]
        while queue:
            d, n = heapq.heappop(queue)
            if d > best[n][0]:
                continue
            for other, i, length in links[n]:
                if other not in best or d + length < best[other][0]:
                    best[other] = (d + length, n, i)
                    heapq.heappush(queue, (d + length, other))
        return max(best, key=lambda n: best[n][0]), best

    seen, longest = set(), 0.0                 # the frame can cut a stream in two: keep the longer part
    for start in links:
        if start in seen:
            continue
        one, reach = furthest(start)
        seen.update(reach)
        far, tree = furthest(one)
        if tree[far][0] > longest:
            longest, other, best = tree[far][0], far, tree
    line, n = [], other
    while best[n][1] is not None:
        _, back, i = best[n]
        p = pieces[i]
        line += p if node(p[0]) == n else p[::-1]
        n = back
    out = [line[0]]
    for q in line[1:-1]:
        if math.dist(q, out[-1]) >= 120:
            out.append(q)
    out.append(line[-1])
    pts = [F.km(*q) for q in out]
    pts = [[round(x, 2), round(y, 2)] for x, y in pts if -0.3 <= x <= F.W_KM + 0.3 and -0.3 <= y <= F.H_KM + 0.3]
    return {"name": name, "today": czech, "line": pts, "draw_px": px, "source": "today's course, ZABAGED © ČÚZK"}


main()
