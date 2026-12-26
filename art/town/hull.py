"""The station's own way of building: pressure modules with rolled edges stacked on service bands, thick gasketed
ports, radiators, coolant lines, hatches with quarter-turn latches, projected signs. All to real size, all in metres."""
import math, random
from mason import *
from fittings import foliage, room, bolts, cable, conduit, shelves
def rr(x0, x1, y0, y1, r, n=6, seg=.28):
    """A rounded rectangle whose straight runs are divided, so that it can go round a corner."""
    r = min(r, (x1 - x0) * .499, (y1 - y0) * .499); o = []
    for cx, cy, a in ((x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180), (x1 - r, y0 + r, 270)): o += [(cx + r * math.cos(math.radians(a + 90 * i / n)), cy + r * math.sin(math.radians(a + 90 * i / n))) for i in range(n + 1)]
    out = []
    for p, q in zip(o, o[1:] + o[:1]): m = max(1, math.ceil(math.dist(p, q) / seg)); out += [(p[0] + (q[0] - p[0]) * k / m, p[1] + (q[1] - p[1]) * k / m) for k in range(m)]
    return [p for i, p in enumerate(out) if math.dist(p, out[i - 1]) > 1e-5]
def circ(x, y, r, n=36): return [(x + r * math.cos(2 * math.pi * i / n), y + r * math.sin(2 * math.pi * i / n)) for i in range(n)]
def glaze(b, poly, z, tint='#a9bcc0', coat=.30):
    import mapbox_earcut as ec
    v = np.array(poly, float); I = ec.triangulate_float64(v, np.array([len(v)], np.uint32)).reshape(-1, 3).astype(int); t = v[I]; a = (t[:, 1, 0] - t[:, 0, 0]) * (t[:, 2, 1] - t[:, 0, 1]) - (t[:, 2, 0] - t[:, 0, 0]) * (t[:, 1, 1] - t[:, 0, 1]); I[a < 0] = I[a < 0][:, ::-1]; n = len(v)
    b.add(np.c_[v, np.full(n, z)], np.tile([0, 0, 1.], (n, 1)), I, None, GLASS, np.tile([*hx(tint), 0.], (n, 1)), np.tile([.05, coat, 0, b.rng.random()], (n, 1)))
def port(b, x, y, w, h, r=None, trim='shell', seam='warm', deep=.24, coat=.25, tint='#a9bcc0', round_=False, screws=True):
    """An opening with a pane in it, middle and clear size: a stepped bezel, a gasket, the throat, a thread of light.
    Returns the hole the wall must leave."""
    r = min(w, h) * .32 if r is None else r; P = (lambda k: circ(x, y, w / 2 + k, 44)) if round_ else (lambda k: rr(x - w / 2 - k, x + w / 2 + k, y - h / 2 - k, y + h / 2 + k, r + k))
    b.ink(trim); b.slab(P(.17), .0, .055, [P(.02)]); b.slab(P(.10), .055, .085, [P(.02)]); b.ink('gasket'); b.skirt([P(.02)], -deep, .085, True); b.slab(P(.021), -.085, -.050, [P(-.035)]); glaze(b, P(-.03), -.065, tint, coat); b.ink(seam, 3.2); b.slab(P(.022), .040, .052, [P(.002)])
    if screws:
        q = P(.135); m = max(8, round((2 * w + 2 * h) / .34)); n = len(q); L = np.r_[0, np.cumsum([math.dist(q[i], q[(i + 1) % n]) for i in range(n)])]; bolts(b, [(np.interp(L[-1] * k / m, L, [*[p[0] for p in q], q[0][0]]), np.interp(L[-1] * k / m, L, [*[p[1] for p in q], q[0][1]]), .054) for k in range(m)], .011)
    return (x - w / 2, x + w / 2, y - h / 2, y + h / 2)
