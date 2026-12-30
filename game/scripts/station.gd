class_name Station
extends Node3D
## High Council relay station: a wheel megastructure ~3.9 km across and ~3.2 km tall (outer and
## inner rings, hub, cross arms ending in needles, spokes, a cathedral spire cluster above the hub
## and a longer hanging one below; Blender-built station_mega.glb) — and Docking Bay 3, set into a
## docking block on the outer ring: an open hangar with lit mouth, guide channel, landing pad,
## gantries and clamp arms. Exposes mouth/pad points and a collision test.

const Architecture = preload("res://scripts/relay_architecture.gd")
const Exterior = preload("res://scripts/relay_exterior.gd")
const Works = preload("res://scripts/relay_works.gd")
const Berth = preload("res://scripts/berth_works.gd")
const Refit = preload("res://scripts/kestrel_refit.gd")
const Fleet = preload("res://scripts/relay_fleet.gd")
const Service = preload("res://scripts/relay_service.gd")
const Dressing = preload("res://scripts/bay_dressing.gd")
const Structure = preload("res://scripts/bay_structure.gd")
const TugForge = preload("res://scripts/relay_forge.gd")
var service: Service
# Build the full deterministic instance buffers once. Changing a preset
# only changes draw counts, without touching physics or streaming state.
var detail := 1.0
var _turf_meshes := {}
var ring: Node3D
var hangar: Node3D
var couriers := {}
var tugs: Array[Node3D] = []
var tug_mesh: ArrayMesh
var tug_paint: ShaderMaterial
var landing_plate: ShaderMaterial
const CLEAR_BERTH := Vector3(0,9,0)
var berth_pose := CLEAR_BERTH
var beacon_shell: ArrayMesh
var beacon_lens: CylinderMesh
var beacon_paint: ShaderMaterial
var clamps: Array = []
var clamp_stroke := 0.0
var bay_lights: Array[SpotLight3D] = []
var guide: Array[StandardMaterial3D] = []
var guiding := false
var inbound_z := 0.0
const GUIDE_START := 160.0
const GUIDE_PITCH := 190.0
var navs: Array = []
var tt := 0.0
const BAY := Vector3(0, -140, 150)     # hangar centre (local)
const BAY_SIZE := Vector3(96, 36, 120)
# the ring (Blender station_ring.glb): 8 km across, axis along station Z, Dock 3 at its bottom.
# It spins, so 'down' points outward: dock layer on the outer rim, trade canyon above it, living terraces
# on the inner face under glass, and the hollow middle overhead.
const AY := 3760.0                         # ring axis height (station y)
const RING_CZ := 410.5                     # axial centre (station z)
const RING_HW := 450.5                     # axial half width: front face at z 861 (= PORTAL_Z), back face at z -40
const R_OUT := 4000.0; const R_DT := 3820.0; const R_TL := 3600.0; const R_IN := 3400.0
## A point on the ring: angle phi from the bottom, radius r from the axis, station z.
static func ring_at(phi: float, r: float, z: float) -> Vector3:
	return Vector3(r * sin(phi), AY - r * cos(phi), z)
## Frame at angle phi: x along the ring, y toward the axis ('up' for people standing there), z axial.
static func ring_basis(phi: float) -> Basis:
	return Basis(Vector3(0, 0, 1), phi)
var city: Node3D
var outside: Exterior
var exterior: Array[Node3D] = []                 # everything out of sight from the sealed decks
var mouth := Vector3(0, -140.0, 861.0)            # the portal (Dock 3)
var pad := Vector3(88.0, -204.8, 410.0)           # pad 3 in the hangar hall
var pad_mats: Array = []
var deck_materials: Array[ShaderMaterial] = []
var pad_light: OmniLight3D
var service_key: SpotLight3D
var pad_number: Label3D
var pad_state := "idle"
var pad_t := 0.0
var balcony_cam := Vector3(-40.0, -150.0, 222.0)  # dock control gallery on the hall's back wall
var balcony_look := Vector3(88.0, -195.0, 430.0)
var guide_floor: Array = []
# guide channel (approach corridor) in front of the bay mouth, along local +Z
const CH_IW := 58.0          # inner half-width
const CH_IH := 30.0          # inner half-height
const CH_FW := 9.0           # frame width
const CH_GATES := 14
const CH_STEP := 64.0
const CH_Z0 := 262.0         # first gate (nearest the bay)
var corr_entry := Vector3(18.0, -140.0, 1700.0)  # start of the inbound approach lane
var lanes: Array = []        # moving traffic: [node, axis_origin, length, speed, phase]

func apply_detail_batch(mi: MultiMeshInstance3D) -> void:
	var q := 2 if detail > .9 else (1 if detail > .5 else 0)
	var batch := mi.multimesh
	if mi.is_in_group(&"relay_density"):
		var count := -1
		if q < 2:
			if mi.has_meta(&"relay_cutoffs"):
				count = mi.get_meta(&"relay_cutoffs")[q]
			else:
				count = roundi(batch.instance_count * detail)
		batch.visible_instance_count = count
	elif mi.is_in_group(&"relay_turf"):
		mi.visible = q > 0
		if q == 0: return
		if mi.name.begins_with("LawnTips"):
			mi.visible = q == 2
			return
		if not _turf_meshes.has(2): _turf_meshes[2] = batch.mesh
		if not _turf_meshes.has(q):
			_turf_meshes[q] = preload("res://scripts/relay_garden.gd").tuft(716,.103,1.,.277,445)
		if batch.mesh != _turf_meshes[q]: batch.mesh = _turf_meshes[q]

func apply_quality(q: int) -> void:
	detail = [0.45, 0.75, 1.0][q]
	city.terrace_sun.shadow_enabled = q >= 1
	city.canyon_fill.shadow_enabled = q == 2
	service_key.shadow_enabled = q == 2
	# Broad emitter shadows need the high preset's filter budget.
	for lamp in bay_lights:
		lamp.light_size = (5.4 if lamp.name == &"ForeFlood" else 3.25) if q == 2 else 0.
		lamp.shadow_blur = 1.12 if q == 2 else 1.4
	for lamp: Light3D in get_tree().get_nodes_in_group(&"berth_task_light"):
		if is_ancestor_of(lamp):
			lamp.shadow_enabled = q == 2
	for group in [&"relay_density", &"relay_turf"]:
		for mi: MultiMeshInstance3D in get_tree().get_nodes_in_group(group):
			if is_ancestor_of(mi): apply_detail_batch(mi)
	for v: FogVolume in get_tree().get_nodes_in_group(&"relay_medium_fog"):
		if is_ancestor_of(v): v.visible = q >= 1
	for drops: GPUParticles3D in get_tree().get_nodes_in_group(&"relay_runoff"):
		if is_ancestor_of(drops):
			drops.emitting = q == 2
			drops.visible = q == 2
	for v: FogVolume in get_tree().get_nodes_in_group(&"relay_high_fog"):
		if is_ancestor_of(v): v.visible = q == 2
	for lamp: SpotLight3D in get_tree().get_nodes_in_group(preload("res://scripts/relay_lighting.gd").GROUP):
		if is_ancestor_of(lamp): lamp.shadow_enabled = q == 2
	for lamp: SpotLight3D in get_tree().get_nodes_in_group(&"relay_suite_light"):
		if not is_ancestor_of(lamp): continue
		lamp.visible = q >= 1
		lamp.shadow_enabled = q == 2

func build(loading = null) -> void:
	if loading: await loading.step(0.13, "ASSEMBLING DOCKING BAY")
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	# metallic station plating: large plates with tone variation, no window grid
	var MET := Mats.sm("hull", {"base_col": Color(0.56, 0.56, 0.57), "alt_col": Color(0.51, 0.51, 0.52), "accent_col": Color(0.85, 0.45, 0.12), "accent": 0.0, "scale": 0.09, "grime": 0.45, "wear": 0.35, "metal": 0.78, "rough": 0.40, "macro_var": 0.12, "lights": 0.012, "light_col": Color(1.0, 0.85, 0.6), "emit_e": 6.0, "world_space": true, "groove": 2.0})
	var DK := Mats.sm("hull", {"base_col": Color(0.17, 0.175, 0.18), "alt_col": Color(0.13, 0.135, 0.14), "scale": 0.25, "grime": 0.4, "wear": 0.4, "metal": 0.8, "rough": 0.35, "macro_var": 0.15, "world_space": true})
	var BRZ := Mats.sm("hull", {"base_col": Color(0.52, 0.4, 0.26), "alt_col": Color(0.44, 0.33, 0.21), "scale": 0.3, "grime": 0.3, "wear": 0.3, "metal": 0.9, "rough": 0.3, "macro_var": 0.2, "world_space": true})
	var LIT := Mats.std(Color(0.2, 0.18, 0.15), 0.3, 0.0, Color(1.0, 0.86, 0.62), 5.0)
	var H := MET; var D := DK
	_mega()
	if loading: await loading.step(0.15)
	await _dock(H, D, rng, loading)
	if loading: await loading.step(0.20)
	_dock_plug(H, D)
	if loading: await loading.step(0.21, "ASSEMBLING CITY DECKS")
	city = RingCity.new(); city.name = "City"; add_child(city)
	await city.build(self, loading)
	if loading: await loading.step(0.59, "ASSEMBLING RELAY")
	await Architecture.new().assemble(self, loading)
	if loading: await loading.step(0.65)
	outside = Exterior.new()
	exterior.append(await outside.build(self, loading))
	if loading: await loading.step(0.68)
	exterior.append(Works.new().build(self, outside, detail))
	if loading: await loading.step(0.72)
	exterior.append(Fleet.new().build(self, detail))
	if loading: await loading.step(0.75)
	for l: Light3D in find_children("*", "Light3D", true, false):
		# These lamps already have a local reflector. A second bounce
		# from the extension can put a very bright point inside a cup.
		if l.is_in_group(&"task_light"):continue
		if l.light_indirect_energy > 0. and (l.shadow_enabled or l is SpotLight3D): l.add_to_group("gi_source")
		l.light_cull_mask = Vessel.OUTSIDE_MASK
	_dressing(H, D, LIT, rng)
	if loading: await loading.step(0.78)
	await _weld(hangar, guide_floor, 90.0, loading)
	await _weld(get_node("Approach"), guide_floor, 90.0, loading)
	if loading: await loading.step(0.80)
	preload("res://scripts/relay_outfit.gd").new().build(self)

func _mega() -> void:
	if not ShipModel.available("station_ring"): return
	var white := Mats.sm("hull", {"base_col": Color(0.74, 0.75, 0.77), "alt_col": Color(0.64, 0.65, 0.68), "accent_col": Color(0.35, 0.6, 1.0), "accent": 0.0, "scale": 0.05, "grime": 0.22, "wear": 0.25, "metal": 0.35, "rough": 0.36, "macro_var": 0.3, "windows": 0.02, "emit_col": Color(0.55, 0.78, 1.0), "emit_e": 3.0, "lights": 0.01, "light_col": Color(1.0, 0.85, 0.6), "world_space": true, "groove": 1.6})
	var grey := Mats.sm("hull", {"base_col": Color(0.44, 0.45, 0.48), "alt_col": Color(0.36, 0.37, 0.4), "scale": 0.06, "grime": 0.35, "wear": 0.3, "metal": 0.6, "rough": 0.36, "macro_var": 0.25, "lights": 0.006, "light_col": Color(1.0, 0.3, 0.25), "world_space": true, "groove": 1.4})
	var dark := Mats.sm("hull", {"base_col": Color(0.07, 0.075, 0.085), "alt_col": Color(0.05, 0.055, 0.065), "scale": 0.1, "grime": 0.3, "wear": 0.2, "metal": 0.7, "rough": 0.3, "macro_var": 0.1, "world_space": true})
	# the trade belt: big warm shop windows; the living band: many small homes, most lit
	var trade := Mats.sm("hull", {"base_col": Color(0.2, 0.18, 0.16), "alt_col": Color(0.15, 0.14, 0.13), "scale": 0.135, "grime": 0.2, "wear": 0.1, "metal": 0.47, "rough": 0.52, "windows": 0.31, "emit_col": Color(1.0, 0.74, 0.46), "emit_e": 1.25, "lights": 0.02, "light_col": Color(0.5, 0.85, 1.0), "world_space": true, "groove": 0.6, "seed": 3.0})
	var res := Mats.sm("hull", {"base_col": Color(0.55, 0.56, 0.58), "alt_col": Color(0.46, 0.47, 0.5), "scale": 0.3, "grime": 0.25, "wear": 0.2, "metal": 0.3, "rough": 0.4, "windows": 0.3, "emit_col": Color(1.0, 0.86, 0.66), "emit_e": 1.5, "world_space": true, "groove": 0.8, "seed": 7.0})
	var glass := Mats.std(Color(0.12, 0.2, 0.18), 0.08, 0.4, Color(0.55, 0.85, 0.7), 1.1)
	var mats := {
		"ST_WHITE": white, "ST_GREY": grey, "ST_DARK": dark, "ST_TRADE": trade, "ST_RES": res, "ST_GLASS": glass,
		"ST_WIN_B": Mats.std(Color(0.1, 0.2, 0.35), 0.3, 0.0, Color(0.42, 0.72, 1.0), 2.5),
		"ST_WIN_W": Mats.std(Color(0.35, 0.28, 0.18), 0.3, 0.0, Color(1.0, 0.82, 0.58), 2.5),
		"ST_GOLD": Mats.solid(Color(0.78, 0.58, 0.3), 0.28, 0.95),
		"ST_LIGHT": Mats.std(Color(0.7, 0.75, 0.8), 0.3, 0.0, Color(0.85, 0.93, 1.0), 4.0),
		"ST_AMBER": Mats.std(Color(0.5, 0.3, 0.1), 0.3, 0.0, Color(1.0, 0.6, 0.25), 4.0)}
	var mg := ShipModel.instance("station_ring", mats)
	mg.name = "Ring"; mg.position = Vector3(0, AY, RING_CZ); add_child(mg)
	_trim_ring(mg, glass)          # its roof glass was a flat tint; the new skin has parks behind it
	for g in mg.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).extra_cull_margin = 200.0
	for n in mg.find_children("NAV_*", "", true, false):
		var red: bool = str(n.name).begins_with("NAV_R")
		# carried by the claws (relay_exterior.gd), every third one
		var turn := deg_to_rad(3.75 + 22.5 * navs.size())
		(n as Node3D).position = Vector3(4026.0 * sin(turn), -4026.0 * cos(turn), RING_HW - 30.0)
		navs.append(Kit.beacon(n, Vector3.ZERO, Color(1.0, 0.25, 0.2) if red else Color(0.85, 0.92, 1.0), 7.0, 18.0))

