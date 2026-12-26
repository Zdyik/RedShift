"""The Kestrel's cargo deck: stair, landing, side walls, bulkheads and ramp, built the way ships are built.

    python art/hold.py                writes game/assets/aboard/hold_kit.glb

Everything is in the ship's own frame (x right, y up from the lower deck, z aft), so the props go in at the
origin. Outlines keep to the collision the ship already has. Proportions come from photographs of engine-room
stairs, transport-aircraft holds and gantry walkways: open treads between two rolled channels, tube rails on
bolted feet, quilted lining between ring frames, everything hung on something.
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from smith import *
fresh(); g = random.Random(11)
SIDE = rot(0, 90)                                        # slab outlines given as (-z, y), thick along x
RISE, GO, Z0 = .25, .34375, 21.89
nose = lambda z: RISE + (Z0 - z) * RISE / GO             # height of the line through the tread noses

def foot(p, x, y, z, w=.12, d=.10, mat='graphite', n=(0, 1, 0)):
    """The plate a post stands on, with its two bolts."""
    p.box(mat, (x, y + .005, z), (w, .010, d), .002, 1)
    for q in (-1, 1): p.lathe('steel', [(.014, 0), (.014, .003), (.0095, .003), (.0095, .011), (0, .012)], 6, put(x + q * w * .34, y + .010, z))
def clamp(p, c, r, ax='z'):
    """A tube clip on a wall or beam."""
    m = put(*c) if ax == 'z' else put(*c) @ rot(0, 90)
    p.lathe('graphite', [(r + .001, -.014), (r + .006, -.014), (r + .006, .014), (r + .001, .014)], 14, m @ rot(90))
def quads(p, mat, items):
    """Many small flat plates in one go: (centre, half vector a, half vector b)."""
    bm = bmesh.new()
    for c, a, b in items: c, a, b = Vector(c), Vector(a), Vector(b); bm.faces.new([bm.verts.new(c - a - b), bm.verts.new(c + a - b), bm.verts.new(c + a + b), bm.verts.new(c - a + b)])
    p.take(bm, mat)

def stair():
    p = Prop('hold_stair'); p.ground = True
    # stringers: a 260 mm channel each side, cut level at the deck and square at the landing
    hi, lo = .050, .050 - .3215
    zt = Z0 - (4.02 - RISE - hi) * GO / RISE; zl = Z0 + (RISE + lo) * GO / RISE
    web = [(22.07, .012), (22.07, nose(22.07) + hi), (zt, 4.0), (16.425, 4.0), (16.425, nose(16.425) + lo), (zl, .012)]
    for x, q in ((3.352, -1), (4.428, 1)):
        p.slab('white', [(-z, y) for z, y in web], x - .005, x + .005, .001, 1, SIDE)
        up = Vector((0, GO, RISE)).normalized()
        for off, za, zb in ((hi, 22.07, zt), (lo, zl, 16.425)):
            a, b = Vector((x + q * .036, nose(za) + off, za)), Vector((x + q * .036, nose(zb) + off, zb)); p.run('white', flat(.078, .011), a - up * (.011 if off > 0 else 0), b - up * (.011 if off > 0 else 0), up)
        p.box('white', (x + q * .036, .006, 21.965), (.14, .012, .26), .002, 1)
        for z in (21.88, 22.05): p.lathe('steel', [(.017, 0), (.017, .004), (.012, .004), (.012, .014), (.007, .015), (.007, .030), (0, .031)], 6, put(x + q * .062, .012, z))
        p.box('white', (x + q * .036, 3.90, 16.43), (.11, .26, .012), .002, 1)
        for y in (3.82, 3.90, 3.97): p.lathe('steel', [(.015, 0), (.015, .003), (.010, .003), (.010, .011), (0, .012)], 6, put(x + q * .055, y, 16.437, 90))
    # treads: bar grating in a flat frame, bolted to the webs, with a chequered nose
    for j in range(16):
        y, z = RISE * (j + 1), Z0 - GO * j; x0, x1 = 3.358, 4.422; back = z - .345
        p.grating('galv', x0 + .004, x1 - .004, back + .004, z - .058, y - .001, .036, .030, .0045, .105)
        for x in (x0 + .003, x1 - .003):
            p.box('galv', (x, y - .034, (z + back) / 2), (.006, .066, z - back), .001, 1); s = 1 if x < 3.9 else -1
            for dz in (-.10, .10): p.lathe('steel', [(.013, 0), (.013, .003), (.0085, .003), (.0085, .009), (0, .010)], 6, put(x + s * .003, y - .046, (z + back) / 2 + dz, 0, 0, -90 * s))
        p.box('galv', (3.89, y - .016, back + .003), (x1 - x0, .030, .005), .001, 1)
        p.run('tread', [(0, 0), (.060, 0), (.060, -.004), (.004, -.004), (.004, -.038), (0, -.038)], (x1 - .006, y + .002, z), (x0 + .006, y + .002, z), (0, 1, 0))
        p.box('yellow', (3.89, y - .017, z + .0012), (x1 - x0 - .02, .030, .0022), .0008, 1)
        p.box('lume', (3.89, y + .0024, z - .010), (x1 - x0 - .06, .0016, .012), 0)
    # guard on the open side: posts on the web, knee rail, handrail coming round into the knee rail at both ends
    X = 3.268; zs = [21.72, 20.62, 19.52, 18.42, 17.34]
    for z in zs:
        y = nose(z); p.cyl('graphite', (X, y - .13, z), (X, y + .93, z), .0190, n=14, edge=.001); p.box('graphite', (3.318, y - .085, z), (.062, .13, .066), .004, 2)
        for dy in (-.04, .04): p.lathe('steel', [(.015, 0), (.015, .003), (.010, .003), (.010, .013), (0, .014)], 6, put(3.286, y - .085 + dy, z + .000, 0, 0, 90))
        p.ball('graphite', (X, y + .475, z), .0265, 12)
    a, b = zs[0] + .30, zs[-1] - .10; n = lambda z, h: (X, nose(z) + h, z)
    p.pipe('orange', [n(zs[0], .475), (X, nose(zs[0]) + .36, a + .05), (X, nose(zs[0]) + .80, a + .05), n(zs[0] - .02, .95), n(b, .95), (X, nose(b) + .95, b - .17), (X, nose(b) + .55, b - .17), n(b + .10, .475)], .0212, 14, .13, 7)
    p.pipe('graphite', [n(zs[0], .475), n(zs[-1], .475)], .0165, 12)
    # wall rail on brackets
    W = 4.372; p.pipe('orange', [(4.44, nose(21.7) + .80, 21.86), (W, nose(21.7) + .84, 21.82), (W, nose(21.55) + .90, 21.55), (W, nose(16.75) + .90, 16.75), (W, 4.93, 16.50), (4.44, 4.93, 16.46)], .0212, 14, .07, 6)
    for z in (21.2, 20.0, 18.8, 17.6): y = nose(z) + .90; p.pipe('graphite', [(W, y - .020, z), (W, y - .075, z), (4.452, y - .085, z)], .0075, 8, .03, 3); p.lathe('graphite', [(.032, 0), (.032, .006), (0, .007)], 14, put(4.452, y - .085, z, 0, 0, 90))
    # what the space underneath is used for: a locker, a coil of lashing, a fire bottle on the web, the stair's own light
    p.box('graphite', (3.91, .42, 17.62), (.86, .80, .92), .012, 3); p.box('graphite', (3.91, .84, 17.62), (.90, .035, .96), .008, 2)
    for k in range(2): p.door('graphite', 3.49 + k * .425, 3.905 + k * .425, .06, .80, 18.08, .016, .003, 'steel', 1 - 2 * k, 3)
    p.box('freight_grey', (3.90, .20, 18.88), (.72, .36, .52), .03, 3); p.box('dark', (3.90, .385, 18.88), (.74, .022, .54), .006); p.pull((3.90, .23, 19.142), .16, 'steel', .03)
    for k in range(4): p.lathe('orange_web', [(.13 + .011 * k, -.026), (.139 + .011 * k, -.026), (.139 + .011 * k, .026), (.13 + .011 * k, .026), (.13 + .011 * k, -.026)], 26, put(3.76, .422 + .0 * k, 18.88))
    p.pipe('dark', [(4.395, 2.98, 17.4), (4.395, 2.98, 16.6)], .011, 8); p.box('white', (3.89, 3.02, 16.72), (.70, .05, .09), .012, 3); p.lens('lamp_work', (0, 0, 0), .62, .055, put(3.89, 2.9945, 16.72, 90))
    return p

def flank():
    # The hull lining beside the stair: sandwich panels on a frame, with real gaps between them and a grab strip of light.
    p = Prop('hold_flank'); zs = [16.10, 17.62, 19.14, 20.66, 22.20]
    for y0, y1, m in ((.10, 1.28, 'alu'), (1.30, 2.86, 'white'), (3.22, 4.74, 'white'), (4.76, 6.10, 'white')):
        for a, b in zip(zs, zs[1:]):
            c = (4.499, (y0 + y1) / 2, (a + b) / 2); p.box(m, c, (.022, y1 - y0 - .012, b - a - .012), .004, 2)
            quads(p, 'steel', [((4.4872, y, z), (0, .0055, 0), (0, 0, .0055)) for y in (y0 + .05, y1 - .05) for z in (a + .06, (a + b) / 2, b - .06)] + [((4.4872, (y0 + y1) / 2, z), (0, .0055, 0), (0, 0, .0055)) for z in (a + .06, b - .06)])
    p.box('dark', (4.514, 3.1, 19.15), (.008, 6.0, 6.1), 0); p.box('graphite', (4.498, 3.04, 19.15), (.024, .34, 6.1), .004, 1)
    for k in range(3): p.box('white', (4.478, 3.05, 17.2 + k * 1.95), (.030, .075, 1.45), .010, 3); p.lens('lamp_cool', (0, 0, 0), 1.38, .040, put(4.4625, 3.05, 17.2 + k * 1.95, 0, -90))
    for y0, y1, m in ((.10, 1.28, 'alu'), (1.30, 2.50, 'white'), (2.52, 3.66, 'white')):     # the end of the bulkhead, between the switchboard and the hull
        p.box(m, (3.88, (y0 + y1) / 2, 16.095), (1.16, y1 - y0 - .012, .022), .004, 2); quads(p, 'steel', [((x, y, 16.1068), (.0055, 0, 0), (0, .0055, 0)) for y in (y0 + .05, y1 - .05) for x in (3.36, 3.88, 4.40)])
    for z in (17.62, 20.66): p.box('graphite', (4.497, 4.6, z), (.030, 3.1, .09), .006, 2); quads(p, 'dark', [((4.4815, 3.4 + .3 * i, z), (0, .009, 0), (0, 0, .009)) for i in range(9)])
    return p

def landing():
    # The mezzanine: 4 mm plate on beams, edged with a 300 mm channel, guarded, with the lower deck's lights hung under it.
    p = Prop('hold_deck'); y0, y1, ze, xa, xb = 3.70, 4.0, 19.205, -4.50, 3.285
    p.run('white', channel(.30, .085, .008), (xa, 3.85, ze), (xb + .06, 3.85, ze), (0, 1, 0)); p.run('white', channel(.30, .075, .008), (xb, 3.85, ze), (xb, 3.85, 16.42), (0, 1, 0))
    for x in (-2.6, 0., 2.0):
        p.box('white', (x, 3.85, ze + .013), (.24, .22, .009), .002, 1)
        for dx in (-.08, .08):
            for dy in (-.07, 0, .07): p.lathe('steel', [(.013, 0), (.013, .003), (.009, .003), (.009, .011), (0, .012)], 6, put(x + dx, 3.85 + dy, ze + .0175, 90))
    p.box('tread', (-.60, 4.004, 19.02), (7.70, .007, .36), .001, 1); p.box('yellow', (-.60, 4.006, 19.196), (7.72, .010, .030), .002, 1)
    # guard: tube 42, knee rail, toe plate, posts on bolted feet
    X, Z, H, K = 3.232, 19.135, 1.05, .52
    p.pipe('orange', [(-4.42, y1 + H, Z), (X, y1 + H, Z), (X, y1 + H, 17.36), (X, y1 + K, 17.36), (X, y1 + K, 17.9)], .0212, 14, .12, 7); p.pipe('graphite', [(-4.42, y1 + K, Z), (X, y1 + K, Z), (X, y1 + K, 17.45)], .0165, 12, .05, 4)
    for x in (-4.36, -3.10, -1.84, -.58, .68, 1.94, 3.10): p.cyl('graphite', (x, y1, Z), (x, y1 + H - .016, Z), .019, n=14, edge=.001); foot(p, x, y1 + .006, Z); p.ball('graphite', (x, y1 + K, Z), .0262, 12)
    for z in (18.35, 17.55): p.cyl('graphite', (X, y1, z), (X, y1 + H - .016, z), .019, n=14, edge=.001); foot(p, X, y1 + .003, z, .09, .12); p.ball('graphite', (X, y1 + K, z), .0262, 12)
    p.box('white', (-.60, y1 + .075, Z + .024), (7.66, .11, .006), .002, 1); p.box('white', (X + .022, y1 + .075, 18.25), (.006, .11, 1.78), .002, 1)
    # underside: deck pan with stiffeners, beams, a cable tray, pipes, three battens
    p.box('graphite', (-.6, 3.694, 17.62), (7.7, .010, 3.10), .001, 1)
    for x in (-3.72, -2.48, -1.24, 0., 1.24, 2.48): p.run('white', beam(.20, .10), (x, 3.590, 16.12), (x, 3.590, 19.19), (0, 1, 0))
    for z in (16.9, 17.7, 18.5): p.run('white', angle(.045, .045, .005), (-4.45, 3.645, z), (3.26, 3.645, z), (0, 1, 0))
    for x in (-3.1, -.62, 1.86):
        p.box('white', (x, 3.560, 17.75), (.16, .06, 1.30), .012, 3); p.lens('lamp_work', (0, 0, 0), .115, 1.22, put(x, 3.5285, 17.75, 90)); [p.box('graphite', (x, 3.62, z), (.035, .09, .02), .003) for z in (17.3, 18.2)]
    for k, (r, c) in enumerate(((.030, 'steel'), (.022, 'orange'), (.022, 'blue'), (.036, 'white'))):
        y = 3.44 - r; z = 16.42 + k * .11; p.pipe(c, [(-4.45, y, z), (3.20, y, z)], r, 14)
        for x in (-3.72, -1.24, 1.24): p.box('graphite', (x, 3.468, 16.60), (.05, .012, .52), .002, 1) if k == 0 else clamp(p, (x, y, z), r, 'x')
    for x in (-3.72, -1.24, 1.24): p.cyl('steel', (x, 3.46, 16.36), (x, 3.50, 16.36), .006, n=8); p.cyl('steel', (x, 3.46, 16.84), (x, 3.50, 16.84), .006, n=8)
    return p

def rack():
    # Boltless racking under the landing, port side: slotted posts, box beams, decks 1.24, 2.44 and 3.64 up as before.
    p = Prop('hold_rack'); p.ground = True; xa, xb, zs = -4.44, -3.90, (17.40, 19.50, 21.60)
    for z in zs:
        for x, q in ((xb, 1), (xa, -1)):
            p.run('graphite', [(-.034, -.028), (.034, -.028), (.034, .028), (.026, .028), (.026, -.021), (-.026, -.021), (-.026, .028), (-.034, .028)], (x, 0, z), (x, 3.80, z), (-q, 0, 0)); foot(p, x, 0, z, .11, .12)
        quads(p, 'dark', [((xb + .0286, .20 + .075 * k, z + dz), (0, .011, 0), (0, 0, .0075)) for k in range(47) for dz in (-.017, .017)])
        for k in range(5): y = .35 + k * .68; p.run('graphite', angle(.022, .022, .003), (xa, y, z), (xb, y + (.60 if k % 2 else 0), z), (0, 0, 1)); p.run('graphite', angle(.022, .022, .003), (xa, y + (0 if k % 2 else .60), z), (xb, y + .60 * (k % 2 == 0), z), (0, 0, 1)) if k % 2 == 0 else None
    for y in (1.24, 2.44, 3.64):
        for a, b in zip(zs, zs[1:]):
            for x in (xa, xb): p.box('orange', (x, y - .058, (a + b) / 2), (.036, .105, b - a - .075), .005, 2); [p.box('orange', (x + (.012 if x == xb else -.012), y - .055, z), (.018, .17, .05), .003, 1) for z in (a + .055, b - .055)]
            for k in range(7): w = (b - a - .09) / 7; p.box('steel', ((xa + xb) / 2, y - .006, a + .045 + w * (k + .5)), (.50, .012, w - .006), .003, 1)
        for z in (18.45, 20.55): p.box('white', (xb + .0195, y - .058, z), (.003, .060, .30), .001, 1)
    for z in (17.40, 21.60):                                 # end stops: a net frame of round bar
        for y in (1.55, 1.85, 2.75, 3.05): p.pipe('steel', [(xa, y, z), (xb, y, z)], .005, 6)
    p.box('yellow', (xb + .06, .17, 21.62), (.07, .34, .16), .012, 3)
    return p

def frame(p, z, tall=6.50):
    # Ring frame: a box column with flanged lightening holes, a crash guard where trolleys go by, a knee up to the truss.
    x0, x1 = 3.93, 4.43; w = .30
    p.box('graphite', (x0 + .012, tall / 2 + .02, z), (.024, tall - .04, w), .004, 2); p.box('graphite', (x1 - .02, tall / 2, z), (.03, tall, w + .06), .004, 1)
    for q in (-1, 1):
        p.box('graphite', ((x0 + x1) / 2, tall / 2, z + q * .105), (x1 - x0 - .04, tall, .012), .001, 1)
        for k in range(8):
            y = .62 + k * .78
            if 2.65 < y < 3.45 or y > 6.2: continue
            m = put((x0 + x1) / 2 - .01, y, z + q * .111, 90 if q > 0 else -90); p.lathe('graphite', [(.112, 0), (.110, .010), (.098, .013), (.090, .008), (.088, -.004)], 24, m); p.lathe('dark', [(.090, .0012), (0, .0012)], 24, m)
        for y in (.36, 1.9, 3.7, 5.3): p.box('graphite', ((x0 + x1) / 2, y, z + q * .128), (x1 - x0 - .05, .010, .040), .001, 1)
    p.box('graphite', ((x0 + x1) / 2 - .03, .012, z), (.60, .024, .46), .004, 1)
    for x in (3.92, 4.22):
        for q in (-1, 1): p.lathe('steel', [(.022, 0), (.022, .004), (.016, .004), (.016, .018), (.010, .019), (.010, .040), (0, .041)], 6, put(x - .02, .024, z + q * .19))
    p.box('orange', (x0 - .010, 1.02, z), (.030, .86, .24), .012, 3); [p.box('dark', (x0 - .0262, .72 + k * .15, z), (.002, .060, .235), .0005, 1) for k in range(5)]
    [p.lathe('steel', [(.012, 0), (.012, .002), (0, .003)], 10, put(x0 - .025, y, z, 0, 0, 90)) for y in (.63, 1.41)]
    for q in (-1, 1): p.slab('graphite', [(3.95, 4.95), (3.95, 5.20), (3.02, 6.42), (3.02, 6.66), (3.98, 6.66), (4.40, 6.50), (4.40, 4.95)], z + q * .10 - .006, z + q * .10 + .006, .001, 1)
    d = Vector((3.02 - 3.95, 6.50 - 4.98, 0)); p.run('graphite', flat(.30, .014), (3.945, 4.98, z), (3.012, 6.50, z), (-1, -.6, 0)); p.lathe('dark', [(.13, .0062), (0, .0062)], 26, put(3.98, 6.12, z + .10, 90)); p.lathe('graphite', [(.15, .006), (.148, .015), (.132, .016), (.130, .004)], 26, put(3.98, 6.12, z + .10, 90))

FR = (23.63, 26.38, 29.13, 31.54)
def wall(name, q, start):
    """One side of the hold, seen from inside. Built for starboard and mirrored for port."""
    p = Prop(name); p.ground = True; p.at = Matrix.Diagonal((q, 1, 1, 1)); face = lambda x, y, z: put(x, y, z, 0, -90)
    for z in FR: frame(p, z)
    bays = [(a + .19, b - .19) for a, b in zip((start - .19,) + FR, FR)]
    for n, (a, b) in enumerate(bays):
        w, c = b - a, (a + b) / 2
        if w < .5: continue
        # kick plates in alclad, riveted along their edges and dished where they have been hit
        m = max(1, round(w / 1.2)); s = w / m
        for k in range(m):
            zc = a + s * (k + .5); p.box('alu', (4.395, .64, zc), (.010, 1.08, s - .008), .002, 1)
            quads(p, 'steel', [((4.3892, y, zc - s / 2 + .035 + (s - .07) * i / 9), (0, .0042, 0), (0, 0, .0042)) for y in (.13, 1.15) for i in range(10)] + [((4.3892, .13 + 1.02 * i / 9, zc + e * (s / 2 - .03)), (0, .0042, 0), (0, 0, .0042)) for i in range(1, 9) for e in (-1, 1)])
        p.run('alu', [(0, 0), (.055, 0), (.055, .012), (.034, .012), (.034, .034), (.021, .034), (.021, .012), (0, .012)], (4.37, 1.225, a), (4.37, 1.225, b), (-1, 0, 0)); quads(p, 'dark', [((4.3352, 1.2525, a + .06 + .05 * i), (0, .0055, 0), (0, 0, .009)) for i in range(int((w - .1) / .05))])
        p.box('rubber', (4.36, .045, c), (.08, .09, w), .012, 2)
        # longitudinals: rolled Z sections, the lining is tied between them
        for y in (1.40, 2.66, 3.46, 4.98, 6.36): p.run('white', [(0, 0), (.05, 0), (.05, .004), (.004, .004), (.004, .066), (.046, .066), (.046, .070), (0, .070)], (4.40, y, b), (4.40, y, a), (-1, 0, 0))
        cols = max(2, round(w / .42))
        for y0, y1, r in ((1.46, 2.62, 3), (3.52, 4.94, 4), (5.04, 6.32, 3)): p.quilt('quilt', w - .03, y1 - y0, cols, r, .050, face(4.405, (y0 + y1) / 2, c), n * 7 + int(y0 * 10) + (3 if q < 0 else 0))
        for y in (1.43, 2.69, 3.49, 5.01): quads(p, 'steel', [((4.3292, y, a + w * (i + .5) / (cols * 2)), (0, .008, 0), (0, 0, .008)) for i in range(cols * 2)])
        # services: an open tray with looms and pipes, its lamps underneath, an outlet in every bay
        p.run('graphite', [(0, 0), (.20, 0), (.20, .055), (.196, .055), (.196, .004), (.004, .004), (.004, .055), (0, .055)], (4.40, 3.16, a), (4.40, 3.16, b), (0, 1, 0)) if 0 else p.box('graphite', (4.30, 3.155, c), (.20, .006, w), .001, 1); p.box('graphite', (4.203, 3.185, c), (.006, .066, w), .001, 1)
        for k, (r, col) in enumerate(((.026, 'dark'), (.020, 'orange'), (.024, 'dark'), (.016, 'blue'), (.020, 'dark'))): p.pipe(col, [(4.375 - k * .036, 3.158 + r, a - .05), (4.375 - k * .036, 3.160 + r + .003 * (k % 2), c), (4.375 - k * .036, 3.158 + r, b + .05)], r, 8)
        for k in range(max(2, round(w / .7))): z = a + w * (k + .5) / max(2, round(w / .7)); p.box('steel', (4.30, 3.225, z), (.205, .006, .022), .001, 1); p.box('graphite', (4.31, 3.118, z), (.18, .07, .012), .002, 1)
        for k, (r, col) in enumerate(((.022, 'steel'), (.028, 'white'), (.018, 'orange'))):
            p.pipe(col, [(4.36, 2.94 - k * .085, a - .05), (4.36, 2.94 - k * .085, b + .05)], r, 12); [clamp(p, (4.36, 2.94 - k * .085, z), r) for z in (a + .35, b - .35)]
        p.box('white', (4.235, 3.105, c), (.085, .045, min(w - .5, 1.9)), .012, 3); p.lens('lamp_cool', (0, 0, 0), .055, min(w - .56, 1.84), put(4.235, 3.0815, c, 90))
        z = a + .30; p.box('graphite', (4.32, 2.30, z), (.10, .26, .19), .010, 3); [p.lathe(col, [(.030, 0), (.034, .004), (.034, .020), (.026, .026), (0, .026)], 18, put(4.27, 2.36 - e * .11, z, 0, 0, 90)) for e, col in enumerate(('orange', 'blue'))]; p.pipe('steel', [(4.35, 2.43, z), (4.35, 2.72, z)], .011, 10)
    p.at = Matrix.Identity(4); return p

def switchboard(p, q, Z):
    """Carcass on a plinth, two doors, meters, louvres, isolator, glands and conduit out of the top."""
    x = q * 2.27; p.box('graphite', (x, .05, Z + .13), (1.14, .10, .26), .004); p.box('white', (x, 1.28, Z + .13), (1.17, 2.36, .28), .008, 2)
    for e in (-1, 1):
        m = put(x + e * .2875, 0, Z + .27); p.box('white', (x + e * .2875, .62, Z + .278), (.555, 1.00, .018), .005, 3); [p.box('dark', (x + e * .2875, .34 + k * .036, Z + .2866), (.40, .011, .004), .001, 1) for k in range(7)]; [p.box('white', (x + e * .2875, .350 + k * .036, Z + .291), (.41, .010, .012), .002, 1, None) for k in range(7)]
        [p.cyl('steel', (x + e * .570, y - .035, Z + .284), (x + e * .570, y + .035, Z + .284), .009, n=10) for y in (.24, 1.00, 1.28, 2.32)]; p.slab('steel', rrect(.026, .11, .010), 0, .012, .002, 2, put(x + e * .055, .74, Z + .287)); p.box('dark', (x + e * .055, .755, Z + .303), (.013, .055, .010), .003)
    p.box('white', (x, 1.80, Z + .278), (1.13, 1.28, .018), .006, 3); p.box('dark', (x - .12, 1.86, Z + .287), (.80, .56, .010), .012, 3); p.lens('screen2' if q < 0 else 'screen0', (x - .12, 1.86, Z + .2925), .74, .46)
    for k in range(6): p.box('graphite', (x + .435, 2.08 - k * .085, Z + .290), (.10, .055, .012), .004, 2); p.lathe('steel', [(.007, 0), (.006, .022), (.0045, .026), (0, .027)], 10, put(x + .435, 2.08 - k * .085, Z + .296, 72)); p.lens('lamp_mint' if (k * 3 + q) % 4 else 'lamp_amber', (x + .505, 2.08 - k * .085, Z + .2885), .014, .014)
    [(p.lathe('graphite', [(.055, 0), (.058, .004), (.058, .016), (.050, .020), (.049, .015)], 24, put(x - .42 + k * .15, 2.29, Z + .286, 90)), p.lathe('ceramic', [(.049, .012), (0, .012)], 20, put(x - .42 + k * .15, 2.29, Z + .286, 90)), p.box('red', (x - .42 + k * .15 + .010, 2.30, Z + .2995), (.004, .055, .001), 0, 1, put(0, 0, 0))) for k in range(3)]
    p.lathe('red', [(.048, 0), (.048, .02), (.030, .026), (.030, .05), (0, .05)], 20, put(x + .20, 1.38, Z + .287, 90)); p.box('red', (x + .20, 1.38, Z + .345), (.022, .10, .022), .006, 3); p.slab('yellow', rrect(.15, .15, .012), 0, .003, .0008, 1, put(x + .20, 1.38, Z + .286))
    for k, (r, c) in enumerate(((.030, 'graphite'), (.022, 'graphite'), (.022, 'orange'), (.030, 'graphite'), (.016, 'blue'))): xx = x - .40 + k * .19; p.pipe(c, [(xx, 2.46, Z + .13), (xx, 3.35, Z + .13), (xx, 3.46, Z + .30)], r, 12, .09, 5); p.lathe('steel', [(r + .010, 0), (r + .010, .022), (r + .003, .034)], 12, put(xx, 2.46, Z + .13)); p.box('graphite', (xx, 2.98, Z + .075), (r * 2 + .05, .035, .12), .004)

def bulkhead():
    # Forward bulkhead, z = 16.08: plating on T stiffeners, a pressure door coaming, two switchboards beside it.
    p = Prop('hold_fore'); p.ground = True; Z = 16.085; f = lambda x, y, z=Z: put(x, y, z)
    for x0, x1 in ((-4.50, -3.05), (3.05, 3.30)): p.box('white', ((x0 + x1) / 2, 1.90, Z + .005), (x1 - x0, 3.56, .010), .002, 1)
    for q in (-1, 1): p.box('white', (q * 2.05, 3.08, Z + .005), (1.98, 1.20, .010), .002, 1); p.box('white', (q * 1.37, 1.27, Z + .005), (.62, 2.40, .010), .002, 1); [p.lathe('steel', [(.009, 0), (.007, .004), (0, .005)], 8, put(q * 1.40, .25 + k * .30, Z + .010, 90)) for k in range(8)]
    p.box('white', (0, 3.30, Z + .005), (2.1, .78, .010), .002, 1)
    for x in (-4.1, -3.5, -2.9, 2.9, 3.24): p.run('white', [(-.005, 0), (.005, 0), (.005, .07), (.035, .07), (.035, .08), (-.035, .08), (-.035, .07), (-.005, .07)], (x, .1, Z + .01), (x, 3.45, Z + .01), (0, 0, 1))
    # coaming: 60 mm frame with rounded corners standing 180 mm proud, gasket, dogs
    def ring(w, h, r, z0, z1, mat, t):
        o = [(x, y + h / 2) for x, y in rrect(w, h, r, 8)]; i = [(x, y + h / 2) for x, y in rrect(w - 2 * t, h - 2 * t, max(.01, r - t), 8)]; bm = bmesh.new(); n = len(o)
        v = [[bm.verts.new((x, y, z)) for x, y in ring_] for ring_, z in ((o, z0), (o, z1 - .008), ([(x * (1 - .008 / w), y) for x, y in o], z1), ([(x * (1 + .006 / w), y) for x, y in i], z1), (i, z1 - .008), (i, z0))]
        for a, b in zip(v, v[1:]):
            for k in range(n): bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return bm
    p.take(ring(2.24, 2.78, .30, 0, .20, 'graphite', .10), 'graphite', put(0, -.10, Z)); p.take(ring(2.30, 2.81, .33, .10, .145, 'orange', .05), 'orange', put(0, -.10, Z)); p.take(ring(2.07, 2.69, .24, .195, .212, 'rubber', .022), 'rubber', put(0, -.10, Z))
    p.box('steel', (0, .012, Z + .10), (1.86, .024, .24), .006, 2); quads(p, 'dark', [((-.85 + k * .085, .0246, Z + .10), (.010, 0, 0), (0, 0, .09)) for k in range(21)])
    for q in (-1, 1):
        for y in (.55, 1.25, 1.95): p.box('steel', (q * 1.065, y, Z + .214), (.10, .055, .028), .008, 3); p.cyl('steel', (q * 1.10, y, Z + .20), (q * 1.10, y, Z + .245), .019, n=14); p.pipe('orange', [(q * 1.10, y, Z + .235), (q * 1.16, y - .02, Z + .245), (q * 1.17, y - .15, Z + .24)], .010, 10, .03)
    for x in (-.62, 0, .62): p.box('steel', (x, 2.63, Z + .214), (.055, .09, .028), .008, 3)
    p.box('graphite', (0, 2.90, Z + .13), (1.46, .26, .18), .014, 3); p.box('dark', (0, 2.90, Z + .222), (1.38, .19, .004), .001, 1)
    for q in (-1, 1): switchboard(p, q, Z)
    # the same bulkhead above the landing: lagging in frames either side of the corridor, a bottle and a handset on it
    for q in (-1, 1):
        for a, b in ((1.42, 2.44), (2.46, 3.46), (3.48, 4.46)):
            x, w = q * (a + b) / 2, b - a; p.box('alu', (x, 4.44, Z + .012), (w - .012, .84, .020), .003, 2); p.quilt('quilt', w - .03, 1.10, 3, 3, .045, put(x, 5.46, Z + .008), int(a * 10) + 40 * (q > 0)); p.quilt('quilt', w - .03, 1.02, 3, 3, .045, put(x, 6.58, Z + .008), int(a * 10) + 90 + 40 * (q > 0))
            quads(p, 'steel', [((x + e * (w / 2 - .05), y, Z + .0226), (.0055, 0, 0), (0, .0055, 0)) for e in (-1, 0, 1) for y in (4.08, 4.80)])
        for y in (4.885, 6.035, 7.12): p.run('white', [(0, 0), (.05, 0), (.05, .004), (.004, .004), (.004, .050), (.046, .050), (.046, .054), (0, .054)], (q * 4.48 if q > 0 else q * 1.40, y - .027, Z + .004), (q * 1.40 if q > 0 else q * 4.48, y - .027, Z + .004), (0, 0, 1)) if 0 else p.box('white', (q * 2.94, y, Z + .035), (3.08, .055, .060), .006, 2)
        for a in (2.45, 3.47): p.box('white', (q * a, 5.56, Z + .030), (.045, 3.0, .050), .006, 2)
        p.box('graphite', (q * 1.33, 5.60, Z + .05), (.15, 3.2, .12), .010, 2); p.box('orange', (q * 1.33, 5.12, Z + .115), (.13, .40, .016), .006, 2); [p.lathe('steel', [(.012, 0), (.011, .004), (0, .005)], 8, put(q * 1.33, y, Z + .110, 90)) for y in (4.2, 4.7, 5.6, 6.1, 6.6, 7.0)]
        p.box('rubber', (q * 2.94, 4.06, Z + .03), (3.08, .11, .02), .005, 1)
    p.lathe('red', [(0, 0), (.060, .004), (.066, .02), (.066, .36), (.050, .41), (.022, .43), (.022, .47), (0, .47)], 22, put(-1.95, 4.30, Z + .11)); p.box('graphite', (-1.95, 4.50, Z + .035), (.10, .30, .05), .006); p.box('graphite', (-1.95, 4.79, Z + .12), (.035, .04, .10), .006, 2); p.pipe('dark', [(-1.95, 4.76, Z + .13), (-2.04, 4.66, Z + .13), (-2.03, 4.42, Z + .12)], .010, 8, .05, 5)
    p.box('graphite', (1.95, 5.30, Z + .07), (.20, .30, .09), .014, 3); p.pipe('dark', [(1.92, 5.20, Z + .135), (1.92, 5.42, Z + .135)], .020, 12); p.box('dark', (1.92, 5.42, Z + .125), (.05, .06, .04), .012, 3); p.box('dark', (1.92, 5.20, Z + .125), (.05, .06, .04), .012, 3); p.lens('lamp_mint', (2.00, 5.40, Z + .1155), .010, .010)
    return p

def aft():
    # Aft bulkhead beside the freight lock: two stacks of stowage drawers in a frame.
    p = Prop('hold_aft'); p.ground = True; Z = 31.90
    for q in (-1, 1):
        x = q * 2.90; F = lambda *a: put(*a, 0, 180, 0)
        for e in (-1, 1): p.run('graphite', channel(.30, .07, .008), (x + e * .575, .02, Z - .15), (x + e * .575, 5.92, Z - .15), (0, 0, 1)) if e * q > 0 else p.run('graphite', channel(.30, .07, .008), (x + e * .575, 5.92, Z - .15), (x + e * .575, .02, Z - .15), (0, 0, 1))
        p.box('dark', (x, 2.97, Z - .02), (1.10, 5.86, .03), .002, 1); p.box('graphite', (x, 5.93, Z - .15), (1.22, .05, .32), .008, 2); p.box('graphite', (x, .05, Z - .15), (1.16, .10, .28), .006, 2)
        for j in range(5):
            y = .66 + j * 1.15
            p.box('orange', (x, y, Z - .285), (1.055, 1.085, .035), .012, 3); p.box('orange', (x, y + .12, Z - .306), (.90, .66, .010), .010, 2); [p.box('orange', (x, y - .37 + k * .07, Z - .306), (.90, .030, .014), .006, 2) for k in range(2)]
            p.box('dark', (x, y + .30, Z - .3115), (.38, .10, .004), .012, 3); p.pipe('steel', [(x - .15, y + .32, Z - .305), (x - .15, y + .30, Z - .345), (x + .15, y + .30, Z - .345), (x + .15, y + .32, Z - .305)], .008, 10, .02)
            for e in (-1, 1): p.box('steel', (x + e * .47, y + .44, Z - .312), (.055, .085, .020), .006, 2); p.box('steel', (x + e * .47, y - .44, Z - .312), (.055, .085, .020), .006, 2); p.cyl('steel', (x + e * .49, y - .02, Z - .308), (x + e * .49, y + .10, Z - .308), .008, n=10)
            p.box('white', (x - .28, y + .02, Z - .3125), (.22, .13, .003), .001, 1); p.box('dark', (x, y + .565, Z - .20), (1.09, .040, .20), .004, 1)
    return p

def floor():
    # On the deck: two cargo rails to run a pallet on, tie-down rings in pans, trolley guards along the edge of the walkway.
    p = Prop('hold_floor'); p.ground = True
    for q in (-1, 1):
        x = q * 1.327; p.run('alu', [(-.13, 0), (.13, 0), (.118, .012), (.045, .012), (.040, .004), (-.040, .004), (-.045, .012), (-.118, .012)], (x, 0, 16.6), (x, 0, 21.96), (0, 1, 0))        # the ramp opening starts at 22
        quads(p, 'dark', [((x, .0045, 16.72 + .125 * k), (.021, 0, 0), (0, 0, .034)) for k in range(42)]); [p.lathe('steel', [(.010, 0), (.008, .003), (0, .003)], 8, put(x + e * .085, .012, 16.9 + k * .75)) for k in range(7) for e in (-1, 1)]
        # rail between the walkway and the lashed cargo
        X = q * 3.30; zs = [23.30 + 1.66 * k for k in range(6)]
        for z in zs: p.cyl('graphite', (X, 0, z), (X, 1.05, z), .024, n=14, edge=.001); foot(p, X, 0, z, .11, .16); p.ball('graphite', (X, .55, z), .031, 12)
        p.pipe('orange', [(X, .55, zs[0]), (X, .55, zs[0] - .10), (X, 1.05, zs[0] - .10), (X, 1.05, zs[-1] + .02)], .0225, 14, .08, 6); p.pipe('graphite', [(X, .55, zs[0]), (X, .55, zs[-1])], .0175, 12)
        for z in zs[:-1]: p.quilt('net', 1.50, .42, 12, 4, .003, put(X, .80, z + .83, 0, 90), 1, 1) if 0 else None
        for k in range(2):
            for xx in (q * 2.35,):
                z = 17.6 + k * 3.1; p.lathe('steel', [(.075, .001), (.072, .007), (.058, .008), (.055, .0025), (0, .0015)], 24, put(xx, 0, z)); p.pipe('steel', [(xx - .032, .010, z), (xx - .032, .010, z + .035), (xx + .032, .010, z + .035), (xx + .032, .010, z), (xx - .030, .010, z)], .0055, 8, .02, 4)
    return p

def ramp():
    # The leaf, in its own frame: hinge at z = 0, walking face at y = 0, 10 m long. Chequer plate between bolted cleats.
    p = Prop('ramp_leaf')
    for k in range(5):
        for q in (-1, 1): p.box('tread', (q * 1.125, .006, 1.12 + k * 1.94), (2.238, .012, 1.928), .003, 1); [p.lathe('steel', [(.014, 0), (.011, .003), (0, .0032)], 8, put(q * (1.125 + e * 1.07), .012, 1.12 + k * 1.94 + d * .30)) for e in (-1, 1) for d in (-3, -1, 1, 3)]
    for k in range(26): z = .34 + k * .372; p.run('steel', [(-.026, 0), (.026, 0), (.020, .020), (-.020, .020)], (-2.14, .012, z), (2.14, .012, z), (0, 1, 0)); [p.lathe('graphite', [(.013, 0), (.010, .007), (0, .008)], 8, put(x, .032, z)) for x in (-1.9, -.65, .65, 1.9)]
    for q in (-1, 1):
        p.run('alu', [(-.055, 0), (.055, 0), (.055, .018), (.018, .018), (.018, .012), (-.018, .012), (-.018, .018), (-.055, .018)], (q * 2.30, .002, .20), (q * 2.30, .002, 9.80), (0, 1, 0)); [p.lens('lume_lamp', (0, 0, 0), .030, 1.10, put(q * 2.30, .0146, .85 + k * 1.2, -90)) for k in range(8)]
        p.box('yellow', (q * 2.60, .004, 5.0), (.34, .008, 9.6), .002, 1); quads(p, 'dark', [((q * 2.60, .0084, .45 + k * .40), (.168, 0, .10 * q), (0, 0, .075)) for k in range(24)])
        for k in range(4): z = 1.6 + k * 2.2; p.lathe('steel', [(.075, .001), (.072, .008), (.058, .009), (.055, .003), (0, .002)], 24, put(q * 2.42, .008, z)); p.pipe('steel', [(q * 2.42 - .032, .014, z), (q * 2.42 - .032, .014, z + .035), (q * 2.42 + .032, .014, z + .035), (q * 2.42 + .032, .014, z), (q * 2.42 - .03, .014, z)], .0055, 8, .02, 4)
        # guard: posts in sockets on the kerb channel, two rails, a chain at the foot
        # Leave one post bay open on starboard for the foot of the stair.
        # The moving guard collider in kestrel_interior.gd uses the same pitch.
        first = 1 if q > 0 else 0
        start = first * 1.365
        X = q * 2.81
        p.run('graphite', channel(.20, .075, .008), (X - q * .04, .10, .10 + start if q > 0 else 9.9), (X - q * .04, .10, 9.9 if q > 0 else .10), (0, 1, 0))
        zs = [.22 + k * 1.365 for k in range(first, 8)]
        for z in zs:
            p.lathe('graphite', [(.034, 0), (.034, .15), (.030, .156), (.024, .156)], 16, put(X, .02, z)); p.cyl('graphite', (X, .05, z), (X, 1.10, z), .0225, n=14, edge=.001); p.ball('graphite', (X, .60, z), .030, 12); p.box('graphite', (X, .024, z), (.13, .014, .15), .003, 1); p.cyl('steel', (X - .045, .115, z), (X + .045, .115, z), .006, n=8)
        p.pipe('orange', [(X, .60, zs[0]), (X, .60, .08 + start), (X, 1.10, .08 + start), (X, 1.10, 9.92), (X, .60, 9.92), (X, .60, zs[-1])], .0225, 14, .11, 7); p.pipe('graphite', [(X, .60, zs[0]), (X, .60, zs[-1])], .0175, 12)
        for z in zs[:-1]: p.lens('lamp_step', (0, 0, 0), .24, .030, put(X - q * .0486, .135, z + .68, 0, -90 * q)); p.box('graphite', (X - q * .044, .135, z + .68), (.008, .050, .28), .004, 2)
    # the end the foot slides out of: a deep channel with a painted face, buffers, marker lamps and a hydraulic line
    p.box('girder', (0, -.30, 9.985), (6.30, .56, .030), .006, 2); [p.box('girder', (0, y, 10.04), (6.30, .030, .13), .006, 2) for y in (-.03, -.575)]
    for k in range(13): x = -2.88 + k * .48; p.slab('yellow' if k % 2 else 'dark', [(-.24 - .06, -.10), (.24 - .06, -.10), (.24 + .06, .10), (-.24 + .06, .10)], 0, .004, 0, 1, put(x, -.17, 10.0005))
    for k in range(8): p.box('girder', (-2.8 + k * .8, -.30, 10.03), (.016, .52, .09), .001, 1); p.lathe('steel', [(.020, 0), (.020, .005), (.014, .005), (.014, .015), (0, .016)], 6, put(-2.4 + k * .69, -.48, 10.001, 90))
    for q in (-1, 1): p.box('rubber', (q * 2.62, -.42, 10.06), (.30, .16, .12), .03, 3); p.box('graphite', (q * 3.02, -.20, 10.03), (.12, .16, .07), .015, 3); p.lens('lamp_amber', (q * 3.02, -.20, 10.0655), .07, .10); p.pipe('dark', [(q * 1.7, -.10, 9.98), (q * 1.7, -.24, 10.10), (q * 1.9, -.40, 10.10), (q * 2.0, -.55, 10.02)], .016, 10, .08, 5)
    for k in range(9):                                         # hinge knuckles at the sill
        x = -2.4 + k * .6; p.cyl('steel', (x - .14, .0, .03), (x + .14, .0, .03), .034, n=18); p.box('steel', (x, .006, .12), (.24, .014, .16), .003, 1)
    return p
def toe():
    # The sliding foot, in the RAMP_EXT node's frame: 4.8 m wide, 5.8 m long, top at y = .12.
    p = Prop('ramp_toe'); y = .122
    for k in range(3):
        for q in (-1, 1): p.box('tread', (q * 1.05, y + .004, .97 - 5.50 + 1.94 * k + .10), (2.09, .010, 1.92), .003, 1)
    for k in range(15): z = -5.30 + k * .372; p.run('steel', [(-.026, 0), (.026, 0), (.020, .018), (-.020, .018)], (-1.96, y + .009, z), (1.96, y + .009, z), (0, 1, 0)); [p.lathe('graphite', [(.013, 0), (.010, .006), (0, .007)], 8, put(x, y + .027, z)) for x in (-1.7, -.6, .6, 1.7)]
    for q in (-1, 1):
        p.run('alu', [(-.055, 0), (.055, 0), (.055, .018), (.018, .018), (.018, .012), (-.018, .012), (-.018, .018), (-.055, .018)], (q * 2.10, y + .008, -5.3), (q * 2.10, y + .008, .1), (0, 1, 0)); [p.lens('lume_lamp', (0, 0, 0), .030, 1.10, put(q * 2.10, y + .0206, -4.6 + k * 1.2, -90)) for k in range(4)]
        p.run('graphite', channel(.25, .06, .010), (q * 2.40, .0, -5.4 if q > 0 else .20), (q * 2.40, .0, .20 if q > 0 else -5.4), (0, 1, 0))
        [p.lathe('steel', [(.020, 0), (.020, .004), (.013, .004), (.013, .014), (0, .015)], 6, put(q * 2.408, .0, -5.1 + k * .85, 0, 0, -90 * q)) for k in range(7)]
    # feathered toe: hinged steel lip with a painted edge
    p.slab('steel', [(-.02, .135), (-.02, .06), (.55, -.150), (.60, -.150), (.60, -.138)], -2.42, 2.42, .004, 2, put(0, 0, .16) @ rot(0, -90)); p.cyl('steel', (-2.40, .10, .15), (2.40, .10, .15), .030, n=16)
    return p
parts = [stair, flank, landing, rack, lambda: wall('hold_side_s', 1, 22.3), lambda: wall('hold_side_p', -1, 19.35), bulkhead, aft, floor, ramp, toe]
if __name__ == '__main__':
    want = [a for a in sys.argv[1:] if not a.startswith('-')]
    for f in parts: f()
    ship(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'assets', 'aboard', 'hold_kit.glb'))
