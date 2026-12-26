class_name Geo
extends RefCounted
## Mesh construction helpers: bevelled boxes, tubes, wall panels with openings.

static var _cache := {}
static var _plans := {}

## Box with rolled edges. UVs are metres from the middle of each face and UV2 is the face's half size, so a
## shader can fit detail to it. With no bevel the width is negative: the shader rolls the edge itself.
## From far enough away the bevel is dropped and twelve triangles are left.
static func rbox(size: Vector3, r := 0.01) -> ArrayMesh:
	var key := "rb%s_%.4f" % [size, r]
	if _cache.has(key): return _cache[key]
	r = minf(r, minf(size.x, minf(size.y, size.z)) * 0.49)
	if r <= 0.0005: r = 0.0
	var t: Dictionary = _box_plan(0 if r == 0.0 else (1 if r < 0.05 else (2 if r < 0.2 else 3)))
	var h := size * 0.5; var inner := h - Vector3(r, r, r)
	var side: PackedVector3Array = t.side; var normal: PackedVector3Array = t.normal
	var face: PackedVector3Array = t.face; var at: PackedVector2Array = t.at; var past: PackedVector2Array = t.past
	var pos := PackedVector3Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array()
	pos.resize(side.size()); uv.resize(side.size()); uv2.resize(side.size())
	for i in side.size():
		pos[i] = side[i] * inner + normal[i] * r if i < t.rolled else side[i] * h
		var half_ := Vector2(h.x, h.y) if face[i].z != 0.0 else (Vector2(h.z, h.y) if face[i].x != 0.0 else Vector2(h.x, h.z))
		uv[i] = at[i] * (half_ - Vector2(r, r)) + past[i] * r if i < t.rolled else at[i] * half_
		uv2[i] = half_ if r > 0.0 else Vector2(-half_.x, half_.y)
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos; arrays[Mesh.ARRAY_NORMAL] = normal; arrays[Mesh.ARRAY_TANGENT] = t.tangent
	arrays[Mesh.ARRAY_TEX_UV] = uv; arrays[Mesh.ARRAY_TEX_UV2] = uv2; arrays[Mesh.ARRAY_INDEX] = t.index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {r * 0.42: t.plain} if r > 0.0 else {})
	if r > 0.0: m.set_meta("plain", [t.plain, r * 0.42])
	_cache[key] = m
	return m

## Several single-surface meshes joined into one, each with its own placing. Rolled boxes keep their cheap
## version for distance.
static func weld(parts: Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	var plain := PackedInt32Array()
	var error := 0.0
	var first := 0
	for part in parts:
		var mesh: Mesh = part[0]
		tool.append_from(mesh, 0, part[1])
		var arrays := mesh.surface_get_arrays(0)
		var own = arrays[Mesh.ARRAY_INDEX]
		if mesh.has_meta("plain"):
			own = mesh.get_meta("plain")[0]
			error = maxf(error, mesh.get_meta("plain")[1])
		elif own == null: own = PackedInt32Array(range(arrays[Mesh.ARRAY_VERTEX].size()))
		for i in own: plain.append(first + i)
		first += arrays[Mesh.ARRAY_VERTEX].size()
	if error == 0.0: return tool.commit()
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays(), [], {error: plain})
	return out