## The ring model gives the structure. Its masts, panels and window strips stood outside the shells that
## relay_exterior.gd lays over it, so anything past the rim or proud of the end walls is left out.
func _trim_ring(mg: Node3D, skip: Material) -> void:
	for g in mg.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		var kept := ArrayMesh.new()
		for si in mi.mesh.get_surface_count():
			if mi.get_active_material(si) == skip: continue
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var keep := PackedInt32Array()
			for k in range(0, idx.size(), 3):
				var c := (v[idx[k]] + v[idx[k + 1]] + v[idx[k + 2]]) / 3.0
				if absf(c.z) < 451.5 and Vector2(c.x, c.y).length_squared() < 4002.0 * 4002.0:
					keep.append(idx[k]); keep.append(idx[k + 1]); keep.append(idx[k + 2])
			if keep.is_empty(): continue
			arr[Mesh.ARRAY_INDEX] = keep
			var mat := mi.get_active_material(si)
			kept.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			kept.surface_set_material(kept.get_surface_count() - 1, mat)
		mi.mesh = kept
		for si in kept.get_surface_count(): mi.set_surface_override_material(si, kept.surface_get_material(si))

## Weld the loose static boxes under a node into one mesh per material and per stretch of the bay. They were
## one draw each, several times over once shadows and reflections are counted. Anything somebody holds on to
## (named, grouped, tagged, with children, or listed in 'keep') is left alone.
func _weld(parent: Node3D, keep: Array, stretch := 90.0, loading = null) -> int:
	var sets := {}
	for c in parent.get_children():
		if c.get_class() != "MeshInstance3D" or c.get_script() or c.get_child_count() > 0 or keep.has(c): continue
		var mi := c as MeshInstance3D
		if not str(mi.name).begins_with("@") or not mi.get_groups().is_empty() or not mi.get_meta_list().is_empty() or not mi.visible: continue
		if not mi.mesh or mi.mesh.get_surface_count() != 1 or mi.visibility_range_end > 0.0 or mi.skeleton != NodePath(""): continue
		var mat := mi.get_active_material(0)
		if not mat or mi.material_overlay: continue
		var key := [mat.get_instance_id(), mi.cast_shadow, mi.layers, int(floor(mi.position.z / stretch))]
		if not sets.has(key): sets[key] = []
		sets[key].append(mi)
	var gone := 0
	for key in sets:
		if loading: await loading.step()
		var list: Array = sets[key]
		if list.size() < 2: continue
		var one := MeshInstance3D.new()
		one.name = "Welded%d" % gone
		one.mesh = Geo.weld(list.map(func(mi): return [mi.mesh, mi.transform]))
		one.material_override = list[0].get_active_material(0)
		one.cast_shadow = list[0].cast_shadow
		one.layers = list[0].layers
		parent.add_child(one)
		for mi: MeshInstance3D in list:
			parent.remove_child(mi)
			mi.queue_free()
			gone += 1
	return gone

## The front face of the dock layer around the Dock 3 portal (the ring model leaves this patch open).
func _dock_plug(H: Material, D: Material) -> void:
	var hx := R_OUT * sin(deg_to_rad(1.6)) + 2.0
	var z := PORTAL_Z - 8.0
	var mx := TUN_HX + WALL_T + 36.0; var my0 := TUN_CY - TUN_HY - WALL_T - 27.0; var my1 := TUN_CY + TUN_HY + WALL_T + 27.0
	var y0 := AY - R_OUT; var y1 := AY - R_DT
	Kit.box(self, Vector3(hx * 2, y1 - my1, 16.0), H, Vector3(0, (y1 + my1) * 0.5, z), Vector3.ZERO, 0.5)
	Kit.box(self, Vector3(hx * 2, my0 - y0 + 4.0, 16.0), H, Vector3(0, (my0 + y0 - 4.0) * 0.5, z), Vector3.ZERO, 0.5)
	for sx in [-1.0, 1.0]:
		Kit.box(self, Vector3(hx - mx, my1 - my0, 16.0), H, Vector3(sx * (hx + mx) * 0.5, (my0 + my1) * 0.5, z), Vector3.ZERO, 0.5)
		Kit.box(self, Vector3(6.0, y1 - y0, 20.0), D, Vector3(sx * hx, (y0 + y1) * 0.5, z), Vector3.ZERO, 0.3)

func cyl(parent: Node3D, r: float, h: float, mat: Material, pos: Vector3, segs := 24) -> void:
	Kit.cyl(parent, r, h, mat, pos, Vector3.ZERO, segs)

func _spine_r(yy: float) -> float:
	var y := -520.0
	var mods := [46, 58, 40, 52, 62, 72, 48, 60, 54, 66, 44, 58, 60, 56, 38, 38]
	var hs := [70, 50, 30, 16, 90, 60, 40, 14, 110, 70, 60, 16, 120, 50, 80, 60]
	for i in mods.size():
		if yy >= y and yy <= y + hs[i]: return float(mods[i])
		y += hs[i]
	return 40.0

func _stack_greebles(r: float, y0: float, h: float, mat: Material, rng: RandomNumberGenerator) -> void:
	var gx := []
	for k in int(h * 2.2):
		var a := rng.randf() * TAU; var y := y0 + rng.randf_range(2, h - 2)
		var s := Vector3(rng.randf_range(1.5, 8), rng.randf_range(1.0, 4), rng.randf_range(1.5, 6))
		gx.append(Transform3D(Basis.looking_at(Vector3(cos(a), 0, sin(a)), Vector3.UP).scaled(s), Vector3(cos(a), 0, sin(a)) * (r + s.y * 0.3) + Vector3(0, y, 0)))
	Kit.multi(self, Kit.unit_box(), mat, gx)

func _r_at(prof: PackedVector2Array, y: float) -> float:
	for i in prof.size() - 1:
		if y >= prof[i].y and y <= prof[i + 1].y:
			return lerpf(prof[i].x, prof[i + 1].x, (y - prof[i].y) / maxf(prof[i + 1].y - prof[i].y, 0.001))
	return 10.0

func _catwalk(parent: Node3D, origin: Vector3, length: float, mat: Material, rail: Material, along_z: bool) -> void:
	var cw := Node3D.new(); cw.position = origin; parent.add_child(cw)
	if not along_z: cw.rotation_degrees.y = 90.0
	Kit.box(cw, Vector3(4.0, 0.4, length), mat, Vector3(-2.0 if along_z else 2.0, 0, 0), Vector3.ZERO, 0.05)
	Kit.box(cw, Vector3(3.8, 0.05, length), Mats.sm("floor", {"kind": 1, "col_a": Color(0.22, 0.22, 0.23), "col_b": Color(0.18, 0.18, 0.19), "tile": 1.4, "grime": 0.7}), Vector3(-2.0 if along_z else 2.0, 0.22, 0), Vector3.ZERO, 0.0)
	var ex := 0.0 if along_z else 4.0
	var rx := (ex - 0.1) if along_z else (ex - 0.1)
	Kit.mi(cw, Geo.tube(PackedVector3Array([Vector3(rx, 1.3, -length * 0.5), Vector3(rx, 1.3, length * 0.5)]), 0.06, 8), rail)
	Kit.mi(cw, Geo.tube(PackedVector3Array([Vector3(rx, 0.7, -length * 0.5), Vector3(rx, 0.7, length * 0.5)]), 0.04, 8), rail)
	var n := int(length / 2.5)
	var px := []
	for k in n + 1: px.append(Transform3D(Basis().scaled(Vector3(0.08, 1.3, 0.08)), Vector3(rx, 0.65, -length * 0.5 + k * 2.5)))
	Kit.multi(cw, Kit.unit_box(), rail, px, false)
	for k in int(length / 12.0) + 1:
		var z := -length * 0.5 + k * 12.0
		Kit.beam(cw, Vector3(-0.2 if along_z else 3.8, -0.2, z), Vector3(-3.8 if along_z else 0.2, -3.0, z), 0.3, 0.3, mat)
		Kit.box(cw, Vector3(0.5, 0.1, 1.0), Mats.std(Color(0.5, 0.3, 0.1), 0.3, 0.0, Color(1.0, 0.65, 0.3), 5.0), Vector3(-2.0 if along_z else 2.0, -0.26, z + 6), Vector3.ZERO, 0.02)

func _case(parent: Node3D, p: Vector3, mat: Material, rng: RandomNumberGenerator, orange: bool) -> void:
	var n := Node3D.new(); n.position = p; n.rotation_degrees.y = rng.randf_range(-6, 6) + (90.0 if rng.randf() < 0.3 else 0.0); parent.add_child(n)
	var sz := Vector3(rng.randf_range(1.8, 2.6), rng.randf_range(1.0, 1.6), rng.randf_range(1.2, 1.6))
	var m: Material = Mats.solid(Color(0.8, 0.35, 0.08), 0.5, 0.1) if orange else mat
	Kit.box(n, sz, m, Vector3(0, sz.y * 0.5, 0), Vector3.ZERO, 0.12)
	Kit.box(n, Vector3(sz.x + 0.06, 0.12, sz.z + 0.06), Mats.get_m("gunmetal"), Vector3(0, sz.y * 0.62, 0), Vector3.ZERO, 0.04)
	for x in [-1.0, 1.0]:
		Kit.box(n, Vector3(0.18, 0.12, 0.06), Mats.get_m("black_metal"), Vector3(x * sz.x * 0.3, sz.y * 0.62, sz.z * 0.5 + 0.05), Vector3.ZERO, 0.02)
		Kit.box(n, Vector3(0.12, sz.y * 0.9, 0.1), Mats.get_m("gunmetal"), Vector3(x * (sz.x * 0.5 - 0.1), sz.y * 0.5, sz.z * 0.5 + 0.01), Vector3.ZERO, 0.03)
	if rng.randf() < 0.5:
		var t2 := Vector3(sz.x * rng.randf_range(0.7, 0.95), sz.y * rng.randf_range(0.7, 1.0), sz.z * 0.9)
		Kit.box(n, t2, m, Vector3(rng.randf_range(-0.1, 0.1), sz.y + t2.y * 0.5, 0), Vector3(0, rng.randf_range(-8, 8), 0), 0.12)

func _tug(parent: Node3D, p: Vector3, yaw: float) -> void:
	var n := Node3D.new(); n.position = p; n.rotation_degrees.y = yaw; parent.add_child(n)
	tugs.append(n)
	var chassis := Kit.collision_body(n)
	Kit.box_part(chassis, Vector3(0,1.,0), Vector3(2.4,1.1,4.2))
	Kit.box_part(chassis, Vector3(0,2.,-.6), Vector3(2.2,1.,1.86))
	Kit.box_part(chassis, Vector3(0,.95,2.1), Vector3(2.5,.25,.5))
	for side in [-1.,1.]:
		for axle in [-1.3,1.3]:
			Kit.cylinder_part(chassis,Vector3(side*1.25,.45,axle),.45,.42,Basis(Vector3.BACK,PI*.5))
	if not tug_mesh:
		tug_mesh = _tug_shell()
		tug_paint = Works.lit([], {"wear":.41, "grime":.32})
	Kit.mi(n, tug_mesh, tug_paint).name = "TugBody"

