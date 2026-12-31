extends RefCounted
## Furniture, tools and belongings modelled in Blender (art/aboard.py, art/bay.py), the finishes they are made
## of, and the paper that goes on them (art/displays.py). A kit collects everything that stands in one room and
## welds it into a mesh per finish, so a furnished room costs a couple of dozen draws and no scripts.
const MODELS := ["res://assets/aboard/crew_kit.glb", "res://assets/aboard/bay_kit.glb", "res://assets/aboard/hold_kit.glb", "res://assets/aboard/hall_kit.glb", "res://assets/aboard/engine_kit.glb", "res://assets/aboard/passage_kit.glb", "res://assets/aboard/control_kit.glb"]
const SHEET := 2048.0
# x, y, width, height on papers.webp, printed by art/displays.py
const PAPERS := {"roster": [8, 8, 420, 560], "service": [436, 8, 420, 560], "evac": [864, 8, 560, 400], "stow": [1432, 8, 420, 560], "photo": [8, 576, 300, 340], "list": [316, 576, 300, 330], "danger": [624, 576, 210, 360], "ready": [842, 576, 210, 360], "inspect": [1060, 576, 210, 360], "freight": [1278, 576, 330, 330], "galley": [1616, 576, 300, 70], "water": [8, 944, 240, 70], "waste": [256, 944, 240, 70], "compost": [504, 944, 240, 70], "hot": [752, 944, 260, 92], "first aid": [1020, 944, 260, 92], "fire": [1288, 944, 260, 92], "berth 1": [1556, 944, 200, 70], "berth 2": [1764, 944, 200, 70], "berth 3": [8, 1044, 200, 70], "berth 4": [216, 1044, 200, 70], "head": [424, 1044, 220, 70], "stowage": [652, 1044, 260, 70], "potable": [920, 1044, 260, 92], "no step": [1188, 1044, 220, 60], "lift here": [1416, 1044, 220, 60], "keep clear": [1644, 1044, 300, 74], "48 v": [8, 1144, 150, 74], "earth": [166, 1144, 150, 74], "oxygen": [324, 1144, 260, 74], "hydraulic": [592, 1144, 300, 74], "tow limit": [900, 1144, 300, 92], "chocks": [1208, 1144, 220, 60], "gpu 3": [1436, 1144, 200, 92], "pad 03": [1644, 1144, 240, 92], "tare": [8, 1244, 330, 92], "torque": [346, 1244, 260, 60], "sample": [614, 1244, 240, 70]}
# colour, roughness, metalness, and the grain where the shader could not guess it (shaders/relief.gdshaderinc)
const GRAIN := 11
const WEAVE := 12
const WOOD := 15
const TREAD := 13
const RUBBER := 18
const FELT := 19
const COATS := {
	"glaze_blue": [Color(.10, .235, .33), .16, 0.], "case_slate": [Color(.20, .265, .27), .51, .12],
	"enamel": [Color(.76, .745, .70), .45, 0.], "graphite": [Color(.165, .175, .185), .52, .10], "dark": [Color(.058, .061, .066), .56, 0.],
	"steel": [Color(.56, .56, .55), .36, .62], "galv": [Color(.46, .47, .475), .50, .28], "alu": [Color(.53, .545, .56), .42, .78], "copper": [Color(.62, .37, .23), .35, .9], "brass": [Color(.66, .52, .29), .33, .9],
	"rubber": [Color(.060, .060, .064), .80, 0., RUBBER], "tyre": [Color(.052, .052, .055), .88, 0., RUBBER],
	"orange": [Color(.76, .33, .08), .46, 0.], "yellow": [Color(.82, .58, .10), .48, 0.], "red": [Color(.56, .10, .07), .42, 0.], "blue": [Color(.13, .25, .40), .5, 0.],
	"green": [Color(.17, .34, .25), .5, 0.], "olive": [Color(.26, .28, .19), .62, 0.], "white": [Color(.80, .80, .78), .40, 0.], "navy": [Color(.085, .125, .19), .44, .1],
	"wood": [Color(.46, .315, .20), .50, 0., WOOD], "cork": [Color(.52, .385, .25), .92, 0., FELT], "carton": [Color(.53, .41, .28), .88, 0., GRAIN],
	"seat": [Color(.20, .275, .35), .92, 0., WEAVE], "coat": [Color(.17, .20, .25), .90, 0., WEAVE], "overall": [Color(.42, .29, .17), .92, 0., WEAVE],
	"curtain": [Color(.33, .285, .245), .94, 0., WEAVE], "towel": [Color(.74, .70, .62), .97, 0., FELT], "linen": [Color(.77, .755, .71), .93, 0., WEAVE],
	"mattress": [Color(.57, .59, .59), .93, 0., WEAVE], "blanket": [Color(.43, .225, .145), .96, 0., FELT], "blanket_navy": [Color(.135, .185, .265), .96, 0., FELT],
	"felt": [Color(.27, .29, .305), .97, 0., FELT], "leather": [Color(.225, .14, .095), .58, 0., GRAIN], "vinyl": [Color(.19, .32, .335), .52, 0., GRAIN],
	"rug": [Color(.235, .115, .095), .98, 0., FELT], "orange_wool": [Color(.60, .30, .12), .98, 0., FELT], "orange_web": [Color(.74, .34, .10), .82, 0., WEAVE], "reflect": [Color(.66, .68, .65), .36, 0.],
	"ceramic": [Color(.82, .805, .76), .17, 0.], "coffee": [Color(.055, .03, .018), .09, 0.], "glass_black": [Color(.014, .014, .016), .07, 0.], "ring_grey": [Color(.27, .27, .28), .42, 0.],
	"chrome": [Color(.78, .78, .77), .10, 1.], "mirror": [Color(.72, .74, .75), .03, 1.],
	"concrete": [Color(.36, .355, .34), .88, 0., GRAIN], "tread": [Color(.30, .305, .31), .50, .6, TREAD], "oil": [Color(.020, .017, .013), .06, 0.],
	"freight_rust": [Color(.40, .155, .085), .56, .12], "freight_blue": [Color(.105, .20, .29), .54, .12], "freight_sand": [Color(.50, .44, .33), .58, .10], "freight_grey": [Color(.36, .375, .385), .55, .12],
	"quilt": [Color(.62, .615, .585), .74, 0., WEAVE], "lume": [Color(.62, .74, .60), .62, 0.],
	"sheet": [Color(.44, .455, .465), .50, .12], "girder": [Color(.150, .180, .210), .50, .12], "panel": [Color(.335, .365, .39), .46, .10], "plaster": [Color(.40, .395, .38), .86, 0., GRAIN], "steel_paint": [Color(.36, .385, .405), .48, .15],
	"winding": [Color(.40, .175, .075), .38, .25],
	"paper_w": [Color(.70, .69, .64), .80, 0., GRAIN],
	"soil": [Color(.10, .072, .05), .97, 0., GRAIN], "paper": [Color(.78, .76, .69), .86, 0., GRAIN], "spice": [Color(.52, .255, .10), .85, 0., GRAIN]}
