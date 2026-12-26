"""Hard-surface modelling helpers for the REDSHIFT arsenal (Blender as a Python module).

Everything is modelled in weapon space, the same frame the game uses:
  +x along the bore, +y up, +z to the right of the shooter. Metres.
  The grip sits near (0, .113, 0) and the bore line of a firearm runs at y = .205.
A Weapon is a set of named parts. Each part becomes one MeshInstance3D that the game can move on its own.
"""
import bpy, bmesh, json, math, os, struct
import numpy as np
from mathutils import Vector, Matrix
from mathutils.geometry import tessellate_polygon

SHELL, ANOD, STEEL, GRIP, GLASS, GLOW, SCREEN, CARBON, GOLD, HOT, WRAP = range(11)

# name: colour as picked on screen, roughness, metalness, kind
PAINT = {
    "pearl":  ("d9dedb", .33, .00, SHELL), "bone":   ("b9b7aa", .42, .00, SHELL),
    "slate":  ("46545f", .40, .15, SHELL), "navy":   ("1d3248", .36, .20, SHELL),
    "red":    ("d8482a", .38, .00, SHELL), "amber":  ("e39a2c", .38, .00, SHELL),
    "olive":  ("5c6450", .50, .05, SHELL), "violet": ("2a2140", .34, .30, SHELL),
    "teal":   ("2f7f80", .38, .10, SHELL), "rose":   ("b8465e", .38, .05, SHELL),
    "graph":  ("232a30", .42, .60, ANOD),  "ink":    ("0f1317", .48, .45, ANOD),
    "gun":    ("38424a", .36, .75, ANOD),  "steel":  ("8d989e", .27, 1.0, STEEL),
    "dark":   ("434c53", .30, .95, STEEL), "white":  ("c9d1d4", .20, 1.0, STEEL),
    "gold":   ("c89a45", .24, 1.0, GOLD),  "copper": ("b8693f", .28, 1.0, GOLD),
    "brass":  ("b99146", .30, 1.0, GOLD),  "rubber": ("171b1e", .82, .00, GRIP),
    "sand":   ("6f675a", .78, .00, GRIP),  "wood":   ("6b3b22", .50, .00, WRAP),
    "wrap":   ("1b2a3a", .80, .00, WRAP),  "cord":   ("8c2f2a", .78, .00, WRAP),
    "lens":   ("0b1c26", .06, .20, GLASS), "carbon": ("15191c", .34, .20, CARBON),
    "hot":    ("4b5258", .32, .95, HOT),   "glow":   ("ffffff", .30, .00, GLOW),
    "screen": ("0a0f12", .16, .00, SCREEN),
}

def hexrgb(h):
    return [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]

def arc(cx, cy, r, a0, a1, n=8):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]

def rrect(x0, y0, x1, y1, r, n=4):
    return arc(x1 - r, y1 - r, r, 0, 90, n) + arc(x0 + r, y1 - r, r, 90, 180, n) + arc(x0 + r, y0 + r, r, 180, 270, n) + arc(x1 - r, y0 + r, r, 270, 360, n)

def rot2(pts, deg, c=(0, 0)):
    a = math.radians(deg); s, k = math.sin(a), math.cos(a)
    return [(c[0] + (x - c[0]) * k - (y - c[1]) * s, c[1] + (x - c[0]) * s + (y - c[1]) * k) for x, y in pts]

def area2(p):
    return sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p))) * .5

def inset(pts, d):
    """Move every vertex of a simple polygon inwards by d along its mitre."""
    if area2(pts) < 0: pts = pts[::-1]
    out = []
    n = len(pts)
    for i in range(n):
        a, b, c = (np.array(pts[(i + k) % n], float) for k in (-1, 0, 1))
        u, v = b - a, c - b
        u /= np.linalg.norm(u) + 1e-12; v /= np.linalg.norm(v) + 1e-12
        nu, nv = np.array([-u[1], u[0]]), np.array([-v[1], v[0]])
        m = nu + nv
        k = max(.35, float(m @ m) / 2)
        out.append(tuple(b + m * d / k))
    return out