## Everything about a rolled box that does not depend on its size. Each face reaches round to the middle of
## its edges, 45 degrees over, where it meets its neighbour. Four square corners per face come last.
static func _box_plan(segs: int) -> Dictionary:
	if _plans.has(segs): return _plans[segs]
	var side := PackedVector3Array(); var normal := PackedVector3Array(); var face := PackedVector3Array()
	var at := PackedVector2Array(); var past := PackedVector2Array(); var tangent := PackedFloat32Array()
	var index := PackedInt32Array(); var plain := PackedInt32Array()
	var axes := [[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP]]
	var lines := []                    # [which side, how far past the flat, in radii]
	if segs > 0:
		for k in segs + 1: lines.append([-1.0, -tan(PI * 0.25 * (1.0 - float(k) / segs))])
		for k in range(segs, -1, -1): lines.append([1.0, tan(PI * 0.25 * (1.0 - float(k) / segs))])
	var put := func(n: Vector3, u: Vector3, v: Vector3, su: float, sv: float, ou: float, ov: float):
		var nn := (n + u * ou + v * ov).normalized()
		var tt := (u - nn * nn.dot(u)).normalized()
		side.append(n + u * su + v * sv); normal.append(nn); face.append(n)
		at.append(Vector2(su, -sv)); past.append(Vector2(ou, -ov))
		tangent.append_array([tt.x, tt.y, tt.z, 1.0])
	var w := lines.size()
	for ax in axes:
		var first := side.size()
		for row in lines:
			for col in lines: put.call(ax[0], ax[1], ax[2], col[0], row[0], col[1], row[1])
		for j in w - 1:
			for i in w - 1:
				var a := first + j * w + i
				index.append_array([a, a + w + 1, a + 1, a, a + w, a + w + 1])
	var rolled := side.size()
	for ax in axes:
		var a := side.size()
		for c in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]: put.call(ax[0], ax[1], ax[2], c[0], c[1], 0.0, 0.0)
		plain.append_array([a, a + 2, a + 1, a, a + 3, a + 2])
	_plans[segs] = {"side": side, "normal": normal, "face": face, "at": at, "past": past, "tangent": tangent,
		"index": index if segs > 0 else plain, "plain": plain, "rolled": rolled}
	return _plans[segs]

## Flat wall panel in the XY plane (facing +Z) with rectangular openings. holes: Array of Rect2 in local metres.
static func wall_panel(w: float, h: float, holes: Array) -> ArrayMesh:
	var xs := [0.0, w]; var ys := [0.0, h]
	for r in holes:
		xs.append(r.position.x); xs.append(r.position.x + r.size.x)
		ys.append(r.position.y); ys.append(r.position.y + r.size.y)
	xs.sort(); ys.sort()
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in xs.size() - 1:
		for j in ys.size() - 1:
			var x0: float = xs[i]; var x1: float = xs[i + 1]; var y0: float = ys[j]; var y1: float = ys[j + 1]
			if x1 - x0 < 1e-4 or y1 - y0 < 1e-4: continue
			var c := Vector2((x0 + x1) * 0.5, (y0 + y1) * 0.5)
			var inside := false
			for r in holes:
				if r.has_point(c): inside = true; break
			if inside: continue
			var q := [Vector3(x0, y0, 0), Vector3(x1, y0, 0), Vector3(x1, y1, 0), Vector3(x0, y1, 0)]
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_normal(Vector3(0, 0, 1)); st.set_uv(Vector2(q[k].x, -q[k].y)); st.add_vertex(q[k])
	st.generate_tangents()
	return st.commit()

## Tube along a polyline (closed ring cross-section).
static func tube(points: PackedVector3Array, radius: float, sides := 8) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	for i in points.size():
		var t: Vector3
		if i == 0: t = points[1] - points[0]
		elif i == points.size() - 1: t = points[i] - points[i - 1]
		else: t = points[i + 1] - points[i - 1]
		t = t.normalized()
		var up := Vector3.UP if abs(t.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		var b1 := t.cross(up).normalized(); var b2 := t.cross(b1).normalized()
		var ring := []
		for s in sides + 1:
			var a := TAU * s / sides
			var nrm := b1 * cos(a) + b2 * sin(a)
			ring.append([points[i] + nrm * radius, nrm, Vector2(float(s) / sides, float(i))])
		rings.append(ring)
	for i in rings.size() - 1:
		for s in sides:
			var a = rings[i][s]; var b = rings[i][s + 1]; var c = rings[i + 1][s + 1]; var d = rings[i + 1][s]
			for v in [a, b, c, a, c, d]:
				st.set_normal(v[1]); st.set_uv(v[2]); st.add_vertex(v[0])
	return st.commit()

static func cyl(r: float, h: float, segs := 16, r_top := -1.0) -> CylinderMesh:
	var key := "cy%.3f_%.3f_%d_%.3f" % [r, h, segs, r_top]
	if _cache.has(key): return _cache[key]
	var c := CylinderMesh.new(); c.bottom_radius = r; c.top_radius = r if r_top < 0 else r_top; c.height = h; c.radial_segments = segs; c.rings = 1
	_cache[key] = c
	return c

static func torus(R: float, r: float, segs := 24, ring := 10) -> TorusMesh:
	var key := "to%.3f_%.3f" % [R, r]
	if _cache.has(key): return _cache[key]
	var t := TorusMesh.new(); t.inner_radius = R - r; t.outer_radius = R + r; t.rings = segs; t.ring_segments = ring
	_cache[key] = t
	return t

static func sphere(r: float, segs := 16) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2; s.radial_segments = segs; s.rings = segs / 2
	return s

# ---------------------------------------------------------------- custom solids
## Quad a,b,c,d counter-clockwise seen from outside (flat shaded).
static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uvs := 1.0) -> void:
	var n := (b - a).cross(c - a)
	if n.length() < 1e-9: n = (c - a).cross(d - a)
	n = n.normalized()
	var u := (b - a).normalized(); var v := n.cross(u)
	for p in [a, c, b, a, d, c]:
		st.set_normal(n); st.set_uv(Vector2(p.dot(u), -p.dot(v)) * uvs); st.add_vertex(p)

