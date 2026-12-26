"""First-person arms: a sculpted glove skinned to seventeen bones, with armour riveted to single bones.
Hand space: wrist at the origin, +x to the fingertips, +y out of the back of the hand, thumb towards -z (right hand).
Run:  python hands.py <output folder>"""
import sys, os, math, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forge import *
from forge import _occlude
from skimage.measure import marching_cubes

def unit(v): v = np.array(v, float); return v / np.linalg.norm(v)
FING = {   # knuckle, direction, three lengths, radii at the four joints
    "thumb":  ((.020, -.007, -.026), unit((.64, -.26, -.72)), (.046, .036, .027), (.0150, .0118, .0106, .0088)),
    "index":  ((.092, .002, -.028), unit((.990, -.02, -.14)), (.045, .028, .024), (.0118, .0104, .0096, .0080)),
    "middle": ((.096, .005, -.0065), unit((1., -.02, -.012)), (.049, .032, .025), (.0120, .0106, .0098, .0082)),
    "ring":   ((.091, .003, .0148), unit((.992, -.02, .125)), (.045, .030, .024), (.0116, .0102, .0094, .0079)),
    "pinky":  ((.081, -.002, .0345), unit((.965, -.02, .262)), (.036, .023, .021), (.0106, .0092, .0084, .0072))}
BONES = [("palm", -1, (0, 0, 0)), ("arm", 0, (0, 0, 0))]
CHAIN = {}
for n, (o, d, L, R) in FING.items():
    p = [np.array(o)]
    for q in L: p.append(p[-1] + d * q)
    CHAIN[n] = (p, R, len(BONES))
    for i in range(3): BONES.append(("%s%d" % (n, i), 0 if i == 0 else len(BONES) - 1, tuple(p[i])))

