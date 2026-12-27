"""Compare the two complete Vesper tours. Run python tools/vesper_scan.py
after capturing the new 'detail' tour. Requires the same numpy and OpenCV
as surface_audit.py. No dependency on Python or OpenCV in the game.
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import json
import math
import re
from pathlib import Path

import surface_audit as audit

ROOT = Path(__file__).resolve().parents[1]
PHOTO = ROOT / "qa/vesper/photo"
PAGE = ROOT / "维斯珀街拍对照.html"
OUT = PHOTO / "inspection"


def manifest():
    source = PAGE.read_text(encoding="utf8")
    sites = json.loads(re.search(r"const sites = (.*?);", source, re.S)[1])
    if len({k for k, *_ in sites}) != len(sites):
        raise ValueError("Duplicate camera in tour")
    return {key: dict(name=name, note=note) for key, name, note in sites}


def validate(folder, sites):
    files = {p.name for p in folder.iterdir() if p.suffix.lower() in (".jpg", ".png", ".jpeg")}
    expected = {key + ".jpg" for key in sites}
    if diff := files ^ expected:
        raise ValueError(f"Unexpected or missing shots in {folder}: {sorted(diff)}")


def assess(shot):
    """Flag the largest patches even in otherwise busy shots. Keep darkness
    and clipping separate from normal light. Never penalise repeats alone."""
    s = shot["stats"]
    w, h = s["width"], s["height"]
    pixels = w * h
    for zone in ("dark", "hot"):
        s[zone] = sum(p["pixels"] for p in shot["areas"] if p["zone"] == zone)
    flags = []
    if s["area"] >= .08 * pixels:
        flags.append("平色累计")
    if s["largest"] >= .01 * pixels:
        flags.append("单块过大")
    if s["candidates"] >= 6 or s["length"] >= .85 * w:
        flags.append("直边密集")
    if s["both"]:
        flags.append("双侧平滑")
    if s["dark"] >= .1 * pixels:
        flags.append("暗部聚集")
    if s["hot"] >= .1 * pixels:
        flags.append("亮部聚集")
    shot["flags"] = flags


def combine(sites, tours):
    rows = {}
    shapes = set()
    for key, place in sites.items():
        row = {**place}
        for side, tour in tours.items():
            shot = tour[key]
            assess(shot)
            shapes.add((shot["stats"]["width"], shot["stats"]["height"]))
            row[side] = shot
        rows[key] = row
    if len(shapes) != 1:
        raise ValueError(f"Use one capture resolution, found {shapes}")
    w, h = shapes.pop()
    scale = math.sqrt(w * h / audit.BASE)
    rules = dict(width=w, height=h, area=max(32, round(audit.MIN_PATCH * scale**2)),
                 width_min=max(5, round(audit.MIN_WIDTH * scale)),
                 line=round(audit.MIN_LINE * scale, 1), small=audit.odd(11 * scale),
                 large=audit.odd(27 * scale), delta=audit.MAX_DELTA,
                 contrast=audit.MIN_CONTRAST, side=round(100 * audit.FLAT_SIDE))
    totals = {}
    for side, tour in tours.items():
        tally = {k: round(sum(d["stats"][k] for d in tour.values()), 1)
                 for k in ("area", "dark", "hot", "regions", "candidates", "length",
                           "long_edges", "both", "repeats")}
        tally["priority"] = sum(bool(d["flags"]) for d in tour.values())
        tally["share"] = round(100 * tally["area"] / (len(rows) * w * h), 3)
        totals[side] = tally
    return dict(totals=totals, rules=rules, shots=rows)


def publish(report):
    with (OUT / "comparison.csv").open("w", encoding="utf-8-sig", newline="") as stream:
        stats = next(iter(report["shots"].values()))["after"]["stats"]
        fields = ["shot", "name", "version", *stats, "flags"]
        writer = csv.DictWriter(stream, fields)
        writer.writeheader()
        for key, row in report["shots"].items():
            for side in ("before", "after"):
                writer.writerow(dict(shot=key, name=row["name"], version=side,
                                     **row[side]["stats"], flags=" / ".join(row[side]["flags"])))
    data = json.dumps(report, ensure_ascii=False, separators=(",", ":"))
    (OUT / "comparison.json").write_text(data, encoding="utf8")
    template = Path(__file__).with_suffix(".html").read_text(encoding="utf8")
    (OUT / "index.html").write_text(template.replace("__REPORT__", data.replace("<", r"\u003c")),
                                    encoding="utf8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--reuse", action="store_true", help="Reuse unchanged tours only")
    args = parser.parse_args()
    sites = manifest()
    tours = {}
    for side, slot in (("before", "wear"), ("after", "detail")):
        folder, dest = PHOTO / slot, OUT / side
        validate(folder, sites)
        digest = hashlib.sha256(Path(audit.__file__).read_bytes())
        for key in sorted(sites):
            digest.update(key.encode())
            digest.update((folder / (key + ".jpg")).read_bytes())
        marker = dest / "source.sha256"
        if not (args.reuse and marker.exists() and marker.read_text() == digest.hexdigest()
                and (dest / "regions.json").exists() and all((dest / (k+".jpg")).exists() for k in sites)):
            audit.run(folder, dest)
            marker.write_text(digest.hexdigest())
        tours[side] = json.loads((dest / "regions.json").read_text(encoding="utf8"))
    report = combine(sites, tours)
    print(json.dumps(report["totals"], indent=2))
    publish(report)


if __name__ == "__main__":
    main()
