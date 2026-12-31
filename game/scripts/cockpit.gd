class_name Cockpit
extends Node3D
## Courier flight deck v2, built around the pilot's eye at the origin (looking -Z).
## Wide windscreen in a heavy chamfered frame with warm strip lights; glare shield; an ultra-wide
## primary flight display (attitude, speed, throttle) in a deep bezel; three chunky key blocks
## with a lit rotary selector; angled side display pods; modular warm-grey side consoles with vents,
## screws and stencils; crew seats at the edges; thermos on the shelf; working stick and throttle.

var data := {"keys_status": ["SYS", "SHLD", "DMG", "LOG"], "keys_scanner": ["RNG", "TGT", "FILT", "IFF"], "keys_nav": ["DOCK", "WPT", "JUMP", "MAP"], "keys_comms": ["CH", "MUTE", "HAIL", "LOG"], "keys_power": ["ENG", "SYS", "WPN", "JMP"]}
var stick: Node3D
var throttle_lever: Node3D
var blinkers: Array = []
var _lamp_index:=0
var _fittings:={}
var _lenses:={}
var _button: ArrayMesh
var _cap: ArrayMesh
var _keywell: ArrayMesh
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
const FlightDisplays = preload("res://scripts/flight_displays.gd")
var projections := preload("res://scripts/flight_projection.gd").new()
func _ready():
	_cache_screens.call_deferred()

func _cache_screens():
	panels.assign(find_children("*","SubViewport",true,false))

func _process(_delta:float):
	var camera:=get_viewport().get_camera_3d()
	if not camera:return
	var eye:=to_local(camera.global_position)
	var d2:=eye.length_squared()
	var show:=d2<48.*48. if visible else d2<42.*42.
	if not with_frame:
		# The Kestrel's opaque exterior encloses the flight deck. Leave a
		# sightline down the open passage, but skip all five displays from
		# underneath the ship and along the adjacent service lane.
		show=show and eye.y> -1.48 and eye.y<6.4 and absf(eye.x)<9.1 and eye.z> -14.2
	if visible!=show:visible=show
	# The screen bank lies just forward of the seat. A crew member facing
	# the exit can keep the seat and its shadows without drawing five LCDs.
	var offset:=to_global(Vector3(0,-.18,-.95))-camera.global_position
	var live:=show and camera.global_basis.z.dot(offset)<1.55
	if screens_on==live or panels.is_empty():return
	screens_on=live
	for vp in panels:
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_DISABLED
		(vp.get_child(0) as Mfd).refresh=live

