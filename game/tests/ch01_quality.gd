extends SceneTree
## Live graphics regression. Use the normal graphics tab and preserve the user profile.
## godot --path game --script res://tests/ch01_quality.gd -- test=relay ch=1 docked=1 q=0
var game
var ch
var faults := 0
var signatures := {}

func _initialize():
	run.call_deferred()

func check(ok: bool, what: String):
	if not ok:
		faults += 1
		printerr("QUALITY FAIL ",game.quality," ",what)

func key(code: Key):
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	root.push_input(event)
	event.pressed = false
	root.push_input(event)
	await process_frame

func count(mm: MultiMesh) -> int:
	return mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count

# Both walkway and lawn are shapes of the same curved collision body.
# Probe them through the same ray query used by the revolver and hammer.
func verify_materials():
	var combat = ch.shore.cargo.combat
	var previous: String = ch.pl.surface
	for site in [[Vector3(7.,190.34,430.),"stone"],[Vector3(10.,190.34,413.),"green"],[Vector3(68.,-204.56,398.),"metal"],
			[Vector3(3.,-49.67,374.),"stone"],[Vector3(24.,-36.84,422.7),"metal"],
			[Vector3(-16.,650.34,409.),"sand"],[Vector3(-16.,880.34,409.),"snow"],
			[Vector3(2.,650.34,409.),"stone"],[Vector3(2.,880.34,409.),"stone"],
			[Vector3(2.,650.34,464.),"metal"],[Vector3(2.,880.34,464.),"metal"]]:
		var pos: Vector3 = ch.station.to_global(site[0])
		var up: Vector3 = ch.station.global_basis.y
		var hit: Dictionary = combat.ray(pos+up,pos-2.*up,[ch.pl.get_rid()])
		check(not hit.is_empty(), "material ray " + site[1])
		for standing_on in ["green","metal","snow"]:
			ch.pl.surface=standing_on
			check(combat.surface_of(hit)==site[1], "impact " + site[1] + " from " + standing_on)
	ch.pl.surface=previous

func verify_berth(q: int):
	var station: Station = ch.station
	check(station.bay_lights.size()==2, "paired berth floods")
	for lamp: SpotLight3D in station.bay_lights:
		check(lamp.shadow_enabled and (lamp.light_size>0.)==(q==2), "flood penumbra")
		check(lamp.shadow_caster_mask==Vessel.OUTSIDE_MASK, "flood layers")
	var panels := station.find_children("PlateReturn*", "AreaLight3D", true, false)
	check(panels.size()==3, "deck return panels")
	for panel: AreaLight3D in panels:
		check(-panel.basis.z.dot(Vector3.UP) > .999, "upward deck light")
		check(panel.light_cull_mask==Vessel.OUTSIDE_MASK and not panel.shadow_enabled, "deck return layers")
		check(panel.light_indirect_energy==0. and not panel.is_in_group(&"gi_source"), "no repeated bounce")
	var work := get_nodes_in_group(&"berth_task_light")
	check(work.size()==2, "inspection and power cart lights")
	work.append(station.service_key)
	for lamp: Light3D in work:
		check(lamp.shadow_enabled==(q==2), "work shadows "+str(lamp.name))
		check(lamp.distance_fade_enabled and lamp.distance_fade_shadow<lamp.distance_fade_begin, "shadow fade")
		check(lamp.light_cull_mask==Vessel.OUTSIDE_MASK and lamp.shadow_caster_mask==Vessel.OUTSIDE_MASK, "work layers")
		check(lamp.light_indirect_energy==0. and not lamp.is_in_group(&"gi_source"), "work bounce")

func verify_interiors(q: int):
	var inside: RelayInteriors = ch.station.interiors
	var keys := get_nodes_in_group(preload("res://scripts/relay_lighting.gd").GROUP)
	var in_gallery := false
	var in_hall := false
	var in_rooms := false
	for lamp: SpotLight3D in keys:
		check(inside.is_ancestor_of(lamp), "interior light parent")
		check(lamp.shadow_enabled==(q==2) and lamp.light_size>0., "passenger shadow preset")
		check(lamp.light_cull_mask==Vessel.OUTSIDE_MASK and lamp.shadow_caster_mask==Vessel.OUTSIDE_MASK, "passenger layers")
		check(lamp.light_indirect_energy==0. and not lamp.is_in_group(&"gi_source"), "passenger bounce")
		check(lamp.distance_fade_enabled and lamp.distance_fade_shadow<lamp.distance_fade_begin, "passenger fade")
		check(lamp.spot_range>0. and lamp.spot_angle<90., "passenger spread")
		if inside.wing.is_ancestor_of(lamp):
			in_rooms = true
		elif lamp.position.y < -180.:
			in_hall = true
		else:
			in_gallery = true
	check(in_gallery and in_hall and in_rooms, "both passenger decks and annexes")
	for panel: AreaLight3D in inside.find_children("*", "AreaLight3D", true, false):
		check(panel.light_cull_mask == Vessel.OUTSIDE_MASK and not panel.shadow_enabled, "interior strip layers")

