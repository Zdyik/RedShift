"""Dock control, the glazed gallery over Hangar Bay 3: the desks along the window, the sill, the equipment on the back wall.

    python art/control.py             writes game/assets/aboard/control_kit.glb

Fronts face +z, y = 0 is the floor, metres. Taken from photographs of launch control and tower cabs: desks are
steel pedestals under one long top, screens stand on a rail behind it, walls of equipment are racks with real
doors, and the air comes out of grilles you could put a finger in. The desks fill the outline the old blocks had.
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from smith import *
fresh(); g = random.Random(31)
def quads(p, mat, items):
    bm = bmesh.new()
    for c, a, b in items: c, a, b = Vector(c), Vector(a), Vector(b); bm.faces.new([bm.verts.new(c - a - b), bm.verts.new(c + a - b), bm.verts.new(c + a + b), bm.verts.new(c - a + b)])
    p.take(bm, mat)
def louvres(p, mat, x, y0, y1, w, z, pitch=.040, blade=.046, back='dark'):
    # An opening with blades leaning out of it, each a bent strip, and darkness behind.
    quads(p, back, [((x, (y0 + y1) / 2, z - .040), (w / 2, 0, 0), (0, (y1 - y0) / 2, 0))])
    n = round((y1 - y0) / pitch); step = (y1 - y0) / n
    for k in range(n): y = y0 + step * (k + .5); p.run(mat, [(-blade * .42, blade * .36), (blade * .40, -blade * .36), (blade * .46, -blade * .36), (blade * .46, -blade * .28), (-blade * .38, blade * .42)], (x + w / 2, y, z - .014), (x - w / 2, y, z - .014), (0, 1, 0))
def frame(p, mat, x, y, w, h, z, t=.05, deep=.05, r=.006):
    for q in (-1, 1): p.box(mat, (x + q * (w / 2 + t / 2), y, z), (t, h + 2 * t, deep), r, 2); p.box(mat, (x, y + q * (h / 2 + t / 2), z), (w, t, deep), r, 2)

def ops_desk(name, pages):
    # 6.0 wide, 1.4 deep, instrument shelf at 1.0, screens on a rail above it
    p = Prop(name); p.ground = True; L, F, B = 6.0, .66, -.68
    for x in (-2.66, -.90, .90, 2.66):                       # pedestals: carcase, kick, two drawers and a door
        w = .60; p.box('dark', (x, .05, .02), (w - .06, .10, 1.06), .003, 1); p.box('panel', (x, .41, -.02), (w, .62, 1.12), .008, 2)
        p.door('steel_paint', x - w / 2 + .012, x + w / 2 - .012, .115, .425, .541, .018, .003, 'steel', 1 if x < 0 else -1, 5)
        for y0, y1 in ((.430, .565), (.570, .705)): p.box('steel_paint', (x, (y0 + y1) / 2, .550), (w - .030, y1 - y0 - .005, .018), .003, 2); p.run('alu', [(0, 0), (.020, 0), (.020, .004), (.004, .004), (.004, .016), (0, .016)], (x + w * .30, y1 - .020, .558), (x - w * .30, y1 - .020, .558), (0, 1, 0))
        for q in (-1, 1): p.box('steel_paint', (x + q * (w / 2 + .003), .41, -.02), (.006, .54, .96), .002, 1)
    for x in (-1.78, 0, 1.78):                               # knee holes: a perforated back, a foot rail, the cable drop
        p.box('graphite', (x, .39, -.42), (1.18, .58, .020), .003, 1); louvres(p, 'graphite', x, .30, .56, .80, -.405, .034, .038); p.pipe('steel', [(x - .575, .16, .06), (x + .575, .16, .06)], .016, 14)
        for q in (-1, 1): p.cyl('steel', (x + q * .575, .16, .06), (x + q * .585, .16, .06), .030, n=16)
        p.pipe('dark', [(x + .42, .70, -.36), (x + .42, .30, -.36), (x + .50, .12, -.38)], .016, 8, .08, 4)
    # the top: a laminate board with a hardwood nosing worn by sleeves
    p.box('dark', (0, .732, .29), (L, .030, .70), .003, 2); p.slab('wood', rrect(.040, .036, .012, 5), -L / 2, L / 2, .006, 2, put(0, .730, .650, 0, 90)); p.box('alu', (0, .712, .28), (L - .02, .010, .68), .002, 1)
    # instrument shelf: slope, lid, back
    s = [(-.05, .745), (-.05, .765), (-.25, 1.000), (-.68, 1.000), (-.68, .10), (-.62, .10), (-.62, .745)]
    p.slab('panel', [(-z, y) for z, y in s], -L / 2, L / 2, .006, 2, put(0, 0, 0, 0, 90) @ Matrix.Diagonal((1, 1, 1, 1)))
    a = math.degrees(math.atan2(1.000 - .765, .20)); slope = lambda x, t: put(x, .765 + (1.000 - .765) * t, -.05 - .20 * t, -(90 - a))
    for k in range(9):                                       # switch modules let into the slope
        x = -2.64 + k * .66; m = slope(x, .5); p.slab('graphite', rrect(.60, .235, .008), 0, .006, .002, 2, m); p.slab('dark', rrect(.575, .212, .004), .005, .0068, .0004, 1, m)
        kind = k % 3; keep = p.at; p.at = p.at @ m
        if kind == 0:
            for i in range(10):
                for j in range(3): c = ('steel_paint', 'white', 'steel_paint', 'orange')[(i * 7 + j * 5 + k) % 4]; p.box(c, (-.243 + i * .054, -.066 + j * .066, .011), (.040, .044, .010), .003, 1)
        elif kind == 1:
            for i in range(6): p.box('dark', (-.235 + i * .062, .005, .0075), (.006, .150, .002), 0); y = -.05 + .10 * ((i * 5 + k) % 7) / 6; p.box('steel', (-.235 + i * .062, y, .014), (.022, .034, .014), .003, 1); quads(p, 'white', [((-.235 + i * .062 + e * .014, -.07 + q * .028, .0072), (.004, 0, 0), (0, .0008, 0)) for e in (-1, 1) for q in range(6)])
            for i in range(2):
                for j in range(2): p.lathe('dark', [(.025, 0), (.023, .015), (.020, .018), (0, .018)], 20, put(.175 + i * .064, -.040 + j * .080, .007, 90)); p.box('white', (.175 + i * .064, -.040 + j * .080 + .013, .0256), (.0025, .014, .001), 0)
        else:
            for i in range(8):
                x_ = -.235 + i * .067; p.lathe('steel', [(.011, 0), (.011, .003), (.007, .004), (.007, .007), (0, .007)], 14, put(x_, .045, .007, 90)); t = 18 if (i * 3 + k) % 5 else -18; p.cyl('steel', (x_, .045, .010), (x_, .045 + math.sin(math.radians(t)) * .024, .034), .0028, .0042, 10); p.slab('white', rrect(.042, .010, .002), .0068, .0076, .0003, 1, put(x_, .085, 0))
            for i in range(4): p.box(('orange', 'white', 'white', 'steel_paint')[i], (-.20 + i * .134, -.045, .012), (.090, .056, .012), .004, 2)
        p.at = keep
        for q in (-1, 1): p.bolt((q * .291, 0, .006), .0035, m)
    # screens on a rail: posts, a tube, a bracket and a shell for each
    p.run('graphite', tube(.050, .050, .008, 2), (-2.85, 1.16, -.58), (2.85, 1.16, -.58), (0, 1, 0))
    for x in (-2.5, -.95, .95, 2.5): p.box('graphite', (x, 1.075, -.58), (.050, .15, .050), .006, 1); p.box('graphite', (x, 1.006, -.58), (.16, .012, .13), .004, 2); [p.bolt((x + e * .055, -(-.58 + f_ * .042), 1.012), .006, rot(-90)) for e in (-1, 1) for f_ in (-1, 1)]
    for x, ry, page in ((-1.90, 9, pages[0]), (0, 0, pages[1]), (1.90, -9, pages[2])):
        m = put(x, 1.52, -.47 + abs(x) * .03, -5, ry); W, H = 1.50, .76; keep = p.at; p.at = p.at @ m
        p.slab('graphite', rrect(W, H, .016, 4), -.030, 0, .005, 3); p.slab('graphite', rrect(W * .55, H * .55, .03, 4), -.062, -.028, .012, 3); p.lens('screen%d' % page, (0, 0, .0006), W - .016, H - .016)
        frame(p, 'graphite', 0, 0, W - .016, H - .016, .002, .008, .008, .002); louvres(p, 'graphite', 0, -.10, .10, .50, -.060, .02, .02); p.box('graphite', (0, -.18, -.085), (.14, .30, .05), .010, 2); p.lathe('steel', [(.03, -.05), (.03, .05)], 16, put(0, -.30, -.09, 0, 0, 90)); p.at = keep
    # what lies on the desk
    for x, ry in ((-1.78, 3), (0, 0), (1.78, -4)):
        m = put(x, .748, .42, 0, ry); keep = p.at; p.at = p.at @ m; p.box('graphite', (0, .007, 0), (.46, .014, .15), .005, 2)
        for j in range(5):
            for i in range(15): w = .0255; p.box('dark', (-.2065 + i * .0295, .0165, -.056 + j * .028), (w, .007, .0235), 0)
        p.box('dark', (.32, .010, .01), (.060, .020, .10), .009, 3); p.at = keep
    for x in (-.92, 2.62):                                   # a handset in its cradle
        keep = p.at; p.at = p.at @ put(x, .747, .36, 0, 8); p.box('graphite', (0, .018, 0), (.16, .036, .20), .010, 3); p.pipe('dark', [(-.03, .062, -.085), (-.03, .072, 0), (-.03, .062, .085)], .013, 12, .06, 5); [p.box('dark', (-.03, .050, e * .080), (.046, .030, .046), .010, 3) for e in (-1, 1)]; [p.box('white', (.044 + (i % 2) * .022, .038, -.05 + (i // 2) * .022), (.015, .005, .014), .002, 1) for i in range(8)]; p.at = keep
    # window side: pressed panels with a joint every metre and a half
    for k in range(4): p.box('steel_paint', (-2.25 + k * 1.5, .54, -.688), (1.47, .82, .016), .004, 2)
    p.box('orange', (0, 1.004, -.675), (L, .010, .012), .002, 1)

def chair():
    p = Prop('ops_chair'); p.ground = True
    for k in range(5):
        a = 2 * math.pi * k / 5 + .3; c, s = math.cos(a), math.sin(a); p.pipe('graphite', [(c * .03, .115, s * .03), (c * .16, .105, s * .16), (c * .29, .080, s * .29)], .017, 10, .05, 3); p.cyl('graphite', (c * .29, .085, s * .29), (c * .29, .055, s * .29), .010, n=10)
        for e in (-1, 1): p.lathe('rubber', [(0, -.009), (.024, -.009), (.028, -.005), (.028, .005), (.024, .009), (0, .009)], 16, put(c * .29 - s * e * .014, .028, s * .29 + c * e * .014, 0, -math.degrees(a)) @ rot(90))
    p.cyl('graphite', (0, .08, 0), (0, .26, 0), .030, .027, 18); p.cyl('steel', (0, .25, 0), (0, .40, 0), .014, n=16); p.box('graphite', (0, .405, 0), (.24, .030, .26), .008, 2)
    def pad(x, y):
        e = max(abs(x) / .24, abs(y) / .235); return .034 * (1 - max(0, e) ** 6) ** .5 - .010 * math.exp(-((x * x + (y + .03) ** 2) / .02)) if e < 1 else 0
    bm = bmesh.new(); n = 14; v = [[bm.verts.new((-.24 + .48 * i / n, .445 + pad(-.24 + .48 * i / n, -.235 + .47 * j / n), -.235 + .47 * j / n)) for i in range(n + 1)] for j in range(n + 1)]
    for j in range(n):
        for i in range(n): bm.faces.new((v[j][i], v[j + 1][i], v[j + 1][i + 1], v[j][i + 1]))
    p.take(bm, 'seat'); p.box('seat', (0, .437, 0), (.482, .036, .472), .016, 3); p.box('dark', (0, .418, 0), (.44, .014, .43), .006, 2)
    p.pipe('graphite', [(0, .405, -.10), (0, .405, -.265), (0, .62, -.290), (0, .80, -.262)], .016, 12, .07, 5)
    bm = bmesh.new(); n = 12; row = []
    for j in range(n + 1):
        t = j / n; w = .215 * (1 - .10 * (2 * t - 1) ** 2); y = .58 + .46 * t; r = []
        for i in range(n + 1):
            u = 2 * i / n - 1; e = max(abs(u), abs(2 * t - 1)); r.append(bm.verts.new((u * w, y, -.235 + .055 * u * u - .035 * math.sin(t * math.pi) + .030 * (1 - e ** 6) ** .5)))
        row.append(r)
    for j in range(n):
        for i in range(n): bm.faces.new((row[j][i], row[j][i + 1], row[j + 1][i + 1], row[j + 1][i]))
    p.take(bm, 'seat')
    for q in (-1, 1): p.pipe('graphite', [(q * .20, .41, .02), (q * .285, .42, .02), (q * .285, .62, .02)], .012, 10, .04, 4); p.box('rubber', (q * .285, .632, .035), (.070, .026, .25), .011, 3)
    p.slab('dark', rrect(.41, .44, .07, 6), -.012, 0, .005, 2, put(0, .81, -.262, -2)) 

def gal_wall(name, page):
    # One bay of the back wall, 4.38 by 8.4: racks at the foot, a screen, an air grille over it, conduit up the sides
    p = Prop(name); p.ground = True; W = 4.38
    p.box('navy', (0, 4.2, .020), (W, 8.36, .040), .003, 1)
    for q in (-1, 1):
        p.run('girder', channel(.20, .075, .010), (q * (W / 2 - .10), .0, .115), (q * (W / 2 - .10), 8.38, .115), (0, 0, 1)); p.box('girder', (q * (W / 2 - .10), .010, .13), (.28, .020, .24), .003, 1)
        for e in (-1, 1): p.bolt((q * (W / 2 - .10) + e * .105, -.20, .020), .010, rot(-90))
        for k, (r, c) in enumerate(((.036, 'copper'), (.024, 'galv'))): x = q * (W / 2 - .26 - k * .085); p.pipe(c, [(x, 2.60, .085 + r), (x, 8.38, .085 + r)], r, 14); [(p.box('galv', (x, y, .070), (.10, .034, .060), .003, 1), p.lathe('galv', [(r + .0005, -.014), (r + .006, -.013), (r + .006, .013), (r + .0005, .014)], 16, put(x, y, .085 + r))) for y in (3.1, 4.6, 6.1, 7.6)]
    # racks: four doors on a plinth, blades low and high, a handle and a lamp each
    p.box('dark', (0, .05, .20), (3.94, .10, .30), .003, 1); p.box('panel', (0, 1.28, .20), (3.96, 2.36, .36), .008, 2); p.box('graphite', (0, 2.475, .21), (4.00, .030, .42), .005, 2)
    for k in range(4):
        x = -1.485 + k * .99; w = .97; z = .380
        for y, h in ((.225, .13), (1.05, .34), (1.62, .20), (2.33, .22)): p.box('steel_paint', (x, y, z + .010), (w, h, .020), .003, 2)
        for q in (-1, 1): p.box('steel_paint', (x + q * (w / 2 - .055), 1.30, z + .010), (.110, 2.02, .020), .003, 2)
        louvres(p, 'steel_paint', x, .290, .880, w - .22, z + .016); louvres(p, 'steel_paint', x, 1.720, 2.220, w - .22, z + .016)
        p.box('dark', (x, 1.37, z + .004), (w - .22, .30, .006), 0); u = (k + (0 if page % 2 else 2)) % 4
        if u == 0: [(p.box('graphite', (x, 1.255 + i * .058, z + .014), (w - .24, .050, .016), .003, 1), quads(p, 'dark', [((x - .30 + j * .030, 1.255 + i * .058, z + .0224), (.009, 0, 0), (0, .016, 0)) for j in range(13)]), quads(p, ('lamp_mint', 'lamp_ice', 'lamp_mint', 'lamp_amber')[(i + k) % 4], [((x + .24 + j * .022, 1.255 + i * .058, z + .0224), (.0035, 0, 0), (0, .0035, 0)) for j in range(1 + (i * 3 + k) % 4)])) for i in range(5)]
        elif u == 1: [(p.lathe('white', [(.055, .004), (.055, .016), (.062, .020), (.066, .012), (.066, 0)], 28, put(x - .24 + i * .16, 1.40, z + .006, 90)), p.lathe('white', [(.054, .010), (0, .010)], 28, put(x - .24 + i * .16, 1.40, z + .006, 90)), p.box('red', (x - .24 + i * .16, 1.40 + .012, z + .0175), (.004, .058, .001), 0, 1, None)) for i in range(4)]; [p.slab('white', rrect(.10, .020, .003), z + .0072, z + .009, .0004, 1, put(x - .24 + i * .16, 1.285, 0)) for i in range(4)]
        elif u == 2: [(p.box('graphite', (x - .27 + i * .09, 1.37, z + .018), (.070, .18, .024), .004, 2), p.box(('orange' if (i + k) % 5 == 2 else 'dark'), (x - .27 + i * .09, 1.385 if i % 3 else 1.355, z + .036), (.024, .060, .022), .005, 2), p.slab('white', rrect(.060, .018, .002), z + .0072, z + .009, .0003, 1, put(x - .27 + i * .09, 1.487, 0))) for i in range(7)]
        else: p.lens('screen%d' % (8 + (page + 3) % 8), (x, 1.37, z + .0085), .58, .29); frame(p, 'graphite', x, 1.37, .58, .29, z + .010, .012, .012, .003)
        sx = x + (w / 2 - .055) * (1 if k % 2 else -1); p.slab('dark', rrect(.040, .150, .010), z + .020, z + .024, .001, 1, put(sx, 1.13, 0)); p.slab('steel', rrect(.022, .120, .008), z + .022, z + .036, .003, 2, put(sx, 1.135, 0))
        for y in (.50, 2.10): sx2 = x - (w / 2 - .012) * (1 if k % 2 else -1); p.cyl('steel', (sx2, y - .05, z + .022), (sx2, y + .05, z + .022), .008, n=10)
    # shelf light: a fitting under a hood, washing the doors below
    p.run('girder', [(0, 0), (.30, 0), (.30, -.050), (.292, -.050), (.292, -.008), (0, -.008)], (W / 2 - .22, 2.86, .04), (-W / 2 + .22, 2.86, .04), (0, 1, 0)); p.box('white', (0, 2.832, .245), (3.4, .036, .070), .006, 2); p.lens('lamp_cool', (0, 0, 0), 3.36, .052, put(0, 2.8135, .245, 90))
    # the screen, set back in a deep frame, cable to it
    Y = 4.25; frame(p, 'graphite', 0, Y, 3.66, 1.83, .165, .085, .250, .012); p.box('dark', (0, Y, .100), (3.66, 1.83, .012), 0); p.lens('screen%d' % page, (0, Y, .1072), 3.64, 1.82)
    for q in (-1, 1): p.box('graphite', (q * 1.3, Y - 1.16, .11), (.16, .32, .12), .008, 1); p.pipe('dark', [(q * 1.62, Y - 1.0, .12), (q * 1.62, Y - 1.30, .12), (q * 1.80, Y - 1.38, .10)], .020, 10, .08, 4)
    # sheets and the grille
    for k in range(3): x = -1.25 + k * 1.25; p.box('panel', (x, 5.63, .055), (1.235, .52, .030), .005, 2); [p.bolt((x + e * .575, 5.63 + f_ * .215, .070), .007) for e in (-1, 1) for f_ in (-1, 1)]
    frame(p, 'girder', 0, 6.82, 3.60, 1.46, .115, .075, .150, .006); louvres(p, 'steel_paint', 0, 6.09, 7.55, 3.60, .150, .080, .095); [p.box('steel_paint', (x, 6.82, .145), (.020, 1.46, .050), .002, 1) for x in (-1.2, 0, 1.2)]
    for k in range(3): x = -1.25 + k * 1.25; p.box('panel', (x, 7.98, .055), (1.235, .56, .030), .005, 2); [p.bolt((x + e * .575, 7.98 + f_ * .235, .070), .007) for e in (-1, 1) for f_ in (-1, 1)]

def gal_sill():
    # Ten metres of casing under the glass: warm air at the top, a cap somebody can lean on
    p = Prop('gal_sill'); p.ground = True; L = 10.
    p.box('dark', (0, .05, .11), (L, .10, .04), .002, 1); p.box('panel', (0, .56, 0), (L, .94, .24), .003, 1); p.slab('alu', rrect(.38, .034, .012, 4), -L / 2, L / 2, .003, 2, put(0, 1.085, .02, 0, 90))
    for k in range(5):
        x = -4. + k * 2.; p.box('steel_paint', (x, .43, .128), (1.976, .62, .018), .005, 2); [p.bolt((x + e * .93, .43 + f_ * .25, .137), .006) for e in (-1, 1) for f_ in (-1, 1)]; louvres(p, 'steel_paint', x, .800, .990, 1.80, .137, .038, .042); frame(p, 'steel_paint', x, .895, 1.80, .19, .130, .040, .020, .003)
    p.pipe('steel', [(-L / 2, 1.20, .16), (L / 2, 1.20, .16)], .021, 14); [p.pipe('steel', [(x, 1.10, .10), (x, 1.13, .16), (x, 1.185, .16)], .010, 8, .02, 3) for x in (-4.5, -3, -1.5, 0, 1.5, 3, 4.5)]

def chart_table():
    # The deck chart: 4.0 by 3.0, 1.0 high. A glass top in a rolled frame on a panelled plinth, a rail to lean on
    p = Prop('chart_table'); p.ground = True; W, D = 4., 3.
    p.box('dark', (0, .06, 0), (W - .50, .12, D - .50), .003, 1); p.box('panel', (0, .50, 0), (W - .36, .78, D - .36), .010, 2)
    for q in (-1, 1):
        for k in range(3): x = -1.17 + k * 1.17; p.box('steel_paint', (x, .50, q * (D / 2 - .172)), (1.15, .74, .018), .005, 2); m = put(x, .72, q * (D / 2 - .164), 0, 0 if q > 0 else 180); keep = p.at; p.at = p.at @ m; louvres(p, 'steel_paint', 0, -.05, .05, .86, .012, .034, .036); p.at = keep
        for k in range(2): p.box('steel_paint', (q * (W / 2 - .172), .50, -.64 + k * 1.28), (.018, .74, 1.26), .005, 2)
    p.box('graphite', (0, .915, 0), (W - .10, .060, D - .10), .012, 2); p.box('glass_black', (0, .962, 0), (W - .22, .030, D - .22), .003, 1)
    for q in (-1, 1): p.box('alu', (0, .965, q * (D / 2 - .055)), (W, .070, .110), .022, 4); p.box('alu', (q * (W / 2 - .055), .965, 0), (.110, .070, D - .215), .022, 4)
    quads(p, 'lamp_ice', [((-1.7 + k * .425, .9775, 0), (.0015, 0, 0), (0, 0, -1.30)) for k in range(9)] + [((0, .9775, -1.2 + k * .4), (1.80, 0, 0), (0, 0, -.0015)) for k in range(7)])
if __name__ == '__main__':
    ops_desk('ops_desk_a', (8, 10, 14, 12)); ops_desk('ops_desk_b', (13, 9, 11, 15)); ops_desk('ops_desk_c', (12, 15, 8, 9)); chair()
    for k in range(8): gal_wall('gal_wall_%d' % (8 + k), 8 + k)
    gal_sill(); chart_table()
    ship(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'assets', 'aboard', 'control_kit.glb'))