func build(f: Font) -> void:
	font = f
	rng.seed = 77
	M.panel = Mats.sm("interior", {"kind": 1, "col": Color("34444e"), "rough": .50, "wear": .16, "dust": .09})
	M.panel_lt = Mats.sm("interior", {"kind": 1, "col": Color("7f8989"), "rough": .41, "wear": .13, "dust": .12})
	M.dark = Mats.sm("interior", {"kind": 0, "col": Color("12191d"), "rough": .86, "dust": .03})
	M.recess = Mats.sm("interior", {"kind": 1, "col": Color("151f28"), "rough": .44, "wear": .19, "dust": .05})
	M.brushed = Mats.sm("interior", {"kind": 2, "col2": Color(0.68, 0.69, 0.7), "rough": 0.37})
	M.leather = Mats.sm("interior", {"kind": 9, "col": Color("703e25"), "pad": Vector2(.25,.4), "rough": .545, "dust": .03})
	# All four cuts share the same grain scans, with seams set in metres.
	for cut in [["head_pad",.17,.11],["wrist_pad",.055,.1625],["seat_pad",.2325,.201]]:
		var cover := M.leather.duplicate() as ShaderMaterial
		cover.set_shader_parameter("pad",Vector2(cut[1],cut[2]))
		cover.set_shader_parameter("pan",cut[0]=="seat_pad")
		M[cut[0]] = cover
	M.leather_dk = Mats.sm("interior", {"kind": 6, "col": Color("281d17"), "rough": .50, "dust": 0.05})
	M.gloss = Mats.std(Color(0.012, 0.013, 0.015), 0.22, 0.0)
	M.gloss.clearcoat_enabled = true; M.gloss.clearcoat = 0.4; M.gloss.clearcoat_roughness = 0.2
	M.rubber = Mats.sm("interior", {"kind":0,"col":Color(.038,.04,.043),"rough":.83,"dust":.12})
	M.titanium = Mats.sm("interior", {"kind": 2, "col2": Color("c8b196"), "rough": .285, "dust": 0.09})
	M.enamel = Mats.sm("interior", {"kind": 1, "col": Color(0.69,0.72,0.73), "rough": 0.435, "wear": 0.13})
	M.fascia = Mats.sm("interior", {"kind": 1, "col": Color("111e29"), "rough": .465, "wear": .12, "dust": .05})
	M.tick = Mats.std(Color(0.28,0.38,0.46),0.43,0.24,Color(0.47,0.75,0.88),0.8)
	M.key = Mats.sm("interior", {"kind":0,"col":Color("242d34"),"rough":.445,"dust":.05})
	for part in [M.key,M.rubber,M.dark]:
		part.set_shader_parameter("mill_stock",preload("res://assets/finishes/relay_2.png"))
	for part in [M.brushed,M.titanium]:
		part.set_shader_parameter("mill_stock",preload("res://assets/finishes/relay_3.png"))
	for part in [M.enamel,M.panel,M.panel_lt,M.fascia,M.recess]:
		part.set_shader_parameter("mill_stock",preload("res://assets/finishes/relay_0.png"))
	M.warm = Mats.std(Color(0.5, 0.35, 0.2), 0.3, 0.0, Color(1.0, 0.74, 0.42), 5.0)
	M.white = Mats.std(Color(0.6, 0.65, 0.7), 0.3, 0.0, Color(0.85, 0.92, 1.0), 4.0)
	M.amber = Mats.std(Color(0.3, 0.15, 0.03), 0.4, 0.0, Color(1.0, 0.55, 0.12), 4.0)
	M.blue = Mats.std(Color(0.05, 0.15, 0.25), 0.4, 0.0, Color(0.35, 0.8, 1.0), 4.0)
	M.green = Mats.std(Color(0.05, 0.2, 0.08), 0.4, 0.0, Color(0.3, 1.0, 0.45), 3.0)
	M.red = Mats.std(Color(0.25, 0.03, 0.02), 0.4, 0.0, Color(1.0, 0.18, 0.1), 3.0)
	M.hazard = Mats.sm("hull", {"base_col": Color(0.75, 0.55, 0.1), "alt_col": Color(0.75, 0.55, 0.1), "accent_col": Color(0.75, 0.55, 0.1), "accent": 1.0, "hazard": 1.0, "scale": 8.0, "grime": 0.5, "wear": 0.6, "metal": 0.2, "rough": 0.55, "groove": 0.0})
	for slot in ["panel","panel_lt","fascia","enamel","dark","recess","key","titanium","brushed"]:
		M[slot].set_shader_parameter("flight_trim",true)
	# Cutting diameter is local to each mesh, shared by every instance.
	M.recess.set_shader_parameter("milled", true)
	M.key.set_shader_parameter("keycap", true)
	M.screw = M.brushed.duplicate()
	M.screw.set_shader_parameter("turned_radius", .0045)
	M.bezel_screw = M.titanium.duplicate()
	M.bezel_screw.set_shader_parameter("turned_radius", .007)
	M.selector = M.titanium.duplicate()
	M.selector.set_shader_parameter("turned_radius", .012)
	if with_frame: _frame()
	_dash()
	_side_pods()
	_consoles()
	_seats()
	_props()
	for shape in _fittings:
		for paint in _fittings[shape]:
			Kit.multi(self,shape,paint,_fittings[shape][paint])
	_fittings.clear()
	_lenses.clear()
	_lights()
	if not with_frame:
		preload("res://scripts/kestrel_helm.gd").install(self)
	_batch_fittings()
	add_child(projections)
	projections.build()
	projections.hide()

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
# Combine the screws, button caps and fixed indicators in cockpit space.
# Stick, throttle, selector and flashing lights retain their own transforms.
func _fitting(parent:Node3D, shape:Mesh, paint:Material, pos:Vector3, turn:=Basis.IDENTITY):
	var at:=Transform3D(turn,pos)
	var mount:=parent
	while mount!=self:
		at=mount.transform*at
		mount=mount.get_parent() as Node3D
	if not _fittings.has(shape):_fittings[shape]={}
	if not _fittings[shape].has(paint):_fittings[shape][paint]=[]
	_fittings[shape][paint].append(at)

# Identical keys keep sharing one material in their original MultiMesh.
# The selector ring and the stick use the round fittings' own finish.
func _lens(mat: Material, extent: Vector3) -> Material:
	var lamp := mat as StandardMaterial3D
	if not lamp or not lamp.emission_enabled: return mat
	if not _lenses.has(mat): _lenses[mat] = {}
	if not _lenses[mat].has(extent):
		_lenses[mat][extent] = Mats.sm("relay_luminaire", {
			"extent":extent, "tint":lamp.emission, "power":lamp.emission_energy_multiplier})
	return _lenses[mat][extent]

func _bp(parent: Node3D, w: float, h: float, d: float, mat: Material, pos: Vector3, rot := Vector3.ZERO, r := 0.012, bevel := 0.006) -> MeshInstance3D:
	return Kit.mi(parent, Geo.bprism(Geo.rrect(w, h, minf(r, minf(w, h) * 0.45)), d, bevel), _lens(mat,Vector3(w,h,d)), pos, rot)

