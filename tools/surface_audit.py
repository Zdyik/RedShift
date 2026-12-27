"""Offline screenshot audit, independent of the Godot render loop.

Usage: python tools/surface_audit.py <image or directory> <output>
Requires NumPy and opencv-python-headless. Use the same resolution, camera
and exposure on both runs. All coordinates in the output use source pixels.
"""
from __future__ import annotations

import argparse
import csv
import json
import math
from pathlib import Path
import cv2 as cv
import numpy as np

cv.setNumThreads(2)
BASE = 1600 * 960
# Measurement defaults for the 1600 x 960 station tour.
MIN_PATCH = 2800
MIN_WIDTH = 24
MAX_DELTA = 4.0
MIN_LINE = 192
MIN_CONTRAST = 6.0
FLAT_SIDE = .60


def odd(x):
    return max(3, int(round((x - 1) * .5)) * 2 + 1)


def local_field(img):
    h, w = img.shape[:2]
    scale = math.sqrt(h * w / BASE)
    lab = cv.cvtColor(img.astype(np.float32) / 255., cv.COLOR_BGR2Lab)
    x = cv.GaussianBlur(lab, (0, 0), max(.55, 1.05 * scale))
    # Two spatial frequencies. A low-texture gradient can pass the small
    # window, but a broad light transition is filtered out by the large one.
    sq = cv.transform(x * x, np.ones((1, 3), np.float32))

    def variance(n):
        kernel = (odd(n * scale),) * 2
        mean = cv.blur(x, kernel)
        return cv.blur(sq, kernel) - cv.transform(mean * mean, np.ones((1, 3), np.float32))

    low = variance(11) <= 1.35**2
    smooth = low & (variance(27) <= 2.65**2)
    return x, smooth, low, scale


def measure_patches(img, field, scale):
    floor = max(32, round(MIN_PATCH * scale**2))
    width = max(5, round(MIN_WIDTH * scale))
    painted = np.zeros_like(field, np.uint8)
    areas = []
    count, labels, stats, _ = cv.connectedComponentsWithStats(field.astype(np.uint8), connectivity=8)
    for j, (x, y, bw, bh, total) in enumerate(stats[1:count], 1):
        if total < floor or min(bw, bh) < width:
            continue
        sl = np.s_[y:y+bh, x:x+bw]
        match = labels[sl] == j
        pixels = img[sl]
        # An unbounded flood-fill can walk all the way from white to black
        # on a smooth ramp. Bound colour distance from the component median.
        ref = np.median(pixels[match], axis=0)
        delta = pixels - ref
        consistent = match & (np.einsum("ijk,ijk->ij", delta, delta) <= MAX_DELTA**2)
        num, pieces, boxes, _ = cv.connectedComponentsWithStats(consistent.astype(np.uint8), connectivity=8)
        for k, (u, v, rw, rh, n) in enumerate(boxes[1:num], 1):
            if n < floor or min(rw, rh) < width:
                continue
            box = np.s_[v:v+rh, u:u+rw]
            patch = pieces[box] == k
            # Discard spaghetti-shaped masks, thin lines and empty holes.
            dist = cv.distanceTransform(np.pad(patch.astype(np.uint8), 1), cv.DIST_L2, 5)
            _, radius, _, peak = cv.minMaxLoc(dist)
            if radius * 2 < width:
                continue
            zone = "dark" if ref[0] < 8 else ("hot" if ref[0] > 96 else "body")
            painted[sl][box][patch] = 1 if zone == "body" else 2
            areas.append(dict(box=[int(t) for t in (x+u, y+v, rw, rh)], pixels=int(n),
                              center=[int(x+u+peak[0]-1), int(y+v+peak[1]-1)],
                              radius=round(radius, 1), zone=zone, L=round(float(ref[0]), 1)))
    areas.sort(key=lambda p: -p["pixels"])
    return areas, painted


