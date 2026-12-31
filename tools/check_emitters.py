"""Read-only check of paired captures on the lighting review page. Requires numpy and OpenCV."""
import json
import re
from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
PAGE = ROOT / "全游戏灯光对照.html"
GROUPS = json.loads(re.search(r'<script id="catalog" type="application/json">(.+?)</script>',
                              PAGE.read_text(encoding="utf-8")).group(1))
WEIGHTS = np.array([.213, .715, .072], dtype=np.float32)


def measure(path):
    bgr = cv2.imdecode(np.fromfile(ROOT / path, dtype=np.uint8), cv2.IMREAD_COLOR)
    if bgr is None or bgr.shape[:2] not in [(960, 1600), (900, 1600)]:
        raise ValueError(path)
    rgb = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
    h, w = rgb.shape[:2]
    # Nonoverlapping full tiles. Omit the final four rows of the 900p shots.
    tiles = rgb[:h//8*8].reshape(h//8, 8, w//8, 8, 3)
    level = tiles.mean((1, 3)) @ WEIGHTS
    flat = (np.ptp(tiles, axis=(1, 3)) <= 6).all(axis=-1)
    bright = level >= 180
    return (h, w), np.array([bright.sum(), (flat & bright).sum(),
                              (rgb.min(axis=2) >= 248).sum(), level.mean()])


def main():
    count = 0
    seen = set()
    combined = np.zeros((2, 4))
    for title, fmt, views in GROUPS:
        totals = np.zeros((2, 4))
        for key, _ in views:
            labels = ("pre","post") if "led_" in fmt else ("before","after")
            pair = [fmt.format(state, key) for state in labels]
            if seen.intersection(pair):
                raise ValueError(f"Duplicate capture {pair}")
            seen.update(pair)
            (left, a), (right, b) = map(measure, pair)
            if left != right:
                raise ValueError(f"Viewport mismatch {pair}")
            totals += [a,b]
            count += 1
            if key in ("customs", "keys", "aperture", "ceiling", "substation", "footrail"):
                print(key, "flat", int(a[1]), "->", int(b[1]))
        combined += totals
        print(title, len(views))
        for bright, flat, white, luminance in totals:
            print(f"bright {bright:.0f}, flat {flat:.0f}, ratio {flat/max(1,bright):.2%}, "
                  f"near-white {white:.0f}, mean {luminance/len(views):.2f}")
    print("Verified pairs", count, "images", len(seen))
    for label, (bright, flat, white, _) in zip(("before", "after"), combined):
        print(f"{label} bright {bright:.0f}, flat {flat:.0f}, ratio {flat/max(1,bright):.2%}, "
              f"near-white {white:.0f}")


if __name__ == "__main__":
    main()
