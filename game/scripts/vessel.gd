class_name Vessel
extends Node3D
## KESTREL: the player's ship. Blender-built hull (closed 0.25 m shell) with a walkable two-deck interior,
## the flight deck (Cockpit) at the pilot station, and a mechanical flight <-> landing transform.
## Every moving part carries its own instructions (custom props from vessel.py):
##   kind rot|slide|gear, axis, amt (deg | m | turns), ch shell|legs|ramp, t0..t1 (slice of the channel),
##   inv (1 = fully displaced when the channel is 0), optional col / col_off (walkable box).
## Channels: shell 0 = flight .. 1 = stowed; legs 0 = up .. 1 = down;
## ramp 0 = shut .. 1 = down and extended. Hydraulic rams (PA_n / PB_n) are rebuilt every frame from their
## end points as telescopic stages; gears turn with their channel.
## Godot axes: -Z forward, +Y up. The model origin is the lower-deck floor at mid-ship.
## Drive travel is independent of the landing gear. The elbows compensate during touchdown.
const SWEEP_TIME := 2.04
const VT_REST := 0.45
## light cull mask for every light outside the hull: skips render layer 3 (the ship interior)
const OUTSIDE_MASK := 0xFFFFF & ~4
const MODES := {
	"flight": {"shell": 0.0, "legs": 0.0, "ramp": 0.0, "vtol": 0.0},
	"combat": {"shell": 0.0, "legs": 0.0, "ramp": 0.0, "vtol": 0.0},
	"stowed": {"shell": 1.0, "legs": 0.0, "ramp": 0.0, "vtol": 0.0},
	"hover": {"shell": 0.0, "legs": 0.0, "ramp": 0.0, "vtol": 1.0},
	"landing": {"shell": 0.0, "legs": 1.0, "ramp": 0.0, "vtol": 1.0},
	"landed": {"shell": 0.0, "legs": 1.0, "ramp": 0.0, "vtol": VT_REST},
	"docked": {"shell": 0.0, "legs": 1.0, "ramp": 1.0, "vtol": VT_REST},
}
const GEAR_HEIGHT := 6.5            # model origin (cargo floor) above the ground when landed
const RATES := {"shell": 0.14, "legs": 0.72, "ramp": 0.3, "iris": 0.75}
## Only the ventral lift circuit follows the damped spring.
const VT_K := 30.0
const VT_C := 7.6

var game: Node
var model: Node3D
var pit: Cockpit
var pilot_local := Vector3.ZERO
var spawn_bridge := Vector3.ZERO
var spawn_ramp := Vector3.ZERO
var ch := {"shell": 0.0, "legs": 0.0, "ramp": 0.0, "vtol": 0.0, "iris": 0.0}
var target := {"shell": 0.0, "legs": 0.0, "ramp": 0.0, "vtol": 0.0, "iris": 0.0}
var vt_v := 0.0
var lift_nodes: Array = []          # ventral lift-jet plumes
var lift_k := -1.0           # forces the first update to apply
var grounded := false
var dust: CPUParticles3D
var dust_k := 0.0
var movers: Array = []              # [{node, kind, axis, amt, ch, t0, t1, inv, rest}]
var rams: Array = []                # [{a, b, segs: Array[MeshInstance3D], ls, r}]
var interior_lights: Array = []
var landing_lamps: Array = []
const Refit = preload("res://scripts/kestrel_refit.gd")
const Fleet = preload("res://scripts/ship_roster.gd")
var ship_index := -1
var spec: Dictionary = Fleet.SHIPS[0]
var outer_parts: Array[MeshInstance3D] = []
const ForwardRig = preload("res://scripts/fleet_bow.gd")
var bow: ForwardRig
const Axles = preload("res://scripts/planet_rig.gd")
var running_gear: Axles
var fixed_hull: bool:
	get: return spec.has("kit")
var stock_skin: Array[Node3D] = []
var struts: Array[Node3D] = []
var aperture: MeshInstance3D
var yoke: MeshInstance3D
var array_fold := 0.
var array_spin := 0.
var port_clearance := false
const Cabin = preload("res://scripts/planet_cabin.gd")
var cabin: Cabin
var deck_collision: CollisionShape3D
const Living = preload("res://scripts/kestrel_living.gd")
var living: Living                  # the furnished rooms, drawn only when their doors are open
var wings: Array[Refit.Arc] = []
## -1 combat, 0 cruise, +1 vertical. Only one branch can be active.
var sweep_travel := 0.0
var sweep_goal := 0.0
var agility: float:
	get: return smoothstep(.35,1.,-sweep_travel)
const Coupling = preload("res://scripts/kestrel_coupling.gd")
var coupling: Coupling
var stabilization := 0.0
var lift_trim := 0.0
var sweep: float:
	get: return smoothstep(0.0, 1.0, sweep_travel)
var coatings := {}
var engine_nodes: Array[Node3D] = []
var engine_mat: ShaderMaterial
var engines_wanted := true
var base_throttle := 0.6
var drive_power := 0.6
var engine_k := 1.0
var navs: Array = []
var dirs := {"shell": 1.0, "legs": 1.0, "ramp": 1.0, "vtol": 1.0, "iris": 1.0}
var strobes: Array = []           # [MeshInstance3D, OmniLight3D]
var cyan_mat: ShaderMaterial
var sink := 0.0                    # suspension compression (m)
var sink_v := 0.0
var sink_t := 0.0
var ign := 0.0                     # ignition flare
var fx_busy := 0.0
var _last_drive := Vector2(-1.,-1.)
var _last_flare := -1.0
var tt := 0.0
var _sfx_t := 0.0

static func make(g: Node, with_pit := true) -> Vessel:
	var v := Vessel.new()
	v.build(g, with_pit)
	return v

static func gv(a) -> Vector3:
	# Blender (x, y, z) -> Godot (x, z, -y)
	return Vector3(float(a[0]), float(a[2]), -float(a[1]))

# Orbit and surface cutaways never have a pedestrian aboard, so these
# callers can omit the walkable collision mesh.
static var _hull_scene: PackedScene
const MODEL := "res://assets/models/vessel.glb"
const OUTER := "res://assets/models/vessel_masks.png"
const INNER := "res://assets/models/vessel_int_masks.png"

static func flight_assets() -> Array[String]:
	var assets: Array[String] = [OUTER,INNER]
	if not _hull_scene: assets.append(MODEL)
	if not Refit._meshes.has(Refit.MODEL): assets.append(Refit.MODEL)
	if not Refit._meshes.has(Refit.FRAME): assets.append(Refit.FRAME)
	return assets