def pod(b, y0, h, holes, ink='pearl', roll=.26, gap=.24, back=.55):
    """One pressure module all the way round, inside 'with b.round(...)': a wall whose top and bottom edges roll in."""
    L = b.around; a, c = y0 + gap, y0 + h - gap; b.ink(ink); b.grid(-L / 2, L / 2, a + roll, c - roll, 0, holes); n = int(L / .34)
    b.curve(lambda u, v: (-L / 2 + L * u, c - roll + roll * math.sin(v * 1.5708), -roll + roll * math.cos(v * 1.5708)), n, 5); b.curve(lambda u, v: (-L / 2 + L * u, a + roll - roll * math.cos(v * 1.5708), -roll + roll * math.sin(v * 1.5708)), n, 5); b.floor(-L / 2, L / 2, -back, -roll, c, True); b.floor(-L / 2, L / 2, -back, -roll, a, False)
def along(b, y, z, r, ink, n=8): L = b.around; m = int(L / .45); b.ink(ink); b.pipe([(-L / 2 + L * i / m, y, z) for i in range(m + 1)], r, n, .001, 1, False)
def band(b, y, h=.48, deep=.52, seam='cyan', accent='orange', heavy=True):
    """What runs between two modules: the coolant main and its return, a cable harness, clamps, a line of light."""
    L = b.around; b.ink('graphite'); b.grid(-L / 2, L / 2, y - h / 2 - .02, y + h / 2 + .02, -deep); b.ink(seam, 3.4); b.block(-L / 2, L / 2, y + h / 2 - .035, y + h / 2 - .008, -.12, -.09, 0)
    along(b, y - .06, -.30, .085, 'coolant', 10); along(b, y + .10, -.36, .040, 'copper'); [along(b, y - .17 + k * .012, -.20 - k * .05, .020, 'rubber', 6) for k in range(3)]
    if heavy: along(b, y + .13, -.24, .026, 'galv')
    for i in range(int(L / 1.7)):
        x = -L / 2 + .5 + i * 1.7; b.ink('steel'); b.box(x, y, -.32, .05, h - .06, .40, .006); b.ink(accent)
        if i % 2: 
            with b.at(x + .5, y - .06, -.30, 0, 0, 90): b.lathe([(.088, 0), (.088, .10)], 12)
        b.ink('gunmetal'); b.box(x + .85, y - .06, -.30, .13, .22, .22, .03) if i % 3 == 0 else None
def hatch(b, x, y, w=.7, h=.9, ink='pearl', text=None, latch='orange'):
    b.ink('gasket'); b.slab(rr(x - w / 2 - .012, x + w / 2 + .012, y - h / 2 - .012, y + h / 2 + .012, .10), .0, .004); b.ink(ink); b.slab(rr(x - w / 2, x + w / 2, y - h / 2, y + h / 2, .09), .004, .022)
    for i in (-1, 1):
        for j in (-1, 1):
            with b.at(x + i * (w / 2 - .075), y + j * (h / 2 - .075), .022, 90): b.ink('steel'); b.lathe([(.030, 0), (.030, .006), (.024, .010), (0, .010)], 16); b.ink(latch); b.box(0, .013, 0, .044, .008, .010, .002, put(0, 0, 0, 0, 45 * i * j))
    b.ink('black'); b.slab(rr(x - .11, x + .11, y - .035, y + .035, .03), .020, .024); b.ink('steel'); b.pipe([(x - .085, y, .022), (x - .085, y, .045), (x + .085, y, .045), (x + .085, y, .022)], .008, 7, .015)
    if text: stencil(b, text, x, y + h * .22, .055)
def stencil(b, text, x, y, high=.09, ink='darkgrey', font='barlow-condensed-700', align='c', z=.022): b.letters(text, x, y, z, high, font, ink, ink, .0025, align, .05, fine=2)
def vent(b, x, y, w=.9, h=.5, ink='gunmetal'):
    b.ink('black'); b.slab(rr(x - w / 2, x + w / 2, y - h / 2, y + h / 2, .08), .001, .006); b.ink(ink); b.slab(rr(x - w / 2 - .04, x + w / 2 + .04, y - h / 2 - .04, y + h / 2 + .04, .11), .0, .045, [rr(x - w / 2, x + w / 2, y - h / 2, y + h / 2, .08)]); n = int(h / .055)
    for i in range(n): b.box(x, y - h / 2 + (i + .5) * h / n, .022, w - .02, .006, .044, 0, None)