# All six tractors share one surface. Tyres, lamps and towing beam line up with
# the existing wheel colliders and the switchable work lights in BayOps.
func _tug_shell() -> ArrayMesh:
	var f := TugForge.new()
	var enamel := Color("d9d8c9")
	var graphite := Color("273640")
	var alloy := Color("92a2a6")
	var rescue := Color("ea7924")
	var rubber:=Color("171d21")
	var rake:=Basis(Vector3.RIGHT,.248)
	var windscreen:=Vector3(0,2.015,-1.401)
	f.paint(graphite,.46,.45)
	f.bevel(Vector3(0,.64,0),Vector3(2.38,.38,4.18),Basis.IDENTITY,.075)
	f.paint(enamel,.38,.14)
	f.bevel(Vector3(0,1.161,0),Vector3(2.4,.778,4.2),Basis.IDENTITY,.107)
	# Raked cab and rain gutter. A separate rubber seal surrounds the glass.
	f.bevel(Vector3(0,1.994,-.474),Vector3(2.176,.948,1.532),Basis.IDENTITY,.128)
	f.bevel(Vector3(0,1.632,-.605),Vector3(2.19,.206,1.781),Basis.IDENTITY,.062)
	f.bevel(Vector3(0,2.46,-.533),Vector3(2.244,.125,1.744),Basis.IDENTITY,.055)
	f.bevel(Vector3(0,1.515,-1.815),Vector3(2.173,.125,.557),Basis(Vector3.RIGHT,-.079),.043)
	f.paint(rubber,.58,.04)
	f.bevel(Vector3(0,2.386,-.541),Vector3(2.182,.068,1.708))
	f.bevel(Vector3(0,.645,-2.106),Vector3(2.46,.253,.147),Basis.IDENTITY,.05)
	f.paint(alloy,.39,.59)
	for x in [-.85,.85]:
		f.rod(Vector3(x,.513,-2.119),Vector3(x,.777,-2.119),.081)
	f.paint(rescue,.35,.2)
	f.bevel(Vector3(0,.95,2.1),Vector3(2.5,.25,.5),Basis.IDENTITY,.047)
	f.box(Vector3(0,.835,-2.104),Vector3(2.21,.135,.056))
	f.paint(graphite,.35,.32)
	f.bevel(windscreen,Vector3(2.092,.815,.124),rake,.046)
	f.bevel(Vector3(0,1.187,-2.11),Vector3(1.128,.418,.053))
	f.bevel(Vector3(0,1.567,1.156),Vector3(2.094,.054,1.585))
	f.bevel(Vector3(0,2.529,-.6),Vector3(1.54,.075,.32))
	f.bevel(Vector3(0,1.045,2.334),Vector3(.448,.258,.15))
	f.paint(alloy,.29,.69)
	f.rod(Vector3(0,.919,2.356),Vector3(0,1.234,2.356),.069)
	f.rod(Vector3(0,1.212,2.356),Vector3(0,1.247,2.356),.095)
	for j in 5:
		f.box(Vector3(0,1.046+.069*j,-2.142),Vector3(.999,.028,.024))
	for j in 9:
		f.box(Vector3(-.9+j*.225,1.6,1.156),Vector3(.048,.024,1.458))
	for side in [-1.,1.]:
		var axle := Vector3.RIGHT * float(side)
		f.paint(enamel,.34,.21)
		f.bevel(Vector3(1.016*side,2.015,-1.244),Vector3(.159,.863,.355),rake,.052)
		f.paint(graphite,.34,.42)
		f.bevel(Vector3(1.093*side,2.027,-.517),Vector3(.065,.702,1.374))
		f.bevel(Vector3(.854*side,1.151,-2.107),Vector3(.472,.309,.091))
		f.bevel(Vector3(1.198*side,1.128,0),Vector3(.047,.472,1.518))
		f.paint(Color("204560"),.104,.48,.0,TugForge.GLASS)
		f.bevel(windscreen+rake*Vector3(.487*side,.037,-.071),Vector3(.919,.625,.034),rake)
		f.bevel(Vector3(1.128*side,2.047,-.522),Vector3(.027,.573,1.21))
		# Wiper blades, quarter window dividers, steps and recessed grilles.
		f.paint(rubber,.52,.12)
		f.rod(windscreen+rake*Vector3(.072*side,-.343,-.104),windscreen+rake*Vector3(.681*side,-.114,-.104),.019,-1.,6)
		f.rod(windscreen+rake*Vector3(.368*side,-.144,-.11),windscreen+rake*Vector3(.895*side,-.089,-.11),.026,-1.,6)
		f.bevel(Vector3(1.149*side,2.038,-.844),Vector3(.029,.623,.051),Basis(Vector3.RIGHT,.19))
		f.bevel(Vector3(1.211*side,.622,.006),Vector3(.32,.147,1.422))
		f.paint(alloy,.34,.58)
		f.box(Vector3(1.287*side,.7,.006),Vector3(.157,.025,1.284))
		f.rod(Vector3(1.107*side,1.682,-.062),Vector3(1.107*side,1.682,.123),.032)
		f.paint(graphite,.41,.45)
		for j in 7:
			f.box(Vector3(1.29*side,.718,-.516+.172*j),Vector3(.139,.016,.068))
		f.paint(rescue,.38,.2)
		f.box(Vector3(1.198*side,1.431,0),Vector3(.03,.099,3.911))
		f.bevel(Vector3(1.213*side,1.122,0),Vector3(.048,.38,1.41))
		f.paint(graphite,.43,.45)
		for j in 6:
			f.box(Vector3(1.238*side,1.122,.019+j*.106),Vector3(.029,.244,.052),Basis(Vector3.RIGHT,.36))
		f.paint(enamel,.48,.11)
		for j in 3:
			f.box(Vector3(1.24*side,1.122,-.517+j*.131),Vector3(.013,.241,.062),Basis(Vector3.RIGHT,.36))
		# The switch is reachable from either side. BayOps lights the lens
		# together with the two work lights, leaving the housing fixed.
		f.at=Transform3D(Basis(Vector3.UP,side*PI*.5),Vector3(side*1.2,1.33,-.83))
		f.paint(graphite,.4,.26)
		f.bevel(Vector3(0,0,.018),Vector3(.235,.227,.051))
		f.paint(alloy,.34,.58)
		f.rod(Vector3(0,-.02,.041),Vector3(0,-.02,.069),.074,.069,16)
		f.paint(rubber,.48,.09)
		f.rod(Vector3(0,-.02,.069),Vector3(0,-.02,.089),.054,-1.,16)
		f.box(Vector3(0,.081,.044),Vector3(.104,.027,.011))
		f.paint(enamel,.45,.09)
		f.ring(Vector3(0,-.02,.09),Vector3.BACK,.027,.004,14,5,.56,TAU-.56)
		f.box(Vector3(-.024,-.02,.091),Vector3(.031,.008,.005))
		f.at=Transform3D.IDENTITY
		for z in [-1.3,1.3]:
			var centre := Vector3(1.25*side,.45,z)
			f.paint(rubber,.78,.02)
			var wheel:=Basis(Vector3.BACK,-side*PI*.5)
			f.turned(centre,[Vector2(.245,-.214),Vector2(.385,-.202),Vector2(.445,-.133),
				Vector2(.45,-.107),Vector2(.45,.107),Vector2(.445,.133),Vector2(.385,.202),Vector2(.274,.215)],24,wheel)
			f.rod(centre-axle*.247,centre+axle*.206,.279,.279,16)
			f.paint(graphite,.33,.62)
			f.rod(centre+axle*.198,centre+axle*.212,.313,.313,20)
			f.paint(alloy,.27,.63)
			f.rod(centre+axle*.211,centre+axle*.224,.252,.252,20)
			f.paint(graphite,.39,.52)
			for j in 6:
				var angle := TAU*j/6.
				var stud := centre + Vector3(0,cos(angle),sin(angle))*.176
				f.rod(stud+axle*.223,stud+axle*.24,.029,-1.,6)
			f.paint(rescue,.3,.41)
			f.rod(centre+axle*.22,centre+axle*.254,.102,-1.,10)
			f.bevel(Vector3(1.235*side,.981,z),Vector3(.444,.108,.641),Basis.IDENTITY,.035)
			for end in [-1.,1.]:
				f.bevel(Vector3(1.235*side,.885,z+end*.419),Vector3(.443,.103,.361),Basis(Vector3.RIGHT,end*.621),.029)
		f.paint(Color("fff1cd"),.21,.08,3.2)
		f.box(Vector3(.854*side,1.151,-2.156),Vector3(.331,.137,.03))
		f.paint(Color("ffaf39"),.25,.13,2.3)
		f.bevel(Vector3(side*.413,2.594,-.6),Vector3(.574,.127,.24))
		f.paint(Color("f85427"),.27,.11,1.33)
		f.box(Vector3(side*.944,1.252,2.1),Vector3(.269,.095,.026))
	return f.mesh()

func _emblem(n: Node3D, s: float, mat: Material) -> void:
	# council insignia: an upward chevron over a split triangle, painted on the wall
	Kit.mi(n, Geo.prism(PackedVector2Array([Vector2(-s, -s * 0.5), Vector2(0, s * 0.9), Vector2(s, -s * 0.5), Vector2(0, -s * 0.05)]), 0.08), mat)
	Kit.mi(n, Geo.prism(PackedVector2Array([Vector2(-s * 0.45, -s * 0.95), Vector2(0, -s * 0.55), Vector2(s * 0.45, -s * 0.95), Vector2(0, -s * 0.75)]), 0.08), mat, Vector3(0, 0, 0.0))

## Pad state: "idle" green, "approach" amber chase pulsing inward, "landed" steady gold, "launch" white flare fading.
func set_pad(state: String) -> void:
	pad_state = state; pad_t = 0.0
	if landing_plate:
		landing_plate.set_shader_parameter("approach_time", -1.)
		_set_berth_pose(Vector3.ZERO if state in ["landed","launch"] else CLEAR_BERTH)

# Vessel position is measured at the cargo deck. The suspension moves the
# model relative to this datum and keeps the bottom of each foot planted.
func track_berth(centre: Vector3) -> void:
	var offset := to_local(centre) - pad - Vector3.UP * Vessel.GEAR_HEIGHT
	if offset.y >= CLEAR_BERTH.y:
		_set_berth_pose(CLEAR_BERTH)
	elif offset.y <= .001:
		_set_berth_pose(Vector3.ZERO)
	else:
		_set_berth_pose(offset)

func _set_berth_pose(value: Vector3) -> void:
	if value == berth_pose: return
	berth_pose = value
	if landing_plate: landing_plate.set_shader_parameter("berth_pose",value)

func _pad_tick(delta: float) -> void:
	var prev:=pad_t
	pad_t += delta
	# Keep the elapsed time for the service gantry. Only the approach chase
	# runs continuously; the other states have a finite settling envelope.
	if (pad_state=="idle" and prev>0.) or (pad_state=="landed" and prev>=5.5) or (pad_state=="launch" and prev>=4.):
		return
	if landing_plate and pad_state == "approach":
		landing_plate.set_shader_parameter("approach_time", pad_t)
	var col := Color(1.0, 0.8, 0.5); var k := 1.0
	match pad_state:
		"approach":
			col = Color(1.0, 0.55, 0.12)
		"landed":
			col = Color(1.0, 0.72, 0.28); k = 0.55 + 0.6 * exp(-pad_t * 1.5)      # steady, not blinding at eye level
		"launch":
			col = Color(1.0, 0.85, 0.6).lerp(Color(1.0, 0.8, 0.5), clampf(pad_t / 4.0, 0.0, 1.0)); k = 0.3 + clampf(pad_t / 4.0, 0.0, 1.0) * 0.7
	for i in pad_mats.size():
		var pm: StandardMaterial3D = pad_mats[i][0]
		var kk := k
		if pad_state == "approach":
			# rings chase inward, the boundary markers blink
			kk = 0.35 + 1.3 * pow(0.5 + 0.5 * sin(pad_t * 7.0 + float(i) * 1.3), 3.0) if i < 4 else (1.6 if fmod(pad_t * 2.0 + float(i) * 0.0625, 1.0) < 0.3 else 0.25)
		elif pad_state == "landed" and i < 4:
			# Pressure travels outwards on contact, then back in at jaw lock.
			var age := pad_t - (3 - i) * .085
			kk += 1.5 * exp(-pow((age - .11) / .11, 2.0))
			kk += .95 * exp(-pow((pad_t - 2.0 - .052*i) / .09, 2.0))
		if prev==0. or pad_state=="launch":pm.emission = col
		pm.emission_energy_multiplier = float(pad_mats[i][1]) * kk
	if pad_light:
		pad_light.light_color = col
		pad_light.light_energy = 0.6 * k * (1.4 if pad_state == "landed" else 1.0)

func set_clamps(t: float) -> void:
	clamp_stroke = clampf(t, 0.0, 1.0)
	var u := smoothstep(0.0, 1.0, clamp_stroke)
	for c in clamps:
		c.set_stroke(u)
	# Both sides share the same stroke. Take the actual lead positions
	# in CONTACTS order, including the initial extension inside the base.
	if landing_plate and clamps.size() >= 2:
		landing_plate.set_shader_parameter("jaw_state", Vector3(
			Refit.BASE_X + clamps[0].head.position.x,
			Refit.BASE_X + clamps[1].head.position.x, clamp_stroke))

func _physics_process(delta:float) -> void:
	if service:service.move_carts(delta)

