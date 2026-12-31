extends Chapter
## Chapter 1 · Courier Run — fly the courier from the flight deck to the High Council relay, dock in
## Bay 3, take the Commander's briefing on the pad, undock and engage the jump drive.

var ship: Node3D
var pit: Cockpit
var exterior: Node3D
var sway := Vector3.ZERO
var vessel: Vessel
var pl: PlayerTP
var hale: Actor
var hale_pos := Vector3.ZERO
var helm_i: Dictionary = {}
var hale_i: Dictionary = {}
var on_foot := false
var rcs: Array = []
var last_q := Quaternion.IDENTITY
const Shots := preload("res://scripts/chapters/ch01_shots.gd")
var shots: Shots
var chase_off := Vector3(0, 36, 165)
var chase_look := Vector3(0, 11, 28)
var station: Station
const BayLight = preload("res://scripts/chapters/ch01_light.gd")
var bay: BayLight
const Mood = preload("res://scripts/relay_mood.gd")
var mood: Mood
var planetshine: DirectionalLight3D
var task_lights:=preload("res://scripts/task_lighting.gd").new()
var relay_pos := Vector3(1900, -700, -7200)
var throttle := 0.3
var spd := 0.0
var vstick := Vector2.ZERO       # virtual joystick driven by the mouse
var roll := 0.0
var shake := 0.0
var jump_hold := 0.0
var jumping := false
var jump_t := 0.0
var cruise_entry_speed := 0.0
var jump_field: MeshInstance3D
var jump_material: ShaderMaterial
var dash_light: OmniLight3D
const Spill=preload("res://scripts/cockpit_spill.gd")
var canopy_bounce: OmniLight3D
var home_body:Vector4
var home_sun:Vector3
const DASH_MASK := Spill.DASH_MASK
var window_fill: AreaLight3D
var planet_centre: Vector3
var screen_lights: Array[AreaLight3D] = []
var traffic: Array = []
var ext_cam: Camera3D
var dock_state := ""             # "", approach, enter, docked, out
var dock_t := 0.0
var dock_from: Transform3D
var bump_cd := 0.0
var hull:=preload("res://scripts/traffic_hull.gd").new()
const ORBIT_END := 4.8
const INTRO_END := 8.6
var opening := false
const Outbound = preload("res://scripts/chapters/ch01_outbound.gd")
var outbound: Outbound
var orbit: Array[MeshInstance3D] = []
var _street_sampling: Array = []
var _street_mask: CompositorEffect

func _street_optics(active:bool)->void:
	if active==(not _street_sampling.is_empty()):return
	var vp:=get_viewport()
	if active:
		if vp.transparent_bg or not RenderingServer.get_rendering_device() or RenderingServer.get_current_rendering_method()!="forward_plus":return
		_street_sampling=[vp.scaling_3d_mode,vp.scaling_3d_scale,vp.fsr_sharpness,vp.use_taa]
		vp.use_taa=false
		vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR2
		vp.scaling_3d_scale=preload("res://scripts/planet_environment.gd").reconstruction_scale()
		# RCAS strength runs in reverse in Godot. At native resolution the
		# film pass already restores edge contrast on fine rails and cables.
		vp.fsr_sharpness=1.94 if vp.scaling_3d_scale>=.999 else 1.47
		if not world_env.compositor:world_env.compositor=Compositor.new()
		_street_mask=preload("res://scripts/micro_response.gd").new()
		# High-contrast grilles on the ring repeat more densely than the
		# planetary facades. Only velocity- and depth-validated taps survive.
		_street_mask.set("history_weight",.845)
		var passes:=world_env.compositor.compositor_effects
		passes.append(_street_mask)
		world_env.compositor.compositor_effects=passes
	else:
		vp.scaling_3d_mode=_street_sampling[0]
		vp.scaling_3d_scale=_street_sampling[1]
		vp.fsr_sharpness=_street_sampling[2]
		vp.use_taa=_street_sampling[3]
		_street_sampling.clear()
		if is_instance_valid(world_env) and world_env.compositor:
			var passes:=world_env.compositor.compositor_effects
			passes.erase(_street_mask)
			world_env.compositor.compositor_effects=passes
		_street_mask=null

func _init() -> void:
	title_key = "c1_name"

func time_away() -> String: return ""

func _exit_tree() -> void:
	_street_optics(false)
	# A window close can interrupt assembly before the vessel joins the ship.
	if is_instance_valid(vessel) and not vessel.get_parent(): vessel.free()

var _bounce: Node
var _last_bounce_frame := -1
var _next_bounce_tick := 0

# The rig traces from the last rendered camera pose. Physics catch-up
# steps would retrace the same light field before another frame is drawn.
# While docked, sample static fixtures at 30 Hz and leave the native
# per-frame smoothing active. Flight still samples every fresh frame.
func _schedule_bounce() -> void:
	if not is_inside_tree(): return
	var frame := Engine.get_process_frames()
	var tick := Engine.get_physics_frames()
	var trace_now := frame != _last_bounce_frame and tick >= _next_bounce_tick
	if trace_now:
		_last_bounce_frame = frame
		_next_bounce_tick = tick + (2 if on_foot and dock_state == "docked" else 1)
	if _bounce.is_physics_processing() != trace_now:
		_bounce.set_physics_process(trace_now)

var _preset := -1

# Also runs while the pause menu owns input. Never rebuild the playable
# station, reset the camera or re-apply the exposure multiplier here.
func apply_quality() -> void:
	var q := clampi(game.quality, 0, 2)
	if _preset == q: return
	# The graphics menu assigns the new AA preset before asking the chapter
	# to refresh. Do not restore a previous high preset when leaving FSR2.
	if not _street_sampling.is_empty() and q < 2:
		_street_sampling[3] = false
		_street_optics(false)
	var initial := _preset < 0
	_preset = q
	if not initial and _bounce:
		# The native rig allocates its pool on entering the tree. Changing
		# its limits alone leaves the old number of virtual lights alive.
		_bounce.free()
		game._add_bounce_gi(self)
		_bounce = get_node("BounceGI")
		_next_bounce_tick = 0
	if not initial:
		for engine in vessel.engine_nodes + vessel.lift_nodes:
			Kit.engine_quality(engine,q)
	station.apply_quality(q)
	var high := q == 2
	# Low sample counts cannot resolve the broad penumbra on ceiling lamps.
	for lamp in vessel.interior_lights:
		if lamp is AreaLight3D: lamp.shadow_blur = 1.6 if high else .45
	if mood: mood.set_space_occlusion(high)
	else: env.ssao_light_affect = .15 if high else .28
	env.ssao_enabled = q >= 1
	env.ssao_detail = .6 if high else .78
	env.ssao_horizon = .08 if high else .06
	env.volumetric_fog_enabled = q >= 1
	env.ssr_enabled = q >= 1
	env.ssil_enabled = high
	env.ssil_radius = 4.0 if high else 2.15
	env.ssil_intensity = 1.1 if high else 1.26
	if lamp_shadows: lamp_shadows.effect.enabled = high
	if high and not bay and not game.targs.has("bay_stock"):
		bay = BayLight.new(self)
	if bay: bay.tick(self)