def grab(b, x, y, w=.6, up=False, ink='orange'):
    b.ink(ink); q = [(x - w / 2, y, .0), (x - w / 2, y, .085), (x + w / 2, y, .085), (x + w / 2, y, .0)] if not up else [(x, y - w / 2, .0), (x, y - w / 2, .085), (x, y + w / 2, .085), (x, y + w / 2, .0)]; b.pipe(q, .014, 8, .03); b.ink('steel'); [b.box(*p[:2], .006, .055, .055, .012, .006) for p in (q[0], q[-1])]
def exchanger(b, x, y, z=0., l=1.0, r=.23, ink='shell', accent='cyan'):
    """A finned drum on two arms with its lines run back into the hull."""
    with b.at(x, y, z + r + .16):
        with b.at(-l / 2, 0, 0, 0, 0, -90):
            n = int((l - .30) / .034); b.ink('fin'); pr = []
            for i in range(n): q = .15 + i * .034; pr += [(r * .62, q), (r, q + .004), (r, q + .010), (r * .62, q + .014)]
            b.lathe(pr, 20, smooth=20); b.ink(ink); [b.lathe(p, 22, smooth=50) for p in ([(0, 0), (r * .55, .012), (r * .92, .05), (r * 1.04, .10), (r * 1.04, .15), (r * .6, .15)], [(r * .6, l - .15), (r * 1.04, l - .15), (r * 1.04, l - .10), (r * .92, l - .05), (r * .55, l - .012), (0, l)])]; b.ink(accent, 2.6); b.lathe([(r * 1.045, .118), (r * 1.045, .130)], 22)
        b.ink('gunmetal'); [b.box(q, 0, -(r + .16) / 2 - .06, .07, .10, r + .06, .01) for q in (-l * .36, l * .36)]; [b.box(q, 0, -(r + .16) + .01, .16, .24, .02, .006) for q in (-l * .36, l * .36)]; b.ink('coolant'); b.pipe([(l / 2 - .02, .0, .05), (l / 2 + .12, 0, .05), (l / 2 + .12, 0, -(r + .16))], .030, 8, .07); b.ink('copper'); b.pipe([(l / 2 - .02, -.07, 0), (l / 2 + .07, -.07, 0), (l / 2 + .07, -.07, -(r + .16))], .018, 7, .05)
def radiator(b, x, y, w, h, z=.02, ink='fin', pitch=.05):
    """Upright fins between two headers."""
    b.ink('graphite'); b.block(x - w / 2, x + w / 2, y, y + h, z, z + .02, 0); b.ink(ink); n = int(w / pitch); [b.block(x - w / 2 + (i + .5) * w / n - .004, x - w / 2 + (i + .5) * w / n + .004, y + .10, y + h - .10, z + .02, z + .16, 0) for i in range(n)]; b.ink('shell'); [b.pipe([(x - w / 2 - .05, q, z + .09), (x + w / 2 + .05, q, z + .09)], .06, 12) for q in (y + .06, y + h - .06)]; b.ink('orange'); 
    for q in (y + .06, y + h - .06):
        with b.at(x + w / 2 - .10, q, z + .09, 0, 0, 90): b.lathe([(.062, 0), (.062, .05)], 12)
def rib(b, x, y0, y1, out=.34, w=.14, ink='shell', holes=True, foot=.0):
    """A frame standing off the hull, lightened with holes, with a thread of light in its edge."""
    with b.at(x, 0, 0, 0, 90):              # frame x is now inward (-z of the wall), so outward is -x
        n = max(2, int((y1 - y0) / .5)); o = [(-out - foot * (1 - i / n) ** 3, y0 + (y1 - y0) * i / n) for i in range(n + 1)]; b.ink(ink); m = int((y1 - y0) / .62); b.slab(o + [(0.02, y1), (0.02, y0)], -w / 2, w / 2, [circ(-out * .50, y0 + .42 + i * .62, out * .26, 14) for i in range(m) if y0 + .42 + i * .62 < y1 - .3] if holes else ()); b.ink('cyan', 2.6); [b.block(min(p[0], q[0]) - .003, min(p[0], q[0]) + .004, p[1], q[1], -.012, .012, 0) for p, q in zip(o, o[1:])] if foot == 0 else None