var _placed := Transform3D(Basis(), Vector3.INF)
var on_street := false
func tick(delta: float) -> void:
	tt += delta
	if global_transform != _placed: _placed = global_transform; Structure.settle(self)
	_pad_tick(delta)
	for f in tun_frames:
		var ph := fmod(tt * 1.4 - float(f[1]) * 0.06, 1.0)
		(f[0] as StandardMaterial3D).emission_energy_multiplier = 0.88 + 3.4 * pow(1.0 - ph, 5.0)
	outside.tick(delta)
	service.tick(delta)
	if has_meta("field_age") and field_mat:
		var fa: float = float(get_meta("field_age")) + delta
		set_meta("field_age", fa); field_mat.set_shader_parameter("hit_age", fa)
	if pad_number:
		var strength := .78
		if pad_state == "landed":
			strength = lerpf(0.78, 0.0, smoothstep(0.0, 1.6, pad_t))
		elif pad_state == "launch":
			strength *= smoothstep(0.15, 1.8, pad_t) * (1.0 - smoothstep(5.5, 7.1, pad_t))
		if not is_equal_approx(pad_number.modulate.a,strength):pad_number.modulate.a=strength
	if not sun_scanned and tt > 0.5: _find_suns()
	var cam := get_viewport().get_camera_3d()
	if cam and city:
		var eye := to_local(cam.get_meta(&"lift_arrival",cam.global_position))
		# Both street decks are enclosed behind the front and back bulkheads.
		city.visible = eye.z > RING_CZ - 970.0 and eye.z < maxf(RingCity.TZ1, RingCity.LZ1) + 40.
		var zone := (city as RingCity).zone_of(eye)
		# The street decks have solid floors. Leave both sides loaded at
		# the lift, transfer galleries and observation windows.
		on_street = zone == "canyon" or zone == "terrace"
		interiors.visible = not on_street and eye.z < PORTAL_Z + 160.0
		hangar.visible = not on_street and eye.z < PORTAL_Z + 470.0
		# The rim cannot be seen from any sealed deck: the hall, the concourse and gallery, or the trade canyon.
		var sealed := zone != "" or (absf(eye.x) < HALL_X and eye.y > HALL_Y0 - 2.0 and eye.y < HALL_Y1 and eye.z > 100.0 and eye.z < HALL_Z1)
		for part in exterior: part.visible = not sealed
		(city as RingCity).tick(delta, eye, sealed)
	if cam and sun_lights.size() > 0:
		var cp := to_local(cam.global_position)
		# enclosed spaces get no sunlight (shadows only reach 30 m, so the sun would light them through the hull)
		var in_city: bool = city != null and (city as RingCity).zone != ""
		var in_conc := absf(cp.x) < 110.0 and cp.y > -210.0 and cp.y < -140.0 and cp.z > 100.0 and cp.z < 215.0
		var in_lift := cam.cull_mask == preload("res://scripts/relay_lift.gd").INSIDE
		var inside := in_lift or in_city or in_conc or (absf(cp.x) < HALL_X and cp.y > HALL_Y0 - 2.0 and cp.y < HALL_Y1 and cp.z > HALL_Z0 and cp.z < HALL_Z1) or (absf(cp.x) < TUN_HX and absf(cp.y - TUN_CY) < TUN_HY and cp.z > HALL_Z1 and cp.z < PORTAL_Z - 30.0)
		for i in range(sun_lights.size() - 1, -1, -1):
			# the title screen (or another scene) may free its sun after we were built: drop dead entries
			if not is_instance_valid(sun_lights[i]):
				sun_lights.remove_at(i); sun_e.remove_at(i); continue
			var sl := sun_lights[i] as DirectionalLight3D
			RingCity.fade_source(sl, 0.0 if inside else float(sun_e[i]), delta)
	for i in navs.size():
		var on:=fmod(tt * 0.8 + i * 0.13, 1.0) < 0.5
		if navs[i].visible!=on:navs[i].visible=on
	# Keep the lane readable between pulses. Reverse the running lights on the way out.
	var direction := -1.0 if pad_state == "launch" else 1.0
	for i in guide.size():
		var wave := 0.5 + 0.5 * cos(TAU * (tt * 0.62 + i * 0.2 * direction))
		if guiding:
			var dist := inbound_z - (PORTAL_Z + GUIDE_START + i * GUIDE_PITCH)
			var ready := smoothstep(-64.0, 12.0, dist) * (1.0 - smoothstep(120.0, 330.0, dist))
			guide[i].emission_energy_multiplier = .42 + 3.6 * ready
		else:
			guide[i].emission_energy_multiplier = 0.56 + 2.6 * wave * wave
	for i in guide_floor.size():
		var on:=fmod(tt * 1.2 + i * 0.125, 1.0) < 0.5
		if guide_floor[i].visible!=on:guide_floor[i].visible=on
	for ln in lanes:
		var n3: Node3D = ln[0]
		var f := fmod(tt * float(ln[3]) / float(ln[2]) + float(ln[4]), 1.0)
		var o: Vector3 = ln[1]
		var outb: bool = ln[5]
		var zz := o.z + (f if outb else 1.0 - f) * float(ln[2])
		n3.position = Vector3(o.x, o.y, zz)
		n3.rotation.y = 0.0 if outb else PI
		n3.visible = f > 0.02 and f < 0.98

# ---------------------------------------------------------------- guide channel
func _strip_box(st: SurfaceTool, c: Vector3, s: Vector3) -> void:
	var h := s * 0.5
	var v := [c + Vector3(-h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, -h.z), c + Vector3(h.x, h.y, -h.z), c + Vector3(-h.x, h.y, -h.z),
		c + Vector3(-h.x, -h.y, h.z), c + Vector3(h.x, -h.y, h.z), c + Vector3(h.x, h.y, h.z), c + Vector3(-h.x, h.y, h.z)]
	for f in [[0, 3, 2, 1], [4, 5, 6, 7], [0, 4, 7, 3], [1, 2, 6, 5], [3, 7, 6, 2], [0, 1, 5, 4]]:
		st.add_vertex(v[f[0]]); st.add_vertex(v[f[1]]); st.add_vertex(v[f[2]])
		st.add_vertex(v[f[0]]); st.add_vertex(v[f[2]]); st.add_vertex(v[f[3]])

# ---------------------------------------------------------------- sci-fi dressing
func _dressing(H: Material, D: Material, LIT: Material, rng: RandomNumberGenerator) -> void:
	var warm := Mats.std(Color(0.3, 0.25, 0.18), 0.4, 0.0, Color(1.0, 0.82, 0.55), 5.0)
	var cool := Mats.std(Color(0.15, 0.2, 0.25), 0.4, 0.0, Color(0.55, 0.8, 1.0), 4.0)
	# traffic lanes alongside the channel: shuttles running in and out
	for k in 4:
		var sh2 := Exterior.skiff(40 + k); sh2.scale = Vector3.ONE * 2.4
		add_child(sh2)
		var outbound := k % 2 == 0
		lanes.append([sh2, Vector3(-104.0 if outbound else 104.0, -122.0 + (k % 3) * 9.0, PORTAL_Z + 80.0), 1900.0, 55.0 + k * 8.0, k * 0.27, outbound])

## Push a world position out of the solid parts of the station; returns the corrected position.
func resolve(world: Vector3, radius: float) -> Vector3:
	var lp := to_local(world)
	# Dock 3: open inside the hall and the tunnel, solid around them
	var r := radius
	var in_hall := absf(lp.x) < HALL_X - r and lp.y > HALL_Y0 + 4.0 and lp.y < HALL_Y1 - r and lp.z > HALL_Z0 + r and lp.z < HALL_Z1 - r
	var in_tun := absf(lp.x) < TUN_HX - r and absf(lp.y - TUN_CY) < TUN_HY - r and lp.z >= HALL_Z1 - r - 1.0 and lp.z < PORTAL_Z + 100.0
	if in_hall or in_tun: return world
	var ext_hall := absf(lp.x) < HALL_X + WALL_T + r and lp.y > HALL_Y0 - WALL_T - r and lp.y < HALL_Y1 + WALL_T + r and lp.z > HALL_Z0 - WALL_T - r and lp.z < HALL_Z1 + WALL_T + r
	var ext_tun := absf(lp.x) < TUN_HX + 46.0 + r and absf(lp.y - TUN_CY) < TUN_HY + 34.0 + r and lp.z > HALL_Z1 and lp.z < PORTAL_Z + r
	if ext_hall or ext_tun:
		# push to the nearest open space: back into the hall/tunnel if we're in a wall from inside, else outward
		var c0 := Vector3(0, (HALL_Y0 + HALL_Y1) * 0.5, (HALL_Z0 + HALL_Z1) * 0.5) if ext_hall else Vector3(0, TUN_CY, (HALL_Z1 + PORTAL_Z) * 0.5)
		var hs := Vector3(HALL_X + WALL_T, (HALL_Y1 - HALL_Y0) * 0.5 + WALL_T, (HALL_Z1 - HALL_Z0) * 0.5 + WALL_T) if ext_hall else Vector3(TUN_HX + 46.0, TUN_HY + 34.0, (PORTAL_Z - HALL_Z1) * 0.5)
		var d := lp - c0
		var pen := Vector3(hs.x + r - absf(d.x), hs.y + r - absf(d.y), hs.z + r - absf(d.z))
		if pen.x < pen.y and pen.x < pen.z: d.x = signf(d.x) * (hs.x + r)
		elif pen.y < pen.z: d.y = signf(d.y) * (hs.y + r)
		else: d.z = signf(d.z) * (hs.z + r)
		return to_global(c0 + d)
	# the floating arcs ahead of Bay 3: pass through or around, not into them
	var to_arcs := Vector2(lp.x, lp.y - mouth.y)
	if absf(lp.z - PORTAL_Z - Exterior.DOCK_Z) < 16.0 + r and absf(to_arcs.length() - Exterior.DOCK_R) < 20.0 + r:
		var side := 1.0 if to_arcs.length() > Exterior.DOCK_R else -1.0
		to_arcs = to_arcs.normalized() * (Exterior.DOCK_R + side * (20.0 + r))
		return to_global(Vector3(to_arcs.x, mouth.y + to_arcs.y, lp.z))
	# the ring: a solid band (radius R_IN..R_OUT from the axis, z -40..861); Dock 3 is open inside it
	var rv := Vector2(lp.x, lp.y - AY)
	var rr := rv.length()
	var angle := fposmod(atan2(rv.x,-rv.y),TAU/8.0)
	var rim := R_OUT + 15.0
	if absf(angle-PI/8.0) < .12 and absf(lp.z-RING_CZ)<325.0+r: rim = Exterior.RADIATOR_R
	# the piers off the rim, with whatever is moored at them
	if rr > R_OUT and rr < Works.PIER_R + r and absf(lp.z - PORTAL_Z - Works.PIER_Z) < Works.PIER_HALF.z + r:
		var off := wrapf(atan2(rv.x, -rv.y), -PI / 8.0, PI / 8.0)
		var post := deg_to_rad(Works.PIER_AT) * (1.0 if off >= 0.0 else -1.0)
		var side := rr * sin(off - post)
		if absf(side) < Works.PIER_HALF.x + r:
			var turn := (Works.PIER_HALF.x + r) * (1.0 if side >= 0.0 else -1.0) - side
			rv = rv.rotated(turn / rr)
			return to_global(Vector3(rv.x, AY + rv.y, lp.z))
	var z0 := RING_CZ - RING_HW - Exterior.PROUD - r
	# the relay: a second ring afloat in the hollow
	var from_relay := Vector2(rr - Exterior.RELAY_R, lp.z - RING_CZ)
	var clear := Vector2(Exterior.RELAY_HR + r, Exterior.RELAY_HZ + r)
	if absf(from_relay.x) < clear.x and absf(from_relay.y) < clear.y:
		var spare := clear - from_relay.abs()
		if spare.x < spare.y: rv = rv / rr * (Exterior.RELAY_R + (1.0 if from_relay.x >= 0.0 else -1.0) * clear.x)
		else: lp.z = RING_CZ + (1.0 if from_relay.y >= 0.0 else -1.0) * clear.y
		return to_global(Vector3(rv.x, AY + rv.y, lp.z))
	var z1 := PORTAL_Z + (Exterior.FUNNEL.z if absf(lp.x)<Exterior.FUNNEL.x and absf(lp.y-TUN_CY)<Exterior.FUNNEL.y else Exterior.PROUD) + r
	if rr > R_IN - r and rr < rim + r and lp.z > z0 and lp.z < z1:
		var pr_in := rr - (R_IN - r); var pr_out := (rim + r) - rr
		var pz0 := lp.z - z0; var pz1 := z1 - lp.z
		var m := minf(minf(pr_in, pr_out), minf(pz0, pz1))
		var dir := rv / maxf(rr, 0.01)
		if m == pz1: lp.z = z1
		elif m == pz0: lp.z = z0
		elif m == pr_out: rv = dir * (rim + r); lp.x = rv.x; lp.y = AY + rv.y
		else: rv = dir * (R_IN - r); lp.x = rv.x; lp.y = AY + rv.y
		return to_global(lp)
	return world

# ================================================================ Dock 3: portal, entry tunnel, hangar hall
# A module bolted to the front of the docking block (the old one-pad bay and the guide channel are gone).
# Read in the order a pilot meets it: guide rings -> portal with traffic lights and a containment field ->
# a 200 m tunnel framed by chasing light rings -> a 300 x 130 x 440 m hangar with six pads, traffic and crews.
const HALL_X := 150.0
const HALL_Y0 := -205.0       # hall floor (top surface)
const HALL_Y1 := -75.0        # hall ceiling
const HALL_Z0 := 215.0        # back wall, against the docking block
const HALL_Z1 := 655.0        # front wall, where the tunnel opens
const TUN_HX := 62.0
const TUN_HY := 30.0
const TUN_CY := -140.0
const PORTAL_Z := 861.0
const WALL_T := 6.0
const PAD3 := Vector3(88.0, -204.8, 410.0)
const DOOR_HW := 9.0          # concourse doorway half width
const DOOR_H := 12.0          # and height
const GAL_Y := -155.0         # control gallery floor
const GAL_WIN := Vector2(100.0, 10.0)   # gallery window half width, height
const OBS_C := Vector3(0.0, -69.0, 500.0)     # observation deck: centre on the roof
const OBS_HALF := Vector3(26.0, 0.0, 22.0)
var interiors: Node3D

## Back wall split around the concourse doorway and the gallery window: [centre, size] pairs (x, y).
func _wall_pieces() -> Array:
	var out := []
	var y0 := HALL_Y0; var y1 := HALL_Y1
	var add := func(xa: float, xb: float, ya: float, yb: float):
		if xb - xa > 0.01 and yb - ya > 0.01: out.append([Vector3((xa + xb) * 0.5, (ya + yb) * 0.5, 0), Vector3(xb - xa, yb - ya, 0)])
	add.call(-HALL_X, -GAL_WIN.x, y0, y1)
	add.call(GAL_WIN.x, HALL_X, y0, y1)
	add.call(-GAL_WIN.x, -DOOR_HW, y0, y0 + DOOR_H)
	add.call(DOOR_HW, GAL_WIN.x, y0, y0 + DOOR_H)
	add.call(-GAL_WIN.x, GAL_WIN.x, y0 + DOOR_H, GAL_Y)
	add.call(-GAL_WIN.x, GAL_WIN.x, GAL_Y + GAL_WIN.y, y1)
	return out
var tun_frames: Array = []    # [material, index] chase lights in the tunnel
var field: MeshInstance3D
var field_mat: ShaderMaterial
var sun_lights: Array = []
var sun_scanned := false
var sun_e: Array = []