def measure_edges(img, lab, low, scale):
    h, w = low.shape
    gray = cv.cvtColor(img, cv.COLOR_BGR2GRAY)
    lines = cv.createLineSegmentDetector(cv.LSD_REFINE_STD).detect(gray)[0]
    edges = []
    if lines is None:
        return edges
    # Reject soft boundaries and require contrast along the line, including
    # gaps between the strongest edge samples. Normal offsets use BOTH sides.
    for row in lines.reshape(-1, 4):
        a, b = row.reshape(2, 2)
        length = float(np.linalg.norm(b - a))
        if length < MIN_LINE * scale:
            continue
        t = (b - a) / length
        norm = np.array([-t[1], t[0]])
        path = np.linspace(a, b, int(length / (2.0 * scale)))
        offsets = np.array([-21, -13, -7, -3, 3, 7, 13, 21])
        xy = np.rint(path[:, None, :] + norm * offsets[None, :, None] * scale).astype(int)
        x, y = xy[:, :, 0], xy[:, :, 1]
        valid = (x >= 0) & (x < w) & (y >= 0) & (y < h)
        np.clip(x, 0, w-1, out=x)
        np.clip(y, 0, h-1, out=y)
        gap = lab[y[:, 4], x[:, 4]] - lab[y[:, 3], x[:, 3]]
        contrast = (np.linalg.norm(gap, axis=1) >= MIN_CONTRAST) & valid[:, 3] & valid[:, 4]
        if np.mean(contrast) < .72:
            continue
        side = low[y, x] & valid
        ratios = [float(side[:, :3].mean()), float(side[:, -3:].mean())]
        edges.append(dict(xy=[int(v) for v in np.rint(row)], length=round(length, 1),
                          sides=[round(r, 3) for r in ratios], suspect=max(ratios) >= FLAT_SIDE,
                          both=min(ratios) >= FLAT_SIDE, support=round(float(np.mean(contrast)), 3)))
    edges.sort(key=lambda line: -line["length"])
    return edges


def repeats(edges, scale):
    """Find runs of four parallel strokes, excluding the two lips of a seam.

    Only an advisory flag. A real louvre, handrail or staircase is usually
    intentional. Do not add these lengths to the flat-side candidates again.
    """
    if len(edges) < 4:
        return []
    coords = np.array([e["xy"] for e in edges], float).reshape(-1, 2, 2)
    directions = coords[:, 1] - coords[:, 0]
    lengths = np.linalg.norm(directions, axis=1)
    directions /= lengths[:, None]
    groups, covered = [], set()
    for i, axis in enumerate(directions):
        if i in covered:
            continue
        rel = coords - coords[i, 0]
        along = rel @ axis
        overlap = np.minimum(lengths[i], along.max(1)) - np.maximum(0, along.min(1))
        height = rel.mean(1) @ np.array([-axis[1], axis[0]])
        parallel = np.abs(directions @ axis) >= math.cos(math.radians(2.5))
        aligned = np.flatnonzero(parallel & (overlap >= .55 * np.maximum(lengths, lengths[i])))
        best = []
        for j in aligned:
            spacing = height[j]
            if not 10*scale <= abs(spacing) <= 180*scale:
                continue
            run = [i, int(j)]
            while len(run) < len(aligned):
                distance = np.abs(height[aligned] - spacing*len(run))
                nearest = int(distance.argmin())
                if distance[nearest] > abs(spacing)*.14:
                    break
                run.append(int(aligned[nearest]))
            if len(run) > len(best):
                best = run
        if len(best) >= 4 and len(covered.intersection(best)) < len(best)*.5:
            groups.append(dict(indices=best, pitch=round(abs(float(height[best[1]])), 1)))
            covered.update(best)
    return groups


