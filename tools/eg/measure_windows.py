"""Check matched facade and curtain-wall shots from eg_lights steady."""
import os
import shutil
import subprocess
from pathlib import Path

QA = Path(__file__).resolve().parents[2] / "qa"
BASE = QA / "evidence" / "lighting"
# Inclusive pixel bounds, left top right bottom. Avoid the sky, animated
# traffic, shop signs and the crown. Keep frames as well as the glass.
AREAS = ((170, 335, 650, 543), (786, 165, 1190, 398))
WIDTH, HEIGHT = 1280, 720


def measure(version, key, areas, count=1):
    ffmpeg = os.getenv("FFMPEG") or shutil.which("ffmpeg") or next(
        (QA / "sound/tools/imageio_ffmpeg/binaries").glob("ffmpeg*.exe"))
    paths = [BASE / version / (f"{key}.jpg" if not i else f"{key}_{i:03d}.jpg")
             for i in range(count)]
    # Decode JPEG luma, with no rescaling or contrast enhancement.
    video = subprocess.run(
        [str(ffmpeg), "-v", "error", "-f", "image2pipe", "-c:v", "mjpeg",
         "-i", "pipe:0", "-pix_fmt", "gray", "-f", "rawvideo", "pipe:1"],
        input=b"".join(p.read_bytes() for p in paths), stdout=subprocess.PIPE, check=True
    ).stdout
    if len(video) != WIDTH * HEIGHT * count:
        raise ValueError(f"Unexpected frame count or size in {version}")

    def sample(i):
        frame = memoryview(video)[i * WIDTH * HEIGHT:]
        return b"".join(frame[y * WIDTH + x0:y * WIDTH + x1 + 1]
                        for x0, y0, x1, y1 in areas for y in range(y0, y1 + 1))

    first = sample(0)
    n = len(first)
    bright = sum(x >= 145 for x in first)
    peak = sum(x >= 245 for x in first)
    print(f"{version}/{key}: n={n} mean={sum(first)/n:.2f} bright={bright/n:.3%} near-white={peak/n:.3%}")
    if count == 1:
        return
    deltas = [sum(abs(a-b) >= 25 for a, b in zip(first, sample(i))) / n
              for i in range(1, count)]
    print(f"    vs first frame, luma delta >=25: avg={sum(deltas)/len(deltas):.4%} max={max(deltas):.4%}")


if __name__ == "__main__":
    for version in ("before", "plain", "after", "crossing"):
        measure(version, "vista3", AREAS, 72 if version in ("before", "after") else 1)
    for version in ("firstlook", "crossing"):
        measure(version, "frontal", ((424, 380, 995, 502),), 72 if version == "crossing" else 1)
        measure(version, "polar", ((372, 346, 768, 452), (372, 500, 768, 604)))