func _dock(H: Material, D: Material, rng: RandomNumberGenerator, loading = null) -> void:
	var dk := Node3D.new(); dk.name = "Dock3"; add_child(dk)
	hangar = dk
	var FLOOR := Mats.sm("relay_deck", {"origin": Vector3(0, HALL_Y0 - WALL_T * 0.5, (HALL_Z0 + HALL_Z1) * 0.5), "rough": 0.42, "grime": 0.55, "groove": 1.6})
	FLOOR.set_shader_parameter("mill_stock",preload("res://assets/finishes/relay_3.png"))
	deck_materials.append(FLOOR)
	var LINER := Mats.sm("hull", {"base_col": Color(0.3, 0.31, 0.33), "alt_col": Color(0.28, 0.29, 0.31), "scale": 0.1, "grime": 0.35, "wear": 0.3, "metal": 0.6, "rough": 0.44, "macro_var": 0.10, "lights": 0.006, "light_col": Color(0.7, 0.85, 1.0), "emit_e": 5.0, "world_space": true, "groove": 1.8})
	var CYAN := Mats.std(Color(0.1, 0.3, 0.4), 0.3, 0.0, Color(0.35, 0.85, 1.0), 3.2)
	var AMB := Mats.std(Color(0.4, 0.25, 0.08), 0.3, 0.0, Color(1.0, 0.62, 0.22), 2.8)
	var WARM := Mats.std(Color(0.35, 0.28, 0.18), 0.3, 0.0, Color(1.0, 0.82, 0.58), 2.4)
	# Light fittings, not neon: an extruded housing and a diffuser at the level a tube of that size really has.
	var TUBE := Mats.lamp(Color(0.80, 0.93, 1.0), 2.6, {"pitch": .34})
	var SODIUM := Mats.lamp(Color(1.0, 0.84, 0.62), 2.6, {"pitch": .34})
	var YEL := Mats.solid(Color(0.85, 0.62, 0.12), 0.45, 0.3)
	var hy := (HALL_Y0 + HALL_Y1) * 0.5; var hz := (HALL_Z0 + HALL_Z1) * 0.5
	var L := HALL_Z1 - HALL_Z0; var Hh := HALL_Y1 - HALL_Y0; var W := HALL_X * 2.0
	# ---- hall shell: plated outside (H), lined inside; floor and walls are solid
	var shell := preload("res://scripts/relay_occlusion.gd").new()
	shell.wall(dk, Vector3(W + 2 * WALL_T, WALL_T, L + 2 * WALL_T), FLOOR, Vector3(0, HALL_Y0 - WALL_T * 0.5, hz), 0.5)
	shell.wall(dk, Vector3(W + 2 * WALL_T, WALL_T, L + 2 * WALL_T), H, Vector3(0, HALL_Y1 + WALL_T * 0.5, hz), 0.5)
	for s in [-1.0, 1.0]:
		shell.wall(dk, Vector3(WALL_T, Hh, L), H, Vector3(s * (HALL_X + WALL_T * 0.5), hy, hz), 0.5)
		Kit.box(dk, Vector3(0.6, Hh, L), LINER, Vector3(s * (HALL_X - 0.3), hy, hz), Vector3.ZERO, 0.05)
	# back wall: pieces around the concourse doorway (floor level) and the control gallery window band
	for pc in _wall_pieces():
		var ps: Vector3 = pc[1]; var pp: Vector3 = pc[0]
		shell.wall(dk, Vector3(ps.x, ps.y, WALL_T), H, Vector3(pp.x, pp.y, HALL_Z0 - WALL_T * 0.5), 0.3)
		Kit.box(dk, Vector3(ps.x, ps.y, 0.6), LINER, Vector3(pp.x, pp.y, HALL_Z0 + 0.3), Vector3.ZERO, 0.05)
	Kit.box(dk, Vector3(W, 0.6, L), D, Vector3(0, HALL_Y1 - 0.3, hz), Vector3.ZERO, 0.05)
	var fz := HALL_Z1 + WALL_T * 0.5
	var w2 := HALL_X - TUN_HX
	for s in [-1.0, 1.0]:
		shell.wall(dk, Vector3(w2, Hh, WALL_T), H, Vector3(s * (TUN_HX + w2 * 0.5), hy, fz), 0.5)
		Kit.box(dk, Vector3(w2, Hh, 0.6), LINER, Vector3(s * (TUN_HX + w2 * 0.5), hy, HALL_Z1 - 0.3), Vector3.ZERO, 0.05)
	var top_h := HALL_Y1 - (TUN_CY + TUN_HY); var bot_h := (TUN_CY - TUN_HY) - HALL_Y0
	shell.wall(dk, Vector3(TUN_HX * 2, top_h, WALL_T), H, Vector3(0, HALL_Y1 - top_h * 0.5, fz), 0.5)
	shell.wall(dk, Vector3(TUN_HX * 2, bot_h, WALL_T), H, Vector3(0, HALL_Y0 + bot_h * 0.5, fz), 0.5)
	shell.install(dk)
	# lit lip around the tunnel opening on the hall side
	for e in [[Vector3(TUN_HX * 2 + 4, 1.4, 1.0), Vector3(0, TUN_CY + TUN_HY + 0.7, HALL_Z1 - 0.8)], [Vector3(TUN_HX * 2 + 4, 1.4, 1.0), Vector3(0, TUN_CY - TUN_HY - 0.7, HALL_Z1 - 0.8)],
			[Vector3(1.4, TUN_HY * 2, 1.0), Vector3(-TUN_HX - 0.7, TUN_CY, HALL_Z1 - 0.8)], [Vector3(1.4, TUN_HY * 2, 1.0), Vector3(TUN_HX + 0.7, TUN_CY, HALL_Z1 - 0.8)]]:
		Kit.box(dk, e[0], CYAN, e[1], Vector3.ZERO, 0.05, false)
	# ---- hall structure: columns, ceiling trusses, light panels, wall light bands
	var nb := int(L / 40.0)
	var col_x: Array = []
	for i in nb + 1:
		var z := HALL_Z0 + i * L / nb
		for s in [-1.0, 1.0]:
			Kit.solid(dk, Vector3(5.0, Hh, 6.0), Structure.CrewKit.coat("girder"), Vector3(s * (HALL_X - 2.5), hy, z), Vector3.ZERO, 0.3)
			Dressing.fittings(dk, Vector3(s * (HALL_X - 5.36), HALL_Y0 + 17.5, z), Vector3(s * (HALL_X - 5.36), HALL_Y1 - 8.0, z), Vector3(0.12, 2.4, 0.22), 9.6, TUBE)
		Kit.box(dk, Vector3(W, 7.0, 3.5), D, Vector3(0, HALL_Y1 - 3.5, z), Vector3.ZERO, 0.2)
		col_x.append(z)
	if loading: await loading.step()
	await Dressing.walls(dk, HALL_X, HALL_Y0, HALL_Z0, nb, L / nb, loading)
	if loading: await loading.step(0.155)
	Structure.new().build(dk, HALL_X, HALL_Y0, HALL_Y1, HALL_Z0, HALL_Z1, nb)
	if loading: await loading.step(0.16)
	Berth.overhead(dk, HALL_Y1, HALL_Y0, col_x)
	Berth.inlet(dk, HALL_Z1, HALL_Y0)
	for s in [-1.0, 1.0]:
		for yb in [HALL_Y0 + 10.0, HALL_Y0 + 46.0, HALL_Y0 + 92.0]:
			Dressing.fittings(dk, Vector3(s * (HALL_X - 1.16), yb, HALL_Z0 + 4.0), Vector3(s * (HALL_X - 1.16), yb, HALL_Z1 - 4.0), Vector3(0.26, 0.20, 2.4), 2.6, TUBE if yb > HALL_Y0 + 20 else SODIUM)
	_pressure_bays(dk)
	preload("res://scripts/relay_dockworks.gd").new().build(dk)
	_light_aisles(dk, col_x)
	for i in 5:
		for s in [-1.0, 1.0]:
			if i == 2 and s > 0.:
				# Replace the wall wash facing the cargo lane with a focused
				# throw from the pier. Reuse the aisle's one shadow slot.
				_light_freight(dk, col_x[6])
				# Retain a short diffuse wash on the hose reels and shutters.
				var wall := Kit.omni(dk, Vector3(139., HALL_Y0+9.,435.), Color("ffc990"), 1.35, 24., false)
				wall.light_specular = .09
				wall.omni_attenuation = .51
				wall.light_indirect_energy = 0.
				wall.light_volumetric_fog_energy = 0.
				continue
			var o2 := Kit.omni(dk, Vector3(s * (HALL_X - 19.0), HALL_Y0 + 12.0, HALL_Z0 + 60.0 + i * 80.0), Color(1.0,.681,.379),2.86,63.,false)
			o2.light_specular = .32; o2.omni_attenuation = .45

	# Raking light from the portal.
	_bay_fill(dk, Vector3(12, -125, 640), Color(0.43, 0.77, 1), 5.4, 123.0)
	_bay_fill(dk, Vector3(-39, -134, 724), Color(0.51, 0.82, 1), 3.2, 94.0)
	# The two opposing inset beacons graze the lower chines. Keep the
	# specular lobe off the surface immediately around each lens.
	for side: float in [-1., 1.]:
		var rim := SpotLight3D.new()
		var pos := PAD3 + Vector3(29. * side, .22, 0.)
		rim.transform = Transform3D(Basis.looking_at(Vector3(-side, .35, -.19*side)), pos)
		rim.light_color = Color("ffb679") if side > 0. else Color("a3d5ff")
		rim.spot_range = 35.
		rim.spot_angle = 48.
		rim.spot_angle_attenuation = .84
		rim.spot_attenuation = .41
		rim.light_energy = 2.72
		rim.light_specular = .18
		rim.light_indirect_energy = 0.
		rim.light_volumetric_fog_energy = 0.
		dk.add_child(rim)
	# ---- back wall: control gallery windows, concourse door, signage
	for k in 21:
		Kit.box(dk, Vector3(1.0, GAL_WIN.y + 1.0, 0.8), D, Vector3(-GAL_WIN.x + k * GAL_WIN.x / 10.0, GAL_Y + GAL_WIN.y * 0.5, HALL_Z0 + 0.4), Vector3.ZERO, 0.05)
	Kit.box(dk, Vector3(GAL_WIN.x * 2 + 12.0, 1.0, 5.0), H, Vector3(0, GAL_Y - 0.5, HALL_Z0 + 2.5), Vector3.ZERO, 0.1)
	Kit.label(dk, "BAY 3 · DOCK CONTROL", Vector3(0, GAL_Y + GAL_WIN.y + 6.0, HALL_Z0 + 7.039), 1570, Color(0.85, 0.9, 1.0), 1.,Vector3.ZERO,Kit.Type.DIN,"glass")
	# concourse doorway: heavy frame with lit edges, sign above
	for e in [[Vector3(2.0, DOOR_H + 2.0, 2.0), Vector3(-DOOR_HW - 1.0, HALL_Y0 + DOOR_H * 0.5 + 1.0, HALL_Z0 + 1.0)], [Vector3(2.0, DOOR_H + 2.0, 2.0), Vector3(DOOR_HW + 1.0, HALL_Y0 + DOOR_H * 0.5 + 1.0, HALL_Z0 + 1.0)],
			[Vector3(DOOR_HW * 2 + 4.0, 2.0, 2.0), Vector3(0, HALL_Y0 + DOOR_H + 1.0, HALL_Z0 + 1.0)]]:
		Kit.box(dk, e[0], D, e[1], Vector3.ZERO, 0.2)
	for s in [-1.0, 1.0]:
		Kit.box(dk, Vector3(0.3, DOOR_H, 0.3), WARM, Vector3(s * (DOOR_HW + 0.2), HALL_Y0 + DOOR_H * 0.5, HALL_Z0 + 2.05), Vector3.ZERO, 0.02, false)
	# RelayOutfit adds a deep pressure-lock fascia ahead of the wall.
	Kit.label(dk, "CONCOURSE  ·  CUSTOMS  ·  CANTINA  ·  LIFTS", Vector3(0, HALL_Y0 + DOOR_H + 5.39, HALL_Z0 + 7.464), 681, Color(1.0, 0.85, 0.6), 1.,Vector3.ZERO,Kit.Type.DIN,"glass")
	# Recessed wayfinding panels sit between columns. Reserve amber for Bay 3.
	var boards := ["HIGH COUNCIL RELAY", "WELCOME TO BAY 3", "KEEP RIGHT · INBOUND"]
	for i in 3:
		for s in [-1.0, 1.0]:
			var bz := HALL_Z0 + 60.0 + i * 120.0
			var bc := Color(1.0, 0.76, 0.43) if i == 1 else Color(0.61, 0.83, 1.0)
			var pos := Vector3(s * (HALL_X - 1.4), HALL_Y0 + 65.0, bz)
			Kit.box(dk, Vector3(0.65, 9.0, 33.0), D, pos, Vector3.ZERO, 0.16)
			Kit.box(dk, Vector3(0.16, 0.26, 30.0), AMB if i == 1 else CYAN, pos + Vector3(-s * 0.36, -3.7, 0), Vector3.ZERO, 0.04, false)
			Kit.label(dk, boards[i], pos + Vector3(-s * .334, 0, 0), 688, bc, 1., Vector3(0, -90.0 * s, 0),Kit.Type.DIN,"glass")
	# the travelling cranes are in relay_service.gd; two draws kept so the parked traffic stays where it was
	for draw in 2: rng.randf_range(99.0, 115.0)
	# ---- floor: lanes, pads
	for s in [-1.0, 1.0]:
		var dashes: Array = []
		for k in int(L / 12.0):
			dashes.append(Transform3D(Basis().scaled(Vector3(1.2, 0.004, 6.0)), Vector3(s * 40.0, HALL_Y0 + 0.006, HALL_Z0 + 8.0 + k * 12.0)))
		Kit.multi(dk, Kit.unit_box(), Mats.sm("floor_paint", {"colour": Color(0.78, 0.42, 0.10), "glow": .10}), dashes, false)
	var pad_list := [[Vector3(-88.0, -204.8, 530.0), "1"], [Vector3(-88.0, -204.8, 410.0), "2"], [PAD3, "3"],
			[Vector3(88.0, -204.8, 530.0), "4"], [Vector3(-88.0, -204.8, 290.0), "5"], [Vector3(88.0, -204.8, 290.0), "6"]]
	for pd in pad_list:
		if loading: await loading.step()
		_pad(dk, pd[0], str(pd[1]), pd[1] == "3", YEL, rng)
	# guide chevrons on the floor from the tunnel mouth to pad 3 (blink in sequence while a ship is called in)
	for k in 9:
		var gp := Vector3(18.0 + k * 8.0, HALL_Y0 + 0.005, 640.0 - k * 26.0)
		var ch := Kit.box(dk, Vector3(6.0, 0.05, 2.2), Mats.std(Color(0.1, 0.4, 0.2), 0.3, 0.0, Color(0.4, 1.0, 0.55), 2.2), gp, Vector3(0, -17.0, 0), 0.02, false)
		guide_floor.append(ch)
	# parked ships, crews, ground equipment
	var keel:=ConvexPolygonShape3D.new()
	for pi in [0, 1, 4]:
		if loading: await loading.step()
		var pc: Vector3 = pad_list[pi][0]
		var cs := Kit.courier(7 + pi * 5)
		cs.scale = Vector3.ONE * 2.2
		dk.add_child(cs); cs.position = pc + Vector3(0, 0.2, 0); cs.rotation_degrees.y = 180.0 if pi != 4 else 0.0
		_seat_courier(cs, pc.y, keel)
		# The courier is 130 m long at bay scale. Stagger its parking mark
		# so neither the next ship's nose nor the rear wall overlaps at liftoff.
		cs.position.z += 13.0 if pi == 0 else (3.0 if pi == 4 else 0.0)
		Kit.engines_off(cs)
		couriers[pi+1]=cs
	for k in 6:
		var parking := Vector3(rng.randf_range(-120.0, 120.0), HALL_Y0, rng.randf_range(250.0, 620.0))
		for pd in pad_list:
			var c: Vector3 = pd[0]
			var d := Vector2(parking.x - c.x, parking.z - c.z).abs()
			var on_plate := d.x <= LONG_BERTH.x*.5 and d.y <= LONG_BERTH.z*.5 if pd[1] == "3" else d.length() <= 30.
			if on_plate:
				parking.y = c.y
				break
		_tug(dk, parking, rng.randf_range(0.0, 360.0))
	# These fixed tractors have movable lights, but their wheel contacts are static.
	var footprints := PackedVector4Array()
	for tug in tugs:
		footprints.append(Vector4(tug.position.x,tug.position.z,tug.basis.x.x,tug.basis.x.z))
	for mat in deck_materials:
		mat.set_shader_parameter("tractors",footprints)
		mat.set_shader_parameter("berth_ao",preload("res://assets/models/berth_ao.res"))
	# Paired stacks stand on the deck, away from the service stairs,
	# freight shuttle track, bowser crews and structural ribs.
	var freight:=[[],[]]
	for k in 14:
		var side:float=-1. if k%2 else 1.
		var row:=k/2
		var center:=Vector3(132. if side>0. else -127.,HALL_Y0,[245.,321.,351.,457.,508.,577.,613.][row])
		var yaw:=rng.randf_range(-13.,13.)
		var right:=Vector3.RIGHT.rotated(Vector3.UP,deg_to_rad(yaw))
		for j in rng.randi_range(2,5):
			var base:=center+right*(-1.62 if j%2 else 1.62)+Vector3.UP*(j/2)*2.4
			# Preserve the original crate transforms, collision and individual
			# recovery lockers. Only the fixed outer skins are instanced.
			var crate:=Node3D.new()
			crate.position=base
			crate.rotation_degrees.y=yaw
			dk.add_child(crate)
			Kit.col_box(crate,Vector3(3.,2.4,2.4),Vector3(0,1.2,0))
			freight[int(k%3==0)].append(crate.transform)
			if j<2:
				preload("res://scripts/cargo_list.gd").locker(crate,Vector3(0,.91,1.21),Basis.IDENTITY,k+j)
	var crate_paint:=Works.lit([],{"wear":.52,"grime":.38})
	for variant in 2:
		TugForge.many(dk,"FreightCases%d"%variant,_freight_case(variant),crate_paint,freight[variant],[],560.,true,0.,136.)
	if loading: await loading.step()
	Dressing.berth(dk, PAD3)
	if loading: await loading.step(0.17)
	# Keep the sightline from the gallery to pad 3 clear. Haze builds at the tunnel mouth.
	var fv := FogVolume.new(); fv.size = Vector3(W, Hh, L); fv.position = Vector3(0, hy, hz)
	var fm := FogMaterial.new(); fm.density = 0.0013; fm.albedo = Color(0.80, 0.84, 0.88); fm.edge_fade = 0.2
	fv.material = fm; dk.add_child(fv)
	var mist := FogVolume.new()
	mist.size = Vector3(160, Hh, 95)
	mist.position = Vector3(0, hy, HALL_Z1 - 35)
	var mist_mat := FogMaterial.new()
	mist_mat.density = 0.005; mist_mat.albedo = Color(0.79, 0.85, 0.91); mist_mat.edge_fade = 0.5
	mist.material = mist_mat; dk.add_child(mist)
	# The approach stays visible at ranges where the enclosed hall is culled.
	dk = Node3D.new(); dk.name = "Approach"; add_child(dk)
	_tunnel(dk, H, D, LINER, CYAN, AMB)
	if loading: await loading.step(0.18)
	service = Service.new()
	await service.build(self, hangar, dk, detail, loading)
	if loading: await loading.step(0.19)
	interiors = RelayInteriors.new(); interiors.name = "Interiors"; add_child(interiors)
	await interiors.build(self, H, D, LINER, rng, loading)
	_portal(dk, H, D, AMB)
	pass  # the hall now sits inside the ring: no exterior shell needed
	# guide rings on the approach: holographic hoops that pulse in sequence toward the portal
	for k in 5:
		var rz := PORTAL_Z + GUIDE_START + k * GUIDE_PITCH
		var rm := Mats.std(Color(0.02, 0.08, 0.14), 0.3, 0.0, Color(0.16, 0.62, 1.0), 5.0)
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; rm.albedo_color.a = 0.42
		var ring_n := Kit.mi(dk, Geo.torus(58.0 + k * 4.0, 0.62, 128, 8), rm, Vector3(18.0, TUN_CY, rz), Vector3(90, 0, 0))
		ring_n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		guide.append(rm)
		for a in 4:
			var ang := a * TAU / 4.0 + PI / 4.0
			Kit.beacon(dk, Vector3(18.0 + cos(ang) * (58.0 + k * 4.0), TUN_CY + sin(ang) * (58.0 + k * 4.0), rz), Color(0.4, 0.9, 1.0), 1.4, 8.0)
	# find the sun(s) once: they are dimmed while the camera is inside the dock (no sunlight through steel)


