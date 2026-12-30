extends SceneTree
## Render the four selector thumbnails from the playable Godot rigs.
## Run with --path game --script <absolute path to tools/fleet_portraits.gd>.
var studio := SubViewport.new()
var lens := Camera3D.new()

func _initialize() -> void:
	capture.call_deferred()

func sunlight(direction: Vector3, tint: Color, energy: float) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.basis = Basis.looking_at(-direction,Vector3.UP)
	lamp.light_color = tint
	lamp.light_energy = energy
	lamp.shadow_enabled = true
	lamp.directional_shadow_max_distance = 280.
	studio.add_child(lamp)

func capture() -> void:
	Ui.init()
	studio.size = Vector2i(960,448)
	studio.transparent_bg = true
	studio.own_world_3d = true
	studio.msaa_3d = Viewport.MSAA_4X
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(studio)
	lens.environment = Environment.new()
	lens.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lens.environment.ambient_light_color = Color("adcdf6")
	lens.environment.ambient_light_energy = .21
	lens.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.cull_mask = Vessel.OUTSIDE_MASK
	studio.add_child(lens)
	sunlight(Vector3(-.39,.79,-.55),Color("fff5e6"),1.24)
	sunlight(Vector3(.35,.25,.72),Color("c1ecff"),.89)
	var craft := Vessel.new()
	await craft.build(null,false)
	studio.add_child(craft)
	craft.set_process(false)
	craft.set_physics_process(false)
	craft.set_engines(false)
	for emitter in craft.find_children("*","GPUParticles3D",true,false): emitter.hide()
	for emitter in craft.find_children("*","MeshInstance3D",true,false):
		if emitter.is_in_group("engine_glow"): emitter.hide()
	var wanted := OS.get_cmdline_user_args()
	for index in Vessel.Fleet.SHIPS.size():
		if not wanted.is_empty() and str(index) not in wanted: continue
		craft.fit_ship(index)
		craft.set_mode("flight",true)
		lens.size = 73. if craft.aperture or craft.fixed_hull else 68.
		lens.position = Vector3(-135.,61.,-69.)
		lens.look_at(Vector3(0,16 if craft.aperture else (11 if craft.fixed_hull else 8),1))
		for i in 6: await RenderingServer.frame_post_draw
		var frame := studio.get_texture().get_image()
		frame.fix_alpha_edges()
		frame.resize(480,224,Image.INTERPOLATE_LANCZOS)
		var file_name := "res://assets/fleet/%s.png" % craft.spec.name.to_lower()
		var error := frame.save_png(ProjectSettings.globalize_path(file_name))
		if error != OK:
			quit(error)
			return
		print(file_name)
	studio.queue_free()
	await process_frame
	quit(0)
