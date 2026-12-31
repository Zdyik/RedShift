extends Node
## Outbound leg. Keep the Kestrel's collision bodies in a level, ship-relative
## frame while the captain is walking. Only the distant orbital scenery moves.
enum Phase { CRUISE, WALK, ARCHIVE, ALARM, END }
const TABLE := Vector3(-3.30,5.0,-18.5)
const DOOR := Vector3(-1.30,5.3,-18.92)
const CUT := 31.5
const LINES := [
	[.55, 3.65, "orin", "Flight control fault. Auto-cruise disengaged."],
	[3.95, 7.85, "cap", "Roll gain at three times normal? And the thrust limiter’s off."],
	[8.05, 11.45, "orin", "Both settings were changed from the bridge. Bay Three, before launch."],
	[11.7, 16.6, "cap", "I was off the ship for a few minutes. Someone must’ve slipped aboard at the relay."],
	[16.9, 20.15, "orin", "We’re losing attitude control. I can’t hold this orbit."],
	[20.4, 24.1, "cap", "Nereid’s close. We’ll have to put her down there. Give me manual thrust."],
	[24.45, 27.0, "orin", "Manual thrust. Entering atmosphere."],
	[27.3, 30.35, "cap", "Come on, Kestrel. Hold together."]
]
var ch
var game: Node
var hud: Hud
var ship: Node3D
var vessel: Vessel
var phase := Phase.CRUISE
var elapsed := 0.0
var progress := 0
var hologram: Node3D
var panel: Control
var alarm_lights := []
var pulse := 0.0
var alarm_sound: AudioStreamPlayer
var next_tone := 0.0
var next_line := 0
var entry_started := false
var cut_side := 1.
var archive_strips: ShaderMaterial
var next_step := 8.

func begin(chapter) -> void:
	ch = chapter
	game = ch.game
	game.sfx.drive()
	game.sfx.scene("outbound","drift","bridge")
	hud = ch.hud
	ship = ch.ship
	vessel = ch.vessel
	ch.interactables.clear()
	game.cur_interact = null
	game.hold_t = 0.0
	ch.mode = "cine"
	hud.marker = null
	hud.blips = []
	hud.side = []
	hud.hint_t = 0.
	hud.fly.jump_ready = false
	ch.station.visible = false
	for other in ch.traffic: other.visible = false
	for coating: ShaderMaterial in vessel.coatings.values():
		coating.set_shader_parameter("relay",false)
	ship.global_transform = Transform3D.IDENTITY
	ch.cam.transform = Transform3D(Basis(Vector3.RIGHT,deg_to_rad(-7)),Vector3.ZERO)
	ch.cam.fov = 74.
	ch.spd = 1280.
	ch.throttle = .53
	ch.vstick = Vector2.ZERO
	ch._outside()
	_orbit(0.)
	_shot(Vector3(74,18,117),Vector3(0,3,3),45.,0.)
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	panel = Control.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.draw.connect(_draw)
	game.sfx.play("select",-5.)

func tick(delta: float) -> void:
	if phase==Phase.END: return
	elapsed += delta
	var data: Dictionary = ch.pit.data
	data.outbound = true
	data.dist = ship.global_position.distance_to(ch.orbit[0].global_position)-20000.
	data.jump_charge = 0.
	data.speed = ch.spd
	data.throttle = ch.throttle
	data.dock_msg = "FLIGHT CONTROL FAULT" if phase==Phase.ALARM else "AUTO-CRUISE"
	data.nav_target = "NEREID" if phase==Phase.ALARM else "OUTBOUND VECTOR"
	data.blips3d = []
	ch.pit.tick(delta,Vector2.ZERO,0.,ch.throttle)
	if phase!=Phase.WALK: game.take_mouse()
	match phase:
		Phase.CRUISE:
			_orbit(elapsed)
			_shot(Vector3(74.-elapsed*6.,18.+elapsed,117.+elapsed*6.),Vector3(0,3,3),45.,0.)
			if elapsed>=3.45: hud.fade_target=1.
			if elapsed>=4.25: _bridge()
		Phase.WALK:
			_orbit(4.25 + minf(8.,elapsed*.08))
			_walk(delta)
		Phase.ALARM:
			_alarm()
	ch.sun_light.directional_shadow_max_distance = 235. if ch.ext_cam.current else 30.
	ch._fx(delta)
	if ch.bay: ch.bay.tick(ch)
	panel.queue_redraw()