# Stackable cargo case, 3 x 2.4 x 2.4 m. Hard corner shoes carry the weight
# to the next case, leaving the seals, carry ribs and front locker inset.
func _freight_case(variant:int) -> ArrayMesh:
	var f:=TugForge.new()
	var skin:=Color("667275") if variant==0 else Color("7b804f")
	var edge:=Color("293842")
	var seal:=Color("141d23")
	var alloy:=Color("9aabb3")
	f.paint(skin,.48,.34)
	f.bevel(Vector3(0,1.2,0),Vector3(2.91,2.25,2.323),Basis.IDENTITY,.103)
	f.paint(edge,.41,.48)
	for y in [.144,2.256]:
		f.bevel(Vector3(0,y,0),Vector3(2.966,.165,2.358),Basis.IDENTITY,.032)
	for s in [-1.,1.]:
		f.paint(seal,.57,.2)
		f.box(Vector3(0,1.2,s*1.157),Vector3(2.126,1.599,.038))
		f.paint(skin,.4,.29)
		f.bevel(Vector3(0,1.2,s*1.182),Vector3(2.036,1.52,.035))
		for j in [-1.,1.]:
			f.paint(edge,.38,.48)
			f.bevel(Vector3(s*1.269,1.2,j*1.094),Vector3(.24,2.29,.196))
			f.paint(alloy,.38,.53)
			f.box(Vector3(s*1.269,1.2,j*1.19),Vector3(.114,2.051,.02))
			for y in [.13,2.27]:
				f.paint(edge,.4,.5)
				f.bevel(Vector3(s*1.302,y,j*1.047),Vector3(.396,.26,.306),Basis.IDENTITY,.047)
				f.paint(Color("e59b32"),.46,.22)
				f.box(Vector3(s*1.302,y,j*1.201),Vector3(.24,.094,.009))
		f.paint(edge,.42,.51)
		for j in 6:
			f.box(Vector3(s*1.462,1.2,-.862+.3448*j),Vector3(.06,1.871,.169))
		f.paint(Color("d4c7aa"),.52,.17)
		for j in 3:
			f.box(Vector3(s*.858,.808+.163*j,1.201),Vector3(.108,.086,.016))
		# Keep the middle of the +Z face clear for the recovery locker.
		f.paint(seal,.51,.19)
		f.bevel(Vector3(s*.827,1.494,1.2),Vector3(.224,.499,.03))
		f.paint(alloy,.31,.66)
		f.bevel(Vector3(s*.827,1.494,1.221),Vector3(.123,.346,.036),Basis(Vector3.RIGHT,-.151))
		f.rod(Vector3(s*.827-.088,1.642,1.228),Vector3(s*.827+.088,1.642,1.228),.036,-1.,10)
		f.paint(edge,.45,.46)
		for j in 3:
			f.box(Vector3(s*.827,1.39+j*.033,1.258-.005*j),Vector3(.113,.012,.012))
		f.paint(seal,.57,.17)
		f.box(Vector3(s*1.472,1.324,0),Vector3(.035,.295,.856))
		f.paint(alloy,.31,.68)
		f.rod(Vector3(s*1.498,1.331,-.315),Vector3(s*1.498,1.331,.315),.033,-1.,10)
		for z in [-.315,.315]:f.box(Vector3(s*1.488,1.335,z),Vector3(.066,.214,.099))
		f.paint(edge,.41,.52)
		f.rod(Vector3(s*.617,1.234,-1.202),Vector3(s*.617,1.234,-1.22),.233,-1.,16)
		f.paint(alloy,.35,.66)
		f.rod(Vector3(s*.617,1.234,-1.22),Vector3(s*.617,1.234,-1.245),.148,-1.,8)
	return f.mesh()

# The service rooms project nearly ten metres over the lower wall. Hang their
# weight on steel knees under each column, with a recessed heat exchanger
# behind. All twenty-two bays reuse one mesh, including its warm soffit wash.
func _pressure_bays(dk:Node3D):
	var f:=TugForge.new()
	var ink:=Color("14222f")
	var steel:=Color("546978")
	var alloy:=Color("96a6ab")
	var bronze:=Color("c47035")
	var sodium:=Color("ffb25d")
	var cool:=Color("9ddaff")
	var axis:=Vector3.BACK
	f.paint(ink,.49,.43)
	f.box(Vector3(0,15.16,.17),Vector3(29.04,7.77,.56))
	f.box(Vector3(0,27.,4.677),Vector3(34.3,2.42,9.338))
	f.paint(steel,.43,.58)
	for i in 7:
		f.box(Vector3(0,12.14+i*.965,.622),Vector3(28.55,.398,1.012),Basis(Vector3.RIGHT,.56))
	for s in [-1.,1.]:
		f.paint(steel,.38,.62)
		f.bevel(Vector3(s*15.511,17.68,1.54),Vector3(2.49,18.33,3.24),Basis.IDENTITY,.24)
		f.bevel(Vector3(s*15.511,21.43,5.52),Vector3(2.338,12.92,1.496),Basis(Vector3.RIGHT,.609),.246)
		f.paint(alloy,.35,.61)
		f.box(Vector3(s*15.511,21.188,6.182),Vector3(.952,12.21,.347),Basis(Vector3.RIGHT,.609))
		f.paint(bronze,.37,.38)
		f.box(Vector3(s*15.511,11.628,1.983),Vector3(2.84,1.156,3.08))
		for lane in 2:
			var x:float=s*(11.45+lane*1.248)
			f.paint(bronze if lane==0 else alloy,.32,.52)
			f.rod(Vector3(x,10.09,1.392),Vector3(x,25.864,1.392),.478,-1.,10)
			f.paint(ink,.43,.35)
			for y in [11.03,15.194,19.372,24.72]:
				f.rod(Vector3(x,y-.218,1.392),Vector3(x,y+.218,1.392),.579,-1.,10)
		f.paint(ink,.41,.45)
		f.box(Vector3(s*12.078,10.622,.749),Vector3(2.847,1.988,1.861))
		f.paint(steel,.4,.52)
		for j in 3:
			f.box(Vector3(s*(1.+j*3.575),15.19,1.146),Vector3(.46,7.7,.456))
		f.paint(cool,.34,.12,1.29)
		f.box(Vector3(s*15.51,21.15,6.384),Vector3(.264,7.445,.143),Basis(Vector3.RIGHT,.609))
	f.paint(steel,.4,.61)
	for y in [22.328,24.107]:
		f.rod(Vector3(-20.,y,5.745),Vector3(20.,y,5.745),.662,-1.,10)
		f.paint(bronze,.38,.48)
	for i in 7:
		f.paint(steel,.43,.6)
		f.box(Vector3(4.848*(i-3),26.893,9.429),Vector3(4.611,1.46,.284))
		f.paint(ink,.39,.51)
		f.box(Vector3(4.848*(i-3),23.64,5.745),Vector3(.436,4.918,1.635))
	f.paint(sodium,.31,.13,2.43)
	f.box(Vector3(0,25.78,9.216),Vector3(25.917,.349,.41))
	var bays:=[]
	for s in [-1.,1.]:
		for k in 11:
			bays.append(Transform3D(Basis(Vector3.UP,-s*PI*.5),Vector3(s*149.362,HALL_Y0,235.+40.*k)))
	var wash:=Works.lit([[Vector3(0.,24.493,9.846),26.,sodium,3.79],[Vector3(0.,10.32,3.21),15.,sodium,2.72]],{"lamp_soft":.005,"grime":.44})
	TugForge.many(dk,"ServiceRoomBrackets",f.mesh(),wash,bays,[],566.)
	# The gallery's upper pressure belt carries the control walk and the
	# two outer air intakes. Do not bridge across the actual windows.
	f=TugForge.new()
	f.paint(ink,.49,.47)
	f.box(Vector3(0,-117.64,219.446),Vector3(204.,2.65,8.764))
	f.box(Vector3(0,-131.767,219.714),Vector3(196.8,1.863,5.461))
	f.paint(steel,.36,.53)
	f.box(Vector3(0,-132.546,222.487),Vector3(197.28,.556,.367))
	for s in [-1.,1.]:
		for j in 3:
			var x:float=s*(15.+j*30.)
			f.paint(steel,.42,.54)
			for h in [-1.,1.]:
				f.box(Vector3(x+h*6.9,-125.23,220.947),Vector3(1.56,18.81,2.122),Basis(axis,h*.84))
			f.paint(bronze,.38,.42)
			f.rod(Vector3(x-14.98,-120.23,222.132),Vector3(x+14.98,-120.23,222.132),.713)
			f.paint(ink,.37,.49)
			f.box(Vector3(x,-116.911,224.056),Vector3(27.42,3.644,.93))
			f.paint(alloy,.35,.56)
			for k in 12:
				f.box(Vector3(x-11.73+k*2.14,-116.766,224.68),Vector3(.933,2.56,.85),Basis(Vector3.UP,.514))
			f.paint(cool,.29,.09,1.94)
			f.box(Vector3(x,-118.868,224.116),Vector3(17.11,.393,.892))
		for x in [99.,129.]:
			f.paint(steel,.39,.48)
			f.box(Vector3(s*x,-130.,220.04),Vector3(4.89,81.2,6.883))
			f.paint(bronze,.38,.59)
			f.rod(Vector3(s*x,-170.,224.),Vector3(s*x,-89.8,224.),1.13)
			for j in 9:
				f.paint(ink,.42,.47)
				f.box(Vector3(s*x,-164.+j*9.,224.),Vector3(4.63,.832,2.741))
			f.paint(sodium,.28,.11,1.97)
			f.box(Vector3(s*x,-146.92,225.507),Vector3(.352,28.4,.347))
	f.place(dk,"GalleryPressureBelt",Works.lit([[Vector3(-46.,-118.,230.),62.,cool,1.78],[Vector3(46.,-118.,230.),62.,cool,1.78]],{"lamp_soft":.002}),610.)