def frame(axis, up=(0, 1, 0)):
    x = Vector(axis).normalized()
    u = Vector(up)
    if abs(x.dot(u)) > .97: u = Vector((1, 0, 0)) if abs(x.x) < .9 else Vector((0, 0, 1))
    z = x.cross(u).normalized(); y = z.cross(x).normalized()
    return Matrix((x, y, z)).transposed()

class Solid:
    def __init__(s, weapon, part, paint, bm, bevel, seg, glow, flow, smooth):
        s.weapon, s.part, s.paint = weapon, part, paint
        s.bevel, s.seg, s.glow, s.flow, s.smooth = bevel, seg, glow, flow, smooth
        s.cuts = []
        s.uv2 = None
        s.grain = .032
        me = bpy.data.meshes.new("m")
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me); bm.free()
        s.ob = bpy.data.objects.new("o", me)
        bpy.context.scene.collection.objects.link(s.ob)
    def cut(s, *others):
        for o in others: s.cuts.append(o)
        return s
    def move(s, d):
        s.ob.data.transform(Matrix.Translation(Vector(d))); return s
    def turn(s, deg, axis="z", at=(0, 0, 0)):
        v = {"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}.get(axis, axis)
        c = Matrix.Translation(Vector(at))
        s.ob.data.transform(c @ Matrix.Rotation(math.radians(deg), 4, Vector(v)) @ c.inverted()); return s
    def grow(s, k, at, seen=None):
        """Scale about a point, taking the cutters along."""
        seen = set() if seen is None else seen
        if id(s) in seen: return s
        seen.add(id(s)); c = Matrix.Translation(Vector(at))
        s.ob.data.transform(c @ Matrix.Scale(k, 4) @ c.inverted()); s.bevel *= k
        for o in s.cuts: o.grow(k, at, seen)
        return s

class Weapon:
    def __init__(s, name, colours=None):
        s.name = name
        s.solids, s.marks, s.pivots = [], {}, {}
        s.cur = "body"
        s.paints = dict(PAINT)
        for k, v in (colours or {}).items():
            base = s.paints.get(k, s.paints["graph"])
            s.paints[k] = (v, *base[1:]) if isinstance(v, str) else v
    def part(s, name, pivot=None):
        s.cur = name
        if pivot is not None: s.pivots[name] = tuple(pivot)
        return s
    def mark(s, name, *v): s.marks[name] = [float(q) for q in v]

    def _add(s, paint, bm, bevel, seg=2, glow=0., flow=0., smooth=38., ghost=False):
        o = Solid(s, s.cur, paint, bm, bevel, seg, glow, flow, smooth)
        if not ghost: s.solids.append(o)
        return o

    # ---------------------------------------------------------------- solids
    def poly(s, paint, pts, z0, z1, bevel=.0012, chamfer=None, seg=2, glow=0., flow=0., ghost=False):
        """Side profile extruded across the weapon. chamfer=(depth, inset) facets both outer faces."""
        if area2(pts) < 0: pts = pts[::-1]
        rings = [(z0, pts), (z1, pts)]
        if chamfer:
            d, q = chamfer
            if isinstance(d, (int, float)): d = (d, d)
            small = inset(pts, q)
            rings = ([(z0, small), (z0 + d[0], pts)] if d[0] > 0 else [(z0, pts)]) + ([(z1 - d[1], pts), (z1, small)] if d[1] > 0 else [(z1, pts)])
        bm = bmesh.new()
        vs = [[bm.verts.new((x, y, z)) for x, y in ring] for z, ring in rings]
        n = len(pts)
        for a, b in zip(vs, vs[1:]):
            for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        bm.faces.new(vs[0][::-1]); bm.faces.new(vs[-1])
        return s._add(paint, bm, bevel, seg, glow, flow, ghost=ghost)

    def pair(s, paint, pts, z0, z1, **k):
        """The same plate on the right and the left."""
        c = k.pop("chamfer", None)
        right = s.poly(paint, pts, z0, z1, chamfer=((0, c[0]), c[1]) if c else None, **k)
        left = s.poly(paint, pts, -z1, -z0, chamfer=((c[0], 0), c[1]) if c else None, **k)
        return right, left

    def box(s, paint, c, size, bevel=.001, rot=0., axis="z", glow=0., flow=0., seg=2, ghost=False):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.)
        bm.transform(Matrix.Diagonal((*size, 1.)))
        v = {"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}[axis]
        bm.transform(Matrix.Translation(Vector(c)) @ Matrix.Rotation(math.radians(rot), 4, Vector(v)))
        return s._add(paint, bm, bevel, seg, glow, flow, ghost=ghost)

    def lathe(s, paint, prof, at=(0, 0, 0), axis=(1, 0, 0), n=40, bevel=0., glow=0., flow=0., smooth=34., ghost=False, phase=0., squash=1.):
        """prof: (distance along the axis, radius). Zero radii close the ends. A profile that returns makes a tube."""
        m = frame(axis); o = Vector(at)
        bm = bmesh.new(); rows = []
        for t, r in prof:
            if r < 1e-6: rows.append([bm.verts.new(o + m @ Vector((t, 0, 0)))])
            else: rows.append([bm.verts.new(o + m @ Vector((t, r * squash * math.cos(TAU * j / n + phase), r * math.sin(TAU * j / n + phase)))) for j in range(n)])
        closed = len(rows[0]) > 1 and len(rows[-1]) > 1 and abs(prof[0][0] - prof[-1][0]) < 1e-7 and abs(prof[0][1] - prof[-1][1]) < 1e-7
        if closed:
            for v in rows[-1]: bm.verts.remove(v)
            rows[-1] = rows[0]
        for a, b in zip(rows, rows[1:]):
            if len(a) == 1 and len(b) == 1: continue
            for j in range(n):
                k = (j + 1) % n
                if len(a) == 1: bm.faces.new((a[0], b[k], b[j]))
                elif len(b) == 1: bm.faces.new((a[j], a[k], b[0]))
                else: bm.faces.new((a[j], a[k], b[k], b[j]))
        if not closed:
            for row in (rows[0], rows[-1]):
                if len(row) > 1: bm.faces.new(row)
        o = s._add(paint, bm, bevel, 2, glow, flow, smooth, ghost=ghost); o.grain = .075
        return o

    def rod(s, paint, a, b, r, r1=None, n=24, bevel=.0008, glow=0., flow=0., ghost=False):
        a, b = Vector(a), Vector(b)
        return s.lathe(paint, [(0, r), ((b - a).length, r if r1 is None else r1)], a, b - a, n, bevel, glow, flow, ghost=ghost)

    def tube(s, paint, a, b, r, ri, n=36, bevel=.0006, glow=0., flow=0.):
        a, b = Vector(a), Vector(b); L = (b - a).length
        return s.lathe(paint, [(0, ri), (0, r), (L, r), (L, ri), (0, ri)], a, b - a, n, bevel, glow, flow)

    def ring(s, paint, c, axis, big, small, n=36, sec=10, glow=0., flow=0., a0=0., a1=360.):
        m = frame(axis); c = Vector(c)
        bm = bmesh.new(); rows = []
        full = abs(a1 - a0) >= 359.9
        for i in range(n if full else n + 1):
            a = math.radians(a0 + (a1 - a0) * i / n)
            d = m @ Vector((0, math.cos(a), math.sin(a))); x = m @ Vector((1, 0, 0))
            rows.append([bm.verts.new(c + d * (big + small * math.cos(TAU * j / sec)) + x * small * math.sin(TAU * j / sec)) for j in range(sec)])
        last = len(rows) if full else len(rows) - 1
        for i in range(last):
            p, q = rows[i], rows[(i + 1) % len(rows)]
            for j in range(sec): bm.faces.new((p[j], p[(j + 1) % sec], q[(j + 1) % sec], q[j]))
        if not full: bm.faces.new(rows[0][::-1]); bm.faces.new(rows[-1])
        return s._add(paint, bm, 0., 1, glow, flow, 80.)

    def hoop(s, paint, c, axis, r0, r1, w, n=40, bevel=.0006, glow=0., flow=0.):
        """A flat band: inner radius, outer radius, width along the axis, centred on c."""
        return s.lathe(paint, [(-w / 2, r0), (-w / 2, r1), (w / 2, r1), (w / 2, r0), (-w / 2, r0)], c, axis, n, bevel, glow, flow)

    def loft(s, paint, rings, bevel=0., glow=0., flow=0., smooth=42., caps=True, closed=True):
        """rings: lists of 3D points, all of one length."""
        bm = bmesh.new()
        rows = [[bm.verts.new(p) for p in r] for r in rings]
        n = len(rows[0]); m = n if closed else n - 1
        for a, b in zip(rows, rows[1:]):
            for j in range(m):
                q = [a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]]
                q = [v for i, v in enumerate(q) if all((v.co - w.co).length > 1e-7 for w in q[:i])]
                if len(q) > 2: bm.faces.new(q)
        if caps:
            for r in (rows[0], rows[-1]):
                if (r[0].co - r[n // 2].co).length > 1e-6: bm.faces.new(r)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
        return s._add(paint, bm, bevel, 2, glow, flow, smooth)

    def sleeve(s, paint, secs, n=28, power=2.6, bevel=0., glow=0., smooth=50.):
        """Loft of superellipses along a path in the xy plane. secs: (x, y, half depth along the normal, half width in z[, power])."""
        rings = []
        for i, q in enumerate(secs):
            a, b = secs[max(0, i - 1)], secs[min(len(secs) - 1, i + 1)]
            t = Vector((b[0] - a[0], b[1] - a[1], 0)).normalized(); u = Vector((-t.y, t.x, 0))
            p = q[4] if len(q) > 4 else power
            row = []
            for j in range(n):
                k = TAU * j / n; c, z = math.cos(k), math.sin(k)
                row.append(Vector((q[0], q[1], 0)) + u * q[2] * math.copysign(abs(c) ** (2 / p), c) + Vector((0, 0, 1)) * q[3] * math.copysign(abs(z) ** (2 / p), z))
            rings.append(row)
        return s.loft(paint, rings, bevel, glow, smooth=smooth)

    def pipe(s, paint, path, r, n=12, glow=0., flow=0., round_=8):
        """A hose through points, smoothed with a Catmull-Rom curve."""
        p = [Vector(q) for q in path]
        pts = []
        for i in range(len(p) - 1):
            a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]
            for j in range(round_):
                t = j / round_
                pts.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
        pts.append(p[-1])
        rings = []; up = None
        for i, q in enumerate(pts):
            t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            if up is None: up = t.orthogonal().normalized()
            up = (up - t * up.dot(t)).normalized(); w = t.cross(up)
            rings.append([q + (up * math.cos(TAU * j / n) + w * math.sin(TAU * j / n)) * r for j in range(n)])
        return s.loft(paint, rings, 0., glow, flow, 70.)

    # ---------------------------------------------------------------- fittings
    def screw(s, c, n, r=.0032, paint="dark", hexed=True):
        c, n = Vector(c), Vector(n).normalized()
        s.lathe(paint, [(-.001, r), (r * .5, r), (r * .72, r * .8), (r * .72, 0)], c, n, 14, 0.)
        s.lathe("ink", [(0, r * .46), (r * .1, r * .46), (r * .1, 0)], c + n * r * .72, n, 6 if hexed else 14, 0.)

    def rail(s, x0, x1, y, w=.021, paint="ink", pitch=.0102):
        """Accessory rail: a dovetail with separate lugs."""
        s.poly(paint, [(x0, y - .0035), (x1, y - .0035), (x1, y + .001), (x0, y + .001)], -w * .36, w * .36, .0004)
        n = int((x1 - x0) / pitch)
        for i in range(n):
            x = x0 + (x1 - x0) * (i + .5) / n
            pts = [(-w / 2 + .0022, y + .0008), (-w / 2, y + .0026), (-w / 2 + .002, y + .0052), (w / 2 - .002, y + .0052), (w / 2, y + .0026), (w / 2 - .0022, y + .0008)]
            bm = bmesh.new(); h = pitch * .29
            a = [bm.verts.new((x - h, q, z)) for z, q in pts]; b = [bm.verts.new((x + h, q, z)) for z, q in pts]
            for j in range(6): bm.faces.new((a[j], a[(j + 1) % 6], b[(j + 1) % 6], b[j]))
            bm.faces.new(a); bm.faces.new(b)
            s._add(paint, bm, 0. if pitch < .0108 else .0004, 1)

    def grooves(s, paint, x0, x1, n, y0, y1, z, depth=.0016, lean=0., w=.45):
        """Raised ribs on both sides, used for serrations and heat sinks."""
        p = (x1 - x0) / n
        for i in range(n):
            x = x0 + p * i
            pts = [(x, y0), (x + p * w, y0), (x + p * w + lean, y1), (x + lean, y1)]
            for q in (1, -1): s.poly(paint, pts, *sorted((q * (z - .001), q * (z + depth))), .0004, seg=1)

    def coil(s, x0, x1, n, y, r, wire=.0032, paint="copper", glow="glow", power=1., z=0.):
        """Winding packs with a lit core showing between them. Flow runs from the breech to the muzzle."""
        p = (x1 - x0) / n
        for i in range(n):
            x = x0 + p * (i + .5)
            s.lathe(paint, [(-p * .3, r - wire), (-p * .3, r - wire * .25), (-p * .22, r), (p * .22, r), (p * .3, r - wire * .25), (p * .3, r - wire), (-p * .3, r - wire)], (x, y, z), (1, 0, 0), 26, 0.)
            if glow and i < n - 1:
                s.lathe(glow, [(-p * .24, r - wire * .75), (p * .24, r - wire * .75)], (x + p * .5, y, z), (1, 0, 0), 26, 0., power, (i + .5) / n)

    def display(s, c, w, h, normal, up=(0, 1, 0), paint="ink"):
        """A framed ammunition counter. The glass carries 0..1 screen coordinates."""
        c, n = Vector(c), Vector(normal).normalized()
        u = Vector(up).cross(n).normalized(); v = n.cross(u).normalized()
        def slab(paint, hw, hh, d0, d1, bev):
            bm = bmesh.new()
            q = [bm.verts.new(c + u * hw * a + v * hh * b + n * d) for d in (d0, d1) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            for f in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)): bm.faces.new([q[i] for i in f])
            return s._add(paint, bm, bev)
        slab(paint, w / 2 + .003, h / 2 + .003, -.006, -.0002, .0012)
        for a, b, hw, hh in ((0, 1, w / 2 + .003, .0016), (0, -1, w / 2 + .003, .0016), (1, 0, .0016, h / 2 + .003), (-1, 0, .0016, h / 2 + .003)):
            k = c; c = k + u * a * (w / 2 + .0014) + v * b * (h / 2 + .0014)
            slab(paint, hw, hh, -.001, .0018, .0006); c = k
        g = slab("screen", w / 2, h / 2, -.0006, .0004, 0.)
        g.uv2 = (c, u / w, v / h, n)

