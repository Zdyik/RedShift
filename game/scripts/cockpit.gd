class_name Cockpit
extends Node3D
## Courier flight deck v2, built around the pilot's eye at the origin (looking -Z).
## Wide windscreen in a heavy chamfered frame with warm strip lights; glare shield; an ultra-wide
## main display (ship schematic, systems, scanner, target) in a deep bezel; three chunky key blocks
## with a lit rotary selector; angled side display pods; modular warm-grey side consoles with vents,
## screws and stencils; crew seats at the edges; thermos on the shelf; working stick and throttle.

var data := {"keys_status": ["SYS", "SHLD", "DMG", "LOG"], "keys_scanner": ["RNG", "TGT", "FILT", "IFF"], "keys_nav": ["DOCK", "WPT", "JUMP", "MAP"], "keys_comms": ["CH", "MUTE", "HAIL", "LOG"], "keys_power": ["ENG", "SYS", "WPN", "JMP"]}
var stick: Node3D
var throttle_lever: Node3D
var blinkers: Array = []
var font: Font
var tt := 0.0
var M := {}
var rng := RandomNumberGenerator.new()
var dial_pointer: Node3D

var with_frame := true

# The instruments are sealed inside the nose. The five screen viewports
# should sleep with their meshes, even if another camera is filming the ship.
var panels:Array[SubViewport]=[]
var screens_on:=true
func _ready():
	_cache_screens.call_deferred()

func _cache_screens():
	panels.assign(find_children("*","SubViewport",true,false))

func _process(_delta:float):
	var camera:=get_viewport().get_camera_3d()
	if not camera:return
	var d2:=camera.global_position.distance_squared_to(global_position)
	var show:=d2<48.*48. if visible else d2<42.*42.
	if visible!=show:visible=show
	# The screen bank lies just forward of the seat. A crew member facing
	# the exit can keep the seat and its shadows without drawing five LCDs.
	var offset:=to_global(Vector3(0,-.18,-.95))-camera.global_position
	# The bridge ends well before the mess. Keep the console geometry at
	# its original range, but stop updating its textures through two doors.
	var live:=show and d2 < 18.*18. and camera.global_basis.z.dot(offset)<1.55
	if screens_on==live or panels.is_empty():return
	screens_on=live
	for vp in panels:
		vp.render_target_update_mode=SubViewport.UPDATE_ONCE if live else SubViewport.UPDATE_DISABLED
		(vp.get_child(0) as Mfd).refresh=live

func build(f: Font) -> void:
	font = f
	rng.seed = 77
	M.panel = Mats.sm("interior", {"kind": 1, "col": Color(0.34, 0.33, 0.31), "rough": 0.55, "wear": 0.12, "dust": 0.4})
	M.panel_lt = Mats.sm("interior", {"kind": 1, "col": Color(0.46, 0.45, 0.42), "rough": 0.5, "wear": 0.12, "dust": 0.4})
	M.dark = Mats.sm("interior", {"kind": 0, "col": Color(0.05, 0.052, 0.056), "rough": 0.7})
	M.recess = Mats.sm("interior", {"kind": 1, "col": Color(0.1, 0.1, 0.105), "rough": 0.6, "wear": 0.3})
	M.brushed = Mats.sm("interior", {"kind": 2, "col2": Color(0.6, 0.6, 0.6)})
	M.leather = Mats.sm("interior", {"kind": 3, "col": Color(0.2, 0.14, 0.1), "rough": 0.55})
	M.leather_dk = Mats.sm("interior", {"kind": 3, "col": Color(0.07, 0.06, 0.055), "rough": 0.6})
	M.gloss = Mats.std(Color(0.012, 0.013, 0.015), 0.22, 0.0)
	M.gloss.clearcoat_enabled = true; M.gloss.clearcoat = 0.4; M.gloss.clearcoat_roughness = 0.2
	M.rubber = Mats.solid(Color(0.02, 0.02, 0.02), 0.85)
	M.titanium = Mats.solid(Color(0.58,0.56,0.51), 0.31, 0.76)
	M.enamel = Mats.solid(Color(0.69,0.72,0.73), 0.34, 0.16)
	M.fascia = Mats.solid(Color(0.065,0.095,0.132), 0.37, 0.37)
	M.tick = Mats.std(Color(0.28,0.38,0.46),0.43,0.24,Color(0.47,0.75,0.88),0.8)
	M.key = Mats.solid(Color(0.12, 0.12, 0.125), 0.5)
	M.warm = Mats.std(Color(0.5, 0.35, 0.2), 0.3, 0.0, Color(1.0, 0.74, 0.42), 5.0)
	M.white = Mats.std(Color(0.6, 0.65, 0.7), 0.3, 0.0, Color(0.85, 0.92, 1.0), 4.0)
	M.amber = Mats.std(Color(0.3, 0.15, 0.03), 0.4, 0.0, Color(1.0, 0.55, 0.12), 4.0)
	M.blue = Mats.std(Color(0.05, 0.15, 0.25), 0.4, 0.0, Color(0.35, 0.8, 1.0), 4.0)
	M.green = Mats.std(Color(0.05, 0.2, 0.08), 0.4, 0.0, Color(0.3, 1.0, 0.45), 3.0)
	M.red = Mats.std(Color(0.25, 0.03, 0.02), 0.4, 0.0, Color(1.0, 0.18, 0.1), 3.0)
	M.hazard = Mats.sm("hull", {"base_col": Color(0.75, 0.55, 0.1), "alt_col": Color(0.75, 0.55, 0.1), "accent_col": Color(0.75, 0.55, 0.1), "accent": 1.0, "hazard": 1.0, "scale": 8.0, "grime": 0.5, "wear": 0.6, "metal": 0.2, "rough": 0.55, "groove": 0.0})
	if with_frame: _frame()
	_dash()
	_side_pods()
	_consoles()
	_seats()
	_props()
	_lights()
	_batch_fittings()

