"""The engine room: reactor stand, circulators, consoles, frames and lagging, pipework, floor.

    python art/engine.py              writes game/assets/aboard/engine_kit.glb

In the ship's frame like the hold (art/hold.py) and in the outlines the collision already has. The sight tube and
its light stay with the game (kestrel_living.gd).
"""
from hold import *
def flange(p, mat, c, r, ax, t=.022, bolts=8):
    m = put(*c) @ ({'x': rot(0, 0, 90), 'y': rot(), 'z': rot(90)}[ax]); p.lathe(mat, [(r, -t), (r + .032, -t), (r + .034, -t + .003), (r + .034, -.002), (r + .030, 0), (r + .034, .002), (r + .034, t - .003), (r + .032, t), (r, t)], 24, m)
    for k in range(bolts): a = 2 * math.pi * k / bolts; [p.lathe('steel', [(.008, 0), (.008, .007), (0, .008)], 6, m @ put(math.cos(a) * (r + .018), q * t, math.sin(a) * (r + .018), 0 if q > 0 else 180)) for q in (-1, 1)]
def valve(p, c, r, ax='z', wheel=.13):
    m = {'z': rot(90), 'x': rot(0, 0, 90)}[ax]; flange(p, 'steel', (c[0] - (.12 if ax == 'x' else 0), c[1], c[2] - (.12 if ax == 'z' else 0)), r, ax); flange(p, 'steel', (c[0] + (.12 if ax == 'x' else 0), c[1], c[2] + (.12 if ax == 'z' else 0)), r, ax)
    p.lathe('graphite', [(r, -.10), (r + .03, -.06), (r + .04, 0), (r + .03, .06), (r, .10)], 20, put(*c) @ m); d = r + .02
    p.cyl('graphite', (c[0], c[1], c[2]), (c[0], c[1] - d - .06, c[2]), r * .55, r * .42, 14); p.cyl('steel', (c[0], c[1] - d - .05, c[2]), (c[0], c[1] - d - .20, c[2]), .011, n=10)
    y = c[1] - d - .17; p.lathe('red', [(wheel - .012, -.008), (wheel, -.010), (wheel + .010, 0), (wheel, .010), (wheel - .012, .008), (wheel - .012, -.008)], 28, put(c[0], y, c[2])); [p.box('red', (c[0], y, c[2]), v, .004, 1, None) for v in ((wheel * 1.95, .010, .018), (.018, .010, wheel * 1.95))]; p.lathe('steel', [(.018, -.014), (.018, .012), (0, .014)], 8, put(c[0], y, c[2]))