# Front-facing receivers only. Local coordinates survive cockpit motion and
# keep moving controls, lamps and lettering independent of the shaded plate.
const CONTACT_SIZE := Vector2(1024,2048)
const CONTACT_TILES := {
	"DialPlate":Rect2i(0,0,1024,384),
	"SwitchPlate":Rect2i(0,384,1024,384),
	"SwitchSurround":Rect2i(0,768,1024,448),
	"SidePanel":Rect2i(0,1216,704,448),
	"SelectorSeat":Rect2i(704,1216,320,320),
	"DisplayFrame":Rect2i(0,1664,1024,384),
	"ScreenKeys":Rect2i(704,1536,128,128),
	"ScreenRail":Rect2i(832,1536,192,128)
}

static func contact_bounds(part:MeshInstance3D) -> Rect2:
	var span := part.get_aabb().size
	var size := Vector2(span.x,span.z if part.name==&"SelectorSeat" else span.y)
	return Rect2(-size*.5,size).grow(.006)

func _receiver(part:MeshInstance3D, slot:String):
	part.name = slot
	# Shader variants share all original texture resources. Reuse the same
	# material when port and starboard controls have the same footprint.
	if not M.has(slot):
		var finish := part.material_override.duplicate() as ShaderMaterial
		var tile:Rect2i = CONTACT_TILES[slot]
		var rect := contact_bounds(part)
		var scale_uv := Vector2(tile.size)/CONTACT_SIZE/rect.size
		var start := Vector2(tile.position)/CONTACT_SIZE-rect.position*scale_uv
		finish.set_shader_parameter("fitting_uv", Vector4(start.x,start.y,scale_uv.x,scale_uv.y))
		finish.set_shader_parameter("fitting_ao",preload("res://assets/models/helm_ao.res"))
		M[slot] = finish
	part.material_override = M[slot]

## A machined module: chamfered body, inset darker face plate, corner screws, optional vent slats.
func _module(parent: Node3D, w: float, h: float, d: float, pos: Vector3, rot := Vector3.ZERO, vents := 0, mat: Material = null, receiver := "") -> Node3D:
	var n := Node3D.new(); n.position = pos; n.rotation_degrees = rot; parent.add_child(n)
	var shell := _bp(n, w, h, d, mat if mat else M.panel, Vector3.ZERO, Vector3.ZERO, 0.015, 0.007)
	var face := _bp(n, w - 0.03, h - 0.03, 0.006, M.recess, Vector3(0, 0, d * 0.5 + 0.001), Vector3.ZERO, 0.01, 0.002)
	if not receiver.is_empty():
		_receiver(face,receiver)
		if receiver in ["SwitchPlate","DialPlate"]: _receiver(shell,"SwitchSurround")
	var scr := Geo.cyl(0.0045, 0.004, 8)
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_fitting(n,scr,M.screw,Vector3(c.x*(w*.5-.009),c.y*(h*.5-.009),d*.5+.002),Basis(Vector3.RIGHT,PI*.5))
	if vents > 0:
		var vx := []
		for k in vents:
			vx.append(Transform3D(Basis().scaled(Vector3(w * 0.55, 0.004, 0.006)), Vector3(0, -h * 0.25 + k * 0.011, d * 0.5 + 0.005)))
		Kit.multi(n, Kit.unit_box(), M.dark, vx, false)
	return n

func _strip(parent: Node3D, a: Vector3, b: Vector3, mat: Material, w := 0.012) -> void:
	Kit.beam(parent, a, b, w, w * 0.5, _lens(mat,Vector3(w,w*.5,a.distance_to(b))), Vector3.UP, 0.002)