func build(g: Node, with_pit: bool, loading = null, walkable := true) -> void:
	game = g
	name = "Kestrel"
	if not _hull_scene: _hull_scene = load(MODEL)
	model = _hull_scene.instantiate()
	add_child(model)
	var kit := Refit.parts()
	if loading: await loading.step()
	(model.find_child("Hull", true, false) as MeshInstance3D).mesh = Refit.pressure_liner(kit.Keel)
	var ext_m: Texture2D = load(OUTER)
	var int_m: Texture2D = load(INNER)
	# one-way canopy: reflective tinted glass from outside, nearly clear from inside
	var glass := ShaderMaterial.new(); glass.shader = load("res://shaders/glass_oneway.gdshader")
	cyan_mat = Mats.fixture(Color(0.05, 0.22, 0.26), 0.3, 0.0, Color(0.35, 0.9, 1.0), 3.0)
	engine_mat = Mats.fixture(Color(.1,.14,.2),.3,.08,Color(.5,.8,1.),6.)
	var overrides := {
		"SCREEN": _screen_mat(),
		"EMIT_RED": Mats.fixture(Color(0.4, 0.05, 0.05), 0.3, 0.0, Color(1.0, 0.15, 0.1), 4.0),
		"EMIT_ENGINE": engine_mat,
		"EMIT_GREEN": Mats.fixture(Color(0.05, 0.25, 0.1), 0.3, 0.0, Color(0.3, 1.0, 0.5), 1.35),
		"EMIT_CYAN": cyan_mat,
	}
	# Interior fixtures must not share the exterior strobes or their animation.
	var inner_coats := overrides.duplicate()
	inner_coats["EMIT_WHITE"] = Mats.lamp(Color(0.92, 0.96, 1.0), 1.7, {"case_col": Color(.62, .62, .60)})
	inner_coats["EMIT_CYAN"] = Mats.fixture(Color(0.05, 0.2, 0.25), 0.5, 0.0, Color(0.23, 0.72, 1.0), 0.85)
	inner_coats["EMIT_GREEN"] = Mats.std(Color(0.30, 0.46, 0.34), 0.6, 0.0, Color(0.30, 0.95, 0.55), 0.16)     # photoluminescent tape
	inner_coats["FLOOR"] = Mats.sm("floor", {"kind": 1, "col_a": Color(0.25, 0.255, 0.26), "col_b": Color(0.21, 0.215, 0.22), "tile": 0.9, "grime": 0.35, "wet": 0.0, "line_col": Color(0.06, 0.06, 0.06)})
	inner_coats["EMIT_AMBER"] = Mats.lamp(Color(1.0, 0.54, 0.19), 1.3)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if loading: await loading.step()
		var nm: String = mi.name
		if nm.begins_with("COLLIDER") or nm.begins_with("HULL_COL"):
			if walkable: _make_static(mi)
			mi.visible = false
			continue
		if nm.begins_with("Glass"):
			mi.material_override = glass
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		if nm.begins_with("Interior"):
			if with_pit: mi.mesh = Living.clear(mi.mesh)          # furnished below
			ShipModel.dress(mi, int_m, inner_coats)
			# interior on render layer 3: outside lights (station, engines, their bounces) skip it, so
			# nothing leaks in through the hull
			mi.layers = 4
		else:
			if with_pit and nm.begins_with("RAMP"): mi.mesh = Living.clear(mi.mesh, Living.TOE if nm.begins_with("RAMP_EXT") else Living.LEAF)
			ShipModel.dress(mi, ext_m, overrides)
			if with_pit and nm.begins_with("RAMP"): mi.layers = 1 | 4         # its walking face is the hold's floor
		if nm.ends_with("_FWD") or nm.contains("_FWD"):
			# the nose forward of the bridge: render layer 2, which the cockpit camera skips (one-way view out)
			mi.layers = 2
	# moving parts
	for n in model.find_children("*", "Node3D", true, false):
		var ex: Dictionary = n.get_meta("extras", {})
		if not ex.has("kind"): continue
		if n.name.begins_with("WING_") or n.name.begins_with("SAIL_") or n.name.begins_with("G_WF_"): continue
		var m := {"node": n, "kind": str(ex["kind"]), "axis": gv(ex.get("axis", [1, 0, 0])).normalized(), "amt": float(ex.get("amt", ex.get("turns", 0.0))),
			"ch": str(ex.get("ch", "shell")), "t0": float(ex.get("t0", 0.0)), "t1": float(ex.get("t1", 1.0)), "inv": int(ex.get("inv", 0)), "rest": (n as Node3D).transform,
			"ease": int(ex.get("ease", 0)), "susp": int(ex.get("susp", 0)), "end": -1}
		if m["kind"] == "gear": m["amt"] = float(ex.get("turns", 0.0)) * 360.0
		if ex.has("k2"):
			m["k2"] = str(ex["k2"]); m["ax2"] = gv(ex.get("ax2", [1, 0, 0])).normalized(); m["a2"] = float(ex.get("a2", 0.0))
			m["t02"] = float(ex.get("t02", 0.0)); m["t12"] = float(ex.get("t12", 1.0)); m["inv2"] = int(ex.get("inv2", 0)); m["e2"] = int(ex.get("e2", 0))
		if ex.has("mv"):
			# extra moves, each on its own channel
			var mvs: Array = []
			var parsed = JSON.parse_string(str(ex["mv"]))
			if parsed is Array:
				for d in parsed:
					mvs.append({"k": str(d.get("k", "rot")), "ch": str(d.get("ch", "vtol")), "ax": gv(d.get("ax", [1, 0, 0])).normalized(), "a": float(d.get("a", 0.0)),
						"t0": float(d.get("t0", 0.0)), "t1": float(d.get("t1", 1.0)), "inv": int(d.get("inv", 0)), "e": int(d.get("e", 3))})
			m["mv"] = mvs
		movers.append(m)
		if walkable and ex.has("col"):
			var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new()
			var c: Array = ex["col"]; var o: Array = ex.get("col_off", [0, 0, 0])
			bx.size = Vector3(float(c[0]), float(c[2]), float(c[1])); cs.shape = bx; cs.position = gv(o)
			sb.add_child(cs); n.add_child(sb)
	if loading: await loading.step()
	# markers
	var quality := clampi(game.quality,0,2) if game else 1
	var pa := {}; var pb := {}
	for n in model.find_children("*", "Node3D", true, false):
		var nm: String = n.name
		var par: Node3D = n.get_parent()
		var ex: Dictionary = n.get_meta("extras", {})
		if nm.begins_with("LIFTJET_"):
			var lj := Kit.engine(par, n.position, float(ex.get("r", 0.6)), Color(0.55, 0.8, 1.0), float(ex.get("len", 11.0)), Vector3.DOWN, 2.5, true, quality)
			lift_nodes.append(lj)
		elif nm.begins_with("NAVW_"):
			var port := nm.ends_with("_L")
			navs.append(Kit.beacon(n, Vector3.ZERO, Color(1,0.2,0.15) if port else Color(0.2,1,0.4), 0.095, 4.0))
		elif nm == "NAV_top": navs.append(Kit.beacon(par, Vector3(0,12.96,10.5), Color(1,0.3,0.2), 0.073, 4.0))
		elif nm == "NAV_white": navs.append(Kit.beacon(par, Vector3(0,2.76,-58.05), Color(0.65,0.85,1), 0.073, 3.0))
		elif nm.begins_with("LAMP_"):
			# landing lamp on its own marker (it moves with the leg it sits on)
			var sp := SpotLight3D.new()
			sp.rotation_degrees = Vector3(-90, 0, 0)
			sp.light_color = Color(1.0, 0.92, 0.8); sp.light_energy = 0.0; sp.spot_range = 22.0; sp.spot_angle = 38.0
			sp.shadow_enabled = false; sp.light_specular = 0.2
			sp.light_cull_mask = OUTSIDE_MASK
			n.add_child(sp); landing_lamps.append(sp)
		elif nm.begins_with("LIGHT_"):
			# Keep light inside the ship even past the local shadow budget.
			var col := Color(1.0, 0.945, 0.88)
			if nm.begins_with("LIGHT_C"): col = Color(0.88, 0.945, 1.0)
			elif nm.begins_with("LIGHT_A"): col = Color(1.0, 0.80, 0.58)
			var o := OmniLight3D.new(); o.position = n.position; o.light_color = col
			o.light_energy = float(ex.get("energy", 1.0)) * (1.04 if n.position.y > 6.55 else 1.12); o.omni_range = float(ex.get("range", 6.0)); o.omni_attenuation = 1.1
			o.shadow_enabled = int(ex.get("shadow", 1)) == 1; o.shadow_bias = 0.031; o.shadow_normal_bias = .73
			o.light_specular = 0.35; o.light_indirect_energy = 1.2
			o.light_cull_mask = 4 | Actor.CHAR_LAYER
			o.shadow_caster_mask = 4 | Actor.CHAR_LAYER
			o.distance_fade_enabled = true
			o.distance_fade_shadow = clampf(o.omni_range * 1.16, 6., 12.)
			o.distance_fade_begin = clampf(o.omni_range * 2.36, 15., 32.)
			o.distance_fade_length = 5.5
			o.light_volumetric_fog_energy = 0.0
			par.add_child(o); interior_lights.append(o)
			o.add_to_group("gi_source")
		elif nm.begins_with("SIGN_"): _sign(par, n.position, ex, nm)
		elif nm.begins_with("PA_"): pa[nm.substr(3)] = [n, ex]
		elif nm.begins_with("PB_"): pb[nm.substr(3)] = n
		elif nm == "PILOT": pilot_local = n.position
		elif nm == "SPAWN_BRIDGE": spawn_bridge = n.position
		elif nm == "SPAWN_RAMP": spawn_ramp = n.position
	# exterior hydraulic rams removed: two fixed-length segments drew as loose floating rods once stretched
	_make_strobes()
	if loading: await loading.step(0.87)
	# everything that lights the outside of the ship stays out of the interior
	for l in find_children("*", "Light3D", true, false):
		if not interior_lights.has(l): (l as Light3D).light_cull_mask = OUTSIDE_MASK
	_make_dust()
	if loading: await loading.step()
	if with_pit:
		pit = Cockpit.new(); pit.with_frame = false
		pit.position = pilot_local
		add_child(pit)
		pit.build(Ui.body if Ui.ready else load("res://assets/fonts/ui.ttf"))
	if loading: await loading.step()
	wings = Refit.fit(model, kit, coatings)
	engine_nodes = Refit.propulsion(model,wings,kit,coatings,quality)
	# Fixed city craft have complete shells. Keep the common collision liner,
	# cabin, landing shoes and functional ramp in place when changing ships.
	for node in model.get_children():
		if not node is Node3D: continue
		if node.name in [&"Hull",&"HULL",&"Glass",&"Backbone",&"Monocoque",&"Nozzle0",&"Nozzle1",&"G_WR_L",&"G_WR_R"] or node.name.begins_with("JETDOOR_"):
			stock_skin.append(node)
		if node.name in [&"LEG_FL",&"LEG_FR",&"SPIKE_L",&"SPIKE_R"]: struts.append(node)
	for wing in wings: stock_skin.append(wing.rotor)
	for jet in lift_nodes: stock_skin.append(jet)
	fit_ship(game.ship_index if game and "ship_index" in game else 0)
	coupling = Coupling.new()
	if with_pit:
		if loading: await loading.step()
		await preload("res://scripts/kestrel_interior.gd").new().fit(model, loading)
		_fit_passage()
		if walkable:
			if loading: await loading.step(0.88)
			living = Living.new()
			await living.build(self, loading)
			cabin = Cabin.new(self)
			cabin.fit(spec)
		if loading: await loading.step(0.93)
	_apply()