func setup() -> void:
	var loading = game.loading
	if loading: await loading.step(0.11, "PREPARING ORBIT")
	_bounce = get_node_or_null("BounceGI")
	if _bounce: get_tree().physics_frame.connect(_schedule_bounce)
	if game.targs.has("chaseoff"):
		var a: PackedStringArray = str(game.targs["chaseoff"]).split(","); chase_off = Vector3(float(a[0]), float(a[1]), float(a[2]))
		if game.targs.has("chaselook"):
			var b: PackedStringArray = str(game.targs["chaselook"]).split(","); chase_look = Vector3(float(b[0]), float(b[1]), float(b[2]))
	mode = "fly"
	hud.compact_mission = true
	hud.show_weapon = false
	var sky := Mats.sm("sky_space", {"neb_a": Color(0.08, 0.14, 0.32), "neb_b": Color(0.3, 0.12, 0.25), "neb_amt": 0.72, "star_amt": 1.55, "band_dir": Vector3(-0.3, 0.9, 0.3), "sun_size": 0.006, "sun_glow": 2.0})
	make_env(sky, {"amb": 0.25, "sky_amb": 0.4, "exposure": 1.0, "glow": 0.20, "glow_thr": 1.7, "bloom": 0.006, "ssr": true, "ssil": true, "contrast": 1.08, "fog": 0.0, "fog_len": 280.0, "fog_amb": 0.05})
	const AirCycle=preload("res://scripts/air_cycle.gd")
	AirCycle.install(self,env,AirCycle.Climate.STATION)
	var sunl := make_sun(Vector3(13.0, 118, 0), Color(1.0, 0.86, 0.7), 3.2, true, 30.0)
	sunl.light_specular = 0.34
	# put the sun over the pilot's left shoulder on the way in, so the ring's front face is lit, not backlit
	var ts0 := -relay_pos; ts0.y = 0.0
	var to_sun_w := Basis(Vector3.UP, atan2(ts0.x, ts0.z)) * Vector3(-0.42, 0.36, 0.83).normalized()
	sunl.basis = Basis.looking_at(-to_sun_w, Vector3.UP)
	sun_light.shadow_bias = 0.02
	# Keep the planet on the hull and off the pressure cabin even in orbit.
	planetshine = DirectionalLight3D.new()
	planetshine.name = "Planetshine"
	planetshine.rotation_degrees = Vector3(70, 20, 0)
	planetshine.light_color = Color(0.45, 0.62, 0.9)
	planetshine.light_energy = .35
	planetshine.light_specular = 0.
	planetshine.light_cull_mask = Vessel.OUTSIDE_MASK & ~DASH_MASK
	add_child(planetshine)
	var sd := sun_light.global_transform.basis.z
	# light the planet from slightly higher than the visible sun so the near surface reads in daylight
	var psd := (sd + Vector3(0, 0.42, 0)).normalized()
	var radius := 20000.0
	var ppos := Vector3(0, -radius - 2350, -4850)
	planet_centre = ppos
	var planet := Kit.mi(self, Geo.sphere(radius, 288), Mats.sm("ch01_orbit", {"sun_dir": psd}), ppos)
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var atm := Kit.mi(self, Geo.sphere(radius * 1.017, 240), Mats.sm("planet_atmo", {"sun_dir": psd, "inner": 1.0 / 1.017, "strength": 1.12}), ppos)
	atm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orbit.assign([planet, atm])
	# relay station, its bay mouth turned toward the approach
	station = Station.new(); add_child(station)
	station.position = relay_pos
	var to_start := (Vector3.ZERO - relay_pos); to_start.y = 0
	# level station: the hangar deck is walkable on foot
	station.rotation = Vector3(0.0, atan2(to_start.x, to_start.z), 0.0)
	await station.build(loading)
	if loading: await loading.step(0.84, "PREPARING FLIGHT DECK")
	for i in 6:
		var sh := Kit.shuttle(i + 20)
		sh.scale = Vector3.ONE * 2.0
		# traffic holding off the docking block, clear of the guide channel
		var sx := (1.0 if i % 2 == 0 else -1.0) * randf_range(260.0, 1300.0)
		sh.position = station.to_global(Vector3(sx, randf_range(-260.0, 320.0), randf_range(420.0, 2400.0)))
		# heading outbound, away from the wheel
		sh.rotation.y = station.rotation.y + PI + randf_range(-0.5, 0.5)
		add_child(sh); traffic.append(sh)
	# player ship: origin is the pilot's eye
	ship = Node3D.new(); ship.name = "PlayerShip"; add_child(ship)
	ship.rotation_degrees = Vector3(-9.5, -10, 0)
	# KESTREL: one ship, the flight deck at the pilot station inside the bridge
	if loading: await loading.step(0.86)
	vessel = Vessel.new()
	await vessel.build(game, true, loading)
	# Match the opening shot and approach timing across all four drives.
	throttle = 195. / vessel.spec.speed.x
	if loading: await loading.step(0.935)
	vessel.position = -vessel.pilot_local
	ship.add_child(vessel)
	vessel.set_mode("flight", true)
	pit = vessel.pit
	exterior = vessel
	cam = Camera3D.new(); cam.fov = 74; cam.near = 0.03; cam.far = 200000.0
	cam.cull_mask = 0xFFFFF & ~2          # layer 2 holds the nose and exterior-only orbit number
	ship.add_child(cam)
	cam.rotation_degrees.x = -7.0
	ext_cam = Camera3D.new(); ext_cam.fov = 50; ext_cam.far = 200000.0; add_child(ext_cam)
	shots = Shots.new(ext_cam, vessel, station)
	home_body=Vector4(planet.global_position.x,planet.global_position.y,planet.global_position.z,radius)
	home_sun=psd
	for coating: ShaderMaterial in vessel.coatings.values():
		coating.set_shader_parameter("world_to_bay", station.global_transform.affine_inverse())
	_home_reflections()
	_make_rcs()
	player = ship
	_make_windshield_fx()
	if loading: await loading.step(0.94)
	# Keep the staging camera active through the last construction frame.
	cam.make_current()
	if game.targs.has("docked"):
		# test hook: start landed on pad 3 and on foot
		call_deferred("_test_docked")
	elif game.targs.has("land"):
		call_deferred("_test_land")
	if game.targs.has("pitmask"):
		cam.cull_mask = int(game.targs["pitmask"])
	if game.targs.has("autodock"):
		call_deferred("_test_autodock")
	elif game.targs.has("launch"):
		call_deferred("_test_launch")
	set_objectives("c1_name", ["c1_o1", "c1_o1b", "c1_o2a", "c1_o2", "c1_o2b", "c1_o3"])
	hud.marker = {"pos": station.to_global(station.mouth), "label": Loc.t("c1_relay"), "unit": "km", "dist": true}
	hud.radar_range = 4000.0
	game.sfx.scene("flight", "drift", "bridge")
	# Start on the same inbound trajectory. Both cuts hand back the same
	# transform and speed, including when the player skips the opening.
	opening = game.launch_target<0 and game.test_mode in ["", "flight", "arrival"]
	for fixture in ["docked","land","launch","autodock","stcam","chaseoff"]:
		if game.targs.has(fixture): opening = false
	if opening:
		mode = "cine"
		_outside()
		hud.letterbox = 1.0
		_opening(0.0)
	elif game.launch_target<0:
		_flight_hint()

func _flight_hint() -> void:
	hud.show_hint(Loc.t("hint_fly"), 10.0)
	say([{"s": "orin", "k": "c1_l1"}])

func _opening(delta: float) -> void:
	game.take_mouse()
	spd = throttle * vessel.spec.speed.x
	pit.tick(delta, Vector2.ZERO, 0.0, throttle)
	if t >= INTRO_END or Input.is_action_just_pressed("advance"):
		opening = false
		ship.position = Vector3.ZERO
		mode = "fly"
		_seat()
		hud.opening_alpha = 0.0
		_flight_hint()
	else:
		ship.position = ship.basis.z * (spd * (INTRO_END - t))
		hud.opening_alpha = smoothstep(.7,1.5,t) * (1.0 - smoothstep(3.8,4.7,t))
		if t < ORBIT_END: shots.orbit(t / ORBIT_END)
		else: shots.flyby((t - ORBIT_END) / (INTRO_END - ORBIT_END))
	_mfd()
	_radar()

func _make_windshield_fx() -> void:
	var field := QuadMesh.new()
	field.size = Vector2(1440, 616)
	jump_material = Mats.sm("ch01_jump")
	jump_field = Kit.mi(ship, field, jump_material, Vector3(0, 0, -140), Vector3.ZERO, Vector3.ONE, false)
	jump_field.visible = false
	# A separate light link lets a blue wash pass over the control surfaces
	# without leaking out through the pressure liner or changing the HUD.
	Spill.link(pit)
	for lamp: Light3D in vessel.interior_lights:
		lamp.light_cull_mask |= DASH_MASK
	# Screen spill follows the three upright displays. The short throw
	# reaches each button row, but not a neighbouring seat or the hull.
	for node: SubViewport in pit.find_children("*","SubViewport",true,false):
		var lcd := node.get_child(0) as Mfd
		if not lcd or lcd.kind not in ["main","planet","graph"]: continue
		var main := lcd.kind == "main"
		var lamp := _deck_source(node.get_parent(), Vector2(.87,.17) if main else Vector2(.36,.17),.75 if main else .64)
		lamp.name = "ScreenSpill"
		lamp.position = Vector3(0,-.048,.041)
		lamp.basis = Basis.looking_at(Vector3(0,-.51,1.),Vector3.UP)
		lamp.light_color = Color(.46,.78,1.) if lcd.kind != "graph" else Color(.55,.91,1.)
		lamp.light_energy = .102 if main else .045
		screen_lights.append(lamp)
	window_fill = _deck_source(pit,Vector2(3.45,1.26),5.95)
	window_fill.name = "CanopyReturn"
	window_fill.light_specular = .53
	var task := Kit.omni(pit,Vector3(.36,.42,-.38),Color(.85,.91,1.),.24,2.85)
	task.light_cull_mask = DASH_MASK
	task.light_volumetric_fog_energy = 0.
	task.light_specular = .18
	dash_light = Kit.omni(pit, Vector3(-0.35, 0.44, -0.81), Color(0.43, 0.74, 1.0), 0.0, 2.5)
	dash_light.light_cull_mask = DASH_MASK
	dash_light.light_specular = 0.4
	dash_light.light_volumetric_fog_energy = 0.0
	canopy_bounce=Spill.attach(dash_light)

func _deck_source(parent: Node3D, size: Vector2, reach: float) -> AreaLight3D:
	var source := AreaLight3D.new()
	source.area_normalize_energy = true
	source.area_size = size
	source.area_range = reach
	source.area_attenuation = 1.
	source.light_cull_mask = DASH_MASK
	source.light_indirect_energy = 0.
	source.light_volumetric_fog_energy = 0.
	source.distance_fade_enabled = true
	source.distance_fade_begin = 7.
	source.distance_fade_length = 3.
	parent.add_child(source)
	return source

func _window_response() -> void:
	if not pit.visible: return
	for lamp in screen_lights:
		lamp.visible = pit.screens_on and game.quality > 0
	# The world is visible through the lower arc of the windscreen.
	# Project its direction into that opening, clamping the light to the
	# sill even on a steep bank. The hangar shades it at the portal.
	var facing := pit.global_basis.transposed() * (planet_centre-pit.global_position).normalized()
	var orbit_mix := smoothstep(Station.PORTAL_Z-36.,Station.PORTAL_Z+18.,station.to_local(ship.global_position).z)
	var side := clampf(facing.x*2.1,-1.,1.)
	var h := clampf(.93+facing.y*1.14,.14,1.8)
	window_fill.position = Vector3(lerpf(-1.85,side*2.14,orbit_mix),lerpf(.81,h,orbit_mix),-2.74)
	window_fill.basis = Basis.looking_at(Vector3(0,-.44,.0)-window_fill.position,Vector3.UP)
	window_fill.light_color = Color(1.,.69,.425).lerp(Color(.43,.715,1.),orbit_mix)
	window_fill.light_energy = lerpf(1.74,3.25*smoothstep(-.82,.25,-facing.z),orbit_mix)

func _windshield_fx() -> void:
	var charge := clampf(jump_hold / 2.0, 0.0, 1.0)
	jump_field.visible = cam.current and (jumping or charge > 0.0)
	if jump_field.visible:
		jump_material.set_shader_parameter("charge", charge)
		jump_material.set_shader_parameter("elapsed", jump_t)
	var flash := 0.0
	if dock_state in ["enter", "out", "corridor"]:
		# Optical spill from the field, followed by the tunnel's overhead lights.
		var z := station.to_local(ship.global_position).z
		var tunnel := smoothstep(640, 675, z) * (1.0 - smoothstep(839, 865, z))
		flash = 1.65 * exp(-absf(z - Station.PORTAL_Z) * 0.075)
		flash += tunnel * (0.32 + 0.16 * sin(z * TAU / 48.0))
	Spill.apply(dash_light,canopy_bounce,charge,jump_t,0.,.19+flash)

