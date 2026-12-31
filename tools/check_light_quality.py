"""Read-only validation of REDSHIFT's second lighting review and spatial probes."""
import json
import re
from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[1]


def load(path):
    # imdecode also works on a non-ASCII Windows workspace.
    frame = cv2.imdecode(np.fromfile(ROOT / path, np.uint8), cv2.IMREAD_COLOR)
    if frame is None:
        raise ValueError(f'could not decode {path}')
    return frame[:, :, ::-1]


def fileset(group, key):
    _, template, _, versions, _ = group
    if key == 'helion':
        template = 'qa/emitters/helion_{}.jpg'
    return [template.format(version, key) for version in versions]


def deck(frame):
    # Narrow band of platform immediately in front of the stopped train.
    x = np.arange(580, 820, 2)
    y = np.rint(.32*x + 578 + np.arange(0, 18, 2)[:, None]).astype(int)
    return (frame[y, x] @ np.array([.2126, .7152, .0722])).mean()


def main():
    html = (ROOT / '全游戏灯光精修对照.html').read_text(encoding='utf-8')
    groups = json.loads(re.search(r'<script id="catalog" type="application/json">(.+?)</script>', html)[1])
    seen = set()
    probes = {}
    for group in groups:
        for key, name in group[2]:
            paths = fileset(group, key)
            a, b = map(load, paths)
            if a.shape != b.shape or a.shape[:2] not in [(900, 1600), (960, 1600)]:
                raise ValueError(f'{name} {paths} sizes {a.shape}, {b.shape}')
            for path, frame in zip(paths, (a, b)):
                if path in seen or frame.max() < 20:
                    raise ValueError(f'blank or repeated path {path}')
                seen.add(path)
            if np.array_equal(a, b):
                print('Identical pair', paths)
            if key in ('closed', 'boarding'):
                probes[key] = np.array([deck(a), deck(b)])
            elif key == 'mantle':
                crops = [im[314:556, 636:685] for im in (a, b)]
                probes[key] = np.array([np.all(x >= (250, 248, 223), axis=2).sum() for x in crops])
            elif key == 'headlamp':
                crops = [im[267:607, 661:991, :2] for im in (a, b)]
                probes[key] = np.array([np.all(x == 255, axis=2).sum() for x in crops])
    print(f'Validated {len(seen)//2} pairs, {len(seen)} unique frames')
    for key, values in probes.items():
        print(key, np.round(values, 2))
    if probes['boarding'][1] - probes['closed'][1] < 15:
        raise ValueError('missing platform spill at open doors')
    if probes['mantle'][1] >= probes['mantle'][0]:
        raise ValueError('glare still resembles a second mantle')


if __name__ == '__main__':
    main()