# colour of the light and its strength
const LAMPS := {"lamp_work": [Color(1., .955, .89), 2.6], "lamp_read": [Color(1., .79, .53), 2.2], "lamp_warm": [Color(1., .84, .90), 1.9], "lamp_amber": [Color(1., .58, .17), 2.0],
	"lamp_mint": [Color(.42, 1., .62), 1.8], "lamp_ice": [Color(.62, .86, 1.), 1.5], "lamp_cool": [Color(.86, .94, 1.), 2.4], "lamp_step": [Color(1., .80, .56), 1.3], "lume_lamp": [Color(.42, 1., .62), .75], "lamp_bay": [Color(1., .965, .90), 2.6], "lamp_red": [Color(1., .16, .10), 2.0], "lamp_flood": [Color(1., .95, .86), 5.0]}
static var _library := {}         # prop -> [[mesh, surface, finish]]
static var _coats := {}

static func coat(finish: String) -> Material:
	if _coats.has(finish): return _coats[finish]
	var m: Material
	if finish.begins_with("screen"): m = Mats.display(int(finish.trim_prefix("screen")))
	elif LAMPS.has(finish): m = Mats.lamp(LAMPS[finish][0], LAMPS[finish][1])
	elif finish.begins_with("leaf"):
		var s := StandardMaterial3D.new()
		s.albedo_color = Color(.30, .43, .15) if finish == "leaf_pale" else Color(.15, .29, .09)
		s.roughness = .55; s.cull_mode = BaseMaterial3D.CULL_DISABLED
		s.backlight_enabled = true; s.backlight = Color(.20, .32, .06)
		m = s
	elif finish == "med_glazing":
		m = Mats.sm("med_glazing")
	elif finish == "med_stock":
		var s:=StandardMaterial3D.new()
		s.albedo_texture=preload("res://assets/ui/prints/stock.png")
		s.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		s.roughness=.67
		m=s
	elif finish == "glass":
		var s := StandardMaterial3D.new()
		s.albedo_color = Color(.62, .72, .74, .16); s.roughness = .05; s.metallic_specular = .6
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m = s
	elif finish == "lens_amber":
		var s := StandardMaterial3D.new()
		s.albedo_color = Color(.92, .36, .03, .78); s.roughness = .12; s.metallic_specular = .6
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.backlight_enabled = true; s.backlight = Color(.7, .26, .03)
		m = s
	elif finish == "sheet": m = Mats.solid(COATS.sheet[0], COATS.sheet[1], COATS.sheet[2], {"wear": .06, "grime": .10, "ribs": .5})
	elif finish == "papers": m = Mats.sm("paper", {"art": load("res://assets/aboard/papers.webp")})
	else:
		var c: Array = COATS.get(finish, [Color(.5, 0., .5), .5, 0.])
		var wear := .30 if finish.begins_with("freight") else .06      # only what gets thrown about has chipped corners
		m = Mats.solid(c[0], c[1], c[2], {"stuff_": c[3], "wear": wear, "grime": .10} if c.size() > 3 else {"wear": wear, "grime": .10})
	_coats[finish] = m
	return m

