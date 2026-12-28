"""Small hard-surface modelling kit on top of Blender's Python module (pip install bpy).

Everything is built in the game's own axes: x right, y up, z toward whoever is looking, in metres. A prop is
one object with a material slot per finish; scripts/crew_kit.gd gives the slots their materials by name.
"""
import math, os, random
import bpy, bmesh
from mathutils import Matrix, Vector, noise

PROPS = []

def rot(x=0, y=0, z=0):
    return (Matrix.Rotation(math.radians(y), 4, 'Y') @ Matrix.Rotation(math.radians(x), 4, 'X') @ Matrix.Rotation(math.radians(z), 4, 'Z'))
def put(x=0, y=0, z=0, rx=0, ry=0, rz=0):
    return Matrix.Translation((x, y, z)) @ rot(rx, ry, rz)
def rrect(w, h, r, n=4):
    r = min(r, w * .499, h * .499); out = []
    for cx, cy, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for k in range(n + 1):
            a = math.radians(a0 + 90 * k / n); out.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return out

def channel(h, w, t=.008, tf=None):
    """Web on the left at x = 0, flanges to the right."""
    f = tf or t * 1.4; r = t * .8
    return [(0, -h / 2), (w - .002, -h / 2), (w, -h / 2 + .002), (w, -h / 2 + f - .002), (w - .003, -h / 2 + f), (t + r, -h / 2 + f), (t, -h / 2 + f + r), (t, h / 2 - f - r), (t + r, h / 2 - f), (w - .003, h / 2 - f), (w, h / 2 - f + .002), (w, h / 2 - .002), (w - .002, h / 2), (0, h / 2)]
def beam(h, b, tw=.007, tf=.011):
    """An I section, upright."""
    r = tw * .9; q = [(tw / 2, 0), (tw / 2, h / 2 - tf - r), (tw / 2 + r, h / 2 - tf), (b / 2 - .002, h / 2 - tf), (b / 2, h / 2 - tf + .002), (b / 2, h / 2 - .002), (b / 2 - .002, h / 2)]
    a = q[1:]; return [(x, y) for x, y in a] + [(-x, y) for x, y in a[::-1]] + [(-x, -y) for x, y in a] + [(x, -y) for x, y in a[::-1]]
def angle(a, b, t=.006): return [(0, 0), (a, 0), (a, t), (t * 1.6, t), (t, t * 1.6), (t, b), (0, b)]
def flat(w, t): return [(-w / 2, 0), (w / 2, 0), (w / 2, t), (-w / 2, t)]
def tube(w, h, r=.006, n=2): return rrect(w, h, r, n)

