"""Line 3: the capsules that run on the beams, the platforms with their petal roofs and stairs, and the names on them.
Car frame: x the way it runs, y 0 at the floor, doors that open on -z. Platform frame: x along it, z 0 at the edge,
the street toward -z, y 0 at the street. Both are the sizes relay_transit.gd and its colliders were built to."""
import sys
from mason import *
from fittings import *
from hull import *
from street import sweep, oval, tube, ring
CAR, HALF, DECK, WIDE = 17.6, 38., 12.75, 4.4
W0 = 1.50
BAND = (.80, 2.08)                       # the ribbon of dark glass that runs from nose to tail
def loft(b, x0, x1, prof, seg=.6, tip=.12, axis=0.):
    """A moulded bar along x: a closed outline (z, y) that closes softly at both ends."""
    c = np.mean(prof, axis=0); q = prof + prof[:1]; m = len(prof); L = x1 - x0; xs = [0, tip * .06, tip * .3, tip * .65, tip]; n = max(1, round((L - 2 * tip) / seg)); xs = xs + [tip + (L - 2 * tip) * i / n for i in range(1, n)] + [L - v for v in xs[::-1]]
    k = lambda x: (lambda t: .02 + .98 * math.sqrt(max(0., 1 - (1 - t) ** 2)))(min(1., min(x, L - x) / tip)); f = lambda u, v: (lambda p, x: (x0 + x, c[1] + (p[1] - c[1]) * k(x), c[0] + (p[0] - c[0]) * k(x)))(q[int(round(u * m))], xs[int(round(v * (len(xs) - 1)))]); b.curve(f, m, len(xs) - 1, body=True)