func verify_temporal_aa(q: int) -> bool:
	# The external camera switches to FSR2 once simulation resumes.
	# While paused a newly selected High preset uses native TAA.
	var fsr := root.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2
	if q < 2: return not fsr and not root.use_taa
	if fsr: return not root.use_taa and ch._street_mask != null
	return root.use_taa and ch._street_mask == null

func verify(q: int):
	var e: Environment = ch.env
	check(game.quality == q, "menu")
	check(verify_temporal_aa(q) and root.msaa_3d == (Viewport.MSAA_2X if q==1 else Viewport.MSAA_DISABLED), "antialiasing")
	check(e.ssao_enabled == (q>0) and e.volumetric_fog_enabled == (q>0), "AO / volume fog")
	check(e.ssil_enabled == (q==2) and is_equal_approx(e.ssil_radius,4. if q==2 else 2.15), "indirect light")
	var hybrid: bool = ch.bay and ch.bay.camera == ch.ext_cam
	check(hybrid == (q==2) and e.ssr_enabled == (q==1), "bay reflection path")
	if ch.bay and ch.bay.mirror:
		check((ch.bay.effect.planar != null)==(q==2), "planar input")
	if ch._bounce:
		check(ch._bounce.max_sources == [4,6,8][q] and ch._bounce.rays_per_source == [12,16,20][q], "bounce budget")
		check(ch.find_children("*","BounceLightRig",true,false).size()==1, "duplicate native light rig")
	verify_berth(q)
	verify_interiors(q)
	check(ch.station.city.canyon_fill.shadow_enabled == (q==2), "vault shadow tier")
	for drops: GPUParticles3D in get_nodes_in_group(&"relay_runoff"):
		check(drops.visible==(q==2) and drops.emitting==(q==2), "eave drip tier")
	check(ch.station.detail == [.45,.75,1.][q] and ch.station.city.terrace_sun.shadow_enabled == (q>0), "station")
	for group in [&"relay_high_fog",&"relay_medium_fog"]:
		var nodes:=get_nodes_in_group(group)
		check(not nodes.is_empty(),str(group))
		for obj in nodes: check(obj.visible == (q >= (2 if group==&"relay_high_fog" else 1)),str(group))
	var rough:float = ch.station.landing_plate.get_shader_parameter("rough")
	check(is_equal_approx(rough, .364 if q==2 else .4), "landing plate finish")
	var total:=0
	for mi: MultiMeshInstance3D in get_nodes_in_group(&"relay_density"):
		var mm := mi.multimesh
		total += count(mm)
		if mi.name == &"Umbrellas":
			var walkers := {}
			for other in mi.get_parent().get_children():
				if not other.name.begins_with("Walkers"): continue
				for i in count(other.multimesh): walkers[other.multimesh.get_instance_custom_data(i)]=true
			for i in count(mm): check(walkers.has(mm.get_instance_custom_data(i)), "unpaired umbrella")
		if mi.material_override.shader.resource_path.ends_with("relay_wake.gdshader"):
			var ship: MultiMeshInstance3D = mi.get_parent().get_child(mi.get_index()-1)
			check(count(mm)==count(ship.multimesh), "unpaired wake")
	check(total>0 and signatures.get(q,total)==total, "unstable draw count")
	signatures[q]=total
	for jet in ch.vessel.engine_nodes + ch.vessel.lift_nodes:
		var plume: ShaderMaterial = jet.get_meta("plume")
		check(plume.get_shader_parameter("steps")==[20,30,42][q], "exhaust steps")
		var amount: int = [56,104,168][q] if plume.get_shader_parameter("r0")>1. else [24,44,72][q]
		check(jet.get_meta("wake").amount==amount, "engine particles")
	print("PRESET ",q," draws=",total," ssao=",e.ssao_enabled," fog=",e.volumetric_fog_enabled," hybrid=",hybrid)