func _label(parent: Node3D, text: String, pos: Vector3, rot := Vector3.ZERO, size := 26, col := Color(0.85, 0.84, 0.8)) -> void:
	var l := Kit.label(parent, text, pos, size, col, 1.0, rot, font)
	l.pixel_size = 0.0004; l.shaded = true
	if text.begins_with("K E S T R E L"): l.name = "FleetPlate"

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
		Kit.mi(self, Geo.tube(PackedVector3Array([a + Vector3(side * 0.13, 0.1, 0.08), a.lerp(b, 0.5) + Vector3(side * 0.16, 0, 0.1), b + Vector3(side * 0.13, -0.08, 0.12)]), 0.01, 8), Mats.std(Color(0.5, 0.18, 0.06), 0.6))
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
	_receiver(_bp(face, 1.08, 0.38, 0.06, M.fascia, Vector3(0, 0, -0.02), Vector3.ZERO, 0.03, 0.012),"DisplayFrame")
	_bp(face, 1.018, 0.327, 0.014, M.titanium, Vector3(0,0,0.014),Vector3.ZERO,0.017,0.003)
	_bp(face, 1.0, 0.31, 0.03, M.gloss, Vector3(0, 0, 0.012), Vector3.ZERO, 0.012, 0.004)
	Mfd.make(face, "main", Vector2(0.96, 0.28), Vector2i(1600, 466), font, Vector3(0, 0, 0.03), Vector3.ZERO, data, FlightDisplays.new())
	for x in [-0.53, 0.53]:
		_receiver(_bp(face, 0.045,0.277,0.055,M.enamel, Vector3(x,0,0.005),Vector3.ZERO,0.015,0.005),"ScreenRail")
		for y in [-0.103,0.103]:
			Kit.cyl(face,0.007,0.006,M.bezel_screw,Vector3(x,y,0.035),Vector3(90,0,0),8)
		var strip := _module(face,0.115,0.181,0.052,Vector3(signf(x)*0.617,0.014,-0.006),Vector3.ZERO,0,M.fascia,"ScreenKeys")
		for j in 3:
			_bp(strip,0.074,0.033,0.018,M.key,Vector3(0,0.05-j*0.05,0.033),Vector3.ZERO,0.006,0.003)
			_bp(strip,0.028,0.004,0.004,M.tick if j<2 else M.amber,Vector3(0,0.05-j*0.05,0.043),Vector3.ZERO,0.001,0.001)
	# three chunky key blocks under the display, centre one with a lit rotary selector
	for i in 3:
		var x := (i - 1) * 0.34
		var blk := _module(self, 0.32, 0.144, 0.09, Vector3(x, -0.656, -0.767), Vector3(-55, 0, 0), 0, M.fascia, "DialPlate" if i==1 else "SwitchPlate")
		if i == 1:
			_receiver(Kit.mi(blk, Geo.cyl(0.038, 0.02, 32), M.brushed, Vector3(0, 0, 0.05), Vector3(90, 0, 0)),"SelectorSeat")
			Kit.mi(blk, Geo.cyl(0.028, 0.03, 24), M.dark, Vector3(0, 0, 0.06), Vector3(90, 0, 0))
			Kit.mi(blk, Geo.torus(0.039, 0.002, 48, 6), M.tick, Vector3(0, 0, 0.061), Vector3(90, 0, 0))
			dial_pointer = Node3D.new()
			blk.add_child(dial_pointer)
			Kit.box(dial_pointer, Vector3(0.003,0.019,0.004),M.amber,Vector3(0,0.015,0.076),Vector3.ZERO,0.001)
			Kit.cyl(dial_pointer,.012,.003,M.selector,Vector3(0,0,.076),Vector3(90,0,0),20)
			for j in 28:
				var b:=Basis(Vector3.BACK,j*TAU/28.)
				_fitting(blk,Kit.unit_box(),M.rubber,b*Vector3(0,.028,.067),b.scaled_local(Vector3(.002,.002,.013)))
			for j in 11:
				var a := lerpf(-2.2,2.2,j*0.1)
				_fitting(blk,Kit.unit_box(),M.tick,Vector3(sin(a)*.048,cos(a)*.048,.052),Basis(Vector3.BACK,-a).scaled_local(Vector3(.002,.008 if j%5==0 else .004,.002)))
			for s in [-1.0, 1.0]: _keys(blk, Vector3(s * 0.095, 0, 0.05), 1, 2, [M.amber, M.white],["REV   IDL" if s<0 else "SET   MAX"])
		else:
			var keys:=["SYS   THM   AUX   ENG   APU","BUS   PWR   GEN   BAT   CUT"] if i==0 else ["NAV   CRS   ALT   RTE   WPT","MAP   ZIN   OUT   CLR   ENT"]
			_keys(blk, Vector3(0, 0.005, 0.05), 2, 5, [M.tick, M.key, M.tick, M.key, M.amber],keys)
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

func _keys(parent: Node3D, c: Vector3, rows: int, cols: int, lit: Array, legends:Array) -> void:
	if not _button:
		_button=Geo.bprism(Geo.rrect(.032,.026,.004),.014,.003)
		_cap=Geo.bprism(Geo.rrect(.018,.006,.002),.003,.0005)
		_keywell=Geo.bprism(Geo.rrect(.037,.031,.005),.008,.002)
		Ui.init()
	for r in rows:
		# Three characters and three spaces per key. Single text draw per row.
		var label:=Kit.label(parent,legends[r],c+Vector3(0,((rows-1)*.5-r)*.034-.004,.0076),40,Color("c6d7d7"),1.,Vector3.ZERO,Ui.mono)
		label.pixel_size=.04/Ui.mono.get_string_size("000000",HORIZONTAL_ALIGNMENT_LEFT,-1,40).x
		label.visibility_range_end=3.2
		label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in cols:
			var p := c + Vector3((k - (cols - 1) * 0.5) * 0.04, ((rows - 1) * 0.5 - r) * 0.034, 0)
			_fitting(parent,_keywell,M.rubber,p-Vector3.BACK*.002)
			_fitting(parent,_button,M.key,p)
			var mat := _lens(lit[(r * cols + k) % lit.size()],Vector3(.018,.006,.003))
			var cap_pos:=p+Vector3(0,.005,.008)
			if mat!=M.key and _lamp_index%5==0:
				blinkers.append(Kit.mi(parent,_cap,mat,cap_pos))
			else:
				_fitting(parent,_cap,mat,cap_pos)
			if mat!=M.key:_lamp_index+=1