def smooth(pts, n=6):
    """The same line without corners."""
    p = np.array(pts, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; g = np.gradient(p, t, axis=0); o = []
    for i in range(len(p) - 1):
        h = t[i + 1] - t[i]
        for j in range(n + (i == len(p) - 2)): s = j / n; o.append(tuple((1 + 2 * s) * (1 - s) ** 2 * p[i] + s * (1 - s) ** 2 * h * g[i] + s * s * (3 - 2 * s) * p[i + 1] + s * s * (s - 1) * h * g[i + 1]))
    return o
def skin(b, pts, x0, x1, ink, step=.8, two=False, glow=None):
    """A sheet: the line (z, y) drawn out along x. It faces the left of the way the line is written."""
    b.ink(ink, glow) if glow else b.ink(ink); n = len(pts) - 1; b.curve(lambda u, v: (x0 + (x1 - x0) * u, pts[int(round(v * n))][1], pts[int(round(v * n))][0]), max(1, round((x1 - x0) / step)), n, two)
def seats(b, x0, x1, z, ry):
    """Shells moulded in one run, a pad in each, their light under the lip."""
    with b.at(0, 0, z, 0, ry):
        if ry: x0, x1 = -x1, -x0
        n = max(1, round((x1 - x0) / .56)); p = (x1 - x0) / n; b.ink('shell'); loft(b, x0, x1, [(.0, .30), (.30, .30), (.48, .36), (.54, .42), (.50, .455), (.30, .44), (.15, .46), (.10, .60), (.07, .92), (.035, .98), (.0, .97)], .5, .10); b.ink('amber', 2.6); b.block(x0 + .1, x1 - .1, .292, .300, .10, .13, 0)
        for i in range(n):
            c = x0 + (i + .5) * p; b.ink('seat_rust' if i % 5 == 2 else 'seat_blue'); prof = smooth([(.49, .462), (.32, .458), (.17, .475), (.125, .60), (.085, .90)], 3); w = p / 2 - .035
            b.curve(lambda u, v, c=c: (lambda q, e: (c + (u - .5) * 2 * w, q[1] + .022 * e * (1 if v < .5 else .2), q[0] + .024 * e))(prof[int(round(v * (len(prof) - 1)))], math.sin(math.pi * u) ** .5 * math.sin(math.pi * min(1, .1 + v * .9)) ** .5), 6, len(prof) - 1)
def leaf(b, x, z):
    """Half a door: a pressed pearl sheet, one tall soft-cornered light in it, a thread down the closing edge."""
    P = rr(x - .27, x + .27, .55, 1.92, .13); b.ink('shell_dark'); b.slab(rr(x - .405, x + .405, .0, 2.09, .03), z - .018, z + .018, [P]); b.ink('gasket'); [b.slab(rr(x - .295, x + .295, .525, 1.945, .15), z + q, z + q + .006, [rr(x - .26, x + .26, .56, 1.91, .12)]) for q in (.018, -.024)]; glaze(b, P, z, '#a8c0c4', .3)
    with b.at(0, 0, 0, 0, 180): glaze(b, rr(-x - .27, -x + .27, .55, 1.92, .13), -z, '#a8c0c4', .15)
    b.ink('steel'); b.block(x - .30, x + .30, .10, .42, z + .018, z + .021, .002)
def side(b, a, c, doors, win, flip, leaves):
    """One flank, from inside and out."""
    m = put(0, 0, -W0, 0, 180) if flip else put(0, 0, W0); X = (lambda x: -x) if flip else (lambda x: x); lo, hi = sorted((X(a), X(c))); D = sorted(X(d) for d in doors); y0, y1 = BAND
    with b.at(m):
        hs = [(d - .82, d + .82, -.02, 2.10) for d in D] + [tuple(sorted((X(l), X(r)))) + (y0 + .10, y1 - .06) for l, r in win]
        b.ink('shell'); b.grid(lo, hi, -.34, 2.34, 0, hs, .55)
        with b.at(0, 0, -.16, 0, 180): b.ink('shell_warm'); b.grid(-hi, -lo, 0, 2.3, 0, [(-r, -l, p, q) for l, r, p, q in hs], .5)
        for l, r, p, q in hs: b.ink('shell_dark'); b.reveal(l, r, p, q, 0, -.16, .5)
        cuts = [lo] + [q for d in D for q in (d - .90, d + .90)] + [hi]
        for i in range(0, len(cuts), 2):        # the ribbon, with its lights cut out of one dark sheet
            l, r = cuts[i], cuts[i + 1]; in_ = [h for h in hs[len(D):] if l < (h[0] + h[1]) / 2 < r]; H = [rr(h[0] + .05, h[1] - .05, h[2] + .04, h[3] - .04, .16) for h in in_]; b.ink('gasket'); b.slab(rr(l + .004, r - .004, y0 - .012, y1 + .012, .18), .0, .004, H); b.ink('black', rough=.10); b.slab(rr(l + .015, r - .015, y0, y1, .17), .004, .014, H)
            b.ink('cyan', 3.); b.block(l + .10, r - .10, .690, .702, -.01, .004, 0); b.ink('darkgrey'); [b.block(l + .02, r - .02, q - .003, q + .003, -.01, .0015, 0) for q in (.05, 2.20)]
        for l, r, p, q in hs[len(D):]: glaze(b, rr(l + .03, r - .03, p + .02, q - .02, .16), -.02, '#a8c0c4', .30)
        for d in D:                             # doorway: a rounded frame, a lit threshold, its name in light on the inside
            P = rr(d - .875, d + .875, -.07, 2.17, .13); b.ink('orange'); b.slab(P, -.02, .020, [rr(d - .815, d + .815, -.015, 2.095, .035)]); b.ink('neon_white', 2.6); b.block(d - .62, d + .62, 2.120, 2.134, .018, .023, .002); b.ink('gunmetal'); b.block(d - .80, d + .80, -.02, -.012, -.30, -.0, 0); b.ink('cyan', 3.); b.block(d - .74, d + .74, -.012, -.006, -.09, -.07, 0)
            with b.at(d, 2.24, -.165, 0, 180): b.ink('shell_dark'); b.slab(rr(-.62, .62, -.10, .10, .09), 0, .024); b.art('led_wait', 0, 0, .026, .80, .16, 2.2, (0, .0, 1, .62))
            if leaves: leaf(b, d - .41, -.075); leaf(b, d + .41, -.075)
def car(name, lead):
    b = Mason(name, ground=False); hx = CAR / 2 - .15; a, c = -hx + (2.6 if lead < 0 else 0), hx - (2.6 if lead > 0 else 0); mid, L = (a + c) / 2, c - a; doors = [mid - L * .24, mid + L * .24]
    win = [(doors[0] + 1.15, mid - .06), (mid + .06, doors[1] - 1.15)] + [(a + .35, doors[0] - 1.15), (doors[1] + 1.15, c - .35)]
    side(b, a, c, doors, win, False, True); side(b, a, c, doors, win, True, False)
    # over and under: one shell, rolled at the shoulder and tucked in below
    top = smooth([(1.50, 2.34), (1.44, 2.62), (1.22, 2.86), (.80, 3.00), (.38, 3.05), (0, 3.06)], 3); full = top + [(-z, y) for z, y in top[::-1][1:]]; sk = smooth([(.92, -1.02), (1.24, -.94), (1.43, -.70), (1.50, -.34)], 3)
    skin(b, full, a, c, 'shell'); skin(b, sk, a, c, 'shell'); skin(b, [(-z, y) for z, y in sk[::-1]], a, c, 'shell'); b.ink('gasket'); [b.block(a, c, 2.335, 2.345, s * W0 - .010, s * W0 + .002, 0) for s in (-1, 1)]; b.ink('graphite'); b.floor(a, c, -.95, .95, -1.0, False, .8)
    for x in np.arange(a + 1.2, c - .6, 2.3): b.ink('gasket'); [b.pipe([(x, q, s * (z + .001)) for z, q in sk], .005, 5, .001, 1) for s in (-1, 1)]
    for x in (a + 2.2, c - 2.2):          # the shoes that ride the beam
        b.ink('gunmetal'); loft(b, x - 1.25, x + 1.25, rr(-.62, .62, -1.26, -.96, .12, 3, 9), .6, .2)
        for s in (-1, 1): b.ink('shell_dark'); loft(b, x - 1.15, x + 1.15, [(s * 1.0 + z, y) for z, y in rr(-.13, .13, -1.46, -.98, .10, 4, 9)], .6, .25); b.ink('cyan', 3.); b.block(x - .85, x + .85, -1.30, -1.275, s * 1.131 - .004, s * 1.131 + .004, 0); b.ink('copper'); [b.box(x + q, -1.18, s * 1.13, .10, .12, .02, .02) for q in (-.6, -.3, 0, .3, .6)]
    for x in (mid - L * .27, mid + L * .27):              # what cools it, faired into the roof
        b.ink('shell'); loft(b, x - 1.9, x + 1.9, smooth([(-.86, 2.93), (-.62, 3.12), (0, 3.22), (.62, 3.12), (.86, 2.93)], 3), .5, 1.0); b.ink('fin'); [b.box(x - .9 + i * .075, 3.222, 0, .012, .03, .72, 0, None) for i in range(25)]; b.ink('gasket'); b.box(x, 3.205, 0, 2.0, .02, .80, .008)
    b.ink('cyan', 2.4); b.block(a + .1, c - .1, 3.058, 3.066, -.012, .012, 0)
    # inside
    b.ink('shell_dark', rough=.30); b.floor(a, c, -1.34, 1.34, .012, True, .45); b.ink('amber', 1.6); [b.block(a + .05, c - .05, .012, .016, s * 1.30 - .008, s * 1.30 + .008, 0) for s in (-1, 1)]
    vault = smooth([(-1.34, 2.28), (-1.20, 2.50), (-.72, 2.64), (0, 2.68), (.72, 2.64), (1.20, 2.50), (1.34, 2.28)], 3); skin(b, vault, a, c, 'shell_warm', .5)
    for x in np.arange(a + .75, c - .3, 1.45):                                        # arches of light
        if min(abs(x - d) for d in doors) < .3: x += .4
        b.ink('day', 4.2); b.curve(lambda u, v, x=x: (x - .035 + .07 * u, vault[int(round(v * (len(vault) - 1)))][1] - .022, vault[int(round(v * (len(vault) - 1)))][0] * .986), 1, len(vault) - 1); b.ink('shell'); [b.curve(lambda u, v, x=x, s=s: (x + s * .050 - .012 + .024 * u, vault[int(round(v * (len(vault) - 1)))][1] - .026, vault[int(round(v * (len(vault) - 1)))][0] * .983), 1, len(vault) - 1) for s in (-1, 1)]
    for l, r in win: seats(b, l + .05, r - .05, -(W0 - .16), 0); seats(b, l + .05, r - .05, W0 - .16, 180)
    for l, r in win[2:] + [(win[0][0], win[1][1])]:           # one poured rail either side and slim posts to hold
        for s in (-1, 1): b.ink('bright'); b.pipe([(l - .15, 2.30, s * 1.18), (l + .05, 2.02, s * .86), (r - .05, 2.02, s * .86), (r + .15, 2.30, s * 1.18)], .017, 8, .12, 3)
    for d in doors:
        for s in (-1, 1): b.ink('bright'); b.rod((d, .012, s * .42), (d, 2.655, s * .42), .017, n=10, caps=False); b.ink('cyan', 2.4); b.rod((d, 1.30, s * .42), (d, 1.325, s * .42), .0185, n=10, caps=False); b.ink('shell'); [b.rod((d, q, s * .42), (d, q + .05 * w, s * .42), .05, .018, 14) for q, w in ((.012, 1), (2.655, -1))]
    for k, (l, r) in enumerate(win):         # the line itself, projected along the cove
        for s in (0, 180):
            w = min(1.7, r - l - .1)
            with b.at((l + r) / 2, 2.19, (W0 - .16) * (1 if s else -1) + (-.02 if s else .02), 0, s): T = b.T; b.T = T @ put(0, 0, 0, 12); b.ink('shell_dark'); b.slab(rr(-w / 2 - .03, w / 2 + .03, -.105, .105, .09), -.012, .0); b.art('line_map' if k % 2 == 0 else ['colonies', 'kessari_tea'][k // 2], 0, 0, .002, w, .17, 1.2, (0, 0, 1, 1) if k % 2 == 0 else (0, .36, 1, .56)); b.T = T
    for x, s in ((a, 1), (c, -1)):              # the walk through to the next car
        with b.at(x, 0, 0, 0, 90 * s): b.ink('shell_warm'); b.grid(-1.36, 1.36, 0, 2.64, .012, [(-.52, .52, 0, 2.06)]); b.ink('shell'); b.slab(rr(-.60, .60, -.2, 2.14, .30), .012, .05, [rr(-.50, .50, -.1, 2.04, .24)]); b.ink('amber', 2.6); b.slab(rr(-.612, .612, -.2, 2.152, .31), .010, .016, [rr(-.59, .59, -.1, 2.13, .29)]); b.ink('shell_dark'); b.slab(rr(-.54, .54, -.1, 2.08, .26), -.06, -.02); glaze(b, rr(-.34, .34, .7, 1.85, .2), -.015, '#a8c0c4', .3)
        with b.at(x, 0, 0, 0, -90 * s): b.ink('graphite'); b.grid(-1.42, 1.42, -.9, 2.70, .0, [(-.55, .55, 0, 2.1)]); b.ink('gasket'); [b.slab(rr(-.70 + q * .02, .70 - q * .02, -.14, 2.26, .26), q * .07, q * .07 + .035, [rr(-.54, .54, .0, 2.10, .20)]) for q in range(3)]
    if lead:
        x0 = c if lead > 0 else a; sec = sk + [(1.505, .1), (1.51, .6), (1.51, 1.1), (1.51, 1.6), (1.505, 2.1)] + top; sec = [(0, -1.02)] + sec; ringp = sec + [(-z, y) for z, y in sec[::-1][1:-1]] + [sec[0]]; cy = .62; R = np.array(ringp); seg = np.r_[0, np.cumsum(np.hypot(*np.diff(R, axis=0).T))]; seg /= seg[-1]; at = lambda v: (np.interp(v, seg, R[:, 0]), np.interp(v, seg, R[:, 1]))
        def nose(u, v):
            z, y = at(v); t = 1 - (1 - u) ** 1.7; w = max(0., 1 - t ** 2.3) ** .60; h = max(0., 1 - t ** (1.75 if y > cy else 2.6)) ** (.80 if y > cy else .62); return (x0 + lead * 2.86 * t, cy - .28 * t + (y - cy) * h, z * w)
        b.ink('shell'); b.curve(nose, 64, 26, body=True)
        def on(u0, u1, v0, v1, ink, up=.006, nu=8, nv=8, glow=None):          # laid on the same surface, a hair proud of it
            b.ink(ink, glow) if glow else b.ink(ink)
            def f(u, v): e = .02; k = u0(v0 + (v1 - v0) * v) if callable(u0) else u0; return g(k + (u1 - k) * u, v)
            def g(uu, v): e = .02; p = np.array(nose(uu, v0 + (v1 - v0) * v)); du = np.array(nose(min(1, uu + e), v0 + (v1 - v0) * v)) - np.array(nose(max(0, uu - e), v0 + (v1 - v0) * v)); dv = np.array(nose(uu, v0 + (v1 - v0) * v + e)) - np.array(nose(uu, v0 + (v1 - v0) * v - e)); n = np.cross(du, dv); n /= max(np.linalg.norm(n), 1e-9); q = p - np.array([x0, cy, 0]); return p + n * up * np.sign(n @ q)
            b.curve(f, nu, nv, body=False) if (v1 > v0) == (lead > 0) else b.curve(lambda u, v: f(u, 1 - v), nu, nv)
        half_ = len(sec); vv = lambda y: float(np.interp(y, R[1:half_, 1], seg[1:half_])); vt = .5
        b.ink('black'); keep = b.ink
        for s in (0, 1):
            V = (lambda q: q) if s == 0 else (lambda q: 1 - q); p, q = sorted((V(vv(.44)), V(vv(.50)))); on(.12, .9995, p, q, 'day' if lead > 0 else 'neon_red', .012, 26, 1, 9. if lead > 0 else 6.); p, q = sorted((V(vv(.680)), V(vv(.708)))); on(.0, .60, p, q, 'cyan', .008, 14, 1, 3.)
        va, vb = vv(BAND[0]), vv(BAND[1]); on(lambda v: .40 * (lambda t: t * t * (3 - 2 * t))(min(1., max(0., (min(v, 1 - v) - vb) / (.5 - vb) * 1.15))), .93, va, 1 - va, 'black', .012, 26, 44)
    return b
def leaves(lead):
    """The two leaves of each doorway that open together, on the platform side; relay_transit.gd slides them."""
    hx = CAR / 2 - .15; a, c = -hx + (2.6 if lead < 0 else 0), hx - (2.6 if lead > 0 else 0); mid, L = (a + c) / 2, c - a; tag = {1: 'lead', 0: 'mid', -1: 'tail'}[lead]; out = []
    for s in (-1, 1):
        b = Mason(f'car_{tag}_{"l" if s < 0 else "r"}', ground=False)
        with b.at(0, 0, -W0, 0, 180):
            for d in (mid - L * .24, mid + L * .24): leaf(b, -(d + s * .41), -.075)
        out.append(b)
    return out
# ---------------------------------------------------------------- the stations
FACE = -WIDE - .16
BACK = -WIDE + .42                      # the glass on the street side
def bench(b, c, y, z, l=3.0):
    b.ink('shell'); loft(b, c - l / 2, c + l / 2, [(z + .30, y + .40), (z + .34, y + .34), (z + .60, y + .30), (z + .80, y + .36), (z + .84, y + .42), (z + .78, y + .455), (z + .55, y + .44), (z + .36, y + .455)], .5, .30); b.ink('seat_sage'); loft(b, c - l / 2 + .12, c + l / 2 - .12, [(z + .38, y + .450), (z + .76, y + .450), (z + .775, y + .468), (z + .57, y + .472), (z + .375, y + .468)], .5, .22); b.ink('amber', 3.); b.block(c - l / 2 + .3, c + l / 2 - .3, y + .292, y + .302, z + .55, z + .58, 0)
    for q in (-1, 1): sweep(b, [(c + q * l * .30, y, z + .52, 1.), (c + q * l * .30, y + .18, z + .55, .7), (c + q * l * .30, y + .33, z + .58, 1.2)], oval(.16, .10, 14), 'gunmetal')
def half(side):
    b = Mason('platform_' + 'ab'[side]); g = b.rng; y = DECK
    # the deck: ceramic hexagons, a row of studs, a rolled lip with a light under it
    b.ink('hexes'); b.floor(-HALF, HALF, -WIDE, -.80, y, True, .5); b.ink('studs'); b.floor(-HALF, HALF, -.80, -.44, y + .002, True, .6); b.ink('graphite'); b.floor(-HALF, HALF, -.44, -.10, y, True, .6); b.ink('cyan', 3.2); b.block(-HALF, HALF, y - .002, y + .004, -.27, -.245, 0); skin(b, smooth([(-.10, y), (-.03, y - .02), (.0, y - .08), (-.02, y - .20)], 3)[::-1], -HALF, HALF, 'shell'); b.ink('neon_white', 2.6); b.block(-HALF, HALF, y - .235, y - .215, -.05, -.03, 0)
    b.ink('brass'); [b.block(x - .006, x + .006, y - .001, y + .0025, -WIDE + .5, -.82, 0) for x in np.arange(-HALF + 2 + 4.5, HALF, 9.)]
    # the hull under it, one smooth belly from the street side round to the beam, open along its keel for the mains
    belly = smooth([(FACE, y + .14), (FACE, y - .55), (FACE + .02, y - 1.12), (FACE + .28, y - 1.62), (FACE + .86, y - 1.92), (-3.05, y - 2.0)], 4); far = smooth([(-1.45, y - 1.86), (-.72, y - 1.66), (-.24, y - 1.12), (-.06, y - .55), (-.04, y - .23)], 4)
    skin(b, belly, -HALF, HALF, 'pearl', .75); skin(b, far, -HALF, HALF, 'pearl', .75); b.ink('shell_dark'); [b.block(-HALF, HALF, q - .03, q + .05, z - .03, z + .03, .012) for z, q in ((-3.05, y - 2.0), (-1.45, y - 1.86))]; b.ink('graphite'); b.floor(-HALF, HALF, -3.05, -1.45, y - 1.42, False, .7); [b.add([(-HALF, y - 2., z), (HALF, y - 2., z), (HALF, y - 1.42, z), (-HALF, y - 1.42, z)], [(0, 0, s)] * 4, [(0, 1, 2), (0, 2, 3)] if s > 0 else [(0, 2, 1), (0, 3, 2)]) for z, s in ((-3.05, 1), (-1.45, -1))]
    b.ink('coolant'); [b.rod((-HALF, y - 1.62, z), (HALF, y - 1.62, z), .11, n=12, caps=False) for z in (-2.75, -2.42)]; b.ink('copper'); b.rod((-HALF, y - 1.58, -2.10), (HALF, y - 1.58, -2.10), .055, n=10, caps=False); b.ink('foil'); b.rod((-HALF, y - 1.62, -1.78), (HALF, y - 1.62, -1.78), .15, n=12, caps=False)
    for i in range(33):
        x = -HALF + .6 + i * (2 * HALF - 1.2) / 32; b.ink('shell_dark'); b.block(x - .05, x + .05, y - 1.86, y - 1.42, -3.05, -1.45, .015)
        if i % 4 == 2: b.ink('orange'); [b.rod((x + .3, y - 1.62, z), (x + .42, y - 1.62, z), .117, n=12) for z in (-2.75, -2.42)]
        if i % 2: b.ink('day', 6.); T = b.T; b.T = T @ put(x + 1.17, y - 1.99, -3.62, 90, 0, 0) @ put(0, 0, 0, 0, 0, 90); b.slab(rr(-.09, .09, -.62, .62, .085), .0, .012); b.ink('shell_dark'); b.slab(rr(-.12, .12, -.65, .65, .115), -.01, .018, [rr(-.092, .092, -.622, .622, .087)]); b.T = T
    with b.at(0, 0, FACE, 0, 180):                 # what is let into the face of it
        b.ink('cyan', 3.); b.block(-HALF, HALF, y + .040, y + .056, .0, .006, 0); b.ink('neon_white', 2.4); b.block(-HALF, HALF, y - 1.30, y - 1.285, -.05, -.030, 0); b.ink('orange'); b.block(-HALF, HALF, y - .150, y - .120, -.004, .004, 0)
        for i in range(8):
            x = -HALF + 5.2 + i * 9.4
            if abs(x) < 5.5 or 18.2 < abs(x) < 23.8: continue
            vent(b, x, y - .72, 1.5, .34, 'shell'); hatch(b, x + 1.9, y - .70, .62, .62, 'pearl')
        stencil(b, 'DECK 1  /  12.7 M', -HALF + 2.6, y - .80, .16, z=.003)
    b.ink('shell'); loft(b, -HALF, HALF, [(FACE + .10, y + .10), (FACE - .05, y + .13), (FACE - .06, y + .20), (FACE + .06, y + .24), (FACE + .22, y + .20), (FACE + .22, y + .10)], .9, .2)
    # legs: one casting each, flared where it takes the hull
    for i in range(5):
        x, z = -HALF + 3 + i * (2 * HALF - 6) / 4, -WIDE + .7; sweep(b, [(x, .0, z, 1.35), (x, .5, z, 1.06), (x, 2.5, z, .86), (x, 6.5, z, .78), (x, y - 3.6, z, .92), (x, y - 2.6, z + .10, 1.45), (x, y - 1.96, z + .28, 2.7)], oval(.42, .32, 28), 'pearl')
        with b.at(x, 0, z): b.ink('graphite'); b.lathe([(.74, 0), (.74, .04), (.62, .10), (.50, .12)], 32); b.ink('cyan', 3.); b.lathe([(.705, .062), (.690, .070)], 32)
        for s in (-1, 1): b.ink('cyan', 2.6); b.pipe([(x + s * .372, 1.4, z), (x + s * .336, 4., z), (x + s * .332, 6.5, z), (x + s * .366, y - 4., z)], .010, 6, .01)
        with b.at(x, 1.5, z - .32, 0, 180): hatch(b, 0, 0, .40, .62, 'shell', None)
    # the roof: ribs that leave the deck upright and lean out over the edge, a skin between them, glass on the street side
    m = 13; P = (2 * HALF - 4) / (m - 1); line = smooth([(BACK - .06, y), (BACK - .10, y + 1.3), (BACK - .04, y + 2.45), (BACK + .42, y + 3.40), (BACK + 1.45, y + 4.08), (BACK + 2.9, y + 4.42), (BACK + 4.5, y + 4.42)], 5); heave = lambda x: .12 * math.cos((x + HALF - 2) / P * 2 * math.pi)
    for i in range(m): x = -HALF + 2 + i * P; n = len(line); sweep(b, [(x, line[k][1], line[k][0], 1.12 - .66 * (k / (n - 1)) ** 1.2) for k in range(0, n, 3)], oval(.095, .20, 14), 'shell')
    k0 = next(i for i, p in enumerate(line) if p[1] > y + 3.0); up = line[k0:]; w = len(up) - 1
    def sheet_(o): return lambda u, v: (lambda p, x: (x, p[1] + o + heave(x) * v, p[0] + (.22 * math.sin((x + HALF - 2) / P * math.pi) ** 2 * v if v > .6 else 0.)))(up[int(round(v * w))], -HALF + 1.7 + (2 * HALF - 3.4) * u)
    nx = 12 * 8; b.ink('shell'); f = sheet_(.10); b.curve(lambda u, v: f(1 - u, v), nx, w); f = sheet_(.06); b.ink('shell_warm'); b.curve(f, nx, w); b.ink('shell'); f = sheet_(.08); b.pipe([f(k / nx, 1.) for k in range(nx + 1)], .045, 8, .001, 1); b.ink('cyan', 2.6); b.pipe([tuple(np.array(f(k / nx, 1.)) + (0, -.040, .012)) for k in range(nx + 1)], .012, 5, .001, 1)
    for i in range(m - 1):                  # one long lamp in each bay and two small ones by the glass
        c = -HALF + 2 + (i + .5) * P; j = int(w * .62); q0, q1 = up[j], up[j + 1]; a = math.degrees(math.atan2(q1[1] - q0[1], q1[0] - q0[0]))
        with b.at(c, q0[1] + .035 + heave(c) * j / w, q0[0], 90 - a, 0, 0): b.ink('shell_dark'); b.slab(rr(-P * .40, P * .40, -.10, .10, .095), .0, .03); b.ink('day', 5.5); b.slab(rr(-P * .39, P * .39, -.045, .045, .042), .03, .036)
    b.ink('shell_dark'); b.rod((-HALF + 2, y + 3.02, BACK + .16), (HALF - 2, y + 3.02, BACK + .16), .05, n=10); b.ink('warm', 5.); [b.rod((-HALF + 2 + (i + .5) * P - 1.2, y + 2.985, BACK + .19), (-HALF + 2 + (i + .5) * P + 1.2, y + 2.985, BACK + .19), .028, n=8) for i in range(m - 1)]
    lo = [p for p in line if y + .30 <= p[1]][:next(i for i, p in enumerate([p for p in line if y + .30 <= p[1]]) if p[1] > y + 3.05) + 1]; nl = len(lo) - 1
    for i in range(m - 1):
        x0, x1 = -HALF + 2 + i * P + .10, -HALF + 2 + (i + 1) * P - .10; nb = 3
        for k in range(nb):
            l, r = x0 + (x1 - x0) * k / nb + .012, x0 + (x1 - x0) * (k + 1) / nb - .012
            for s in (1, -1):
                V = [(xx, q[1], q[0]) for q in lo for xx in (l, r)]; N = []
                for j in range(nl + 1): d = np.array(lo[min(j + 1, nl)]) - np.array(lo[max(j - 1, 0)]); d /= np.linalg.norm(d); N += [(0, -d[0] * s, d[1] * s)] * 2
                I = [t for j in range(nl) for t in ((2 * j, 2 * j + 1, 2 * j + 3), (2 * j, 2 * j + 3, 2 * j + 2))]; I = I if s > 0 else [t[::-1] for t in I]; b.add(V, N, I, [(q[0], q[1]) for q in V], GLASS, np.tile([*hx('#a8c0c4'), 0.], (len(V), 1)), np.tile([.05, .25, 0, .5], (len(V), 1)))
            b.ink('steel'); [b.box(r + .012, y + q, BACK - .07, .10, .06, .05, .012) for q in (.42, 1.5, 2.5)] if k < nb - 1 else None
        b.ink('shell_dark'); loft(b, x0, x1, [(BACK - .14, y), (BACK + .02, y), (BACK + .02, y + .24), (BACK - .02, y + .30), (BACK - .10, y + .30), (BACK - .14, y + .24)], 1., .03)
    # displays, seats, dispensers: every nine metres, as before
    pics = ['kessari_tea', None, 'colonies', 'halo_audio', None, 'blue_hour', 'optics', None]
    for i in range(8):
        c = -HALF + 2 + (i + .5) * 9.; z = BACK
        if i != 3: screen(b, pics[i] or 'p_cross', c, y + 1.86, z + .06, 2.9 if pics[i] else 2.7, glow=1.35, r=.10, stand=.07)
        if i % 2 == 0: bench(b, c, y, z)
        elif i == 3:
            with b.at(c, y, z + .86): tube(b, -.56, 4, 'cyan'); tube(b, .56, 6, 'amber')
        else:
            P_ = rr(c - .55, c + .55, -(z + .56), -(z + .14), .20, 7)
            with b.at(0, y, 0, -90): b.ink('gasket'); b.slab([(c + (p - c) * .94, q) for p, q in P_], 0, .06); b.ink('shell'); b.slab(P_, .06, .92)
            for j, (q, col) in enumerate(((-.27, 'cyan'), (.27, 'amber'))): 
                with b.at(c + q, y + .66, z + .561): b.ink('shell_dark'); b.slab(circ(0, 0, .16, 28), 0, .016); b.ink(col, 3.); b.slab(circ(0, 0, .140, 28), .016, .020, [circ(0, 0, .128, 28)])
    for x in (-27., -9.5, 9.5, 27.):            # hung signs, square to the platform
        with b.at(x, y + 2.86, -2.35, 0, 90): b.ink('shell_dark'); b.slab(rr(-1.02, 1.02, -.35, .35, .13), -.05, .05); b.ink('cyan', 3.); b.slab(rr(-1.03, 1.03, -.36, .36, .14), -.006, .006); b.ink('steel'); [b.rod((q, .35, 0), (q, 1.62, 0), .010, n=8) for q in (-.7, .7)]
        for s in (90, -90):
            with b.at(x, y + 2.86, -2.35, 0, s): b.art('platform_' + 'ab'[side], 0, 0, .054, 1.60, .60, 1.5)
    for x in (-14., 14.):
        with b.at(x, y + 2.74, -1.9, 0, 90): b.ink('black', rough=.12); b.slab(rr(-1.45, 1.45, -.46, .46, .14), -.095, .095); b.ink('amber', 3.); b.slab(rr(-1.46, 1.46, -.47, .47, .15), -.008, .008)
        b.ink('steel'); [b.rod((x, y + 3.18, z), (x, y + 4.5, z), .012, n=8) for z in (-2.9, -.9)]
    for x in np.arange(-30., 31., 12.): b.ink('shell'); b.ball(x, y + 4.36, -1.2, .11, 14, .7); b.ink('black'); b.ball(x, y + 4.32, -1.16, .055, 10); b.ink('neon_red', 4.); b.ball(x + .07, y + 4.30, -1.12, .010, 6)
    # the far end, closed with glass under a rail
    with b.at(HALF - .05, y, 0, 0, 90): glass_rail(b, .15, WIDE - .2)
    stair(b, side); lift(b, y); return b
def glass_rail(b, x0, x1, h=1.12):
    b.ink('shell'); loft(b, x0, x1, [(-.07, 0), (.07, 0), (.07, .14), (.04, .18), (-.04, .18), (-.07, .14)], 1., .04); n = max(1, round((x1 - x0) / 1.4)); w = (x1 - x0) / n
    for i in range(n):
        for s in (0, 180):
            with b.at(0, 0, 0, 0, s): l, r = sorted(((-1 if s else 1) * (x0 + i * w + .02), (-1 if s else 1) * (x0 + (i + 1) * w - .02))); b.pane(l, r, .16, h - .02, 0, '#a8c0c4', .22)
    b.ink('shell'); loft(b, x0, x1, oval(.045, .03, 12) and [(z, h + q) for z, q in oval(.045, .03, 12)], 1., .04)
def stair(b, side):
    """Sixty-four treads between two moulded cheeks, each with a thread of light under its nose."""
    run_, st = 22., 64; zc = -WIDE / 2 - .55; g = b.rng; x_, y_ = -HALF - run_, 0.
    for i in range(st):
        x0, x1, yt = x_ + run_ * i / st, x_ + run_ * (i + 1) / st, DECK * (i + 1) / st - .10; b.ink('pearl_cool'); b.block(x0 - .03, x1 + .02, yt - .055, yt, zc - 1.48, zc + 1.48, .012); b.ink('graphite'); b.block(x0 + .03, x0 + .05, yt - DECK / st, yt - .05, zc - 1.48, zc + 1.48, 0); b.ink('neon_white', 1.5); b.block(x0 + .015, x0 + .029, yt - .066, yt - .056, zc - 1.42, zc + 1.42, 0)
        b.ink('studs' if i in (0, st - 1) else 'rubber'); b.block(x0 - .01, x0 + .045, yt - .001, yt + .003, zc - 1.42, zc + 1.42, 0)
    p0, p1 = np.array([x_, 0., 0]), np.array([-HALF, DECK, 0]); pt = lambda t, dy, z: tuple(p0 + (p1 - p0) * t + (0, dy, z))
    for s in (-1, 1):
        z = zc + s * 1.55; prof = [(z - s * .06, .26), (z + s * .02, .30), (z + s * .10, .20), (z + s * .17, -.18), (z + s * .10, -.62), (z - s * .10, -.72), (z - s * .10, -.2)]; n = 28; b.ink('pearl'); q = prof + prof[:1]
        b.curve(lambda u, v: pt(v, q[int(round(u * 7))][1], q[int(round(u * 7))][0]), 7, n, body=True); b.ink('cyan', 2.6); b.pipe([pt(k / n, -.18, z + s * .172) for k in range(n + 1)], .010, 5, .001, 1)
        b.ink('shell'); b.pipe([pt(0, .70, z) + np.array([-.42, 0, 0]), pt(0, 1.02, z) + np.array([-.20, 0, 0]), pt(0, 1.06, z), pt(1, 1.06, z), pt(1, 1.06, z) + np.array([.4, 0, 0])], .034, 12, .16); b.ink('soft', 2.6); b.pipe([pt(k / n, 1.030, z - s * .010) for k in range(n + 1)], .008, 5, .001, 1); b.ink('steel'); b.pipe([pt(0, .72, z - s * .09), pt(1, .72, z - s * .09)], .017, 8)
        for i in range(15): b.ink('steel'); c = pt(i / 14, 0, z); b.box(c[0], c[1] + .62, c[2], .05, .78, .022, .008); b.box(c[0], c[1] + .72, c[2] - s * .05, .02, .02, .10, .004)
        for i in range(14):
            t0, t1 = (i + .035) / 14, (i + .965) / 14; v = [pt(t0, .27, z), pt(t1, .27, z), pt(t1, .99, z), pt(t0, .99, z)]; b.add(v + v, [(0, 0, 1.)] * 4 + [(0, 0, -1.)] * 4, [(0, 1, 2), (0, 2, 3), (4, 6, 5), (4, 7, 6)], None, GLASS, np.tile([*hx('#a8c0c4'), 0.], (8, 1)), np.tile([.05, .22, 0, g.random()], (8, 1)))
    under = smooth([(zc + 1.45, -.70), (zc + .95, -.98), (zc, -1.08), (zc - .95, -.98), (zc - 1.45, -.70)], 3); b.ink('pearl'); b.curve(lambda u, v: pt(v, under[int(round(u * 12))][1], under[int(round(u * 12))][0]), 12, 28); b.ink('day', 5.); [b.pipe([pt((i + .3) / 9, -1.085, zc), pt((i + .7) / 9, -1.085, zc)], .035, 8) for i in range(9)]
    sweep(b, [(-HALF - 9., 0, zc, 1.3), (-HALF - 9., .6, zc, 1.), (-HALF - 9., 3.4, zc, .86), (-HALF - 9., 5.4, zc, 1.1), (-HALF - 9., 6.6, zc, 2.2)], oval(.34, .30, 24), 'pearl')
    # the gate at its foot
    R = .55; X = x_ - .1; T = 3.95; w = 1.80; arc = lambda k: [(w - R + R * math.cos(a), T - R + R * math.sin(a)) for a in np.linspace(0, math.pi / 2, 7)]; pts = [(w, 0), (w, T - R)] + arc(1)[1:]; pts = pts + [(-p, q) for p, q in pts[::-1]]; b.ink('shell'); b.pipe([(X, q, zc + p) for p, q in pts], .125, 14, .02, 1); b.ink('cyan', 3.4); b.pipe([(X, q - (.118 if q > T - R else 0), zc + p * (1 - (.118 / w if q <= T - R else .05))) for p, q in pts], .012, 6, .02, 1); b.ink('graphite')
    for s in (-1, 1):
        with b.at(X, 0, zc + s * w): b.lathe([(.26, 0), (.26, .05), (.18, .12), (.13, .14)], 24, smooth=50)
    with b.at(X - .02, 0, zc, 0, -90): holo(b, 'platform_' + 'ab'[side], 0, T + .42, 0, 2.7, 1.7)
def lift(b, y):
    """A tube of glass round the working car, open toward the platform and the street."""
    X, Z = HALF + 1.6, -WIDE / 2; top = y + 3.6; r = 1.52
    with b.at(X, 0, Z):
        b.ink('graphite'); b.lathe([(r + .16, 0), (r + .16, .05), (r + .06, .10), (r - .1, .10)], 48); b.ink('cyan', 3.); b.lathe([(r + .12, .066), (r + .10, .078)], 48); lv = [q for q in np.arange(2.42, top + .1, 2.32) if abs(q - y) > .8] + [top]
        for h in lv: b.ink('shell'); b.lathe([(r - .05, h - .05), (r + .05, h - .05), (r + .07, h), (r + .05, h + .05), (r - .05, h + .05), (r - .05, h - .05)], 48, smooth=70); b.ink('cyan', 2.4); b.lathe([(r - .052, h + .02), (r - .052, h - .02)], 48)
        for a in (-56, -20, 20, 56, 124, 160, 200, 236): q = math.radians(a); b.ink('shell'); b.rod((math.sin(q) * r, .1, math.cos(q) * r), (math.sin(q) * r, top, math.cos(q) * r), .042, n=8, caps=False)
        for c in (0, 180):
            n = 14; V, N, U = [], [], []; hs = list(np.linspace(.12, top, 8))
            for h in hs:
                for i in range(n + 1): t = math.radians(c - 56 + 112 * i / n); V.append((math.sin(t) * (r - .01), h, math.cos(t) * (r - .01))); N.append((math.sin(t), 0, math.cos(t))); U.append((t * r, h))
            I = [q for j in range(len(hs) - 1) for i in range(n) for q in ((j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1), (j * (n + 1) + i, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i))]; k = len(V); b.add(V, N, I, U, GLASS, np.tile([*hx('#a8c0c4'), 0.], (k, 1)), np.tile([.05, .28, 0, .5], (k, 1)))
        b.ink('shell'); b.lathe([(r + .05, top), (r + .12, top + .08), (r + .05, top + .24), (r * .6, top + .40), (0, top + .44)], 48, smooth=70); b.ink('soft', 3.4); b.lathe([(0, top - .02), (r * .7, top - .02)][::-1], 32); b.ink('shell_dark'); b.lathe([(0, top - .01), (r, top - .01)][::-1], 40)
        with b.at(r * .72, 0, r * .72 + .02, 0, 45): holo(b, 'h_lift', .0, 3.0, .35, 1.7, 1.5, rail=False)
def title(name, words):
    """The station's name on the hull: solid letters with lit faces."""
    b = Mason(name, ground=False)
    with b.at(0, 0, FACE, 0, 180): b.letters(words, 0, DECK - 1.02, .03, .66, 'orbitron-700', 'neon_white', 'shell_dark', .10, track=.14); [b.letters('LINE 3', q, DECK - .98, .03, .52, 'orbitron-700', 'cyan', 'shell_dark', .08, track=.10) for q in (-21., 21.)]
    return b
MAKE = {'car_lead': lambda: [car('car_lead', 1)], 'car_mid': lambda: [car('car_mid', 0)], 'car_tail': lambda: [car('car_tail', -1)], 'leaves': lambda: sum((leaves(q) for q in (1, 0, -1)), []), 'platform_a': lambda: [half(0)], 'platform_b': lambda: [half(1)], 'titles': lambda: [title('name_garden', 'GARDEN GATE'), title('name_cross', 'KESSARI CROSS'), title('name_foundry', 'FOUNDRY')]}
if __name__ == '__main__':
    names = sys.argv[1:] or list(MAKE); spp = int(os.environ.get('SPP', 48)); made = []
    for n in names:
        for b in MAKE[n](): b.save(spp, 3.); made.append(b.name)
    open(f'{WORK}/out/made.txt', 'w').write(' '.join(made))