func _orbit(t: float) -> void:
	for mesh in ch.orbit:
		mesh.position = Vector3(3700.-t*155.,-21700.,-6500.+t*80.)

func _shot(pos: Vector3, target: Vector3, fov: float, bank: float) -> void:
	var camera: Camera3D = ch.ext_cam
	camera.current = true
	camera.fov = fov
	camera.global_position = vessel.to_global(pos)
	camera.look_at(vessel.to_global(target),Vector3.UP)
	camera.rotate_object_local(Vector3.BACK,deg_to_rad(bank))

func _bridge() -> void:
	phase = Phase.WALK
	elapsed = 0.
	# Launch fixtures may start with the ship already on the pad.
	if not ch.shore:
		ch.shore = ShoreLeave.new()
		ch.add_child(ch.shore)
		ch.shore.ch = ch
		ch.shore.game = game
		ch.shore.vessel = vessel
		ch.shore.build_ship_doors()
	ch.on_foot = true
	ch.mode = "tp"
	ch.pl = PlayerTP.make(game)
	var pl: PlayerTP = ch.pl
	pl.minimum_y = vessel.global_position.y - 10.
	pl.surface = "metal"
	ch.add_child(pl)
	pl.spawn_at(vessel.to_global(vessel.spawn_bridge), 180.)
	ch.player = pl
	ch.shore.hud=hud
	ch.shore.equip_pack()
	for g in pl.find_children("*","GeometryInstance3D",true,false): g.layers = 4
	ch.add_char_fill(pl.cam,1.05).light_volumetric_fog_energy = 0.
	ch.set_auto_exposure(true,84.,121.,.32,1.25)
	vessel.set_interior_lights(true)
	vessel.cabin.passage_mode(0)
	for l in vessel.interior_lights:
		if l.has_meta("e0"):
			l.light_energy = l.get_meta("e0")
			l.light_color = l.get_meta("c0")
	hud.mode = "tp"
	hud.letterbox_target = 0.
	hud.fade_target = 0.
	hud.radar_range = 35.
	hud.set_objectives("AUTO-CRUISE",["Open the star map in the archives"])
	hud.show_hint("[WASD] Move   ·   Follow the blue lights to the archives",6.)
	_furnish()
	game.take_mouse()

func _furnish() -> void:
	var cyan := Mats.fixture(Color(.04,.23,.34),.4,0.,Ui.DATA,2.0)
	var amber := Mats.fixture(Color(.37,.17,.08),.4,0.,Ui.ACC,2.1)
	for i in 7:
		Kit.box(vessel,Vector3(.12,.012,.45),cyan,Vector3(-.94,4.018,-25.+i),Vector3.ZERO,0.,false).layers = 4
	# The original NAV stencil is above the doorway. Attach a lit header to the frame.
	var dark := Mats.solid(Color(.023,.042,.06),.32,.6)
	Kit.box(vessel,Vector3(.08,.25,1.55),dark,Vector3(-1.06,6.38,-18.92)).layers = 4
	Kit.label(vessel,"02   /   ARCHIVES",Vector3(-1.012,6.38,-18.92),40,Ui.DATA,1.25,Vector3(0,90,0),Ui.head).layers = 4
	_archive_wall(dark,amber)
	hologram = Node3D.new()
	vessel.add_child(hologram)
	hologram.position = TABLE+Vector3(0,.64,0)
	Kit.mi(hologram,Geo.sphere(.075,28),amber).layers = 4
	for i in 3:
		var radius := .21+i*.16
		var ring := Kit.mi(hologram,Geo.torus(radius,.004,72,6),cyan)
		ring.layers = 4
		ring.rotation.z = .39
		var body := Kit.mi(ring,Geo.sphere([.045,.033,.066][i],24),cyan,Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*radius)
		body.layers = 4
	var lamp := OmniLight3D.new()
	lamp.light_color = Ui.DATA
	lamp.light_cull_mask = 4
	lamp.omni_range = 2.5
	lamp.light_energy = 1.1
	hologram.add_child(lamp)