# ------------------------------------------------------------------ side display pods
func _side_pods() -> void:
	for side in [-1.0, 1.0]:
		var pod := Node3D.new(); pod.position = Vector3(side * 0.86, -0.47, -0.7); pod.rotation_degrees = Vector3(-26, -side * 38.0, 0); add_child(pod)
		_receiver(_bp(pod, 0.5, 0.32, 0.1, M.panel, Vector3(0, 0, -0.04), Vector3.ZERO, 0.025, 0.012),"SidePanel")
		_bp(pod, 0.44, 0.26, 0.02, M.gloss, Vector3(0, 0.015, 0.016), Vector3.ZERO, 0.01, 0.004)
		# Allow the bonded cover to clear the black backing even after the
		# carrier's large world transform rounds the two panel origins.
		Mfd.make(pod, "planet" if side < 0 else "graph", Vector2(0.42, 0.24), Vector2i(700, 400), font, Vector3(0, 0.015, 0.0295), Vector3.ZERO, data, FlightDisplays.new())
		_keys(pod, Vector3(0, -0.135, 0.015), 1, 5, [M.key, M.white, M.key, M.amber, M.key],["HUD   MFD   DIM   BRT   TST"])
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
		# Separate the screen, full stick travel, key rows and wrist rest.
		var sm := _module(top, 0.24, 0.16, 0.03, Vector3(0, 0.349, 0.012))
		Mfd.make(sm, "power" if side < 0 else "comms", Vector2(0.2, 0.12), Vector2i(400, 240), font, Vector3(0, 0, 0.0235), Vector3.ZERO, data)
		_keys(top, Vector3(0, -0.02, 0.012), 2, 5, [M.key, M.green, M.key, M.amber],["CH1   CH2   CH3   CH4   SEL","TX1   TX2   PTT   MIC   VOL"] if side>0 else ["AUX   AC1   AC2   GEN   BUS","PMP   PWR   FWD   AFT   CUT"])
		_bp(n, 0.11, 0.325, 0.07, M.wrist_pad, Vector3(-side * 0.095, 0.09, 0.242), Vector3(-90, 0, 0), 0.03, 0.015)
	var tq := Node3D.new(); tq.position = Vector3(-0.62, -0.63, -0.128); add_child(tq)
	_bp(tq, 0.1, 0.148, 0.03, M.recess, Vector3.ZERO, Vector3(-90, 0, 0))
	throttle_lever = Node3D.new(); tq.add_child(throttle_lever)
	Kit.cyl(throttle_lever, 0.008, 0.12, M.brushed, Vector3(0, 0.06, 0))
	_bp(throttle_lever, 0.05, 0.08, 0.06, M.leather_dk, Vector3(0, 0.13, 0), Vector3(0, 90, 0), 0.02, 0.01)
	Kit.box(throttle_lever, Vector3(0.012, 0.012, 0.012), M.red, Vector3(0.022, 0.15, -0.01), Vector3.ZERO, 0.003)
	var lever:=preload("res://scripts/relay_forge.gd").new()
	lever.paint(Color("a0aeae"),.28,.71)
	lever.rod(Vector3(-.033,.13,0),Vector3(.033,.13,0),.019,-1.,20)
	lever.paint(Color("1c2426"),.7,.1)
	for i in 5:
		lever.bevel(Vector3(0,.098+.011*i,.024),Vector3(.045,.005,.005))
	lever.paint(Color("f59a49"),.32,.19,.51)
	lever.box(Vector3(0,.171,0),Vector3(.039,.003,.008))
	# A fork terminates at the pivot on both sides of the throttle.
	for side: float in [-1.,1.]:
		lever.paint(Color("28323a"),.39,.42)
		lever.bevel(Vector3(.012*side,.067,0),Vector3(.009,.086,.019))
		lever.paint(Color("bb915c"),.35,.68)
		lever.bevel(Vector3(.012*side,.067,.01),Vector3(.003,.06,.003))
		lever.rod(Vector3(.031*side,.13,0),Vector3(.037*side,.13,0),.014,.011,16)
	lever.place(throttle_lever,"PowerGrip",Mats.sm("relay_prop"),4.).layers=4
	var sb := Node3D.new(); sb.position = Vector3(0.62, -0.63, -0.128); add_child(sb)
	Kit.mi(sb, Geo.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.055, 0.02), Vector2(0.035, 0.05), Vector2(0.016, 0.07)]), 16), M.leather_dk)
	stick = Node3D.new(); stick.position.y = 0.04; sb.add_child(stick)
	Kit.cyl(stick, 0.011, 0.12, M.brushed, Vector3(0, 0.06, 0))
	var grip := PackedVector2Array([Vector2(-0.02, 0.0), Vector2(0.022, 0.0), Vector2(0.026, 0.06), Vector2(0.018, 0.11), Vector2(-0.005, 0.125), Vector2(-0.024, 0.1), Vector2(-0.026, 0.04)])
	Kit.mi(stick, Geo.bprism(grip, 0.044, 0.01), M.dark, Vector3(0, 0.11, 0), Vector3(0, 90, 0))
	Kit.cyl(stick, 0.007, 0.012, M.red, Vector3(0.0, 0.238, -0.008))
	var hat:=preload("res://scripts/relay_forge.gd").new()
	hat.paint(Color("39434c"),.49,.2)
	hat.bevel(Vector3(0,.209,.014),Vector3(.066,.045,.054),Basis(Vector3.RIGHT,.45),.009)
	hat.paint(Color("aab4bb"),.27,.62)
	hat.rod(Vector3(-.012,.217,.031),Vector3(-.012,.224,.046),.014,-1.,12)
	hat.paint(Color("141a1e"),.58,.08)
	hat.rod(Vector3(-.012,.224,.046),Vector3(-.012,.228,.054),.012,.015,8)
	for i in 4:
		hat.box(Vector3(0,.127+.012*i,.025),Vector3(.039,.004,.006))
	hat.paint(Color("cd5017"),.4,.2)
	hat.rod(Vector3(.015,.214,.031),Vector3(.015,.219,.047),.007,-1.,12)
	hat.bevel(Vector3(0,.176,-.029),Vector3(.026,.034,.01),Basis(Vector3.RIGHT,-.33))
	hat.paint(Color("17222a"),.42,.39)
	hat.rod(Vector3(0,.029,0),Vector3(0,.077,0),.016,.018,22)
	hat.paint(Color("beb7a3"),.34,.65)
	hat.ring(Vector3(0,.072,0),Vector3.UP,.018,.002,20,6)
	hat.paint(Color("af7843"),.37,.53)
	hat.ring(Vector3(-.012,.226,.051),Vector3(0,.42,.9).normalized(),.014,.0012,20,6)
	hat.paint(Color("b4c0be"),.36,.56)
	for dir in [Vector3.RIGHT,Vector3(0,.9,-.42)]:
		hat.box(Vector3(-.012,.229,.055),Vector3(.014,.002,.002),Basis(Quaternion(Vector3.RIGHT,dir.normalized())))
	hat.place(stick,"TrimHat",Mats.sm("relay_prop"),4.).layers=4