class Prop:
    def __init__(s, name):
        s.name, s.mats, s.bm, s.at = name, [], bmesh.new(), Matrix.Identity(4)
        s.uv, s.uv2 = s.bm.loops.layers.uv.new('UVMap'), s.bm.loops.layers.uv.new('UV2')
        PROPS.append(s)
    def slot(s, mat):
        if mat not in s.mats: s.mats.append(mat)
        return s.mats.index(mat)
    def take(s, bm, mat, xf=None, marked=False):
        """Fold a finished piece into the prop. Only marked pieces carry a face size (see lens and screen)."""
        if not marked:
            for l in list(bm.loops.layers.uv.values()): bm.loops.layers.uv.remove(l)
            a, b = bm.loops.layers.uv.new('UVMap'), bm.loops.layers.uv.new('UV2')
            for f in bm.faces:
                for l in f.loops: l[a].uv = l[b].uv = (0, 1)
        bm.transform(s.at @ (xf or Matrix.Identity(4)))
        if (s.at @ (xf or Matrix.Identity(4))).determinant() < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
        k = s.slot(mat)
        for f in bm.faces: f.material_index = k; f.smooth = True
        me = bpy.data.meshes.new('t'); bm.to_mesh(me); bm.free()
        s.bm.from_mesh(me); bpy.data.meshes.remove(me)
    # ---- solids
    def box(s, mat, c, size, r=.004, seg=2, xf=None):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.)
        bmesh.ops.scale(bm, vec=size, verts=bm.verts)
        r = min(r, min(size) * .49)
        if r > .0003: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=r, segments=seg, profile=.5, affect='EDGES', clamp_overlap=True)
        bmesh.ops.translate(bm, vec=c, verts=bm.verts)
        s.take(bm, mat, xf)
    def slab(s, mat, poly, z0, z1, r=.003, seg=2, xf=None):
        """A flat outline in x and y, thick along z."""
        bm = bmesh.new(); a = 0.
        for i in range(len(poly)): a += poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1]
        if a < 0: poly = poly[::-1]
        lo = [bm.verts.new((x, y, z0)) for x, y in poly]; hi = [bm.verts.new((x, y, z1)) for x, y in poly]
        top = bm.faces.new(hi); bot = bm.faces.new(lo[::-1]); n = len(poly)
        for i in range(n): bm.faces.new((lo[i], lo[(i + 1) % n], hi[(i + 1) % n], hi[i]))
        if r > .0003:
            rim = [e for e in bm.edges if (e.verts[0].co.z == e.verts[1].co.z)]
            bmesh.ops.bevel(bm, geom=rim, offset=min(r, abs(z1 - z0) * .49), segments=seg, profile=.5, affect='EDGES', clamp_overlap=True)
        s.take(bm, mat, xf)
    def cyl(s, mat, a, b, r, r2=None, n=20, edge=.0015, caps=True):
        a, b = Vector(a), Vector(b); d = b - a; l = d.length
        r2 = r if r2 is None else r2; e = min(edge, l * .3, r * .5, r2 * .5 if r2 else edge)
        prof = [(r - e, 0), (r, e), (r2, l - e), (r2 - e, l)] if e > .0002 else [(r, 0), (r2, l)]
        s.lathe(mat, ([(0, 0)] if caps else []) + prof + ([(0, l)] if caps else []), n, Matrix.Translation(a) @ d.to_track_quat('Y', 'X').to_matrix().to_4x4())
    def lathe(s, mat, prof, n=28, xf=None, arc=360):
        """Radius and height, turned about y, from the bottom up on the outside."""
        bm = bmesh.new(); full = arc >= 360; cols = n if full else n + 1; rings = []
        for r, y in prof:
            if r < 1e-6: rings.append([bm.verts.new((0, y, 0))])
            else: rings.append([bm.verts.new((math.sin(math.radians(arc) * i / n) * r, y, math.cos(math.radians(arc) * i / n) * r)) for i in range(cols)])
        for p, q in zip(rings, rings[1:]):
            for i in range(n):
                j = (i + 1) % n if full else i + 1
                if len(p) == 1 and len(q) == 1: continue
                if len(p) == 1: bm.faces.new((p[0], q[j], q[i])[::-1])
                elif len(q) == 1: bm.faces.new((p[i], p[j], q[0]))
                else: bm.faces.new((p[i], p[j], q[j], q[i]))
        s.take(bm, mat, xf)
    def pipe(s, mat, pts, r, n=10, bend=.04, steps=4, closed=False):
        """A round bar through the points, with proper radii at the corners."""
        pts = [Vector(p) for p in pts]; path = [pts[0]]
        for i in range(1, len(pts) - 1):
            a, b, c = pts[i - 1], pts[i], pts[i + 1]; k = min(bend, (a - b).length * .48, (c - b).length * .48)
            p, q = b + (a - b).normalized() * k, b + (c - b).normalized() * k
            for j in range(steps + 1): t = j / steps; path.append(p.lerp(b, t).lerp(b.lerp(q, t), t))
        path.append(pts[-1]); bm = bmesh.new(); rings = []; side = None
        for i, p in enumerate(path):
            t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            if side is None: side = t.orthogonal().normalized()
            side = (side - t * side.dot(t)).normalized(); up = t.cross(side)
            rings.append([bm.verts.new(p + side * math.cos(2 * math.pi * j / n) * r + up * math.sin(2 * math.pi * j / n) * r) for j in range(n)])
        for p, q in zip(rings, rings[1:]):
            for j in range(n): bm.faces.new((p[j], p[(j + 1) % n], q[(j + 1) % n], q[j]))
        bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); s.take(bm, mat)
    def ball(s, mat, c, r, n=16):
        bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=n, v_segments=max(6, n // 2), radius=1.)
        bmesh.ops.scale(bm, vec=r if isinstance(r, tuple) else (r, r, r), verts=bm.verts); bmesh.ops.translate(bm, vec=c, verts=bm.verts); s.take(bm, mat)
    def sheet(s, mat, f, nu, nv, thick=0.):
        """A surface given by f(u, v) with u and v from 0 to 1. Thick ones are closed."""
        bm = bmesh.new(); g = [[bm.verts.new(f(i / nu, j / nv)) for i in range(nu + 1)] for j in range(nv + 1)]
        for j in range(nv):
            for i in range(nu): bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
        if thick: bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=thick)
        s.take(bm, mat)
    def run(s, mat, prof, a, b, up=(0, 1, 0), roll=0., caps=True):
        """A rolled section (see channel, beam, angle below) from a to b. The profile's y looks along 'up'."""
        a, b = Vector(a), Vector(b); d = (b - a).normalized(); side = d.cross(Vector(up)).normalized(); u = side.cross(d)
        if roll: m = Matrix.Rotation(math.radians(roll), 3, d); side, u = m @ side, m @ u
        bm = bmesh.new(); r = [[bm.verts.new(o + side * x + u * y) for x, y in prof] for o in (a, b)]; n = len(prof)
        for i in range(n): bm.faces.new((r[0][i], r[0][(i + 1) % n], r[1][(i + 1) % n], r[1][i]))
        if caps: bm.faces.new(r[0][::-1]); bm.faces.new(r[1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); s.take(bm, mat)
    def grating(s, mat, x0, x1, z0, z1, y, pitch=.034, deep=.032, thick=.005, rods=.10):
        """Bar grating with its top at y: bearing bars along x, twisted rods across them every tenth of a metre."""
        n = max(1, round((z1 - z0) / pitch))
        for k in range(n + 1): s.box(mat, ((x0 + x1) / 2, y - deep / 2, z0 + (z1 - z0) * k / n), (x1 - x0, deep, thick), 0)
        m = max(1, round((x1 - x0) / rods))
        for k in range(1, m): s.box(mat, (x0 + (x1 - x0) * k / m, y - .004, (z0 + z1) / 2), (.006, .007, z1 - z0), 0)
    def quilt(s, mat, w, h, nx, ny, puff=.035, xf=None, seed=0, fine=4, sag=.006):
        """An insulation blanket looking along +z, stitched into nx by ny pillows, with a hem."""
        g = random.Random(seed); q = [[g.uniform(.75, 1.15) for _ in range(nx)] for _ in range(ny)]; lean = [[(g.uniform(-.25, .25), g.uniform(-.3, .1)) for _ in range(nx)] for _ in range(ny)]
        bm = bmesh.new(); U, V = nx * fine, ny * fine; v = []
        for j in range(V + 1):
            row = []
            for i in range(U + 1):
                a, b = i / fine, j / fine; ci, cj = min(int(a), nx - 1), min(int(b), ny - 1); u, t = a - ci, b - cj
                lx, ly = lean[cj][ci]; bulge = (max(0., math.sin(math.pi * u ** (1 + lx))) ** .55) * (max(0., math.sin(math.pi * t ** (1 + ly))) ** .55) * q[cj][ci]
                wr = .22 * math.sin(a * 7.1 + b * 3.3 + seed) * bulge
                row.append(bm.verts.new((-w / 2 + w * i / U, -h / 2 + h * j / V - sag * math.sin(math.pi * u) * (1 if 0 < j < V else 0), .006 + puff * (bulge + wr * .35))))
            v.append(row)
        for j in range(V):
            for i in range(U): bm.faces.new((v[j][i], v[j][i + 1], v[j + 1][i + 1], v[j + 1][i]))
        s.take(bm, mat, xf)
        keep = s.at; s.at = s.at @ (xf or Matrix.Identity(4))
        for c, d in (((0, h / 2, .006), (w, .030, .012)), ((0, -h / 2, .006), (w, .030, .012)), ((-w / 2, 0, .006), (.030, h, .012)), ((w / 2, 0, .006), (.030, h, .012))): s.box(mat, c, d, .004, 1)
        s.at = keep
    def lens(s, mat, c, w, h, xf=None):
        """A flat rectangle looking along +z that knows its own size: a diffuser or a screen. The size goes out
        as metres in the first UV set and the half size in the second, the way Geo.rbox writes them."""
        bm = bmesh.new(); a, b = bm.loops.layers.uv.new('UVMap'), bm.loops.layers.uv.new('UV2')
        q = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]
        f = bm.faces.new([bm.verts.new((c[0] + x, c[1] + y, c[2])) for x, y in q])
        for l, (x, y) in zip(f.loops, q): l[a].uv = (x, 1 + y); l[b].uv = (w / 2, 1 - h / 2)
        s.take(bm, mat, xf, True)
    # ---- fittings used over and over
    def bolt(s, c, r=.006, xf=None, mat='steel'):
        """A cap screw standing on a face that looks along +z."""
        m = Matrix.Translation(c) @ rot(90)
        s.lathe(mat, [(r * 1.5, 0), (r * 1.5, r * .22), (r * 1.02, r * .24), (r, r * .95), (r * .86, r * 1.1), (r * .5, r * 1.1), (r * .46, r * .5), (0, r * .5)], 12, (xf or Matrix.Identity(4)) @ m)
    def pull(s, c, w=.12, mat='steel', deep=.028, xf=None):
        """A bail handle on a face that looks along +z."""
        x = xf or Matrix.Identity(4); keep = s.at; s.at = s.at @ x
        s.pipe(mat, [(c[0] - w / 2, c[1], c[2] - .002), (c[0] - w / 2, c[1], c[2] + deep), (c[0] + w / 2, c[1], c[2] + deep), (c[0] + w / 2, c[1], c[2] - .002)], .0045, 8, .012, 3)
        for q in (-1, 1): s.cyl(mat, (c[0] + q * w / 2, c[1], c[2] - .001), (c[0] + q * w / 2, c[1], c[2] + .004), .009, n=12)
        s.at = keep
    def door(s, mat, x0, x1, y0, y1, z, thick=.019, gap=.0018, latch='steel', side=1, vents=0):
        """A captive locker door: seam all round, a flush push latch on one side, perhaps some vent slots."""
        w, h = x1 - x0 - gap * 2, y1 - y0 - gap * 2; c = ((x0 + x1) / 2, (y0 + y1) / 2, z + thick / 2)
        s.box(mat, c, (w, h, thick), .003, 2)
        if latch:
            lx = c[0] + side * (w / 2 - .045)
            s.slab('dark', rrect(.034, .074, .015), z + thick - .001, z + thick + .0022, .001, 1, Matrix.Translation((lx, c[1], 0)))
            s.slab(latch, rrect(.022, .036, .009), z + thick, z + thick + .0052, .0012, 2, Matrix.Translation((lx, c[1] + .012, 0)))
        for k in range(vents): s.slab('dark', rrect(min(w * .5, .16), .008, .004), z + thick - .004, z + thick + .0006, .0004, 1, Matrix.Translation((c[0], y1 - .07 - k * .021, 0)))
    def mesh(s):
        me = bpy.data.meshes.new(s.name); bmesh.ops.remove_doubles(s.bm, verts=s.bm.verts, dist=.00002); s.bm.to_mesh(me); me.validate()
        for m in s.mats: me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
        ob = bpy.data.objects.new(s.name, me); bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob; ob.select_set(True)
        # corners nobody rolled stay sharp; the rest is shaded by its largest faces
        bm = bmesh.new(); bm.from_mesh(me)
        for e in bm.edges: e.smooth = not (len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(58))
        bm.to_mesh(me); bm.free()
        bake_room(me, s) if hasattr(s, 'lamps') else bake(me, s)
        w = ob.modifiers.new('w', 'WEIGHTED_NORMAL'); w.keep_sharp = True; w.weight = 60; w.mode = 'FACE_AREA'
        bpy.ops.object.modifier_apply(modifier='w'); ob.select_set(False)
        return ob