func _archive_wall(dark: Material, amber: Material) -> void:
	var metal := Mats.solid(Color(.17,.21,.24),.43,.48)
	archive_strips = Mats.fixture(Color(.08,.13,.18),.38,0.,Ui.DATA,1.15)
	# Shallow data banks along the rear bulkhead, clear of the desk and doorway.
	for column in 5:
		var z := -18.92+1.22*(column-2)
		Kit.box(vessel,Vector3(.09,2.44,1.19),dark,Vector3(-5.17,5.55,z)).layers = 4
		Kit.box(vessel,Vector3(.02,.022,1.09),archive_strips,Vector3(-5.11,6.65,z)).layers = 4
		Kit.label(vessel,"C   /   %02d"%(column+1),Vector3(-5.10,6.46,z),42,Ui.TXT,1.,Vector3(0,90,0),Ui.head).layers=4
		for row in 6:
			var y := 4.61+.30*row
			Kit.box(vessel,Vector3(.065,.25,1.06),metal,Vector3(-5.095,y,z)).layers = 4
			Kit.box(vessel,Vector3(.02,.085,.61),dark,Vector3(-5.059,y,z+.1)).layers = 4
			var light := amber if (row+column)%4==1 else archive_strips
			Kit.box(vessel,Vector3(.024,.035,.097),light,Vector3(-5.059,y,z-.37)).layers=4
	# Keep the map legible over the table's bright built-in light panel.
	Kit.box(vessel,Vector3(1.31,.024,1.31),dark,TABLE-Vector3.UP*.005).layers=4
	for r in [.38,.6]:
		Kit.mi(vessel,Geo.torus(r,.006,60,6),archive_strips,TABLE+Vector3.UP*.012).layers=4

func _walk(delta: float) -> void:
	var pl: PlayerTP = ch.pl
	ch.shore._ship_doors(delta,pl)
	hologram.rotation.y += delta*.28
	var p := vessel.to_local(pl.global_position)
	var near_table := p.x < -1.56 and p.distance_to(TABLE)<2.18 and absf(p.y-4.)<.18 and pl.is_on_floor()
	if near_table:
		hud.marker = null
		hud.hint_t = 0.
		hud.prompt_txt = "Archives   /   Star map & flight log"
		if Input.is_action_just_pressed("interact"): _access()
	else:
		var goal := DOOR if p.z < -21. else TABLE
		hud.marker = {"pos":vessel.to_global(goal),"label":"Archives","dist":true}

func _access() -> void:
	phase = Phase.ARCHIVE
	hud.prompt_txt = ""
	game.open_chart(true,progress,_closed)

func _closed(stage: int, read_log: bool) -> void:
	progress = stage
	if not read_log:
		phase = Phase.WALK
		if progress==3: hud.set_objectives("ARCHIVES",["Read the flight log"])
		return
	phase = Phase.ALARM
	elapsed = 0.
	ch.mode = "cine"
	ch.busy = true
	ch.on_foot = false
	ch.pl.control = false
	ch.pl.velocity = Vector3.ZERO
	ch.pl.process_mode = Node.PROCESS_MODE_DISABLED
	var actor: Actor = ch.pl.actor
	actor.process_mode = Node.PROCESS_MODE_PAUSABLE
	actor.state = "lean_table"
	actor.speed = 0.
	actor.visible = true
	for mesh in actor.find_children("*","GeometryInstance3D",true,false): mesh.transparency = 0.
	var feet := vessel.to_local(actor.global_position)
	actor.rotation.y = atan2(feet.x-TABLE.x,feet.z-TABLE.z)
	cut_side = 1. if feet.z<TABLE.z else -1.
	hud.mode = "cine"
	hud.letterbox_target = 1.
	hud.marker = null
	hud.prompt_txt = ""
	hud.hint_t = 0.
	hologram.visible = false
	archive_strips.set_shader_parameter("source",Ui.WARN)
	# A little spill from the console keeps the captain readable between flashes.
	var spill := OmniLight3D.new()
	spill.light_color = Color(.4,.66,.92)
	spill.light_energy = .85
	spill.omni_range = 3.2
	spill.light_cull_mask = 4
	spill.position = TABLE+Vector3.UP*.29
	vessel.add_child(spill)
	vessel.cabin.passage_mode(2)
	for light: Light3D in vessel.interior_lights:
		alarm_lights.append([light,light.light_energy])
		light.light_color = Color(1.,.07,.023)
	ch.dash_light.light_color = Color(1.,.045,.014)
	alarm_sound = AudioStreamPlayer.new()
	add_child(alarm_sound)
	game.sfx.scene("descent","rush","bridge","wind")
	alarm_sound.bus = Sfx.FX
	alarm_sound.stream = game.sfx.stream("denied")
	alarm_sound.volume_db = -13.
	game.sfx.play("thud",-2.,.83)
	_alarm()

