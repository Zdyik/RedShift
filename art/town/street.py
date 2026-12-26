"""What stands on the deck: light masts, guide pylons, dispensers, drone docks, market shells and rings to sit on."""
import sys
from mason import *
from fittings import *
from hull import *
def sweep(b, path, prof, ink=None):
    """A closed outline carried along a path of (x, y, z, scale), its plane square to the path."""
    if ink: b.ink(ink)
    k = np.array(path, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(k[:, :3], axis=0), axis=1))]; g = np.gradient(k, t, axis=0) if len(k) > 2 else np.tile((k[1] - k[0]) / t[1], (2, 1)); path = []
    for i in range(len(k) - 1):             # through the given points without a corner
        h = t[i + 1] - t[i]; c = max(2, math.ceil(h / .22))
        for j in range(c + (i == len(k) - 2)): s = j / c; path.append((1 + 2 * s) * (1 - s) ** 2 * k[i] + s * (1 - s) ** 2 * h * g[i] + s * s * (3 - 2 * s) * k[i + 1] + s * s * (s - 1) * h * g[i + 1])
    n, m = len(path), len(prof); q = np.array([p[:3] for p in path], float); side = np.array([1., 0, 0]); P = []
    for i in range(n): t = q[min(i + 1, n - 1)] - q[max(i - 1, 0)]; t /= np.linalg.norm(t); u = np.cross(side, t); u /= np.linalg.norm(u); s = path[i][3]; P.append([q[i] + side * p[0] * s + u * p[1] * s for p in prof + prof[:1]])
    P = np.array(P); f = lambda u, v: P[min(int(round(v * (n - 1))), n - 1), min(int(round(u * m)), m)]; b.curve(lambda u, v: tuple(f(1 - u, v)), m, n - 1)
def oval(a, c, n=24): return [(a * math.cos(2 * math.pi * i / n), c * math.sin(2 * math.pi * i / n)) for i in range(n)]
def lamp():
    """A light mast: one swept leaf of ceramic, a blade of light under its tip, a status ring at the root."""
    b = Mason('lamp'); path = [(0, .02, 0, 1.), (0, 1.2, 0, .86), (0, 3.2, -.02, .72), (0, 5.2, -.02, .62), (0, 6.6, .16, .56), (0, 7.4, .62, .52), (0, 7.75, 1.35, .48), (0, 7.86, 2.2, .42), (0, 7.88, 3.0, .26), (0, 7.88, 3.3, .08)]
    sweep(b, path, oval(.125, .19), 'shell'); b.ink('graphite'); b.lathe([(.30, 0), (.30, .03), (.22, .07), (.20, .16)], 28, smooth=40); b.ink('cyan', 3.4); b.lathe([(.205, .10), (.200, .125)], 28)
    for a in range(6):
        with b.at(math.sin(a * 1.047) * .255, .035, math.cos(a * 1.047) * .255): b.ink('steel'); b.lathe([(.016, 0), (.016, .012), (0, .012)], 6)
    with b.at(0, 7.72, 2.25, 90): b.ink('shell_dark'); b.slab(rr(-.075, .075, -.85, .85, .07), -.03, .012); b.ink('day', 11.); b.slab(rr(-.050, .050, -.80, .80, .048), .012, .016)
    with b.at(0, 1.05, .165): b.ink('gasket'); b.slab(rr(-.055, .055, -.22, .22, .04), -.01, .006); b.ink('shell_dark'); b.slab(rr(-.048, .048, -.21, .21, .035), .004, .012)
    # a soft low light for the walk behind it
    with b.at(0, 3.55, -.17, 0, 180): b.ink('shell_dark'); b.slab(rr(-.05, .05, -.42, .42, .045), -.03, .02); b.ink('warm', 5.); b.slab(rr(-.022, .022, -.38, .38, .02), .02, .024)
    return b
def pylon():
    """A guide pylon: a thin slab with a route projected over it. It stands where the ways cross."""
    b = Mason('pylon'); 
    with b.at(0, 0, 0, -90): b.ink('graphite'); b.slab(rr(-.62, .62, -.24, .24, .22), 0, .06); b.ink('cyan', 3.); b.slab(rr(-.57, .57, -.19, .19, .18), .06, .064, [rr(-.55, .55, -.17, .17, .16)])
    b.ink('shell'); b.slab(rr(-.40, .40, .06, 2.45, .16), -.055, .055); b.ink('cyan', 3.4); b.slab(rr(-.408, .408, .06, 2.458, .165), -.006, .006)
    for s in (0, 180):
        with b.at(0, 0, 0, 0, s): b.ink('gasket'); b.slab(rr(-.34, .34, .98, 2.36, .10), .055, .060); b.art('hm_c', 0, 1.67, .064, .62, 1.30, 1.3); stencil(b, 'KESSARI CROSS', 0, .72, .055, z=.056)
    holo(b, 'h_line3', 0, 2.72, 0, 1.7, 1.5, rail=False); return b
