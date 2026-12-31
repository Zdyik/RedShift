class_name Mats
extends RefCounted
## Material factory and cache. Nearly every surface is a procedural shader.

static var cache := {}

static func shader(path: String) -> Shader:
	if not cache.has(path): cache[path] = load(path)
	return cache[path]

# Normal/roughness pairs are shared across material instances, including
# generated props. Albedo for the domestic set is bound by RelayFinish.
const SCANS := {
	"traffic_trim":["fabric_leather_01"],
	"traffic_body":["metal_plate_02"],
	"relay_matte":["rusty_metal_sheet"],
	"relay_facade":["rusty_metal_sheet"],
	"relay_city":["concrete"],
	"relay_home":["concrete"],
	"relay_habitat":["concrete_floor"],
	"relay_pier":["metal_plate_02"],
	"relay_banner":["rough_linen"],
	"relay_prop":["metal_plate_02","wood_table_001","rough_linen","fabric_leather_01"],
	"relay_joinery":["wood_table_001","wool_boucle","white_plaster_02","marble_01"],
	"relay_fleet":["metal_plate_02"],
	"cargo_finish":["metal_plate_02","rough_linen"],
	"kestrel_finish":["metal_plate_02"],
	"kestrel_lining":["metal_plate"],
	"relay_shell":["metal_plate_02"],
	"relay_deck":["metal_plate_02"],
	"floor":["metal_plate"],
	"interior":["wool_boucle","fabric_leather_01","metal_plate_02"],
	"relay_bark":["bark_willow"],
	"relay_meadow":["sparse_grass"],
	"relay_concourse":["concrete_floor","wood_table_001"],
	"relay_paving":["concrete_floor"],
	"relay_plaza":["concrete_floor"],
	"relay_cycleway":["asphalt_01","concrete_floor"],
	"relay_floor":["asphalt_01"],
	"relay_clad":["white_plaster_02","marble_01","herringbone_parquet","red_brick_03","sandstone_blocks_05","wood_floor","wood_table_001","wool_boucle","terrazzo_tiles","rough_linen"],
	"relay_rainscreen":["red_brick_03","sandstone_blocks_05"]}
# Shaders that read the sculpted relief arrays (shaders/relief.gdshaderinc, assets/relief).
const RELIEF := ["hull","solid","display","ship","floor_paint","town","kestrel_lining"]
const DIFFUSE := ["white_plaster_02","marble_01","herringbone_parquet","fabric_leather_01","metal_plate_02","metal_plate","asphalt_01","sparse_grass","concrete_floor","rusty_metal_sheet","rough_linen","concrete"]

static func _scan(id:String,channel:String)->Texture2D:
	var path:="res://assets/surfaces/%s_%s_1k.jpg"%[id,channel]
	if not cache.has(path):cache[path]=load(path)
	return cache[path]