def wing(b, x0, x1, y, z0, z1, ink='shell', lamp='warm', thick=.17, tip=.6, lamps=None, rise=.10):
    """A canopy: one smooth leaf, thin at its lip and ends, with a long light let into its underside."""
    W, D = x1 - x0, z1 - z0; e = lambda u: min(1., math.sin(math.pi * min(max(u, .0), 1.)) ** .5 * 1.6 + .02) if tip else 1.
    def s(u, v, k): c = 1 - (1 - e(u)) * .55; t = thick * e(u) * (4 * v * (1 - v)) ** .5 * (1 - .45 * v); return (x0 + W * u, y + rise * v * v + (t * .72 if k > 0 else -t * .28), z0 + D * c * v)
    b.ink(ink); b.curve(lambda u, v: s(u, 1 - v, 1), max(12, int(W / .35)), 12); b.curve(lambda u, v: s(u, v, -1), max(12, int(W / .35)), 12); n = lamps or max(2, round(W / 1.9)); b.ink(lamp, 6.)
    for i in range(n):
        q, l = x0 + W * (i + .5) / n, W / n * .36; v = .55; yy = s((q - x0) / W, v, -1)[1]; T = put(q, yy - .003, z0 + D * v, 90)
        with b.at(T): b.slab(rr(-l, l, -.035, .035, .034), -.002, .006)
def orb(b, x, y, z, r=.17, lamp='warm', glow=3.2, collar='brass'):
    b.ink(lamp, glow); b.ball(x, y, z, r, 20); b.ink(collar)
    with b.at(x, y, z, 14, 0, 8): b.lathe([(r * 1.28, -.012), (r * 1.34, 0), (r * 1.28, .012), (r * 1.22, 0), (r * 1.28, -.012)], 30, smooth=80)
def stand_letters(b, text, x, y, z, high, font, face, w=99, can='shell_dark', deep=.12, align='c'):
    """Letters standing on a lit rail."""
    W = b.letters(text, x, y + .10, z, high, font, face, can, deep, align, .02, fit=w); x0 = x - {'l': 0, 'c': W / 2, 'r': W}[align]; b.ink('shell_dark'); b.block(x0 - .15, x0 + W + .15, y, y + .05, z + deep * .1, z + deep * .9, .015); b.ink(face, 3.); b.block(x0 - .12, x0 + W + .12, y + .05, y + .058, z + deep * .35, z + deep * .65, 0); b.ink('steel'); [b.rod((q, y + .05, z + deep / 2), (q, y + .12, z + deep / 2), .012, n=6) for q in np.arange(x0 + .1, x0 + W, .45)]; return W
def holo(b, name, x, y, z, w, glow=1.5, crop=(0, 0, 1, 1), rail=True, feet=0.):
    """A projected sign over its rail; y is the foot of the picture."""
    X, Y, W, H = sheet()[0]['cells'][name]; h = w * H * (crop[3] - crop[1]) / (W * (crop[2] - crop[0])); b.art(name, x, y + h / 2, z, w, h, glow, crop, surf=HOLO)
    if rail:
        b.ink('shell_dark'); T = b.T; b.T = T @ put(x - w * .42, y - .16, z, 0, 0, -90); b.lathe([(0, 0), (.05, .02), (.075, .08), (.075, w * .84 - .08), (.05, w * .84 - .02), (0, w * .84)], 16, smooth=40); b.T = T; b.ink('cyan', 5.); b.block(x - w * .37, x + w * .37, y - .092, y - .083, z - .018, z + .018, 0); b.ink('steel'); [b.box(x + q * w * .36, y - .16, z, .05, .19, .19, .02) for q in (-1, 1)]
        if feet: b.ink('gunmetal'); [b.pipe([(x + q * w * .36, y - .20, z), (x + q * w * .36, y - .20 - feet, z), (x + q * w * .36, y - .22 - feet, z - .5)], .03, 8, .15) for q in (-1, 1)]
    return h