func _seats() -> void:
	# Attach the chair and throttle bases to the moving cockpit, 1.15 m from
	# eye to floor. Its single mesh sleeps with the rest of the instrument bank.
	var frames := preload("res://scripts/relay_forge.gd").new()
	var ink := Color("152532")
	var alloy := Color("89969c")
	var ochre := Color("cd702f")
	# Flared non-reflective lips outside the active pixels. Use the existing
	# static hardware surface, leaving each SubViewport free to sleep.
	frames.at=Transform3D(Basis(Vector3.RIGHT,deg_to_rad(-24.)),Vector3(0,-.457,-.92))
	frames.paint(ink,.69,.12)
	frames.bevel(Vector3(0,.158,.026),Vector3(.994,.017,.047))
	frames.paint(alloy,.36,.64)
	for i in 13:frames.box(Vector3((i-6)*.077,.158,.051),Vector3(.029,.005,.004))
	var bolster := preload("res://scripts/kestrel_helm.gd").bolster(PackedVector2Array([
		Vector2(0.,-.38),Vector2(.034,-.379),Vector2(.069,-.358),Vector2(.078,-.342),
		Vector2(.083,-.281),Vector2(.068,-.203),Vector2(.057,-.117),Vector2(.054,-.011),
		Vector2(.06,.094),Vector2(.084,.192),Vector2(.085,.214),Vector2(.076,.239),
		Vector2(.053,.279),Vector2(.034,.304),Vector2(.017,.316),Vector2(0.,.321)]))
	for side in [-1.0, 1.0]:
		frames.at=Transform3D(Basis.from_euler(Vector3(deg_to_rad(-26.),deg_to_rad(-side*38.),0)),Vector3(.86*side,-.47,-.7))
		frames.paint(ink,.67,.13)
		frames.bevel(Vector3(0,.148,.018),Vector3(.449,.015,.059))
		preload("res://scripts/service_hardware.gd").pull(frames,Vector3(.234*side,0,.012),.213,.008)
		frames.at=Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3(side*.62,-.623,-.299))
		frames.paint(ink,.63,.11)
		frames.bevel(Vector3(0,.069,.021),Vector3(.194,.009,.021))
		for j in 2:
			frames.paint(ochre if j==0 else alloy,.4,.27)
			frames.box(Vector3((j-.5)*.083,-.069,.02),Vector3(.069,.005,.006))
		frames.at=Transform3D(Basis(Vector3.RIGHT,deg_to_rad(-93.)),Vector3(side*.332,-.254,-1.146))
		frames.paint(ink,.53,.25)
		for j in 5:frames.box(Vector3((j-2)*.068,0,.009),Vector3(.008,.076,.012))
		var s := Node3D.new(); s.position = Vector3(side * 1.05, -0.55, 0.18); s.rotation_degrees.y = side * 8.0; add_child(s)
		_bp(s, 0.5, 0.8, 0.14, M.leather, Vector3(0, 0.1, 0), Vector3(-8, 0, 0), 0.08, 0.03)
		_bp(s, 0.34, 0.22, 0.12, M.head_pad, Vector3(0, 0.62, 0.02), Vector3(-6, 0, 0), 0.06, 0.03)
		_bp(s, 0.52, 0.12, 0.2, M.panel, Vector3(0, -0.35, 0.02), Vector3.ZERO, 0.03, 0.01)
		# Seat pan, mounting carriage and the two slides under it.
		_bp(s,.465,.104,.402,M.seat_pad,Vector3(0,-.29,-.196),Vector3.ZERO,.045,.021)
		frames.at = s.transform
		frames.paint(ink,.4,.49)
		frames.bevel(Vector3(0,-.487,-.089),Vector3(.416,.155,.399))
		frames.bevel(Vector3(0,-.385,-.183),Vector3(.44,.094,.447))
		# One broad bolted shoe below the slides. The sole is exactly flush
		# with the deck at y = -1.15, including when the suspension settles.
		frames.paint(Color("394955"),.38,.54)
		frames.bevel(Vector3(0,-.576,-.063),Vector3(.517,.048,.789))
		frames.paint(alloy,.34,.59)
		frames.bevel(Vector3(0,-.509,.095),Vector3(.356,.13,.125))
		frames.paint(ochre,.36,.25)
		frames.box(Vector3(0,-.521,.16),Vector3(.218,.035,.013))
		for x in [-.16,.16]:
			frames.paint(alloy,.29,.68)
			frames.bevel(Vector3(x,-.536,-.092),Vector3(.086,.04,.672))
			frames.rod(Vector3(x,-.553,.277),Vector3(x,-.526,.277),.028,-1.,6)
			frames.rod(Vector3(x,.45,-.031),Vector3(x,.593,.02),.018)
			frames.paint(ink,.5,.38)
			frames.box(Vector3(x,-.514,.196),Vector3(.05,.024,.088))
		# Rear harness shell and the release catch above the maintenance cover.
		frames.at = s.transform * Transform3D(Basis(Vector3.RIGHT,deg_to_rad(-8.)),Vector3(0,.1,0))
		# Harness straps, edge binding and sliding buckles on the seat face.
		for side_belt in [-1.,1.]:
			var belt:=Basis(Vector3.BACK,-.116*side_belt)
			var mid:=Vector3(.119*side_belt,.017,-.073)
			frames.paint(Color("292827"),.79,.03)
			frames.box(mid,Vector3(.054,.642,.009),belt)
			frames.paint(Color("956341"),.72,.06)
			for x in [-.021,.021]:
				frames.box(mid+belt*Vector3(x,0,-.005),Vector3(.002,.626,.002),belt)
			frames.paint(alloy,.29,.64)
			frames.bevel(mid+belt*Vector3(0,.148,-.009),Vector3(.063,.042,.011),belt)
			frames.paint(ink,.57,.15)
			frames.box(mid+belt*Vector3(0,.148,-.015),Vector3(.05,.022,.003),belt)
		# Contoured bolsters taper at the waist and shoulder. Anchor the
		# harness guides in the back shell and terminate in the hinge pins.
		for hand in [-1.,1.]:
			Kit.mi(s,bolster,M.leather_dk,Vector3(0,.1,0)+Basis(Vector3.RIGHT,deg_to_rad(-8.))*Vector3(.242*hand,0,-.019),Vector3(-8,0,0))
			frames.paint(ink,.43,.32)
			frames.bevel(Vector3(.211*hand,.008,.067),Vector3(.066,.446,.084),Basis(Vector3.BACK,-hand*.104),.026)
			frames.paint(alloy,.35,.63)
			frames.pipe([Vector3(.168*hand,.206,.071),Vector3(.211*hand,.223,.126),
				Vector3(.214*hand,.106,.14),Vector3(.184*hand,.082,.077)],.015,8)
			var pin:=Vector3(.238*hand,-.313,-.013)
			frames.rod(pin,pin+Vector3.RIGHT*(hand*.083),.062,.058,12)
			frames.paint(ochre,.31,.38)
			frames.rod(pin+Vector3.RIGHT*(hand*.079),pin+Vector3.RIGHT*(hand*.094),.038,.036,10)
		frames.paint(ink,.33,.42)
		frames.bevel(Vector3(0,-.051,.074),Vector3(.404,.609,.053))
		frames.paint(alloy,.31,.68)
		frames.bevel(Vector3(0,-.026,.104),Vector3(.328,.416,.021))
		frames.paint(ink,.43,.23)
		frames.bevel(Vector3(0,.044,.117),Vector3(.261,.194,.014))
		for j in 5:
			frames.box(Vector3(0,-.122-j*.021,.117),Vector3(.248,.011,.011))
		frames.paint(ochre,.38,.27)
		frames.bevel(Vector3(0,.214,.11),Vector3(.184,.047,.036))
		for x in [-.136,.136]:
			frames.paint(ink,.35,.54)
			for y in [-.21,.156]:
				frames.rod(Vector3(x,y,.111),Vector3(x,y,.122),.009,-1.,6)
		# Raised rear panel of the stick/throttle housing and its floor feet.
		frames.at = Transform3D(Basis.IDENTITY,Vector3(.62*side,0,.05))
		frames.paint(ink,.38,.52)
		frames.bevel(Vector3(0,-1.043,0),Vector3(.263,.182,.765))
		frames.bevel(Vector3(0,-1.134,0),Vector3(.335,.032,.921))
		frames.bevel(Vector3(0,-.802,.453),Vector3(.253,.202,.025))
		frames.paint(alloy,.33,.62)
		for j in 4:
			frames.box(Vector3(0,-.85+j*.034,.469),Vector3(.179,.009,.013))
		frames.paint(ochre,.4,.24)
		frames.box(Vector3(0,-.679,.452),Vector3(.207,.014,.013))
		# Side-pod hinge and cable boot join the angled screen to its plinth.
		frames.at=Transform3D(Basis(Vector3.UP,deg_to_rad(-side*38.)),Vector3(side*.882,-.619,-.651))
		frames.paint(ink,.42,.21)
		frames.rod(Vector3(-.195,0,0),Vector3(.195,0,0),.047,-1.,12)
		frames.paint(alloy,.33,.6)
		for x in [-.164,.164]:
			frames.rod(Vector3(x-.017,0,0),Vector3(x+.017,0,0),.054,-1.,12)
	frames.at = Transform3D.IDENTITY
	frames.paint(ink,.43,.51)
	frames.bevel(Vector3(0,-1.118,-1.),Vector3(2.31,.064,.602))
	frames.place(self,"SeatFrames",preload("res://scripts/relay_works.gd").lit([],{"wear":.24,"grime":.17}),39.).layers=4

