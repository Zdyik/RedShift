extends SceneTree
## --path game --audio-driver Dummy -s res://tests/planet_optics.gd
## Runs without the city generators. Also run on Forward+ to exercise the
## renderer-only fog, AA and camera attributes, then surface_travel.gd.
const Water = preload("res://scripts/planet_water.gd")
const Vesper = preload("res://scripts/vesper/weather.gd")
const VesperPlan = preload("res://scripts/vesper/plan.gd")
const Brumere = preload("res://worlds/brumere/weather.gd")
const Jinglan = preload("res://worlds/jing/daylight.gd")
var failures := 0
var checks := 0
var rendered := false

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	printerr("FAIL ", label)

func sampling() -> Array:
	return [root.use_taa, root.msaa_3d, root.screen_space_aa, root.mesh_lod_threshold,
		root.scaling_3d_mode,root.scaling_3d_scale,root.fsr_sharpness]

func native_resolve() -> bool:
	return root.scaling_3d_mode==Viewport.SCALING_3D_MODE_FSR2 and root.scaling_3d_scale==1. and not root.use_taa and root.screen_space_aa==Viewport.SCREEN_SPACE_AA_DISABLED and root.msaa_3d==Viewport.MSAA_DISABLED

func check_environment(e: Environment, steps: int, ssr: bool, indirect: bool) -> void:
	check(root.world_3d.environment == e, "Active world owns the environment")
	check(e.reflected_light_source == Environment.REFLECTION_SOURCE_SKY, "Sky fallback")
	check(e.fog_enabled and e.glow_enabled and e.adjustment_enabled, "Atmosphere and grade")
	check(e.ssr_enabled == ssr and e.ssr_max_steps == steps, "Reflection budget")
	check(e.ssil_enabled == indirect, "Indirect lighting")

func vesper(detail: int) -> void:
	var weather := Vesper.new()
	weather.quality = detail
	# Match City's empty streetscape before the first block streams in.
	weather.frontages = Image.create(384,72,false,Image.FORMAT_RGBAH)
	weather.frontages.fill(Color(0,0,0,0))
	root.add_child(weather)
	check_environment(weather.env, 90, detail > 0, detail == 2)
	check(weather.env.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR, "Vesper fill")
	check(weather.env.ssao_enabled == (detail > 0), "Street occlusion")
	if detail == 2 and rendered:
		check(native_resolve(), "Vesper temporal resolve")
	else: check(root.use_taa == (detail == 2), "Vesper temporal AA")
	check((root.msaa_3d == Viewport.MSAA_2X) == (detail == 1), "Vesper MSAA")
	check((root.screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA) == (detail == 1), "Vesper FXAA")
	var camera := Camera3D.new()
	weather.add_child(camera)
	var cell := Vector2i(188,0)
	weather.follow(Vector3(8,0,14), camera, cell, .03, false)
	var sea := weather.water
	check(sea.visible and sea.position == Vector3(96,-3,96), "First coastal frame")
	check(sea.mesh.size == Vector2.ONE * (17. * VesperPlan.BLOCK)
		and sea.mesh.subdivide_depth == 17 * 14 - 1
		and sea.mesh.subdivide_width == sea.mesh.subdivide_depth, "Vesper swell and immersion use the same grid")
	check(sea.material_override == sea.mesh.material, "Sea and immersion share the same material")
	weather.follow(Vector3(-184,0,14), camera, cell + Vector2i.RIGHT, .03, false)
	var offset: Vector2 = sea.mesh.material.get_shader_parameter("origin")
	check(offset == Vector2(192,0) and sea.position == Vector3(-96,-3,96), "Wave phase through rebase")
	check(sea.mesh.material.get_shader_parameter("origin_m") == Vector2(cell + Vector2i.RIGHT) * VesperPlan.BLOCK,
		"Coast and rain preserve the absolute city grid")
	weather.free()