REACH, RAYS = .55, 28
def bake(me, p):
    """Vertex colours the shaders read (solid.gdshader): red is how open a corner is to the room, green is one
    minus how much its edge gets rubbed. Big faces carry no wear; only the rolled edges between them do."""
    from mathutils.bvhtree import BVHTree
    bm = bmesh.new(); bm.from_mesh(me); bm.normal_update(); names = [m.name for m in me.materials]
    solid_ = [f for f in bm.faces if not (names and names[f.material_index] in SHEER)]
    verts = [v.co.copy() for v in bm.verts]; polys = [[v.index for v in f.verts] for f in solid_]
    if getattr(p, 'ground', False): n = len(verts); verts += [Vector((x, 0, z)) for x, z in ((-50, -50), (50, -50), (50, 50), (-50, 50))]; polys.append([n, n + 1, n + 2, n + 3])
    for w in getattr(p, 'walls', ()): n = len(verts); verts += [Vector(q) for q in w]; polys.append([n, n + 1, n + 2, n + 3])
    tree = BVHTree.FromPolygons(verts, polys) if polys else None; g = random.Random(4); reach = getattr(p, 'reach', REACH)
    dirs = []
    for k in range(RAYS): r = math.sqrt((k + .5) / RAYS); a = k * 2.399963; dirs.append((r * math.cos(a), r * math.sin(a), math.sqrt(max(0., 1 - r * r))))
    narrow = {f.index: f.calc_area() / max(e.calc_length() for e in f.edges) < .013 for f in bm.faces}
    col = me.color_attributes.new('Shade', 'BYTE_COLOR', 'POINT')
    for v in bm.verts:
        n = v.normal; hit = 0.
        if tree and n.length > .5:
            t = n.orthogonal().normalized(); b = n.cross(t); o = v.co + n * .0025
            for x, y, z in dirs:
                d = tree.ray_cast(o, t * x + b * y + n * z, reach)[3]
                if d is not None: hit += (1. - d / reach) ** .7
        rub = 0.
        if v.link_faces and all(narrow[f.index] for f in v.link_faces):
            for e in v.link_edges:
                w = e.other_vert(v).co - v.co
                if w.length > 1e-5 and w.length < .05: rub = max(rub, (-n.dot(w) / w.length - .20) * 1.35)
        open_ = max(.06, 1. - hit / RAYS)
        tone = getattr(p, 'tone', None); col.data[v.index].color = (open_, 1. - min(1., rub * 1.7), tone(v.co) if tone else 1., 1.)
    bm.free(); me.color_attributes.active_color = col