def screen(b, name, x, y, z, w, h=None, glow=1.7, r=.16, rim='shell_dark', crop=(0, 0, 1, 1), stand=.10):
    """A display skin: no lattice, just a thin rounded frame a hand off the wall."""
    X, Y, W, H = sheet()[0]['cells'][name]; h = h or w * H * (crop[3] - crop[1]) / (W * (crop[2] - crop[0])); b.ink('graphite'); b.slab(rr(x - w / 2 + .1, x + w / 2 - .1, y - h / 2 + .1, y + h / 2 - .1, .1), z, z + stand); b.ink(rim); b.slab(rr(x - w / 2 - .06, x + w / 2 + .06, y - h / 2 - .06, y + h / 2 + .06, r + .06), z + stand, z + stand + .03); b.art(name, x, y, z + stand + .034, w, h, glow, crop); b.slab(rr(x - w / 2 - .06, x + w / 2 + .06, y - h / 2 - .06, y + h / 2 + .06, r + .06), z + stand + .03, z + stand + .055, [rr(x - w / 2 + .01, x + w / 2 - .01, y - h / 2 + .01, y + h / 2 - .01, r)])
def finsign(b, names, x, y0, z, w=1.7, pitch=None, glow=1.7, ink='shell', seam='cyan'):
    """A blade out from the wall, thick at the root and fine at the lip, with the tenants' names let into both faces."""
    X, Y, W, H = sheet()[0]['cells'][names[0]]; h = pitch or w * H / W; n = len(names); top = y0 + n * h; t = .17; E = .34
    poly = [(-t * .5, .0), (t * .5, .0), (t * .62, E * .8), (t * .60, E + w * .7), (t * .40, E + w + .14), (.012, E + w + .30), (-.012, E + w + .30), (-t * .40, E + w + .14), (-t * .60, E + w * .7), (-t * .62, E * .8)]
    with b.at(put(x, y0 - .22, z, 90) @ np.diag([1, 1, -1, 1.])): b.ink(ink); b.slab(poly, 0, top - y0 + .44)
    b.ink(seam, 3.6); b.block(x - .011, x + .011, y0 - .16, top + .16, z + E + w + .298, z + E + w + .308, 0)
    for s in (-1, 1):
        with b.at(x + s * (t * .62 + .003), (y0 + top) / 2, z + E + w / 2 + .02, 0, 90 * s):
            b.ink('gasket'); b.slab(rr(-w / 2 - .03, w / 2 + .03, -(top - y0) / 2 - .03, (top - y0) / 2 + .03, .08), 0, .006)
            for i, m in enumerate(names): b.art(m, 0, y0 + (i + .5) * h - (y0 + top) / 2, .009, w, h - .012, glow)
    b.ink('gunmetal'); [b.box(x, q, z + .02, .34, .26, .05, .02) for q in (y0 + .2, top - .2)]; bolts(b, [(x + q, w_ + e, z + .045) for q in (-.12, .12) for w_ in (y0 + .2, top - .2) for e in (-.08, .08)], .014); cable(b, (x + .13, y0 + .05, z + .05), (x + .10, y0 - .1, z + .36), .08, .014)
# ---------------------------------------------------------------- what stands on a roof
def radome(b, x, z, y, r=1.1, ink='shell'):
    with b.at(x, y, z): b.ink('graphite'); b.lathe([(r * .92, 0), (r * .92, .30), (r * 1.02, .34), (r * 1.02, .42), (r * .97, .44)], 30); b.ink(ink); b.lathe([(r * .97 * math.cos(i * math.pi / 20), .44 + r * .97 * math.sin(i * math.pi / 20)) for i in range(11)], 30, smooth=80); b.ink('cyan', 2.6); b.lathe([(r * 1.022, .37), (r * 1.022, .39)], 30); b.ink('grey'); [b.lathe([(r * .972 * math.cos(q), .44 + r * .972 * math.sin(q) - .006), (r * .972 * math.cos(q) + .003, .44 + r * .972 * math.sin(q) + .006)], 30) for q in (.45, .95)]