func _outer(parent: Node3D, mesh: Mesh, label: String, kind: String) -> MeshInstance3D:
	var panel := Kit.mi(parent,mesh,null)
	panel.name = label
	Refit.finish(panel,coatings,kind)
	outer_parts.append(panel)
	return panel

# Keep the pressure shell, crew, cargo, doors and suspension in place while
# exchanging the exterior and interior trim around the player.
func fit_ship(index: int) -> void:
	if index == ship_index: return
	ship_index = index
	spec = Fleet.SHIPS[index]
	running_gear = null
	if fixed_hull:
		# A fleet preview may be interrupted midway through a combat transition.
		sweep_goal = maxf(sweep_goal,0.)
		sweep_travel = maxf(sweep_travel,0.)
		for jet in engine_nodes+lift_nodes: _jet_power(jet,0.)
		for light in navs: light.hide()
		for pair in strobes:
			pair[0].hide()
			pair[1].light_energy = 0.
	for p in stock_skin: p.visible = not fixed_hull
	for p in struts: p.visible = not fixed_hull or ch.legs>0.
	bow = null
	aperture = null
	yoke = null
	for panel in outer_parts: panel.free()
	outer_parts.clear()
	var meshes := Fleet.meshes(index) if index else {}
	var base: ShaderMaterial = coatings["R7_Pearlbody"]
	if index:
		_outer(model,meshes[spec.name+"Shell"],spec.name,"body").layers = 2
		if spec.has("axles"):
			running_gear=Axles.new()
			running_gear.install(self,meshes)
		if index in [2,3]:
			bow = ForwardRig.new()
			bow.install(self,meshes)
			bow.apply(bow.from_travel(sweep_travel,port_clearance))
		if meshes.has(spec.name+"Array"):
			aperture = _outer(model,meshes[spec.name+"Array"],"SensorArray","body")
			yoke = _outer(model,meshes[spec.name+"Yoke"],"ArrayYoke","body")
			_fold_array(0.,true)
	for wing in wings:
		if fixed_hull: continue
		if index: _outer(wing.pod,meshes[spec.name+"Pod"],"Casing","wing")
		wing.cruise_pivot = spec.pivot
		wing.cruise_pitch = spec.pitch
		wing.last_travel = INF
		wing.pose(sweep_travel,ch.legs)
	for key: String in coatings:
		var paint: ShaderMaterial = coatings[key]
		if paint != base:
			for prop in ["relay","world_to_bay","bay_coat"]:
				paint.set_shader_parameter(prop,base.get_shader_parameter(prop))
		if key.begins_with("R7_Pearl") or key.begins_with("R7_Livery"):
			paint.set_shader_parameter("custom_paint",index!=0)
			paint.set_shader_parameter("paint_color",Color(spec.skin))
		if key.begins_with("R7_Livery"):
			var id := "res://assets/fleet/"+String(spec.name).to_lower()+".svg"
			paint.set_shader_parameter("insignia",load(id) if index else preload("res://assets/models/kestrel_insignia.svg"))
			paint.set_shader_parameter("light_ink",index in [1,3,4,5])
		if key.begins_with("R7_Mark") or key.begins_with("R7_Pulse"):
			paint.set_shader_parameter("custom_paint",true)
			paint.set_shader_parameter("paint_color",Color(spec.mark))
			paint.set_shader_parameter("lens_color",Color(spec.rim))
	if pit:
		var badge := " ".join(String(spec.name).to_upper().split(""))+"   /   "+" ".join(String(spec.number).split(""))
		for plate: Label3D in find_children("FleetPlate","Label3D",true,false):
			plate.text = badge
		pit.data.ship_index = index
		pit.data.ship_name = Fleet.title(index)
		pit.data.max_speed = spec.speed.x
		pit.projections.fit_ship(index)
		if running_gear: pit.projections.read_gear(running_gear.transforms)
		if bow: pit.projections.read_bow(bow.pose)
		if aperture: pit.projections.read_array(aperture.transform)
		pit.projections.last_travel = INF
		if not fixed_hull: pit.projections.read_arms(wings,sweep_travel,ch.legs)
	if cabin: cabin.fit(spec)
	_fit_passage()