# The whole console moves with the ship. Submit repeated fasteners, key
# bodies and louvers as instances. Keep each local basis for material UVs.
func _batch_fittings() -> void:
	var groups := {}
	for part: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		if not part.visible or part.get_child_count() or part in blinkers: continue
		if not part.mesh or not part.material_override or part.material_overlay: continue
		if part.visibility_range_end > 0. or part.get_script() or part.mesh.get_surface_count() != 1: continue
		var pose := part.transform
		var ancestor := part.get_parent()
		while ancestor != self and ancestor is Node3D and ancestor not in [stick,throttle_lever,dial_pointer]:
			pose = (ancestor as Node3D).transform * pose
			ancestor = ancestor.get_parent()
		if ancestor != self: continue
		var key := [part.mesh,part.material_override,part.layers,part.cast_shadow]
		if not groups.has(key): groups[key] = []
		groups[key].append([part,pose])
	for key in groups:
		var parts: Array = groups[key]
		if parts.size() < 3: continue
		var batch := Kit.multi(self,key[0],key[1],parts.map(func(item): return item[1]))
		batch.layers = key[2]
		batch.cast_shadow = key[3]
		for item in parts: item[0].free()

# ------------------------------------------------------------------ helpers
func _bp(parent: Node3D, w: float, h: float, d: float, mat: Material, pos: Vector3, rot := Vector3.ZERO, r := 0.012, bevel := 0.006) -> MeshInstance3D:
	return Kit.mi(parent, Geo.bprism(Geo.rrect(w, h, minf(r, minf(w, h) * 0.45)), d, bevel), mat, pos, rot)

## A machined module: chamfered body, inset darker face plate, corner screws, optional vent slats.
func _module(parent: Node3D, w: float, h: float, d: float, pos: Vector3, rot := Vector3.ZERO, vents := 0, mat: Material = null) -> Node3D:
	var n := Node3D.new(); n.position = pos; n.rotation_degrees = rot; parent.add_child(n)
	_bp(n, w, h, d, mat if mat else M.panel, Vector3.ZERO, Vector3.ZERO, 0.015, 0.007)
	_bp(n, w - 0.03, h - 0.03, 0.006, M.recess, Vector3(0, 0, d * 0.5 + 0.001), Vector3.ZERO, 0.01, 0.002)
	var scr := Geo.cyl(0.0045, 0.004, 8)
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		Kit.mi(n, scr, M.brushed, Vector3(c.x * (w * 0.5 - 0.009), c.y * (h * 0.5 - 0.009), d * 0.5 + 0.002), Vector3(90, 0, 0))
	if vents > 0:
		var vx := []
		for k in vents:
			vx.append(Transform3D(Basis().scaled(Vector3(w * 0.55, 0.004, 0.006)), Vector3(0, -h * 0.25 + k * 0.011, d * 0.5 + 0.005)))
		Kit.multi(n, Kit.unit_box(), M.dark, vx, false)
	return n

