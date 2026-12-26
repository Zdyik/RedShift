"""Builds the trade canyon's buildings, trains and street furniture out of parts with real sizes, works out their
light (lumen.cpp) and hands them to mason_import.gd. Metres; x right, y up, z toward the street.

A vertex carries everything the one shader (game/shaders/town.gdshader) needs: its paint and finish, its gloss and
glow, and the light that reaches it. So a whole building with its lit rooms is three draws."""
import numpy as np, math, json, ctypes, os, random, time
from contextlib import contextmanager
HERE = os.path.dirname(os.path.abspath(__file__)); WORK = os.environ.get('TOWN') or os.path.join(HERE, 'build'); os.makedirs(WORK + '/out', exist_ok=True)
PLAIN, BRUSHED, MOSAIC, SLAB, CONCRETE, WOOD, RUBBER, CLOTH, PERF, TERRAZZO, BRICK, RIBBED, SEAM, GRILLE, TILE, GOODS, LEAF, TACTILE, SETTS, LED, HEXES, HULL, FOIL = range(23)
GLOW = 12.
def hx(h): h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
# colour, roughness, metalness, finish, glow
INK = {
    'pearl': ('#c9cbc9', .30, .0, HULL), 'pearl_warm': ('#c4bcae', .32, .0, HULL), 'pearl_cool': ('#aeb8c0', .30, .0, HULL), 'graphite': ('#30353b', .34, .15, HULL), 'ink_blue': ('#22344c', .30, .1, HULL), 'moss': ('#3c5148', .36, .05, HULL), 'plum': ('#40283f', .30, .1, HULL), 'rust': ('#8a4a30', .36, .05, HULL), 'sand': ('#a5917a', .36, .0, HULL),
    'shell': ('#d4d5d1', .22, .0, PLAIN), 'shell_dark': ('#23272c', .24, .1, PLAIN), 'shell_warm': ('#cfc4b2', .26, .0, PLAIN), 'hexes': ('#9ba2a8', .36, .0, HEXES), 'hexes_dark': ('#2b3036', .36, .1, HEXES), 'foil': ('#b98a3e', .24, .9, FOIL), 'foil_silver': ('#b8bcc0', .22, .95, FOIL), 'gasket': ('#0e0f11', .6, 0., RUBBER), 'fin': ('#8f979d', .36, .85, PLAIN), 'coolant': ('#d8dad6', .5, 0., PLAIN), 'suede': ('#5b4a40', .9, 0., CLOTH), 'seat_blue': ('#2b4a5e', .85, 0., CLOTH), 'seat_rust': ('#8c4b31', .85, 0., CLOTH), 'seat_sage': ('#5f7566', .85, 0., CLOTH),
    'iron': ('#2a2d31', .46, .55, PLAIN), 'black': ('#15171a', .42, .3, PLAIN), 'gunmetal': ('#454b52', .42, .7, BRUSHED), 'steel': ('#9da2a6', .34, .9, BRUSHED), 'bright': ('#c9cdd0', .22, .95, BRUSHED), 'galv': ('#858c91', .5, .75, PLAIN), 'bronze': ('#8b6a45', .36, .85, BRUSHED), 'brass': ('#c39a4e', .28, .92, BRUSHED), 'copper': ('#a8623e', .38, .85, BRUSHED), 'champagne': ('#b9a888', .34, .8, BRUSHED),
    'white': ('#dfe0dc', .42, .0, PLAIN), 'cream': ('#d8cdb6', .5, .0, PLAIN), 'grey': ('#8c9194', .5, .1, PLAIN), 'darkgrey': ('#4a4f54', .5, .1, PLAIN), 'red': ('#a3231a', .4, .05, PLAIN), 'yellow': ('#e2a91c', .42, .05, PLAIN), 'blue': ('#1f4f9b', .4, .05, PLAIN), 'green': ('#1f6b48', .42, .05, PLAIN), 'orange': ('#d4602a', .42, .05, PLAIN), 'teal': ('#1a7a83', .42, .05, PLAIN),
    'rubber': ('#1b1c1e', .86, 0., RUBBER), 'plaster': ('#cfc8ba', .85, 0., CONCRETE), 'soffit': ('#b9bbb8', .8, 0., PLAIN), 'dark_soffit': ('#2f3236', .8, 0., PLAIN), 'ceiling': ('#e2ddd2', .85, 0., PLAIN),
    'mosaic_ox': ('#6d3a31', .30, 0., MOSAIC), 'mosaic_cream': ('#c8b999', .30, 0., MOSAIC), 'mosaic_slate': ('#414c55', .28, 0., MOSAIC), 'mosaic_white': ('#cfd3d3', .28, 0., MOSAIC), 'mosaic_teal': ('#24535a', .26, 0., MOSAIC), 'mosaic_sand': ('#a98e6c', .32, 0., MOSAIC),
    'slab_white': ('#cdd0cf', .38, 0., SLAB), 'slab_warm': ('#b7aa95', .42, 0., SLAB), 'slab_dark': ('#33373c', .34, .0, SLAB), 'slab_metal': ('#7f878d', .40, .7, SLAB), 'concrete': ('#8d8b86', .86, 0., CONCRETE), 'concrete_dark': ('#5e5e5d', .86, 0., CONCRETE),
    'oak': ('#9a6a3e', .5, 0., WOOD), 'walnut': ('#5a3823', .46, 0., WOOD), 'pine': ('#c1915a', .55, 0., WOOD), 'parquet': ('#7d5331', .4, 0., WOOD), 'cedar': ('#7c553a', .5, 0., WOOD),
    'brick': ('#6b4034', .85, 0., BRICK), 'brick_grey': ('#6d6a66', .85, 0., BRICK), 'corrugated': ('#7b8388', .48, .55, RIBBED), 'corrugated_blue': ('#2d5273', .5, .35, RIBBED), 'seam': ('#4c565d', .4, .7, SEAM), 'seam_light': ('#a7adb0', .4, .7, SEAM), 'perf': ('#8f969a', .42, .75, PERF), 'perf_dark': ('#2f343a', .45, .6, PERF), 'grille': ('#5b6166', .5, .6, GRILLE), 'grille_white': ('#cfd2d0', .5, .1, GRILLE), 'tile_green': ('#2f6b57', .16, 0., TILE), 'tile_white': ('#dfe2de', .16, 0., TILE), 'tile_blue': ('#2a5f86', .16, 0., TILE), 'tile_red': ('#8e2a22', .16, 0., TILE),
    'terrazzo': ('#a9a59c', .24, 0., TERRAZZO), 'terrazzo_dark': ('#55575a', .24, 0., TERRAZZO), 'granite': ('#8b8a87', .7, 0., SETTS), 'tactile': ('#d9a514', .62, 0., TACTILE), 'studs': ('#8f969b', .34, .85, TACTILE), 'goods': ('#ffffff', .4, 0., GOODS), 'leaf': ('#3e6b2c', .6, 0., LEAF), 'leaf_dark': ('#27491f', .6, 0., LEAF), 'soil': ('#2c2118', .95, 0., RUBBER), 'cloth_red': ('#8f1e17', .92, 0., CLOTH), 'cloth_navy': ('#1f2c47', .92, 0., CLOTH), 'cloth_cream': ('#cdbf9f', .92, 0., CLOTH), 'cloth_green': ('#23523c', .92, 0., CLOTH), 'seat': ('#7d3b2a', .7, 0., CLOTH), 'bark': ('#4a3a2c', .9, 0., RUBBER),
    'warm': ('#ffd9a0', .4, 0., PLAIN, 5.), 'soft': ('#ffe0b4', .4, 0., PLAIN, 2.6), 'day': ('#fff1dc', .4, 0., PLAIN, 4.5), 'cool': ('#dcebff', .4, 0., PLAIN, 4.5), 'amber': ('#ff9a3c', .4, 0., PLAIN, 4.), 'pink': ('#ff4f9e', .4, 0., PLAIN, 4.), 'magenta': ('#ff2fa8', .4, 0., PLAIN, 3.6), 'cyan': ('#46d8ff', .4, 0., PLAIN, 3.6), 'mint': ('#4dffb0', .4, 0., PLAIN, 3.4), 'neon_red': ('#ff3520', .4, 0., PLAIN, 4.), 'neon_yellow': ('#ffd23c', .4, 0., PLAIN, 3.6), 'neon_white': ('#fff3e2', .4, 0., PLAIN, 2.3), 'neon_blue': ('#3f7dff', .4, 0., PLAIN, 4.), 'neon_green': ('#46ff62', .4, 0., PLAIN, 3.2), 'flood': ('#fff0d8', .4, 0., PLAIN, 10.), 'violet': ('#9a5cff', .4, 0., PLAIN, 3.6)}