def bollard():
    b = Mason('bollard'); b.ink('shell'); b.lathe([(.115, 0), (.11, .02), (.085, .10), (.070, .40), (.074, .58), (.092, .68)], 24, smooth=70); b.ink('cyan', 4.); b.lathe([(.092, .68), (.092, .705)], 24); b.ink('shell'); b.lathe([(.092, .705), (.080, .745), (.045, .765), (0, .77)], 24, smooth=70); return b
def bins():
    """Three irises that open for a hand; what goes in is back on a shelf next week."""
    b = Mason('bins'); b.ink('shell'); P = rr(-.86, .86, -.30, .30, .28, 8)
    with b.at(0, 0, 0, -90): b.ink('gasket'); b.slab([(x * .95, y * .9) for x, y in P], 0, .07); b.ink('shell'); b.slab(P, .07, .98); b.ink('shell_dark'); b.slab([(x * .97, y * .95) for x, y in P], .98, 1.03); b.ink('shell'); b.slab(P, 1.03, 1.07)
    for i, c in enumerate(('cyan', 'mint', 'amber')):
        with b.at((i - 1) * .52, .72, .301): b.ink('shell_dark'); b.slab(circ(0, 0, .19, 30), 0, .02); b.ink(c, 3.); b.slab(circ(0, 0, .165, 30), .02, .024, [circ(0, 0, .152, 30)]); b.ink('gunmetal'); [b.slab([(.0, .0), (.145 * math.cos(a), .145 * math.sin(a)), (.145 * math.cos(a + 1.0), .145 * math.sin(a + 1.0))], .016 + k * .0012, .018 + k * .0012) for k, a in enumerate(np.arange(0, 6.2, 1.0472))]
        stencil(b, ('FIBRE', 'GLASS', 'OTHER')[i], (i - 1) * .52, .38, .055, z=.301)
    return b
def box():
    """A service node: foil, a hatch, two lines and a row of lamps that ought to be green."""
    b = Mason('box'); b.ink('graphite'); b.block(-.70, .70, 0, .12, -.28, .28, .03); b.ink('pearl'); b.block(-.62, .62, .12, 1.32, -.22, .22, .07); 
    with b.at(0, 0, .22): hatch(b, -.26, .72, .58, .92, 'pearl', 'NODE 7'); vent(b, .34, .92, .36, .46); b.ink('shell_dark'); b.slab(rr(.18, .50, .34, .52, .04), 0, .008); b.ink('mint', 4.); [b.box(.24 + i * .065, .43, .010, .026, .026, .004, 0) for i in range(4)]
    b.ink('coolant'); b.pipe([(.62, .32, 0), (.80, .32, 0), (.80, 0, 0)], .045, 10, .10); b.ink('copper'); b.pipe([(.62, .55, .08), (.88, .55, .08), (.88, 0, .08)], .025, 8, .10); b.ink('foil'); b.block(-.50, .50, 1.32, 1.42, -.17, .17, .04); return b
def post():
    """A courier dock: parcels in the drum, a pad on top, somebody's lunch just landing."""
    b = Mason('post'); b.ink('graphite'); b.lathe([(.46, 0), (.46, .06), (.40, .10)], 32); b.ink('shell'); b.lathe([(.40, .10), (.40, 1.50), (.44, 1.56)], 32, smooth=50)
    for r in range(3):
        for i in range(6):
            with b.at(0, 0, 0, 0, i * 60 + 30): b.ink('gasket'); b.slab(rr(-.155, .155, .20 + r * .43, .58 + r * .43, .05), .345, .398); b.ink('pearl'); b.slab(rr(-.145, .145, .21 + r * .43, .57 + r * .43, .045), .38, .404); b.ink(['cyan', 'mint', 'cyan', 'amber'][(i * 2 + r) % 4], 3.); b.box(0, .53 + r * .43, .406, .10, .010, .004, 0)
    b.ink('shell'); b.lathe([(.44, 1.56), (.72, 1.74), (.76, 1.80), (.74, 1.86), (.66, 1.86)], 36, smooth=60); b.ink('graphite'); b.lathe([(.68, 1.85), (0, 1.85)], 36); b.ink('cyan', 3.6); b.lathe([(.60, 1.856), (.56, 1.856)], 36); b.lathe([(.22, 1.856), (.20, 1.856)], 24); drone(b, 0, 1.88, 0, 25, 'orange'); return b
def aboard():
    """A menu that hangs over its own puck."""
    b = Mason('aboard'); b.ink('shell_dark'); b.lathe([(.26, 0), (.26, .02), (.20, .07), (.10, .09), (0, .09)], 28, smooth=50); b.ink('amber', 4.); b.lathe([(.13, .088), (.11, .091)], 28); holo(b, 'hm_a', 0, .22, 0, .66, 1.7, rail=False); return b
