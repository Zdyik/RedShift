extends Node3D
## Pool the existing character rigs. Sidewalk paths belong to block addresses,
## so moving the render origin never slides a pedestrian across the street.
const Plan = preload("res://scripts/vesper/plan.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Fall = preload("res://scripts/vesper/commuter_fall.gd")
const Flow = preload("res://scripts/vesper/motor_flow.gd")
const COATS := ["373d59","ef6926","9d1f3f","426878","294842","e2bd68","193143","9ca4aa"]
const SILK := ["ff6331","72ffff","ef3e80","6d74e3","ffbc4c","68d4ae"]
const WALKERS := 32
const PER_BLOCK := 48
const LANE := Plan.BLOCK-22.
const RANGE := 64.
var elapsed := 0.
var actors: Array[Actor] = []
var paths := {}
var free_slots: Array[int] = []
var contact := ShaderMaterial.new()
var feet: MeshInstance3D
var shoes: Array[MeshInstance3D] = []
var indoor_y := -1.
var player: PlayerTP
var canopy := ArrayMesh.new()
var ribs: ArrayMesh
var wardrobe := preload("res://scripts/vesper/raingear.gd").new()
var umbrellas := {}
var rainfall:=1.
var wind:=Vector2.ZERO
var cooks: Array[Actor] = []
var signal_clock := 0.
var wetness := 0.
var _users: Array[Actor] = []
var _falls: Dictionary[Actor,Fall] = {}

func road_users() -> Array[Actor]:
	return _users

func road_velocity(a: Actor) -> Vector3:
	return _falls[a].velocity if _falls.has(a) else -a.basis.z*a.speed

func road_height(a: Actor) -> float:
	return _falls[a].height() if _falls.has(a) else a.spec.height

func road_hit(a: Actor, delta_v: Vector3, severity: float, normal: Vector3) -> void:
	if not a in _users or severity<.75 or delta_v.length_squared()<.04: return
	if not _falls.has(a):
		var fall := Fall.new()
		add_child(fall)
		fall.begin(a,road_velocity(a))
		_falls[a] = fall
	_falls[a].hit(delta_v,severity,normal)

func shift_origin(delta: Vector3) -> void:
	for a in _users: a.position += delta
	for fall: Fall in _falls.values():
		fall.position += delta
		fall.target += delta

func _release(a: Actor) -> void:
	_falls[a].queue_free()
	_falls.erase(a)
	a.state = "walk"
	a.down_time = 0.
	a.J.hips.position.x = 0.

func reset() -> void:
	# A new landing discards old routes. An origin shift instead keeps
	# the same walkers and transforms both the targets and the bodies.
	for a: Actor in _falls.keys(): _release(a)
	for slot: int in paths.values():
		actors[slot].hide()
		actors[slot].process_mode = Node.PROCESS_MODE_DISABLED
		free_slots.append(slot)
	paths.clear()
	_users.clear()

func _physics_process(dt: float) -> void:
	if _falls.is_empty(): return
	for a: Actor in _falls.keys():
		if _falls[a].step(dt,wetness): _release(a)

func _ready() -> void:
	contact.shader = preload("res://shaders/vesper/sole.gdshader")
	feet = _shade(self)
	_canopy_mesh()
	process_priority = 3

func _shade(parent: Node3D) -> MeshInstance3D:
	var patch := PlaneMesh.new()
	patch.size = Vector2(1.46,1.56)
	return Kit.mi(parent,patch,contact,Vector3(0.,.004,0.),Vector3.ZERO,Vector3.ONE,false)

func _feet(patch: MeshInstance3D, actor: Actor) -> void:
	var scale_m := float(actor.spec.get("height",1.75))/1.75
	# The shoe mesh is centred 48 mm ahead of the ankle, its lowest
	# point is 70 mm below. Use the live pose, including stride and jumps.
	var offset := Vector3(0.,-.07,-.048)*scale_m
	var inv := patch.global_transform.affine_inverse()
	var a: Vector3 = inv*(actor.J.an_l.global_transform*offset)
	var b: Vector3 = inv*(actor.J.an_r.global_transform*offset)
	patch.set_instance_shader_parameter("left_foot",Vector4(a.x,a.z,a.y,scale_m))
	patch.set_instance_shader_parameter("right_foot",Vector4(b.x,b.z,b.y,scale_m))

func _canopy_mesh() -> void:
	var g := SurfaceTool.new()
	g.begin(Mesh.PRIMITIVE_TRIANGLES)
	var f := Forge.new()
	f.paint(Color("78868d"),.31,.65)
	for side in 40:
		if side%4==0:
			var axis := Vector3.RIGHT.rotated(Vector3.UP,-TAU*side/40.)
			var spine := []
			for i in 6:
				var u := .2*i
				spine.append(axis*.58*u+Vector3.UP*(.835-.23*u*u))
			f.pipe(spine,.003,5)
			f.rod(Vector3.UP*.57,spine[3],.0035,.0035,5)
			f.ball(spine[5],Vector3(.006,.009,.006),6,4)
		for ring in 5:
			for corner: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var t := (ring+corner.y)*.2
				var azimuth := (side+corner.x)/40.
				var a := TAU*azimuth
				var scallop := sin(PI*fposmod(azimuth*10.,1.))*t*t
				var r := .58*t-.039*scallop
				g.set_uv(Vector2(azimuth,t))
				g.add_vertex(Vector3(cos(a)*r,.84-.23*t*t+.016*scallop,sin(a)*r))
	g.generate_normals()
	canopy = g.commit()
	f.paint(Color("252a30"),.53,.23)
	f.rod(Vector3.UP*.538,Vector3.UP*.595,.022,.016,12)
	f.rod(Vector3.UP*.825,Vector3.UP*.885,.02,.013,12)
	ribs = Batch.near_mesh(f)

func populate() -> void:
	var rod := Mats.std(Color("748991"),.29,.7)
	if player:
		wardrobe.fit(player.actor,-1)
		# New attachments share the player's existing near-camera fade.
		player._meshes.assign(player.actor.find_children("*","GeometryInstance3D",true,false))
	for i in WALKERS:
		var person := Actor.make("Commuter%02d" % i, {
			"resident":true, "female":i%3 == 0, "backpack":i%4 == 1, "coat":i%5 in [0,1,3],
			"height":1.61+.04*(i%8), "top":Color(COATS[i%8]), "pants":Color("242731"),
			"skin":Color(["e6b095","a8755a","7a4833","bc906e"][i%4]),
			"hair":["bun","short","short","ponytail"][i%4],
			"hair_col":Color(["383035","171718","5f3e24","8a877c","35263a"][i%5])})
		person.phase = i*1.43
		wardrobe.fit(person,i)
		person.state = "walk"
		person.visible = false
		person.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(person)
		actors.append(person)
		free_slots.append(i)
		shoes.append(_shade(person))
		if i%3 == 1: continue
		var umbrella := Node3D.new()
		person.prop_r.add_child(umbrella)
		umbrella.name = "Umbrella"
		umbrella.position = wardrobe.GRIP*person.spec.height/1.75
		umbrellas[i] = umbrella
		var nylon := ShaderMaterial.new()
		nylon.shader = preload("res://shaders/vesper/canopy.gdshader")
		nylon.set_shader_parameter("tint",Color(SILK[(i*5)%6]))
		var radius := .93+.043*(i%6)
		Kit.mi(umbrella,canopy,nylon,Vector3.ZERO,Vector3.ZERO,Vector3(radius,1.,radius))
		var frame := Kit.mi(umbrella,ribs,wardrobe.hardware,Vector3.ZERO,Vector3.ZERO,Vector3(radius,1.,radius),false)
		frame.visibility_range_end = 18.
		Kit.cyl(umbrella,.012,.99,rod,Vector3(0.,.395,0.),Vector3.ZERO,8)
		Kit.cyl(umbrella,.025,.20,rod,Vector3.ZERO,Vector3.ZERO,8)
	# Three reusable attendants for the food and coffee carts. Keep the rigs
	# out of the streaming path and leave them asleep outside the square.
	for i in 3:
		var cook := Actor.make("Attendant%d"%i,{"resident":true,"female":i==1,"height":1.8-.056*i,
			"top":Color(["cf712f","698394","c94438"][i]),"pants":Color("20272a")})
		wardrobe.fit(cook,1+i*3)
		cook.visible = false
		cook.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(cook)
		cooks.append(cook)
		_shade(cook)

func _staff() -> void:
	for i in cooks.size():
		var chef := cooks[i]
		if not chef.visible: continue
		var t := elapsed+i*1.37
		var reach := .5+.5*sin(2.5*t)
		var turn := .35*sin(.91*t)
		chef.J.chest.rotation = Vector3(-.16-.058*reach,turn,0.)
		chef.J.head.rotation = Vector3(-.26+.19*cos(t*1.6),turn*.72,0.)
		chef.J.sh_r.rotation_degrees = Vector3(50.+reach*21.,0.,7.)
		chef.J.el_r.rotation_degrees.x = 50.-reach*14.
		chef.J.sh_l.rotation_degrees = Vector3(31.-reach*13.,0.,-6.)
		chef.J.el_l.rotation_degrees.x = 76.+reach*9.

func _place_staff(where: Vector3) -> void:
	var kitchen := get_tree().get_first_node_in_group("vesper_kitchens") as Node3D
	var poses: Array = kitchen.get_meta("kitchen_poses") if kitchen else []
	for i in cooks.size():
		var chef := cooks[i]
		var active := false
		if i<poses.size():
			var at: Transform3D = kitchen.transform * poses[i]
			at.origin += at.basis*Vector3(.31,0.,-1.01)
			active = where.distance_squared_to(at.origin)<48.*48.
			if active:
				at.basis *= Basis(Vector3.UP,PI+.16)
				chef.transform = at
		if active == chef.visible: continue
		chef.visible = active
		chef.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED

func _stride(a: Actor, slot: int) -> void:
	# Follow the ground backwards at actual walking speed while each foot is
	# planted. Solve the two leg segments for that ankle, then lift the toe.
	var k: float = a.spec.height/1.75
	var period := 1.12*k/a.speed
	var clock := fposmod(elapsed/period+slot*.373,1.)
	var swing := cos(clock*TAU)
	var lift := .018-.024*cos(clock*TAU*2.)
	a.J.hips.position = Vector3(-sin(clock*TAU)*.018,.924+lift,0.)*k
	for leg in 2:
		var phase := fposmod(clock+.5*leg,1.)
		var flight := clampf((phase-.53)/.47,0.,1.)
		var foot := 1.12*(minf(phase,.53)-.265-.53*smoothstep(0.,1.,flight))
		var drop := .924+lift-.11-.119*sin(flight*PI)
		var knee := acos(clampf((foot*foot+drop*drop-.44*.44-.43*.43)/(.88*.43),-1.,1.))
		var hip := atan2(-foot,drop)+atan2(.43*sin(knee),.44+.43*cos(knee))
		var side := "l" if leg==0 else "r"
		a.J["hip_"+side].rotation.x = hip
		a.J["kn_"+side].rotation.x = -knee
		a.J["an_"+side].rotation.x = knee-hip-.24*sin(TAU*flight)
	a.J.sh_l.rotation.x = -.30*swing
	a.J.sh_r.rotation.x = .30*swing
	a.J.chest.rotation.y = -.09*swing
	a.J.hips.rotation.y = .066*swing
	a.J.head.rotation.y = sin(elapsed*.83+slot*2.53)*.19
	a.J.head.rotation.x = -.077+sin(elapsed*1.33+slot)*.034

func _process(_dt: float) -> void:
	_staff()
	# Hold the handle after the normal arm swing has been evaluated.
	for slot: int in paths.values():
		var a := actors[slot]
		if _falls.has(a) and not _falls[a].returning:
			_falls[a].pose()
			wardrobe.adjust(a)
			shoes[slot].hide()
			if umbrellas.has(slot): umbrellas[slot].hide()
			continue
		var near := player and a.position.distance_squared_to(player.position)<25.*25.
		if near:
			if a.speed>.01: _stride(a,slot)
			else: a.J.hips.position.x = 0.
			_feet(shoes[slot],a)
		else:
			a.J.hips.position.x = 0.
		shoes[slot].visible = near
		wardrobe.adjust(a)
		if not umbrellas.has(slot): continue
		# Vary when people open their umbrellas. Keep a dry interval dry
		# even when walkers from the previous shower return to the pool.
		var hand: Node3D = umbrellas[slot]
		var threshold:=.024+.015*float(slot%7)
		var opening:=smoothstep(threshold,threshold+.061,rainfall)
		hand.visible=opening>.01
		if not hand.visible:
			a.prop_r.rotation_degrees.x=0.
			continue
		a.J.sh_r.rotation_degrees = Vector3(17.,0.,6.)
		a.J.el_r.rotation_degrees = Vector3(105.,0.,0.)
		a.prop_r.rotation_degrees.x = -36.
		var tilt := sin(elapsed*1.65+a.seed)*.019
		var lean:=Basis.from_euler(Vector3(-wind.y*.009,0.,wind.x*.009))
		var spread:=lerpf(.11,1.,opening)
		hand.global_basis = lean*a.global_basis*Basis.from_euler(Vector3(.32+tilt,0.,.24-tilt))*Basis.from_scale(Vector3(spread,1.,spread))
	if player:
		wardrobe.adjust(player.actor)
		var p := player.position
		var curb := minf(absf(fposmod(p.x+Plan.MID,Plan.BLOCK)-Plan.MID),absf(fposmod(p.z+Plan.MID,Plan.BLOCK)-Plan.MID))
		var ground := .12 if curb >= 8. else 0.
		if indoor_y >= 0.: ground = indoor_y
		feet.position = Vector3(p.x,ground+(.037 if indoor_y >= 0. else .004),p.z)
		feet.global_rotation.y = player.actor.global_rotation.y
		_feet(feet,player.actor)

func _place(key: Vector3i, live: Dictionary, at: Vector3, speed: float, yaw: float) -> void:
	if not paths.has(key):
		if free_slots.is_empty(): return
		paths[key] = free_slots.pop_back()
		var newcomer := actors[paths[key]]
		newcomer.health = newcomer.max_health
		newcomer.visible = true
		newcomer.process_mode = Node.PROCESS_MODE_INHERIT
		_users.append(newcomer)
	var a := actors[paths[key]]
	live[key] = true
	if _falls.has(a):
		_falls[a].target = at
		return
	a.speed = speed
	a.state = "walk" if speed>0. else "idle"
	a.position = at
	a.rotation.y = yaw

func _crosswalk(where: Vector3, origin: Vector2i, live: Dictionary) -> void:
	# The painted stripes are 11 m from the node. The two walkers travel
	# parallel to green traffic, return along the pavement and wait at red.
	var cell := origin+Vector2i(roundi(where.x/Plan.BLOCK),roundi(where.z/Plan.BLOCK))
	if not Flow.inside(cell) or Flow.Bridge.crossing(cell): return
	var hub := Plan.offset(cell-origin)
	if hub.distance_squared_to(where)>(RANGE+27.)*(RANGE+27.): return
	for d in 2:
		var key := Vector3i(cell.x,cell.y,-1-d)
		var along: Vector3 = Flow.AX[d]
		var right: Vector3 = Flow.AX[d+1]
		var lane := right*(1. if hash(key)%2 else -1.)
		var period := Flow.HALF_PERIOD*2.
		var cycle := signal_clock+Flow.offset(cell,d)
		var phase := fposmod(cycle,period)
		var sign_d := 1. if floori(cycle/period)%2==0 else -1.
		var t := clampf((phase-.45)/(Flow.GREEN-.65),0.,1.)
		var away := clampf(phase-12.,0.,8.)-clampf(phase-21.,0.,8.)
		var cross_m := sign_d*lerpf(-10.6,10.6,t)
		var p := hub+along*cross_m+lane*(11.+1.38*away)
		if p.distance_squared_to(where)>RANGE*RANGE: continue
		p.y = .12*smoothstep(7.78,8.21,absf(cross_m))
		var speed := 21.2/(Flow.GREEN-.65) if t>0. and t<1. else 0.
		var forward := along*sign_d
		var yaw := atan2(-forward.x,-forward.z)
		var turn := atan2(-lane.x,-lane.z)
		yaw = lerp_angle(yaw,turn,smoothstep(Flow.GREEN-.2,12.,phase))
		yaw = lerp_angle(yaw,turn+PI,smoothstep(20.,21.,phase))
		yaw = lerp_angle(yaw,atan2(forward.x,forward.z),smoothstep(29.,30.,phase))
		if (phase>12. and phase<20.) or (phase>21. and phase<29.): speed = 1.38
		_place(key,live,p,speed,yaw)

func follow(where: Vector3, origin: Vector2i, dt: float) -> void:
	_place_staff(where)
	# Each walker wraps its own route. There is no shared cycle for mixed speeds.
	elapsed += dt
	var center := Plan.cell_at(where,origin)
	var live := {}
	_crosswalk(where,origin,live)
	for x in range(-1,2):
		for z in range(-1,2):
			var c := center+Vector2i(x,z)
			if not Plan.valid(c): continue
			var base := Plan.offset(c-origin)+Plan.CENTRE+Vector3.UP*.12
			if base.distance_squared_to(where) > 195.*195.: continue
			var concourse: bool = c==Plan.STOPS[Plan.district(c)]+Vector2i.UP
			var ramp:=Plan.feeder(c)
			# Public plazas have a promenade between the plinth and the
			# canopies, and a second walk outside the row of vendors.
			for i in range(PER_BLOCK+(19 if concourse else 0)):
				var key := Vector3i(c.x,c.y,i)
				var direction := 1. if i%2 == 0 else -1.
				var speed := 1.18+.074*(hash(key)%6)
				var span := LANE if i<PER_BLOCK else (46. if i<PER_BLOCK+8 else 96.)
				var phase := (hash(key)%900)*.01+i*span*4./PER_BLOCK if i<PER_BLOCK else (hash(key)%1000)*.004*span
				var t := fposmod(phase+elapsed*speed*direction,span*4.)
				var side := floori(t/span)
				var axes := Basis(Vector3.UP,PI*.5*side)
				var along := fmod(t,span)-span*.5
				var edge := span*.5-1.5
				var turn := signf(along)*maxf(absf(along)-edge,0.)*PI/6.
				var radius := 1.5+.68*direction
				var at := base+axes*Vector3(clampf(along,-edge,edge)+sin(turn)*radius,0.,edge+cos(turn)*radius)
				if (ramp==3 and side==3) or (ramp==4 and side==1):
					# The access ramp replaces the old pavement here. Divert
					# around the abutment, on the plaza side of the kerb.
					var shift:=-1. if ramp==4 else 1.
					var along_z:=at.z-base.z+Plan.MID
					var curve:=smoothstep(41.,71.,along_z)*(1.-smoothstep(119.,159.,along_z))
					at.x+=shift*6.95*curve
					var dz:=smoothstep(41.,71.,along_z+1.)*(1.-smoothstep(119.,159.,along_z+1.))
					turn+=atan(shift*6.95*(dz-curve))
				if where.distance_squared_to(at) > RANGE*RANGE: continue
				_place(key,live,at,speed,PI*.5*(side-direction)+turn)
	for key: Vector3i in paths.keys():
		if live.has(key): continue
		var slot: int = paths[key]
		var a := actors[slot]
		if _falls.has(a):
			if a.position.distance_squared_to(where)<RANGE*RANGE: continue
			_release(a)
		_users.erase(a)
		paths.erase(key)
		actors[slot].visible = false
		actors[slot].process_mode = Node.PROCESS_MODE_DISABLED
		free_slots.append(slot)