static func sm(name: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader("res://shaders/%s.gdshader" % name)
	if name in ["relay_city","relay_rainscreen","relay_curtain"]:
		preload("res://scripts/finish_detail.gd").bind(m)
	if SCANS.has(name):
		for id in SCANS[name]:
			m.set_shader_parameter(id+"_n",_scan(id,"nor_gl"))
			m.set_shader_parameter(id+"_r",_scan(id,"rough"))
			if id in DIFFUSE:m.set_shader_parameter(id+"_d",_scan(id,"diff"))
	if name=="relay_leaf" and params.get("mode",0)==0:
		m.set_shader_parameter("branch_atlas",preload("res://assets/botanical/boughs.png"))
	if name=="relay_meadow":
		m.set_shader_parameter("litter_d",preload("res://worlds/jing/materials/forest/forrest_ground_01_diff_2k.jpg"))
		m.set_shader_parameter("litter_n",preload("res://worlds/jing/materials/forest/forrest_ground_01_nor_gl_2k.jpg"))
		m.set_shader_parameter("litter_arm",preload("res://worlds/jing/materials/forest/forrest_ground_01_arm_2k.jpg"))
	if name=="bank_stone":
		m.set_shader_parameter("stone_d",preload("res://worlds/jing/materials/mossy_rock_diff_1k.jpg"))
		m.set_shader_parameter("stone_n",preload("res://worlds/jing/materials/mossy_rock_nor_gl_1k.jpg"))
		m.set_shader_parameter("stone_r",preload("res://worlds/jing/materials/mossy_rock_rough_1k.jpg"))
	if name in RELIEF:
		m.set_shader_parameter("relief_n",_relief("normal"))
		m.set_shader_parameter("relief_m",_relief("mask"))
	if name in ["cargo_finish","relay_prop","relay_clad"]:
		m.set_shader_parameter("print_sheet",preload("res://assets/ui/prints/stock.png"))
	if name=="relay_luminaire":
		m.set_shader_parameter("abrasion",preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
		m.set_shader_parameter("film",preload("res://worlds/brumere/wear/SurfaceImperfections001_1K-JPG_Opacity.jpg"))
	if name=="cargo_finish":
		m.set_shader_parameter("hairlines",preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
	if name=="relay_prop":
		m.set_shader_parameter("panel_faces",preload("res://assets/ui/panel_faces.png"))
	if name in ["relay_prop","relay_joinery","relay_concourse"]:
		m.set_shader_parameter("wood_table_001_d",preload("res://assets/botanical/wood_table_001_diff_1k.jpg"))
	if name=="relay_joinery":
		m.set_shader_parameter("wool_boucle_d",preload("res://assets/botanical/wool_boucle_diff_1k.jpg"))
	for k in params: m.set_shader_parameter(k, params[k])
	return m

static func _relief(channel: String) -> TextureLayered:
	var path := "res://assets/relief/relief_%s.webp" % channel
	if not cache.has(path): cache[path] = load(path)
	return cache[path]

## One paint or metal all over, with the rims, screws and grain it would have been made with. Use this for
## anything opaque that does not glow; std() is for lamps, glass and parts whose colour a script changes.
static func solid(c: Color, rough := 0.5, metal := 0.0, more := {}) -> ShaderMaterial:
	var key := "solid%s_%.3f_%.3f_%s" % [c.to_html(false), rough, metal, more]
	if not cache.has(key): cache[key] = sm("solid", {"colour": c, "rough": rough, "metal": metal}.merged(more))
	return cache[key]

## The same finish for one metre boxes that a transform scales into place. The shader reads their size from it.
static func boxed(m: Material) -> Material:
	if not m is ShaderMaterial or m.shader != shader("res://shaders/solid.gdshader"): return m
	var key := "boxed%d" % m.get_instance_id()
	if not cache.has(key):
		cache[key] = m.duplicate()
		cache[key].set_shader_parameter("unit", true)
	return cache[key]

## A light fitting: housing, end caps and a diffuser (shaders/lamp.gdshader). For boxes and imported meshes.
static func lamp(c: Color, energy := 3.0, more := {}) -> ShaderMaterial:
	var key := "lamp%s%s%s" % [c, energy, more]
	if not cache.has(key):
		var params := {"colour": c, "energy": energy}; params.merge(more)
		cache[key] = sm("lamp", params)
	return cache[key]

## One of the ship's readouts on a screen: 0 coolant, 1 reactor, 2 power, 3 stores, 4 medical, 5 captain,
## 6 navigation, 7 hull.
static func display(page: int, energy := 1.35) -> ShaderMaterial:
	var key := "display%d_%s" % [page, energy]
	if not cache.has(key): cache[key] = sm("display", {"art": load("res://assets/aboard/%s.webp" % ("screens" if page < 8 else "dock")), "page": page % 8, "energy": energy})
	return cache[key]

# Fit short-range line lights to a receiver in its own rigid coordinate frame.
# [start, end, source radius, reach, sRGB colour, radiance]. One upload per batch.
static func tubes(mat:ShaderMaterial, strips:Array) -> ShaderMaterial:
	assert(strips.size()<=6)
	var a:=PackedVector4Array()
	var b:=PackedVector4Array()
	var rgb:=PackedVector3Array()
	for strip in strips.slice(0,6):
		var p:Vector3=strip[0]
		var q:Vector3=strip[1]
		var col:Color=strip[4].srgb_to_linear()
		assert(strip[2]>0. and strip[3]>0. and p.distance_squared_to(q)>.000001)
		a.append(Vector4(p.x,p.y,p.z,maxf(.0005,strip[2])))
		b.append(Vector4(q.x,q.y,q.z,maxf(.001,strip[3])))
		rgb.append(Vector3(col.r,col.g,col.b)*float(strip[5]))
	mat.set_shader_parameter("strip_count",a.size())
	a.resize(6)
	b.resize(6)
	rgb.resize(6)
	mat.set_shader_parameter("strip_start",a)
	mat.set_shader_parameter("strip_end",b)
	mat.set_shader_parameter("strip_rgb",rgb)
	return mat

static func std(c: Color, rough := 0.5, metal := 0.0, emit := Color.BLACK, emit_e := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c; m.roughness = rough; m.metallic = metal
	if emit != Color.BLACK:
		m.emission_enabled = true; m.emission = emit; m.emission_energy_multiplier = emit_e
	return m

# Give light sources a tight shoulder, then a much weaker broad scatter.
# Keep chapter exposure, alarms and interior/exterior transitions independent.
static func lens_response(env:Environment) -> void:
	env.glow_hdr_luminance_cap=6.5
	env.glow_hdr_scale=1.72
	for i in 7: env.set_glow_level(i,[.76,.69,.47,.24,.084,.0,.0][i])

static func fixture(c: Color, rough: float, metal: float, emit: Color, emit_e: float) -> ShaderMaterial:
	return sm("fixture", {"plastic":c, "gloss_width":rough, "metal":metal, "source":emit, "power":emit_e,
		"scratches":preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg")})

static func glow(c: Color, e := 3.0, kind := 2) -> ShaderMaterial:
	var key := "glow%s_%.2f_%d" % [c, e, kind]
	if not cache.has(key):
		cache[key] = sm("glow", {"col": c, "energy": e, "kind": kind})
		if kind in [6,7]:
			cache[key].set_shader_parameter("flare",preload("res://assets/arsenal/particles/muzzle_03.png"))
	return cache[key]

static func screen(c: Color, mode := 0, bright := 2.0, seed := 0.0, c2 := Color(1.0, 0.55, 0.2)) -> ShaderMaterial:
	return sm("screen", {"tint": c, "tint2": c2, "mode": mode, "bright": bright, "seed": seed})

static func get_m(key: String) -> Material:
	if cache.has("m_" + key): return cache["m_" + key]
	var m: Material = _make(key)
	cache["m_" + key] = m
	return m

static func _make(key: String) -> Material:
	match key:
		# ships / stations
		"hull_white": return sm("hull", {"base_col": Color(0.6, 0.61, 0.62), "alt_col": Color(0.55, 0.56, 0.58), "accent_col": Color(0.8, 0.42, 0.1), "accent": 0.0, "macro_var": 0.1, "scale": 0.5, "grime": 0.5, "wear": 0.4, "metal": 0.35, "rough": 0.5, "lights": 0.02})
		"hull_grey": return sm("hull", {"base_col": Color(0.36, 0.37, 0.39), "alt_col": Color(0.28, 0.29, 0.31), "accent_col": Color(0.62, 0.15, 0.08), "accent": 0.04, "scale": 0.35, "grime": 0.6, "wear": 0.5, "metal": 0.6, "rough": 0.45})
		"hull_dark": return sm("hull", {"base_col": Color(0.2, 0.21, 0.23), "alt_col": Color(0.15, 0.155, 0.17), "accent_col": Color(0.45, 0.07, 0.05), "accent": 0.03, "scale": 0.12, "grime": 0.5, "wear": 0.35, "metal": 0.7, "rough": 0.4, "windows": 0.12, "emit_col": Color(1.0, 0.62, 0.35), "emit_e": 5.0, "lights": 0.04, "light_col": Color(1.0, 0.25, 0.15)})
		"hull_cruiser": return sm("hull", {"base_col": Color(0.3, 0.31, 0.33), "alt_col": Color(0.22, 0.225, 0.24), "accent_col": Color(0.55, 0.1, 0.06), "accent": 0.02, "scale": 0.06, "grime": 0.55, "wear": 0.3, "metal": 0.7, "rough": 0.42, "windows": 0.18, "emit_col": Color(1.0, 0.66, 0.38), "emit_e": 6.0, "lights": 0.05, "light_col": Color(1.0, 0.3, 0.15), "groove": 1.5})
		"hull_station": return sm("hull", {"base_col": Color(0.55, 0.56, 0.58), "alt_col": Color(0.44, 0.45, 0.48), "scale": 0.25, "grime": 0.55, "wear": 0.2, "metal": 0.5, "rough": 0.42, "windows": 0.25, "emit_col": Color(1.0, 0.8, 0.55), "emit_e": 4.0, "lights": 0.03, "world_space": true})
		"hull_tower": return sm("hull", {"base_col": Color(0.62, 0.63, 0.66), "alt_col": Color(0.5, 0.52, 0.56), "scale": 0.18, "grime": 0.45, "wear": 0.15, "metal": 0.55, "rough": 0.35, "windows": 0.35, "emit_col": Color(1.0, 0.82, 0.6), "emit_e": 5.0, "lights": 0.02, "world_space": true})
		"wreck": return sm("hull", {"base_col": Color(0.3, 0.27, 0.24), "alt_col": Color(0.22, 0.19, 0.17), "accent_col": Color(0.5, 0.22, 0.1), "accent": 0.08, "scale": 0.2, "grime": 0.9, "wear": 0.6, "metal": 0.55, "rough": 0.6, "scorch": 0.8, "dust": 0.75, "world_space": true})
		# interiors
		"bulkhead": return sm("hull", {"base_col": Color(0.25, 0.255, 0.26), "alt_col": Color(0.19, 0.195, 0.2), "accent_col": Color(0.78, 0.58, 0.1), "accent": 0.05, "hazard": 0.6, "scale": 1.1, "grime": 0.75, "wear": 0.6, "metal": 0.6, "rough": 0.5, "world_space": true})
		"bulkhead_light": return sm("hull", {"base_col": Color(0.42, 0.43, 0.44), "alt_col": Color(0.34, 0.35, 0.36), "accent_col": Color(0.8, 0.6, 0.12), "accent": 0.03, "hazard": 0.5, "scale": 1.3, "grime": 0.7, "wear": 0.55, "metal": 0.55, "rough": 0.5, "world_space": true})
		"bulkhead_red": return sm("hull", {"base_col": Color(0.3, 0.09, 0.07), "alt_col": Color(0.22, 0.07, 0.06), "scale": 1.1, "grime": 0.6, "wear": 0.4, "metal": 0.5, "rough": 0.5, "world_space": true})
		"console": return sm("hull", {"base_col": Color(0.075, 0.08, 0.085), "alt_col": Color(0.055, 0.058, 0.062), "accent_col": Color(0.6, 0.3, 0.08), "accent": 0.02, "scale": 3.0, "grime": 0.35, "wear": 0.5, "metal": 0.4, "rough": 0.42, "lights": 0.05, "light_col": Color(0.3, 0.75, 1.0), "emit_e": 2.0})
		"cockpit_frame": return sm("hull", {"base_col": Color(0.13, 0.135, 0.14), "alt_col": Color(0.1, 0.1, 0.105), "scale": 2.0, "grime": 0.4, "wear": 0.55, "metal": 0.65, "rough": 0.38})
		"quarters": return sm("hull", {"base_col": Color(0.17, 0.18, 0.19), "alt_col": Color(0.13, 0.135, 0.14), "accent_col": Color(0.5, 0.35, 0.15), "accent": 0.03, "scale": 1.6, "grime": 0.6, "wear": 0.45, "metal": 0.45, "rough": 0.55, "world_space": true, "lights": 0.02})
		"crate_grey": return sm("hull", {"base_col": Color(0.4, 0.41, 0.4), "alt_col": Color(0.34, 0.35, 0.34), "accent_col": Color(0.78, 0.56, 0.1), "accent": 0.15, "hazard": 0.5, "scale": 2.0, "grime": 0.6, "wear": 0.7, "metal": 0.4, "rough": 0.55})
		"crate_olive": return sm("hull", {"base_col": Color(0.24, 0.26, 0.2), "alt_col": Color(0.2, 0.22, 0.17), "accent_col": Color(0.75, 0.6, 0.2), "accent": 0.1, "scale": 2.0, "grime": 0.6, "wear": 0.6, "metal": 0.3, "rough": 0.6})
		"pipe_yellow": return solid(Color(0.7, 0.48, 0.08), 0.45, 0.5)
		"pipe_steel": return solid(Color(0.5, 0.5, 0.5), 0.35, 0.9)
		"rubber": return solid(Color(0.03, 0.03, 0.03), 0.8)
		"steel": return solid(Color(0.56, 0.57, 0.58), 0.3, 0.95)
		"chrome": return solid(Color(0.85, 0.85, 0.85), 0.12, 1.0)
		"brass": return solid(Color(0.72, 0.52, 0.28), 0.3, 1.0)
		"black_metal": return solid(Color(0.05, 0.05, 0.055), 0.35, 0.7)
		"gunmetal": return solid(Color(0.12, 0.125, 0.13), 0.38, 0.8)
		"plastic_dark": return solid(Color(0.05, 0.052, 0.056), 0.42)
		"plastic_white": return solid(Color(0.72, 0.72, 0.7), 0.45)
		"fabric_dark": return solid(Color(0.08, 0.08, 0.085), 0.9)
		"leather": return solid(Color(0.18, 0.1, 0.06), 0.6)
		"glass": return _glass()
		# floors / ground
		"plaza": return sm("floor", {"kind": 0, "col_a": Color(0.36, 0.36, 0.37), "col_b": Color(0.26, 0.26, 0.28), "tile": 2.0, "polish": 0.5, "grime": 0.5, "inlay": 0.0})
		"deck": return sm("floor", {"kind": 1, "col_a": Color(0.22, 0.225, 0.23), "col_b": Color(0.17, 0.175, 0.18), "tile": 1.2, "grime": 0.8})
		"deck_light": return sm("floor", {"kind": 1, "col_a": Color(0.33, 0.335, 0.34), "col_b": Color(0.27, 0.275, 0.28), "tile": 1.2, "grime": 0.7})
		"wood_floor": return sm("floor", {"kind": 2, "col_a": Color(0.2, 0.12, 0.07), "col_b": Color(0.11, 0.065, 0.04), "line_col": Color(0.03, 0.02, 0.015), "grime": 0.6})
		"sand": return sm("ground", {"pebbles": 0.15})
		"ruins_ground": return sm("ground", {"sand_a": Color(0.3, 0.27, 0.2), "sand_b": Color(0.2, 0.18, 0.13), "rock_col": Color(0.3, 0.28, 0.25), "grass_col": Color(0.17, 0.22, 0.08), "grass": 1.0, "ripple": 0.0, "wet": 0.5})
		"rock_desert": return sm("rock", {})
		"rock_ruins": return sm("rock", {"col_a": Color(0.36, 0.34, 0.31), "col_b": Color(0.22, 0.21, 0.2), "top_col": Color(0.2, 0.26, 0.1), "top_amt": 0.6})
		"alien_stone": return sm("rock", {"col_a": Color(0.62, 0.58, 0.5), "col_b": Color(0.42, 0.4, 0.36), "top_col": Color(0.25, 0.3, 0.12), "top_amt": 0.35, "strata": 0.4, "cracks": 0.4, "glyph": 0.6, "scale": 0.6, "flute": 1.0})
		"water": return sm("water", {})
		"wood": return sm("floor", {"kind": 2, "col_a": Color(0.25, 0.15, 0.08), "col_b": Color(0.14, 0.08, 0.045), "line_col": Color(0.04, 0.025, 0.015), "grime": 0.5})
	push_warning("unknown material " + key)
	return std(Color.MAGENTA)

static func _glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.6, 0.7, 0.75, 0.08)
	m.roughness = 0.05; m.metallic = 0.0; m.metallic_specular = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