SOLID, GLASS, ART, HOLO = 0, 1, 2, 3
# A lamp is far brighter than a picture of it can be: how much more it gives than it shows.
THROW = {'warm': 11., 'soft': 7., 'day': 5., 'cool': 4.5, 'amber': 11., 'flood': 16.}
STREET = (.52, .40, .34, .045, .062, .105)      # light from the rest of the street, and from above it
def put(x=0, y=0, z=0, rx=0, ry=0, rz=0, s=1.):
    a, b, c = map(math.radians, (rx, ry, rz)); X = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]]); Y = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]]); Z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    m = np.eye(4); m[:3, :3] = (Y @ X @ Z) * s; m[:3, 3] = (x, y, z); return m
# ---- a box with its edges taken off: 24 corners, smooth across the cut
_S, _A, _I = [], [], []
for ax in range(3):
    for sg in (-1, 1):
        u, v = (ax + 1) % 3, (ax + 2) % 3; k = len(_S)
        for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)): q = [0, 0, 0]; q[ax] = sg; q[u] = a; q[v] = b; _S.append(q); _A.append(ax)
        _I += [(k, k + 1, k + 2), (k, k + 2, k + 3)] if sg > 0 else [(k, k + 2, k + 1), (k, k + 3, k + 2)]
_S, _A = np.array(_S, float), np.array(_A); _F = np.array(_I); _H = np.eye(3)[_A]; _N = _S * _H
def _cut():
    at = {(tuple(int(q) for q in _S[i]), int(_A[i])): i for i in range(24)}; out = []
    def tri(a, b, c):
        p = _S * (1 - .3 * (1 - _H)); n = np.cross(p[b] - p[a], p[c] - p[a]); m = p[a] + p[b] + p[c]; out.append((a, b, c) if n @ m > 0 else (a, c, b))
    for t in range(3):
        a, b = (t + 1) % 3, (t + 2) % 3
        for sa in (-1, 1):
            for sb in (-1, 1):
                q = []
                for st in (-1, 1): s = [0, 0, 0]; s[a], s[b], s[t] = sa, sb, st; q += [at[tuple(s), a], at[tuple(s), b]]
                tri(q[0], q[1], q[3]); tri(q[0], q[3], q[2])
    for x in (-1, 1):
        for y in (-1, 1):
            for z in (-1, 1): tri(*[at[(x, y, z), k] for k in range(3)])
    return np.array(out)