func _strip(parent: Node3D, a: Vector3, b: Vector3, mat: Material, w := 0.012) -> void:
	Kit.beam(parent, a, b, w, w * 0.5, mat, Vector3.UP, 0.002)

func _label(parent: Node3D, text: String, pos: Vector3, rot := Vector3.ZERO, size := 26, col := Color(0.85, 0.84, 0.8)) -> void:
	var l := Kit.label(parent, text, pos, size, col, 1.0, rot, font)
	l.pixel_size = 0.0004; l.shaded = true

# ------------------------------------------------------------------ windscreen frame
func _frame() -> void:
	for side in [-1.0, 1.0]:
		# A-pillar: heavy chamfered beam from the dash corner up to the roof
		var a := Vector3(side * 1.22, -0.26, -1.28); var b := Vector3(side * 0.93, 0.78, -0.6)
		Kit.beam(self, a, b, 0.2, 0.15, M.panel, Vector3(0, 0, -1), 0.03)
		Kit.beam(self, a + Vector3(-side * 0.02, 0.0, 0.09), b + Vector3(-side * 0.02, 0.0, 0.09), 0.14, 0.04, M.dark, Vector3(0, 0, -1), 0.01)
		# warm strip light on the inner face, and a white one near the top
		_strip(self, a.lerp(b, 0.12) + Vector3(-side * 0.06, 0, 0.12), a.lerp(b, 0.42) + Vector3(-side * 0.06, 0, 0.12), M.warm, 0.016)
		_strip(self, a.lerp(b, 0.58) + Vector3(-side * 0.06, 0, 0.12), a.lerp(b, 0.86) + Vector3(-side * 0.06, 0, 0.12), M.white, 0.016)
		# rubber window seal following the pillar
		Kit.mi(self, Geo.tube(PackedVector3Array([a + Vector3(-side * 0.11, 0, -0.04), b + Vector3(-side * 0.11, 0, -0.04)]), 0.012, 8), M.rubber)
		# side window: lower sill, B-pillar
		Kit.beam(self, a, Vector3(side * 1.32, -0.3, 0.6), 0.14, 0.16, M.panel, Vector3.UP, 0.025)
		Kit.beam(self, Vector3(side * 1.32, -0.3, 0.6), Vector3(side * 1.0, 0.82, 0.35), 0.18, 0.16, M.panel, Vector3(0, 0, 1), 0.03)
		Kit.beam(self, b, Vector3(side * 1.0, 0.82, 0.35), 0.16, 0.14, M.panel, Vector3.UP, 0.03)
		# hoses and cable loom on the pillar back
		Kit.mi(self, Geo.tube(PackedVector3Array([a + Vector3(side * 0.1, 0.1, 0.12), a.lerp(b, 0.5) + Vector3(side * 0.13, 0, 0.14), b + Vector3(side * 0.1, -0.08, 0.16)]), 0.014, 8), M.rubber)
		Kit.mi(self, Geo.tube(PackedVector3Array([a + Vector3(side * 0.13, 0.1, 0.08), a.lerp(b, 0.5) + Vector3(side * 0.16, 0, 0.1), b + Vector3(side * 0.13, -0.08, 0.12)]), 0.01, 8), Mats.solid(Color(0.5, 0.18, 0.06), 0.6))
		# stencil
		_label(self, "CANOPY · DO NOT FORCE", a.lerp(b, 0.3) + Vector3(-side * 0.075, 0.0, 0.135), Vector3(0, -side * 40, 70 * side), 22, Color(0.9, 0.6, 0.2))
	# header beam across the top with a light pair
	Kit.beam(self, Vector3(-0.93, 0.78, -0.6), Vector3(0.93, 0.78, -0.6), 0.22, 0.16, M.panel, Vector3(0, 0, -1), 0.03)
	for x in [-0.45, 0.45]:
		_bp(self, 0.34, 0.06, 0.03, M.recess, Vector3(x, 0.69, -0.52), Vector3(-60, 0, 0))
		_bp(self, 0.3, 0.035, 0.02, M.white, Vector3(x, 0.685, -0.5), Vector3(-60, 0, 0), 0.01, 0.003)
	# roof slab behind
	_bp(self, 1.9, 1.0, 0.08, M.dark, Vector3(0, 0.86, -0.05), Vector3(-90, 0, 0), 0.05, 0.01)
	# lower windscreen sill running across the front
	Kit.beam(self, Vector3(-1.22, -0.26, -1.28), Vector3(1.22, -0.26, -1.28), 0.12, 0.1, M.panel, Vector3.UP, 0.02)
	Kit.mi(self, Geo.tube(PackedVector3Array([Vector3(-1.1, -0.2, -1.32), Vector3(1.1, -0.2, -1.32)]), 0.012, 8), M.rubber)