func brumere(detail: int) -> void:
	var sky := Brumere.new()
	sky.quality = detail
	root.add_child(sky)
	check_environment(sky.environment, 64 if detail == 2 else 24, detail > 0, detail == 2)
	check(sky.environment.ssao_enabled and sky.environment.volumetric_fog_enabled == (detail > 0), "Estuary fog")
	check(sky.key.shadow_enabled and is_equal_approx(sky.key.shadow_bias, .023), "Brumere key")
	if rendered:
		check(native_resolve() if detail==2 else (root.use_taa and root.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED), "Brumere AA")
		check((sky.camera_attributes == sky.lens) == (detail == 2), "Brumere focus")
	sky.free()

func jinglan(photo: bool) -> void:
	var daylight := Jinglan.new()
	daylight.photo = photo
	root.add_child(daylight)
	var e := daylight.environment
	check_environment(e, 86 if photo else 56, true, photo)
	check(e.tonemap_mode == (Environment.TONE_MAPPER_AGX if photo else Environment.TONE_MAPPER_ACES), "Jinglan tone curve")
	if rendered:
		check(native_resolve(), "Jinglan native temporal resolve")
		var passes:=daylight.compositor.compositor_effects
		check(passes.size()==2 and passes[0] is Jinglan.FarContacts and passes[1].get_script()==preload("res://scripts/micro_response.gd"),"Contacts then one reactive mask pass")
		check(is_equal_approx(root.mesh_lod_threshold,.72),"Projected mesh threshold")
	for period in [1,2,3,0]:
		daylight.set_period(period)
		var fog: bool = rendered and photo and period in [1,3]
		check(e.volumetric_fog_enabled == fog, "Jinglan volume schedule")
		check(daylight.sun.directional_shadow_max_distance == (344. if photo else 355.), "Jinglan cascades")
		if period in [0,1]:
			check(daylight.sun.light_angular_distance==0. and daylight.sun.shadow_blur<.5,"Hard sunlight restored")
			check(absf(daylight.sun.directional_shadow_split_1*daylight.sun.directional_shadow_max_distance-2.25)<.001,"Near cascade in metres")
	daylight.free()

func receiver(shader: Shader, span: float, depth: float) -> void:
	var ground := Node3D.new()
	root.add_child(ground)
	var surface := Water.new()
	var material := ShaderMaterial.new()
	material.shader = shader
	var group: StringName = &"brumere_wading_limit" if shader.resource_path.get_file()=="estuary.gdshader" else &""
	surface.install(ground, material, span, 0, depth, group)
	check(ground.get_child(1).is_in_group(&"brumere_wading_limit") == (not group.is_empty()), "Only Brumere uses a focus exclusion")
	check(material.get_shader_parameter("origin") == Vector2.ZERO, "Initial water origin")
	var anchor := Vector2(1234,23600)
	surface.centre_on(anchor)
	for offset in [Vector2(1024,23552), Vector2(-512,1024), Vector2.ZERO]:
		surface.rebase(offset)
		var shifted: Vector2 = material.get_shader_parameter("origin")
		check(Vector2(surface.position.x,surface.position.z) + shifted == anchor, "Atlas flow is stationary")
		check(is_equal_approx(ground.get_child(1).get_child(0).position.y, -depth), "Fixed wading floor")
	ground.free()

func run() -> void:
	rendered = RenderingServer.get_rendering_device() != null
	# Simulate entering from a high-detail chapter with a different LOD bias.
	root.mesh_lod_threshold = .5
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	var initial := sampling()
	for detail in [2,0,1]:
		vesper(detail)
		check(sampling() == initial, "Vesper restores viewport")
		jinglan(detail != 0)
		check(sampling() == initial, "Jinglan restores viewport")
		brumere(detail)
		check(sampling() == initial, "Brumere restores viewport")
		check(root.world_3d.environment == null, "Previous sky released")
	receiver(preload("res://worlds/jing/water.gdshader"), 10500., .83)
	receiver(preload("res://worlds/jing/photo_water.gdshader"), 10500., .83)
	receiver(preload("res://worlds/brumere/estuary.gdshader"), 11000., .91)
	receiver(preload("res://worlds/jing/indirect/photo_water.gdshader"), 10500., .83)
	receiver(preload("res://worlds/brumere/indirect/estuary.gdshader"), 11000., .91)
	print("PLANET OPTICS ", checks, " checks, ", failures, " failures, rendering device ", rendered)
	quit(1 if failures else 0)