_C = np.vstack([_F, _cut()])
def _long(H, r, step=.7):
    """The same box with its faces divided."""
    n = [max(1, math.ceil(2 * q / step)) for q in H]; P, N, I, at = [], [], [], {}; k = 0
    for ax in range(3):
        u, v = (ax + 1) % 3, (ax + 2) % 3; U = np.linspace(-1, 1, n[u] + 1) * (H[u] - r); V = np.linspace(-1, 1, n[v] + 1) * (H[v] - r); gu, gv = np.meshgrid(U, V, indexing='ij')
        for sg in (-1, 1):
            p = np.zeros((gu.size, 3)); p[:, ax] = sg * H[ax]; p[:, u] = gu.ravel(); p[:, v] = gv.ravel(); q = np.zeros(3); q[ax] = sg; ids = np.arange(gu.size).reshape(gu.shape) + k; k += gu.size; P.append(p); N.append(np.tile(q, (gu.size, 1))); at[ax, sg] = ids; a, b, c, d = ids[:-1, :-1].ravel(), ids[1:, :-1].ravel(), ids[1:, 1:].ravel(), ids[:-1, 1:].ravel(); t = np.vstack([np.c_[a, b, c], np.c_[a, c, d]]); I.append(t if sg > 0 else t[:, ::-1])
    P, N, I = np.vstack(P), np.vstack(N), np.vstack(I)
    if r > 0:
        X = []
        for t in range(3):
            a, b = (t + 1) % 3, (t + 2) % 3
            for sa in (-1, 1):
                for sb in (-1, 1):
                    f, g = at[a, sa], at[b, sb]; f = f[-1 if sb > 0 else 0, :]; g = g[:, -1 if sa > 0 else 0]          # face a is laid out (b, t), face b (t, a)
                    X.append(np.vstack([np.c_[f[:-1], f[1:], g[1:]], np.c_[f[:-1], g[1:], g[:-1]]]))
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1): e = lambda q: -1 if q > 0 else 0; X.append(np.array([[at[0, sx][e(sy), e(sz)], at[1, sy][e(sz), e(sx)], at[2, sz][e(sx), e(sy)]]]))
        X = np.vstack(X); c = np.cross(P[X[:, 1]] - P[X[:, 0]], P[X[:, 2]] - P[X[:, 0]]); X = np.where(((c * P[X].mean(1)).sum(1) > 0)[:, None], X, X[:, ::-1]); I = np.vstack([I, X])
    return P, N, I
_fonts = {}
def _glyphs(font):
    if font not in _fonts:
        from fontTools.ttLib import TTFont
        f = TTFont(f'{HERE}/fonts/{font}.ttf'); _fonts[font] = (f.getGlyphSet(), f.getBestCmap(), f['head'].unitsPerEm, f['OS/2'].sCapHeight or f['head'].unitsPerEm * .7)
    return _fonts[font]
def _outline(gs, name, fine):
    """Contours of a letter as polylines."""
    from fontTools.pens.recordingPen import DecomposingRecordingPen
    p = DecomposingRecordingPen(gs); gs[name].draw(p); out = []; cur = []
    for op, a in p.value:
        if op == 'moveTo': cur = [a[0]]
        elif op == 'lineTo': cur.append(a[0])
        elif op == 'qCurveTo':
            pts = list(a); on = []
            if pts[-1] is None: pts = pts[:-1]; pts.append(((pts[0][0] + pts[-1][0]) / 2, (pts[0][1] + pts[-1][1]) / 2)); cur = [pts[-1]]
            for i in range(len(pts) - 1): on.append((pts[i], pts[i + 1] if i == len(pts) - 2 else ((pts[i][0] + pts[i + 1][0]) / 2, (pts[i][1] + pts[i + 1][1]) / 2)))
            for c, e in on:
                s = cur[-1]
                for k in range(1, fine + 1): t = k / fine; cur.append(((1 - t) ** 2 * s[0] + 2 * t * (1 - t) * c[0] + t * t * e[0], (1 - t) ** 2 * s[1] + 2 * t * (1 - t) * c[1] + t * t * e[1]))
        elif op == 'curveTo':
            s, (c, d, e) = cur[-1], a
            for k in range(1, fine + 2): t = k / (fine + 1); cur.append(tuple((1 - t) ** 3 * s[i] + 3 * t * (1 - t) ** 2 * c[i] + 3 * t * t * (1 - t) * d[i] + t ** 3 * e[i] for i in (0, 1)))
        elif op in ('closePath', 'endPath'):
            q = np.array(cur, float); q = q[np.r_[True, np.abs(np.diff(q, axis=0)).sum(1) > 1e-6]]
            if len(q) > 2 and np.abs(q[0] - q[-1]).sum() < 1e-6: q = q[:-1]
            if len(q) > 2: out.append(q)
    return out