TAU = math.tau

# ================================================================== finishing
def _apply(ob, mod):
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)

def finish(w, out, ao=48, reach=.07):
    """Cut, bevel, smooth and occlude every solid, then write the parts for the packer."""
    scene = bpy.context.scene
    parts = {}
    for o in w.solids:
        ob = o.ob; me = ob.data
        for c in o.cuts:
            m = ob.modifiers.new("cut", "BOOLEAN"); m.operation = "DIFFERENCE"; m.object = c.ob; m.solver = "EXACT"
            _apply(ob, m)
        if o.cuts:
            bm = bmesh.new(); bm.from_mesh(me)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-5)
            bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(.6), verts=bm.verts, edges=bm.edges)
            bm.to_mesh(me); bm.free()
        for i in range(2): me.materials.append(None)
        if o.bevel > 0:
            m = ob.modifiers.new("b", "BEVEL")
            m.width = o.bevel; m.segments = o.seg; m.limit_method = "ANGLE"; m.angle_limit = math.radians(28)
            m.harden_normals = False; m.material = 1; m.use_clamp_overlap = True; m.miter_outer = "MITER_ARC"
            _apply(ob, m)
        me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(o.smooth))
        if o.bevel > 0:
            m = ob.modifiers.new("n", "WEIGHTED_NORMAL"); m.mode = "FACE_AREA"; m.weight = 60; m.keep_sharp = True
            _apply(ob, m)
        parts.setdefault(o.part, []).append(o)
    # Keep the finished corner normals, then add vertices inside broad faces so occlusion has somewhere to live.
    chunks = {}
    for name, solids in parts.items():
        pos, nor, col, pay, uv, uv2 = [], [], [], [], [], []
        for o in solids:
            me = o.ob.data; me.calc_loop_triangles()
            nl = len(me.loops); co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
            li = np.empty(nl, int); me.loops.foreach_get("vertex_index", li)
            cn = np.empty(nl * 3); me.corner_normals.foreach_get("vector", cn); cn = cn.reshape(-1, 3)
            nt = len(me.loop_triangles)
            tl = np.empty(nt * 3, int); me.loop_triangles.foreach_get("loops", tl)
            tm = np.empty(nt, int); me.loop_triangles.foreach_get("material_index", tm)
            P, N = co[li[tl]].reshape(-1, 3, 3), cn[tl].reshape(-1, 3, 3)
            E = (tm == 1).astype(float)
            for _ in range(40):
                d = np.stack([np.linalg.norm(P[:, (k + 1) % 3] - P[:, k], axis=1) for k in range(3)], 1)
                # Split only by length so that neighbours agree on a shared edge.
                k = np.argmax(d, 1); big = d[np.arange(len(d)), k] > o.grain
                if not big.any(): break
                i = np.nonzero(big)[0]; k = k[i]
                a, b, c = P[i, k], P[i, (k + 1) % 3], P[i, (k + 2) % 3]
                na, nb, nc = N[i, k], N[i, (k + 1) % 3], N[i, (k + 2) % 3]
                mid, nm = (a + b) * .5, na + nb
                nm /= np.linalg.norm(nm, axis=1, keepdims=True) + 1e-9
                P[i] = np.stack([a, mid, c], 1); N[i] = np.stack([na, nm, nc], 1)
                P = np.concatenate([P, np.stack([mid, b, c], 1)]); N = np.concatenate([N, np.stack([nm, nb, nc], 1)]); E = np.concatenate([E, E[i]])
            if os.environ.get("COUNT"): w.count = getattr(w, "count", []) + [(len(P), nt, name, o.paint, tuple(round(float(q), 3) for q in P.reshape(-1, 3).mean(0)))]
            n = len(P) * 3
            hx, rough, metal, kind = w.paints[o.paint]
            pos.append(P.reshape(-1, 3)); nor.append(N.reshape(-1, 3))
            col.append(np.tile(hexrgb(hx), (n, 1)))
            pay.append(np.tile([rough, metal, min(o.glow / 4., 1.), kind / 32.], (n, 1)))
            uv.append(np.stack([np.repeat(E, 3), np.full(n, o.flow)], 1))
            if o.uv2:
                c, u, v, face = o.uv2; q = P.reshape(-1, 3) - np.array(c)
                on = (N.reshape(-1, 3) @ np.array(face) > .9)[:, None]
                uv2.append(np.where(on, np.stack([q @ np.array(u) + .5, .5 - q @ np.array(v)], 1), -1.))
            else: uv2.append(np.full((n, 2), -1.))
        chunks[name] = [np.concatenate(a) for a in (pos, nor, col, pay, uv, uv2)]
    if os.environ.get("COUNT"):
        for q in sorted(w.count, reverse=True)[:int(os.environ["COUNT"])]: print(q)
    _occlude(chunks, ao, reach)
    _write(w, chunks, out)
    for c in list(bpy.data.objects): bpy.data.objects.remove(c, do_unlink=True)
    for m in list(bpy.data.meshes): bpy.data.meshes.remove(m)