def sphere_tank(b, x, z, y, r=.95, skin='foil', bandc='shell'):
    with b.at(x, y, z):
        b.ink('gunmetal'); [b.rod((math.cos(a) * r * 1.02, 0, math.sin(a) * r * 1.02), (math.cos(a) * r * .72, r * .92, math.sin(a) * r * .72), .05, n=8) for a in np.arange(.4, 6.6, 1.0472)]; b.ink(skin); b.ball(0, r * 1.3, 0, r, 30); b.ink(bandc); b.lathe([(r * 1.01, r * 1.3 - .09), (r * 1.035, r * 1.3 - .05), (r * 1.035, r * 1.3 + .05), (r * 1.01, r * 1.3 + .09)], 32); b.lathe([(.26, r * 2.27), (.26, r * 2.40), (.18, r * 2.46), (0, r * 2.46)], 18); b.ink('coolant'); b.pipe([(0, r * 2.44, 0), (0, r * 2.62, 0), (r * 1.25, r * 2.62, 0), (r * 1.25, .0, 0)], .045, 9, .2); b.ink('orange'); b.ball(r * 1.25, r * 1.3, 0, .085, 10)
def radwing(b, x, z, y, n=4, w=1.5, h=2.6, turn=0.):
    """Roof radiators: panels folded out from a hinge line on a short boom."""
    with b.at(x, y, z, 0, turn):
        b.ink('gunmetal'); b.box(0, .12, 0, 1.1, .24, .6, .03); b.rod((0, .2, 0), (0, .9, 0), .09, n=12); b.pipe([(-n * w / 2, .95, 0), (n * w / 2, .95, 0)], .07, 12)
        for i in range(n):
            c = -n * w / 2 + (i + .5) * w; T = put(c, .95, 0, 14 if i % 2 else -14); K = b.T; b.T = K @ T; b.ink('shell'); b.slab(rr(-w / 2 + .05, w / 2 - .05, .10, h, .07), -.022, .022); b.ink('graphite'); [b.block(-w / 2 + .10, w / 2 - .10, .20 + j * .115, .29 + j * .115, s * .024 - .004, s * .024 + .004, 0) for j in range(int((h - .3) / .115)) for s in (-1, 1)]; b.ink('copper'); b.pipe([(-w / 2 + .09, .12, .03), (-w / 2 + .09, h - .05, .03), (w / 2 - .09, h - .05, .03), (w / 2 - .09, .12, .03)], .014, 6, .06); b.T = K
def array(b, x, z, y, s=1.6, tilt=-38, turn=0.):
    with b.at(x, y, z, 0, turn): b.ink('graphite'); b.lathe([(.42, 0), (.42, .06), (.20, .14), (.16, .9), (0, .9)], 20); b.ink('gunmetal'); [b.box(q, 1.05, 0, .06, .5, .26, .02) for q in (-.24, .24)]; K = b.T; b.T = K @ put(0, 1.2, 0, tilt); P = [(s * math.cos(a), s * math.sin(a)) for a in np.arange(0, 6.28, math.pi / 3)]; b.ink('shell'); b.slab([(p * 1.05, q * 1.05) for p, q in P], -.09, .02); b.ink('hexes_dark'); b.slab([(p * .97, q * .97) for p, q in P], .02, .05); b.ink('cyan', 2.2); [b.rod((*[c * 1.0 for c in p], .03), (*[c * 1.0 for c in q], .03), .008, n=5) for p, q in zip(P, P[1:] + P[:1])]; b.T = K
def drone(b, x, y, z, turn=0., cargo='orange'):
    with b.at(x, y, z, 0, turn):
        b.ink('shell'); b.ball(0, .20, 0, .30, 20, .45); b.ink('gasket'); b.ball(0, .235, .16, .16, 14, .5); b.ink('cyan', 4.); b.box(0, .20, .295, .12, .016, .02, .004)
        for q in (-1, 1):
            for w in (-1, 1):
                b.ink('shell_dark'); b.pipe([(q * .2, .20, w * .16), (q * .42, .24, w * .34)], .028, 8); K = b.T; b.T = K @ put(q * .52, .22, w * .42); b.ink('shell'); b.lathe([(.20, 0), (.225, .02), (.225, .07), (.20, .09), (.19, .045), (.20, 0)], 24, smooth=60); b.ink('gunmetal'); b.lathe([(0, .03), (.04, .03), (.04, .06), (0, .07)], 10); [b.box(math.cos(a) * .10, .045, math.sin(a) * .10, .17, .006, .035, 0, None) for a in (0.4,)]; b.T = K
        b.ink('gunmetal'); [b.pipe([(q * .15, .12, -.18), (q * .24, .0, -.22), (q * .24, .0, .22), (q * .15, .12, .18)], .012, 6, .05) for q in (-1, 1)]; b.ink(cargo); b.box(0, .06, 0, .34, .14, .28, .03)