func _make_rcs() -> void:
	# reaction-control thruster puffs: short white jets at the nose and tail quads
	var quad := QuadMesh.new(); quad.size = Vector2(1.8, 1.8)
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; mat.vertex_color_use_as_albedo = true
	var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 1)); gr.set_color(1, Color(1, 1, 1, 0)); gt.gradient = gr
	gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5)
	mat.albedo_texture = gt
	quad.material = mat
	var spots := [[Vector3(-2.6, 3.0, -44.0), Vector3.LEFT], [Vector3(2.6, 3.0, -44.0), Vector3.RIGHT], [Vector3(-9.8, 5.0, 28.0), Vector3.LEFT], [Vector3(9.8, 5.0, 28.0), Vector3.RIGHT], [Vector3(0, 11.6, -24.0), Vector3.UP], [Vector3(0, -1.3, 24.0), Vector3.DOWN]]
	for sp in spots:
		var p := GPUParticles3D.new()
		var pm := ParticleProcessMaterial.new()
		pm.direction = sp[1]; pm.spread = 10.0; pm.initial_velocity_min = 10.0; pm.initial_velocity_max = 16.0
		pm.gravity = Vector3.ZERO; pm.damping_min = 8.0; pm.damping_max = 12.0
		pm.scale_min = 0.6; pm.scale_max = 1.2
		var sc := CurveTexture.new(); var cv := Curve.new(); cv.add_point(Vector2(0, 0.4)); cv.add_point(Vector2(1, 2.6)); sc.curve = cv; pm.scale_curve = sc
		var ramp := GradientTexture1D.new(); var g2 := Gradient.new(); g2.set_color(0, Color(0.9, 0.95, 1.0, 0.55)); g2.set_color(1, Color(0.7, 0.8, 0.9, 0.0)); ramp.gradient = g2; pm.color_ramp = ramp
		p.process_material = pm; p.draw_pass_1 = quad
		p.amount = 24; p.lifetime = 0.6; p.emitting = false; p.local_coords = false
		p.position = sp[0]
		exterior.add_child(p)
		rcs.append(p)

func _fx(delta: float) -> void:
	# plume length follows throttle; RCS puffs fire while the hull is turning
	vessel.base_throttle = clampf(throttle,0.,1.)
	var q := ship.global_transform.basis.get_rotation_quaternion()
	var rate := rad_to_deg(last_q.angle_to(q)) / maxf(delta, 0.0001)
	last_q = q
	for i in rcs.size(): rcs[i].emitting = rate > 1.5 and fmod(t * 3.0 + i * 0.37, 1.0) < 0.45

func _adapt(delta: float):
	var camera := get_viewport().get_camera_3d()
	if not mood: mood = Mood.new(env, planetshine)
	var aboard := false
	if camera and camera != cam:
		var p := vessel.to_local(camera.global_position)
		aboard = absf(p.x)<9.9 and p.z> -50. and p.z<34. and p.y>-.75 and p.y<10.4
	_window_response()
	mood.tick(station, camera, delta, aboard)
	task_lights.tick(self,camera,delta)

func update(delta: float) -> void:
	if outbound:
		_street_optics(false)
		outbound.tick(delta)
		_adapt(delta)
		return
	_update_motion(delta)
	if not leg:
		_update_projections(delta)
	if not on_foot and not outbound and not leg:
		game.sfx.drive(-1. if dock_state == "docked" else clampf(absf(throttle),0.,1.))
		if dock_state in ["enter","corridor"] or (dock_state == "docked" and step < 4):
			game.sfx.scene("approach","docks","bridge","hub")
		elif dock_state == "out":
			game.sfx.scene("flight","drift","bridge")
	station.guiding = dock_state == "corridor" or dock_state == "enter"
	if station.guiding: station.inbound_z = station.to_local(vessel.global_position).z
	if dock_state == "enter" or dock_state == "out":
		station.track_berth(vessel.global_position)
	station.tick(delta)
	if dock_state == "docked":
		# The parked ship is below both streets. Keep its simulation and
		# collision shapes live, including while travelling in a lift.
		vessel.visible = not station.on_street
	# The pilot sees a fixed, shallow slice of the ship. With the 8192
	# atlas one orthographic map covers it without rendering the same
	# occluding hull into four overlapping cascades. Keep the full reach,
	# filtering and contact pass, and use cascades for all other cameras.
	var seated: bool = cam.current and game.quality >= 2
	var outdoor:bool=game.quality>=2 and not seated and dock_state=="docked" and (station.on_street or ext_cam.current)
	_street_optics(outdoor)
	var projection := DirectionalLight3D.SHADOW_ORTHOGONAL if seated else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	if sun_light.directional_shadow_mode != projection:
		sun_light.directional_shadow_mode = projection
	var reach := 235.0 if ext_cam.current else 30.0
	if outdoor:
		var lens:=get_viewport().get_camera_3d()
		if lens:reach=preload("res://scripts/micro_sun.gd").extended(235.,lens.fov,0.,lens.far)
	if sun_light.directional_shadow_max_distance != reach:
		sun_light.directional_shadow_max_distance = reach
		if game.quality >= 2:
			preload("res://scripts/micro_sun.gd").direct(sun_light,reach)
			sun_light.directional_shadow_mode = projection
	_fx(delta)
	if not leg:_windshield_fx()
	_update_bay()
	_floors()
	_adapt(delta)

func _update_bay() -> void:
	if not bay and game.quality >= 2 and not game.targs.has("bay_stock"):
		bay = BayLight.new(self)
	if bay: bay.tick(self)

func _update_projections(delta: float) -> void:
	var pilot: bool = cam.current and not on_foot and hud.mode=="fly"
	if pilot and not busy and not game.paused and not is_instance_valid(game.planet_panel):
		if Input.is_action_just_pressed("ab1"):pit.projections.toggle(1)
		if Input.is_action_just_pressed("ab2"):pit.projections.toggle(2)
	pit.projections.update_display(pit.data,t,delta,pilot)
	hud.fly.focus = pit.projections.focus
	if pilot:
		var optics := pit.projections
		hud.fly.relay_anchor = cam.unproject_position(optics.relay.global_position)
		hud.fly.ship_anchor = cam.unproject_position(optics.ship.global_position)

## Boots, hands and dust mark a wall by its height above the floor (shaders/relief.gdshaderinc), so tell the
## shaders where the floors are: the hangar's, the nearest deck's, and the ship's two while she stands level.
var floors := Vector4()
func _floors() -> void:
	const Levels = preload("res://scripts/relay_levels.gd")
	const NONE := -100000.0
	var view := get_viewport().get_camera_3d()
	if not view: return
	var base := station.global_position.y
	var level := dock_state == "docked"
	var now := Vector4(base + Station.HALL_Y0, base + Levels.LANDINGS[Levels.nearest(view.global_position.y - base)],
		vessel.global_position.y if level else NONE, vessel.global_position.y + 4.0 if level else NONE)
	if now.is_equal_approx(floors): return
	floors = now
	RenderingServer.global_shader_parameter_set("relief_floors", now)

func _update_motion(delta: float) -> void:
	bump_cd -= delta
	if dock_state!="":hull.tick(delta)
	if dock_state=="docked" and hull.integrity<100.:hull.repair(delta,true)
	for s in traffic: s.position += -s.global_transform.basis.z * 40.0 * delta
	if opening: _opening(delta); return
	if jumping: _jump(delta); _mfd(); return
	if game.targs.has("stcam"):
		var a: PackedStringArray = str(game.targs["stcam"]).split(","); var b: PackedStringArray = str(game.targs.get("stlook", "0,-140,300")).split(",")
		ext_cam.current = true; ext_cam.fov = float(game.targs.get("fov", "50"))
		ext_cam.global_position = station.to_global(Vector3(float(a[0]), float(a[1]), float(a[2])))
		ext_cam.look_at(station.to_global(Vector3(float(b[0]), float(b[1]), float(b[2]))), station.global_transform.basis.y)
	if dock_state=="" and flight_target>=0:
		if not leg:
			leg=preload("res://scripts/jump_flight.gd").new()
			leg.ch=self
			leg.target=flight_target
			add_child(leg)
		leg.tick(delta,game.take_mouse())
		spd=leg.speed
		throttle=leg.throttle
		return
	if Input.is_action_just_pressed("view") and dock_state in ["", "approach"]: _toggle_view()
	if on_foot: _foot_update(delta); _mfd(); return
	if dock_state == "docked":
		if game.targs.has("tcam"):
			# test: hold one of the landing cameras on the parked ship
			match str(game.targs["tcam"]):
				"wing": shots.wing(-1.0, 0.5)
				"leg": shots.gear(1.5)
				_: shots.parked(0.5)
			_mfd(); return
		if land_hold >= 0.0:
			# hold the pad camera while the suspension settles and the drive spools down
			land_hold += delta
			if land_hold < 2.36: shots.gear(1.0 + land_hold / 2.36)
			else: shots.parked(clampf((land_hold - 2.36) / 3.24, 0.0, 1.0))
		_mfd(); return
	if dock_state != "" and dock_state != "docked":
		game.take_mouse()
		if dock_state == "approach" and Input.is_action_just_pressed("interact"):
			_release_dock()
		else:
			_autopilot(delta)
		_mfd()
		_radar()
		return
	var md: Vector2 = game.take_mouse()
	if dock_state == "":
		_fly(delta, md)
	else:
		pit.tick(delta, Vector2.ZERO, 0.0, throttle)
	if chase_on: _chase(delta)
	_radar()
	var mouth := station.to_global(station.mouth)
	var d := ship.global_position.distance_to(mouth)
	if step == 0 and d < 2600.0:
		complete(0)
	if step <= 1 and dock_state == "" and d < 16000.0:
		# close to the approach lane the station's docking beam takes the ship by itself; further out, F asks for it
		var ad := ship.global_position.distance_to(_approach_point())
		if ad < 3500.0 and not manual_approach:
			if game.targs.has("autodock"): print("AUTODOCK engaged at %.0f m from the lane, %.1f s" % [ad, t])
			_begin_dock()
			hud.show_hint(Loc.t("c1_autocap"), 5.0)
			game.sfx.play("select", -4.0, 0.8)
		else:
			hud.prompt_txt = Loc.t("p_dock")
			if Input.is_action_just_pressed("interact"): _begin_dock()
	if step == 5:
		if Input.is_action_pressed("jump"):
			jump_hold += delta
			if jump_hold >= 2.0: _start_jump()
		else:
			jump_hold = maxf(0.0, jump_hold - delta)
	_mfd()