def bake_room(me, p):
    """A furnished room seen through glass. Its light is worked out here, corner by corner, from the fittings in
    p.lamps and one bounce off the walls, and stored as the square root of a quarter of the radiance."""
    from mathutils.bvhtree import BVHTree
    bm = bmesh.new(); bm.from_mesh(me); bm.normal_update(); names = [m.name for m in me.materials]; tree = BVHTree.FromBMesh(bm); g = random.Random(2)
    col = me.color_attributes.new('Shade', 'BYTE_COLOR', 'CORNER'); dirs = []
    for k in range(14): r = math.sqrt((k + .5) / 14); a = k * 2.399963; dirs.append((r * math.cos(a), r * math.sin(a), math.sqrt(1 - r * r)))
    for f in bm.faces:
        base = p.albedo[names[f.material_index]]; n = f.normal; mid = f.calc_center_median()
        t = n.orthogonal().normalized(); b = n.cross(t)
        for l in f.loops:
            if len(base) > 3: rgb = [c * base[3] for c in base[:3]]
            else:
                o = l.vert.co.lerp(mid, .04) + n * .004; e = [0., 0., 0.]
                for c, hx, hz, w, tint in p.lamps:
                    if abs(c[1] - o.y) > p.storey: continue
                    s_ = 0.
                    for i in range(5):
                        q = Vector((c[0] + hx * (i / 2 - 1), c[1], c[2] + hz * ((i % 2) * 2 - 1) * .5)); d = q - o; r = d.length; d /= r; cs = n.dot(d)
                        if cs > 0 and d.y > 0 and tree.ray_cast(o, d, r - .02)[0] is None: s_ += cs * d.y / (r * r + .12)
                    for i in range(3): e[i] += s_ / 5 * w * tint[i]
                sky = sum(1 for x, y, z in dirs if tree.ray_cast(o, t * x + b * y + n * z, 1.1)[0] is None) / len(dirs)
                rgb = [base[i] * (e[i] + p.fill * (.25 + .75 * sky) * (1.25 if n.y < -.5 else 1.)) for i in range(3)]
            col.data[l.index].color = [math.sqrt(min(1., max(0., c / 4))) for c in rgb] + [1.]
    bm.free(); me.color_attributes.active_color = col

