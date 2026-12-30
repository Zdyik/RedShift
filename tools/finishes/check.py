"""Read-only image measurements for the archived and latest city tours.

Run from the project root with the same Python environment as surface_audit.
"""
import csv
import argparse
from pathlib import Path
import sys
import statistics

import cv2 as cv
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import surface_audit as audit
from vesper_scan import manifest, PHOTO, validate

def metrics(path):
    frame = cv.imdecode(np.fromfile(path, np.uint8), cv.IMREAD_COLOR)
    if frame is None or frame.shape[:2] != (900, 1600):
        raise ValueError(path)
    lab, field, low, scale = audit.local_field(frame)
    areas, _ = audit.measure_patches(lab, field, scale)
    lines = audit.measure_edges(frame, lab, low, scale)
    pixels = [item['pixels'] for item in areas if item['zone'] == 'body']
    return (sum(pixels), max(pixels, default=0), sum(int(line['suspect']) for line in lines))

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--patina", action="store_true", help="Compare rounds eight and nine")
    latest = parser.parse_args().patina
    versions = ('finishes', 'patina') if latest else ('ads', 'finishes')
    cv.setNumThreads(2)
    cameras = manifest()
    for version in versions:
        validate(PHOTO / version, cameras)
    result = []
    for key in cameras:
        left, right = (metrics(PHOTO / version / (key + '.jpg')) for version in versions)
        result.append((key, *left, *right))
    out = PHOTO.parents[1] / versions[1] / 'audit.csv'
    out.parent.mkdir(parents=True,exist_ok=True)
    with out.open('w', newline='', encoding='utf8') as file:
        writer = csv.writer(file)
        writer.writerow(['site','old_pixels','old_largest','old_edges','new_pixels','new_largest','new_edges'])
        writer.writerows(result)
    for off in (1, 4):
        area = [row[off] for row in result]
        print('Mean coverage %.3f%%, median %.3f%%, suspect edges %d' % (
            statistics.mean(area)/14400, statistics.median(area)/14400, sum(row[off+2] for row in result)))
    print('Decreased / unchanged / increased', *(sum(np.sign(r[4]-r[1])==sign for r in result) for sign in (-1,0,1)))
    print('Biggest changes', sorted(result,key=lambda r: -abs(r[1]-r[4]))[:8])

if __name__ == '__main__':
    main()