static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	var u := (b - a).normalized(); var v := n.cross(u)
	for p in [a, c, b]:
		st.set_normal(n); st.set_uv(Vector2(p.dot(u), -p.dot(v))); st.add_vertex(p)

## Tapered box along Z: back face (z=-l/2) w0 x h0, front face (z=+l/2) w1 x h1 raised by dy.
static func tbox(l: float, w0: float, h0: float, w1: float, h1: float, dy := 0.0, dx := 0.0) -> ArrayMesh:
	var key := "tb%.3f_%.3f_%.3f_%.3f_%.3f_%.3f_%.3f" % [l, w0, h0, w1, h1, dy, dx]
	if _cache.has(key): return _cache[key]
	var z0 := -l * 0.5; var z1 := l * 0.5
	var b := [Vector3(-w0 / 2, -h0 / 2, z0), Vector3(w0 / 2, -h0 / 2, z0), Vector3(w0 / 2, h0 / 2, z0), Vector3(-w0 / 2, h0 / 2, z0)]
	var f := [Vector3(-w1 / 2 + dx, -h1 / 2 + dy, z1), Vector3(w1 / 2 + dx, -h1 / 2 + dy, z1), Vector3(w1 / 2 + dx, h1 / 2 + dy, z1), Vector3(-w1 / 2 + dx, h1 / 2 + dy, z1)]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	quad(st, f[0], f[1], f[2], f[3])            # front +z
	quad(st, b[1], b[0], b[3], b[2])            # back -z
	quad(st, b[1], b[2], f[2], f[1])            # +x
	quad(st, b[0], f[0], f[3], b[3])            # -x
	quad(st, b[3], f[3], f[2], b[2])            # top
	quad(st, b[0], b[1], f[1], f[0])            # bottom
	st.generate_tangents()
	var m := st.commit(); _cache[key] = m
	return m

## Extrude a 2D polygon (XY, counter-clockwise) along +Z by depth, centred.
static func prism(poly: PackedVector2Array, depth: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z0 := -depth * 0.5; var z1 := depth * 0.5
	var idx := Geometry2D.triangulate_polygon(poly)
	for i in range(0, idx.size(), 3):
		var a := poly[idx[i]]; var b := poly[idx[i + 1]]; var c := poly[idx[i + 2]]
		tri(st, Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1), Vector3(c.x, c.y, z1))
		tri(st, Vector3(a.x, a.y, z0), Vector3(c.x, c.y, z0), Vector3(b.x, b.y, z0))
	for i in poly.size():
		var a := poly[i]; var b := poly[(i + 1) % poly.size()]
		quad(st, Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1))
	st.generate_tangents()
	return st.commit()