# Switch presets on the street as well as in the hangar. The hybrid
# context, light pool and tilted reflector must all follow the active eye.
func verify_streets(cam: Camera3D, initial: int):
	var frame := cam.global_transform
	var station: Station = ch.station
	var city: RingCity = station.city
	var bay = ch.bay
	var rig = city.lamps
	var district = preload("res://scripts/relay_quarters.gd")
	for level in [2,3,4,5,6]:
		# Include a tilted slab, far enough from the central lift for its
		# horizontal mirror to land several metres below the actual road.
		var home: Transform3D = district.frame(level, 0. if level==2 else 289., 371. if level==2 else 640.)
		cam.global_transform = station.global_transform * home.translated_local(Vector3(0,1.76,0))
		cam.rotate_object_local(Vector3.UP, PI)
		for q in ([2,0,1,2] if level==2 else [2]):
			if game.quality != q: game._set_quality(q)
			for j in 12: await RenderingServer.frame_post_draw
			check(rig.deck==level and rig.active.size()>0 and rig.active.size()<=rig.LIMIT, "ring lamp budget "+str(level))
			for lamp: SpotLight3D in rig.active.values():
				check(lamp.light_cull_mask==Vessel.OUTSIDE_MASK and lamp.light_indirect_energy==0., "street receiver mask")
				check(lamp.shadow_enabled==(q==2 and lamp.light_size>0.), "street light preset")
				check(lamp.distance_fade_enabled and lamp.distance_fade_shadow<lamp.distance_fade_begin,"street fade")
			check(verify_temporal_aa(q) and ch.env.ssr_enabled==(q==1), "street AA and reflection fallback")
			check(city.canyon_fill.shadow_enabled==(q==2),"sky vault tier")
			check((bay.camera==cam)==(q==2) and not bay.effect._failed, "hybrid attaches on street")
			if q==2 and bay.mirror:
				check(bay.effect.context_id==level and bay.effect.planar!=null, "street mirror live")
				check(bay.reflected.cull_mask==RingCity.StreetLights.MIRROR, "isolate street reflection")
				var local: Vector3 = home.affine_inverse()*station.to_local(bay.reflected.global_position)
				check(absf(local.y+1.76)<.045,"street reflection follows tilted floor")
			elif bay.mirror:
				check(bay.effect.planar==null and bay.mirror.render_target_update_mode==SubViewport.UPDATE_DISABLED, "street mirror asleep")
			print("STREET ",level," q=",q," lamps=",rig.active.size())
	# Turf now streams in near the eye. Check both batches at the orchard,
	# then leave the deck and verify they are actually released.
	cam.global_transform = station.global_transform * district.frame(3,10.,413.).translated_local(Vector3(0,1.76,0))
	for q in [2,0,1,2]:
		if game.quality != q: game._set_quality(q)
		for j in 12: await RenderingServer.frame_post_draw
		var turf := get_nodes_in_group(&"relay_turf")
		var sward := 0
		var tips := 0
		for node in turf:
			var upper := node.name.begins_with("LawnTips")
			if upper: tips+=1
			else: sward+=1
			check(node.visible == (q >= (2 if upper else 1)), "streamed grass quality")
		check(sward>0 and tips>0, "both grass layers stream in at the orchard")
	# A sealed hangar hides the whole terrace and suspends its grid. Move
	# beyond the park while still on this deck to exercise actual eviction.
	cam.global_transform = station.global_transform * district.frame(3,10.,1003.).translated_local(Vector3(0,1.76,0))
	for i in 12: await RenderingServer.frame_post_draw
	check(city.terrace.is_visible_in_tree() and get_nodes_in_group(&"relay_turf").is_empty(), "grass cells released outside the orchard")
	cam.global_transform=frame
	for i in 12: await RenderingServer.frame_post_draw
	check(rig.active.is_empty() and bay.effect.context_id==0, "no street lamps or reflection history in berth")
	if bay.mirror: check(bay.reflected.cull_mask==bay.SHIP, "restore ship layer")
	if game.quality!=initial: game._set_quality(initial)
	for i in 9: await RenderingServer.frame_post_draw

func run():
	seed(77601)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	if game.test_mode!="relay" or not game.targs.has("docked"):
		printerr("Use -- test=relay ch=1 docked=1 q=0")
		quit(1)
		return
	await create_timer(1.6).timeout
	var cam: Camera3D = ch.ext_cam
	cam.current=true
	cam.global_position=ch.station.to_global(Vector3(6,-180,353))
	cam.look_at(ch.station.to_global(Vector3(88,-193,406)),Vector3.UP)
	for i in 40: await RenderingServer.frame_post_draw
	var initial := int(game.quality)
	verify(initial)
	verify_materials()
	var identity := [ch.station,ch.vessel,ch.pl,ch.step,ch.pl.global_transform,ch.dock_state]
	game._pause()
	await process_frame
	var menu: UiMenu = game.menu_root
	for i in menu.items.size():
		if menu.items[i].label == Loc.t("m_settings"): menu.sel=i
	await key(KEY_ENTER)
	await key(KEY_E)
	check(game.menu_root.screen=="settings" and game.menu_root.tab==1, "graphics tab")
	var q:=initial
	for d in [-1,1,1,1,-1,-1]:
		await key(KEY_RIGHT if d>0 else KEY_LEFT)
		q=posmod(q+d,3)
		for i in 3: await RenderingServer.frame_post_draw
		verify(q)
		check(identity == [ch.station,ch.vessel,ch.pl,ch.step,ch.pl.global_transform,ch.dock_state], "play state")
	check(signatures.size()==3 and signatures[0]<signatures[1] and signatures[1]<signatures[2], "tier density")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	check(not paused and game.menu_root==null, "resume")
	for i in 12: await RenderingServer.frame_post_draw
	await verify_streets(cam,initial)
	verify(initial)
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	game.queue_free()
	for i in 10: await process_frame
	print("QUALITY OK" if faults==0 else "QUALITY FAILURES "+str(faults))
	quit(0 if faults==0 else 1)