_sheet = None
def sheet():
    global _sheet
    if _sheet is None:
        import cv2
        im = cv2.imread(f'{WORK}/out/town_signs.png')[:, :, ::-1]; _sheet = (json.load(open(f'{WORK}/out/town_signs.json')), cv2.resize(im, (im.shape[1] // 16, im.shape[0] // 16), interpolation=cv2.INTER_AREA).astype(float) / 255)
    return _sheet

class Mason:
    all = []
    def __init__(s, name, ground=True):
        s.name, s.parts, s.T, s.ground, s.rng, s.tone = name, [], np.eye(4), ground, random.Random(sum(map(ord, name))), .5; s.ink('grey'); s.blockers = []; s.boost = 1.; s.power = {}; s.bend = None; Mason.all.append(s)
    # ---- paint and place
    def ink(s, name, glow=None, tone=None, rough=None):
        p = INK[name]; c = hx(p[0]); s.c = (*c, p[3] / 32); g = (p[4] if len(p) > 4 else 0.) if glow is None else glow; s.pay = [p[1] if rough is None else rough, p[2], g / GLOW]; s.glow = g; s.throw = THROW.get(name, 2.) if glow is None or glow > 3.7 else 2.5      # a thread of light is not a lamp
        if tone is not None: s.tone = tone
        return s
    def mix(s, col, rough=.5, metal=0., finish=PLAIN, glow=0.): s.c = (*(hx(col) if isinstance(col, str) else col), finish / 32); s.pay = [rough, metal, glow / GLOW]; s.glow = glow; s.throw = 3.; return s
    @contextmanager
    def round(s, w, d, R):
        """What is drawn here flat (x along the wall from the middle of the front, z outward) goes round a plan w by d
        with corners of radius R, clockwise seen from above. The front is at z = 0."""
        a, c, q = w / 2 - R, d - 2 * R, math.pi / 2 * R; stops = np.cumsum([0, a, q, c, q, 2 * a, q, c, q, a]); L = stops[-1]; dirs = [0, 0, 90, 90, 180, 180, 270, 270, 360]; T = s.T.copy(); s.T = np.eye(4)
        def f(P, N):
            u = np.mod(P[:, 0], L); k = np.clip(np.searchsorted(stops, u, 'right') - 1, 0, 8); t = u - stops[k]; turn = k % 2 == 1; th = np.radians(np.array(dirs)[k]) + np.where(turn, t / R, 0.)
            C = np.array([(0, -R), (a, -R), (a, -R), (a, -R - c), (a, -R - c), (-a, -R - c), (-a, -R - c), (-a, -R), (-a, -R)], float)[k]; go = np.where(turn, 0., t); n = np.c_[np.sin(th), np.cos(th)]; tg = np.c_[np.cos(th), -np.sin(th)]
            o = C + n * R + tg * go[:, None] + n * P[:, 2:3]; Q = np.c_[o[:, 0], P[:, 1], o[:, 1]]; M = np.c_[tg[:, 0] * N[:, 0] + n[:, 0] * N[:, 2], N[:, 1], tg[:, 1] * N[:, 0] + n[:, 1] * N[:, 2]]; return Q @ T[:3, :3].T + T[:3, 3], M @ T[:3, :3].T
        s.bend = f; s.around = L; yield L; s.bend = None; s.T = T
    @contextmanager
    def at(s, *a, **k):
        keep = s.T; s.T = keep @ (a[0] if a and isinstance(a[0], np.ndarray) else put(*a, **k)); yield s; s.T = keep
    def add(s, P, N, I, UV=None, surf=SOLID, col=None, pay=None):
        P, N, I = np.asarray(P, float), np.asarray(N, float), np.asarray(I, int); M = s.T[:3, :3]; P = P @ M.T + s.T[:3, 3]; N = N @ M.T; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        if np.linalg.det(M) < 0: I = I[:, ::-1]
        if UV is None:
            a = np.abs(N); k = np.where(a[:, 1] > .72, 1, np.where(a[:, 0] > a[:, 2], 0, 2)); UV = np.where((k == 1)[:, None], P[:, [0, 2]], np.where((k == 0)[:, None], P[:, [2, 1]], P[:, [0, 1]]))
        if s.bend is not None: P, N = s.bend(P, N)
        n = len(P); C = np.tile(s.c, (n, 1)) if col is None else col; Y = np.tile([*s.pay, s.tone], (n, 1)) if pay is None else pay
        s.power[len(s.parts)] = s.throw * s.boost; s.parts.append((surf, P, N, np.asarray(UV, float), C, Y, I)); return s
    # ---- solids
    def box(s, x, y, z, w, h, d, r=.008, xf=None):
        """Middle and size. Long ones are cut into lengths, so that light can change along them."""
        H = np.array([w, h, d]) / 2; r = min(r, H.min() * .8)
        if max(w, h, d) > .9 or (s.bend is not None and w > .3): P, N, I = _long(H, r if r >= .0012 else 0., .28 if s.bend is not None else .7)
        elif r < .0012: P, N, I = _S * H, _N, _F
        else: P, N, I = _S * (H - r * (1 - _H)), _N, _C
        P = P + (x, y, z)
        if xf is not None:
            with s.at(xf): return s.add(P, N, I)
        return s.add(P, N, I)
    def block(s, x0, x1, y0, y1, z0, z1, r=.008): return s.box((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, x1 - x0, y1 - y0, z1 - z0, r)
    def grid(s, x0, x1, y0, y1, z=0., holes=(), step=.55, back=False, uv=None):
        """A face looking along +z with openings cut out of it, fine enough to carry the light that falls on it."""
        if s.bend is not None: step = min(step, .30)
        def lines(a, b, cuts):
            q = sorted({round(v, 4) for v in [a, b, *[c for c in cuts if a < c < b]]}); out = []
            for l, h in zip(q, q[1:]): m = max(1, math.ceil((h - l) / step)); out += [l + (h - l) * k / m for k in range(m)]
            return np.array(out + [q[-1]])
        X = lines(x0, x1, [v for h in holes for v in h[:2]]); Y = lines(y0, y1, [v for h in holes for v in h[2:4]]); gx, gy = np.meshgrid(X, Y); n = len(X); P = np.stack([gx.ravel(), gy.ravel(), np.full(gx.size, z)], 1); I = []
        mx, my = (X[1:] + X[:-1]) / 2, (Y[1:] + Y[:-1]) / 2
        keep = np.ones((len(my), len(mx)), bool)
        for h in holes: keep &= ~((mx > h[0]) & (mx < h[1]) & ((my > h[2]) & (my < h[3]))[:, None])
        j, i = np.nonzero(keep); a = j * n + i; I = np.concatenate([np.stack([a, a + 1, a + n + 1], 1), np.stack([a, a + n + 1, a + n], 1)]); N = np.tile([0, 0, -1. if back else 1.], (len(P), 1))
        return s.add(P, N, I[:, ::-1] if back else I)
    def floor(s, x0, x1, z0, z1, y, up=True, step=.6):
        with s.at(0, y, 0, -90 if up else 90): return s.grid(x0, x1, -z1 if up else z0, -z0 if up else z1, 0, step=step)
    def reveal(s, x0, x1, y0, y1, z0, z1, step=.6, sill=True):
        """The four inner faces of an opening, from the wall's face at z0 back to z1."""
        d = z0 - z1
        with s.at(x0, 0, z0, 0, 90): s.grid(0, d, y0, y1, step=step)
        with s.at(x1, 0, z0, 0, -90): s.grid(-d, 0, y0, y1, step=step)
        s.floor(x0, x1, z1, z0, y1, False, step)
        if sill: s.floor(x0, x1, z1, z0, y0, True, step)
        return s
    def slab(s, poly, z0, z1, holes=()):
        """A flat outline in x and y with thickness."""
        import mapbox_earcut as ec
        rings = [np.asarray(q, float) for q in [poly, *holes]]
        def area(q): return .5 * np.sum(q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1])
        rings = [q if (area(q) > 0) == (i == 0) else q[::-1] for i, q in enumerate(rings)]; v = np.vstack(rings); m = len(v); e = np.roll(v, -1, 0) - v; w = np.roll(e, -1, 0); fan = not holes and m > 5 and (e[:, 0] * w[:, 1] - e[:, 1] * w[:, 0]).min() > -1e-9
        if fan: v = np.vstack([v, v.mean(0)]); k = np.arange(m); I = np.c_[k, (k + 1) % m, np.full(m, m)]          # a plate is lit from its middle, not across a diagonal
        else: I = ec.triangulate_float64(v, np.cumsum([len(q) for q in rings]).astype(np.uint32)).reshape(-1, 3).astype(int)
        if len(I): t = v[I]; a = (t[:, 1, 0] - t[:, 0, 0]) * (t[:, 2, 1] - t[:, 0, 1]) - (t[:, 2, 0] - t[:, 0, 0]) * (t[:, 1, 1] - t[:, 0, 1]); I[a < 0] = I[a < 0][:, ::-1]
        n = len(v); P = np.vstack([np.c_[v, np.full(n, z1)], np.c_[v, np.full(n, z0)]]); N = np.vstack([np.tile([0, 0, 1.], (n, 1)), np.tile([0, 0, -1.], (n, 1))]); s.add(P, N, np.vstack([I, I[:, ::-1] + n])); s.skirt(rings, z0, z1); return s
    def skirt(s, rings, z0, z1, inward=False, crease=.6):
        for q in rings:
            q = np.asarray(q, float); d = np.roll(q, -1, 0) - q; l = np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9); n = np.c_[d[:, 1], -d[:, 0]] / l; m = len(q); prev = np.roll(n, 1, 0); nxt = np.roll(n, -1, 0)
            a = np.where(((n * prev).sum(1) > crease)[:, None], n + prev, n); b = np.where(((n * nxt).sum(1) > crease)[:, None], n + nxt, n); e = np.roll(q, -1, 0); P = np.vstack([np.c_[q, np.full(m, z0)], np.c_[e, np.full(m, z0)], np.c_[e, np.full(m, z1)], np.c_[q, np.full(m, z1)]]); N = np.vstack([np.c_[a, np.zeros(m)], np.c_[b, np.zeros(m)], np.c_[b, np.zeros(m)], np.c_[a, np.zeros(m)]]); k = np.arange(m); I = np.vstack([np.c_[k, k + m, k + 2 * m], np.c_[k, k + 2 * m, k + 3 * m]])
            s.add(P, -N if inward else N, I[:, ::-1] if inward else I)
        return s
    def lathe(s, prof, n=20, arc=360., smooth=35.):
        """Radius and height about y, bottom up on the outside. Corners sharper than 'smooth' degrees stay sharp."""
        pr = np.array(prof, float); d = np.diff(pr, axis=0); nn = np.c_[d[:, 1], -d[:, 0]]; nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9); a = np.radians(arc) * np.arange(n + 1) / n; sa, ca = np.sin(a), np.cos(a); k = math.cos(math.radians(smooth)); run = np.r_[0, np.cumsum(np.linalg.norm(d, axis=1))]
        for i in range(len(d)):
            n0 = nn[i] + nn[i - 1] if i and nn[i] @ nn[i - 1] > k else nn[i]; n1 = nn[i] + nn[i + 1] if i + 1 < len(nn) and nn[i] @ nn[i + 1] > k else nn[i]; P, N, U = [], [], []
            for (r, y), q, v in ((pr[i], n0, run[i]), (pr[i + 1], n1, run[i + 1])): P.append(np.c_[sa * r, np.full(n + 1, y), ca * r]); N.append(np.c_[sa * q[0], np.full(n + 1, q[1]), ca * q[0]]); U.append(np.c_[a * max(pr[i:i + 2, 0].mean(), .02), np.full(n + 1, v)])
            j = np.arange(n); m = n + 1; I = []
            if pr[i, 0] > 1e-6: I.append(np.c_[j, j + 1, j + 1 + m])
            if pr[i + 1, 0] > 1e-6: I.append(np.c_[j, j + 1 + m, j + m])
            if I: s.add(np.vstack(P), np.vstack(N), np.vstack(I), np.vstack(U))
        return s
    def rod(s, a, b, r, r2=None, n=10, caps=True):
        a, b = np.array(a, float), np.array(b, float); d = b - a; l = np.linalg.norm(d)
        if l < 1e-6: return s
        y = d / l; x = np.cross(y, [0, 0, 1.] if abs(y[2]) < .9 else [1., 0, 0]); x /= np.linalg.norm(x); m = np.eye(4); m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = x, y, np.cross(x, y), a; r2 = r if r2 is None else r2
        with s.at(m): return s.lathe(([(0, 0)] if caps else []) + [(r, 0), (r2, l)] + ([(0, l)] if caps else []), n)
    def pipe(s, pts, r, n=8, bend=.08, steps=4, caps=True):
        p = [np.array(q, float) for q in pts]; path = [p[0]]
        for i in range(1, len(p) - 1):
            a, b, c = p[i - 1], p[i], p[i + 1]; k = min(bend, np.linalg.norm(a - b) * .48, np.linalg.norm(c - b) * .48); u, v = b + (a - b) / max(np.linalg.norm(a - b), 1e-9) * k, b + (c - b) / max(np.linalg.norm(c - b), 1e-9) * k
            for j in range(steps + 1): t = j / steps; path.append((1 - t) ** 2 * u + 2 * t * (1 - t) * b + t * t * v)
        path.append(p[-1]); q = np.array(path); m = len(q); side = None; P, N, U = [], [], []; a = 2 * np.pi * np.arange(n + 1) / n; run = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]
        for i in range(m):
            t = q[min(i + 1, m - 1)] - q[max(i - 1, 0)]; t /= max(np.linalg.norm(t), 1e-9)
            if side is None: side = np.cross(t, [0, 0, 1.] if abs(t[2]) < .9 else [1., 0, 0])
            side = side - t * (side @ t); side /= max(np.linalg.norm(side), 1e-9); up = np.cross(t, side); o = np.cos(a)[:, None] * side + np.sin(a)[:, None] * up; P.append(q[i] + o * r); N.append(o); U.append(np.c_[a * r, np.full(n + 1, run[i])])
        w = n + 1; j, i = np.meshgrid(np.arange(m - 1), np.arange(n), indexing='ij'); k = (j * w + i).ravel(); s.add(np.vstack(P), np.vstack(N), np.vstack([np.c_[k, k + 1, k + w + 1], np.c_[k, k + w + 1, k + w]]), np.vstack(U))
        if caps:
            for i, sg in ((0, -1), (m - 1, 1)): t = q[min(i + 1, m - 1)] - q[max(i - 1, 0)]; t = t / max(np.linalg.norm(t), 1e-9) * sg; c = P[i][:-1]; k = np.arange(1, n - 1); I = np.c_[np.zeros(n - 2, int), k, k + 1]; s.add(c, np.tile(t, (n, 1)), I if sg > 0 else I[:, ::-1])
        return s
    def run(s, prof, a, b, up=(0, 1, 0)):
        """A rolled section from a to b; the section's y looks along 'up'."""
        a, b = np.array(a, float), np.array(b, float); d = b - a; l = np.linalg.norm(d); z = d / l; x = np.cross(np.array(up, float), z); x /= np.linalg.norm(x); m = np.eye(4); m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = x, np.cross(z, x), z, a
        with s.at(m): return s.slab(prof, 0, l)
    def ball(s, x, y, z, r, n=14, sy=1.):
        with s.at(x, y, z): m = max(5, n // 2); return s.lathe([(r * math.sin(math.pi * i / m), -r * sy * math.cos(math.pi * i / m)) for i in range(m + 1)], n, smooth=80)
    def curve(s, f, nu, nv, two=False, body=False):
        """A surface from f(u, v), u and v from 0 to 1."""
        P = np.array([[f(i / nu, j / nv) for i in range(nu + 1)] for j in range(nv + 1)], float); du = np.gradient(P, axis=1); shut = np.abs(P[:, 0] - P[:, -1]).max() < 1e-6 and nu > 3; du[:, [0, -1]] = ((P[:, 1] - P[:, -2]) / 2)[:, None] if shut else du[:, [0, -1]]; dv = np.gradient(P, axis=0); N = np.cross(du, dv).reshape(-1, 3); w = nu + 1; j, i = np.meshgrid(np.arange(nv), np.arange(nu), indexing='ij'); k = (j * w + i).ravel(); I = np.vstack([np.c_[k, k + 1, k + w + 1], np.c_[k, k + w + 1, k + w]]); mid = P.reshape(-1, 3).mean(0)
        if body and ((P.reshape(-1, 3) - mid) * N).sum() < 0: N, I = -N, I[:, ::-1]          # a body's skin faces out whichever way it was written
        s.add(P.reshape(-1, 3), N, I)
        if two: s.add(P.reshape(-1, 3), -N, I[:, ::-1])
        return s
    # ---- glass, prints, letters
    def pane(s, x0, x1, y0, y1, z, tint='#9fb8bd', coat=.35):
        """Glass. 'coat' is how much of the street it throws back."""
        P = [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)]; return s.add(P, [(0, 0, 1.)] * 4, [(0, 1, 2), (0, 2, 3)], None, GLASS, np.tile([*hx(tint), 0.], (4, 1)), np.tile([.05, coat, 0, s.rng.random()], (4, 1)))
    def art(s, name, x, y, z, w, h=None, glow=1.6, crop=(0, 0, 1, 1), curve=0., surf=ART):
        """A print or a lit picture from the sheet, in the middle of (x, y). It lights what is round it."""
        info, small = sheet(); X, Y, W, H = info['cells'][name]; h = h or w * H * (crop[3] - crop[1]) / (W * (crop[2] - crop[0])); nu, nv = max(1, min(24, round(w / (.10 if curve else .28 if s.bend is not None else .45)))), max(1, min(24, round(h / .45))); u, v = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1)); u, v = u.ravel(), v.ravel(); a, b = crop[0] + (crop[2] - crop[0]) * u, crop[3] - (crop[3] - crop[1]) * v; px, py = X + a * W, Y + b * H
        uv = np.c_[px / info['size'][0], py / info['size'][1]]; c = small[np.clip((py / 16).astype(int), 0, small.shape[0] - 1), np.clip((px / 16).astype(int), 0, small.shape[1] - 1)]; w_ = nu + 1; j, i = np.meshgrid(np.arange(nv), np.arange(nu), indexing='ij'); k = (j * w_ + i).ravel(); I = np.vstack([np.c_[k, k + 1, k + w_ + 1], np.c_[k, k + w_ + 1, k + w_]]); xx = x + (u - .5) * w; P = np.c_[xx, y + (v - .5) * h, np.full(len(u), z)]; N = np.tile([0, 0, 1.], (len(u), 1))
        if curve: t = (u - .5) * w / curve; P[:, 0], P[:, 2] = x + np.sin(t) * curve, z + (np.cos(t) - 1) * curve; N = np.c_[np.sin(t), 0 * t, np.cos(t)]
        return s.add(P, N, I, uv, surf, np.c_[c, np.zeros(len(u))], np.tile([.35, 0, glow / GLOW, s.tone], (len(u), 1)))
    def letters(s, text, x, y, z, high, font='archivo-black-400', face='neon_white', can='iron', deep=.14, align='c', track=0., fit=0., back=None, fine=4, tubes=None):
        """Built-up letters: a metal can with a lit face let into it. 'high' is the height of a capital."""
        import mapbox_earcut as ec
        gs, cmap, em, cap = _glyphs(font); k = high / cap; adv = [gs[cmap[ord(c)]].width * k + track * high for c in text]; W = sum(adv) - track * high; q = min(1., fit / W) if fit else 1.; k *= q; adv = [a * q for a in adv]; W *= q; high *= q; X = x - {'l': 0, 'c': W / 2, 'r': W}[align]; lip = min(.016, high * .03)
        for ch, a in zip(text, adv):
            rings = _outline(gs, cmap[ord(ch)], fine)
            if rings:
                rings = [r * k + (X, y) for r in rings]; big = max(rings, key=lambda r: np.ptp(r[:, 0]) * np.ptp(r[:, 1])); sg = np.sign(np.sum(big[:, 0] * np.roll(big[:, 1], -1) - np.roll(big[:, 0], -1) * big[:, 1])); rings = [r if sg > 0 else r[::-1] for r in rings]
                def area(r): return np.sum(r[:, 0] * np.roll(r[:, 1], -1) - np.roll(r[:, 0], -1) * r[:, 1])
                outer = [r for r in rings if area(r) > 0]; inner = [r for r in rings if area(r) < 0]
                if tubes:
                    s.ink(face)
                    for r in rings: s.pipe([(*p, z + deep) for p in np.vstack([r, r[:1]])], tubes, 6, .01, 1, False)
                else:
                    s.ink(can); s.skirt(rings, z, z + deep); s.skirt(rings, z + deep - lip, z + deep, True); s.ink(face)
                    for o in outer:
                        lo, hi = o.min(0), o.max(0); hs = [r for r in inner if (r.min(0) >= lo - 1e-6).all() and (r.max(0) <= hi + 1e-6).all()]; v = np.vstack([o, *hs]); I = ec.triangulate_float64(v, np.cumsum([len(o), *[len(r) for r in hs]]).astype(np.uint32)).reshape(-1, 3).astype(int)
                        t = v[I]; A = (t[:, 1, 0] - t[:, 0, 0]) * (t[:, 2, 1] - t[:, 0, 1]) - (t[:, 2, 0] - t[:, 0, 0]) * (t[:, 1, 1] - t[:, 0, 1]); I[A < 0] = I[A < 0][:, ::-1]; s.add(np.c_[v, np.full(len(v), z + deep - lip)], np.tile([0, 0, 1.], (len(v), 1)), I)
                        if back: keep = s.c, s.pay, s.glow; s.ink(back); s.add(np.c_[v, np.full(len(v), z)], np.tile([0, 0, -1.], (len(v), 1)), I[:, ::-1]); s.c, s.pay, s.glow = keep
            X += a
        return W
    # ---- out
    def bake(s, spp=48, reach=5., street=STREET):
        """Light for every corner, from everything in the model that glows."""
        t0 = time.time(); tri, al, em, pts, raw, keep = [], [], [], [], [], []
        lin = lambda c: np.power(np.clip(c, 0, 1), 2.2)
        for i, (surf, P, N, UV, C, Y, I) in enumerate(s.parts):
            if surf in (GLASS, HOLO): continue
            tri.append(P[I].reshape(-1, 9)); c = lin(C[:, :3]); g = Y[:, 2:3] * GLOW; al.append((np.where(g > 0, .1, 1.) * c * (1 - .5 * Y[:, 1:2]))[I].mean(1)); em.append((c * g)[I].mean(1) * (s.power[i] if surf == SOLID else 1.7))
            if Y[0, 2] <= 0:
                n = len(P); first = np.zeros(n, int); r = I[::-1].reshape(-1); first[r] = np.repeat(np.arange(len(I))[::-1], 3); mid = P[I].mean(1)[first]; d = mid - P; l = np.linalg.norm(d, axis=1, keepdims=True); pts.append(np.c_[P + d * np.minimum(.12, .05 / np.maximum(l, 1e-6)) + N * .004, N]); raw.append(np.c_[P / .004, N * 12]); keep.append(i)
        for b in s.blockers: tri.append(np.asarray(b, float).reshape(-1, 9)); m = len(tri[-1]); al.append(np.full((m, 3), .12)); em.append(np.zeros((m, 3)))
        if s.ground: tri.append(np.array([[-60, 0, -60, -60, 0, 60, 60, 0, 60], [-60, 0, -60, 60, 0, 60, 60, 0, -60]], float)); al.append(np.full((2, 3), .06)); em.append(np.zeros((2, 3)))
        tri, al, em = [np.ascontiguousarray(np.vstack(q), np.float32) for q in (tri, al, em)]; q = np.ascontiguousarray(np.vstack(pts), np.float32); out = np.zeros((len(q), 4), np.float32); env = np.array(street, np.float32); _, one, back = np.unique(np.round(np.vstack(raw)).astype(np.int32), axis=0, return_index=True, return_inverse=True); back = back.ravel(); q = np.ascontiguousarray(q[one]); out = np.zeros((len(q), 4), np.float32); f = ctypes.c_void_p; lib = ctypes.CDLL(f'{WORK}/liblumen.so')
        lib.lumen(tri.ctypes.data_as(f), al.ctypes.data_as(f), em.ctypes.data_as(f), len(tri), q.ctypes.data_as(f), len(q), spp, ctypes.c_float(reach), env.ctypes.data_as(f), out.ctypes.data_as(f)); s.tri = (tri, al, em); s.light = {}; k = 0; E = []
        for i in keep: I = s.parts[i][6] + k; k += len(s.parts[i][1]); E.append(back[np.vstack([I[:, [0, 1]], I[:, [1, 2]], I[:, [2, 0]]])])
        e = np.unique(np.sort(np.vstack(E), axis=1), axis=0); e = e[e[:, 0] != e[:, 1]]; e = np.vstack([e, e[:, ::-1]]); v = np.sqrt(np.maximum(out, 0)); n = len(v)
        for _ in range(4):                   # what is left of the grain goes out along the mesh, never across a corner
            d = np.abs(v[e[:, 0], :3] - v[e[:, 1], :3]).max(1); w = np.exp(-(d / (.10 + .35 * v[e[:, 0], :3].max(1))) ** 2); W = 1 + np.bincount(e[:, 0], w, n); v = np.stack([(v[:, c] + np.bincount(e[:, 0], v[e[:, 1], c] * w, n)) / W for c in range(4)], 1)
        out = (v * v)[back]; k = 0
        for i in keep: n = len(s.parts[i][1]); s.light[i] = out[k:k + n]; k += n
        print(f'  light {len(tri)} tris {len(q)} corners {time.time() - t0:.0f} s'); return s
    def save(s, spp=48, reach=5.):
        s.bake(spp, reach); head = {'name': s.name, 'surfaces': []}; blob = b''
        for surf, title in ((SOLID, 'solid'), (GLASS, 'glass'), (ART, 'art'), (HOLO, 'holo')):
            g = [(i, p) for i, p in enumerate(s.parts) if p[0] == surf]
            if not g: continue
            off = np.cumsum([0] + [len(p[1]) for _, p in g]); P = np.vstack([p[1] for _, p in g]); N = np.vstack([p[2] for _, p in g]); U = np.vstack([p[3] for _, p in g]); C = np.vstack([p[4] for _, p in g]); Y = np.vstack([p[5] for _, p in g]); I = np.vstack([p[6] + o for (_, p), o in zip(g, off)])[:, ::-1]
            L = np.vstack([s.light.get(i, np.tile([0, 0, 0, 1.], (len(p[1]), 1))) for i, p in g]); arr = [P.astype('<f4'), N.astype('<f4'), U.astype('<f4'), C.astype('<f4'), np.minimum(L, 60).astype('<f2'), (np.clip(Y, 0, 1) * 255 + .5).astype('u1'), I.astype('<i4')]; head['surfaces'].append({'name': title, 'verts': len(P), 'tris': len(I)}); blob += b''.join(a.tobytes() for a in arr)
        h = json.dumps(head).encode(); h += b' ' * (-len(h) % 4); open(f'{WORK}/out/{s.name}.town', 'wb').write(np.array([len(h)], '<u4').tobytes() + h + blob); lo, hi = np.vstack([p[1] for p in s.parts]).min(0), np.vstack([p[1] for p in s.parts]).max(0)
        print(f"{s.name:14s} {' '.join(q['name'] + ' ' + str(q['tris']) for q in head['surfaces'])}  {np.round(lo, 1)} {np.round(hi, 1)}"); return s