var chase_on := false
func _toggle_view() -> void:
	chase_on = not chase_on
	if chase_on:
		shots.name = ""
		ext_cam.current = true
	else:
		_seat()

func _chase(delta: float) -> void:
	shots.chase(ship.global_transform, chase_off, chase_look, delta, game.targs.has("chaseoff"))

func _outside() -> void:
	chase_on = false
	ext_cam.current = true
	hud.mode = "cine"
	hud.letterbox_target = 1.0

func _seat() -> void:
	shots.name = "pilot"
	chase_on = false
	cam.current = true
	hud.mode = "fly"
	hud.letterbox_target = 0.0

func _crossing(delta: float) -> void:
	shake = maxf(0.0, shake - delta)
	cam.rotation_degrees = Vector3(-7, 0, 0)
	cam.position = Vector3(sin(t * 28.0), sin(t * 35.0), 0) * shake * 0.019

# Sweep against the nose, centre and tail of the moving approach traffic.
# Positions have already advanced this frame, so compare in shuttle space.
func _avoid_traffic(next:Vector3,dt:float)->Vector4:
	var damage_speed:=0.
	for liner in traffic:
		if next.distance_to(liner.position)>50.+(spd+80.)*dt:continue
		var axis:Vector3=liner.global_basis.z
		var drift:Vector3=-axis*40.
		for part in [-5.6,0.,5.6]:
			var centre:Vector3=liner.position+axis*part
			var before:Vector3=ship.position-centre+drift*dt
			var after:=next-centre
			var travel:Vector3=after-before
			var length:=travel.length()
			if length<.0001:continue
			var direction:=travel/length
			var along:float=-before.dot(direction)
			var chord:=30.*30.-(before+direction*along).length_squared()
			if chord<=0. or along<0.:continue
			var enter:=maxf(0.,along-sqrt(chord))
			if enter>length:continue
			var normal:Vector3=(before+direction*enter).normalized()
			damage_speed=maxf(damage_speed,-travel.dot(normal)/dt)
			next+=normal*maxf(0.,30.03-after.dot(normal))
	return Vector4(next.x,next.y,next.z,damage_speed)

func _fly(delta: float, md: Vector2) -> void:
	if step == 5 and Input.is_action_pressed("jump"):
		_restore_cruise()
	elif not vessel.fixed_hull and Input.is_action_just_pressed("flight_profile"):
		vessel.set_mode("flight" if vessel.sweep_goal < 0. else "combat")
	var response := vessel.agility
	var rates: Vector3 = vessel.spec.rates
	if not vessel.fixed_hull: rates = rates.lerp(vessel.spec.attack,response)
	vstick += md * 0.0035
	vstick = vstick.limit_length(1.0)
	vstick = vstick.move_toward(Vector2.ZERO, delta * 0.35)     # gentle self-centring
	var roll_command := Input.get_axis("r", "l")
	# Opposed jets accelerate the roll, then reverse briefly to arrest it on release.
	vessel.roll_jets(clampf(roll_command - roll,-1.0,1.0))
	roll = lerpf(roll, roll_command, clampf(delta * lerpf(4.,6.5,response), 0, 1))
	if Input.is_action_pressed("f"): throttle = minf(throttle + delta * 0.4, 1.0)
	if Input.is_action_pressed("b"): throttle = maxf(throttle - delta * 0.4, 0.0)
	if vstick.y != 0.: ship.rotate_object_local(Vector3.RIGHT, -vstick.y * deg_to_rad(rates.x) * delta)
	if vstick.x != 0.: ship.rotate_object_local(Vector3.UP, -vstick.x * deg_to_rad(rates.y) * delta)
	if roll != 0.: ship.rotate_object_local(Vector3.BACK, roll * deg_to_rad(rates.z) * delta)
	hull.tick(delta)
	if hull.repair(delta,Input.is_action_pressed("reload") and throttle<.05):
		hud.show_hint(vessel.spec.name + "   /   Hull sealed",2.2)
	spd = lerpf(spd, throttle * lerpf(vessel.spec.speed.x,vessel.spec.speed.y,response) * hull.thrust(), clampf(delta * vessel.spec.response,0.,1.))
	var np := ship.position + -ship.global_transform.basis.z * spd * delta
	var nearby:=_avoid_traffic(np,delta)
	np=Vector3(nearby.x,nearby.y,nearby.z)
	var fixed := station.resolve(np, 22.0)
	if fixed.distance_to(np) > 0.01 or nearby.w>0.:
		var closing:=maxf(nearby.w,(-ship.global_basis.z).dot((np-fixed).normalized())*spd)
		if hull.strike(closing*.097)>0:
			hud.show_hint("Hull breach   /   %d%%   ·   Cut throttle and hold R to repair"%int(hull.integrity),4.)
		spd *= 0.3; throttle = minf(throttle, 0.15); shake = 0.6
		if bump_cd <= 0.0: game.sfx.play("explosion", -8.0, 1.6); bump_cd = 1.0; hud.vignette = 0.6
	if ship.position != fixed: ship.position = fixed
	shake = maxf(0.0, shake - delta)
	# head sway lives on the camera; the flight deck stays bolted to the hull
	sway = sway.lerp(Vector3(vstick.y * 1.4, vstick.x * 1.4, -roll * 1.2), delta * 4.0)
	cam.rotation_degrees = Vector3(-7.0, 0.0, 0.0) + sway
	cam.position = Vector3(sin(t * 1.3) * 0.003 + randf_range(-1, 1) * shake * 0.02, sin(t * 0.9) * 0.003 + randf_range(-1, 1) * shake * 0.02, 0.0)
	pit.tick(delta, vstick * 30.0, roll * 30.0, throttle)

func _mfd() -> void:
	var dd := pit.data
	var ready := step == 5 and dock_state == "" and not jumping
	var departure := dock_state == "out" or (dock_state == "docked" and not on_foot and step == 5)
	dd.jump_charge = clampf(jump_hold / 2.0, 0.0, 1.0)
	dd.throttle = throttle
	dd.outbound = ready or jumping
	var mouth := station.to_global(station.mouth)
	dd.dist = ship.global_position.distance_to(mouth)
	dd.speed = spd
	var attitude := ship.global_basis.get_euler()
	dd.bank = attitude.z
	dd.pitch = attitude.x
	dd.hull = hull.integrity*.01
	dd.repair = hull.service
	dd.bearing = fposmod(rad_to_deg(atan2(-ship.global_basis.z.x,ship.global_basis.z.z)),360.)
	dd.nav_target = "HIGH COUNCIL RELAY · BAY 3"
	var lp := ship.global_transform.affine_inverse() * mouth
	dd.align = Vector2(lp.x, -lp.y) / maxf(absf(lp.z), 1.0) * 4.0
	dd.dock_msg = {"": "DOCKING: CLEARED · BAY 3", "approach": "AUTOPILOT: APPROACH", "corridor": "GUIDE CHANNEL: LOCKED", "enter": "AUTOPILOT: FINAL", "docked": "CLAMPS ENGAGED", "out": "AUTOPILOT: DEPARTURE"}[dock_state]
	# The offline scan samples the mechanism's linear clock, including the lock stroke.
	dd.wing_fold = 0. if vessel.fixed_hull else vessel.sweep_travel
	if dock_state == "docked" and station.clamp_stroke < 1.0: dd.dock_msg = "CLAMPS CLOSING"
	if flight_target>=0:dd.nav_target=game.PlanetRoutes.WORLDS[flight_target]
	if departure: dd.dock_msg = "AUTOPILOT  ·  DEPARTURE"
	if dd.outbound:
		dd.nav_target = "OUTBOUND VECTOR"
		dd.dock_msg = "AUTO-CRUISE" if jumping else "CRUISE READY"
	if dock_state=="" and not jumping and hull.integrity<100.:
		dd.dock_msg="HULL %d%%   /   REPAIR %d%%"%[int(hull.integrity),int(hull.service*100.)]
	hud.fly.speed = dd.speed
	hud.fly.max_speed = dd.max_speed
	hud.fly.ship_name = dd.ship_name
	hud.fly.ship_role = vessel.spec.role.to_upper()
	hud.fly.throttle = dd.throttle
	hud.fly.stick = vstick if dock_state == "" else Vector2.ZERO
	hud.fly.pilot = dd.dock_msg if departure or dock_state in ["approach", "corridor", "enter"] or (dock_state=="" and hull.integrity<100. and not jumping) else ""
	if dock_state == "approach": hud.fly.pilot = "AUTO DOCK   /   F   RESUME MANUAL FLIGHT"
	if dock_state == "corridor" and short_hold >= 0.0:
		hud.fly.pilot = "CHANNEL LOCKED   /   HOLD SPACE TO SKIP TO TOUCHDOWN"
		if short_hold > 0.0: hud.fly.pilot = "SKIP TO TOUCHDOWN   /   %d%%" % int(minf(1.0, short_hold / SHORT_HOLD) * 100.0)
	hud.fly.departing = departure
	hud.fly.chase = chase_on
	hud.fly.view_allowed = dock_state in ["", "approach"]
	hud.fly.profile_allowed = not vessel.fixed_hull and dock_state == "" and not jumping and jump_hold == 0.
	hud.fly.combat = vessel.sweep_goal < 0.
	hud.fly.profile_motion = vessel.sweep_travel != vessel.sweep_goal
	hud.fly.jump_ready = ready
	hud.fly.charge = dd.jump_charge
	hud.fly.hull = dd.hull
	hud.fly.stage = dock_state
	hud.fly.distance = dd.dist
	if dock_state=="approach":
		var eye := ext_cam if chase_on else cam
		hud.fly.lock_point = Vector2.INF if eye.is_position_behind(mouth) else eye.unproject_position(mouth)
	dd.speaker = Loc.speaker("hale").to_upper() if hud.sub_spk == Loc.speaker("hale") and hud.sub_txt != "" else ""
	# The forward instruments use the projected approach vector. The
	# scanner's 3D blip array is only needed on ships with a scanner LCD.
	dd.power = [0.4 + throttle * 0.55, 0.55, 0.15, 0.3 + (jump_hold / 2.0 if step == 5 else 0.0) * 0.7]