def reactor():
    p = Prop('reactor_stand'); p.ground = True; p.at = put(0, 0, 8.); F = lambda k, n: 2 * math.pi * k / n
    # base: a bolted ring on grouted feet, a drum with inspection plates, a lip that carries the stack
    p.lathe('graphite', [(1.80, .0), (1.80, .045), (1.786, .058), (1.62, .062), (1.60, .075), (1.60, .47), (1.615, .49), (1.74, .50), (1.75, .515), (1.75, .575), (1.74, .60), (1.30, .605), (1.28, .59)], 60)
    for k in range(24): a = F(k + .5, 24); p.lathe('steel', [(.030, 0), (.030, .005), (.021, .005), (.021, .024), (.012, .025), (.012, .055), (0, .056)], 6, put(math.cos(a) * 1.71, .058, math.sin(a) * 1.71)); p.slab('graphite', [(0, 0), (.13, 0), (.13, .02), (.02, .38), (0, .38)], -.007, .007, .002, 1, put(0, .068, 0, 0, 360 * k / 24) @ put(1.585, 0, 0))
    for k in range(6):
        m = put(0, 0, 0, 0, 60 * k + 22.5); p.sheet('white', lambda u, v, m=m: m @ Vector((math.sin((u - .5) * .52) * 1.612, .14 + v * .28, math.cos((u - .5) * .52) * 1.612)), 10, 1, .012); [p.lathe('steel', [(.010, 0), (.008, .004), (0, .005)], 8, m @ put(math.sin(t) * 1.624, y, math.cos(t) * 1.624, 90, 0) if 0 else m @ rot(0, math.degrees(t)) @ put(0, y, 1.624, 90)) for t in (-.235, 0, .235) for y in (.165, .395)]
    # head: the same ring upside down, with the leads and the coolant risers coming through it
    p.lathe('graphite', [(1.28, 2.77), (1.30, 2.752), (1.74, 2.755), (1.752, 2.77), (1.752, 2.83), (1.74, 2.845), (1.64, 2.85), (1.62, 2.865), (1.62, 3.10), (1.64, 3.115), (1.79, 3.12), (1.80, 3.135), (1.80, 3.185), (1.79, 3.20), (1.2, 3.20)], 60)
    for k in range(24): a = F(k + .5, 24); p.lathe('steel', [(.024, 0), (.024, .004), (.017, .004), (.017, .020), (0, .022)], 6, put(math.cos(a) * 1.70, 2.754, math.sin(a) * 1.70, 180))
    # five field coils: square windings in clamps, two bus bars down the back of each clamp
    for y in (.50 + .29 - .29, .0): pass
    for y in (.86, 1.38, 1.90, 2.42):
        p.lathe('winding', [(.86, y - .085), (1.12, y - .085), (1.13, y - .075), (1.13, y + .075), (1.12, y + .085), (.86, y + .085), (.85, y + .075), (.85, y - .075), (.86, y - .085)], 56); [p.lathe('dark', [(1.1302, y - .06 + j * .03 - .003), (1.1335, y - .06 + j * .03), (1.1302, y - .06 + j * .03 + .003)], 56) for j in (1, 3)]
        for k in range(12): m = put(0, y, 0, 0, 30 * k + 15); p.box('graphite', (0, 0, 1.140), (.13, .225, .030), .006, 2, m); [p.box('graphite', (0, q * .100, 1.00), (.13, .022, .30), .004, 1, m) for q in (-1, 1)]; [p.lathe('steel', [(.013, 0), (.013, .003), (.009, .003), (.009, .012), (0, .013)], 6, m @ put(e * .042, q * .075, 1.155, 90)) for q in (-1, 1) for e in (-1, 1)]
    for k in range(12):
        m = put(0, 0, 0, 0, 30 * k); big = k % 3 == 0
        p.at = put(0, 0, 8.) @ m; c = 'copper' if big else 'white'; r = .058 if big else .044
        p.pipe(c, [(0, .30, 1.62), (0, .30, 1.70) if 0 else (0, .42, 1.40), (0, .70, 1.40), (0, 2.66, 1.40), (0, 2.80, 1.40)], r, 18, .10, 6); [flange(p, 'steel', (0, y, 1.40), r, 'y', .016, 6) for y in (.78, 2.56)]
        for y in (1.12, 1.64, 2.16): p.box('graphite', (0, y, 1.40), (r * 2 + .055, .055, r * 2 + .045), .010, 2); p.box('graphite', (0, y, 1.255), (.060, .045, .18), .004, 1); [p.lathe('steel', [(.008, 0), (.008, .008), (0, .009)], 6, put(q * (r + .018), y, 1.40 + r + .0225, 90)) for q in (-1, 1)]
        if not big: p.box('dark', (0, 1.90, 1.40 + r + .001), (.030, .11, .003), .001, 1)
        if big: p.box('graphite', (.13, 1.62, 1.36), (.10, .17, .07), .010, 3); p.lathe('ceramic', [(.034, 0), (.034, .006), (0, .006)], 18, put(.13, 1.65, 1.3955, 90)); p.lens('lamp_mint', (.13, 1.575, 1.3958), .012, .012); p.pipe('dark', [(.13, 1.53, 1.36), (.13, 1.30, 1.36), (.06, 1.05, 1.30)], .008, 8, .06, 4)
    for k in range(4):                                         # coolant out through the ceiling
        a = math.radians(45 + 90 * k); p.at = put(0, 0, 8.); q = (math.cos(a) * 1.30, math.sin(a) * 1.30); p.cyl('white', (q[0], 3.18, q[1]), (q[0], 3.72, q[1]), .11, n=24, edge=0); flange(p, 'steel', (q[0], 3.34, q[1]), .11, 'y', .024, 10)
    p.at = put(0, 0, 8.); p.lathe('yellow', [(2.28, .001), (2.28, .003), (2.20, .003)], 72); p.lathe('graphite', [(2.16, .001), (2.16, .007), (1.84, .007)], 72)
    quads(p, 'dark', [((math.cos(F(k, 90)) * 2.0, .0078, math.sin(F(k, 90)) * 2.0), (math.cos(F(k, 90)) * .10, 0, math.sin(F(k, 90)) * .10), (math.sin(F(k, 90)) * .018, 0, -math.cos(F(k, 90)) * .018)) for k in range(90)])