func _props() -> void:
	# The magnetic cradle sits behind the throttle, clear of the port emitter.
	var f:=preload("res://scripts/relay_forge.gd").new()
	var up:=Vector3.UP
	f.at=Transform3D(Basis(up,.49),Vector3(-.709,-.622,.367))
	f.paint(Color("182d3c"),.41,.33)
	f.rod(Vector3.ZERO,up*.016,.058,.055,36)
	f.paint(Color("bec0b9"),.27,.73)
	f.ring(up*.018,up,.043,.006,32,7)
	f.turned(Vector3.ZERO,[Vector2(.033,.014),Vector2(.036,.021),Vector2(.036,.164),Vector2(.035,.169),Vector2(.029,.177),Vector2(.029,.181)],36)
	f.paint(Color("194354"),.51,.17)
	f.rod(up*.034,up*.113,.038,-1.,32)
	f.paint(Color("162127"),.72,.04)
	for i in 6:
		f.rod(up*(.041+.007*i),up*(.044+.007*i),.039,-1.,32)
	f.rod(up*.177,up*.201,.033,.035,32)
	f.rod(up*.201,up*.209,.035,.032,32)
	f.bevel(Vector3(0,.209,.015),Vector3(.038,.009,.023))
	f.paint(Color("a04d24"),.32,.19)
	for h in [.114,.183]:f.ring(up*h,up,.036 if h<.16 else .033,.002,32,5)
	f.bevel(Vector3(0,.216,.002),Vector3(.025,.008,.045),Basis(Vector3.RIGHT,-.18))
	f.paint(Color("c8bb9d"),.33,.64)
	f.rod(Vector3(-.021,.21,-.017),Vector3(.021,.21,-.017),.006,-1.,12)
	f.place(self,"VacuumFlask",Mats.sm("relay_prop",{"wear":.15,"grime":.12}),8.).layers=4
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
		blinkers[i].visible = fmod(tt * 0.7 + i * 5 * 0.37, 1.6) < 1.2
	if dial_pointer: dial_pointer.rotation.z = lerpf(2.2,-2.2,clampf(thr,0.0,1.0))
	data.throttle = thr