# The ceiling is 130 m up. Limit each pool by its cone, leaving the six
# pad floods in charge of the ships. All poses use the station's frame.
func _light_aisles(parent: Node3D, ribs: Array) -> void:
	for side: float in [-1., 1.]:
		for i in [1, 4, 6, 9]:
			var z: float = (ribs[i] + ribs[i + 1]) * .5
			var mount := Vector3(35. * side, HALL_Y1 - 3.6, z)
			var aim := Vector3(41. * side, HALL_Y0, z)
			var lamp := SpotLight3D.new()
			lamp.transform = Transform3D(Basis.looking_at(aim - mount), mount)
			lamp.light_color = Color(.61, .81, 1.) if i in [1, 6] else Color(.84, .91, 1.)
			lamp.light_energy = 4.85
			lamp.spot_range = 181.
			lamp.spot_angle = 36.
			lamp.spot_angle_attenuation = .79
			lamp.spot_attenuation = .28
			lamp.light_specular = .31
			lamp.light_volumetric_fog_energy = .12
			lamp.light_indirect_energy = 0.
			parent.add_child(lamp)
		# Soft return from the outer wells dies above the parked ships.
		for i in [3, 7]:
			var z: float = (ribs[i] + ribs[i + 1]) * .5
			var wash := Kit.omni(parent, Vector3(105. * side, HALL_Y1 - 9., z), Color(.68, .81, 1.), 1.3, 63.)
			wash.omni_attenuation = .49
			wash.light_specular = .12
			wash.light_volumetric_fog_energy = 0.
			wash.light_indirect_energy = 0.
	# Pool the recessed lights along the pedestrian line (relay_deck).
	# Aim across the near shoulder of the berth, below the engine pods.
	for z: float in [381., 417., 459.]:
		var spill := SpotLight3D.new()
		var source := Vector3(53. + 1.557, HALL_Y0 + .42, z)
		spill.transform = Transform3D(Basis.looking_at(Vector3(14., 6., -6.)), source)
		spill.light_color = Color(.56, .805, 1.)
		spill.light_energy = 1.26
		spill.spot_range = 27.
		spill.spot_attenuation = .64
		spill.spot_angle = 56.
		spill.spot_angle_attenuation = .75
		spill.light_specular = .14
		spill.light_volumetric_fog_energy = 0.
		spill.light_indirect_energy = 0.
		parent.add_child(spill)

# The cross-light sits just ahead of the inspection strip on the pier
# (Berth._pier). Keep it shallow so uneven stacks break up the floor return.
func _light_freight(parent: Node3D, pier_z: float):
	var pos := Vector3(143.96,HALL_Y0+9.13,pier_z)
	var target := PAD3 + Vector3(11.,1.25,39.)
	var lamp := SpotLight3D.new()
	lamp.name = "CargoCross"
	lamp.transform = Transform3D(Basis.looking_at(target-pos),pos)
	lamp.spot_range = 67.
	lamp.spot_angle = 26.
	lamp.spot_attenuation = .41
	lamp.spot_angle_attenuation = .78
	lamp.light_color = Color("ffc594")
	lamp.light_energy = 7.15
	lamp.light_size = 2.24
	lamp.light_specular = .097
	lamp.light_volumetric_fog_energy = .043
	lamp.light_indirect_energy = 0.
	lamp.shadow_caster_mask = Vessel.OUTSIDE_MASK
	lamp.shadow_bias = .033
	lamp.shadow_normal_bias = .84
	lamp.shadow_blur = 1.46
	lamp.shadow_opacity = .87
	lamp.distance_fade_enabled = true
	lamp.distance_fade_shadow = 74.
	lamp.distance_fade_begin = 142.
	lamp.distance_fade_length = 29.
	service_key = lamp
	parent.add_child(lamp)

func _bay_fill(parent: Node3D, pos: Vector3, colour: Color, energy: float, radius: float) -> void:
	var light := Kit.omni(parent, pos, colour, energy, radius, false)
	light.omni_attenuation = 0.46
	light.light_specular = 0.38
	light.light_volumetric_fog_energy = 0.15

func _seat_courier(craft:Node3D, deck_y:float, keel:ConvexPolygonShape3D):
	# The plume volumes and lens flares extend far below the actual ship.
	# Only the imported hull defines its stance. All three parked instances
	# share the lower cargo pod hull. The forebody has walk-under clearance.
	var hull:=craft.get_child(0).find_child("Courier",true,false) as MeshInstance3D
	if not hull:
		for m in craft.find_children("*","MeshInstance3D",true,false):
			if m.mesh is ArrayMesh and m.get_aabb().size.z>45.:
				hull=m
				break
	if not hull:return
	var transform_in_craft:=craft.global_transform.affine_inverse()*hull.global_transform
	var floor_y:float=(transform_in_craft*hull.get_aabb()).position.y
	craft.position.y=deck_y-floor_y*craft.scale.y
	if keel.points.is_empty():
		var points:=PackedVector3Array()
		for k in hull.mesh.get_surface_count():
			var vertices:PackedVector3Array=hull.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
			for v in vertices:
				var local:=transform_in_craft*v
				if local.y<floor_y+2.5:points.append(local)
		keel.points=points
		keel.margin=.01
	Kit.add_shape(Kit.collision_body(craft),keel,Vector3.ZERO)

# The pads are 120 m apart. Leave a service break between bays while
# extending the level landing surface past both ends of the 113 m courier.
const LONG_BERTH := Vector3(63.6, .2, 119.2)

func _berth_edges(p: Node3D, frame: Material) -> void:
	var grooves := []
	var strips := []
	var paint := []
	for side: float in [-1., 1.]:
		for along: bool in [true,false]:
			var normal := Vector3.RIGHT if along else Vector3.BACK
			var tangent := Vector3.BACK if along else Vector3.RIGHT
			var end := LONG_BERTH.dot(tangent)*.5-.61
			var border := normal * side * (LONG_BERTH.dot(normal)*.5-.61)
			var footing := Basis().scaled(tangent*end*2.+normal*.63+Vector3.UP*.064)
			grooves.append(Transform3D(footing,border))
			var count := 28 if along else 15
			var step := end*2./count
			for j in count:
				var center := border + tangent * ((float(j)+.5)*step-end)
				var length := step - (.16 if j in [0,count-1] else 1.36)
				var slot := Basis().scaled(tangent*length+normal*.174+Vector3.UP*.036)
				strips.append(Transform3D(slot,center + Vector3.UP*.049))
				if along and j%2 == 0:
					paint.append(Transform3D(Basis().scaled(Vector3(.82,.012,.23)),
						center - normal*side*.93 + Vector3.UP*.01))
	Kit.multi(p,Kit.unit_box(),frame,grooves,false)
	Kit.multi(p,Kit.unit_box(),Mats.sm("floor_paint",{"colour":Color(.93,.81,.55)}),paint,false)
	var lamps := Mats.std(Color(.31,.2,.07),.31,.04,Color(1.,.67,.26),3.4)
	# Append after the four chase rings and all twenty beacon phases.
	pad_mats.append([lamps,3.4])
	Kit.multi(p,Kit.unit_box(),lamps,strips,false)

func _pad(dk: Node3D, c: Vector3, label: String, ours: bool, YEL: Material, rng: RandomNumberGenerator) -> void:
	var p := Node3D.new(); p.position = c; dk.add_child(p)
	var plate := Mats.sm("relay_deck", {"origin": c + Vector3(0, -0.1, 0), "pad": 1.0, "rough": 0.40, "grime": 0.5, "groove": 2.0})
	plate.set_shader_parameter("mill_stock",preload("res://assets/finishes/relay_3.png"))
	deck_materials.append(plate)
	var centre := Vector3(0,-.1,0)
	if ours:
		Kit.box(p,LONG_BERTH,plate,centre,Vector3.ZERO,.06)
		Kit.col_box(p,LONG_BERTH,centre)
	else:
		Kit.cyl(p,30.,.2,plate,centre,Vector3.ZERO,64)
		Kit.col_cylinder(p,30.,.2,centre)
	# The lamp channels are let into the plate: a steel frame and a strip of light, no wider than they need to be
	# to be read from the tunnel mouth.
	var frame := Mats.solid(Color(0.30, 0.31, 0.32), 0.42, 0.75)
	Kit.mi(p, Geo.lathe(PackedVector2Array([Vector2(30.46, -0.198), Vector2(30.42, -0.17), Vector2(30.06, -0.004), Vector2(30.0, 0.008), Vector2(29.90, 0.008), Vector2(29.89, 0.0)]), 128), frame)
	for rr in [[27.5, 0.065, 1.05], [24.0, 0.055, 1.0], [16.0, 0.06, 0.95], [8.0, 0.055, 0.9]]:
		var pm := Mats.std(Color(0.2, 0.15, 0.1), 0.3, 0, Color(1.0, 0.8, 0.5), rr[2])
		if ours: pad_mats.append([pm, float(rr[2])])
		Kit.mi(p, Geo.torus(rr[0], rr[1], 128, 6), pm, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 0.3, 1))
	# Recess the diffuser in a turned, bolted steel bezel. Share the ring of
	# twenty lenses on fixed pads. Only bay 3 needs separate chase intensities.
	if not beacon_shell:
		var rim:=TugForge.new()
		rim.paint(Color("455360"),.36,.65)
		rim.turned(Vector3.ZERO,[Vector2(.524,-.012),Vector2(.524,.02),Vector2(.415,.103),Vector2(.36,.108),Vector2(.341,.096)],16)
		rim.paint(Color("16212c"),.39,.29)
		rim.rod(Vector3.ZERO,Vector3.UP*.097,.364,.364,16)
		rim.paint(Color("adb8bc"),.31,.65)
		for j in 4:
			var bolt:=Vector3(cos(j*PI*.5),0.,sin(j*PI*.5))*.449
			rim.rod(bolt+Vector3.UP*.032,bolt+Vector3.UP*.073,.032,-1.,6)
		beacon_shell=rim.mesh()
		beacon_paint=Works.lit([],{"wear":.48,"grime":.24})
		beacon_lens=Geo.cyl(.324,.04,16,.319)
	var bezels:=[]
	var lenses:=[]
	for k in 20:
		var a := TAU * k / 20.0
		var center:=Vector3(cos(a),0.,sin(a))*29.
		bezels.append(Transform3D(Basis.IDENTITY,center))
		var lens:=center+Vector3.UP*.103
		if ours:
			var bm := Mats.std(Color(.3,.3,.3),.3,0.,Color(1.,.8,.5),4.)
			pad_mats.append([bm,4.])
			Kit.mi(p,beacon_lens,bm,lens,Vector3.ZERO,Vector3.ONE,false)
		else:
			lenses.append(Transform3D(Basis.IDENTITY,lens))
	Kit.multi(p,beacon_shell,beacon_paint,bezels,false)
	if not ours:Kit.multi(p,beacon_lens,Mats.std(Color(.3,.3,.3),.3,0.,Color(1.,.8,.5),4.),lenses,false)
	# number painted on the plate, and a hologram of it floating high above
	# The long plate carries four worn shoulder stencils clear of the jets.
	if not ours:
		var num := Kit.label(p, label, Vector3(0, 0.05, 0), 2600, Color(0.95, 0.8, 0.3), 0.0, Vector3(-90, 0, 0))
		num.modulate.a = 0.7
	var hl := Kit.label(p, label, Vector3(0, 42, 0), 3390, Color(0.4, 0.84, 1.0) if not ours else Color(1.0, 0.72, 0.3), 1.15,Vector3.ZERO,null,"marker")
	if ours: pad_number = hl
	hl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; hl.outline_size = 0; hl.no_depth_test = false
	hl.modulate.a=.78 if ours else .24
	# two floods per pad from the ceiling; ours cast shadows
	for s in [-1.0, 1.0]:
		# Coordinates belong to this pad, which is nested under the rotated relay.
		var sp := SpotLight3D.new()
		var mount := Vector3(s * (39.0 if ours else 20.0), HALL_Y1 - c.y - 8.0, s * 32.0)
		sp.transform = Transform3D(Basis.looking_at(-mount), mount)
		sp.spot_range = 182.0
		sp.spot_angle = 25.0
		sp.spot_attenuation = 0.58
		sp.spot_angle_attenuation = 1.5
		sp.light_energy = 3.0
		sp.light_specular = 0.36
		sp.light_color = Color(0.78, 0.88, 1.0)
		sp.light_volumetric_fog_energy = 0.16
		sp.shadow_enabled = ours
		sp.shadow_caster_mask = Vessel.OUTSIDE_MASK
		if ours:
			# Two different ceiling wells, with the neutral key towards the
			# nose and a narrower tungsten beam across the aft machinery.
			var fore: bool = s < 0.
			sp.name = "ForeFlood" if fore else "AftFlood"
			mount = Vector3(35. if fore else 123., HALL_Y1-4., 355. if fore else 475.) - c
			var target := Vector3(-5.,5.,-16.) if fore else Vector3(5.,5.,14.)
			sp.transform = Transform3D(Basis.looking_at(target-mount),mount)
			sp.spot_angle = 21. if fore else 19.
			sp.spot_angle_attenuation = 1.03
			sp.light_color = Color("c4deff") if fore else Color("ffcb96")
			sp.light_energy = 13.0 if fore else 10.4
			sp.light_specular = .37 if fore else .29
			sp.shadow_bias = .024
			sp.shadow_normal_bias = .69
			bay_lights.append(sp)
			# Limit suspended dust to the lit air under each truss. Stop
			# above the hull so the cabin and the painted deck stay clear.
			var cone := FogVolume.new()
			var dust := FogMaterial.new()
			dust.density = .00215
			dust.albedo = Color(.79,.85,.94)
			dust.edge_fade = .72
			cone.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
			cone.size = Vector3(46.,46.,94.)
			cone.transform = sp.transform.translated_local(Vector3(0.,0.,-55.))
			cone.material = dust
			cone.add_to_group(&"relay_high_fog")
			p.add_child(cone)
			sp.light_volumetric_fog_energy = .42
		p.add_child(sp)
	if ours:
		landing_plate = plate
		plate.set_shader_parameter("long_berth", true)
		_berth_edges(p,frame)
		Berth.arrestors(p)
		clamps = Refit.clamps(p)
		pad_light = OmniLight3D.new(); pad_light.position = Vector3(0, 2.0, 0); pad_light.omni_range = 34.0; pad_light.light_energy = 0.6
		pad_light.light_color = Color(1.0, 0.8, 0.5); pad_light.shadow_enabled = false; pad_light.light_specular = 0.1
		p.add_child(pad_light)