def overlay(img, mask, areas, lines, s):
    # Reproducible audit annotations only. Never edit a game texture.
    vis = img.copy()
    for code, color in [(1, (43, 71, 252)), (2, (214, 128, 126))]:
        region = (mask == code).astype(np.uint8)
        contours, _ = cv.findContours(region, cv.RETR_LIST, cv.CHAIN_APPROX_SIMPLE)
        cv.drawContours(vis, contours, -1, color, max(1, round(2*s)))
        vis[region != 0] = .63 * vis[region != 0] + .37 * np.array(color)
    for l in lines:
        x, y, u, v = l["xy"]
        color = (32, 216, 255) if l["suspect"] else (249, 192, 28)
        cv.line(vis, (x, y), (u, v), color, max(1, round((3 if l["suspect"] else 1) * s)), cv.LINE_AA)
        if l.get("periodic"):
            cv.circle(vis, ((x+u)//2, (y+v)//2), max(3, round(5*s)), (193, 64, 255), -1, cv.LINE_AA)
    for i, item in enumerate(areas[:12]):
        center = item["center"]
        label = str(i+1)
        r = max(9, round(s * 12))
        cv.circle(vis, center, r, (22, 21, 21), -1, cv.LINE_AA)
        cv.putText(vis, label, (center[0]-int(.4*r*len(label)), center[1]+int(.41*r)),
                   cv.FONT_HERSHEY_SIMPLEX, r*.04, (255, 255, 255), max(1, round(s)), cv.LINE_AA)
    return vis


def audit(img):
    lab, field, low, s = local_field(img)
    areas, mask = measure_patches(lab, field, s)
    lines = measure_edges(img, lab, low, s)
    groups = repeats(lines, s)
    for group in groups:
        for idx in group["indices"]:
            lines[idx]["periodic"] = group["pitch"]
    suspects = [l for l in lines if l["suspect"]]
    flat = sum(p["pixels"] for p in areas if p["zone"] == "body")
    metrics = dict(width=img.shape[1], height=img.shape[0], area=flat, share=round(flat*100/field.size, 3),
                   excluded=int((mask == 2).sum()), regions=sum(a["zone"] == "body" for a in areas),
                   largest=max((a["pixels"] for a in areas if a["zone"] == "body"), default=0),
                   long_edges=len(lines), candidates=len(suspects), both=sum(l["both"] for l in lines),
                   length=round(sum(l["length"] for l in suspects), 1), repeats=len(groups))
    return metrics, areas, lines, overlay(img, mask, areas, lines, s)

def run(source, out):
    out.mkdir(parents=True, exist_ok=True)
    files = [source] if source.is_file() else sorted(p for p in source.iterdir() if
        p.is_file() and p.suffix.lower() in {".jpg", ".png", ".jpeg"})
    if not files:
        raise ValueError(f"No screenshots in {source}")
    report = {}
    for path in files:
        img = cv.imdecode(np.fromfile(path, np.uint8), cv.IMREAD_COLOR)
        if img is None or path.stem in report:
            raise ValueError(f"Unreadable or duplicate screenshot {path}")
        stats, patches, lines, markup = audit(img)
        report[path.stem] = dict(stats=stats, areas=patches, edges=lines, file=path.name)
        cv.imencode(".jpg", markup, [cv.IMWRITE_JPEG_QUALITY, 92])[1].tofile(out/(path.stem+".jpg"))
        print(f"{path.stem:16s} {stats['share']:6.2f}%  {stats['largest']:7d} px  "
              f"{stats['candidates']:3d}/{stats['long_edges']:3d} lines", flush=True)
    (out/"regions.json").write_text(json.dumps(report, indent=1), encoding="utf8")
    with (out/"summary.csv").open("w", encoding="utf-8-sig", newline="") as stream:
        writer = csv.DictWriter(stream, ["shot", *next(iter(report.values()))["stats"]])
        writer.writeheader()
        for key, m in report.items():
            writer.writerow(dict(shot=key, **m["stats"]))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    run(args.source, args.out)