def circulator():
    # Coolant-air circulator, faces +z, 1.7 m across: bell mouth, guard, nine blades, motor on three struts.
    p = Prop('circulator'); up = rot(90)
    p.lathe('white', [(.80, -.16), (.80, .20), (.815, .255), (.85, .285), (.885, .275), (.895, .25), (.88, .235), (.845, .225), (.835, .19), (.835, -.16)], 64, up); p.lathe('graphite', [(.835, -.14), (.93, -.14), (.93, -.115), (.835, -.115)], 64, up)
    for k in range(16): a = 2 * math.pi * (k + .5) / 16; p.lathe('steel', [(.017, 0), (.017, .004), (.012, .004), (.012, .014), (0, .015)], 6, put(math.cos(a) * .885, math.sin(a) * .885, -.115, 90))
    p.lathe('dark', [(.80, -.155), (0, -.155)], 48, up); p.lathe('graphite', [(.21, -.10), (.215, .02), (.20, .10), (.15, .15), (.08, .17), (0, .175)], 36, up)
    for k in range(9):
        a0 = 40 * k; m = rot(0, 0, a0); p.sheet('alu', lambda u, v, m=m: m @ Vector((.20 + u * .585, (v - .5) * (.17 + .07 * u) * math.cos(math.radians(52 - 26 * u)) + .02 * math.sin(v * 3.1), -.03 + (v - .5) * (.17 + .07 * u) * math.sin(math.radians(52 - 26 * u)))), 8, 5, .009)
    for r in (.18, .27, .36, .45, .54, .63, .72, .80): p.lathe('graphite', [(r - .0035, .235), (r, .2385), (r + .0035, .235), (r, .2315), (r - .0035, .235)], 56, up)
    for k in range(8): p.pipe('graphite', [(math.cos(k * math.pi / 4) * .17, math.sin(k * math.pi / 4) * .17, .228), (math.cos(k * math.pi / 4) * .845, math.sin(k * math.pi / 4) * .845, .228)], .0055, 8)
    p.lathe('graphite', [(.18, .222), (.185, .230), (.17, .246), (.05, .250), (0, .250)], 36, up); p.box('white', (0, 0, .2515), (.16, .06, .003), .004, 1)
    p.box('graphite', (.62, -.92, .02), (.36, .24, .22), .012, 3); p.pipe('dark', [(.62, -.82, .08), (.62, -.70, .06), (.50, -.60, -.06)], .016, 10, .06, 4); p.lens('lamp_mint', (.72, -.86, .1305), .012, .012); [p.lathe(c, [(.017, 0), (.017, .010), (0, .012)], 14, put(.52 + j * .055, -.92, .13, 90)) for j, c in enumerate(('red', 'white'))]
    for x in (-.55, .55): p.box('graphite', (x, -1.02, -.06), (.10, .34, .16), .006, 1)

def desk():
    # What a console hood stands on: 1.6 wide, 1.1 high, .8 deep, front at z = +.40
    p = Prop('console_desk'); p.ground = True
    p.box('graphite', (0, .05, -.03), (1.52, .10, .66), .004); p.box('white', (0, .56, -.01), (1.58, .92, .74), .012, 3); p.box('graphite', (0, 1.045, 0), (1.62, .055, .80), .014, 3); p.box('rubber', (0, 1.074, .02), (1.54, .006, .70), .002, 1)
    for k in range(3):
        x = -.52 + k * .52; p.box('white', (x, .52, .368), (.500, .80, .018), .005, 3); [p.box('dark', (x, .24 + j * .034, .3772), (.36, .010, .003), .001, 1) for j in range(6)]; p.slab('steel', rrect(.024, .10, .010), 0, .012, .002, 2, put(x + (.19 if k < 2 else -.19), .74, .377))
    p.pipe('orange', [(-.76, 1.03, .39), (-.76, 1.03, .46), (.76, 1.03, .46), (.76, 1.03, .39)], .016, 12, .04, 5)
    for k, (r, c) in enumerate(((.022, 'dark'), (.022, 'dark'), (.016, 'orange'))): p.pipe(c, [(.60 + k * .06, 1.05, -.34), (.60 + k * .06, 1.40, -.37)], r, 10)

