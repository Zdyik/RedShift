extends RefCounted
## Bay 3 and the ring streets, high quality only. The native AA policy stays with Game.
const Hybrid = preload("res://addons/rs_hybrid/hybrid.gd")
const SHIP := 1 << 19
var effect: Hybrid
var mirror: SubViewport
var reflected: Camera3D
var camera: Camera3D
var saved: Compositor
var key := ""
var quality := -1
var fills: Array[OmniLight3D] = []
var base_materials := {}
var baked_materials := {}
var deck_defaults := {}
var cabin_lamps := {}
var terrace_bias: float
var terrace_size: float
var inside := false
var street_facet := -1000
var local_light := -1
var mirror_env: Environment

func _init(ch):
	terrace_bias = ch.station.city.terrace_sun.shadow_normal_bias
	terrace_size = ch.station.city.terrace_sun.light_angular_distance
	# Rapid turns from the cabin to the garden or the market should not
	# carry a bright aerosol trail. Keep the outside of the relay clear.
	ch.env.volumetric_fog_temporal_reprojection_amount=.72
	ch.env.volumetric_fog_anisotropy=.44
	# The terrace has its own shadow atlas allocation, separate from the ship.
	preload("res://scripts/micro_sun.gd").direct(ch.station.city.terrace_sun,170.)
	for lamp: Light3D in ch.vessel.interior_lights:
		if lamp is OmniLight3D and lamp.shadow_enabled:
			cabin_lamps[lamp] = Vector3(lamp.light_size, lamp.distance_fade_shadow, lamp.distance_fade_length)
	_cabin(ch.vessel)
	for plate: ShaderMaterial in ch.station.deck_materials:
		deck_defaults[plate] = [plate.get_shader_parameter("rough"),plate.get_shader_parameter("grime"),plate.get_shader_parameter("groove")]
	if RenderingServer.get_current_rendering_method() != "forward_plus" or not RenderingServer.get_rendering_device(): return
	effect = Hybrid.new()
	effect.steps = 24
	effect.strength = .17
	effect.distance_m = 46.
	effect.history_weight = .67
	effect.reference = ch.station.global_transform.affine_inverse()
	if not ch.game.targs.has("no_plane"): _make_mirror(ch)

func _lamp_quality(ch, high: bool):
	# Keep the authored bias on the shorter terrace cascades.
	ch.station.city.terrace_sun.shadow_normal_bias = .51 if high else terrace_bias
	ch.station.city.terrace_sun.light_angular_distance = .89 if high else terrace_size
	ch.station.city.terrace_sun.shadow_blur = 1.15 if high else 1.
	for lamp: OmniLight3D in cabin_lamps:
		var base: Vector3 = cabin_lamps[lamp]
		var side := absf(lamp.position.x) > .85
		var cove := lamp.position.z > -24. and lamp.position.z < 16. and lamp.position.y > 4. and absf(lamp.position.x) < 1.28
		lamp.light_size = (.086 if side else .18) if high and cove else (0. if high and side else base.x)
		lamp.distance_fade_shadow = minf(base.y, 5.0 if side else 7.25) if high else base.y
		lamp.distance_fade_length = 3.75 if high else base.z

func _make_mirror(ch):
	# Keep the deck itself and the cabin out of the reflected pass.
	ch.cam.cull_mask &= ~SHIP
	for part: MeshInstance3D in ch.vessel.model.find_children("*","MeshInstance3D",true,false):
		if part.layers == 0 or part.layers & 4 or part.is_in_group("engine_glow"): continue
		part.layers |= SHIP
	for clamp_arm in ch.station.clamps:
		var base: Node3D = clamp_arm.head.get_parent()
		base.layers |= SHIP
		for part in base.find_children("*","MeshInstance3D",true,false):
			part.layers |= SHIP
	for part: GeometryInstance3D in ch.get_tree().get_nodes_in_group(&"street_reflector"):
		if ch.station.city.is_ancestor_of(part): part.layers |= RingCity.StreetLights.MIRROR
	mirror = SubViewport.new()
	mirror.name = "PadMirror"
	mirror.transparent_bg = true
	mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	mirror.positional_shadow_atlas_size = 0
	mirror.use_hdr_2d = true
	ch.add_child(mirror)
	reflected = Camera3D.new()
	reflected.cull_mask = SHIP
	reflected.compositor = Compositor.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.60,.65,.71)
	env.ambient_light_energy = .3
	mirror_env = env
	reflected.environment = env
	mirror.add_child(reflected)
	reflected.current = true