def _occlude(chunks, rays, reach):
    """Ray-traced ambient occlusion at every vertex, against the whole assembled weapon."""
    from mathutils.bvhtree import BVHTree
    allp = np.concatenate([c[0] for c in chunks.values()])
    tree = BVHTree.FromPolygons([tuple(p) for p in allp], [(i, i + 1, i + 2) for i in range(0, len(allp), 3)], epsilon=0.)
    g = (1 + 5 ** .5) / 2
    k = np.arange(rays) + .5
    z = np.sqrt(1 - k / rays); th = TAU * k / g; r = np.sqrt(1 - z * z)
    hemi = np.stack([r * np.cos(th), r * np.sin(th), z], 1)              # cosine weighted
    for c in chunks.values():
        key = np.round(np.concatenate([c[0] * 4e3, c[1] * 12], 1)).astype(np.int64)
        _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
        inv = inv.reshape(-1)
        out = np.empty(len(first))
        for j, i in enumerate(first):
            n = Vector(c[1][i]).normalized(); o = Vector(c[0][i]) + n * .0009
            t = n.orthogonal().normalized(); b = n.cross(t); s = 0.
            for hx, hy, hz in hemi:
                h = tree.ray_cast(o, t * hx + b * hy + n * hz, reach)
                if h[0] is not None: s += 1. - (h[3] / reach) ** .5
            out[j] = 1. - s / rays
        c.append(np.clip(out[inv], 0, 1))

