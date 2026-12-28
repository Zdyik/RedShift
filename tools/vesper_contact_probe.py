"""Read CIELAB lightness across fixed contact edges in the 1600 x 900 tour.

Run after capturing detail and contact. These three fixed screen locations
are manually registered to the original camera transforms. Re-register after
moving a camera, changing the FOV, or relocating the measured objects.
"""
from pathlib import Path
import csv

import cv2 as cv
import numpy as np

PHOTO = Path(__file__).resolve().parents[1] / "qa/vesper/photo"
# start x, end x (excluded), y at start x, screen-space slope of seam
PROBES = {
    "worktop": (651, 750, 343, -.045),  # wood tray / brushed counter
    "view": (527, 547, 621, -.16),      # coffee cup / walnut slat
    "substation": (816, 1036, 674, .132),  # pedestal / paving
}


def sample(path, probe):
    frame = cv.imdecode(np.fromfile(path, np.uint8), cv.IMREAD_COLOR)
    if frame is None or frame.shape[:2] != (900, 1600):
        raise ValueError(f"Expected 1600 x 900: {path}")
    x1, x2, y, slope = probe
    x = np.arange(x1, x2)
    edge = np.rint(y + slope * (x - x1)).astype(int)
    lab = cv.cvtColor(frame.astype(np.float32) / 255, cv.COLOR_BGR2Lab)
    # Use the same display-referred pixels in both images. Positive offsets
    # run down the receiver, not along the occluder or in physical metres.
    return lab[edge[None, :] + np.arange(15)[:, None], x[None, :], :]


def main():
    rows = []
    for shot, probe in PROBES.items():
        for version in ("detail", "contact"):
            values = sample(PHOTO / version / (shot + ".jpg"), probe)
            medians = np.median(values, axis=1)
            for offset, row in enumerate(medians):
                rows.append([shot, version, offset, *(round(float(c), 3) for c in row)])
            summary = np.median(values[[[2, 3, 4], [7, 8, 9], [12, 13, 14]], :, 0],
                                axis=(1, 2))
            print(f"{shot:12} {version:8} L* " + " / ".join(f"{v:.1f}" for v in summary))
    with (PHOTO / "contact_profiles.csv").open("w", encoding="utf-8-sig", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(["shot", "version", "offset_y_px", "L*", "a*", "b*"])
        writer.writerows(rows)


if __name__ == "__main__":
    main()