# Test the virtual hull and pad clamps below the deck. The bounds include
# deployed wings, landing gear and a margin for roughness and normal offsets.
func _in_mirror(active: Camera3D, ch, deck: Vector3) -> bool:
	# The folded model spans 36.1 m. Allow the whole sweep while in motion.
	var half_span := 24. if ch.dock_state == "docked" else 52.
	var planes := active.get_frustum()
	if _reflected_box(planes, deck.y, ch.vessel.global_transform, Vector3(0.,4.5,-2.), Vector3(half_span,15.5,62.)):
		return true
	var pad: Transform3D = ch.station.global_transform
	pad.origin = deck
	return _reflected_box(planes, deck.y, pad, Vector3(0.,6.,0.), Vector3(24.,9.,42.))

# Project the local half extents onto each plane. A world-aligned box
# overestimates the width of the long hull when the station is rotated.
func _reflected_box(planes: Array[Plane], height: float, pose: Transform3D, offset: Vector3, extent: Vector3) -> bool:
	var center := pose * offset
	center.y = 2.0 * height - center.y
	var axes := pose.basis.transposed() * Basis.FLIP_Y
	for plane in planes:
		if plane.distance_to(center) > (axes * plane.normal).abs().dot(extent):
			return false
	return true

func _reflect(active: Camera3D, ground: Transform3D, street: bool):
	var size := Vector2i(active.get_viewport().get_visible_rect().size)
	var target := Vector2i(Vector2(size)*minf(.5,960.0/maxi(1,size.x)))
	if mirror.size != target: mirror.size = target.maxi(2)
	reflected.cull_mask = RingCity.StreetLights.MIRROR if street else SHIP
	mirror_env.ambient_light_energy = 0. if street else .3
	var pose := ground.affine_inverse() * active.global_transform
	# Flip the camera's vertical axis too, keeping its basis right-handed.
	pose.origin.y = -pose.origin.y
	pose.basis = Basis.FLIP_Y * pose.basis * Basis.FLIP_Y
	reflected.global_transform = ground * pose
	reflected.fov = active.fov
	reflected.near = active.near
	reflected.far = 58. if street else 360.
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS

# Match the collision slab under the eye, including the gravity rotation
# and the offset of each residential tier. Don't capture a whole city for
# dry gardens, upper floors or isolated shop interiors.
func _street_plane(ch, eye: Vector3, level: int) -> Transform3D:
	var shift := RingCity.Levels.shift(level)
	var angle := atan2(eye.x, Station.AY + shift.y - eye.y)
	var segment := roundi(rad_to_deg(angle) / RingCity.STEP)
	if street_facet != segment:
		street_facet = segment
		effect.reset_history()
	var radius := RingCity.TF - RingCity.PAVING if level == 2 else RingCity.LF - (.04 if level > 3 else 0.)
	var plane := RingCity.Tf(segment * RingCity.STEP, radius, 0.)
	plane.origin += shift
	return plane