def side(q):
    # Port or starboard wall between frames: lagging below and above, sandwich panels, services, circulator seats.
    p = Prop('engine_side_' + ('s' if q > 0 else 'p')); p.ground = True; p.at = Matrix.Diagonal((q, 1, 1, 1)); zs = (.55, 2.95, 5.10, 7.30, 9.62, 11.82, 14.08, 15.85); X = 5.42; face = lambda x, y, z: put(x, y, z, 0, -90)
    for z in zs:
        p.box('graphite', (X - .030, 1.85, z), (.030, 3.66, .26), .004, 1); p.box('graphite', (X - .17, 1.85, z), (.26, 3.66, .014), .001, 1); p.box('graphite', (X - .31, 1.85, z), (.024, 3.66, .17), .004, 2); p.box('graphite', (X - .22, .012, z), (.40, .024, .30), .004, 1)
        for y in (.62, 1.30, 1.98, 2.66): [p.lathe('graphite', [(.066, 0), (.064, .008), (.054, .010), (.050, .003)], 20, put(X - .17, y, z + e * .007, 90 * e)) for e in (-1, 1)]; p.lathe('dark', [(.052, 0), (0, 0)], 20, put(X - .17, y, z + .0082, 90)); p.lathe('dark', [(.052, 0), (0, 0)], 20, put(X - .17, y, z - .0082, -90))
        p.slab('graphite', [(X - .32, 2.95), (X - .32, 3.08), (X - .92, 3.62), (X - .92, 3.70), (X - .02, 3.70), (X - .02, 2.95)], z - .007, z + .007, .001, 1); d = 1; p.run('graphite', flat(.16, .014), (X - .32, 2.98, z), (X - .92, 3.62, z), (-1, -1, 0))
    for n, (a, b) in enumerate(zip(zs, zs[1:])):
        c, w = (a + b) / 2, b - a - .28; fan = n in (1, 3, 5); board = n in (0, 2, 4, 6)
        p.box('alu', (X - .035, .50, c), (.012, .96, w), .002, 1); quads(p, 'steel', [((X - .0420, y, c - w / 2 + .05 + (w - .1) * i / 11), (0, .0045, 0), (0, 0, .0045)) for y in (.06, .94) for i in range(12)]); p.box('rubber', (X - .06, .04, c), (.06, .08, w), .012, 2)
        if fan:
            p.box('white', (X - .035, 2.30, c), (.014, 2.62, w), .003, 1); p.lathe('graphite', [(.90, 0), (.98, 0), (.985, .02), (.98, .10), (.90, .11)], 56, face(X - .04, 2.39, c) @ rot(90)); [p.box('graphite', (X - .10, 2.39 + e * .0, c + e * .99), (.10, .50, .06), .005, 1) for e in (-1, 1)]
        else: p.quilt('quilt', w - .02, 1.42, 4, 3, .045, face(X - .04, 1.72, c), n + 5 * int(q > 0)); p.quilt('quilt', w - .02, .72, 4, 2, .040, face(X - .04, 2.86, c), n + 20); p.run('white', [(0, 0), (.05, 0), (.05, .004), (.004, .004), (.004, .062), (.046, .062), (.046, .066), (0, .066)], (X - .04, 2.45, b - .14), (X - .04, 2.45, a + .14), (-1, 0, 0))
        p.box('galv', (X - .16, 3.42, c), (.24, .006, w + .2), .001, 1); p.box('galv', (X - .277, 3.45, c), (.005, .06, w + .2), .001, 1); [p.pipe(col, [(X - .07 - k * .045, 3.425 + r, a), (X - .07 - k * .045, 3.428 + r, c), (X - .07 - k * .045, 3.425 + r, b)], r, 8) for k, (r, col) in enumerate(((.024, 'dark'), (.018, 'orange'), (.022, 'dark'), (.015, 'blue')))]
        for k, (r, col, y) in enumerate(((.040, 'white', 1.10), (.030, 'steel', .985))): x = X - .13; p.pipe(col, [(x, y, a - .1), (x, y, b + .1)], r, 14) if not fan or k == 0 else None; [clamp(p, (x, y, z), r) for z in (a + .4, b - .4)] if not fan or k == 0 else None
    p.at = Matrix.Identity(4)