# Keep the short-throw lamps on their section when changing the panel kit.
# The regional cabins hide the entire section, including its lights.
func _fit_passage() -> void:
	var systems := model.get_node_or_null("KestrelSystems")
	if not systems: return
	var courier := ship_index == 0
	systems.get_node("CourierLining").visible = courier
	for section in systems.get_children():
		if not section.name.begins_with("passage_"): continue
		section.layers = 0 if courier else 4
		for part in section.get_children():
			if part is GeometryInstance3D: part.layers = section.layers

func _make_strobes() -> void:
	# amber warning strobes on the hull, live while the ship reconfigures
	for p in [Vector3(0, 12.84, -14.0), Vector3(0, 13.23, 34.0),
			Vector3(0, -1.4, -4.0), Vector3(0, -1.42, 18.0),
			Vector3(18.85, 7.13, 2.81), Vector3(-18.85, 7.13, 2.81)]:
		var b := Kit.beacon(model, p, Color(1.0, 0.55, 0.12), 0.16, 9.0)
		var o := OmniLight3D.new(); o.position = p; o.light_color = Color(1.0, 0.55, 0.15); o.omni_range = 14.0
		o.light_energy = 0.0; o.shadow_enabled = false; model.add_child(o)
		b.visible = false
		strobes.append([b, o])

func _ease(q: float, kind: int, dir: float) -> float:
	# direction-aware: overshoot / settle always lands at the end the part is travelling to
	if dir < 0.0: return 1.0 - _ease(1.0 - q, kind, 1.0)
	match kind:
		1:  # back-out: snaps past and returns
			var c1 := 1.70158; var c3 := c1 + 1.0; var x := q - 1.0
			return 1.0 + c3 * x * x * x + c1 * x * x
		2:  # damped settle
			return 1.0 - exp(-6.5 * q) * cos(10.5 * q) * (1.0 - q * 0.999)
		3: return q
	return q * q * (3.0 - 2.0 * q)

static var _soft: ImageTexture
static func soft_tex() -> ImageTexture:
	if _soft: return _soft
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) * clampf(1.0 - d, 0.0, 1.0)))
	_soft = ImageTexture.create_from_image(img)
	return _soft

## Ground wash under the lift jets: a ring of dust thrown outward, strength by jet power and height.
func _make_dust() -> void:
	var p := CPUParticles3D.new()
	p.amount = 140; p.lifetime = 2.4; p.emitting = false; p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP; p.emission_ring_radius = 9.0; p.emission_ring_inner_radius = 3.0; p.emission_ring_height = 0.2
	p.direction = Vector3.UP; p.spread = 12.0; p.initial_velocity_min = 0.4; p.initial_velocity_max = 1.8
	p.radial_accel_min = 9.0; p.radial_accel_max = 22.0; p.damping_min = 3.0; p.damping_max = 5.0
	p.gravity = Vector3(0, 0.25, 0)
	p.scale_amount_min = 2.5; p.scale_amount_max = 5.5
	var cv := Curve.new(); cv.add_point(Vector2(0, 0.35)); cv.add_point(Vector2(0.4, 1.0)); cv.add_point(Vector2(1, 1.5)); p.scale_amount_curve = cv
	var g := Gradient.new(); g.set_color(0, Color(0.75, 0.78, 0.82, 0.0)); g.add_point(0.15, Color(0.75, 0.78, 0.82, 0.32)); g.set_color(g.get_point_count() - 1, Color(0.7, 0.72, 0.76, 0.0))
	p.color_ramp = g
	var q := QuadMesh.new(); q.size = Vector2(1, 1)
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.albedo_texture = smoke_tex()
	m.particles_anim_h_frames = 2; m.particles_anim_v_frames = 2; m.particles_anim_loop = false
	m.roughness = 1.0; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; m.backlight_enabled = true; m.backlight = Color(0.3, 0.3, 0.32)
	m.proximity_fade_enabled = true; m.proximity_fade_distance = 1.5
	p.angle_min = -180.0; p.angle_max = 180.0; p.angular_velocity_min = -25.0; p.angular_velocity_max = 25.0
	p.anim_offset_min = 0.0; p.anim_offset_max = 1.0
	q.material = m; p.mesh = q
	p.top_level = true
	add_child(p)
	dust = p

## Wispy smoke sprites: a 2x2 sheet of noise-shaped puffs (fbm cut by a soft radial falloff), cached.
static var _smoke: ImageTexture
static func smoke_tex() -> ImageTexture:
	if _smoke: return _smoke
	var S := 64
	var img := Image.create(S * 2, S * 2, false, Image.FORMAT_RGBA8)
	for v in 4:
		var nz := FastNoiseLite.new(); nz.seed = 17 + v * 31; nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		nz.fractal_type = FastNoiseLite.FRACTAL_FBM; nz.fractal_octaves = 5; nz.frequency = 0.045
		var ox := (v % 2) * S; var oy := (v / 2) * S
		for y in S:
			for x in S:
				var d := Vector2(x - S * 0.5 + 0.5, y - S * 0.5 + 0.5).length() / (S * 0.5)
				var n := nz.get_noise_2d(x, y) * 0.5 + 0.5
				var a := clampf((1.0 - d * d) * 1.25, 0.0, 1.0) * clampf((n - 0.28) * 2.2, 0.0, 1.0)
				var sh := 0.78 + 0.22 * n
				img.set_pixel(ox + x, oy + y, Color(sh, sh, sh, a * a * (3.0 - 2.0 * a)))
	img.generate_mipmaps()
	_smoke = ImageTexture.create_from_image(img)
	return _smoke

