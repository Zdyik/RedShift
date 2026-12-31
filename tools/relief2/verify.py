"""Check the two real prototype captures and the paired views. Python 3, no dependencies."""
from pathlib import Path
from array import array
from struct import unpack
import math, re, csv, sys

root = Path(__file__).resolve().parents[2] / "qa/evidence/relief2"


def inspect(file):
    with file.open("rb") as stream:
        count, indices = unpack("<II", stream.read(8))
        assert count and indices and indices % 3 == 0
        pos, norm, idx = array("f"), array("f"), array("I")
        pos.fromfile(stream, 3 * count)
        norm.fromfile(stream, 3 * count)
        idx.fromfile(stream, indices)
        if sys.byteorder != "little":
            for data in (pos, norm, idx):
                data.byteswap()
        assert not stream.read() and max(idx) < count
    assert all(map(math.isfinite, pos)) and all(map(math.isfinite, norm))
    flipped = collapsed = 0
    for i in range(0, len(idx), 3):
        a, b, c = 3 * idx[i], 3 * idx[i+1], 3 * idx[i+2]
        x, y, z = pos[c]-pos[a], pos[c+1]-pos[a+1], pos[c+2]-pos[a+2]
        u, v, w = pos[b]-pos[a], pos[b+1]-pos[a+1], pos[b+2]-pos[a+2]
        dx, dy, dz = y*w-z*v, z*u-x*w, x*v-y*u
        if dx*dx+dy*dy+dz*dz < 1e-22:
            collapsed += 1
        elif (dx*(norm[a]+norm[b]+norm[c])+dy*(norm[a+1]+norm[b+1]+norm[c+1])
              + dz*(norm[a+2]+norm[b+2]+norm[c+2])) < -1e-10:
            flipped += 1
    return indices//3, flipped, collapsed


def verify():
    pairs = sorted((root / "before").glob("*.meshbin"))
    assert len(pairs) == 33, len(pairs)
    issues = []
    with (root / "triangles.csv").open("w", newline="", encoding="utf-8") as output:
        table = csv.writer(output)
        table.writerow(["prototype", "before", "after", "reverse_before", "reverse_after", "zero_before", "zero_after"])
        for file in pairs:
            a, b = inspect(file), inspect(root / "after" / file.name)
            table.writerow([file.stem, a[0], b[0], a[1], b[1], a[2], b[2]])
            if any(b[1:]):
                print(file.stem, a, b)
            if b[1] > a[1] or b[2] > a[2]:
                issues.append(file.stem)
        for radius in (68, 94, 118):
            name = "oriel" + str(radius)
            b = inspect(root / "after" / (name+".meshbin"))
            table.writerow([name, "", b[0], "", b[1], "", b[2]])
            if any(b[1:]):
                issues.append(name)
    ids = re.findall(r'\["([a-z0-9_]+)","', (root / "index.html").read_text(encoding="utf-8").split("const shots=")[0])
    assert len(set(ids)) == len(ids) == 56, ids
    for key in ids:
        for phase in ("before", "after"):
            path = (root.parent / "surfaces" / ("relief2_"+phase) / (key[2:]+".jpg")
                    if key.startswith("s_") else root / phase / (key+".png"))
            assert path.stat().st_size > 10000, path
    print(len(ids), "pairs;", len(pairs), "prototype pairs; regressions:", issues)
    return bool(issues)


if __name__ == "__main__":
    sys.exit(verify())