# ------------------------------------------------------------------ dash
func _dash() -> void:
	# main dash body (side profile, extruded across)
	var prof := PackedVector2Array([Vector2(-0.72, -1.1), Vector2(-0.72, -0.64), Vector2(-0.86, -0.56), Vector2(-0.98, -0.32), Vector2(-1.3, -0.3), Vector2(-1.3, -1.1)])
	Kit.mi(self, Geo.bprism(prof, 2.3, 0.02), M.panel, Vector3.ZERO, Vector3(0, -90, 0))
	# glare shield shelf with indicator lights along its lip
	var gs := PackedVector2Array([Vector2(-0.95, -0.325), Vector2(-0.95, -0.27), Vector2(-1.25, -0.255), Vector2(-1.25, -0.3)])
	Kit.mi(self, Geo.bprism(gs, 1.5, 0.012), M.dark, Vector3.ZERO, Vector3(0, -90, 0))
	_bp(self, 1.494, 0.047, 0.022, M.fascia, Vector3(0,-0.293,-0.941), Vector3.ZERO,0.012,0.004)
	_bp(self, 1.46, 0.004, 0.006, M.titanium, Vector3(0,-0.272,-0.928),Vector3.ZERO,0.002,0.001)
	for x in [-0.22, 0.22]:
		_bp(self,0.14,0.006,0.008,M.tick,Vector3(x,-0.292,-0.927),Vector3.ZERO,0.002,0.001)
	for side in [-1.0,1.0]:
		# Inset demister grille, clear of the MFD and the cup.
		_bp(self,0.35,0.085,0.008,M.rubber,Vector3(side*0.332,-0.254,-1.146),Vector3(-93,0,0))
		for k in 4:
			Kit.box(self,Vector3(0.319,0.007,0.005),M.titanium,Vector3(side*0.332,-0.248,-1.121-k*0.016),Vector3.ZERO,0.001)
	for k in 6:
		var x := -0.6 + k * 0.24
		_bp(self, 0.05, 0.012, 0.008, M.amber if k % 2 == 0 else M.blue, Vector3(x, -0.322, -0.95), Vector3.ZERO, 0.004, 0.002)
	# ultra-wide main display, deep bezel, tilted back
	var face := Node3D.new(); face.position = Vector3(0, -0.457, -0.92); face.rotation_degrees.x = -24.0; add_child(face)
	_bp(face, 1.08, 0.38, 0.06, M.fascia, Vector3(0, 0, -0.02), Vector3.ZERO, 0.03, 0.012)
	_bp(face, 1.018, 0.327, 0.014, M.titanium, Vector3(0,0,0.014),Vector3.ZERO,0.017,0.003)
	_bp(face, 1.0, 0.31, 0.03, M.gloss, Vector3(0, 0, 0.012), Vector3.ZERO, 0.012, 0.004)
	Mfd.make(face, "main", Vector2(0.96, 0.28), Vector2i(1600, 466), font, Vector3(0, 0, 0.028), Vector3.ZERO, data)
	for x in [-0.53, 0.53]:
		_bp(face, 0.045,0.277,0.055,M.enamel, Vector3(x,0,0.005),Vector3.ZERO,0.015,0.005)
		for y in [-0.103,0.103]:
			Kit.cyl(face,0.007,0.006,M.titanium,Vector3(x,y,0.035),Vector3(90,0,0),8)
		var strip := _module(face,0.115,0.181,0.052,Vector3(signf(x)*0.617,0.014,-0.006),Vector3.ZERO,0,M.fascia)
		for j in 3:
			_bp(strip,0.074,0.033,0.018,M.key,Vector3(0,0.05-j*0.05,0.033),Vector3.ZERO,0.006,0.003)
			_bp(strip,0.028,0.004,0.004,M.tick if j<2 else M.amber,Vector3(0,0.05-j*0.05,0.043),Vector3.ZERO,0.001,0.001)
	# three chunky key blocks under the display, centre one with a lit rotary selector
	for i in 3:
		var x := (i - 1) * 0.34
		var blk := _module(self, 0.32, 0.144, 0.09, Vector3(x, -0.656, -0.767), Vector3(-55, 0, 0), 0, M.fascia)
		if i == 1:
			Kit.mi(blk, Geo.cyl(0.038, 0.02, 32), M.brushed, Vector3(0, 0, 0.05), Vector3(90, 0, 0))
			Kit.mi(blk, Geo.cyl(0.028, 0.03, 24), M.dark, Vector3(0, 0, 0.06), Vector3(90, 0, 0))
			Kit.mi(blk, Geo.torus(0.039, 0.002, 48, 6), M.tick, Vector3(0, 0, 0.061), Vector3(90, 0, 0))
			dial_pointer = Node3D.new()
			blk.add_child(dial_pointer)
			Kit.box(dial_pointer, Vector3(0.003,0.019,0.004),M.amber,Vector3(0,0.015,0.076),Vector3.ZERO,0.001)
			for j in 11:
				var a := lerpf(-2.2,2.2,j*0.1)
				Kit.box(blk,Vector3(0.002,0.005,0.002),M.tick,Vector3(sin(a)*0.048,cos(a)*0.048,0.052),Vector3(0,0,-rad_to_deg(a)),0.0)
			for s in [-1.0, 1.0]: _keys(blk, Vector3(s * 0.095, 0, 0.045), 1, 2, [M.amber, M.white])
		else:
			_keys(blk, Vector3(0, 0.005, 0.05), 2, 5, [M.tick, M.key, M.tick, M.key, M.amber])
		Kit.box(self, Vector3(0.1, 0.006, 0.006), M.blue, Vector3(x, -0.735, -0.73), Vector3(-48, 0, 0), 0.002)
	# dash face segmentation: flanking modules, seams, vents, stickers
	for side in [-1.0, 1.0]:
		var fm := _module(self, 0.2, 0.16, 0.06, Vector3(side * 0.62, -0.6, -0.86), Vector3(-30, 0, 0), 5)
		Kit.box(fm, Vector3(0.18, 0.02, 0.01), M.hazard, Vector3(0, 0.065, 0.034), Vector3.ZERO, 0.002)
		_bp(self, 0.016, 0.3, 0.01, M.dark, Vector3(side * 0.5, -0.47, -0.905), Vector3(-24, 0, 0), 0.006, 0.003)
	for k in 8:
		Kit.box(self, Vector3(0.12, 0.006, 0.05), M.dark, Vector3(-0.5 + k * 0.14, -0.302, -1.18), Vector3.ZERO, 0.002)
	_label(self, "M F D   /   0 1", Vector3(-0.478,-0.292,-0.927),Vector3.ZERO,35)
	_label(self, "K E S T R E L   /   7", Vector3(0.47,-0.292,-0.927),Vector3.ZERO,35,Color(0.83,0.76,0.61))
	# lower dash fascia: vents, kick panel
	_module(self, 0.9, 0.16, 0.05, Vector3(0, -0.88, -0.74), Vector3(-10, 0, 0), 9, M.panel)