def _write(w, chunks, out):
    os.makedirs(out, exist_ok=True)
    head = {"name": w.name, "marks": w.marks, "parts": []}
    blob = bytearray(); tris = 0
    for name, (P, N, C, Q, U, U2, A) in chunks.items():
        V = np.concatenate([P, N, C, A[:, None], Q, U, U2], 1).astype(np.float32)
        q = np.round(V * np.array([2e4] * 3 + [200] * 3 + [255] * 4 + [255] * 4 + [255, 255] + [2000, 2000])).astype(np.int64)
        _, first, inv = np.unique(q, axis=0, return_index=True, return_inverse=True)
        idx = inv.reshape(-1, 3).astype(np.uint32)
        idx = idx[(idx[:, 0] != idx[:, 1]) & (idx[:, 1] != idx[:, 2]) & (idx[:, 0] != idx[:, 2])]
        idx = idx[:, ::-1]                                       # Godot winds the other way
        head["parts"].append({"name": name, "verts": len(first), "tris": len(idx), "at": len(blob), "pivot": w.pivots.get(name, (0, 0, 0))})
        blob += V[first].tobytes() + idx.astype(np.uint32).tobytes(); tris += len(idx)
    with open(os.path.join(out, w.name + ".json"), "w") as f: json.dump(head, f)
    with open(os.path.join(out, w.name + ".bin"), "wb") as f: f.write(bytes(blob))
    print("%-9s %6d tris, %d parts, %.1f MB" % (w.name, tris, len(chunks), len(blob) / 1e6), flush=True)