def overhead():
    # Under the ceiling: two rows of battens on rails, three lagged mains a side with hangers, flanges and valves.
    p = Prop('engine_overhead')
    for q in (-1, 1):
        for k in range(6):
            z = 1.6 + k * 2.56; p.box('white', (q * 2.25, 3.56, z), (.15, .06, 1.55), .012, 3); p.lens('lamp_work', (0, 0, 0), .110, 1.48, put(q * 2.25, 3.5285, z, 90)); [p.cyl('steel', (q * 2.25, 3.58, z + e * .6), (q * 2.25, 3.70, z + e * .6), .006, n=8) for e in (-1, 1)]
        for j, (r, c) in enumerate(((.105, 'copper'), (.105, 'white'), (.085, 'orange'))):
            x = q * (3.05 + .27 * j); p.pipe(c, [(x, 3.44, .12), (x, 3.44, 15.88)], r, 22); [flange(p, 'steel', (x, 3.44, z), r, 'z', .022, 10) for z in (3.4 + j * .3, 12.2 - j * .3)]; [p.lathe('steel', [(r + .001, -.012), (r + .003, -.012), (r + .003, .012), (r + .001, .012)], 24, put(x, 3.44, z, 90)) for z in (1.2, 5.6, 7.4, 10.0, 14.6)]
        for z in (2.0, 6.4, 10.9, 15.0): p.run('graphite', channel(.09, .045, .006), (q * 2.86, 3.300, z), (q * 3.76, 3.300, z), (0, 1, 0)); [p.cyl('steel', (x, 3.28, z), (x, 3.70, z), .009, n=8) for x in (q * 2.89, q * 3.73)]
        valve(p, (q * 3.32, 3.44, 5.05 if q > 0 else 11.9), .105)
    for q in (-1, 1): p.box('graphite', (q * 5.35, 3.68, 8.), (.16, .03, 15.8), .002, 1)
    for z in (4.4, 7.0, 9.0, 11.6): p.run('white', beam(.16, .09, .006, .009), (-5.3, 3.62, z), (5.3, 3.62, z), (0, 1, 0))
def ends():
    # Forward and aft bulkheads of the engine room: plating on T stiffeners, a cable run, lagging over the bench.
    p = Prop('engine_ends'); p.ground = True
    for z, q, gaps in ((.085, 1, ()), (15.915, -1, ((-1.12, 1.12),))):
        xs = [-5.30, -4.10, -2.95, -1.80, -1.12, 0, 1.12, 1.80, 2.95, 4.10, 5.30]
        for a, b in zip(xs, xs[1:]):
            y0 = 2.52 if gaps and a >= -1.13 and b <= 1.13 else .04
            for lo, hi, m in ((.04, 1.10, 'alu'), (1.12, 2.50, 'white'), (2.52, 3.66, 'white')):
                if hi <= y0: continue
                c = ((a + b) / 2, (lo + hi) / 2, z + q * .006); p.box(m, c, (b - a - .012, hi - lo - .012, .014), .003, 2); quads(p, 'steel', [((x, y, z + q * .0136), (.0055 * q, 0, 0), (0, .0055, 0)) for y in (lo + .05, hi - .05) for x in (a + .06, (a + b) / 2, b - .06)])
        for x in (-4.10, -1.80, 1.80, 4.10): p.box('graphite', (x, 1.85, z + q * .045), (.014, 3.6, .075), 0); p.box('graphite', (x, 1.85, z + q * .085), (.09, 3.6, .010), .002, 1)
        for k, (r, c) in enumerate(((.028, 'white'), (.020, 'orange'), (.024, 'dark'))): p.pipe(c, [(-5.2, 3.10 - k * .085, z + q * .13), (5.2, 3.10 - k * .085, z + q * .13)], r, 12)
        for x in (-4.6, -3.4, -2.4, 2.4, 3.4, 4.6): p.box('graphite', (x, 3.02, z + q * .06), (.045, .30, .11), .003, 1)
        p.box('rubber', (0, .045, z + q * .02), (10.6, .09, .016), .004, 1) if not gaps else [p.box('rubber', (e * 3.2, .045, z + q * .02), (4.2, .09, .016), .004, 1) for e in (-1, 1)]
def plates():
    p = Prop('engine_floor'); p.ground = True
    for q in (-1, 1):                                        # drain gratings along the feet of the machines
        for k in range(12): z = .75 + k * 1.28; p.box('dark', (q * 4.02, .002, z), (.34, .003, 1.24), 0); p.grating('galv', q * 4.02 - .165, q * 4.02 + .165, z - .61, z + .61, .0105, .042, .010, .005, .11); [p.box('galv', (q * 4.02 + e * .168, .005, z), (.006, .012, 1.24), 0) for e in (-1, 1)]
        p.box('yellow', (q * 3.76, .0015, 8.0), (.05, .003, 15.2), 0)
def boards():
    for q in (-1, 1):
        p = Prop('engine_boards_' + ('s' if q > 0 else 'p')); p.ground = True
        for i, z in enumerate((1.75, 6.21, 10.74, 14.96)): p.at = Matrix.Translation((q * 5.02, 0, z)) @ rot(0, -90 * q) @ Matrix.Translation((-2.27 * (1 if i % 2 else -1), 0, -16.085 - .27)); switchboard(p, 1 if i % 2 else -1, 16.085)
        p.at = Matrix.Identity(4)
if __name__ == '__main__':
    reactor(); circulator(); desk(); side(1); side(-1); overhead(); plates(); boards(); ends()
    ship(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'assets', 'aboard', 'engine_kit.glb'))