## Vented gas: a pressurised jet of streaks along dir plus a lit, billowing cloud that grows and thins out.
func _vent(pos: Vector3, dir: Vector3, size := 1.0, n := 26) -> void:
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.UP
	# 1) jet: fast, short-lived, stretched along velocity
	var j := CPUParticles3D.new()
	j.one_shot = true; j.amount = maxi(8, n / 2); j.lifetime = 0.45; j.explosiveness = 0.75; j.local_coords = false
	j.direction = dir; j.spread = 14.0; j.initial_velocity_min = 9.0 * size; j.initial_velocity_max = 16.0 * size
	j.damping_min = 14.0; j.damping_max = 22.0; j.gravity = Vector3.ZERO
	j.particle_flag_align_y = true
	j.scale_amount_min = 0.5 * size; j.scale_amount_max = 0.9 * size
	var jg := Gradient.new(); jg.set_color(0, Color(0.95, 0.97, 1.0, 0.55)); jg.set_color(1, Color(0.9, 0.92, 0.95, 0.0)); j.color_ramp = jg
	var jq := QuadMesh.new(); jq.size = Vector2(0.18, 1.6)
	var jm := StandardMaterial3D.new(); jm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; jm.vertex_color_use_as_albedo = true
	jm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; jm.billboard_keep_scale = true
	jm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; jm.albedo_texture = soft_tex()
	jm.proximity_fade_enabled = true; jm.proximity_fade_distance = 0.5
	jq.material = jm; j.mesh = jq
	# 2) billow: lit wispy cloud, random rotation and sprite, grows and thins out
	var p := CPUParticles3D.new()
	p.one_shot = true; p.amount = n; p.lifetime = 2.6; p.explosiveness = 0.55; p.local_coords = false
	p.direction = dir; p.spread = 38.0; p.initial_velocity_min = 2.5 * size; p.initial_velocity_max = 7.0 * size
	p.damping_min = 4.0; p.damping_max = 7.0; p.gravity = Vector3(0, 0.35, 0)
	p.angle_min = -180.0; p.angle_max = 180.0; p.angular_velocity_min = -40.0; p.angular_velocity_max = 40.0
	p.anim_offset_min = 0.0; p.anim_offset_max = 1.0
	p.scale_amount_min = 0.7 * size; p.scale_amount_max = 1.5 * size
	var cv := Curve.new(); cv.add_point(Vector2(0, 0.25)); cv.add_point(Vector2(0.25, 1.0)); cv.add_point(Vector2(1, 2.4)); p.scale_amount_curve = cv
	var g := Gradient.new()
	g.set_color(0, Color(0.95, 0.96, 0.98, 0.0)); g.add_point(0.08, Color(0.93, 0.95, 0.97, 0.42))
	g.add_point(0.45, Color(0.86, 0.88, 0.9, 0.22)); g.set_color(g.get_point_count() - 1, Color(0.8, 0.82, 0.85, 0.0))
	p.color_ramp = g
	var q := QuadMesh.new(); q.size = Vector2(1.4, 1.4)
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.particles_anim_h_frames = 2; m.particles_anim_v_frames = 2; m.particles_anim_loop = false
	m.albedo_texture = smoke_tex()
	m.roughness = 1.0; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.backlight_enabled = true; m.backlight = Color(0.35, 0.35, 0.38)          # lit from behind it glows a little, like real steam
	m.proximity_fade_enabled = true; m.proximity_fade_distance = 1.2
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; m.distance_fade_min_distance = 0.3; m.distance_fade_max_distance = 1.5
	q.material = m; p.mesh = q
	for e in [j, p]:
		add_child(e); (e as CPUParticles3D).global_position = pos; (e as CPUParticles3D).emitting = true
		get_tree().create_timer(3.2).timeout.connect((e as Node).queue_free)

## Kept for callers: a burst of vented gas, upward by default.
func _puff(pos: Vector3, size := 1.0, n := 26, dir := Vector3.UP) -> void:
	_vent(pos, dir, size, n)

## Touchdown: the legs take the weight (suspension compresses with a bounce), dust and steam at every foot.
func touchdown() -> void:
	grounded = true
	sink_t = 0.3; sink_v = 2.2
	for m in movers:
		if int(m["susp"]) == 1:
			var fp: Vector3 = (m["node"] as Node3D).global_position + Vector3(0, -2.0, 0)
			var outw := (fp - global_position); outw.y = 0.0
			_puff(fp, 1.6, 34, outw.normalized() * 0.9 + Vector3(0, 0.25, 0))
			_puff(fp, 1.2, 22, -outw.normalized() * 0.6 + Vector3(0, 0.2, 0))
	if game and game.sfx:
		game.sfx.play("thud", 0.0, 1.0); game.sfx.play("hiss", -6.0, 0.8)

## Lift-off: weight comes off the legs before they fold away.
func liftoff() -> void:
	grounded = false
	sink_t = 0.0; sink_v = -0.8

func _screen_mat() -> Material:
	return Mats.fixture(Color(.02,.05,.07),.19,.04,Color(.3,.8,1.),1.6)

func _make_static(mi: MeshInstance3D) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new(); cs.shape = mi.mesh.create_trimesh_shape()
	if mi.name == &"COLLIDER": deck_collision = cs
	sb.add_child(cs); sb.transform = mi.transform
	mi.get_parent().add_child(sb)

const SIGN_AT := {"SIGN_9": Vector3(-.6, 4.62, 19.235), "SIGN_10": Vector3(-4.215, 2.32, 24.95), "SIGN_11": Vector3(0, 2.90, 16.312),
	"SIGN_7": Vector3(0, 6.80, 15.195), "SIGN_8": Vector3(0, 6.80, 15.262),
	"SIGN_0": Vector3(-1.150, 6.625, 9.5), "SIGN_1": Vector3(-1.150, 6.625, -5), "SIGN_2": Vector3(-1.150, 6.625, -18.92), "SIGN_3": Vector3(1.150, 6.625, 9.5), "SIGN_4": Vector3(1.150, 6.625, -5), "SIGN_5": Vector3(1.150, 6.625, -18.92)}