func _alarm() -> void:
	var t := elapsed
	while next_line < LINES.size() and t >= LINES[next_line][0]:
		var line: Array = LINES[next_line]
		if t < line[1]: game.sfx.speak(line[2],line[3])
		next_line += 1
	pulse = .5+.5*cos(t*TAU*.88)
	if t>=next_tone and t<29.:
		var repeat := fmod(next_tone,2.5)>.1
		alarm_sound.pitch_scale = 1.13 if repeat else 1.46
		alarm_sound.play()
		next_tone += 2.125 if repeat else .375
	for l in alarm_lights:
		l[0].light_energy = l[1]*(.32+1.5*pulse)
	ch.dash_light.light_energy = .38+2.3*pulse
	if t < 2.:
		return
	if t < 8.:
		# Cut across the desk, from the side opposite the captain.
		var actor: Actor = ch.pl.actor
		var focus := vessel.to_local(actor.global_position)+Vector3.UP*1.36
		var u := smoothstep(2.,8.,t)
		var eye := TABLE+Vector3(-.84+u*.96,1.16-u*.44,cut_side*(2.45-.66*u))
		_shot(eye,focus.lerp(TABLE+Vector3.UP*.26,.32),47.,sin(5.*t)*.38)
		if t>4.:
			actor.state="talk"
			actor.head_yaw=24.*cut_side*smoothstep(5.,7.5,t)
		return
	if t<10.85:
		_run_to_bridge(t)
		return
	if ch.pl.visible:
		ch.pl.visible = false
		ch.set_auto_exposure(false)
		ch.player = ship
		game.sfx.play("clunk",-3.,.76)
	var drop := smoothstep(12.,32.,t)
	var jitter := Vector3(sin(17.*t),cos(23.*t),sin(27.*t))
	var buffeting := smoothstep(22.,31.,t)
	var roll := sin((t-8.)*.9)*(.09+.23*drop)
	var pitch := -.12-.59*drop+.043*cos(t*2.)
	# Bank about the fuselage, not the pilot's eye.
	var basis := Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll)
	ship.transform = Transform3D(basis,basis*vessel.pilot_local)
	var distance := lerpf(22800.,20465.,drop)
	var down := Vector3(.09,-1.,-.35+.25*drop).normalized()
	for mesh in ch.orbit: mesh.global_position = down*distance
	ch.spd = lerpf(1280.,630.,drop)
	ch.throttle = .56-.32*drop+.18*sin(t*5.)
	if t<13.6 or (t>=20. and t<24.3) or t>=28.:
		ch.cam.current = true
		ch.cam.position = jitter*(.002+.009*buffeting)
		ch.cam.rotation_degrees = Vector3(-7.,0.,0.)+jitter*(.12+.43*buffeting)
		ch.cam.fov = 74.+buffeting*5.
	else:
		var u := t-12.
		if t<20.:
			_shot(Vector3(-112.+u*6.,48.-u*2.,36.+u*11.),Vector3(0,2,-5),44.,-8.+u)
		else:
			_shot(Vector3(39.-(t-24.3)*8.,27.,126.-(t-24.3)*8.)+jitter*.34,Vector3(0,5,-13),51.,-4.)
	if t>=24.3 and not entry_started:
		entry_started = true
		_entry_trails()
		game.sfx.play("hiss",-1.,.63)
		game.sfx.play("ignite",-5.,.7)
	if t>=CUT:
		phase = Phase.END
		ch.finish()

func _run_to_bridge(t: float) -> void:
	# Follow the clear centreline and use the existing sliding door.
	var u := (t-8.)/2.85
	var feet := Vector3(0,4.01,lerpf(-19.50,-27.16,u))
	var actor: Actor = ch.pl.actor
	actor.state = "walk"
	actor.speed = 2.69
	actor.rotation.y = 0.
	actor.head_yaw = 0.
	ch.pl.global_position = vessel.to_global(feet)
	ch.shore._ship_doors(get_process_delta_time(),ch.pl)
	if t>=next_step:
		next_step+=.32
		game.sfx.play("step_metal",-7.,1.05)
	var eye := feet+Vector3(.49-.28*u,1.49+.20*u,2.75-.62*u)
	_shot(eye,feet+Vector3(0,1.25,-.55),59.,.6*sin(t*5.))