func _keys(parent: Node3D, c: Vector3, rows: int, cols: int, lit: Array) -> void:
	var kb := Geo.bprism(Geo.rrect(0.032, 0.026, 0.004), 0.014, 0.003)
	var cap := Geo.bprism(Geo.rrect(0.018, 0.006, 0.002), 0.003, 0.0005)
	for r in rows:
		for k in cols:
			var p := c + Vector3((k - (cols - 1) * 0.5) * 0.04, ((rows - 1) * 0.5 - r) * 0.034, 0)
			Kit.mi(parent, kb, M.key, p)
			var mat: Material = lit[(r * cols + k) % lit.size()]
			var l := Kit.mi(parent, cap, mat, p + Vector3(0, 0.005, 0.008))
			if mat != M.key: blinkers.append(l)

# ------------------------------------------------------------------ side display pods
func _side_pods() -> void:
	for side in [-1.0, 1.0]:
		var pod := Node3D.new(); pod.position = Vector3(side * 0.86, -0.47, -0.7); pod.rotation_degrees = Vector3(-26, -side * 38.0, 0); add_child(pod)
		_bp(pod, 0.5, 0.32, 0.1, M.panel, Vector3(0, 0, -0.04), Vector3.ZERO, 0.025, 0.012)
		_bp(pod, 0.44, 0.26, 0.02, M.gloss, Vector3(0, 0.015, 0.016), Vector3.ZERO, 0.01, 0.004)
		Mfd.make(pod, "planet" if side < 0 else "graph", Vector2(0.42, 0.24), Vector2i(700, 400), font, Vector3(0, 0.015, 0.0265), Vector3.ZERO, data)
		_keys(pod, Vector3(0, -0.135, 0.015), 1, 5, [M.key, M.white, M.key, M.amber, M.key])
		# chunky housing below the pod, hazard trim
		var hs := _module(self, 0.42, 0.32, 0.36, Vector3(side * 0.9, -0.78, -0.62), Vector3(0, -side * 38.0, 0), 6)
		Kit.box(hs, Vector3(0.42, 0.025, 0.02), M.hazard, Vector3(0, 0.16, 0.185), Vector3.ZERO, 0.004)
		_label(hs, "AUX BUS %d" % (1 if side < 0 else 2), Vector3(0.12, 0.12, 0.19), Vector3.ZERO, 22)