func _tunnel(dk: Node3D, H: Material, D: Material, LINER: Material, CYAN: Material, AMB: Material) -> void:
	var tz := (HALL_Z1 + PORTAL_Z) * 0.5; var tl := PORTAL_Z - HALL_Z1
	var ox := TUN_HX + WALL_T; var oy := TUN_HY + WALL_T
	var shell := preload("res://scripts/relay_occlusion.gd").new()
	shell.wall(dk, Vector3(ox * 2, WALL_T, tl), H, Vector3(0, TUN_CY - TUN_HY - WALL_T * 0.5, tz), 0.4)
	shell.wall(dk, Vector3(ox * 2, WALL_T, tl), H, Vector3(0, TUN_CY + TUN_HY + WALL_T * 0.5, tz), 0.4)
	for s in [-1.0, 1.0]:
		shell.wall(dk, Vector3(WALL_T, TUN_HY * 2, tl), H, Vector3(s * (TUN_HX + WALL_T * 0.5), TUN_CY, tz), 0.4)
		Kit.box(dk, Vector3(0.5, TUN_HY * 2, tl), LINER, Vector3(s * (TUN_HX - 0.25), TUN_CY, tz), Vector3.ZERO, 0.05)
	Kit.box(dk, Vector3(TUN_HX * 2, 0.5, tl), LINER, Vector3(0, TUN_CY + TUN_HY - 0.25, tz), Vector3.ZERO, 0.05)
	Kit.box(dk, Vector3(TUN_HX * 2, 0.5, tl), D, Vector3(0, TUN_CY - TUN_HY + 0.25, tz), Vector3.ZERO, 0.05)
	shell.install(dk)
	# light frames every 12 m: a structural rib with a lit inner edge; they chase inward (tick)
	var n := int(tl / 12.0)
	for i in n:
		var z := PORTAL_Z - 8.0 - i * 12.0
		for e in [[Vector3(TUN_HX * 2, 2.2, 2.4), Vector3(0, TUN_CY + TUN_HY - 1.1, z)], [Vector3(TUN_HX * 2, 2.2, 2.4), Vector3(0, TUN_CY - TUN_HY + 1.1, z)],
				[Vector3(2.2, TUN_HY * 2, 2.4), Vector3(-TUN_HX + 1.1, TUN_CY, z)], [Vector3(2.2, TUN_HY * 2, 2.4), Vector3(TUN_HX - 1.1, TUN_CY, z)]]:
			Kit.box(dk, e[0], D, e[1], Vector3.ZERO, 0.2)
		var fm := Mats.std(Color(0.15, 0.3, 0.35), 0.3, 0.0, Color(0.55, 0.9, 1.0), 4.0)
		var ins := 2.3
		# Every third frame is lit all round. Between them only a mark low on each wall carries the chase, so the
		# eye gets a rhythm to judge speed by instead of a cage of light.
		var bars := [[Vector3(TUN_HX * 2 - 2 * ins, 0.35, 0.6), Vector3(0, TUN_CY + TUN_HY - ins, z)], [Vector3(TUN_HX * 2 - 2 * ins, 0.35, 0.6), Vector3(0, TUN_CY - TUN_HY + ins, z)],
				[Vector3(0.35, TUN_HY * 2 - 2 * ins, 0.6), Vector3(-TUN_HX + ins, TUN_CY, z)], [Vector3(0.35, TUN_HY * 2 - 2 * ins, 0.6), Vector3(TUN_HX - ins, TUN_CY, z)]]
		if i % 3 != 1: bars = [[Vector3(0.35, 7.0, 0.6), Vector3(-TUN_HX + ins, TUN_CY - 21.0, z)], [Vector3(0.35, 7.0, 0.6), Vector3(TUN_HX - ins, TUN_CY - 21.0, z)]]
		for e in bars: Kit.box(dk, e[0], fm, e[1], Vector3.ZERO, 0.02, false)
		tun_frames.append([fm, i])
	# lane strips on the tunnel floor and ceiling, and light
	for s in [-1.0, 1.0]:
		Kit.box(dk, Vector3(1.0, 0.1, tl - 4.0), AMB, Vector3(s * 18.0, TUN_CY - TUN_HY + 0.55, tz), Vector3.ZERO, 0.02, false)
		Kit.box(dk, Vector3(1.6, 0.1, tl - 4.0), CYAN, Vector3(s * 30.0, TUN_CY + TUN_HY - 0.55, tz), Vector3.ZERO, 0.02, false)
	for i in 5:
		# cold by the port, warm by the hall: you can tell which way you are going from the colour of the walls
		Kit.omni(dk, Vector3(0, TUN_CY + TUN_HY - 9.0, HALL_Z1 + 20.0 + i * 42.0), Color(1.0, 0.80, 0.58).lerp(Color(0.52, 0.80, 1.0), i / 4.0), 3.1, 78.0, false)

func _portal(dk: Node3D, H: Material, D: Material, AMB: Material) -> void:
	# a stepped, flared frame: three rectangular collars, each larger and further out, like a lens hood
	for st in 3:
		var gx := TUN_HX + WALL_T + st * 12.0; var gy := TUN_HY + WALL_T + st * 9.0; var t := 12.0
		var z := PORTAL_Z - 18.0 + st * 7.0
		var d := 20.0 - st * 4.0
		Kit.solid(dk, Vector3(gx * 2 + 2 * t, t, d), H if st != 1 else D, Vector3(0, TUN_CY + gy + t * 0.5, z), Vector3.ZERO, 0.6)
		Kit.solid(dk, Vector3(gx * 2 + 2 * t, t, d), H if st != 1 else D, Vector3(0, TUN_CY - gy - t * 0.5, z), Vector3.ZERO, 0.6)
		for s in [-1.0, 1.0]:
			Kit.solid(dk, Vector3(t, gy * 2, d), H if st != 1 else D, Vector3(s * (gx + t * 0.5), TUN_CY, z), Vector3.ZERO, 0.6)
	# lane light on the funnel (relay_exterior.gd): green on the inbound side, red on the outbound
	for sd in [-1.0, 1.0]:
		var wash := Kit.omni(dk, Vector3(sd * (TUN_HX + 44.0), TUN_CY, PORTAL_Z + 84.0), Color(0.3, 1.0, 0.5) if sd > 0 else Color(1.0, 0.25, 0.16), 2.6, 120.0, false)
		wash.light_specular = 0.35
	# containment field across the opening
	field_mat = ShaderMaterial.new(); field_mat.shader = load("res://shaders/forcefield.gdshader")
	field_mat.set_shader_parameter("half_size", Vector2(TUN_HX, TUN_HY))
	field_mat.set_shader_parameter("crossing_fade_m", 92.)
	var qm := QuadMesh.new(); qm.size = Vector2(TUN_HX * 2, TUN_HY * 2)
	field = Kit.mi(dk, qm, field_mat, Vector3(0, TUN_CY, PORTAL_Z - 2.0), Vector3.ZERO, Vector3.ONE, false)
	var fl := Kit.omni(dk, Vector3(0, TUN_CY, PORTAL_Z - 6.0), Color(0.4, 0.7, 1.0), 2.0, 60.0, false)
	fl.light_specular = 0.2

## The field flashes and ripples where a ship crosses it.
func field_hit(world: Vector3) -> void:
	if not field: return
	var lp := field.to_local(world)
	field_mat.set_shader_parameter("hit_pos", Vector2(lp.x, lp.y))
	field_mat.set_shader_parameter("hit_age", 0.0)
	set_meta("field_age", 0.0)

func _hall_exterior(dk: Node3D, H: Material, D: Material, rng: RandomNumberGenerator) -> void:
	var WB := Mats.std(Color(0.1, 0.2, 0.35), 0.3, 0.0, Color(0.42, 0.72, 1.0), 5.0)
	var hz := (HALL_Z0 + HALL_Z1) * 0.5; var L := HALL_Z1 - HALL_Z0
	var ox := HALL_X + WALL_T; var oy0 := HALL_Y0 - WALL_T; var oy1 := HALL_Y1 + WALL_T
	# ribs over the top and down the sides, window bands, beacons on the corners
	for i in 12:
		var z := HALL_Z0 + 10.0 + i * (L - 20.0) / 11.0
		Kit.box(dk, Vector3(ox * 2 + 6.0, 4.0, 5.0), H, Vector3(0, oy1 + 2.0, z), Vector3.ZERO, 0.3)
		for s in [-1.0, 1.0]:
			Kit.box(dk, Vector3(4.0, oy1 - oy0, 5.0), H, Vector3(s * (ox + 2.0), (oy0 + oy1) * 0.5, z), Vector3.ZERO, 0.3)
	for s in [-1.0, 1.0]:
		for yb in [-185.0, -160.0, -120.0, -95.0]:
			Kit.box(dk, Vector3(0.6, 2.2, L - 30.0), WB, Vector3(s * (ox + 0.3), yb, hz), Vector3.ZERO, 0.02, false)
		Kit.label(dk, "DOCK 3", Vector3(s * (ox + 4.2), -140.0, hz), 9000, Color(0.85, 0.86, 0.88), 1.0, Vector3(0, 90.0 * s, 0)).shaded = true
		for z in [HALL_Z0, HALL_Z1]:
			for y in [oy0, oy1]:
				navs.append(Kit.beacon(dk, Vector3(s * (ox + 3.0), y, z), Color(1.0, 0.25, 0.2) if s < 0 else Color(0.3, 1.0, 0.4), 2.5, 30.0))
	# greebles on the roof
	var gx: Array = []
	for k in 160:
		var sc := Vector3(rng.randf_range(4, 18), rng.randf_range(1.5, 7), rng.randf_range(4, 16))
		var gp := Vector3(rng.randf_range(-ox + 8, ox - 8), oy1 + sc.y * 0.5, rng.randf_range(HALL_Z0 + 10, HALL_Z1 - 10))
		if absf(gp.x) < OBS_HALF.x + 14.0 and absf(gp.z - OBS_C.z) < OBS_HALF.z + 14.0: continue
		gx.append(Transform3D(Basis().scaled(sc), gp))
	Kit.multi(dk, Kit.unit_box(), D, gx)

## Our own chapter's sun(s), found once the chapter has made them (never the title screen's, which gets freed).
func _find_suns() -> void:
	sun_scanned = true
	var host: Node = get_parent()
	while host and not host.has_method("make_sun"): host = host.get_parent()
	var scope: Node = host if host else get_tree().root
	for l in scope.find_children("*", "DirectionalLight3D", true, false):
		if (l as Node).is_queued_for_deletion(): continue
		if is_ancestor_of(l): continue          # the city's own area lights are not suns
		if not (l as DirectionalLight3D).shadow_enabled: continue   # Relay mood controls planetshine at the portal.
		sun_lights.append(l); sun_e.append((l as DirectionalLight3D).light_energy)
