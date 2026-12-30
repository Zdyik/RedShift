"""Read-only comparison of fixed outdoor views. Run from the project root.

The lower 45 percent of the frame is a fixed screen region, not a depth mask.
Exclude water, elevated views and shots added after baseline capture.
"""
import csv
from pathlib import Path

import cv2 as cv
import numpy as np

from brumere_forms import decode, measure

ROOT = Path("qa/evidence/brumere/nature")
VIEWS = "cutting verge needle wood floor signal hedge copse bank heath shore willows".split()


def audit(file):
    bgr = decode(file)
    height, width = bgr.shape[:2]
    if (width, height) != (1600, 900) or bgr.std() < 1:
        raise ValueError(f"Empty or unexpected capture {file}")
    mask = np.zeros((height, width), bool)
    mask[height * 55 // 100:] = True
    measurement, _ = measure(bgr, mask)
    stats = measurement["stats"]
    # Mid-scale detail. Blur single-pixel foliage noise before measuring
    # the local standard deviation of perceptual lightness.
    light = cv.cvtColor(bgr.astype(np.float32) / 255, cv.COLOR_BGR2Lab)[:, :, 0]
    light = cv.GaussianBlur(light, (0, 0), 1.2)
    variance = cv.blur(light**2, (15, 15)) - cv.blur(light, (15, 15))**2
    contrast = float(np.median(np.sqrt(np.maximum(variance[mask], 0))))
    return dict(flat_px=stats["flat"], suspect_lines=stats["lines"],
                median_contrast=round(contrast, 3), mean_lstar=round(float(light[mask].mean()), 3))


if __name__ == "__main__":
    cv.setNumThreads(2)
    results = []
    for name in VIEWS:
        for version in ("before", "after"):
            data = audit(ROOT / version / (name + ".png"))
            results.append(dict(view=name, version=version, **data))
    with (ROOT / "surface.csv").open("w", newline="", encoding="utf8") as f:
        writer = csv.DictWriter(f, fieldnames=results[0].keys())
        writer.writeheader()
        writer.writerows(results)
    for version in ("before", "after"):
        samples = [r for r in results if r["version"] == version]
        print(version, "flat pixels", sum(r["flat_px"] for r in samples),
              "suspect lines", sum(r["suspect_lines"] for r in samples),
              "median contrast", np.median([r["median_contrast"] for r in samples]))