func _quality(ch):
	quality = ch.game.quality
	var high := quality >= 2
	_lamp_quality(ch, high)
	for lamp in fills:
		lamp.visible = high
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 23.
		lamp.distance_fade_length = 9.
	var interior := ch.vessel.model.find_child("Interior",true,false) as MeshInstance3D
	for i in base_materials:
		interior.set_surface_override_material(i,baked_materials[i] if high else base_materials[i])
	for paint: ShaderMaterial in ch.vessel.coatings.values():
		paint.set_shader_parameter("bay_coat",high)
	for plate: ShaderMaterial in deck_defaults:
		var values: Array = [(.364 if plate == ch.station.landing_plate else .52),.46,1.36] if high else deck_defaults[plate]
		plate.set_shader_parameter("rough",values[0])
		plate.set_shader_parameter("grime",values[1])
		plate.set_shader_parameter("groove",values[2])

func tick(ch):
	if quality != ch.game.quality: _quality(ch)
	var active: Camera3D = ch.get_viewport().get_camera_3d()
	if not active: return
	var p: Vector3 = ch.station.to_local(active.global_position)
	var eye: Vector3 = ch.vessel.to_local(active.global_position)
	var cabin: bool = quality >= 2 and absf(eye.x)<9.9 and eye.z>-50 and eye.z<34 and eye.y>-.75 and eye.y<10.4
	var city: RingCity = ch.station.city
	var level := 2 if city.zone == "canyon" else (city.residential_deck(p) if city.zone == "terrace" else -1)
	if active.cull_mask == preload("res://scripts/relay_lift.gd").INSIDE: level = -1
	var rig := (1 if cabin else maxi(0,level)) if quality >= 2 else -1
	if rig != local_light or cabin != inside:
		local_light = rig
		inside = cabin
		if quality >= 2:
			ch.env.ssil_radius = 1.56 if inside else (2.18 if level>=2 else 4.)
			ch.env.ssil_intensity = 1.25 if inside else (1.18 if level==2 else 1.1)
		# Only the ship's own lamps reach the cabin, and none of them reach the deck.
		if ch.lamp_shadows: ch.lamp_shadows.layers = 4 | ch.DASH_MASK if inside else 1
	# Aft of the bridge every room has a lamp the size of its ceiling with a shadow map of its own. Traced ones on top
	# of that only leave smudges along the ceilings, where the rays graze the fittings.
	# The soffit over the windows of dock control takes them just as badly.
	var gallery := absf(p.x)<101. and p.y>-156. and p.y<-141. and p.z>190. and p.z<214.5
	if ch.lamp_shadows: ch.lamp_shadows.effect.enabled = quality >= 2 and not gallery and not (cabin and eye.z > -24.5)
	if not effect: return
	var in_bay := absf(p.x)<Station.HALL_X and p.y>Station.HALL_Y0 and p.y<Station.HALL_Y1 and p.z>Station.HALL_Z0 and p.z<Station.HALL_Z1
	var street := level >= 2 and not cabin
	var use_fx: bool = quality >= 2 and (in_bay or street) and not cabin and not effect._failed and active != ch.cam
	var context := level if street and use_fx else 0
	if effect.context_id != context:
		effect.context_id = context
		effect.strength = .32 if context==2 else (.205 if context>2 else .17)
		effect.distance_m = 31. if context else 46.
		effect.history_weight = .56 if context else .67
		effect.reset_history()
	var next: Camera3D = active if use_fx else null
	if camera != next:
		if is_instance_valid(camera): camera.compositor = saved
		camera = next
		saved = null
		ch.env.ssr_enabled = quality >= 1 and not use_fx
		if camera:
			saved = camera.compositor
			var prior: Compositor = saved if saved else ch.world_env.compositor
			var pass_list := Compositor.new()
			if prior: pass_list.compositor_effects = prior.compositor_effects.duplicate()
			var effects := pass_list.compositor_effects
			effects.append(effect)
			pass_list.compositor_effects = effects
			camera.compositor = pass_list
			effect.reset_history()
	if mirror:
		var deck: Vector3 = ch.station.to_global(ch.station.pad)
		var ground := Transform3D(Basis.IDENTITY, deck)
		var draw := false
		if use_fx and street:
			var plane := _street_plane(ch, p, level)
			var height := (plane.affine_inverse() * p).y
			draw = height > .08 and height < 14. and (level==2 or p.z>558.) and city.blocks.interior_deck<0
			ground = ch.station.global_transform * plane
		elif use_fx:
			draw = _in_mirror(active,ch,deck)
		if draw:
			_reflect(active,ground,street)
			if not effect.planar: effect.planar = mirror.get_texture()
		elif effect.planar:
			# The hybrid pass still traces wall lights and nearby props.
			effect.planar = null
			mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var shot := String(ch.shots.name) if use_fx else ""
	if key != shot:
		key = shot
		if use_fx: effect.reset_history()

