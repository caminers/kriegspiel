#!/usr/bin/env python3
"""Summarise Monte Carlo runs of a scripted battle and set them against history.

Usage:  python3 tools/montecarlo_report.py tests/history/koniggratz_1866.json runs1.jsonl [runs2.jsonl ...]

The .jsonl files come from tests/montecarlo.gd (one battle per line). Prints Markdown.
Standard library only.
"""
import json
import statistics
import sys

SIDES = ["prussia", "austria", "saxony"]


def minutes(clock):
    h, m = clock.split(":")
    return int(h) * 60 + int(m)


def clock(mins):
    return "%02d:%02d" % (int(mins) // 60, int(mins) % 60)


def pct(values, p):
    s = sorted(values)
    if not s:
        return 0
    k = (len(s) - 1) * p / 100.0
    lo, hi = int(k), min(int(k) + 1, len(s) - 1)
    return s[lo] + (s[hi] - s[lo]) * (k - lo)


def spread(values, fmt=lambda v: "{:,.0f}".format(v)):
    """mean | median | 5th to 95th percentile | min to max"""
    return "%s | %s | %s to %s | %s to %s" % (
        fmt(statistics.mean(values)), fmt(statistics.median(values)),
        fmt(pct(values, 5)), fmt(pct(values, 95)), fmt(min(values)), fmt(max(values)))


def main():
    plan = json.load(open(sys.argv[1], encoding="utf-8"))
    runs = []
    for path in sys.argv[2:]:
        for line in open(path, encoding="utf-8"):
            if line.strip():
                runs.append(json.loads(line))
    hist = plan["history"]
    n = len(runs)
    out = []
    out.append("# %s" % plan["title"])
    out.append("")
    out.append("%d battles, seeds %d to %d%s." % (
        n, min(r["seed"] for r in runs), max(r["seed"] for r in runs),
        ", with " + ", ".join(runs[0]["set"]) if runs[0].get("set") else ""))
    out.append("")

    head = "| | History | Mean | Median | 5% to 95% | Min to max |"
    rule = "|---|---|---|---|---|---|"

    out += ["## Losses", "", head, rule]
    for s in SIDES:
        h = hist["losses"][s]
        out.append("| %s, all losses | %s | %s |" % (s.title(), "{:,}".format(h["total"]), spread([r["lost"][s] for r in runs])))
        out.append("| %s, of which unwounded prisoners | %s | %s |" % (s.title(), "{:,}".format(h["prisoners"]), spread([r["prisoners"][s] for r in runs])))
        out.append("| %s, of which stragglers from routs | n/a | %s |" % (s.title(), spread([r["missing"][s] for r in runs])))
        out.append("| %s, guns lost | %s | %s |" % (s.title(), h["guns_lost"], spread([r["guns_lost"][s] for r in runs])))
    allied = [r["lost"]["austria"] + r["lost"]["saxony"] for r in runs]
    ratio = [a / max(1, r["lost"]["prussia"]) for a, r in zip(allied, runs)]
    h_ratio = (hist["losses"]["austria"]["total"] + hist["losses"]["saxony"]["total"]) / hist["losses"]["prussia"]["total"]
    out.append("| Austro-Saxon losses per Prussian loss | %.1f | %s |" % (h_ratio, spread(ratio, lambda v: "%.1f" % v)))
    out.append("")

    out += ["## Losses by formation", "", head, rule]
    keys = set()
    for r in runs:
        keys.update(k for k in r["formations"] if k.count("|") <= 2)
    keys.update(hist["formations"])
    for k in sorted(keys):
        values = [r["formations"].get(k, 0) for r in runs]
        if max(values) == 0 and k not in hist["formations"]:
            continue
        h = hist["formations"].get(k)
        out.append("| %s | %s | %s |" % (k.replace("|", " / "), "{:,}".format(h) if h is not None else "", spread(values)))
    out.append("")

    out += ["## What caused the losses (mean per battle)", "", "| | Fire | Hand to hand | Prisoners | Stragglers from routs |", "|---|---|---|---|---|"]
    for s in SIDES:
        c = [statistics.mean(r["cause"][s][k] for r in runs) for k in ["fire", "melee", "prisoners", "missing"]]
        out.append("| %s | %s |" % (s.title(), " | ".join("{:,.0f}".format(v) for v in c)))
    if all("fire_split" in r for r in runs):
        out += ["", "Expected fire casualties before the dice, by weapon (mean per battle):", "",
                "| Target | From rifles | From guns |", "|---|---|---|"]
        for s in SIDES:
            out.append("| %s | %s | %s |" % (
                s.title(), "{:,.0f}".format(statistics.mean(r["fire_split"][s]["rifles"] for r in runs)),
                "{:,.0f}".format(statistics.mean(r["fire_split"][s]["guns"] for r in runs))))
    out.append("")

    if all("cartridges" in r for r in runs):
        out += ["## Ammunition used (mean per battle)", "", "| | Cartridges per infantryman | Rounds per gun |", "|---|---|---|"]
        for s in SIDES:
            out.append("| %s | %.1f | %.1f |" % (
                s.title(), statistics.mean(r["cartridges"][s] / max(1, r["infantry"][s]) for r in runs),
                statistics.mean(r["shells"][s] / max(1, r["guns"][s]) for r in runs)))
        out.append("")

    out += ["## Losses through the day (mean, cumulative)", "", "| Time | Prussia | Austria | Saxony |", "|---|---|---|---|"]
    for i, row in enumerate(runs[0]["timeline"]):
        if i % 2 == 0 or i == len(runs[0]["timeline"]) - 1:
            out.append("| %s | %s |" % (row["at"], " | ".join(
                "{:,.0f}".format(statistics.mean(r["timeline"][i][s] for r in runs)) for s in SIDES)))
    out.append("")

    out += ["## When the Prussians took each place", "",
            "| Place | History | Taken in | Median first taken | 5% to 95% | Held at the end or passed through | Retaken for a time |", "|---|---|---|---|---|---|---|"]
    for w in plan["watch"]:
        name = w["name"]
        taken = [minutes(r["watch"][name]["first_taken"]) for r in runs if r["watch"][name]["first_taken"]]
        kept = sum(1 for r in runs if r["watch"][name]["held_from"])
        back = sum(1 for r in runs if r["watch"][name].get("retaken"))
        if taken:
            out.append("| %s | %s | %d%% | %s | %s to %s | %d%% | %d%% |" % (
                name, hist["places"].get(name, ""), round(100 * len(taken) / n), clock(statistics.median(taken)),
                clock(pct(taken, 5)), clock(pct(taken, 95)), round(100 * kept / n), round(100 * back / n)))
        else:
            out.append("| %s | %s | 0%% | never | | 0%% | |" % (name, hist["places"].get(name, "")))
    out += ["", "A village counts as taken when Prussian infantry is in it (250 m) and no formed enemy infantry is; "
            "a wood by the circle given in the plan. The Austrian history has Chlum partly retaken for a time "
            "(Österreichs Kämpfe III pp. 356-357), so \"retaken for a time\" there is not a fault.", ""]

    out += ["## What happened (mean count per battle)", "", "| Event | Prussia | Austria | Saxony |", "|---|---|---|---|"]
    names = set()
    for r in runs:
        for s in SIDES:
            names.update(r["events"][s])
    for e in sorted(names):
        out.append("| %s | %s |" % (e, " | ".join(
            "%.1f" % statistics.mean(r["events"][s].get(e, 0) for r in runs) for s in SIDES)))
    out.append("| commanders killed or carried off | %s |" % " | ".join(
        "%.1f" % statistics.mean(sum(1 for l in r["leaders_lost"] if l["side"] == s) for r in runs) for s in SIDES))
    out.append("| guns captured by assault | %s |" % " | ".join(
        "%.1f" % statistics.mean(sum(c["guns"] for c in r["captures"] if c["by"] == s) for r in runs) for s in SIDES))
    out.append("")

    out += ["## State of the armies at the end (mean number of units)", "",
            "| | Steady | Shaken | Retreating | Routed | Tired | Exhausted | Ammunition low | Ammunition out |", "|---|---|---|---|---|---|---|---|---|"]
    for s in SIDES:
        cells = [statistics.mean(r["state"][s][i] for r in runs) for i in range(4)]
        cells += [statistics.mean(r["fatigue"][s][i] for r in runs) for i in (1, 2)]
        cells += [statistics.mean(r["ammo"][s][i] for r in runs) for i in (1, 2)]
        out.append("| %s | %s |" % (s.title(), " | ".join("%.1f" % v for v in cells)))
    out.append("")
    print("\n".join(out))


if __name__ == "__main__":
    main()