func _radar() -> void:
	if hud.mode not in ["tp", "fleet"]: return
	var b := []
	var inv := ship.global_transform.affine_inverse()
	var rel: Vector3 = inv * relay_pos
	b.append([Vector2(rel.x, -rel.z), Color(0.93, 0.74, 0.32), "diamond"])
	for s in traffic:
		var r2: Vector3 = inv * s.global_position
		b.append([Vector2(r2.x, -r2.z), Color(0.4, 0.85, 1.0)])
	hud.blips = b

# ------------------------------------------------------------------ automatic docking
var ap_from: Transform3D
var ap_t := 0.0
var ap_vel := Vector3.ZERO
var manual_approach := false
const LANE_SPEED := 238.0
const THRESHOLD_SPEED := 64.0
const SHORT_HOLD := 0.8
var short_hold := -1.0

func _release_dock() -> void:
	# An explicit handover must survive the automatic capture radius.
	manual_approach = true
	dock_state = ""
	hud.marker = {"pos": station.to_global(station.mouth), "label": Loc.t("c1_relay"), "unit": "km", "dist": true}
	hud.show_hint("Manual flight   /   F   Request docking", 2.4)
	game.sfx.play("select", -6.0, 0.8)

func _restore_cruise() -> void:
	if vessel.sweep_goal < 0.: vessel.set_mode("flight")

func _begin_dock() -> void:
	_restore_cruise()
	short_hold = -1.0
	manual_approach = false
	vessel.roll_jets(0.0)
	vessel.port_clearance = true
	dock_state = "approach"; dock_t = 0.0
	hud.hint_t = 0.0
	hud.prompt_txt = ""
	vstick = Vector2.ZERO
	sway = Vector3.ZERO
	hud.marker = null
	if step == 0: complete(0)
	game.sfx.play("select")
	ap_vel = -ship.global_transform.basis.z * spd
	if not busy: say([{"s": "orin", "k": "c1_ap"}])

func _approach_point() -> Vector3:
	return station.to_global(station.corr_entry + Vector3(0, 0, 450))

var corr_cam := false

func _dock_target() -> Transform3D:
	var b := station.global_transform.basis.orthonormalized()
	return Transform3D(b, station.to_global(station.pad + Vector3(0, Vessel.GEAR_HEIGHT, 0)) + b * vessel.pilot_local)

func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

## station-local point -> world, for a ship origin (the pilot offset is added so the hull, not the seat, is on the line)
func _sp(v: Vector3) -> Vector3:
	return station.to_global(v) + station.global_transform.basis.orthonormalized() * vessel.pilot_local

var field_done := false

func _autopilot(delta: float) -> void:
	var prev := dock_t
	dock_t += delta
	var sb := station.global_transform.basis.orthonormalized()
	if dock_state == "out":
		_departure(delta, sb, prev)
		return
	var tgt := _dock_target()
	# Only offer the cut after channel lock. A held jump key from the
	# previous leg cannot activate it. Keep the real gear, clamps and
	# disembark sequence on both the first arrival and a return trip.
	var cut := false
	if dock_state == "corridor" or (dock_state == "enter" and short_hold > 0.0):
		if short_hold < SHORT_HOLD:
			if not Input.is_action_pressed("jump"): short_hold = 0.0
			elif short_hold >= 0.0: short_hold += delta
		if short_hold >= SHORT_HOLD:
			hud.fade_target = 1.0
			if hud.fade >= 0.99:
				cut = true
				hud.fade_target = 0.0
				short_hold = -1.0
				dock_state = "enter"
				dock_t = 17.4
				corr_cam = false
				field_done = true
				station.set_pad("approach")
				vessel.set_mode("landing", true)
				_outside()
	var hover := tgt.origin + sb.y * 9.0
	# inbound lane (starboard half of the tunnel) and outbound lane (port half)
	var in_portal := _sp(Vector3(18.0, Station.TUN_CY - 2.0, Station.PORTAL_Z + 40.0))
	var in_exit := _sp(Vector3(18.0, Station.TUN_CY - 2.0, Station.HALL_Z1 - 20.0))
	var flare_pt := _sp(Vector3(52.0, -172.0, 505.0))
	if dock_state == "approach":
		# steer toward the start of the approach lane: accelerate, cruise, brake; nose follows the velocity
		var ap := _approach_point()
		var to := ap - ship.global_position
		var dist := to.length()
		# Match the lane velocity on a straight-in pass. A side entry needs
		# more room to shed lateral velocity before joining the same lane.
		var axis := ap.direction_to(in_portal)
		var inline := clampf(to.normalized().dot(axis), 0.0, 1.0)
		var entry := lerpf(65.0, LANE_SPEED, inline * inline)
		var closing := minf(650.0, sqrt(entry * entry + 2.0 * 175.0 * dist))
		ap_vel = ap_vel.move_toward(to.normalized() * closing, 240.0 * delta)
		var before := ship.global_position
		ship.global_position += ap_vel * delta
		var look := ap_vel.normalized() if ap_vel.length() > 5.0 else axis
		look = look.lerp(axis, 1.0 - smoothstep(60.0, 570.0, dist)).normalized()
		if look.is_zero_approx(): look = axis
		var want_b := Basis.looking_at(look, sb.y if absf(look.dot(sb.y)) < 0.999 else sb.x)
		ship.global_basis = ship.global_basis.orthonormalized().slerp(want_b, 1.0 - exp(-delta * 2.4))
		spd = ap_vel.length()
		throttle = clampf(spd / vessel.spec.speed.x, 0.0, 1.0)
		pit.tick(delta, Vector2.ZERO, 0.0, throttle)
		if chase_on: _chase(delta)
		# Swept capture also works on a long frame, or after the pilot has
		# flown past the start of the lane and asked to dock from inside it.
		var cross := Geometry3D.get_closest_point_to_segment(ap, before, ship.global_position)
		var on_lane := Geometry3D.get_closest_point_to_segment(ship.global_position, ap, in_portal)
		if cross.distance_to(ap) < 30.0 or (on_lane.distance_to(ship.global_position) < 28.0 and -ship.global_basis.z.dot(axis) > 0.93):
			dock_state = "corridor"; dock_t = 0.0
			ap_from = ship.global_transform
			corr_cam = false; field_done = false
			say([{"s": "orin", "k": "c1_ch"}])
			game.sfx.play("select", -6.0)
	elif dock_state == "corridor":
		# Constant deceleration through the rings. Avoid crawling through
		# the last third of the corridor at nearly the threshold speed.
		var a0 := _approach_point()
		var a1 := in_portal
		var axis := (a1 - a0).normalized()
		var total := a0.distance_to(a1)
		var along := clampf((ship.global_position - a0).dot(axis), 0.0, total)
		var prog := along / total
		spd = sqrt(lerpf(LANE_SPEED * LANE_SPEED, THRESHOLD_SPEED * THRESHOLD_SPEED, prog))
		var np2 := ship.global_position + axis * spd * delta
		var foot := a0 + axis * (np2 - a0).dot(axis)
		ship.global_position = np2.lerp(foot, clampf(delta * 1.8, 0, 1))
		var want_b := Basis.looking_at(axis, sb.y)
		ship.global_transform.basis = Basis(ship.global_transform.basis.get_rotation_quaternion().slerp(want_b.get_rotation_quaternion(), clampf(delta * 1.6, 0, 1)))
		throttle = clampf(spd / vessel.spec.speed.x, 0.0, 1.0)
		pit.tick(delta, Vector2.ZERO, 0.0, throttle)
		cam.rotation_degrees = Vector3(-7.0, 0.0, 0.0) + Vector3(sin(t * 7.1) * 0.12, sin(t * 5.3) * 0.1, sin(t * 3.7) * 0.15)
		cam.position = Vector3(sin(t * 23.0) * 0.004, sin(t * 19.0) * 0.004, 0.0)
		if prog > 0.5 and prog < 0.86:
			if not corr_cam:
				corr_cam = true
				_outside()
				station.set_pad("approach")
				if not returning:say([{"s": "orin", "k": "c1_cfg"}])
			shots.rings(_ease((prog - 0.5) / 0.36))
		elif prog >= 0.86 and corr_cam:
			corr_cam = false
			_seat()
		elif chase_on: _chase(delta)
		if prog >= 0.999 or ship.global_position.distance_to(a1) < 3.0:
			dock_state = "enter"; dock_t = 0.0
			ap_from = ship.global_transform
	elif dock_state == "enter":
		# through the field, down the tunnel, out into the hall; flare and vector the drives, slide over pad 3,
		# gear down, a short final descent, touch and settle.
		var p: Vector3
		# Keep the sweep and field crossing at actuator speed. Shorten the
		# long slide over the pad while preserving the gear and touchdown cuts.
		dock_t += delta * 0.62 * smoothstep(7.55, 8.55, dock_t) * (1.0 - smoothstep(17.0, 17.8, dock_t))
		var ts := dock_t
		var T_TUN := 4.4; var T_FLARE := 9.4; var T_SLIDE := 14.4; var T_DOWN := 19.4
		if ts < T_TUN:
			p = ap_from.origin.lerp(in_exit, ts / T_TUN * (0.85 + 0.15 * ts / T_TUN))
		elif ts < T_FLARE:
			var u := (ts - T_TUN) / (T_FLARE - T_TUN)
			p = in_exit.lerp(flare_pt, 1.0 - (1.0 - u) * (1.0 - u))
		elif ts < T_SLIDE:
			p = flare_pt.lerp(hover, _ease((ts - T_FLARE) / (T_SLIDE - T_FLARE)))
		else:
			var u2 := clampf((ts - T_SLIDE) / (T_DOWN - T_SLIDE), 0.0, 1.0)
			p = hover.lerp(tgt.origin, lerpf(_ease(u2), 1.0 - (1.0 - u2) * (1.0 - u2), 0.75))
		# flare: nose up while braking out of the tunnel, a bank into the slide, a slow hover sway over the pad
		var flare := sin(clampf((ts - T_TUN) / (T_FLARE - T_TUN), 0.0, 1.0) * PI) * deg_to_rad(6.0)
		var bank := sin(clampf((ts - T_FLARE) / (T_SLIDE - T_FLARE), 0.0, 1.0) * PI) * deg_to_rad(-5.0)
		var sway := sin(ts * 1.3) * deg_to_rad(0.6) * clampf((ts - T_FLARE) * 0.5, 0.0, 1.0) * (1.0 - clampf((ts - T_DOWN + 1.0), 0.0, 1.0))
		# The vector drives damp residual roll while retaining commanded bank.
		vessel.lift_trim = clampf((bank-sway)/deg_to_rad(5.),-1.,1.)
		sway *= 1.0 - 0.70 * vessel.stabilization
		var attitude := Basis(sb.z, bank + sway) * Basis(sb.x, flare) * tgt.basis
		var centre := p - sb * vessel.pilot_local
		spd = 1.6 if cut else centre.distance_to(vessel.global_position) / maxf(0.0001, delta)
		ship.global_transform = Transform3D(attitude, centre + attitude * vessel.pilot_local)
		_field_crossing(centre, false)
		if ts > T_TUN + 0.2 and vessel.target["vtol"] < 0.5: vessel.set_mode("hover")
		if ts > T_FLARE + 2.0 and vessel.target["legs"] < 0.5: vessel.set_mode("landing")
		if ts < 1.6:
			if not cam.current: _seat()
			_crossing(delta)
		else:
			if not ext_cam.current: _outside()
			# Let the aft-facing camera clear the last tunnel light before the cut.
			const WING_CUT := 4.48
			const LOCK_CUT := 6.08
			if ts < WING_CUT: shots.reveal((ts - 1.6) / (WING_CUT - 1.6))
			elif ts < LOCK_CUT: shots.wing(-1.0, (ts - WING_CUT) / (7.55 - WING_CUT))
			elif ts < 7.55: shots.latch((ts - LOCK_CUT) / (7.55 - LOCK_CUT))
			elif ts < T_SLIDE: shots.traverse(_ease((ts - 7.55) / (T_SLIDE - 7.55)))
			elif ts < T_DOWN - 1.6: shots.descend((ts - T_SLIDE) / (T_DOWN - 1.6 - T_SLIDE))
			else: shots.gear((ts - (T_DOWN - 1.6)) / 1.6)
		if ts >= T_DOWN:
			dock_state = "docked"
			spd = 0.0; throttle = 0.0
			ship.global_transform = tgt
			vessel.touchdown()
			station.set_pad("landed")
			get_tree().create_timer(1.3).timeout.connect(func(): vessel.set_mode("landed"))
			get_tree().create_timer(1.9).timeout.connect(func(): vessel.set_engines(false))
			var tw := create_tween(); tw.tween_interval(0.6); tw.tween_method(station.set_clamps, 0.0, 1.0, 1.4)
			tw.tween_callback(func(): game.sfx.play("clamp_lock", -2.0))
			if returning:
				land_hold=.0
				get_tree().create_timer(4.,false).timeout.connect(_back_on_board)
				return
			complete(1)
			say([{"wait": 1.4}, {"s": "orin", "k": "c1_landed"}])
			land_hold = 0.0
			get_tree().create_timer(5.6).timeout.connect(_go_on_foot)