static func prop(name: String) -> Array:
	if _library.is_empty():
		for path in MODELS:
			if not ResourceLoader.exists(path): continue
			var scene: Node = (load(path) as PackedScene).instantiate()
			for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
				var parts := []
				for s in mi.mesh.get_surface_count(): parts.append([mi.mesh, s, mi.mesh.surface_get_material(s).resource_name])
				_library[str(mi.name)] = parts
			scene.free()
	assert(_library.has(name), "No prop called " + name)
	return _library.get(name, [])

# ------------------------------------------------------------------ one room's worth
var at := Transform3D.IDENTITY          # placed in front of everything that follows
var repaint := {}                       # finish in the model -> finish to use, e.g. a container's livery
var _tools := {}
var _shade: SurfaceTool
var _first := {}
var _batch := false
var _parts: Array[Callable] = []

var _store
var _slot := ""
var _cached := {}

func _init(loading = null, slot := "") -> void:
	_batch = loading != null
	if not _batch or slot.is_empty(): return
	_store = loading.cache.meshes
	_slot = slot
	_cached = _store.read(slot)

# Imported surfaces can require a readback. Preserve the finish, transform
# and order of each part but let large rooms yield between readbacks.
func _append(tool: SurfaceTool, mesh: Mesh, surface: int, xf: Transform3D) -> void:
	if _batch:
		_parts.append(tool.append_from.bind(mesh, surface, xf))
	else:
		tool.append_from(mesh, surface, xf)

func flush_parts(loading) -> void:
	for part in _parts:
		part.call()
		await loading.step()
	_parts.clear()

func add(name: String, pos := Vector3.ZERO, yaw := 0., tilt := Vector3.ZERO, size := 1.) -> void:
	add_xf(name, Transform3D((Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_euler(tilt * PI / 180.)).scaled(Vector3.ONE * size), pos))

func add_xf(name: String, xf: Transform3D) -> void:
	if not _cached.is_empty(): return
	for part in prop(name):
		var t := _tool(part[2])
		_append(t, part[0], part[1], at * xf)
	if _library.has(name + "_shade"): _append(_dark(), _library[name + "_shade"][0][0], 0, at * xf)