## Surface of revolution around Y. profile: Vector2(radius, y) from bottom to top.
static func lathe(profile: PackedVector2Array, segs := 24, smooth := true) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size() - 1:
		var p0 := profile[i]; var p1 := profile[i + 1]
		for s in segs:
			var a0 := TAU * s / segs; var a1 := TAU * (s + 1) / segs
			var A := Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x); var B := Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var C := Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x); var D := Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			if smooth:
				var dr := p1 - p0; var nn := Vector2(dr.y, -dr.x).normalized()
				var verts := [[A, a0, 0], [C, a1, 1], [D, a0, 1], [A, a0, 0], [B, a1, 0], [C, a1, 1]]
				for vv in verts:
					var ang: float = vv[1]
					st.set_normal(Vector3(cos(ang) * nn.x, nn.y, sin(ang) * nn.x))
					st.set_uv(Vector2(ang / TAU * 6.28 * maxf(p0.x, 0.1), -(p0.y if vv[2] == 0 else p1.y)))
					st.add_vertex(vv[0])
			else:
				quad(st, A, D, C, B)
	st.generate_tangents()
	return st.commit()

## Arc of a ring with a rectangular cross-section (width radial w, height h), in the XZ plane.
static func ring_arc(R: float, w: float, h: float, a0: float, a1: float, segs := 48) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in segs:
		var t0 := lerpf(a0, a1, float(s) / segs); var t1 := lerpf(a0, a1, float(s + 1) / segs)
		var d0 := Vector3(cos(t0), 0, sin(t0)); var d1 := Vector3(cos(t1), 0, sin(t1))
		var ri := R - w * 0.5; var ro := R + w * 0.5; var y0 := -h * 0.5; var y1 := h * 0.5
		var i0b := d0 * ri + Vector3(0, y0, 0); var i1b := d1 * ri + Vector3(0, y0, 0); var o0b := d0 * ro + Vector3(0, y0, 0); var o1b := d1 * ro + Vector3(0, y0, 0)
		var i0t := i0b + Vector3(0, h, 0); var i1t := i1b + Vector3(0, h, 0); var o0t := o0b + Vector3(0, h, 0); var o1t := o1b + Vector3(0, h, 0)
		quad(st, o0b, o0t, o1t, o1b)       # outer
		quad(st, i0b, i1b, i1t, i0t)       # inner
		quad(st, i0t, i1t, o1t, o0t)       # top
		quad(st, i0b, o0b, o1b, i1b)       # bottom
	st.generate_tangents()
	return st.commit()

## Height-field terrain centred on origin. hf(x, z) -> y.
static func terrain(size: float, res: int, hf: Callable) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := size / res
	var e := step * 0.5
	var pts := []
	for j in res + 1:
		for i in res + 1:
			var x := -size * 0.5 + i * step; var z := -size * 0.5 + j * step
			var y: float = hf.call(x, z)
			var n := Vector3(hf.call(x - e, z) - hf.call(x + e, z), 2 * e, hf.call(x, z - e) - hf.call(x, z + e)).normalized()
			pts.append([Vector3(x, y, z), n])
	for j in res:
		for i in res:
			var a = pts[j * (res + 1) + i]; var b = pts[j * (res + 1) + i + 1]; var c = pts[(j + 1) * (res + 1) + i + 1]; var d = pts[(j + 1) * (res + 1) + i]
			for v in [a, b, c, a, c, d]:
				st.set_normal(v[1]); st.set_uv(Vector2(v[0].x, v[0].z)); st.add_vertex(v[0])
	st.generate_tangents()
	return st.commit()