# ------------------------------------------------------------------ side consoles, stick, throttle
func _consoles() -> void:
	for side in [-1.0, 1.0]:
		var n := Node3D.new(); n.position = Vector3(side * 0.62, -0.68, 0.05); add_child(n)
		_bp(n, 0.32, 0.9, 0.32, M.panel, Vector3(0, -0.12, 0), Vector3(-90, 0, 0), 0.03, 0.012)
		var top := Node3D.new(); top.position = Vector3(0, 0.045, 0); top.rotation_degrees.x = -90; n.add_child(top)
		_bp(top, 0.28, 0.86, 0.01, M.recess, Vector3.ZERO, Vector3.ZERO, 0.02, 0.004)
		var sm := _module(top, 0.24, 0.16, 0.03, Vector3(0, 0.22, 0.012))
		Mfd.make(sm, "power" if side < 0 else "comms", Vector2(0.2, 0.12), Vector2i(400, 240), font, Vector3(0, 0, 0.022), Vector3.ZERO, data)
		_keys(top, Vector3(0, -0.02, 0.012), 2, 5, [M.key, M.green, M.key, M.amber])
		_bp(n, 0.11, 0.42, 0.07, M.leather, Vector3(-side * 0.1, 0.09, 0.14), Vector3(-90, 0, 0), 0.03, 0.015)
	var tq := Node3D.new(); tq.position = Vector3(-0.62, -0.63, -0.18); add_child(tq)
	_bp(tq, 0.1, 0.24, 0.03, M.recess, Vector3.ZERO, Vector3(-90, 0, 0))
	throttle_lever = Node3D.new(); tq.add_child(throttle_lever)
	Kit.cyl(throttle_lever, 0.008, 0.12, M.brushed, Vector3(0, 0.06, 0))
	_bp(throttle_lever, 0.05, 0.08, 0.06, M.leather_dk, Vector3(0, 0.13, 0), Vector3(0, 90, 0), 0.02, 0.01)
	Kit.box(throttle_lever, Vector3(0.012, 0.012, 0.012), M.red, Vector3(0.022, 0.15, -0.01), Vector3.ZERO, 0.003)
	var sb := Node3D.new(); sb.position = Vector3(0.62, -0.63, -0.22); add_child(sb)
	Kit.mi(sb, Geo.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.055, 0.02), Vector2(0.035, 0.05), Vector2(0.016, 0.07)]), 16), M.leather_dk)
	stick = Node3D.new(); stick.position.y = 0.04; sb.add_child(stick)
	Kit.cyl(stick, 0.011, 0.12, M.brushed, Vector3(0, 0.06, 0))
	var grip := PackedVector2Array([Vector2(-0.02, 0.0), Vector2(0.022, 0.0), Vector2(0.026, 0.06), Vector2(0.018, 0.11), Vector2(-0.005, 0.125), Vector2(-0.024, 0.1), Vector2(-0.026, 0.04)])
	Kit.mi(stick, Geo.bprism(grip, 0.044, 0.01), M.dark, Vector3(0, 0.11, 0), Vector3(0, 90, 0))
	Kit.cyl(stick, 0.007, 0.012, M.red, Vector3(0.0, 0.238, -0.008))