func _entry_trails() -> void:
	# Reuse the soft RCS sprite with a separate particle material for the hot wake.
	for side in [-1.,1.]:
		var trail := GPUParticles3D.new()
		var particles := ParticleProcessMaterial.new()
		particles.direction = Vector3(side*.19,.04,1.)
		particles.spread = 7.
		particles.initial_velocity_min = 105.
		particles.initial_velocity_max = 142.
		particles.gravity = Vector3.ZERO
		particles.scale_min = 1.2
		particles.scale_max = 3.7
		var ramp := GradientTexture1D.new()
		ramp.gradient = Gradient.new()
		ramp.gradient.set_color(0,Color(1.,.68,.24,.74))
		ramp.gradient.add_point(.26,Color(1.,.21,.04,.32))
		ramp.gradient.set_color(2,Color(.89,.11,.02,0.))
		particles.color_ramp = ramp
		trail.process_material = particles
		trail.draw_pass_1 = ch.rcs[0].draw_pass_1
		trail.position = Vector3(side*3.,2.,-44.)
		trail.lifetime = .68
		trail.amount = 230
		trail.local_coords = true
		trail.visibility_aabb = AABB(Vector3(-36,-22,-8),Vector3(72,44,118))
		vessel.add_child(trail)
		var light := OmniLight3D.new()
		light.position = Vector3(side*5.5,4.,-42.)
		light.light_color = Color(1.,.18,.025)
		light.light_energy = 7.
		light.omni_range = 19.
		vessel.add_child(light)

func _draw() -> void:
	if phase not in [Phase.CRUISE,Phase.ALARM]: return
	var size := panel.size
	var k := minf(size.x/1600.,size.y/900.)
	panel.draw_set_transform((size-Vector2(1600,900)*k)*.5,0.,Vector2.ONE*k)
	if phase==Phase.CRUISE:
		Ui.text(panel,Vector2(115,614),"AUTO-CRUISE    /    ENGAGED",21,Ui.DATA,Ui.head_wide)
		Ui.text(panel,Vector2(115,666),"All systems nominal",37,Ui.TXT,Ui.head)
		return
	var t := elapsed
	if t<8. or (t>=20. and t<24.3) or t>=28.:
		var red := Ui.WARN.lerp(Ui.ACC,pulse*.26)
		Ui.panel(panel,Rect2(92,154,480,214),1.,.93,9.,red)
		panel.draw_rect(Rect2(92,154,5,214),red)
		Ui.text(panel,Vector2(125,201),"MASTER WARNING",27,red,Ui.head_wide)
		if t<8.:
			Ui.text(panel,Vector2(125,245),"BRIDGE OVERRIDE    /    BAY 03",17,Ui.TXT2,Ui.mono)
			Ui.text(panel,Vector2(125,293),"ROLL GAIN       1.00  >  3.00",20,Ui.TXT,Ui.mono)
			Ui.text(panel,Vector2(125,334),"THRUST LIMITER    ON  >  OFF",20,Ui.TXT,Ui.mono)
		else:
			Ui.text(panel,Vector2(125,245),"NEREID    /    FORCED DESCENT",18,Ui.TXT,Ui.mono)
			Ui.text(panel,Vector2(125,293),"VELOCITY     %04d M/S"%int(ch.spd),20,Ui.TXT,Ui.mono)
			Ui.text(panel,Vector2(125,334),"ATTITUDE CONTROL LOST",20,red,Ui.head)
	for line in LINES:
		if t>=line[0] and t<line[1]:
			var w := Ui.tw(line[3],25,Ui.body_m)+64.
			Ui.band(panel,Rect2(800.-w*.5,679,w,94),Color(0.,.012,.024,.85),.065)
			Ui.text(panel,Vector2(0,713),Loc.speaker(line[2]).to_upper(),18,Ui.DATA if line[2]=="orin" else Ui.ACC,Ui.head_wide,HORIZONTAL_ALIGNMENT_CENTER,1600)
			Ui.text(panel,Vector2(0,753),line[3],25,Ui.TXT,Ui.body_m,HORIZONTAL_ALIGNMENT_CENTER,1600)
			break

func skip_step() -> void:
	if phase==Phase.WALK:
		ch.pl.global_position = vessel.to_global(Vector3(-2.04,4.05,-18.92))
		_access()
		for code in [KEY_TAB,KEY_UP,KEY_F,KEY_L,KEY_ESCAPE]:
			var e := InputEventKey.new()
			e.pressed=true
			e.keycode=code
			game.chart.handle(e)