def pad(b, x, z, y, r=1.5, craft=True):
    with b.at(x, y, z): b.ink('graphite'); b.lathe([(r, 0), (r, .16), (r - .08, .20), (0, .20)], 36); b.ink('neon_white', 2.6); b.lathe([(r - .22, .204), (r - .26, .204)], 36); b.lathe([(r * .42, .204), (r * .40, .204)], 30); b.ink('orange', 3.); [b.box(math.cos(a) * (r - .04), .19, math.sin(a) * (r - .04), .06, .05, .06, .01) for a in np.arange(0, 6.2, .7854)]
    if craft: drone(b, x, y + .22, z, b.rng.uniform(0, 360), b.rng.choice(['orange', 'teal', 'foil']))
def arm(b, x, z, y, ink='orange', turn=0.):
    """A two-link handler with its jaw parked."""
    with b.at(x, y, z, 0, turn):
        def joint(p, r=.17): K = b.T; b.T = K @ put(p[0] - r * 1.1, p[1], p[2], 0, 0, -90); b.ink('shell_dark'); b.lathe([(0, 0), (r * .8, 0), (r, .03), (r, r * 2.2 - .03), (r * .8, r * 2.2), (0, r * 2.2)], 20); b.ink('cyan', 2.); b.lathe([(r * .5, -.002), (r * .42, -.002)][::-1], 18); b.T = K
        b.ink('graphite'); b.lathe([(.42, 0), (.42, .10), (.30, .20), (.26, .55), (0, .55)], 24); A, B, C, D = (0, .75, 0), (0, 2.5, -.7), (0, 2.9, 1.5), (0, 2.1, 1.9)
        for p, q, r0, r1 in ((A, B, .15, .11), (B, C, .11, .08), (C, D, .07, .06)): b.ink(ink); b.rod(p, q, r0, r1, 14); b.ink('rubber'); cable(b, (p[0] + .16, p[1], p[2]), (q[0] + .13, q[1], q[2]), .12, .016)
        [joint(p, r) for p, r in ((A, .20), (B, .17), (C, .13))]; b.ink('steel'); b.box(0, 2.0, 1.95, .26, .10, .16, .02); [b.box(q, 1.84, 1.98, .04, .26, .10, .01) for q in (-.11, .11)]
def spire(b, x, z, y, h=5.):
    b.ink('shell_dark'); b.rod((x, y, z), (x, y + h * .6, z), .07, .04, 10); b.rod((x, y + h * .6, z), (x, y + h, z), .03, .012, 8); b.ink('shell')
    for k, q in enumerate((.42, .58, .72)):
        with b.at(x, y + h * q, z): b.lathe([(.10, 0), (.26 - k * .05, .03), (.26 - k * .05, .06), (.10, .10)], 18)
    b.ink('neon_red', 6.); b.ball(x, y + h + .04, z, .05, 8)
def roofdeck(b, w, d, R, y, ink='graphite', lip='shell', seam='cyan'):
    """A walkable top with a rolled lip, plates and a line of light round it."""
    P = [(p[0], -p[1]) for p in rr(-w / 2, w / 2, 0, d, R, 8, .6)]
    with b.at(0, y, 0, -90): b.ink(ink); b.slab([(x, -z) for x, z in P], -.06, .0)
    with b.round(w, d, R): L = b.around; b.ink(lip); n = int(L / .4); b.curve(lambda u, v: (-L / 2 + L * u, y - .02 + .34 * math.sin(math.pi * v * .5) if v < .999 else y + .32, .04 - .16 * v * v), n, 5, True); b.ink(seam, 2.8); b.block(-L / 2, L / 2, y - .10, y - .075, .0, .02, 0)
def core(b, w, d, y0, y1, front=4.4, side=2.1): b.ink('black'); b.block(-w / 2 + side, w / 2 - side, y0, y1, -d + side, -front, 0)
def rooms(b, x0, x1, y0, h, kind, seed, deep=4.0, lamp=None): room(b, x0, x1, y0 + .26, y0 + h - .28, -.26, -deep, kind, seed, lamp=lamp)