def cloth(verts, faces, solids, pins=(), frames=70, stiff=6., mass=.35, size=0, seed=1, smooth=1, gravity=-9.81, thick=.004, keep=None, target=None):
    """Let a sheet fall on some solids and return a prop-ready bmesh. Solids are bmeshes; pins are vertex numbers."""
    sc = bpy.context.scene; sc.gravity = (0, gravity, 0); made = []
    for b in solids:
        me = bpy.data.meshes.new('c'); b.to_mesh(me); b.free(); o = bpy.data.objects.new('c', me); sc.collection.objects.link(o); made.append(o)
        c = o.modifiers.new('c', 'COLLISION'); o.collision.thickness_outer = .006; o.collision.cloth_friction = 14.
    g = random.Random(seed); me = bpy.data.meshes.new('s')
    me.from_pydata([(x + g.uniform(-.002, .002), y, z + g.uniform(-.002, .002)) for x, y, z in verts], [], faces); me.update()
    ob = bpy.data.objects.new('s', me); sc.collection.objects.link(ob)
    if pins: v = ob.vertex_groups.new(name='p'); v.add(list(pins), 1., 'REPLACE')
    m = ob.modifiers.new('s', 'CLOTH'); q = m.settings
    q.quality = 8; q.mass = mass; q.tension_stiffness = 22; q.compression_stiffness = 22; q.shear_stiffness = 6; q.bending_stiffness = stiff * .1; q.tension_damping = 8; q.bending_damping = .6; q.air_damping = 1.2
    if pins: q.vertex_group_mass = 'p'
    m.collision_settings.distance_min = .006; m.collision_settings.use_self_collision = True; m.collision_settings.self_distance_min = .006; m.collision_settings.collision_quality = 4
    m.point_cache.frame_start = 1; m.point_cache.frame_end = frames; sc.frame_start = 1; sc.frame_end = frames
    for f in range(1, frames + 1): sc.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get(); out = bmesh.new(); out.from_mesh(ob.evaluated_get(dg).to_mesh())
    if keep: bmesh.ops.delete(out, geom=[f for f in out.faces if not keep(f.calc_center_median())], context='FACES')
    for _ in range(smooth): bmesh.ops.smooth_vert(out, verts=out.verts, factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    if target and len(out.faces) * 2 > target:
        t = bpy.data.meshes.new('d'); out.to_mesh(t); out.free(); d = bpy.data.objects.new('d', t); sc.collection.objects.link(d)
        x = d.modifiers.new('d', 'DECIMATE'); x.ratio = target / (len(t.polygons) * 2); bpy.context.view_layer.update()
        out = bmesh.new(); out.from_mesh(d.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()); bpy.data.objects.remove(d)
    if thick: bmesh.ops.recalc_face_normals(out, faces=out.faces); bmesh.ops.solidify(out, geom=out.faces[:], thickness=thick)
    for o in made + [ob]: bpy.data.objects.remove(o)
    sc.frame_set(1)
    return out
def grid(w, d, nx, nz, y=0., cx=0., cz=0., f=None):
    v = [(cx - w / 2 + w * i / nx, y, cz - d / 2 + d * j / nz) for j in range(nz + 1) for i in range(nx + 1)]
    if f: v = [f(*p) for p in v]
    return v, [(j * (nx + 1) + i, (j + 1) * (nx + 1) + i, (j + 1) * (nx + 1) + i + 1, j * (nx + 1) + i + 1) for j in range(nz) for i in range(nx)]
def solid(size, c, r=.02):
    b = bmesh.new(); bmesh.ops.create_cube(b, size=1.); bmesh.ops.scale(b, vec=size, verts=b.verts)
    if r: bmesh.ops.bevel(b, geom=b.edges[:], offset=r, segments=2, profile=.5, affect='EDGES', clamp_overlap=True)
    bmesh.ops.subdivide_edges(b, edges=[e for e in b.edges if e.calc_length() > .12], cuts=4, use_grid_fill=True)
    bmesh.ops.translate(b, vec=c, verts=b.verts); return b

SHEER = ('glass', 'papers', 'lens_amber')
def shade(o, name, t):
    """A coarse copy in one piece and one finish. It is what the lamps see: every shadow map draws this and not the prop."""
    q = o.copy(); q.data = o.data.copy(); q.name = q.data.name = name + '_shade'; bpy.context.collection.objects.link(q)
    bm = bmesh.new(); bm.from_mesh(q.data); names = [m.name for m in q.data.materials]
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if names[f.material_index] in SHEER], context='FACES')
    for l in list(bm.loops.layers.uv.values()): bm.loops.layers.uv.remove(l)
    for l in list(bm.verts.layers.color.values()): bm.verts.layers.color.remove(l)
    for f in bm.faces: f.material_index = 0; f.smooth = False
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0035)
    if not bm.faces: bm.free(); bpy.data.objects.remove(q); return 0
    bm.to_mesh(q.data); bm.free(); q.data.materials.clear(); q.data.materials.append(bpy.data.materials.get('shade') or bpy.data.materials.new('shade'))
    m = q.modifiers.new('d', 'DECIMATE'); m.ratio = min(1., max(90, t * .085) / max(len(q.data.polygons) * 1.6, 1)); m.use_collapse_triangulate = True
    bpy.context.view_layer.update(); ev = q.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = bpy.data.meshes.new_from_object(ev); q.modifiers.clear(); q.data = me; me.name = q.name; me.validate()
    return len(me.polygons)

def ship(path):
    """Write every prop made so far into one file, and say what each costs."""
    total = 0
    for p in PROPS:
        o = p.mesh(); t = sum(len(f.vertices) - 2 for f in o.data.polygons); total += t
        lo = [min(v.co[i] for v in o.data.vertices) for i in range(3)]; hi = [max(v.co[i] for v in o.data.vertices) for i in range(3)]
        print('%-16s %6d tris  %s  %s' % (p.name, t, ' '.join('%.2f:%.2f' % (a, b) for a, b in zip(lo, hi)), ','.join(p.mats)))
        if hasattr(p, 'lamps'): m = bpy.data.materials.get('room') or bpy.data.materials.new('room'); o.data.materials.clear(); o.data.materials.append(m); [setattr(f, 'material_index', 0) for f in o.data.polygons]; continue
        if getattr(p, 'flat_', False): continue
        total += shade(o, p.name, t)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_yup=False, export_apply=True, export_texcoords=True, export_normals=True, export_materials='EXPORT', export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False, export_skins=False, export_morph=False)
    print('TOTAL', total, 'tris', os.path.getsize(path) // 1024, 'kB')
def fresh(): bpy.ops.wm.read_factory_settings(use_empty=True)