func _sign(par: Node3D, p: Vector3, ex: Dictionary, id := "") -> void:
	Ui.init()
	if SIGN_AT.has(id): p = SIGN_AT[id]
	var l := Label3D.new()
	l.text = str(ex.get("text", ""))
	l.font = Ui.head
	l.font_size = 96
	l.pixel_size = 0.0045 * float(ex.get("size", 1.0)) * (.62 if id in ["SIGN_7", "SIGN_8", "SIGN_9"] else 1.)
	var c := str(ex.get("col", "white"))
	var ink := Color(0.45, 1.0, 0.6) if c == "green" else (Color(1.0, 0.7, 0.3) if c == "amber" else Color(0.9, 0.93, 0.97))
	l.modulate = Color(ink.r, ink.g, ink.b) * .92
	l.outline_size = 0
	l.double_sided = false
	# Cabin labels are etched, edge-lit inserts in the interior mask. The
	# emergency legends stay on a steady circuit, independent of shop wear.
	l.layers=4
	Kit.Type.apply(l,"glass")
	l.position = p; l.rotation_degrees.y = float(ex.get("yaw", 0.0))
	par.add_child(l)
	if l.text.begins_with("EXIT"): l.position.z = -25.412
	if id == "SIGN_11": return                                # the door frame has a box for this one
	var wide := l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * l.pixel_size + .16
	var tall := l.font_size * l.pixel_size * 1.02
	var box := preload("res://scripts/crew_kit.gd").new()
	box.at = Transform3D(l.basis, l.position)
	box.box("graphite", Vector3(0, 0, -.034), Vector3(wide, tall, .058), Vector3.ZERO, .010)
	box.box("dark", Vector3(0, 0, -.0045), Vector3(wide - .035, tall - .035, .004), Vector3.ZERO, .002)
	# Hemmed steel, black gaskets and four recessed pan-head fixings. The
	# two return strips stay clear of the left and right glyph bearings.
	for s in [-1., 1.]:
		box.box("steel",Vector3(0,s*(tall*.5-.009),-.005),Vector3(wide-.021,.012,.014),Vector3.ZERO,.002)
		box.box("graphite",Vector3(s*(wide*.5-.014),0,-.005),Vector3(.018,tall-.029,.014),Vector3.ZERO,.003)
		for y in [-1.,1.]:
			var screw:=Vector3(s*(wide*.5-.036),y*(tall*.5-.033),-.001)
			box.box("steel",screw,Vector3(.016,.016,.007),Vector3.ZERO,.003)
			box.box("dark",screw+Vector3.BACK*.0035,Vector3(.009,.002,.001),Vector3.ZERO,0.)
		if id == "SIGN_9": box.box("steel", Vector3(s * wide * .36, -tall * .5 - .012, -.044), Vector3(.030, .10, .010))
		elif absf(l.position.x) < 1.: box.box("steel", Vector3(s * wide * .36, tall * .5 + .10, -.034), Vector3(.016, .22, .016))
	var frame := box.place(par, "SignBox", 4, 40., false)
	if id in ["SIGN_1","SIGN_4"]: l.set_meta("sign_box",frame)

func _make_rams(pa: Dictionary, pb: Dictionary) -> void:
	var dark := Mats.get_m("black_metal"); var chrome := Mats.get_m("pipe_steel")
	for k in pa:
		if not pb.has(k): continue
		var a: Node3D = pa[k][0]; var ex: Dictionary = pa[k][1]
		var n := int(ex.get("stages", 2)); var r := float(ex.get("r", 0.16)); var ls := float(ex.get("ls", 1.0))
		var segs: Array = []
		for i in n:
			var cm := CylinderMesh.new(); cm.top_radius = r * pow(0.8, i); cm.bottom_radius = cm.top_radius; cm.height = ls; cm.radial_segments = 14; cm.rings = 1
			var mi := MeshInstance3D.new(); mi.mesh = cm; mi.material_override = dark if i == 0 else chrome
			add_child(mi); segs.append(mi)
		# eyes at both ends
		for e in [a, pb[k]]:
			var s := SphereMesh.new(); s.radius = r * 1.25; s.height = r * 2.5; s.radial_segments = 10; s.rings = 5
			var mi2 := MeshInstance3D.new(); mi2.mesh = s; mi2.material_override = dark
			(e as Node3D).add_child(mi2)
		rams.append({"a": a, "b": pb[k], "segs": segs, "ls": ls, "r": r})