const LAUNCH_END := 22.8
const PILOT_RETURN := 20.55

func _field_crossing(centre: Vector3, outbound: bool) -> void:
	if field_done: return
	var z := station.to_local(centre).z
	if (outbound and z < Station.PORTAL_Z) or (not outbound and z > Station.PORTAL_Z): return
	field_done = true
	station.field_hit(centre)
	game.sfx.play("jump", -10.0, 1.6 if outbound else 1.4)
	shake = 0.4
	if not outbound: hud.vignette = 0.36

func _departure(delta: float, sb: Basis, prev: float) -> void:
	var ts := dock_t
	if prev == 0.0:
		vessel.set_engines(true)
		station.set_pad("launch")
		_outside()
		field_done = false
	# Dispatch each actuator command once, including on frames that straddle a cue.
	if prev < 0.6 and ts >= 0.6: vessel.set_mode("landing")
	if prev < 2.0 and ts >= 2.0: vessel.liftoff()
	if prev < 2.6 and ts >= 2.6: vessel.set_mode("hover")
	if prev < 13.9 and ts >= 13.9: vessel.set_mode("flight")

	# The ship rotates about its hull. Move off the wall a little on ascent
	# so the afterbody clears the maintenance gallery at maximum yaw.
	var grounded := station.pad + Vector3.UP * Vessel.GEAR_HEIGHT
	var lift := grounded + Vector3(-13, 16, 0)
	var lane := Vector3(-20, Station.TUN_CY - 2, 520)
	var slide := clampf((ts - 10.0) / 4.5, 0.0, 1.0)
	var yaw := PI * _ease((ts - 5.4) / 4.6)
	var bank := sin(slide * PI) * deg_to_rad(5.0)
	var local := grounded.lerp(lift, _ease((ts - 2.0) / 3.4)).lerp(lane, _ease(slide))
	# Match position and velocity at the tunnel entrance and at manual handoff.
	var run := Station.HALL_Z1 - lane.z
	var entry_speed := 2.0 * run / 3.5
	var exit_speed := 2.0 * (Station.PORTAL_Z + 700.0 - Station.HALL_Z1) / (LAUNCH_END - 18.0) - entry_speed
	if ts > 18.0:
		var dt := minf(ts, LAUNCH_END) - 18.0
		local.z = Station.HALL_Z1 + dt * lerpf(entry_speed, exit_speed, 0.5 * dt / (LAUNCH_END - 18.0))
	elif ts > 14.5:
		local.z += run * pow((ts - 14.5) / 3.5, 2.0)
	vessel.lift_trim = -bank/deg_to_rad(5.)
	var centre := station.to_global(local)
	var basis := sb * Basis(Vector3.BACK, bank) * Basis(Vector3.UP, yaw)
	spd = centre.distance_to(vessel.global_position) / maxf(0.0001, delta)
	ship.global_transform = Transform3D(basis, centre + basis * vessel.pilot_local)
	_field_crossing(centre, true)
	throttle = lerpf(0.15, exit_speed / vessel.spec.speed.x, _ease((ts - 13.9) / 6.5))
	pit.tick(delta, Vector2.ZERO, 0.0, throttle)
	if ts < 2.0: shots.ignition(ts / 2.0)
	elif ts < 3.6: shots.gear(2.0 + (ts - 2.0) / 1.6)
	elif ts < 10.0: shots.turn(_ease((ts - 3.6) / 6.4))
	elif ts < 13.65: shots.depart(_ease((ts - 10.0) / 3.65))
	elif ts < 16.15: shots.wing(1.0, (ts - 13.65) / 2.5)
	elif ts < PILOT_RETURN: shots.escape((ts - 16.15) / (PILOT_RETURN - 16.15))
	else:
		if not cam.current: _seat()
		_crossing(delta)
	if ts >= LAUNCH_END:
		vessel.port_clearance = false
		dock_state = ""
		game.take_mouse() # discard movement accumulated during the automatic sequence
		spd = exit_speed
		if flight_target<0:say([{"s": "orin", "k": "c1_l7"}])

## test hooks: the final approach from the portal / a lift-off from pad 3
func _test_land() -> void:
	hud.check(0)
	var sb := station.global_transform.basis.orthonormalized()
	var start := _sp(Vector3(18.0, Station.TUN_CY - 2.0, Station.PORTAL_Z + 40.0))
	if game.targs.has("farland"):
		start = _approach_point()
	ship.global_transform = Transform3D(sb, start)
	vessel.port_clearance = true
	vessel.set_mode("flight", true); vessel.set_engines(true)
	station.set_pad("approach")
	spd = 55.0; throttle = 0.1
	step = 1
	dock_state = "corridor" if game.targs.has("farland") else "enter"; dock_t = 0.0; field_done = false
	ap_from = ship.global_transform
	_seat()

## Test: fly in by hand from 6 km out along the approach line (no input) and let the beam catch the ship.
func _test_autodock() -> void:
	print("AUTODOCK start: ship spawned %.0f m from the approach point" % ship.global_position.distance_to(_approach_point()))
	var ap := _approach_point()
	var away := (ap - station.to_global(station.mouth)).normalized()
	ship.global_position = ap + away * 6000.0
	ship.look_at(ap, Vector3.UP)
	spd = 400.0; throttle = 0.6
	step = 1