func _seats() -> void:
	# crew seats either side, seen at the lower corners
	for side in [-1.0, 1.0]:
		var s := Node3D.new(); s.position = Vector3(side * 1.05, -0.55, 0.18); s.rotation_degrees.y = side * 8.0; add_child(s)
		_bp(s, 0.5, 0.8, 0.14, M.leather, Vector3(0, 0.1, 0), Vector3(-8, 0, 0), 0.08, 0.03)
		_bp(s, 0.34, 0.22, 0.12, M.leather, Vector3(0, 0.62, 0.02), Vector3(-6, 0, 0), 0.06, 0.03)
		for x in [-0.27, 0.27]:
			_bp(s, 0.08, 0.7, 0.18, M.leather_dk, Vector3(x, 0.05, 0.02), Vector3(-8, 0, 0), 0.03, 0.015)
		_bp(s, 0.52, 0.12, 0.2, M.panel, Vector3(0, -0.35, 0.02), Vector3.ZERO, 0.03, 0.01)

func _props() -> void:
	# thermos on the left shelf
	var th := Node3D.new(); th.position = Vector3(-0.68, -0.262, -1.1); add_child(th)
	Kit.cyl(th,0.058,0.016,M.fascia,Vector3(0,0.008,0),Vector3.ZERO,36)
	Kit.mi(th,Geo.torus(0.043,0.006,36,8),M.titanium,Vector3(0,0.019,0))
	Kit.mi(th, Geo.lathe(PackedVector2Array([Vector2(0.0, 0), Vector2(0.034, 0), Vector2(0.036, 0.01), Vector2(0.036, 0.17), Vector2(0.03, 0.18), Vector2(0.0, 0.18)]), 24), M.brushed)
	Kit.cyl(th, 0.033, 0.03, M.dark, Vector3(0, 0.195, 0), Vector3.ZERO, 24)
	Kit.cyl(th, 0.0365, 0.015, M.rubber, Vector3(0, 0.06, 0), Vector3.ZERO, 24)
	# grab handles on the frame
	for side in ([-1.0, 1.0] if with_frame else []):
		Kit.mi(self, Geo.tube(PackedVector3Array([Vector3(side * 1.02, 0.55, -0.62), Vector3(side * 1.0, 0.62, -0.58), Vector3(side * 0.96, 0.66, -0.5)]), 0.012, 8), M.brushed)

func _lights() -> void:
	# soft overhead key: wide, dim, aimed at the seats/floor so it never paints a hot disc on the dash
	var key := Kit.spot(self, Vector3(0.0, 0.72, 0.35), Vector3(0, -0.6, 0.45), Color(1.0, 0.84, 0.66), 0.7, 2.6, 48.0, true)
	key.shadow_bias = 0.01; key.spot_attenuation = 0.8; key.light_size = 0.4; key.light_specular = 0.2
	key.distance_fade_enabled=true
	key.distance_fade_shadow=4.
	key.distance_fade_begin=12.
	key.distance_fade_length=4.
	for side in [-1.0, 1.0]:
		var sl := Kit.omni(self, Vector3(side * 1.05, 0.05, -0.75), Color(1.0, 0.72, 0.45), 0.25, 1.1)
		sl.light_specular = 0.15

func tick(delta: float, steer: Vector2, roll: float, thr: float) -> void:
	tt += delta
	if stick: stick.rotation_degrees = stick.rotation_degrees.lerp(Vector3(clampf(-steer.y * 0.6, -18, 18), 0, clampf(-steer.x * 0.6 + roll * 0.2, -18, 18)), clampf(delta * 10.0, 0, 1))
	if throttle_lever: throttle_lever.rotation_degrees.x = lerpf(throttle_lever.rotation_degrees.x, lerpf(25.0, -30.0, thr), clampf(delta * 8.0, 0, 1))
	for i in blinkers.size():
		if i % 5 == 0: blinkers[i].visible = fmod(tt * 0.7 + i * 0.37, 1.6) < 1.2
	if dial_pointer: dial_pointer.rotation.z = lerpf(2.2,-2.2,clampf(thr,0.0,1.0))
	data.throttle = thr
