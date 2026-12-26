"""The structure of Hangar Bay 3: glazed offices with rooms behind them, galleries, cladding, columns, the foot of the wall.

    python art/hall.py                writes game/assets/aboard/hall_kit.glb

Modules face +z, x runs along the wall, y = 0 is the bottom of the module, metres. scripts/bay_structure.gd
repeats them round the hall. Taken from photographs of working hangars and launch-site high bays: sheeting is
ribbed and hangs behind rails, windows are dark glass set back in deep frames, light comes from fittings.
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from smith import *
fresh(); g = random.Random(23)
def quads(p, mat, items):
    bm = bmesh.new()
    for c, a, b in items: c, a, b = Vector(c), Vector(a), Vector(b); bm.faces.new([bm.verts.new(c - a - b), bm.verts.new(c + a - b), bm.verts.new(c + a + b), bm.verts.new(c - a + b)])
    p.take(bm, mat)
def hexes(p, pts, r=.016, ax=(90, 0, 0), mat='steel'):
    for q in pts: p.lathe(mat, [(r, 0), (r, r * .25), (r * .7, r * .25), (r * .7, r * .9), (0, r)], 6, put(*q) @ rot(*ax))
W, ST = 7.0, 4.5

def office_frame():
    p = Prop('office_frame')
    for s in (0, 1):
        y = s * ST
        p.box('girder', (0, y + .14, -.10), (W, .28, .34), .01, 1); p.run('alu', [(0, 0), (.10, 0), (.10, .012), (.012, .012), (.012, .09), (0, .09)], (-W / 2, y + .27, .06), (W / 2, y + .27, .06), (0, 1, 0))
        for k in range(4):
            x = -W / 2 + 1.75 * (k + .5); p.box('panel', (x, y + .67, .020), (1.66, .68, .035), .010, 1); p.box('panel', (x, y + 4.27, .020), (1.66, .40, .035), .010, 1)
            quads(p, 'dark', [((x + e * .77, y + v, .0381), (.009, 0, 0), (0, .009, 0)) for e in (-1, 1) for v in (.40, .94)])
        p.run('alu', [(0, 0), (.14, -.018), (.14, -.040), (.128, -.040), (.128, -.026), (0, -.012)], (W / 2, y + 1.055, -.01), (-W / 2, y + 1.055, -.01), (0, 1, 0)); p.run('girder', tube(.05, .13, .006, 1), (-W / 2, y + 3.42, .035), (W / 2, y + 3.42, .035), (0, 1, 0)); p.run('girder', tube(.06, .15, .006, 1), (-W / 2, y + 4.05, .035), (W / 2, y + 4.05, .035), (0, 1, 0))
        for k in range(4):
            x = -W / 2 + 1.75 * k
            if k: p.run('girder', tube(.065, .20, .006, 1), (x, y + .30, .06), (x, y + 4.5, .06), (0, 0, 1)); p.run('alu', tube(.040, .022, .003, 1), (x, y + .30, .168), (x, y + 4.5, .168), (0, 0, 1))
        for k in range(4):
            x = -W / 2 + 1.75 * (k + .5)
            for a, b in ((1.06, 3.395), (3.445, 4.02)):
                c, h = y + (a + b) / 2, b - a; quads(p, 'dark', [((x, c + e * (h / 2 - .014), .004), (.842, 0, 0), (0, .014, 0)) for e in (-1, 1)] + [((x + e * .828, c, .004), (.014, 0, 0), (0, h / 2, 0)) for e in (-1, 1)])
    # a fin at every seventh metre carries the frame and shades the glass
    x = -W / 2; p.box('girder', (x, 4.5, .17), (.05, 9.0, .52), .004, 1); p.box('girder', (x, 4.5, .425), (.20, 9.0, .025), .004, 1)
    for y in (.6, 2.4, 4.5, 6.6, 8.4): p.box('girder', (x, y, .30), (.18, .020, .24), .002, 1)
    hexes(p, [(x + e * .06, y + d, .438) for y in (.3, 4.5, 8.7) for d in (-.08, .08) for e in (-1, 1)], .014)
def office_glass():
    p = Prop('office_glass'); p.flat_ = True
    for s in (0, 1):
        for k in range(4):
            x, y = -W / 2 + 1.75 * (k + .5), s * ST
            for a, b in ((1.05, 3.40), (3.44, 4.03)):
                bm = bmesh.new(); w, h = .85, (b - a) / 2; v = [bm.verts.new(q) for q in ((-w, -h, 0), (w, -h, 0), (w, h, 0), (-w, h, 0))]; bm.faces.new(v); p.take(bm, 'hall_glass', put(x, y + (a + b) / 2, 0, g.uniform(-.35, .35), g.uniform(-.45, .45)))
def control():
    # Glazing of the dock control gallery between its ten metre posts: single storey, panes 2.25 m wide, head light on top.
    p = Prop('control_frame'); W_, H = 9.0, 10.
    for k in range(5): x = -W_ / 2 + k * W_ / 4; p.run('girder', tube(.075, .26, .008, 1), (x, 0, .06), (x, H, .06), (0, 0, 1)); p.run('alu', tube(.046, .024, .003, 1), (x, 0, .20), (x, H, .20), (0, 0, 1))
    for y, h in ((.05, .10), (7.6, .06), (9.94, .12)): p.run('girder', tube(h, .20, .008, 1), (-W_ / 2, y, .05), (W_ / 2, y, .05), (0, 1, 0))
    p.run('alu', [(0, 0), (.22, -.03), (.22, -.06), (.20, -.06), (.20, -.045), (0, -.02)], (W_ / 2, .02, -.02), (-W_ / 2, .02, -.02), (0, 1, 0))
    for k in range(4):
        x = -W_ / 2 + W_ / 4 * (k + .5)
        for a, b in ((.11, 7.56), (7.64, 9.87)): c, h = (a + b) / 2, b - a; quads(p, 'dark', [((x, c + e * (h / 2 - .015), .004), (1.08, 0, 0), (0, .015, 0)) for e in (-1, 1)] + [((x + e * 1.07, c, .004), (.015, 0, 0), (0, h / 2, 0)) for e in (-1, 1)])
    p = Prop('control_glass'); p.flat_ = True
    for k in range(4):
        x = -W_ / 2 + W_ / 4 * (k + .5)
        for a, b in ((.10, 7.57), (7.63, 9.88)):
            bm = bmesh.new(); w, h = 1.09, (b - a) / 2; bm.faces.new([bm.verts.new(q) for q in ((-w, -h, 0), (w, -h, 0), (w, h, 0), (-w, h, 0))]); p.take(bm, 'clear_glass', put(x, (a + b) / 2, 0, g.uniform(-.22, .22), g.uniform(-.3, .3)))
ALB = {'wall': (.62, .60, .56), 'wallb': (.40, .47, .52), 'ceil': (.70, .70, .68), 'floor': (.20, .205, .21), 'desk': (.46, .36, .25), 'metal': (.34, .35, .36), 'darkm': (.05, .05, .055), 'white': (.72, .72, .70), 'cloth': (.15, .21, .30), 'orange': (.66, .29, .08), 'skin': (.50, .33, .24), 'hair': (.05, .035, .025), 'navy': (.07, .10, .16), 'paper': (.72, .69, .60), 'green': (.10, .24, .07),
       'lit': (1., .95, .86, 3.2), 'screen': (.20, .62, .80, .75), 'screenw': (.62, .74, .80, .85), 'amber': (1., .55, .16, 1.2), 'exit': (.20, 1., .45, .9)}
def person(p, x, y, z, ry, coat='navy', sit=False, arms=0):
    keep = p.at; p.at = p.at @ put(x, y - (.42 if sit else 0), z, 0, ry); k = 'darkm'
    if sit: [p.pipe(k, [(q * .10, .95, 0), (q * .11, .93, .42), (q * .11, .48, .46)], .075, 6, .08, 2) for q in (-1, 1)]
    else: [p.pipe(k, [(q * .09, .94, 0), (q * .11, .50, .02), (q * .12, .02, 0)], .078, 6, .08, 2) for q in (-1, 1)]
    p.lathe(coat, [(.12, .88), (.165, .95), (.155, 1.10), (.19, 1.32), (.185, 1.42), (.08, 1.50), (.055, 1.54)], 10, Matrix.Diagonal((1.12, 1, .72, 1)))
    for q in (-1, 1): p.pipe(coat, [(q * .20, 1.42, 0), (q * .26, 1.16, .02), (q * (.14 if arms else .25), 1.14 if arms else .90, .24 if arms else .05)], .048, 6, .06, 2)
    p.ball('skin', (0, 1.645, .01), (.076, .108, .092), 8); p.ball('hair', (0, 1.675, -.014), (.084, .098, .096), 8); p.at = keep
def room(name, kinds, seed):
    """Two storeys of rooms, seven metres of frontage, 2.6 m deep to the first partition."""
    p = Prop(name); p.albedo, p.lamps, p.storey, p.fill = ALB, [], 4.4, .16; r = random.Random(seed); D = -2.62
    def wall(mat, a, u, v, nu, nv):
        a, u, v = Vector(a), Vector(u), Vector(v); p.sheet(mat, lambda s, t: a + u * s + v * t, nu, nv)
    for s, kind in enumerate(kinds):
        y = s * ST + .30; h = 3.75; x0, x1 = -W / 2 + .03, W / 2 - .03; tint = r.choice(((1., .93, .82), (1., .97, .92), (.92, .97, 1.)))
        wall('floor', (x0, y + .02, -.05), (x1 - x0, 0, 0), (0, 0, D + .05), 7, 3); wall('ceil', (x0, y + h, D), (x1 - x0, 0, 0), (0, 0, -D - .05), 9, 4); wall('wall' if kind != 'store' else 'wallb', (x0, y, D), (x1 - x0, 0, 0), (0, h, 0), 9, 5)
        wall('wallb', (x0, y, -.05), (0, 0, D + .05), (0, h, 0), 3, 5); wall('wall', (x1, y, D), (0, 0, -D - .05), (0, h, 0), 3, 5)
        for k in range(6): p.box('metal', (x0 + (x1 - x0) * (k + .5) / 6, y + h - .012, D / 2), (.03, .02, -D), 0)
        for k in range(3):
            x = -2.33 + k * 2.33; p.box('white', (x, y + h - .05, -1.30), (1.52, .07, .32), 0); quads(p, 'lit', [((x, y + h - .0875, -1.30), (.72, 0, 0), (0, 0, .13))][::1]); p.lamps.append(((x, y + h - .10, -1.30), .72, .13, 1.55, tint))
        dx = r.choice((-2.6, 2.6)); p.box('metal', (dx, y + 1.06, D + .03), (1.02, 2.14, .07), 0); p.box('wallb', (dx, y + 1.05, D + .06), (.90, 2.04, .05), 0); p.box('darkm', (dx, y + 1.55, D + .09), (.26, .55, .01), 0); p.box('exit', (dx, y + 2.32, D + .05), (.42, .15, .05), 0)
        if kind == 'ops':
            for k in range(3):
                x = -2.2 + k * 2.2; p.box('desk', (x, y + .74, -.72), (1.7, .035, .75), 0); [p.box('metal', (x + e * .78, y + .37, -.72), (.04, .74, .66), 0) for e in (-1, 1)]
                for e in (-1, 1): p.box('darkm', (x + e * .36, y + 1.06, -.46), (.66, .40, .035), 0, 1, None); quads(p, 'screen' if (k + e) % 2 else 'screenw', [((x + e * .36, y + 1.06, -.4795), (.31, 0, 0), (0, -.18, 0))]); p.box('darkm', (x + e * .36, y + .82, -.46), (.05, .16, .05), 0)
                p.box('cloth', (x, y + .50, -1.32), (.50, .09, .46), 0); p.box('cloth', (x, y + .88, -1.54), (.46, .58, .07), 0); p.cyl('darkm', (x, y + .06, -1.32), (x, y + .46, -1.32), .03, n=6)
                if r.random() < .6: person(p, x, y, -1.36, 0, r.choice(('navy', 'orange', 'white')), True, 1)
            quads(p, 'screen', [((-.3 if dx > 0 else .4, y + 2.05, D + .07), (1.25, 0, 0), (0, .62, 0))]); p.box('darkm', (-.3 if dx > 0 else .4, y + 2.05, D + .03), (2.6, 1.34, .06), 0); person(p, 2.9 if dx < 0 else -2.9, y, -1.7, 200, 'orange')
        elif kind == 'plan':
            p.box('desk', (0, y + .75, -1.40), (3.6, .05, 1.0), 0); [p.box('metal', (e * 1.4, y + .37, -1.4), (.08, .74, .6), 0) for e in (-1, 1)]; [p.box('cloth', (x, y + .72, z), (.46, .75, .10), 0) for x in (-1.2, 0, 1.2) for z in (-.62, -2.16)]; p.box('white', (-.2, y + 1.9, D + .03), (2.4, 1.2, .04), 0); [p.box('navy', (-1.1 + k * .5, y + 1.8 + (k % 2) * .25, D + .052), (.32, .03, .004), 0) for k in range(5)]; [p.box('paper', (-.9 + k * .7, y + .781, -1.4 + (k % 2) * .2), (.3, .004, .21), 0) for k in range(4)]
            person(p, -1.9, y, -2.0, 70, 'white'); person(p, 1.7, y, -2.0, -60, 'navy')
            p.cyl('white', (3.0, y, -.7), (3.0, y + .45, -.7), .20, .24, 10); [p.sheet('green', lambda u, v, a=a: (3.0 + math.cos(a) * (.05 + v * .5) - math.sin(a) * (u - .5) * .16 * math.sin(v * 3.1), y + .45 + v * 1.1 - v * v * .35, -.7 + math.sin(a) * (.05 + v * .5) + math.cos(a) * (u - .5) * .16 * math.sin(v * 3.1)), 1, 5, .004) for a in (0, 1.05, 2.1, 3.14, 4.2, 5.2)]
        elif kind == 'store':
            for x in (-2.4, -.6, 1.2):
                [p.box('metal', (x + e * .82, y + 1.25, z), (.05, 2.5, .05), 0) for e in (-1, 1) for z in (-1.35, -2.35)]
                for q in range(5):
                    p.box('metal', (x, y + .12 + q * .58, -1.85), (1.68, .03, 1.02), 0); xx = x - .74
                    while xx < x + .60: w = r.uniform(.18, .42); hh = r.uniform(.15, .42); p.box(r.choice(('paper', 'orange', 'navy', 'white', 'desk', 'wallb')), (xx + w / 2, y + .135 + q * .58 + hh / 2, -1.62 + r.uniform(-.1, .1)), (w, hh, .5), 0); xx += w + r.uniform(.03, .25)
            person(p, 2.7, y, -1.2, 230, 'orange')
        # roller blinds, some down, and what stands on the sill
        for k in range(4):
            x = -W / 2 + 1.75 * (k + .5); d = r.choice((0, 0, .5, .9, 1.6, 2.6)) if kind != 'store' else r.choice((0, .4, 2.9)); p.box('white', (x, y + 3.62, -.13), (1.62, .10, .09), 0)
            if d: p.sheet('paper', lambda u, v, x=x, d=d: (x - .79 + 1.58 * u, y + 3.60 - d * v, -.12 + .010 * math.sin(v * 9 + u * 3)), 2, 4, 0); p.box('white', (x, y + 3.60 - d, -.12), (1.60, .035, .025), 0)
            if r.random() < .4: p.box(r.choice(('darkm', 'orange', 'white')), (x + r.uniform(-.5, .5), y + .98, -.22), (r.uniform(.15, .4), .3, .16), 0)

L = 35.0
def deck():
    # Walkway in front of the offices: plate on rolled beams, tube rails, services and light underneath. y = 0 is the plate.
    p = Prop('gallery_deck'); d = 6.3
    p.box('tread', (0, -.010, d / 2), (L, .020, d - .06), .002, 1)
    for z, q in ((d, 1), (.06, -1)): p.run('girder', channel(.42, .11, .012), (-L / 2 if q > 0 else L / 2, -.21, z), (L / 2 if q > 0 else -L / 2, -.21, z), (0, 1, 0))
    p.box('girder', (0, -.012, -1.42), (L, .02, 2.85), 0)
    for k in range(14): x = -L / 2 + 1.25 + k * 2.5; p.run('girder', beam(.36, .17, .010, .015), (x, -.20, -2.86), (x, -.20, d - .02), (0, 1, 0))
    for z in (1.6, 3.15, 4.7): p.run('girder', beam(.24, .12, .008, .012), (-L / 2, -.14, z), (L / 2, -.14, z), (0, 1, 0))
    for x in (-15, -5, 5, 15):                                   # knees back to the wall
        p.run('girder', beam(.34, .22, .012, .018), (x, -.42, d - .8), (x, -6.3, -2.82), (0, 1, 1)); p.box('girder', (x, -6.4, -2.83), (.50, .80, .06), .006, 1); hexes(p, [(x + e * .18, -6.4 + v, -2.80) for e in (-1, 1) for v in (-.30, .30)], .026); p.box('girder', (x, -.44, d - .8), (.34, .03, .50), .004, 1)
    R = d + .02; n = 20
    for k in range(n + 1):
        x = -L / 2 + L * k / n
        if k < n: p.cyl('orange', (x, -.10, R + .06), (x, 1.07, R + .06), .026, n=10, edge=0); p.box('orange', (x, -.12, R + .04), (.09, .22, .10), .004, 1)
    for y, r in ((1.10, .026), (.72, .019), (.40, .019)): p.pipe('orange', [(-L / 2, y, R + .06), (L / 2, y, R + .06)], r, 10)
    p.box('girder', (0, .085, R + .025), (L, .13, .008), .002, 1); p.run('orange', tube(.05, .05, .012, 2), (-L / 2, .02, d + .02), (L / 2, .02, d + .02))
    for k, (r, c, z) in enumerate(((.085, 'red', .55), (.06, 'white', .85), (.05, 'steel', 1.08))): p.pipe(c, [(-L / 2, -.66 + (.03 if k else 0), z), (L / 2, -.66 + (.03 if k else 0), z)], r, 14); [p.lathe(c if k == 0 else 'steel', [(r, -.05), (r + .035, -.05), (r + .035, .05), (r, .05)], 14, put(-14 + j * 7 + k, -.66 + (.03 if k else 0), z, 0, 0, 90)) for j in range(5)]
    for k in range(8): x = -L / 2 + 2.5 + k * 4.3; p.box('girder', (x, -.54, .85), (.06, .05, .90), .003, 1); [p.cyl('steel', (x, -.56, z), (x, -.36, z), .010, n=6) for z in (.42, 1.26)]
    p.box('galv', (0, -.52, 2.35), (L, .012, .50), 0); [p.box('galv', (0, -.47, z), (L, .11, .010), 0) for z in (2.10, 2.60)]; [p.pipe(c, [(-L / 2, -.485, 2.17 + k * .085), (L / 2, -.485, 2.17 + k * .085)], .030, 6) for k, c in enumerate(('dark', 'dark', 'orange', 'dark', 'blue'))]
    for k in range(5): x = -14 + k * 7; p.box('white', (x, -.43, 3.95), (2.4, .10, .22), .02, 2); p.lens('lamp_bay', (0, 0, 0), 2.28, .15, put(x, -.482, 3.95, 90))
def roof():
    # Canopy over the walkway, y = 0 is its soffit.
    p = Prop('gallery_roof'); d = 6.3; h = 1.3
    p.box('girder', (0, .10, d / 2), (L, .03, d - .1), .004, 1); p.box('panel', (0, h, d / 2), (L, .05, d), .01, 1)
    n = 14
    for k in range(n): x = -L / 2 + L * (k + .5) / n; p.box('panel', (x, h / 2 + .06, d + .015), (L / n - .025, h - .20, .05), .012, 2); hexes(p, [(x + e * (L / n / 2 - .10), h / 2 + .06 + v * .42, d + .042) for e in (-1, 1) for v in (-1, 1)], .014)
    p.run('alu', [(0, 0), (.16, 0), (.16, .02), (.02, .02), (.02, .14), (0, .14)], (-L / 2, -.02, d - .04), (L / 2, -.02, d - .04), (0, 1, 0)); p.run('girder', channel(.22, .10, .010), (-L / 2, h + .10, d - .02), (L / 2, h + .10, d - .02), (0, 1, 0))
    for k in range(15): x = -L / 2 + 1.25 + k * 2.5; x = min(x, L / 2 - .1); p.run('girder', beam(.22, .12, .008, .012), (x, .01, .05), (x, .01, d - .08), (0, 1, 0))
    for k in range(5): x = -14 + k * 7; p.box('white', (x, -.10, 3.2), (3.4, .10, .26), .02, 2); p.lens('lamp_bay', (0, 0, 0), 3.26, .18, put(x, -.152, 3.2, 90)); [p.cyl('steel', (x + e * 1.4, -.05, 3.2), (x + e * 1.4, .10, 3.2), .010, n=6) for e in (-1, 1)]
    for x in (-17.2, 17.2): p.pipe('steel', [(x, h, .4), (x, -4.0, .4)], .07, 12)

def ribs(l, pitch, deep):
    q, n = [], round(l / pitch); w = l / n
    for k in range(n): a = -l / 2 + k * w; q += [(a, 0), (a + w * .52, 0), (a + w * .62, deep), (a + w * .90, deep)]
    return q + [(l / 2, 0)]
def clad():
    # Twelve metres of wall between the columns: ribbed sheet in five metre widths behind rolled rails.
    p = Prop('clad'); q = ribs(L, .5, .085); H = 12.; tones = [g.uniform(.0, 1.) for _ in range(40)]
    p.tone = lambda c: tones[int((c.x + L / 2) / 2.5 + .001) % 14] if c.z < .10 else 1.
    bm = bmesh.new(); r = [[bm.verts.new((x, y, z)) for x, z in q] for y in (0, H)]
    for j in range(1):
        for a in range(len(q) - 1): bm.faces.new((r[j][a], r[j][a + 1], r[j + 1][a + 1], r[j + 1][a]))
    p.take(bm, 'sheet')
    for y in (.12, 4.05, 8.05): p.run('girder', channel(.22, .085, .009), (L / 2, y, .305), (-L / 2, y, .305), (0, 0, 1))
    for x in (-11.6, -5.8, 0, 5.8, 11.6): p.cyl('galv', (x, .1, .20), (x, H, .20), .012, n=6)
    p.box('alu', (0, H - .06, .10), (L, .16, .012), .002, 1); p.box('alu', (0, .02, .13), (L, .012, .10), .002, 1)
def column():
    # Casing of the main columns, 6 m wide and 5 m deep: flange plates, stiffeners, bolted splices, a cable riser.
    p = Prop('column'); H = 12.; a, D = 3.0, 5.0
    for q in (-1, 1):
        p.box('girder', (q * (a - .30), H / 2, .10), (.62, H, .20), .015, 1); p.box('girder', (q * (a + .09), H / 2, -.40), (.18, H, 1.10), .015, 1); p.box('girder', (q * (a + .06), H / 2, -D + .45), (.12, H, .9), .015, 1)
        for k in range(6): y = 1. + k * 2.; p.box('girder', (q * (a + .05), y, -2.4), (.10, .05, 3.0), .004, 1)
        for y in (.0, 6.0):
            p.box('girder', (q * (a - .30), y + .45, .215), (.50, .84, .03), .005, 1); hexes(p, [(q * (a - .30) + dx, y + .45 + dy, .23) for dx in (-.16, .16) for dy in (-.32, -.11, .11, .32)], .026)
    for k in range(6): y = 1. + k * 2.; p.box('girder', (0, y, .085), (4.8, .05, .17), .004, 1)
    p.box('girder', (0, H / 2, .012), (4.8, H, .02), 0)
    p.box('galv', (1.35, H / 2, .10), (.45, H, .012), 0); [p.box('galv', (1.35 + e * .225, H / 2, .15), (.012, H, .11), 0) for e in (-1, 1)]; [p.pipe(c, [(1.20 + k * .10, 0, .145), (1.20 + k * .10, H, .145)], .034, 6) for k, c in enumerate(('dark', 'dark', 'orange', 'dark'))]; [p.box('galv', (1.35, 1.5 + k * 2., .19), (.47, .06, .012), 0) for k in range(6)]
    p.pipe('red', [(-1.5, 0, .22), (-1.5, H, .22)], .085, 14); [p.box('girder', (-1.5, 2.2 + k * 4, .16), (.30, .07, .20), .004, 1) for k in range(3)]; p.lathe('red', [(.085, -.06), (.125, -.06), (.125, .06), (.085, .06)], 16, put(-1.5, 6.6, .22))

def mast(name, paint):
    # Twelve metres of an H column 2.2 m wide and 1.8 m deep, back at z = 0, for the end wall.
    p = Prop(name); H = 12.
    for z, t in ((.05, .10), (1.75, .10)): p.box(paint, (0, H / 2, z), (2.2, H, t), .010, 1)
    p.box(paint, (0, H / 2, .90), (.09, H, 1.6), 0)
    for k in range(5):
        y = 1.2 + k * 2.4; [p.box(paint, (q * .55, y, .90), (1.02, .05, 1.6), .004, 1) for q in (-1, 1)]
    p.box(paint, (0, .0, 1.83), (1.7, 1.6, .06), .006, 1); hexes(p, [(x, y, 1.86) for x in (-.65, -.25, .25, .65) for y in (-.6, -.2, .2, .6)], .04)
    p.cyl('galv', (.80, 0, 1.92), (.80, H, 1.92), .05, n=8); [p.box('galv', (.80, 1. + k * 3., 1.86), (.22, .08, .10), .004, 1) for k in range(4)]
def riser():
    # Extract duct on the side walls: 3 m wide, 3.6 deep, 35 high, folded sheet with flanged joints.
    p = Prop('riser'); H = 35.; p.box('panel', (0, H / 2, 1.8), (2.9, H, 3.5), .06, 2)
    for k in range(15):
        y = .1 + k * 2.485; p.box('galv', (0, y, 1.8), (3.06, .05, 3.66), .006, 1); p.box('galv', (0, y + .09, 1.8), (3.06, .05, 3.66), .006, 1)
        if k < 14: [p.box('panel', (0, y + 1.29 + e * .55, 3.56), (2.7, .05, .03), .012, 1) for e in (-1, 1)]; [p.box('panel', (q * 1.46, y + 1.29, 1.8), (.03, .05, 3.2), .012, 1) for q in (-1, 1)]
    for y in (4., 14., 24., 32.): p.run('girder', channel(.30, .10, .012), (-1.9, y, 3.72), (1.9, y, 3.72), (0, 1, 0)); [p.run('girder', beam(.24, .16, .008, .012), (q * 1.75, y, 0), (q * 1.75, y, 3.75), (0, 1, 0)) for q in (-1, 1)]
    p.box('girder', (0, .4, 3.60), (1.5, .9, .08), .01, 1); p.box('white', (0, 5.6, 3.60), (1.3, .8, .03), .006, 1)
def louvres():
    # Intake louvres, 26 m by 24 m: real blades in a frame, with the dark behind them.
    p = Prop('louvre_bank'); W_, H = 26., 24.; p.box('dark', (0, H / 2, .30), (W_ - .4, H - .4, .05), 0)
    for y in (.20, H - .20): p.box('girder', (0, y, 1.5), (W_, .40, 3.0), .02, 1)
    for x in (-12.8, -6.4, 0, 6.4, 12.8): p.box('girder', (x, H / 2, 1.5), (.40, H, 3.0), .02, 1); p.box('girder', (x, H / 2, 3.04), (.70, H, .08), .01, 1)
    for k in range(29):
        y = .95 + k * .795; bm = bmesh.new(); q = [(-.62, .30), (-.60, .33), (.60, -.30), (.74, -.30), (.74, -.42), (.70, -.42), (.70, -.34), (.58, -.34)]; r = [[bm.verts.new((x, y + b * .82, 1.75 + a)) for a, b in q] for x in (-W_ / 2 + .2, W_ / 2 - .2)]
        for i in range(len(q)): bm.faces.new((r[0][i], r[1][i], r[1][(i + 1) % len(q)], r[0][(i + 1) % len(q)]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); p.take(bm, 'panel')

def low(name, kind):
    # The foot of the wall, 34 m between columns and five metres high: what people stand next to.
    p = Prop(name); p.ground = True; X = 17.; H = 5.; gaps = {'plain': [], 'door': [(2.26, 3.86)], 'shutter': [(-2.5, 2.5)]}[kind]
    def spans(x0, x1):
        out, a = [], x0
        for g0, g1 in gaps: out.append((a, g0)); a = g1
        return [s for s in out + [(a, x1)] if s[1] - s[0] > .05]
    for a, b in spans(-X, X):                                    # precast dado with chamfered joints, sandwich panels above
        n = max(1, round((b - a) / 3.0)); w = (b - a) / n
        for k in range(n): c = a + w * (k + .5); p.box('plaster', (c, .92, .09), (w - .022, 1.80, .18), .018, 2); [p.lathe('dark', [(.022, 0), (.020, -.006), (0, -.006)], 10, put(c + e * (w / 2 - .30), v, .1805, 90)) for e in (-1, 1) for v in (.35, 1.50)]
        n = max(1, round((b - a) / 1.15)); w = (b - a) / n
        for k in range(n): c = a + w * (k + .5); p.box('panel', (c, 3.38, .055), (w - .016, 3.04, .07), .012, 2)
    p.run('alu', [(0, 0), (.20, -.02), (.20, -.045), (.188, -.045), (.188, -.030), (0, -.014)], (X, 1.862, 0), (-X, 1.862, 0), (0, 1, 0)) if not gaps else [p.run('alu', [(0, 0), (.20, -.02), (.20, -.045), (.188, -.045), (.188, -.030), (0, -.014)], (b, 1.862, 0), (a, 1.862, 0), (0, 1, 0)) for a, b in spans(-X, X)]
    # cable ladder and pipes right along, on brackets
    for z in (.34, .74): p.run('galv', channel(.10, .025, .004), (X, 4.52, z), (-X, 4.52, z), (0, 1, 0))
    for k in range(85): p.box('galv', (-X + .2 + k * .4, 4.49, .54), (.03, .02, .40), 0)
    for k, c in enumerate(('dark', 'orange', 'dark', 'dark', 'blue', 'dark')): p.pipe(c, [(-X, 4.535, .40 + k * .055), (-6, 4.54, .405 + k * .055), (6, 4.535, .395 + k * .055), (X, 4.535, .40 + k * .055)], .024, 6, .3, 1)
    for k in range(9): x = -16 + k * 4; p.run('girder', angle(.07, .07, .008), (x, 4.44, .09), (x, 4.44, .84), (0, 1, 0)); p.run('girder', angle(.05, .05, .006), (x, 4.44, .72), (x, 3.98, .09), (0, 1, 0))
    for r, c, y, z in ((.085, 'red', 3.92, .26), (.055, 'white', 3.70, .22), (.045, 'steel', 3.54, .20)):
        p.pipe(c, [(-X, y, z), (X, y, z)], r, 14)
        for k in range(9): x = -15 + k * 3.75; p.box('girder', (x, y - r - .02, z / 2 + .06), (.05, .035, z + .05), .003, 1); p.lathe('girder', [(r, -.02), (r + .008, -.02), (r + .008, .02), (r, .02)], 12, put(x, y, z, 0, 0, 90))
        if r > .08: [p.lathe(c, [(r, -.055), (r + .04, -.055), (r + .04, .055), (r, .055)], 18, put(x, y, z, 0, 0, 90)) for x in (-9.4, 0.6, 10.6)]
    for x in (-7.8, 9.8): p.pipe('red', [(x, 3.92, .26), (x, 3.92, .42), (x, 1.62, .42), (x, 1.62, .30)], .045, 12, .09, 5); p.box('red', (x, 1.28, .30), (.62, .72, .24), .02, 3); p.box('glass_black', (x, 1.32, .4215), (.44, .46, .006), .004, 1)
    for x in (-11.0, -2.8 if kind == 'plain' else -5.0, 6.4):                          # conduit drops to outlets
        for k in range(3): p.pipe('galv', [(x + k * .07, 4.40, .26), (x + k * .07, 2.55, .21)], .014, 8)
        p.box('girder', (x + .07, 2.36, .20), (.34, .40, .14), .012, 2); p.pipe('galv', [(x + .07, 2.18, .22), (x + .07, 1.40, .22)], .017, 8); p.box('graphite', (x + .07, 1.24, .23), (.26, .30, .12), .012, 2); [p.lathe('orange' if k else 'blue', [(.034, 0), (.040, .005), (.040, .03), (.030, .04), (0, .04)], 14, put(x + .01 + k * .12, 1.24, .29, 90)) for k in range(2)]
    if kind == 'door':
        x, z = 3.06, .02; p.box('dark', (x, 2.5, -.02), (1.62, 5.0, .02), 0); p.box('panel', (x, 3.72, .055), (1.60, 2.36, .07), .012, 2)
        for e in (-1, 1): p.run('graphite', [(0, 0), (.10, 0), (.10, .24), (.06, .24), (.06, .03), (0, .03)] if e < 0 else [(0, 0), (-.10, 0), (-.10, .24), (-.06, .24), (-.06, .03), (0, .03)], (x + e * .66, 0, .20), (x + e * .66, 2.36, .20), (0, 0, -1)); p.box('plaster', (x + e * .74, 1.18, .09), (.12, 2.36, .18), .01, 1)
        p.box('graphite', (x, 2.40, .10), (1.50, .12, .24), .008, 2); p.box('blue', (x, 1.17, .045), (1.18, 2.30, .055), .008, 2); p.box('steel', (x, .16, .075), (1.10, .26, .004), .001, 1); p.box('graphite', (x + .22, 1.62, .074), (.30, .74, .012), .010, 2); p.box('glass_black', (x + .22, 1.62, .082), (.22, .66, .006), .001, 1)
        p.pipe('steel', [(x - .48, 1.02, .075), (x - .48, 1.02, .14), (x + .48, 1.02, .14), (x + .48, 1.02, .075)], .016, 12, .03); [p.cyl('steel', (x + .605, y - .06, .08), (x + .605, y + .06, .08), .012, n=10) for y in (.35, 1.17, 2.0)]; p.box('steel', (x + .30, 2.24, .10), (.30, .07, .06), .010, 2)
        p.box('graphite', (x, 2.62, .22), (.76, .24, .12), .02, 3); p.lens('lamp_mint', (x, 2.62, .2815), .68, .17); p.box('graphite', (x - .98, 1.30, .20), (.14, .20, .05), .012, 3); p.lens('lamp_red', (x - .98, 1.355, .2262), .012, .012)
        p.box('white', (x, 3.16, .30), (.60, .10, .28), .03, 3); p.lens('lamp_bay', (0, 0, 0), .52, .16, put(x, 3.108, .32, 90)); p.box('tread', (x, .008, .62), (1.5, .014, .9), .002, 1)
    if kind == 'shutter':
        p.box('dark', (0, 2.5, -.03), (5.0, 5.0, .02), 0); p.sheet('steel_paint', lambda u, v: (-2.12 + 4.24 * u, .12 + 4.0 * v, -.005 + .016 * abs(math.sin(v * math.pi * 40))), 1, 160)
        for e in (-1, 1): p.run('girder', channel(.26, .12, .012) if e < 0 else [(-a, b) for a, b in channel(.26, .12, .012)], (e * 2.22, 0, .10), (e * 2.22, 4.2, .10), (0, 0, 1)); p.box('plaster', (e * 2.42, 2.1, .09), (.16, 4.2, .18), .012, 1); p.box('yellow', (e * 2.30, .75, .245), (.16, 1.50, .02), .006, 2); [p.box('dark', (e * 2.30, .22 + k * .30, .2565), (.158, .11, .002), 0) for k in range(5)]
        p.box('girder', (0, 4.52, .26), (4.84, .72, .56), .03, 3); [p.box('girder', (x, 4.52, .545), (.05, .70, .02), .004, 1) for x in (-1.6, 0, 1.6)]; p.box('graphite', (0, .07, .025), (4.24, .14, .07), .012, 2); p.box('rubber', (0, .012, .025), (4.24, .03, .05), .006, 1); [p.pull((x, .30, .02), .20, 'steel', .04) for x in (-.8, .8)]
        p.box('graphite', (2.78, 1.36, .25), (.24, .46, .14), .014, 3); [p.lathe(c, [(.030, 0), (.030, .012), (.024, .022), (0, .022)], 16, put(2.78, 1.48 - k * .11, .32, 90)) for k, c in enumerate(('white', 'red', 'white'))]; p.pipe('galv', [(2.78, 1.60, .22), (2.78, 4.40, .22)], .014, 8)
        p.lathe('graphite', [(0, 0), (.06, 0), (.06, .03)], 16, put(-2.72, 3.10, .22, 90)); p.lathe('lens_amber', [(.05, .03), (.05, .11), (.038, .13), (0, .136)], 16, put(-2.72, 3.10, .22, 90)); p.box('white', (0, 4.98, .30), (.8, .10, .28), .03, 3) if 0 else None

def work_stand():
    # Rolling work platform, deck at 3.2 m, a ship's ladder on the -x side. Placed beside the parked couriers.
    p = Prop('work_stand'); p.ground = True; H = 3.2; X0, X1, Z0, Z1 = -1.36, 1.36, -1.16, 1.16
    for x in (-1.2, 1.2):
        for z in (-1., 1.):
            p.pipe('orange', [(x, .20, z), (x, H + 1.06, z)], .030, 14); p.lathe('steel', [(.046, 0), (.046, .16), (.036, .17)], 14, put(x, .18, z)); p.box('graphite', (x, .17, z), (.12, .02, .12), .003, 1)
            p.lathe('rubber', [(0, -.024), (.074, -.024), (.084, -.012), (.084, .012), (.074, .024), (0, .024)], 24, put(x + .02, .084, z, 0, 0, 90)); [p.box('steel', (x + .02 + q * .034, .11, z), (.006, .13, .06), .002, 1) for q in (-1, 1)]; p.box('red', (x + .02, .19, z + .07), (.03, .014, .07), .003, 1)
    for y in (.42, 1.80, H - .08):
        for x in (-1.2, 1.2): p.pipe('orange', [(x, y, -1.), (x, y, 1.)], .022, 12)
        for z in (-1., 1.): p.pipe('orange', [(-1.2, y, z), (1.2, y, z)], .022, 12)
    for z in (-1., 1.):
        for (y0, y1) in ((.46, 1.76), (1.84, 3.08)): p.pipe('steel', [(-1.18, y0, z), (1.18, y1, z)], .013, 8); p.pipe('steel', [(1.18, y0, z), (-1.18, y1, z)], .013, 8)
        for x in (-1.2, 1.2):
            for y in (.42, 1.80, 3.12): p.lathe('graphite', [(.034, -.035), (.040, -.035), (.040, .035), (.034, .035)], 14, put(x, y, z))
    for a, b in (((X0, H - .07, Z0), (X1, H - .07, Z0)), ((X1, H - .07, Z1), (X0, H - .07, Z1)), ((X1, H - .07, Z0), (X1, H - .07, Z1)), ((X0, H - .07, Z1), (X0, H - .07, Z0))): p.run('orange', [(-x, y) for x, y in channel(.14, .05, .006)], a, b, (0, 1, 0))
    p.box('tread', (0, H - .010, 0), (X1 - X0, .018, Z1 - Z0), .002, 1); [p.run('graphite', angle(.05, .05, .005), (x, H - .07, Z0 + .02), (x, H - .07, Z1 - .02), (0, 1, 0)) for x in (-.9, -.45, 0, .45, .9)]
    for y, r in ((1.06, .024), (.56, .018)): p.pipe('orange', [(-1.2, H + y, -.64), (-1.2, H + y, -.64), (-1.2, H + y, 1.), (1.2, H + y, 1.), (1.2, H + y, -1.), (-1.2, H + y, -1.)], r, 12, .10, 5)
    for a, b in (((-1.33, 1.13), (1.33, 1.13)), ((1.33, 1.13), (1.33, -1.13)), ((1.33, -1.13), (-1.33, -1.13)), ((-1.33, -.62), (-1.33, 1.13))): p.run('yellow', flat(.006, .12), (a[0], H + .004, a[1]), (b[0], H + .004, b[1]), (0, 1, 0))
    p.cyl('orange', (-1.2, H, -.64), (-1.2, H + 1.06, -.64), .024, n=12)
    # ladder: two flat stringers, open treads, a rail each side running up through the opening
    A, B = Vector((-2.28, .02, 0)), Vector((-1.38, H, 0)); d = B - A
    for z in (-1.10, -.70):
        p.run('graphite', tube(.10, .012, .002, 1), A + Vector((0, 0, z)), B + Vector((0, 0, z)), (0, 0, 1)); o = Vector((-.22, .10, 0)); p.pipe('orange', [A + d * .18 + Vector((0, 0, z)), A + d * .22 + o + Vector((0, .25, z)), B + o + Vector((0, .55, z)), (-1.2, H + 1.06, z)], .019, 12, .12, 5)
        for t in (.45, .75): q = A + d * t; p.pipe('orange', [q + Vector((0, 0, z)), q + o + Vector((.0, .34, z))], .012, 8)
        p.box('rubber', (-2.28, .012, z), (.14, .024, .05), .004, 1)
    for k in range(1, 12): q = A + d * (k / 12); p.box('galv', (q.x - .02, q.y, -.90), (.17, .026, .39), .003, 1); p.box('tread', (q.x - .02, q.y + .0145, -.90), (.155, .003, .37), 0); p.box('yellow', (q.x - .103, q.y + .002, -.90), (.006, .026, .37), .001, 1)
    p.pipe('steel', [(-1.2, H + .95, -.98), (-1.2, H + .82, -.82), (-1.2, H + .95, -.66)], .005, 6, .2, 5); p.box('white', (0, H + .80, 1.03), (.62, .28, .006), .002, 1); p.box('graphite', (.9, H + .22, .55), (.52, .36, .40), .02, 3); p.box('red', (.35, H + .10, .72), (.42, .20, .24), .02, 3)
work_stand()
office_frame(); office_glass(); control()
room('office_a', ('ops', 'plan'), 1); room('office_b', ('store', 'ops'), 2); room('office_c', ('plan', 'store'), 3)
deck(); roof(); clad(); column(); mast('mast_orange', 'orange'); mast('mast_grey', 'panel'); riser(); louvres(); low('low_plain', 'plain'); low('low_door', 'door'); low('low_shutter', 'shutter')
if __name__ == '__main__': ship(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'assets', 'aboard', 'hall_kit.glb'))