def planter():
    b = Mason('planter'); g = b.rng
    with b.at(0, 0, 0, -90): P = rr(-1., 1., -.36, .36, .34, 9); b.ink('gasket'); b.slab([(x * .94, y * .84) for x, y in P], 0, .08); b.ink('mint', 3.); b.slab([(x * .96, y * .88) for x, y in P], .08, .092)
    b.ink('shell'); P = rr(-1., 1., -.36, .36, .34, 9); n = len(P); pf = [(.90, .09), (.97, .20), (1., .36), (1., .56), (.975, .60), (.93, .585), (.92, .50)]
    b.curve(lambda u, v: (lambda p, k: (p[0] * k[0], k[1], -p[1] * (1 - (1 - k[0]) * 2)))(P[int(round((u) * n)) % n], (np.interp(v, np.linspace(0, 1, len(pf)), [q[0] for q in pf]), np.interp(v, np.linspace(0, 1, len(pf)), [q[1] for q in pf]))), n, 12)
    with b.at(0, 0, 0, -90): b.ink('soil'); b.slab([(x * .92, y * .85) for x, y in P], .50, .52)
    for _ in range(520): foliage(b, g, g.uniform(-.86, .86), .54 + abs(g.gauss(0, .24)), g.uniform(-.2, .2), .08, g.uniform(.12, .28), g.choice(['leaf', 'leaf', 'leaf_dark']))
    for _ in range(14): x, z, h = g.uniform(-.8, .8), g.uniform(-.2, .2), g.uniform(.95, 1.35); b.ink('leaf_dark'); b.rod((x, .5, z), (x + g.uniform(-.1, .1), h, z), .006, n=4, caps=False); b.ink(g.choice(['pink', 'cyan', 'amber']), 1.3); b.ball(x, h, z, .035, 8)
    return b
def sleds():
    """Hover sleds asleep on their rail."""
    b = Mason('sleds'); b.ink('graphite'); b.block(-2.1, 2.1, 0, .06, -.16, .16, .03); b.ink('cyan', 3.); b.block(-2.05, 2.05, .06, .064, -.012, .012, 0)
    for i in range(4):
        with b.at(-1.55 + i * 1.03, .34, .0, 0, 0):
            col = ['shell', 'ink_blue', 'rust', 'shell'][i]; b.ink(col)
            def hull(u, v): a = 2 * math.pi * u; t = v; w = .30 * math.sin(math.pi * min(1, .06 + t * .94)) ** .55; h = .17 * math.sin(math.pi * min(1, .06 + t * .94)) ** .7; return (-math.cos(a) * w, math.sin(a) * h * (1. if math.sin(a) > 0 else .55) + .12 * t * t, -1.05 + 2.1 * t)
            b.curve(hull, 22, 22, body=True); b.ink('suede'); b.curve(lambda u, v: (-(u - .5) * .30, .185 + .05 * math.cos((u - .5) * 3) + .10 * v * v * v, .10 - .75 * (1 - v) + .0), 6, 8, True); b.ink('gasket'); b.block(-.20, .20, -.12, -.08, -.75, .80, .02); b.ink('cyan', 3.2); [b.block(s * .15 - .02, s * .15 + .02, -.125, -.118, -.70, .74, 0) for s in (-1, 1)]; b.ink('shell_dark'); b.pipe([(0, .22, .55), (0, .56, .42), (0, .60, .36)], .024, 8, .05); b.pipe([(-.27, .60, .28), (-.10, .62, .37), (.10, .62, .37), (.27, .60, .28)], .015, 8, .05); b.ink('day', 6.); b.box(0, .205, .93, .14, .018, .02, .004); b.ink('neon_red', 4.); b.box(0, .06, -1.03, .12, .014, .02, .004)
    return b