# Static one-bounce field on the two decks. ShipModel caches materials by
# name, so bind the volume on local overrides only.
func _cabin(ship: Vessel):
	var volume := preload("res://assets/models/kestrel_bounce.res")
	var interior := ship.model.find_child("Interior",true,false) as MeshInstance3D
	for i in interior.mesh.get_surface_count():
		var source := interior.get_surface_override_material(i) as ShaderMaterial
		if not source: continue
		var floor_panel := source.shader == preload("res://shaders/floor.gdshader")
		if not floor_panel and source.shader != preload("res://shaders/ship.gdshader"): continue
		var finish := source.duplicate() as ShaderMaterial
		finish.set_shader_parameter("cabin_rgb",volume)
		finish.set_shader_parameter("cabin_gain",2.83 if floor_panel else 1.84)
		base_materials[i] = source
		baked_materials[i] = finish
	# Give moving characters and bridge fixtures a diffuse return as well.
	for lamp: Light3D in ship.interior_lights:
		if not lamp is OmniLight3D: continue
		var pos := lamp.position
		var bridge := pos.z < -24
		var hold := pos.y < 3.5
		if not bridge and not hold and (absf(pos.x)>.5 or pos.y<6.65): continue
		var colour := lamp.light_color.lerp(Color(.80,.90,1.),.31 if bridge or hold else .17)
		var lift := Vector3(pos.x*.75, .38 if hold else 4.36, pos.z)
		var bounce := Kit.omni(ship.model,lift,colour,lamp.light_energy*(.41 if hold else .34),4.4 if hold else 3.85)
		bounce.light_cull_mask = (4 | Actor.CHAR_LAYER) if bridge or hold else Actor.CHAR_LAYER
		bounce.light_specular = 0.
		bounce.light_indirect_energy = 0.
		bounce.light_volumetric_fog_energy = 0.
		bounce.omni_attenuation = .72
		fills.append(bounce)
	# Consoles emit on the mesh but the indirect solver only tracks lights.
	# Approximate their spill onto the alcoves, the reactor well and door jambs.
	for side in [-1.,1.]:
		for z in [4.,8.5,13.]:
			_spill(ship,Vector3(3.69*side,1.56,z),Color(.78,.89,1.),.62,2.6)
		_spill(ship,Vector3(2.27*side,1.94,16.51),Color(.53,.833,1.),.108,1.12)
		_spill(ship,Vector3(4.91*side,4.96,-28.45),Color(.52,.80,1.),1.74,3.15)
		_spill(ship,Vector3(1.18*side,1.65,8),Color(.22,.61,1.),1.8,3.9)
	for z in [-20.,-14.,-8.,-2.,4.,10.]:
		_spill(ship,Vector3(0.,4.29,z),Color(.80,.90,.97),.43,2.85)

func _spill(ship: Vessel,pos: Vector3,tint: Color,energy: float,radius: float):
	var fill := Kit.omni(ship.model,pos,tint,energy,radius)
	fill.light_cull_mask = 4 | Actor.CHAR_LAYER
	fill.light_specular = .055
	fill.light_volumetric_fog_energy = 0.
	fill.light_indirect_energy = 0.
	fill.omni_attenuation = .78
	fills.append(fill)