## Irregular boulder: subdivided icosahedron displaced by noise, squashed/stretched.
static func rock(seed: int, radius := 1.0, stretch := Vector3.ONE, subdiv := 3, rough := 0.35) -> ArrayMesh:
	var key := "rk%d_%.2f_%s_%d_%.2f" % [seed, radius, stretch, subdiv, rough]
	if _cache.has(key): return _cache[key]
	var t := (1.0 + sqrt(5.0)) / 2.0
	var verts := [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	for i in verts.size(): verts[i] = verts[i].normalized()
	var faces := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	for _s in subdiv:
		var mid := {}
		var nf := []
		for f in faces:
			var m := []
			for k in 3:
				var a: int = f[k]; var b: int = f[(k + 1) % 3]
				var kk := "%d_%d" % [mini(a, b), maxi(a, b)]
				if not mid.has(kk):
					verts.append(((verts[a] + verts[b]) * 0.5).normalized()); mid[kk] = verts.size() - 1
				m.append(mid[kk])
			nf.append([f[0], m[0], m[2]]); nf.append([f[1], m[1], m[0]]); nf.append([f[2], m[2], m[1]]); nf.append([m[0], m[1], m[2]])
		faces = nf
	var nz := FastNoiseLite.new(); nz.seed = seed; nz.frequency = 1.1; nz.fractal_octaves = 4
	var cut := Vector3(randf_range(-1, 1), randf_range(-0.2, 1), randf_range(-1, 1)).normalized() if false else Vector3.ZERO
	for i in verts.size():
		var v: Vector3 = verts[i]
		var d := 1.0 + nz.get_noise_3dv(v * 1.7) * rough * 2.0
		# faceted planes for a chiselled look
		d = minf(d, 1.0 + rough * 0.3 - absf(v.dot(Vector3(0.6, 0.2, 0.77).rotated(Vector3.UP, seed))) * 0.15)
		verts[i] = v * d * radius * stretch
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in faces:
		for k in [0, 2, 1]:
			var v: Vector3 = verts[f[k]]
			st.set_uv(Vector2(v.x + v.z, v.y)); st.add_vertex(v)
	st.generate_normals()
	st.generate_tangents()
	var m := st.commit(); _cache[key] = m
	return m

## Chamfered extrusion of a convex-ish polygon (XY, counter-clockwise) along Z. Every edge gets a
## 45° chamfer of width b so it catches highlights like a real machined/moulded part.
static func bprism(poly: PackedVector2Array, depth: float, b := 0.01) -> ArrayMesh:
	var n := poly.size()
	var inset := PackedVector2Array()
	for i in n:
		var p0 := poly[(i - 1 + n) % n]; var p1 := poly[i]; var p2 := poly[(i + 1) % n]
		var e0 := (p1 - p0).normalized(); var e1 := (p2 - p1).normalized()
		var n0 := Vector2(-e0.y, e0.x); var n1 := Vector2(-e1.y, e1.x)   # inward normals for CCW
		var bis := (n0 + n1).normalized()
		var s := maxf(bis.dot(n0), 0.35)
		inset.append(p1 + bis * (b / s))
	var z0 := -depth * 0.5; var z1 := depth * 0.5
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx := Geometry2D.triangulate_polygon(inset)
	for i in range(0, idx.size(), 3):
		var a := inset[idx[i]]; var c := inset[idx[i + 1]]; var d := inset[idx[i + 2]]
		tri(st, Vector3(a.x, a.y, z1), Vector3(c.x, c.y, z1), Vector3(d.x, d.y, z1))
		tri(st, Vector3(a.x, a.y, z0), Vector3(d.x, d.y, z0), Vector3(c.x, c.y, z0))
	for i in n:
		var j := (i + 1) % n
		var o0 := poly[i]; var o1 := poly[j]; var i0 := inset[i]; var i1 := inset[j]
		# side wall
		quad(st, Vector3(o0.x, o0.y, z0 + b), Vector3(o1.x, o1.y, z0 + b), Vector3(o1.x, o1.y, z1 - b), Vector3(o0.x, o0.y, z1 - b))
		# front and back chamfers
		quad(st, Vector3(o0.x, o0.y, z1 - b), Vector3(o1.x, o1.y, z1 - b), Vector3(i1.x, i1.y, z1), Vector3(i0.x, i0.y, z1))
		quad(st, Vector3(i0.x, i0.y, z0), Vector3(i1.x, i1.y, z0), Vector3(o1.x, o1.y, z0 + b), Vector3(o0.x, o0.y, z0 + b))
	st.generate_tangents()
	return st.commit()

## Rounded-rectangle polygon helper.
static func rrect(w: float, h: float, r: float, segs := 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	var cs := [Vector2(w * 0.5 - r, -h * 0.5 + r), Vector2(w * 0.5 - r, h * 0.5 - r), Vector2(-w * 0.5 + r, h * 0.5 - r), Vector2(-w * 0.5 + r, -h * 0.5 + r)]
	for k in 4:
		for s in segs + 1:
			var a := -PI * 0.5 + k * PI * 0.5 + PI * 0.5 * s / segs
			out.append(cs[k] + Vector2(cos(a), sin(a)) * r)
	return out