func _test_launch() -> void:
	ship.global_transform = _dock_target()
	vessel.set_engines(false)
	vessel.port_clearance = true
	vessel.set_mode("landed", true)
	station.set_pad("landed")
	station.set_clamps(0.0)
	step = 5
	for i in step: hud.check(i)
	player = ship
	ext_cam.current = true; hud.mode = "cine"; hud.letterbox_target = 1.0
	dock_state = "docked"
	shots.parked(0.5)
	if game.targs.has("puff"):
		get_tree().create_timer(float(game.targs["puff"])).timeout.connect(func(): vessel.touchdown())
	get_tree().create_timer(float(game.targs.get("launch", "1.0"))).timeout.connect(func(): dock_state = "out"; dock_t = 0.0)

func _test_docked() -> void:
	# A title-screen launch can yield while preparing the station. Do not
	# let the landing timer activate a partially assembled district.
	while game.loading: await get_tree().process_frame
	ship.global_transform = _dock_target()
	vessel.set_engines(false)
	vessel.port_clearance = true
	vessel.set_mode("docked", true)
	station.set_pad("landed")
	station.set_clamps(1.0)
	if game.targs.has("noshadow"):
		for o in vessel.interior_lights: o.shadow_enabled = false
	dock_state = "docked"; spd = 0.0; throttle = 0.0
	step = 2
	for i in 2: hud.check(i)
	_go_on_foot()
	if game.targs.has("footpos") or game.targs.has("stpos") or game.targs.has("sltest"):
		get_tree().create_timer(1.0).timeout.connect(func():
			if game.targs.has("footpos"):
				var a: PackedStringArray = str(game.targs["footpos"]).split(",")
				pl.global_position = vessel.to_global(Vector3(float(a[0]), float(a[1]), float(a[2])))
			if game.targs.has("footyaw"): pl.face(float(game.targs["footyaw"]) + (rad_to_deg(ship.global_transform.basis.get_euler().y) if game.targs.has("footrel") else 0.0))
			if game.targs.has("stpos"):
				var b: PackedStringArray = str(game.targs["stpos"]).split(",")
				pl.global_position = station.to_global(Vector3(float(b[0]), float(b[1]), float(b[2])))
				if game.targs.has("stlook"):
					var c: PackedStringArray = str(game.targs["stlook"]).split(",")
					var dd: Vector3 = station.to_global(Vector3(float(c[0]), float(c[1]), float(c[2]))) - pl.global_position
					pl.face(rad_to_deg(atan2(-dd.x, -dd.z)))
			if game.targs.has("sltest"): shore.call("selftest", str(game.targs["sltest"])))

# ------------------------------------------------------------------ on foot: disembark, Commander, back to the helm
# Keep the unoccupied station separate from the live shore visit. In
# particular a direct planetary departure may never disembark at the relay.
var _prepared_shore: ShoreLeave
var _pilot_rig: Actor
var _commander: Actor

func _make_commander() -> Actor:
	return Actor.make("CH01_HALE", {"top": Color(0.16, 0.18, 0.22), "pants": Color(0.1, 0.1, 0.12), "hair": "short", "hair_col": Color(0.4, 0.4, 0.42), "coat": true, "height": 1.8, "skin": Color(0.62, 0.46, 0.38)})

func prepare_shore(loading) -> void:
	_prepared_shore = ShoreLeave.new()
	add_child(_prepared_shore)
	# Build the two rigs with the other station actors. The player's
	# camera and input are only attached when the pilot stands up.
	_pilot_rig = PlayerTP.pilot_rig()
	_commander = _make_commander()
	for actor in [_pilot_rig, _commander]:
		_prepared_shore.stage_branch(actor)
		add_child(actor)
	_pilot_rig.global_position = vessel.to_global(vessel.spawn_bridge)
	_commander.global_position = station.to_global(station.pad + Vector3(-22.0, 0.25, 58.0))
	if loading: await loading.step()
	await _prepared_shore.prepare(self, loading)

func _go_on_foot() -> void:
	land_hold = -1.0
	vessel.set_mode("docked")
	hud.fade_target = 1.0
	get_tree().create_timer(0.8).timeout.connect(func():
		on_foot = true
		bridge_mask = -1
		if _pilot_rig:
			remove_child(_pilot_rig)
			_pilot_rig.transform = Transform3D.IDENTITY
		pl = PlayerTP.make(game, {}, _pilot_rig)
		_pilot_rig = null
		pl.minimum_y = station.to_global(Vector3(0, -214., 0)).y
		pl.surface = "metal"
		add_child(pl)
		pl.spawn_at(vessel.to_global(vessel.spawn_bridge), rad_to_deg(ship.global_transform.basis.get_euler().y) + 180.0)
		player = pl
		hud.mode = "tp"; hud.letterbox_target = 0.0
		hud.fade_target = 0.0
		hud.radar_range = 80.0
		hud.marker = {"pos": vessel.to_global(vessel.spawn_ramp) + Vector3(0, 2.0, 0), "label": Loc.t("c1_ramp"), "dist": true}
		hud.show_hint(Loc.t("hint_move"), 8.0)
		game.sfx.drive()
		game.sfx.scene("cabin", "docks", "bridge", "hub")
		_spawn_hale()
		if shore == null:
			shore = _prepared_shore
			_prepared_shore = null
			if not shore:
				shore = ShoreLeave.new()
				add_child(shore)
				shore.prepare(self, null)
			shore.begin()
		# A top-level camera does not follow its parent to the bridge.
		# Give it a valid pose before the first render, even when the
		# timer fired after the player processing phase of this frame.
		pl.settle_camera()
		var fill := add_char_fill(pl.cam, 1.05)
		fill.light_volumetric_fog_energy = 0.0
		# Cap dark adaptation so signs and work lights keep their colour.
		set_auto_exposure(true, 84.0, 121.0, 0.32, 1.25))

func _spawn_hale() -> void:
	# Commander Hale waits on the deck off the ship's port bow
	var b := station.global_transform.basis
	hale_pos = station.to_global(station.pad + Vector3(-22.0, 0.25, 58.0))
	hale = _commander
	_commander = null
	if not hale:
		hale = _make_commander()
		add_child(hale)
	hale.global_position = hale_pos
	var key := Kit.omni(self, hale_pos + Vector3(1.6, 2.4, -1.7), Color(1.0, 0.79, 0.59), 1.25, 4.8, false)
	key.light_cull_mask = Actor.CHAR_LAYER
	key.light_volumetric_fog_energy = 0.0
	hale.look_at(vessel.to_global(vessel.spawn_ramp) * Vector3(1, 0, 1) + Vector3(0, hale_pos.y, 0), Vector3.UP)
	hale.add_collider()
	hale_i = add_interact(hale_pos, "p_talk", _talk_hale, 3.4)
	hale_i.on = false

var shore: ShoreLeave = null
var bridge_mask := -1

func _foot_update(delta: float) -> void:
	if shore: shore.tick(delta)
	# A mission departure owns the seat until a side trip is explicitly plotted.
	if trip_helm.is_empty():_add_trip_helm()
	trip_helm.on = pl and pl.control and (flight_target >= 0 or step < 4)
	if flight_target>=0:
		if not helm_i.is_empty():helm_i.on=false
		hud.marker={"pos":trip_helm.pos+Vector3.UP,"label":"KESTREL   /   HELM","dist":true}
	if hale and step==3 and not busy:hale_i.on=not hale.incapacitated()
	if pl and hale and step == 3:
		var offset := pl.global_position - hale.global_position
		if offset.length() < 6.0 and Vector2(offset.x, offset.z).length() > 0.1:
			hale.rotation.y = lerp_angle(hale.rotation.y, atan2(-offset.x, -offset.z), 1.0 - exp(-5.0 * delta))
	# inside the hull the player lives on render layer 3 with the interior, so station light can't reach them
	if pl:
		var lp := vessel.to_local(pl.global_position)
		# Match the pilot's one-way glazing while walking on the bridge.
		# The reflection pass also tags the shell with its own layer. Save
		# the original mask and leave other cameras (including lifts) alone.
		var eye := vessel.model.to_local(pl.cam.global_position)
		var on_bridge := eye.z > -41.5 and eye.z < -21. and absf(eye.x) < 8.1 and eye.y > 3.55 and eye.y < 9.9
		if on_bridge and bridge_mask < 0:
			bridge_mask = pl.cam.cull_mask
			pl.cam.cull_mask = bridge_mask & ~(2 | BayLight.SHIP)
		elif not on_bridge and bridge_mask >= 0:
			pl.cam.cull_mask = bridge_mask
			bridge_mask = -1
		var inside := absf(lp.x) < 5.6 and lp.y > -0.6 and lp.y < 12.0 and lp.z > -32.0 and lp.z < 41.0
		var want := 4 if inside else (1 | Actor.CHAR_LAYER)
		if int(pl.get_meta("lyr", 1)) != want:
			pl.set_meta("lyr", want)
			for g in pl.find_children("*", "GeometryInstance3D", true, false): (g as GeometryInstance3D).layers = want
	if flight_target<0 and step == 2 and pl and pl.global_position.y < vessel.global_position.y - 2.5:
		# stepped off the ramp onto the deck
		complete(2)
		hale_i.on = not hale.incapacitated()
		hud.marker = {"pos": hale_pos + Vector3(0, 2.3, 0), "label": Loc.t("spk_hale"), "dist": true}

func _talk_hale() -> void:
	if step != 3 or busy: return
	hale_i.on = false
	hud.marker = null
	say([{"s": "hale", "k": "c1_l2"}, {"s": "cap", "k": "c1_l3"}, {"s": "hale", "k": "c1_l4"}, {"s": "cap", "k": "c1_l5"}, {"s": "hale", "k": "c1_l6"},
		{"choice": ["On my way.", "Give me an hour on the relay first."], "then": [
			[{"s": "hale", "k": "Good. Kestrel's cleared to leave whenever you take the helm."}],
			[{"s": "hale", "k": "One hour. The concourse is through the big doors at the back of the hangar: customs, the Last Light, lifts up to the gallery. Don't make me come and find you."}, {"call": func(): if shore: shore.flags["hour"] = true}]]}], func():
		if flight_target>=0:plot_course(-1)
		complete(3)
		var helm := vessel.to_global(vessel.pilot_local + Vector3(0, -1.1, 0.9))
		helm_i = add_interact(helm, "p_helm", _take_helm, 1.6)
		hud.marker = {"pos": helm + Vector3(0, 1.0, 0), "label": Loc.t("c1_helm"), "dist": true})