def tube(b, x, seed, tint):
    """One dispenser: a glass drum of shelves that turns to bring you what you asked for."""
    g = random.Random(seed)
    with b.at(x, 0, -.38):
        b.ink('shell'); b.lathe([(.52, 0), (.54, .04), (.54, .58), (.50, .66)], 36, smooth=40); b.lathe([(.50, 1.98), (.54, 2.06), (.54, 2.30), (.46, 2.40), (0, 2.42)], 36, smooth=50); b.ink(tint, 3.4); b.lathe([(.505, .665), (.505, .685)], 36); b.lathe([(.505, 1.955), (.505, 1.975)], 36); b.ink('day', 4.); b.lathe([(0, 1.965), (.42, 1.965)][::-1], 28); b.ink('shell'); b.lathe([(.10, .66), (.10, 1.97)], 16)
        for r in range(5):
            y = .69 + r * .255; b.ink('shell'); b.lathe([(.43, y), (.44, y + .008), (.43, y + .016), (0, y + .016)], 30); b.lathe([(0, y), (.43, y)][::-1], 30); b.ink(tint, 1.4); b.lathe([(.441, y + .004), (.441, y + .012)], 30); c = [g.choice(['#c2452f', '#e6e2d8', '#2f77c2', '#e9a21b', '#3a9a62', '#7d54a8', '#1a2230', '#e8743a', '#49b2cc']) for _ in range(6)]
            for i in range(18):
                a = 2 * math.pi * i / 18 + r * .3
                with b.at(math.sin(a) * .35, y + .016, math.cos(a) * .35, 0, math.degrees(a)):
                    b.mix(c[(i // 3) % 6], .26, .15)
                    if (r + i // 6) % 3 == 0: b.lathe([(.030, 0), (.034, .01), (.034, .13), (.024, .155), (0, .16)], 10, smooth=60)
                    elif (r + i // 6) % 3 == 1: b.box(0, .075, 0, .075, .15, .05, .014)
                    else: b.lathe([(.032, 0), (.036, .02), (.034, .09), (.014, .13), (.013, .17), (0, .175)], 10, smooth=60)
        P, N, U = [], [], []
        for j in range(2):
            for i in range(37): t = 2 * math.pi * i / 36; P.append((math.sin(t) * .492, .67 + j * 1.29, math.cos(t) * .492)); N.append((math.sin(t), 0, math.cos(t))); U.append((t * .49, j * 1.3))
        b.add(P, N, [q for i in range(36) for q in ((i, i + 1, i + 38), (i, i + 38, i + 37))], U, GLASS, np.tile([*hx('#ffffff'), 0.], (74, 1)), np.tile([.05, .06, 0, .5], (74, 1))); b.ink('shell_dark'); b.slab(rr(-.20, .20, .16, .42, .10), .50, .548); b.ink(tint, 3.); b.slab(rr(-.205, .205, .155, .425, .105), .546, .552, [rr(-.19, .19, .17, .41, .095)]); b.ink('shell_dark'); b.slab(rr(-.09, .09, .47, .56, .03), .53, .556)
def vending():
    b = Mason('vending'); [tube(b, -1.86 + i * 1.24, i, c) for i, c in enumerate(('amber', 'cyan', 'mint', 'pink'))]; b.ink('graphite'); b.block(-2.75, 2.75, 0, .05, -1.0, .30, .02); wing(b, -2.9, 2.9, 2.62, -.95, .75, 'shell', 'soft', .14, lamps=3); b.ink('gunmetal'); [b.pipe([(x, .05, -.92), (x, 2.4, -.92), (x, 2.62, -.75)], .045, 10, .15) for x in (-2.5, 0, 2.5)]; holo(b, 'h_arrows', 0, 2.98, -.1, 1.5, 1.3); return b
def column():
    """A news drum: one picture all the way round, a halo on top."""
    b = Mason('column'); b.ink('shell'); b.lathe([(.96, 0), (.96, .10), (.88, .30), (.84, .56)], 44, smooth=60); b.ink('cyan', 3.4); b.lathe([(.845, .56), (.845, .585)], 44); b.ink('gasket'); b.lathe([(.80, .58), (.80, 3.25)], 44); w = 2 * math.pi * .826 / 4
    for r, row in enumerate((['skyline_news', 'colonies', 'ramen', 'halo_audio'], ['kessari_tea', 'optics', 'skyline_news', 'grav_race'], ['blue_hour', 'letters', 'nova_cola', 'colonies'])):
        for i, m in enumerate(row):
            with b.at(0, 0, 0, 0, i * 90 + r * 45): b.art(m, 0, 2.82 - r * .88, .826, w - .006, .87, 1.25, curve=.826)
    b.ink('shell'); b.lathe([(.845, 3.24), (.90, 3.30), (.98, 3.46), (.92, 3.56), (.40, 3.68), (0, 3.70)], 44, smooth=60); b.ink('gunmetal'); b.rod((0, 3.7, 0), (0, 4.5, 0), .035, n=10)
    with b.at(0, 4.55, 0, 90): ring(b, .62, .10, .07, 'shell', 'cyan', 48)
    b.art('h_line3', 0, 4.55, 0, .95, None, 1.5, (0, 0, .5, 1), surf=HOLO); return b
def ring(b, r, w, t, ink, lamp=None, n=56):
    b.ink(ink); b.lathe([(r - t, -w / 2), (r, -w / 2), (r + t * .3, 0), (r, w / 2), (r - t, w / 2), (r - t, -w / 2)], n, smooth=30)
    if lamp: b.ink(lamp, 3.4); b.lathe([(r - t - .003, .02), (r - t - .003, -.02)], n)
def seat():
    """A ring to sit on round a tree: moulded, warm to the touch, open where you walk in."""
    b = Mason('seat'); g = b.rng; b.ink('graphite'); b.lathe([(1.04, 0), (1.08, .04), (1.08, .50), (1.02, .60), (.96, .60), (.96, .50)], 44, smooth=50); b.ink('soil'); b.lathe([(.98, .52), (0, .58)], 28); b.ink('amber', 3.2); b.lathe([(1.085, .12), (1.085, .14)], 44)
    prof = [(1.18, .36), (1.16, .42), (1.22, .455), (1.42, .44), (1.60, .455), (1.66, .43), (1.65, .37), (1.55, .30), (1.32, .26), (1.18, .30), (1.18, .36)][::-1]
    for k in range(3):
        with b.at(0, 0, 0, 0, k * 120 + 8): b.ink('shell'); b.lathe(prof, 26, 104, smooth=70); b.ink('seat_sage' if k % 2 else 'seat_rust'); b.lathe([(1.61, .452), (1.60, .475), (1.42, .468), (1.24, .475), (1.225, .452)], 24, 104, smooth=70); b.ink('gunmetal')
        for q in (18, 86): 
            with b.at(0, 0, 0, 0, k * 120 + 8 + q): b.ink('gunmetal'); b.pipe([(0, .34, 1.05), (0, .32, 1.36)], .035, 8); b.box(0, .15, 1.40, .10, .30, .08, .03)
    [foliage(b, g, (r := math.sqrt(g.random()) * .85) * math.sin(q := g.uniform(0, 6.28)), .58 + g.random() * .12, r * math.cos(q), .05, g.uniform(.10, .2), g.choice(['leaf', 'leaf_dark'])) for _ in range(280)]; return b
def fruit(b, x0, x1, z0, z1, y, col, r, seed, tilt=14, rows=2):
    g = random.Random(seed)
    with b.at(0, y, (z0 + z1) / 2, tilt):
        d = z1 - z0; b.ink('shell_dark'); b.block(x0, x1, -.02, 0, -d / 2, d / 2, 0); [b.block(q - .008, q + .008, 0, .08, -d / 2, d / 2, .004) for q in (x0 + .008, x1 - .008)]; [b.block(x0, x1, 0, .08, q - .008, q + .008, .004) for q in (-d / 2, d / 2)]; nx, nz = int((x1 - x0 - .04) / (2 * r)), int((d - .04) / (2 * r))
        for k in range(rows):
            for i in range(nx - k):
                for j in range(nz - k): c = hx(col); s = g.uniform(.82, 1.12); b.mix(tuple(min(1, q * s) for q in c), .38); b.ball(x0 + .02 + r * (1 + k) + i * 2 * r + g.uniform(-.004, .004), r + k * r * 1.5, -d / 2 + .02 + r * (1 + k) + j * 2 * r, r * g.uniform(.94, 1.03), 7, g.uniform(.9, 1.))
def petal(b, x0, x1, y, z0, z1, ink, lamp='warm', ribs=5):
    """A canopy grown from its back edge: a taut skin over ribs, thin at the lip, glowing a little where lamps sit under it."""
    W, D = x1 - x0, z1 - z0; f = lambda u, v, k=0.: (x0 + W * u, y + .62 * math.sin(v * 1.9) - .30 * v * v + .10 * math.cos((u - .5) * 3.14) * v + k, z0 + D * v * (1 - .12 * (2 * u - 1) ** 2)); b.ink(ink); b.curve(lambda u, v: f(u, 1 - v, .012), 18, 14); b.curve(lambda u, v: f(u, v, -.012), 18, 14); b.ink('shell')
    for i in range(ribs + 1): b.pipe([f(i / ribs, k / 14, -.03) for k in range(15)], .022, 7, .001, 1)
    b.pipe([f(k / 18, 1., -.0) for k in range(19)], .026, 8, .001, 1); b.pipe([f(k / 18, 0., 0) for k in range(19)], .035, 8, .001, 1); b.ink(lamp, 6.)
    for i in range(ribs): p = f((i + .5) / ribs, .58, -.05); b.box(p[0], p[1], p[2], W / ribs * .5, .012, .03, .004)
def counter(b, x0, x1, z0, z1, h, ink='shell', seam='amber'):
    with b.at((x0 + x1) / 2, 0, (z0 + z1) / 2, -90): W, D = x1 - x0, z1 - z0; P = lambda k: rr(-W / 2 + k, W / 2 - k, -D / 2 + k, D / 2 - k, .22, 7); b.ink('gasket'); b.slab(P(.07), 0, .08); b.ink(seam, 3.2); b.slab(P(.055), .08, .092); b.ink(ink); b.slab(P(.02), .092, h - .05); b.ink('shell_dark'); b.slab(P(0), h - .05, h)
def stalls():
    """The four market shells: fish on ice, fruit, cloth by the metre, and other people's things."""
    b = Mason('stalls'); g = b.rng; skin = ['ink_blue', 'rust', 'moss', 'plum']; seam = ['cyan', 'amber', 'mint', 'pink']; nm = ['t_sushi', 't_curry', 't_vinyl', 't_books']
    for k in range(4):
        with b.at(-6.6 + k * 4.4, 0, 0):
            b.ink('shell'); [sweep(b, [(s * 1.98, .0, -2.5, 1.), (s * 1.98, .9, -2.56, .8), (s * 1.98, 1.9, -2.5, .66), (s * 1.98, 2.62, -2.25, .56), (s * 1.98, 2.78, -2.05, .4)], oval(.09, .15, 14), 'shell') for s in (-1, 1)]; petal(b, -2.12, 2.12, 2.62, -2.35, .95, ['blue', 'orange', 'green', 'plum'][k], 'warm'); counter(b, -1.95, 1.95, -1.10, .05, .80, 'shell', seam[k]); screen(b, nm[k], 0, 3.38, .55, 1.7, glow=1.8, r=.08, stand=.03)
            b.ink('shell'); [b.rod((q, 3.05, .60), (q, 2.86, .62), .014, n=6) for q in (-.6, .6)]; [orb(b, x, 2.22, -.35, .075, 'warm', 6., 'brass') for x in (-1.2, 0, 1.2)]; b.ink('steel'); [b.rod((x, 2.32, -.35), (x, 2.95, -.55), .003, n=4, caps=False) for x in (-1.2, 0, 1.2)]
            if k == 0:
                b.mix('#cfe0e8', .25); [b.box(g.uniform(-1.75, 1.0), .82 + g.random() * .03, g.uniform(-1.0, -.05), .05, .05, .05, .004, None) for _ in range(420)]
                for i in range(12):
                    x = -1.65 + i * .23; c = g.choice(['#8b9aa6', '#c96a4a', '#6f8190', '#b9b3a4', '#4a8fa0']); b.mix(c, .16, .35)
                    with b.at(x, .88, -.52 + g.uniform(-.05, .05), 0, g.uniform(-14, 14)): T = b.T; b.T = T @ put(0, 0, -.22, 90); b.lathe([(0, 0), (.028, .03), (.050, .12), (.052, .20), (.036, .32), (.012, .40), (.045, .47), (0, .47)], 10, smooth=70); b.T = T
                with b.at(1.45, .80, -.55):      # the live tank
                    b.ink('shell'); b.lathe([(.36, 0), (.36, .08), (.32, .10)], 30); b.lathe([(.32, 1.02), (.36, 1.05), (.36, 1.13), (0, 1.16)], 30); b.ink('cyan', .7); b.lathe([(.27, .10), (.27, 1.02)], 24); b.mix('#e8743a', .3); [b.ball(math.sin(q * 2.4) * .285, .2 + q * .13, math.cos(q * 2.4) * .285, .035, 8, .6) for q in range(6)]; P, N, U = [], [], []
                    for j in range(2):
                        for i in range(25): t = 2 * math.pi * i / 24; P.append((math.sin(t) * .33, .10 + j * .92, math.cos(t) * .33)); N.append((math.sin(t), 0, math.cos(t))); U.append((t * .33, j))
                    b.add(P, N, [q for i in range(24) for q in ((i, i + 1, i + 26), (i, i + 26, i + 25))], U, GLASS, np.tile([*hx('#bfe4ee'), 0.], (50, 1)), np.tile([.05, .12, 0, .5], (50, 1)))
            elif k == 1:
                for i, (c, r) in enumerate((('#e07a18', .042), ('#b3221a', .045), ('#7fae2e', .042), ('#e6c02a', .040), ('#8c2f58', .030))): fruit(b, -1.80 + i * .725, -1.80 + i * .725 + .68, -.56, .0, .88, c, r, i)
                for i, (c, r) in enumerate((('#5d8a2c', .075), ('#d9a13a', .060), ('#c94f2a', .050))): fruit(b, -1.78 + i * 1.2, -1.78 + i * 1.2 + 1.14, -1.02, -.60, 1.08, c, r, 9 + i, 14, 1)
            elif k == 2:
                for i in range(17): b.mix(g.choice(['#7a4a8c', '#c98a2b', '#2f7f86', '#a83f58', '#5b6b2f', '#c9b98f', '#23344f']), .92, 0, CLOTH); T = put(-1.70 + i * .212, .90, -.98, 90); K = b.T; b.T = K @ T; b.lathe([(0, 0), (.095, 0), (.10, .01), (.10, .95), (.095, .96), (0, .96)], 16); b.ink('shell'); b.lathe([(.022, .955), (.022, .975), (0, .975)], 8); b.T = K
                for i in range(9): b.mix(g.choice(['#7a4a8c', '#c98a2b', '#2f7f86', '#a83f58', '#5b6b2f', '#c9b98f']), .92, 0, CLOTH); x = -1.85 + i * .42; b.curve(lambda u, v, x=x: (x + .36 * u, 1.00 + 1.35 * v, -2.25 + .035 * math.sin(u * 14 + x * 3)), 10, 2, True)
            else:
                for i in range(26):
                    x, z = -1.65 + (i % 9) * .41, -.88 + (i // 9) * .32; t = g.random(); b.ink(g.choice(['brass', 'copper', 'steel', 'shell', 'shell_dark', 'teal', 'rust', 'foil']))
                    with b.at(x + g.uniform(-.05, .05), .80, z, 0, g.uniform(0, 90)): (b.box(0, .07, 0, .20, .14, .15, .03) if t < .3 else b.lathe([(.07, 0), (.09, .05), (.05, .14), (.03, .22), (.045, .26), (0, .26)], 16, smooth=70) if t < .55 else b.lathe([(.10, 0), (.10, .012), (.02, .03), (.02, .20), (.09, .26), (.10, .34), (0, .34)], 16, smooth=60) if t < .8 else ring(b, .10, .03, .03, 'brass', 'cyan', 24))
                shelves(b, -1.8, 1.8, .9, 2.2, -2.35, .26, 'shell')
    return b
def cart():
    """Skewers over a hot plate, on a hull that floats when it is unlocked."""
    b = Mason('cart'); g = b.rng
    def hull(u, v): a = 2 * math.pi * u; s = math.sin(math.pi * (.04 + .92 * v)) ** .35; return (-1.28 + 2.56 * v, .62 + math.sin(a) * .40 * s * (1. if math.sin(a) < 0 else .9), math.cos(a) * .60 * s)
    b.ink('rust'); b.curve(hull, 26, 22, body=True); b.ink('shell'); b.curve(lambda u, v: (lambda p: (p[0] * 1.004, p[1] - .004, p[2] * 1.02))(hull(.02 + .06 * u, v)), 3, 22, True); b.curve(lambda u, v: (lambda p: (p[0] * 1.004, p[1] - .004, p[2] * 1.02))(hull(.42 + .06 * u, v)), 3, 22, True); b.ink('amber', 4.); b.block(-.95, .95, .17, .19, -.03, .03, .008); b.ink('shell_dark'); b.block(-1.15, 1.15, .96, 1.04, -.56, .56, .04); b.ink('gasket'); b.block(-.9, .9, .10, .20, -.24, .24, .05); [b.block(x - .08, x + .08, 0, .14, -.30, .30, .03) for x in (-.7, .7)]
    b.ink('shell_dark'); b.block(-.95, .25, 1.04, 1.12, -.36, .36, .02); b.ink('neon_red', 3.4); b.floor(-.88, .18, -.30, .30, 1.123, True, .1); b.ink('steel'); [b.rod((-.90, 1.15, -.28 + i * .062), (.20, 1.15, -.28 + i * .062), .004, n=5, caps=False) for i in range(10)]
    for i in range(14):
        x = -.82 + i * .073; b.ink('steel'); b.rod((x, 1.175, -.28), (x, 1.175, .46), .003, n=4)
        for j in range(4): b.mix(g.choice(['#7a3d1c', '#8f4a22', '#5e2c14', '#a8622c', '#6b8a3a']), .35); b.ball(x, 1.175, -.17 + j * .12, .030, 8)
    for i in range(3):
        with b.at(.55 + (i % 2) * .28, 1.04, -.25 + i * .25): b.ink('shell'); b.lathe([(.09, 0), (.12, .06), (.115, .15), (.105, .15), (.09, .05), (0, .05)], 20, smooth=60)
    sweep(b, [(-1.05, 1.0, -.5, 1.), (-1.05, 1.8, -.62, .8), (-1.05, 2.3, -.45, .6)], oval(.05, .08, 12), 'shell'); sweep(b, [(1.05, 1.0, -.5, 1.), (1.05, 1.8, -.62, .8), (1.05, 2.3, -.45, .6)], oval(.05, .08, 12), 'shell'); petal(b, -1.35, 1.35, 2.18, -.60, 1.0, 'orange', 'warm', 4); [orb(b, x, 2.02, .40, .07, 'warm', 6.) for x in (-.7, 0, .7)]; return b
def booth(kind):
    """A booth of the night hall: five metres of counter, a galley behind it, its picture over the cook on two masts.
    Guests stand at +z. The back is somebody's view too, so it is finished as well as the front."""
    b = Mason('booth_' + 'ab'[kind]); g = b.rng; seam = ('amber', 'pink')[kind]; counter(b, -2.5, 2.5, -.68, .68, 1.10, ('rust', 'plum')[kind], seam); b.ink('steel'); loft_ = [(-2.35, .30, .86), (2.35, .30, .86)]; b.pipe(loft_, .028, 10); [b.rod((x, .30, .66), (x, .30, .86), .016, n=8) for x in (-2.1, 0, 2.1)]
    if kind == 0:                           # steamers, a hot plate, bowls
        for i in range(3):
            with b.at(-1.95 + i * .52, 1.10, -.12): b.ink('steel'); b.lathe([(.20, 0), (.22, .02), (.22, .10), (.20, .11)], 24); [(b.mix('#b98a4e', .6), b.lathe([(.205, .11 + k * .095), (.215, .12 + k * .095), (.215, .195 + k * .095), (.205, .205 + k * .095)], 24)) for k in range(2 + i % 2)]; k = 2 + i % 2; b.mix('#a87a40', .6); b.lathe([(.215, .11 + k * .095), (.16, .17 + k * .095), (.03, .20 + k * .095), (.03, .23 + k * .095), (0, .235 + k * .095)], 24, smooth=50)
        b.ink('shell_dark'); b.block(-.25, 1.05, 1.10, 1.17, -.42, .22, .02); b.ink('neon_red', 3.); b.floor(-.18, .98, -.36, .16, 1.173, True, .12); b.ink('steel'); [b.rod((-.20, 1.195, -.34 + i * .062), (1.0, 1.195, -.34 + i * .062), .004, n=5, caps=False) for i in range(9)]
        for i in range(13):
            x = -.12 + i * .083; b.ink('steel'); b.rod((x, 1.22, -.36), (x, 1.22, .34), .003, n=4)
            for j in range(4): b.mix(g.choice(['#7a3d1c', '#8f4a22', '#5e2c14', '#a8622c', '#6b8a3a']), .35); b.ball(x, 1.22, -.24 + j * .11, .028, 8)
        for i in range(5):
            with b.at(1.35 + (i % 3) * .32, 1.10, -.25 + (i // 3) * .36): b.ink(('shell', 'rust', 'shell', 'teal', 'shell')[i]); b.lathe([(.07, 0), (.075, .02), (.135, .09), (.14, .115), (.128, .115), (.07, .04), (0, .035)], 24, smooth=60)
    else:                                   # bottles in light, taps, glasses
        for i in range(22):
            x, z = -2.1 + (i % 11) * .21, -.36 + (i // 11) * .20; b.ink(g.choice(['cyan', 'pink', 'amber', 'mint', 'violet']), .9)
            with b.at(x, 1.10, z): b.lathe([(.036, 0), (.042, .02), (.042, .17), (.018, .24), (.018, .31), (0, .31)], 14, smooth=60); b.ink('shell'); b.lathe([(.020, .30), (.020, .335), (0, .335)], 10)
        for i in range(4):
            x = .55 + i * .22; b.ink('bright'); b.pipe([(x, 1.10, -.30), (x, 1.52, -.30), (x, 1.56, -.12), (x, 1.46, -.08)], .020, 10, .05); b.ink(('amber', 'pink', 'cyan', 'mint')[i], 3.); b.box(x, 1.60, -.30, .05, .10, .05, .012)
        for i in range(8):
            with b.at(1.55 + (i % 4) * .17, 1.10, -.25 + (i // 4) * .22): b.ink('shell'); b.lathe([(.034, 0), (.036, .004), (.044, .11), (.040, .11), (.032, .01), (0, .01)], 14)
    b.ink('shell'); b.block(-2.3, 2.3, .0, .92, -2.02, -1.62, .05); b.ink('shell_dark'); b.block(-2.35, 2.35, .92, .97, -2.05, -1.55, .02);
    for i in range(4): b.ink('gasket'); b.block(-2.2 + i * 1.12, -1.16 + i * 1.12, .10, .84, -1.625, -1.612, .01); b.ink('steel'); b.block(-1.95 + i * 1.12, -1.41 + i * 1.12, .74, .765, -1.612, -1.585, .008)
    with b.at(0, 0, 0): shelves(b, -2.1, 2.1, .97, 1.46, -1.95, .26, 'shell')
    for s in (-1, 1): sweep(b, [(s * 2.62, 0, -1.80, 1.25), (s * 2.62, .5, -1.84, .9), (s * 2.62, 2.0, -1.90, .72), (s * 2.62, 3.4, -1.86, .62), (s * 2.62, 3.98, -1.80, .4)], oval(.12, .17, 16), 'shell')
    pic = ('ramen', 'grav_race')[kind]; P = lambda k: rr(-2.46 - k, 2.46 + k, 1.62 - k, 3.92 + k, .22 + k, 7, .8)
    with b.at(0, 0, -1.92): b.ink('shell'); b.slab(P(.06), -.10, .10); b.ink(seam, 3.2); b.slab(P(.066), -.008, .008); b.ink('shell_dark'); b.slab(P(-.02), .10, .115); b.art(pic, 0, 2.77, .118, 4.56, 2.24, 1.7); b.ink('shell_dark'); b.slab(P(.02), .115, .14, [P(-.10)])
    with b.at(0, 0, -2.02, 0, 180): vent(b, -1.35, 2.75, 1.5, 1.3); hatch(b, .35, 2.9, .9, 1.1, 'pearl', 'FEED'); radiator(b, 1.65, 2.1, 1.1, 1.35); stencil(b, ('BOWLS', 'BAR')[kind] + '  V-' + '12'[kind], .35, 1.92, .16); b.ink('coolant'); b.pipe([(-2.2, 1.80, .06), (2.2, 1.80, .06), (2.2, .97, .06)], .035, 9, .12); b.ink('copper'); b.pipe([(-2.2, 1.72, .06), (2.08, 1.72, .06), (2.08, .97, .06)], .02, 8, .1)
    wing(b, -2.7, 2.7, 4.02, -2.15, -.95, 'shell', 'warm', .14, lamps=4); return b
MAKE = {f.__name__: f for f in (lamp, pylon, bollard, bins, box, post, aboard, planter, sleds, vending, column, seat, stalls, cart)}; MAKE['booth_a'] = lambda: booth(0); MAKE['booth_b'] = lambda: booth(1)
if __name__ == '__main__':
    names = sys.argv[1:] or list(MAKE); spp = int(os.environ.get('SPP', 48))
    for n in names: MAKE[n]().save(spp, 2.)
    open(f'{WORK}/out/made.txt', 'w').write(' '.join(names))