## What the lamps see. Shadow maps are drawn once for every face of every lamp, so they get one coarse mesh for
## the whole room and never the twenty finishes with their bolts and bevels.
func _dark() -> SurfaceTool:
	if not _shade: _shade = SurfaceTool.new(); _shade.begin(Mesh.PRIMITIVE_TRIANGLES)
	return _shade

func _tool(finish: String) -> SurfaceTool:
	finish = repaint.get(finish, finish)
	if not _tools.has(finish):
		_tools[finish] = SurfaceTool.new()
		_tools[finish].begin(Mesh.PRIMITIVE_TRIANGLES)
	return _tools[finish]

## A plain box in one of the finishes, for the parts of a room that are cut to length.
func box(finish: String, pos: Vector3, size: Vector3, turn := Vector3.ZERO, bevel := .004) -> void:
	if not _cached.is_empty(): return
	var xf := at * Transform3D(Basis.from_euler(turn * PI / 180.), pos)
	_append(_tool(finish), Geo.rbox(size, bevel), 0, xf)
	if minf(size.x, minf(size.y, size.z)) > .015: _append(_dark(), _cube(), 0, xf * Transform3D(Basis.from_scale(size), Vector3.ZERO))

static var _unit: ArrayMesh
static func _cube() -> ArrayMesh:
	if not _unit: _unit = ArrayMesh.new(); _unit.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().get_mesh_arrays())
	return _unit

## A notice, tag or label: 'pos' is its middle, 'high' its height in metres. It looks along +z before 'at' and
## 'turn' are applied. Paper lifts at one corner; labels do not.
func paper(name: String, pos: Vector3, high: float, turn := Vector3.ZERO, label := false, curl := .012) -> void:
	if not _cached.is_empty(): return
	var r: Array = PAPERS[name]
	var wide: float = high * r[2] / r[3]
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Z; q.size = Vector2(wide, high)
	q.subdivide_width = 0 if label else 5; q.subdivide_depth = 0 if label else 5
	var a := q.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var tone := PackedColorArray()
	for i in v.size():
		if not label:
			var k := clampf(uv[i].x * .8 + uv[i].y - 1.05, 0., 1.)
			v[i].z += curl * k * k * 3. + .0012 * sin(uv[i].x * 7. + uv[i].y * 5.)
		uv[i] = Vector2(r[0] + uv[i].x * r[2], r[1] + uv[i].y * r[3]) / SHEET
		tone.append(Color(1. if label else 0., 0., 0.))
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = tone
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_append(_tool("papers"), m, 0, at * Transform3D(Basis.from_euler(turn * PI / 180.), pos + Basis.from_euler(turn * PI / 180.) * Vector3(0, 0, .0022)))

## Weld what has been collected into one mesh.
func weld() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for finish in _tools: _tools[finish].commit(mesh)
	var k := 0
	for finish in _tools: mesh.surface_set_material(k, coat(finish)); k += 1
	_tools = {}
	return mesh

## The same, stood in the scene, with its stand-in for the shadow maps.
func place(parent: Node, title: String, layers := 1, range_end := 0., shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.name = title; mi.layers = layers
	var dark: ArrayMesh
	if not _cached.is_empty():
		mi.mesh = _cached.mesh
		for i in _cached.finishes.size(): mi.mesh.surface_set_material(i, coat(_cached.finishes[i]))
		dark = _cached.shade
	else:
		var finishes := _tools.keys()
		mi.mesh = weld()
		if shadows and _shade: dark = _shade.commit()
		_shade = null
		if _store: _store.save(_slot, mi.mesh, finishes, dark)
	if range_end > 0.: mi.visibility_range_end = range_end; mi.visibility_range_end_margin = 4.
	parent.add_child(mi)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if shadows and dark: shade(mi, dark, range_end)
	return mi

static func shade(of: MeshInstance3D, mesh: Mesh, range_end := 0.) -> void:
	if not _coats.has("_shade"):
		_coats["_shade"] = StandardMaterial3D.new(); _coats["_shade"].cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new(); mi.name = "Shade"; mi.mesh = mesh; mi.layers = of.layers
	mi.material_override = _coats["_shade"]; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if range_end > 0.: mi.visibility_range_end = range_end
	of.add_child(mi)