func _update_rams() -> void:
	if not is_inside_tree(): return
	for rm in rams:
		var A: Vector3 = to_local((rm["a"] as Node3D).global_position)
		var B: Vector3 = to_local((rm["b"] as Node3D).global_position)
		var d := A.distance_to(B)
		if d < 0.01: continue
		var u := (B - A) / d
		var segs: Array = rm["segs"]; var n := segs.size(); var ls: float = rm["ls"]
		var step := (d - ls) / float(max(n - 1, 1))
		var bas := Basis.looking_at(u, Vector3.UP if absf(u.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.RIGHT, -PI * 0.5)
		for i in n:
			var mi: MeshInstance3D = segs[i]
			var s0 := A + u * (step * i)
			mi.transform = Transform3D(bas, s0 + u * ls * 0.5)

func roll_jets(accel: float) -> void:
	for wing in wings:
		wing.fire(accel if not fixed_hull and engines_wanted and sweep_goal <= 0.0 and sweep_travel <= 0.0 else 0.0)

func set_mode(m: String, instant := false) -> void:
	if fixed_hull and m=="combat": return
	var t: Dictionary = MODES[m]
	for key in t: target[key] = t[key]
	sweep_goal = -1.0 if m == "combat" else (0.0 if m == "flight" else 1.0)
	roll_jets(0.0)
	if instant:
		lift_trim = 0.
		sweep_travel = sweep_goal
		for key in t: ch[key] = t[key]
		vt_v = 0.0
		ch["iris"] = 1.0 if (not engines_wanted and t["shell"] < 0.05) else 0.0; target["iris"] = ch["iris"]
		engine_k = 1. if engines_wanted and ch["shell"]<.22 else 0.
		ign = 0.
		grounded = m == "landed" or m == "docked"
		_update_bow(0.,true)
		_fold_array(0.,true)
		_apply()
	elif game and game.sfx: game.sfx.play("lock", -10.0, 0.7)

func busy() -> bool:
	if sweep_travel != sweep_goal: return true
	for key in ch:
		if absf(ch[key] - target[key]) > (0.004 if key == "vtol" else 0.001): return true
	return absf(vt_v) > 0.02

## Main drive on/off (plumes, nozzle glow). The drive also cuts out while the irises are shut.
func set_engines(on: bool) -> void:
	engines_wanted = on
	if not is_inside_tree():
		ch["iris"] = 1.0 if (not on and ch["shell"] < 0.05) else 0.0; target["iris"] = ch["iris"]; _apply()

# The gate, volume, refractive sheath and particles share the same local power.
# The roll jets are controlled separately by the wing actuators.
func _jet_power(e:Node3D,power:float) -> void:
	var lit := power>.015
	if not e.has_meta("lit") or e.get_meta("lit")!=lit:
		e.set_meta("lit",lit)
		for c in e.get_children():
			if c.is_in_group("engine_glow"): c.visible=lit
		(e.get_meta("wake") as GPUParticles3D).emitting=lit
	(e.get_meta("plume") as ShaderMaterial).set_shader_parameter("throttle",power)
	(e.get_meta("core") as ShaderMaterial).set_shader_parameter("throttle",power)
	if e.has_meta("burner"):(e.get_meta("burner") as ShaderMaterial).set_shader_parameter("throttle",power)
	var wake := e.get_meta("wake") as GPUParticles3D
	(wake.process_material as ShaderMaterial).set_shader_parameter("throttle",power)

# The port ribs leave only 30 m above the lane. Rotate the capture shoes
# and the rotor as one assembly. Spin down before folding the aperture aft.
func _fold_array(delta: float, instant := false) -> void:
	if not aperture: return
	var goal := 1. if port_clearance or sweep_goal > 0. else 0.
	if not instant and goal == 1. and array_fold == goal: return
	array_fold = goal if instant else move_toward(array_fold,goal,delta / 2.8)
	if engines_wanted:
		array_spin += delta*(.085+.16*drive_power+.13*agility)*engine_k*(1.-smoothstep(0.,.2,array_fold))
	var tilt := Basis(Vector3.RIGHT,smoothstep(.16,1.,array_fold)*PI*.5)
	var pin := Fleet.ARRAY_HINGE
	yoke.transform = Transform3D(tilt,pin-tilt*pin)
	aperture.transform = Transform3D(tilt*Basis(Vector3.BACK,array_spin),yoke.transform*Fleet.ARRAY_PIVOT)
	if pit: pit.projections.read_array(aperture.transform)

func _update_bow(delta: float, instant := false) -> void:
	if running_gear:
		running_gear.step(engine_k*drive_power,delta)
		if pit: pit.projections.read_gear(running_gear.transforms)
	if not bow: return
	var goal := bow.from_travel(sweep_travel,port_clearance)
	if goal==bow.stroke: return
	var last := bow.stroke
	bow.apply(goal if instant else move_toward(last,goal,.62*delta))
	if pit: pit.projections.read_bow(bow.pose)
	if not instant and game and game.sfx and (last<.43)!=(bow.stroke<.43):
		game.sfx.play("clunk",-12.,.64 if bow.grapple else 1.17)

func _process(delta: float) -> void:
	tt += delta
	if fixed_hull and cabin: cabin.tick(delta)
	_fold_array(delta)
	var changed := false
	if sweep_travel != sweep_goal:
		var previous := sweep_travel
		var combat := previous < 0. or (previous == 0. and sweep_goal < 0.)
		var detent := 0. if previous*sweep_goal < 0. else sweep_goal
		sweep_travel = move_toward(previous,detent,delta / (float(spec.change) if combat else SWEEP_TIME))
		changed = true
		if not fixed_hull and game and game.sfx:
			if absf(previous) < Refit.Arc.SEATED and absf(sweep_travel) >= Refit.Arc.SEATED:
				game.sfx.play("clunk", -13.0, .72)
			if absf(previous) >= Refit.Arc.CATCH and absf(sweep_travel) < Refit.Arc.CATCH:
				game.sfx.play("clunk", -14.0, 1.14)
			if sweep_travel == sweep_goal:
				if sweep_goal != 0.0: game.sfx.play("clamp_lock", -11.0, .87)
				else: game.sfx.play("clunk", -12.0, .84)
	_update_bow(delta)
	for key in ch:
		if key == "vtol" or ch[key] == target[key]: continue
		var opening: bool = target[key] < ch[key]
		# interlocks: ramp only with the gear down; gear up only once the ramp is shut;
		# the shell unfolds only after the gear is up, gear extension waits for lift
		if key == "ramp" and target["ramp"] > ch["ramp"] and ch["legs"] < 0.95: continue
		if key == "legs" and opening and ch["ramp"] > 0.02: continue
		if key == "shell" and opening and ch["legs"] > 0.15: continue
		if key == "shell" and not opening and ch["vtol"] > 0.03: continue
		if key == "legs" and not opening and ch["shell"] < 0.6 and (sweep_travel < 1. or ch["vtol"] < 0.6): continue
		dirs[key] = 1.0 if target[key] > ch[key] else -1.0
		ch[key] = move_toward(ch[key], target[key], RATES[key] * delta)
		changed = true
	# nozzle irises: shut while the drive is cold on an open shell, open before it lights
	target["iris"] = 1.0 if (not engines_wanted and ch["shell"] < 0.05) else 0.0
	# vtol: spring toward its target (held at 0 while the shell is folded)
	var vt_goal: float = target["vtol"] if ch["shell"] < 0.03 and sweep_travel >= 0. else 0.0
	if absf(ch["vtol"] - vt_goal) > 0.0004 or absf(vt_v) > 0.0004:
		var nsub := int(ceil(delta / 0.008)); var hs := delta / float(nsub)
		for _i in nsub:
			var va: float = VT_K * (vt_goal - float(ch["vtol"])) - VT_C * vt_v
			vt_v += va * hs
			ch["vtol"] = clampf(float(ch["vtol"]) + vt_v * hs, -0.05, 1.08)
		dirs["vtol"] = 1.0 if vt_v >= 0.0 else -1.0
		changed = true
	# suspension spring
	var ns2 := int(ceil(delta / 0.008)); var h2 := delta / float(ns2)
	for _j in ns2:
		var acc := 60.0 * (sink_t - sink) - 7.0 * sink_v
		sink_v += acc * h2; sink += sink_v * h2
	if absf(sink - sink_t) > 0.0005 or absf(sink_v) > 0.001:
		changed = true
		model.position.y = -sink
		if pit: pit.position = pilot_local + Vector3(0, -sink, 0)
	# warning strobes + cyan power pulse while reconfiguring
	fx_busy = move_toward(fx_busy, 1.0 if busy() else 0.0, delta * 0.8)
	if fx_busy > 0. or _last_flare != 0.:
		_last_flare = fx_busy
		for i in strobes.size():
			var on := not fixed_hull and fx_busy > 0.05 and fmod(tt * 1.4 + i * 0.37, 1.0) < 0.16
			(strobes[i][0] as Node3D).visible = on
			(strobes[i][1] as OmniLight3D).light_energy = 3.0 * fx_busy if on else 0.0
		cyan_mat.set_shader_parameter("power", 3.0 * (1.0 + fx_busy * 1.4 * pow(0.5 + 0.5 * sin(tt * 7.0), 6.0)))
	if changed:
		_apply()
		_sfx_t -= delta
		if _sfx_t <= 0.0 and game and game.sfx and not fixed_hull:
			game.sfx.play("servo", -15.0, randf_range(0.85, 1.1)); _sfx_t = 1.1
	# drive state: only with the irises open
	var want := 1.0 if (engines_wanted and ch["shell"] < 0.22 and ch["iris"] < 0.08) else 0.0
	if want > 0.5 and engine_k < 0.02:
		ign = 1.0                                       # ignition: the drive lights with a flare
		if game and game.sfx: game.sfx.play("ignite", -3.0, 1.0)
	ign = maxf(ign - delta * 0.7, 0.0)
	engine_k = move_toward(engine_k, want, delta * 1.5)
	drive_power = lerpf(drive_power,base_throttle,1.-exp(-9.*delta))
	var exhaust := engine_k*(.22+.86*drive_power+ign*.76)
	var brightness := engine_k*(.094+1.42*exhaust)
	# The smoothing accumulator stays at full precision. Re-submit the
	# shader parameters only when the GPU's float values change.
	var levels := Vector2(brightness, exhaust)
	if levels.x != _last_drive.x: engine_mat.set_shader_parameter("power", brightness)
	_last_drive = levels
	# ventral lift jets: lit with the drive during vertical flight
	var lw := 1.0 if (engines_wanted and ch["vtol"] > 0.35 and ch["shell"] < 0.05) else 0.0
	if absf(lift_k - lw) > 0.001 or (lift_k > 0.0 and ign > 0.0):
		lift_k = move_toward(maxf(0.,lift_k), lw, delta * (2.5 if lw > lift_k else 1.2))
		for e in lift_nodes:
			if fixed_hull: continue
			_jet_power(e,lift_k*(.84+ign*.34))
			var ll: OmniLight3D = (e as Node).get_meta("light", null)
			if ll:
				if not ll.has_meta("e0"): ll.set_meta("e0", ll.light_energy)
				ll.light_energy = float(ll.get_meta("e0")) * lift_k * (0.9 + 0.1 * sin(tt * 37.0))
	# Fixed ships use the same landing sequence but have no vector pods to lock.
	if fixed_hull:
		stabilization = coupling.tick(delta,sweep_travel>=1.,lift_k)
		_update_rams()
		return
	var power := coupling.tick(delta,wings[0].latched and wings[1].latched,lift_k)
	if stabilization != power:
		stabilization = power
		for wing in wings:
			wing.energize(stabilization)
	for i in navs.size(): navs[i].visible = fmod(tt * 0.9 + i * 0.27, 1.0) < 0.5
	# The centre pair brakes to idle. The outboard bells only take the
	# lift load once both yokes are locked. Trim jets cover the transition.
	var cruise := 1.-smoothstep(.02,.24,sweep_travel)
	var vertical := stabilization*engine_k*lerpf(.45,.278,ch.legs)
	for i in engine_nodes.size():
		var thrust := exhaust*cruise
		if i >= 2:
			# Hold total lift constant while shifting thrust across the beam.
			thrust += vertical*(1.+.25*lift_trim*wings[(i-2)>>1].side)
		var e := engine_nodes[i]
		_jet_power(e,thrust)
		(e.get_meta("race") as MeshInstance3D).set_instance_shader_parameter("drive",minf(1.,thrust*2.))
		var lt := e.get_meta("light") as OmniLight3D
		lt.light_energy = 2.2*thrust*(1.24 + ign*.51)*(.94 + .06*sin(tt*26.+i)*sin(tt*9.5+i))
	_update_rams()

func _physics_process(delta: float) -> void:
	if not dust or not is_inside_tree(): return
	var h := 99.0
	var hit := Vector3.ZERO
	if lift_k > 0.02:
		var from := global_position + global_transform.basis.y * -1.5
		var q := PhysicsRayQueryParameters3D.create(from, from - Vector3(0, 40, 0))
		var res := get_world_3d().direct_space_state.intersect_ray(q)
		if not res.is_empty():
			hit = res["position"]; h = from.y - hit.y
	var want := clampf(1.0 - (h - 2.0) / 22.0, 0.0, 1.0) * lift_k
	dust_k = move_toward(dust_k, want, delta * 1.5)
	dust.emitting = dust_k > 0.05
	if dust.emitting:
		dust.global_position = hit + Vector3(0, 0.4, 0)
		dust.radial_accel_min = 9.0 + 12.0 * dust_k; dust.radial_accel_max = 22.0 + 20.0 * dust_k

func _e(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)

func _apply() -> void:
	if fixed_hull:
		for p in struts: p.visible = ch.legs>0.
	else:
		for wing in wings: wing.pose(sweep_travel,ch.legs)
		if pit: pit.projections.read_arms(wings,sweep_travel,ch.legs)
	for m in movers:
		var key: String = m["ch"]
		var p: float = ch[key]
		var dr: float = dirs[key]
		var q := clampf((p - float(m["t0"])) / maxf(float(m["t1"]) - float(m["t0"]), 0.0001), 0.0, 1.0)
		var e := _ease(q, int(m["ease"]), dr)
		var fr := (1.0 - e) if int(m["inv"]) == 1 else e
		var n: Node3D = m["node"]; var rest: Transform3D = m["rest"]; var ax: Vector3 = m["axis"]
		var bas := rest.basis
		var org := rest.origin
		match str(m["kind"]):
			"rot", "gear": bas = bas * Basis(ax, deg_to_rad(float(m["amt"]) * fr))
			"slide": org += ax * float(m["amt"]) * fr
		if m.has("k2"):
			var q2 := clampf((p - float(m["t02"])) / maxf(float(m["t12"]) - float(m["t02"]), 0.0001), 0.0, 1.0)
			var ax2: Vector3 = m["ax2"]
			match str(m["k2"]):
				"rot":
					var e2 := _ease(q2, int(m["e2"]), dr)
					bas = bas * Basis(ax2, deg_to_rad(float(m["a2"]) * ((1.0 - e2) if int(m["inv2"]) == 1 else e2)))
				"slide":
					var e3 := _ease(q2, int(m["e2"]), dr)
					org += ax2 * float(m["a2"]) * ((1.0 - e3) if int(m["inv2"]) == 1 else e3)
				"pulse": org += ax2 * float(m["a2"]) * sin(PI * q2)
		if m.has("mv"):
			for x in m["mv"]:
				var pk: float = ch[x["ch"]]
				var qx := clampf((pk - float(x["t0"])) / maxf(float(x["t1"]) - float(x["t0"]), 0.0001), 0.0, 1.0)
				var ex_ := _ease(qx, int(x["e"]), dirs[x["ch"]])
				var fx := (1.0 - ex_) if int(x["inv"]) == 1 else ex_
				var axx: Vector3 = x["ax"]
				if str(x["k"]) == "slide": org += axx * float(x["a"]) * fx
				else: bas = bas * Basis(axx, deg_to_rad(float(x["a"]) * fx))
		if n.name.begins_with("G_NOZ_"):
			# Main shaft points aft. The original motor rotates around Y.
			bas=rest.basis*Basis(Vector3.BACK,PI/3.*(fr+float(ch.iris)))
		if n.name.begins_with("IRIS_"):
			# Nest the opened petals under the lip while retaining full reach when sealed.
			bas = bas.scaled(Vector3(1,1,lerpf(1.0,0.21,smoothstep(0.6,1.0,fr - float(ch.iris)))))
		if int(m["susp"]) == 1: org += ax * sink
		n.transform = Transform3D(bas, org)
		# end of stroke: a hydraulic clunk and a breath of steam at the joint
		var at_end := 1 if q >= 1.0 else (0 if q <= 0.0 else -1)
		if at_end != -1 and int(m["end"]) != -1 and at_end != int(m["end"]) and is_inside_tree() and str(m["kind"]) != "gear":
			var big: bool = n.name.begins_with("SPIKE") or n.name.begins_with("LEG") or n.name.begins_with("RAMP") or n.name.begins_with("FOOT")
			if game and game.sfx and big:
				game.sfx.play("clunk", -9.0, randf_range(0.8, 1.1))
			if big and randf() < 0.7:
				_puff(n.global_position, 0.6, 14)
				if game and game.sfx: game.sfx.play("hiss", -16.0, randf_range(0.9, 1.2))
		if at_end != -1: m["end"] = at_end
	var deployed := clampf(ch["legs"] * 2.0 - 1.0, 0.0, 1.0)
	for sp: SpotLight3D in landing_lamps:
		sp.light_energy = 3.0 * deployed
		if sp.has_meta("strut_fill"):
			(sp.get_meta("strut_fill") as OmniLight3D).light_energy = 1.45 * deployed
	_update_rams()

func set_interior_lights(on: bool) -> void:
	for o in interior_lights: o.visible = on