func _take_helm() -> void:
	if step != 4: return
	helm_i.on = false
	hud.marker = null
	complete(4)
	hud.fade_target = 1.0
	get_tree().create_timer(0.8).timeout.connect(func():
		set_auto_exposure(false)
		on_foot = false
		# The pack survives takeoff and is used again on the outbound bridge.
		# Detach the view and its effect pools before destroying the walk camera.
		if shore and shore.cargo: shore.cargo.combat.leave_player()
		if pl: pl.queue_free(); pl = null
		player = ship
		cam.current = true; chase_on = false
		hud.mode = "fly"; hud.fade_target = 0.0
		game.sfx.scene("flight", "drift", "bridge")
		say([{"s": "orin", "k": "c1_undock"}] + (shore.departure_lines() if shore else []))
		vessel.set_mode("landed")          # ramp folds up and seals before the drive lights
		var tw := create_tween(); tw.tween_interval(2.6); tw.tween_method(station.set_clamps, 1.0, 0.0, 1.0)
		tw.tween_callback(func(): dock_state = "out"; dock_t = 0.0; game.sfx.play("jump", -14.0, 1.5)))

var land_hold := -1.0

func _start_jump() -> void:
	_restore_cruise()
	cruise_entry_speed = spd
	jumping = true; jump_t = 0.0
	hud.mode = "cine"
	hud.prompt_txt = ""
	cam.current = true
	chase_on = false
	complete(5)
	hud.marker = null
	game.sfx.play("jump")
	jump_hold = 2.0

func _jump(delta: float) -> void:
	jump_t += delta
	var pull := smoothstep(0.04, 1.93, jump_t)
	cam.fov = lerpf(74.0, 98.0, pull)
	cam.rotation_degrees = Vector3(-7.0 + pull * 3.0, 0, 0) + sway * (1.0 - pull)
	spd = lerpf(cruise_entry_speed, 1280.0, pull)
	throttle = 1.0
	ship.position += -ship.global_transform.basis.z * spd * delta
	cam.position = Vector3(sin(jump_t * 27), sin(jump_t * 32), 0) * 0.004 * sin(PI * pull)
	pit.tick(delta, Vector2.ZERO, 0.0, 1.0)
	if jump_t > 2.2:
		hud.flash_col = Color(0.85, 0.92, 1.0)
		hud.flash = smoothstep(2.2, 2.72, jump_t)
	if jump_t > 2.8:
		Spill.apply(dash_light,canopy_bounce,0.,0.,0.,.19)
		jumping = false
		jump_hold = 0.0
		jump_t = 0.0
		outbound = Outbound.new()
		add_child(outbound)
		outbound.begin(self)

func skip_step() -> void:
	if outbound:
		outbound.skip_step()
		return
	if step == 0:
		ship.global_position = station.to_global(station.mouth + Vector3(0, 0, 1800))
	elif step == 1 and dock_state == "":
		_begin_dock()
		ship.global_position = _approach_point() + Vector3(0, 0, 10)
	elif step == 2 and pl:
		pl.global_position = vessel.to_global(vessel.spawn_ramp) + station.global_transform.basis.z * 8.0 + Vector3(0, -1.2, 0)
	elif step == 3 and pl and not busy:
		pl.global_position = hale_pos + Vector3(1.5, 0.1, 1.5)
		_talk_hale()
	elif step == 4 and pl:
		_take_helm()
	elif step == 5 and dock_state == "" and not jumping:
		_start_jump()

func render_opts() -> Dictionary:
	return {"grade": "relay", "adaptive_detail": true, "exposure_boost": 1.0, "grain": 0.006, "vignette": .12, "fringe": 0.00009, "contact": 0.45, "contact_dist": 0.6, "contact_thick": 0.25}

# Optional planetary sorties borrow the Chapter 1 vessel and flight deck.
# Leave objectives, crew and inventory attached to this exact chapter.
var leg
var flight_target := -1
var trip_helm := {}
var trip_marker
var returning := false
var boarded: PlayerTP
var saved_pose := Transform3D.IDENTITY
var saved_speed := 0.
var saved_throttle := 0.
var free_flight := false

func plot_course(id:int) -> void:
	if flight_target<0 and id>=0:
		trip_marker=hud.marker
		free_flight=game.launch_target>=0
		saved_pose=ship.global_transform
		saved_speed=spd
		saved_throttle=throttle
		jump_hold=.0
	flight_target=id
	hud.planned_port=game.PlanetRoutes.WORLDS[id] if id>=0 else ""
	if id<0:
		if leg:
			stow_flight()
			if boarded:
				return_from_trip()
				return
		if not trip_helm.is_empty():trip_helm.on=false
		if not helm_i.is_empty():helm_i.on=step==4
		hud.marker=trip_marker
		hud.show_hint("Course cleared",2.)
		return
	if leg:leg.plot_course(id)
	if on_foot:
		if trip_helm.is_empty():_add_trip_helm()
		trip_helm.on=true
		if not helm_i.is_empty():helm_i.on=false
		hud.show_hint("Return to the flight deck   /   F   Take the helm",6.)
	else:
		hud.marker=null
		game.take_mouse()

func _add_trip_helm() -> void:
	var seat:=vessel.to_global(vessel.pilot_local+Vector3(0,-1.1,.9))
	trip_helm=add_use(seat,_trip_label,_use_trip_helm,2.4)

func _trip_label() -> String:
	if flight_target<0:return "Kestrel   /   Plan flight"
	return "Pilot Kestrel to "+game.PlanetRoutes.WORLDS[flight_target].capitalize()

func _use_trip_helm() -> void:
	if flight_target>=0:
		_board_for_trip()
		return
	game.open_planets()
	if is_instance_valid(game.planet_panel):
		game.planet_panel.begin_boarding(_board_for_trip)

func _board_for_trip() -> void:
	if not on_foot or not pl or flight_target<0 or not pl.control:return
	hud.hint_t=0.
	trip_helm.on=false
	pl.control=false
	hud.marker=null
	hud.fade_target=1.
	await get_tree().create_timer(.72,false).timeout
	on_foot=false
	boarded=pl
	pl=null
	boarded.hide()
	boarded.process_mode=Node.PROCESS_MODE_DISABLED
	if shore and shore.cargo:shore.cargo.combat.leave_player()
	set_auto_exposure(false)
	player=ship
	_seat()
	hud.fade_target=.0
	hud.radar_range=4000.
	game.sfx.scene("flight","drift","bridge")
	vessel.set_mode("landed")
	var tw:=create_tween()
	tw.tween_interval(2.6)
	tw.tween_method(station.set_clamps,1.,0.,1.)
	tw.tween_callback(func():
		dock_state="out"
		dock_t=.0
		game.sfx.play("jump",-14.,1.5))

func _home_reflections():
	for coating:ShaderMaterial in vessel.coatings.values():
		coating.set_shader_parameter("relay",true)
		if coating.get_shader_parameter("finish")!=1:continue
		coating.set_shader_parameter("orbital_body",home_body)
		coating.set_shader_parameter("orbital_key",home_sun)
		coating.set_shader_parameter("orbital_destination",-1)

func stow_flight() -> void:
	if leg:leg.queue_free()
	leg=null
	flight_target=-1
	hud.planned_port=""
	jump_field.hide()
	jump_material.set_shader_parameter("veil",1.)
	pit.data.erase("vector_error")
	pit.data.erase("destination")
	_home_reflections()
	Spill.apply(dash_light,canopy_bounce,0.,0.,0.,.19)
	cam.fov=74.
	ext_cam.fov=50.
	cam.position=Vector3.ZERO
	cam.rotation_degrees=Vector3(-7.,0.,0.)
	roll=0.
	vstick=Vector2.ZERO
	for x in orbit:x.show()
	station.show()
	for x in traffic:x.show()
	hud.show()
	_seat()

func return_from_trip() -> void:
	game.take_mouse()
	hud.marker=trip_marker
	if boarded or free_flight:
		returning=boarded!=null
		relay_entry()
	else:
		ship.global_transform=saved_pose
		spd=saved_speed
		throttle=saved_throttle
		_seat()
		hud.show_hint("Relay orbit   /   Flight controls restored",3.)

func relay_entry() -> void:
	short_hold = -1.0
	if not returning:
		hud.check(0)
		step=1
	ship.global_transform=Transform3D(station.global_basis.orthonormalized(),_approach_point())
	vessel.set_mode("flight",true)
	vessel.set_engines(true)
	station.set_pad("approach")
	dock_state="corridor"
	field_done=false
	corr_cam=false
	dock_t=.0
	ap_from=ship.global_transform
	_seat()
	spd=LANE_SPEED
	throttle=spd/650.
	jump_hold=0.

func _back_on_board() -> void:
	returning=false
	land_hold=-1.
	vessel.set_mode("docked")
	pl=boarded
	boarded=null
	player=pl
	pl.process_mode=Node.PROCESS_MODE_INHERIT
	pl.show()
	pl.control=true
	pl.global_position=vessel.to_global(vessel.spawn_bridge)
	pl.velocity=Vector3.ZERO
	pl.face(rad_to_deg(ship.global_basis.get_euler().y)+180.)
	pl.cam.make_current()
	on_foot=true
	if not helm_i.is_empty():helm_i.on=step==4
	hud.mode="tp"
	hud.letterbox_target=0.
	hud.radar_range=80.
	hud.marker=trip_marker
	hud.show_hint("Bay 3   /   Welcome back aboard",3.)
	set_auto_exposure(true,84.,121.,.32,1.25)
	game.take_mouse()
	game.sfx.drive()
	game.sfx.scene("cabin","docks","bridge","hub")