def capsule(P, a, b, ra, rb):
    ab = b - a; t = np.clip(((P - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(P - a - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)
def ball(P, c, r): r = np.array(r); q = (P - np.array(c)) / r; k = np.linalg.norm(q, axis=-1); return (k - 1) * r.min()
def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)

def field(P):
    palm = None
    for n, (o, w, r0, r1) in {"index": ((.002, -.001, -.016), 0, .0165, .0138), "middle": ((.0, .001, -.004), 0, .0170, .0142), "ring": ((.0, .000, .009), 0, .0165, .0136), "pinky": ((.002, -.003, .018), 0, .0155, .0126)}.items():
        c = capsule(P, np.array(o), CHAIN[n][0][0] - np.array((.004, .003, 0)), r0, r1); palm = c if palm is None else smin(palm, c, .012)
    palm = smin(palm, ball(P, (.038, -.013, -.024), (.034, .016, .017)), .012)
    palm = smin(palm, ball(P, (.036, -.012, .021), (.036, .014, .014)), .012)
    d = palm
    fingers = None
    for n, (p, R, _) in CHAIN.items():
        f = None
        for i in range(3): c = capsule(P, p[i], p[i + 1] - (p[i + 1] - p[i]) * (.12 if i == 2 else 0), R[i], R[i + 1]); f = c if f is None else smin(f, c, .003)
        ax = unit(p[3] - p[0])
        for i in (1, 2):                                     # creases at the joints, and a raised seam over them
            t = (P - p[i]) @ ax; f = f + .0011 * np.exp(-(t / .0016) ** 2) * (P[..., 1] < p[i][1]) - .0008 * np.exp(-(t / .0050) ** 2) * (P[..., 1] > p[i][1])
        t = (P - p[0]) @ ax; f = f + .0010 * np.exp(-((t - .012) / .0014) ** 2)
        if n == "thumb": d = smin(d, f, .012)
        else: fingers = f if fingers is None else np.minimum(fingers, f)
    d = smin(d, fingers, .0055)
    q = np.sqrt((P[..., 1] / .86) ** 2 + (P[..., 2] / 1.10) ** 2)     # cuff, gathered in folds
    x = P[..., 0]; r = .0300 + .0016 * np.sin(x * 560.) * np.clip((-x - .002) / .02, 0, 1) - .06 * np.clip(x + .006, -.05, .02)
    cuff = np.maximum(q - r, np.maximum(-x - .062, x - .012))
    return smin(d, cuff, .010)

def glove():
    h = .00125
    ax = [np.arange(a, b, h) for a, b in ((-.066, .215), (-.050, .040), (-.090, .070))]
    P = np.stack(np.meshgrid(*ax, indexing="ij"), -1)
    F = np.concatenate([field(P[i:i + 24]) for i in range(0, len(ax[0]), 24)])
    v, f, n, _ = marching_cubes(F, 0., spacing=(h, h, h)); v += np.array([a[0] for a in ax])
    me = bpy.data.meshes.new("g"); me.from_pydata(v.tolist(), [], f.tolist()); ob = bpy.data.objects.new("g", me); bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("d", "DECIMATE"); m.ratio = 11000 / len(f); bpy.context.view_layer.objects.active = ob; ob.select_set(True); bpy.ops.object.modifier_apply(modifier="d")
    me = ob.data; me.calc_loop_triangles()
    V = np.array([q.co[:] for q in me.vertices]); T = np.array([t.vertices[:] for t in me.loop_triangles])
    e = 6e-4; N = np.stack([field(V + np.eye(3)[i] * e) - field(V - np.eye(3)[i] * e) for i in range(3)], 1); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
    a, b, c = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]
    if np.mean(np.einsum("ij,ij->i", np.cross(b - a, c - a), N[T[:, 0]])) < 0: T = T[:, ::-1]
    return V, N, T

def weights(V):
    """Blend across each joint by how far along its finger a vertex sits."""
    W = np.zeros((len(V), len(BONES))); best = np.full(len(V), 1e9)
    pick = np.zeros((len(V), len(BONES)))
    for n, (p, R, first) in CHAIN.items():
        d = np.min([capsule(V, p[i], p[i + 1], R[i], R[i + 1]) for i in range(3)], 0)
        ax = unit(p[3] - p[0]); s = (V - p[0]) @ ax
        w = np.zeros((len(V), len(BONES))); cuts = [0., np.linalg.norm(p[1] - p[0]), np.linalg.norm(p[2] - p[0])]
        width = [.0095 if n != "thumb" else .0140, .0062, .0056]
        step = [np.clip((s - c) / (2 * q) + .5, 0, 1) for c, q in zip(cuts, width)]
        step = [q * q * (3 - 2 * q) for q in step]
        w[:, 0] = 1 - step[0]; w[:, first] = step[0] * (1 - step[1]); w[:, first + 1] = step[1] * (1 - step[2]); w[:, first + 2] = step[2] * step[1]
        on = d < best; best = np.where(on, d, best); pick[on] = w[on]
    pd = capsule(V, np.array((.0, 0, 0)), np.array((.080, 0, 0)), .02, .03)
    W = pick
    k = np.clip((-V[:, 0] - .004) / .022, 0, 1); k = k * k * (3 - 2 * k)
    W = W * (1 - k)[:, None]; W[:, 1] += k
    return W / W.sum(1, keepdims=True)

def shell(w, paint, x0, x1, r0, r1, a0, a1, thick, bevel=.0014, ky=.92, kz=1.08, steps=9, cut=0., glow=0.):
    """A curved plate over the forearm between two angles, 90 being straight out of the back of the hand."""
    rows = []
    for i in range(7):
        t = i / 6; x = x0 + (x1 - x0) * t; r = r0 + (r1 - r0) * t; q = cut * abs(t - .5) * 2
        an = [math.radians(a0 + q + (a1 - a0 - 2 * q) * j / steps) for j in range(steps + 1)]
        rows.append([Vector((x, math.sin(a) * (r + thick) * ky, math.cos(a) * (r + thick) * kz)) for a in an] + [Vector((x, math.sin(a) * r * ky, math.cos(a) * r * kz)) for a in an[::-1]])
    return w.loft(paint, rows, bevel, glow, smooth=30.)

def armour():
    w = Weapon("hand", {"red": "d9592a", "pearl": "cfd3cf", "slate": "3d5162", "graph": "20272d"})
    w.part("palm")
    def plate(paint, pts, y0, y1, bev, ch=None):                # pts in (x, z), standing on the back of the hand
        o = w.poly(paint, [(x, -z) for x, z in pts], y0, y1, bev, chamfer=ch); o.ob.data.transform(Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1)))); return o
    a = plate("graph", [(.014, -.024), (.070, -.031), (.084, -.020), (.086, .010), (.074, .028), (.018, .020)], .0130, .0190, .0014, ((0, .003), .004)); a.turn(-3, "z")
    a = plate("pearl", [(.022, -.017), (.062, -.022), (.072, -.014), (.074, .006), (.064, .019), (.026, .013)], .0180, .0222, .0010, ((0, .0024), .0034)); a.turn(-3, "z")
    a = plate("red", [(.030, -.004), (.060, -.006), (.064, .000), (.058, .005), (.030, .004)], .0215, .0232, .0006); a.turn(-3, "z")
    for x, z in ((.028, -.0125), (.064, -.0150), (.066, .0110), (.030, .0090)): w.screw((x, .0212 - x * .05, z), (0, 1, 0), .0020)
    for n in ("index", "middle", "ring", "pinky"):
        p, R, first = CHAIN[n]; d = unit(p[3] - p[0])
        for i, (paint, t0, t1) in enumerate((("graph", .10, .72), ("graph", .16, .80), ("graph", .18, .66))):
            w.part("%s%d" % (n, i)); a, b = p[i], p[i + 1]; L = np.linalg.norm(b - a); r = (R[i] + R[i + 1]) / 2
            c = a + d * L * (t0 + t1) / 2; h = L * (t1 - t0) / 2; yaw = -math.degrees(math.atan2(d[2], d[0]))
            q = [(-h, -r * .58), (h * .8, -r * .52), (h, 0), (h * .8, r * .52), (-h, r * .58), (-h * 1.15, 0)]
            for pt, pp, lo, hi, bv in (("graph" if i else "pearl", q, r * .72, r * 1.10 + (.0012 if i == 0 else 0), .0008), ("red", [(x * .5, z * .34) for x, z in q], r * 1.08, r * 1.10 + (.0022 if i == 0 else .0006), .0004)):
                if pt == "red" and i: continue
                o = w.poly(pt, [(x, -z) for x, z in pp], lo, hi, bv, chamfer=((0, .0014), .0018) if pt != "red" else None); o.ob.data.transform(Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1)))); o.turn(yaw, "y"); o.move(tuple(c))
    p, R, first = CHAIN["thumb"]; d = unit(p[3] - p[0])
    side = unit(np.cross(d, (0, 1, 0))); up = np.cross(side, d); up = unit(up)
    for i in (0, 1):
        w.part("thumb%d" % i); L = np.linalg.norm(p[i + 1] - p[i]); c = p[i] + d * L * .52; r = (R[i] + R[i + 1]) / 2; h = L * .30
        out = unit(up * .72 - side * .69); wid = unit(np.cross(d, out))
        o = w.poly("graph" if i else "pearl", [(-h, -r * .55), (h * .9, -r * .48), (h * 1.1, 0), (h * .9, r * .48), (-h, r * .55)], r * .74, r * 1.12, .0008, chamfer=((0, .0014), .0018))
        o.ob.data.transform(Matrix(((d[0], wid[0], out[0], c[0]), (d[1], wid[1], out[1], c[1]), (d[2], wid[2], out[2], c[2]), (0, 0, 0, 1))))
    # forearm: sleeve, bracer, strap, wrist unit
    w.part("arm")
    rows = []
    for i in range(30):
        t = i / 29; x = -.046 - .290 * t; r = .0330 + .0150 * min(1, t * 1.6) + .0016 * math.sin(x * 210) * (1 - t * .4) + .0009 * math.sin(x * 517 + 1)
        rows.append([Vector((x, r * .92 * math.cos(TAU * j / 30 + .15 * math.sin(i)), r * 1.08 * math.sin(TAU * j / 30 + .15 * math.sin(i)))) for j in range(30)])
    w.loft("slate", rows, 0., smooth=80.); w.paints["slate"] = ("3b4f60", .86, .0, WRAP)
    shell(w, "graph", -.060, -.232, .0365, .0490, -20, 200, .0040, cut=10); shell(w, "pearl", -.074, -.214, .0412, .0522, 22, 158, .0038, cut=12)
    shell(w, "red", -.088, -.122, .0466, .0494, 60, 120, .0012, .0005); shell(w, "graph", -.140, -.196, .0496, .0536, 66, 114, .0022, .0010, cut=3)
    for i in range(3): shell(w, "glow", -.150 - i * .014, -.156 - i * .014, .0526 + i * .0010, .0530 + i * .0010, 76, 104, .0008, 0, glow=1.1)
    for x, r in ((-.056, .0358), (-.224, .0496)): w.lathe("ink", [(-.007, r - .002), (-.007, r + .0024), (.007, r + .0024), (.007, r - .002), (-.007, r - .002)], (x, 0, 0), n=44, bevel=.0010, squash=.90)
    w.hoop("graph", (-.040, 0, 0), (1, 0, 0), .0290, .0345, .0120, 44, .0016)
    for a in (40, 140): 
        q = math.radians(a)
        for x in (-.082, -.206): w.screw((x, math.sin(q) * (.0460 - x * .035) * .92, math.cos(q) * (.0460 - x * .035) * 1.08), (0, math.sin(q), math.cos(q)), .0030)
    return w

