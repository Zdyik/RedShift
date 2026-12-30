"""The corridor on the Kestrel's living deck: panels on frames, grilles, handrails, cable trays, door coamings.

    python art/passage.py             writes game/assets/aboard/passage_kit.glb

In the ship's frame. The wall behind stands at x = 1.22 and the deck at y = 4; nothing comes further in than what
was there before, so people and doors clear it as they always did.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hold import *
from passage_fittings import fit_bank
Y, X = 4., 1.215
SPANS = ((-24.68, -19.98), (-17.86, -6.06), (-3.94, 8.44), (10.56, 15.75)); DOORS = (-18.92, -5., 9.5)
# The pressure frames separate whole modules, not individual doors.
RIBS = tuple(a+(b-a)*j/n for a,b in SPANS for n in [round((b-a)/2.32)] for j in range(1,n)) + (-24.68,15.75)
def face(z, q): return put(q * X, Y, z, 0, -90 * q)                 # a panel's own frame: x along the wall, y up, +z into the corridor
def bay(p, z, w, q, n, number):
    """One bay, w metres long: lockers above, a rub strip and a rail, return-air grille or hatch below."""
    keep = p.at; p.at = face(z, q); h = w / 2
    p.box('graphite', (0, 1.36, .008), (w - .01, 2.70, .016), 0)
    fit_bank(p,w,number,q,n)
    # above the lockers: a sloping cove with a perforated face, and the tray and pipes the panels hide
    a, b = Vector((0, 2.575, .020)), Vector((0, 3.045, .455)); d = (b - a).normalized(); nrm = Vector((0, -d.z, d.y)) if 0 else Vector((0, -(b.z - a.z), (b.y - a.y))).normalized(); m = Matrix.Translation((a + b) / 2) @ Matrix(((1, 0, 0), (0, d.y, nrm.y), (0, d.z, nrm.z))).to_4x4()
    p.box('white', (0, 0, 0), (w - .012, (b - a).length, .020), .006, 2, m); quads(p, 'dark', [(m @ Vector((-h + .16 + i * .055, -.18 + j * .055, .0104)), m.to_3x3() @ Vector((.0075, 0, 0)), m.to_3x3() @ Vector((0, .0075, 0))) for i in range(int((w - .30) / .055)) for j in range(7) if abs(-.18 + j * .055) > .03 or True])
    p.box('graphite', (0, 0, .018), (min(1.35, w - .6), .072, .020), .006, 2, m); p.lens('lamp_cool', (0, 0, 0), min(1.35, w - .6) - .03, .046, m @ put(0, 0, .0285))
    p.at = keep
def rib(p, z):
    """A pressure frame: bent plate with a flange, holes in the web where it is deep, a bolted joint at each knee."""
    q = [(1.215, 0), (1.215, 2.52), (.700, 3.10), (0, 3.10)]; full = [(x, y) for x, y in q] + [(-x, y) for x, y in q[-2::-1]]; deep = .115
    inner = [(1.215 - deep, 0), (1.215 - deep, 2.47), (.655, 2.985), (0, 2.985)]; ii = [(x, y) for x, y in inner] + [(-x, y) for x, y in inner[-2::-1]]
    for e in (-1, 1):
        bm = bmesh.new(); a = [bm.verts.new((x, Y + y, z + e * .055)) for x, y in full]; b = [bm.verts.new((x, Y + y, z + e * .055)) for x, y in ii]
        for i in range(len(a) - 1): bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.normal_update()
        if bm.faces[0].normal if False else (list(bm.faces)[0].normal.z * e < 0): bmesh.ops.reverse_faces(bm, faces=bm.faces)
        p.take(bm, 'graphite')
    bm = bmesh.new(); pr = [(-.085, 0), (.085, 0), (.085, .010), (-.085, .010)]; rows = []
    for i, (x, y) in enumerate(ii):
        u = Vector((ii[max(i - 1, 0)][0], ii[max(i - 1, 0)][1])); v = Vector((ii[min(i + 1, len(ii) - 1)][0], ii[min(i + 1, len(ii) - 1)][1])); t = (v - u).normalized(); n_ = Vector((-t.y, t.x)); n_ = n_ if n_.dot(Vector((-x, 1.5 - y))) > 0 else -n_
        rows.append([bm.verts.new((x + n_.x * h, Y + y + n_.y * h, z + s)) for s, h in pr])
    for a, b in zip(rows, rows[1:]):
        for i in range(4): bm.faces.new((a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i]))
    bm.faces.new(rows[0]); bm.faces.new(rows[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.bevel(bm, geom=[e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-4 and len(e.link_faces) == 2 and e.calc_length() > .05], offset=.003, segments=2, profile=.5, affect='EDGES'); p.take(bm, 'graphite')
    for q_ in (-1, 1):
        for y in (.35, .75, 1.60, 2.00, 2.35): [p.lathe('dark', [(.030, 0), (0, 0)], 16, put(q_ * 1.160, Y + y, z + e * .0555, 90 * e)) for e in (-1, 1)]; [p.lathe('graphite', [(.036, 0), (.034, .005), (.029, .005), (.028, 0)], 16, put(q_ * 1.160, Y + y, z + e * .055, 90 * e)) for e in (-1, 1)]
        p.box('orange', (q_ * 1.082, Y + 1.12, z), (.022, .36, .150), .009, 3); p.box('graphite', (q_ * 1.15, Y + .010, z), (.16, .020, .21), .003, 1); [p.lathe('steel', [(.013, 0), (.013, .003), (.009, .003), (.009, .011), (0, .012)], 6, put(q_ * 1.13, Y + .020, z + e * .082)) for e in (-1, 1)]
        for (x, y) in ((1.095, 2.40), (.70, 2.935)): [p.lathe('steel', [(.010, 0), (.010, .003), (.007, .003), (.007, .009), (0, .010)], 6, put(q_ * x, Y + y, z + e * .062, 0, 0, 90 * q_)) for e in (-1, 1)]
def coaming(p, z, q):
    """Round a sliding door, on the corridor side: rolled frame, gasket, sill, a call panel."""
    W_, H_ = 1.62, 2.44; keep = p.at; p.at = face(z, q); o = [(x, y + H_ / 2) for x, y in rrect(W_, H_ + .10, .10, 6)]; i = [(x, y + H_ / 2 - .04) for x, y in rrect(W_ - .24, H_ - .10, .06, 6)]; bm = bmesh.new(); n = len(o)
    v = [[bm.verts.new((x, y, zz)) for x, y in r_] for r_, zz in ((o, .0), (o, .064), ([(x * .985, y) for x, y in o], .076), ([(x * 1.02, y) for x, y in i], .076), (i, .064), (i, -.04))]
    for a, b in zip(v, v[1:]):
        for k in range(n): bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); p.take(bm, 'graphite')
    for e in (-1, 1): [p.lathe('steel', [(.010, 0), (.009, .004), (0, .005)], 8, put(e * (W_ / 2 - .055), y, .076, 90)) for y in (.30, .80, 1.30, 1.80, 2.25)]; p.box('yellow', (e * (W_ / 2 - .055), 1.05, .0765), (.05, .42, .003), .001, 1); p.box('white', (e * (W_ / 2 + .17), 1.30, .030), (.30, 2.58, .036), .010, 3)
    p.box('white', (0, 2.62, .034), (W_ + .60, .20, .036), .010, 3); p.box('graphite', (.0, 2.40, .078), (.62, .12, .030), .010, 3); p.lens('lamp_cool', (0, 2.40, .0935), .54, .035)
    p.box('graphite', (W_ / 2 + .17, 1.24, .052), (.115, .20, .018), .012, 4); p.lens('screen3', (W_ / 2 + .17, 1.285, .0615), .085, .055); [p.lathe(c, [(.013, 0), (.012, .006), (0, .007)], 14, put(W_ / 2 + .145 + k * .05, 1.185, .061, 90)) for k, c in enumerate(('white', 'orange'))]
    p.box('steel', (0, .010, .02), (W_ - .24, .020, .20), .004, 1); p.at = keep
def section(name, z0, z1):
    p = Prop(name); n = 0
    for a, b in SPANS:
        c = round((b - a) / 2.32); w = (b - a) / c
        for j in range(c):
            z = a + (j + .5) * w; n += 1
            if z0 <= z < z1: [bay(p, z, w - .004, q, j + (1 if q > 0 else 0),n) for q in (-1, 1)]
    [rib(p, z) for z in RIBS if z0 <= z < z1]; [coaming(p, z, q) for z in DOORS for q in (-1, 1) if z0 <= z < z1]
    a, b = max(z0, -24.70), min(z1, 15.86); c, l = (a + b) / 2, b - a
    # overhead: planks either side of the light, pipes and a tray on hangers between plank and cove
    for q in (-1, 1):
        m = max(1, round(l / 1.35)); w = l / m
        for k in range(m): p.box('white', (q * .345, Y + 3.135, a + w * (k + .5)), (.215, .016, w - .010), .004, 2); quads(p, 'dark', [((q * (.275 + .047 * i), Y + 3.1266, a + w * (k + .5) + (j - 9) * .062), (.0075, 0, 0), (0, 0, .0075)) for i in range(4) for j in range(19) if abs((j - 9) * .062) < w / 2 - .06])
        for k, (r, col, x, y) in enumerate(((.040, 'copper', .505, 3.085), (.030, 'white', .590, 3.075), (.022, 'orange', .655, 3.060))): p.cyl(col, (q * x, Y + y, a), (q * x, Y + y, b), r, n=14, edge=0, caps=False)
        for k in range(int(l / 1.2)): z = a + .5 + k * 1.2; p.box('graphite', (q * .58, Y + 3.128, z), (.24, .010, .035), .002, 1); [clamp(p, (q * x, Y + y, z), r) for r, x, y in ((.040, .505, 3.085), (.030, .590, 3.075))]
        # deck: a drain with grating along each side, and low lamps where feet need them
        p.box('dark', (q * .955, Y + .001, c), (.22, .002, l), 0); p.box('galv', (q * 1.068, Y + .005, c), (.008, .010, l), 0); p.box('galv', (q * .842, Y + .005, c), (.008, .010, l), 0)
        for k in range(int(l / .040)): p.box('galv', (q * .955, Y + .004, a + (k + .5) * .040), (.220, .008, .005), 0)
        for x in (.90, 1.01): p.box('galv', (q * x, Y + .0035, c), (.005, .006, l), 0)
    return p
if __name__ == '__main__':
    section('passage_fore', -25., -12.5); section('passage_mid', -12.5, 2.2); section('passage_aft', 2.2, 16.)
    ship(os.environ.get('PASSAGE_OUTPUT') or os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'assets', 'aboard', 'passage_kit.glb'))