if __name__ == "__main__":
    out = sys.argv[1]; bpy.ops.wm.read_factory_settings(use_empty=True)
    V, N, T = glove(); W = weights(V)
    palm = np.clip(-N[:, 1] * 1.6 - .25, 0, 1)
    fab = np.array(hexrgb("1d252c")); pad = np.array(hexrgb("12161a")); tip = np.array(hexrgb("2a343c"))
    col = fab * (1 - palm[:, None]) + pad * palm[:, None]
    kind = np.where(palm > .5, GRIP, WRAP) / 32.
    import forge
    keep = {}
    def grab(w, chunks, out): keep.update(chunks)
    real = forge._write; forge._write = grab; w = armour(); finish(w, out); forge._write = real
    I = T.reshape(-1); soft = [V[I], N[I], col[I], np.stack([np.full(len(I), .84), np.zeros(len(I)), np.zeros(len(I)), kind[I]], 1), np.zeros((len(I), 2)), np.full((len(I), 2), -1.)]
    solo = {"glove": soft}; _occlude(solo, 40, .030)
    names = [b[0] for b in BONES]; P = {k: [soft[k]] for k in range(6)}; P[6] = [solo["glove"][6]]; BW = [W[I]]
    for part, c in keep.items():
        for k in range(7): P[k].append(c[k])
        q = np.zeros((len(c[0]), len(BONES))); q[:, names.index(part)] = 1.; BW.append(q)
    P = {k: np.concatenate(v) for k, v in P.items()}; BW = np.concatenate(BW)
    order = np.argsort(-BW, 1)[:, :4]; top = np.take_along_axis(BW, order, 1); top /= top.sum(1, keepdims=True)
    Vx = np.concatenate([P[0], P[1], P[2], P[6][:, None], P[3], P[4], P[5], order, top], 1).astype(np.float32)
    key = np.round(Vx * np.array([4e4] * 3 + [60] * 3 + [255] * 8 + [255] * 2 + [10] * 2 + [1] * 4 + [200] * 4)).astype(np.int64)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); idx = inv.reshape(-1, 3).astype(np.uint32)
    idx = idx[(idx[:, 0] != idx[:, 1]) & (idx[:, 1] != idx[:, 2]) & (idx[:, 0] != idx[:, 2])][:, ::-1]
    axes = {n: [float(q) for q in unit(np.cross(FING[n][1], (0, -1, 0)))] for n in FING}
    json.dump({"verts": len(first), "tris": len(idx), "bones": BONES, "axes": axes}, open(os.path.join(out, "hand.rig"), "w"))
    open(os.path.join(out, "hand.raw"), "wb").write(Vx[first].tobytes() + idx.tobytes())
    print("hand", len(idx), "tris", len(first), "verts")
