extends SceneTree
## Station pass checks. Uses ordinary movement input and the game's own collision.
##   --headless --fixed-fps 60 --script res://tests/ch01_station.gd -- test=station ch=1 q=2 docked=1
## Lane clearance reads the multi-mesh transforms, which a headless renderer does not keep. Run it windowed:
##   --windowed --fixed-fps 60 --script res://tests/ch01_station.gd -- test=station ch=1 q=0 docked=1 part=lanes
## Walks from the market lift to the tea house, round both ends of it, and back to the lift doors,
## then up the stair to Line 3's platform, across the park to the lookout, through the train timetable, and
## finally flight collision on the arcs, the inner ring, the radiators and the piers, and the space round both lanes.
var game
var ch
var st: Station
var pl
var faults := []
var goal := Vector3.ZERO
var walking := false
var clearance := 99.0
var closest := ""

func _initialize(): run.call_deferred()

func check(ok: bool, what: String):
	print("  ok    " if ok else "  FAULT ",what)
	if not ok: faults.append(what)

func run():
	seed(77601)
	root.disable_3d = "part=lanes" in OS.get_cmdline_user_args()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch = game.chapter
	st = ch.station
	for i in 90: await physics_frame
	pl = ch.pl
	if game.targs.get("part","")!="lanes":
		await walk_market()
		await walk_line3()
		await walk_park()
		timetable()
		solids()
	if DisplayServer.get_name()=="headless": print("FLIGHT LANES  not measured: needs a renderer (part=lanes)")
	else:
		lanes()
		traffic()
	print("STATION OK" if faults.is_empty() else "STATION FAIL "+str(faults))
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	game.queue_free()
	for i in 20: await process_frame
	quit(0 if faults.is_empty() else 1)

func _physics_process(_dt):
	if not walking: return false
	# Steer with the camera yaw and hold the forward key, as a player would.
	var to: Vector3 = goal-pl.global_position
	pl.yaw = rad_to_deg(atan2(-to.x,-to.z))
	return false

# ------------------------------------------------------------------ on foot
func spot(x: float, z: float) -> Vector3:
	# Shop frame (x along the ring, z toward the street) to world, on the paving.
	return st.global_transform*preload("res://scripts/relay_market.gd").shop_frame()*Vector3(x,0,z)

func to_shop(world: Vector3) -> Vector3:
	return (st.global_transform*preload("res://scripts/relay_market.gd").shop_frame()).affine_inverse()*world

func sees(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from,to)
	q.exclude = [pl.get_rid()]
	return pl.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func stride(x: float, z: float, label: String, tolerance := .35):
	goal = spot(x,z)
	walking = true
	Input.action_press("f")
	var started: Vector3 = pl.global_position
	var budget := int(Vector2(goal.x-started.x,goal.z-started.z).length()/pl.jog*60.*1.6)+60
	var n := 0
	var low := 9.
	var high := -9.
	while n<budget:
		await physics_frame
		n += 1
		var h := to_shop(pl.global_position).y
		low = minf(low,h)
		high = maxf(high,h)
		var left: Vector3 = goal-pl.global_position
		left.y = 0
		if left.length()<tolerance: break
	Input.action_release("f")
	walking = false
	var miss: Vector3 = goal-pl.global_position
	miss.y = 0
	check(miss.length()<tolerance+.3,"%s in %.1f s (%.2f m off)" % [label,n/60.,miss.length()])
	return Vector2(low,high)

func walk_market():
	print("MARKET WALK")
	var shore = ch.shore
	await shore.test_lift("trade")
	for i in 150: await physics_frame
	while game.hud.dialogue_active(): game.hud.advance(); await physics_frame
	var lift_sign := spot(19.2,-33.6)+Vector3.UP*5.5
	var shop_sign := spot(0,-2.7)+Vector3.UP*4.8
	var eye := Vector3.UP*1.55
	var cam: Camera3D = pl.cam
	var aim := cam.unproject_position(shop_sign)/Vector2(root.get_visible_rect().size)
	check(not cam.is_position_behind(shop_sign) and aim.x>.12 and aim.x<.88 and aim.y>.05 and aim.y<.8,"shop sign on screen when the lift opens (%.2f, %.2f)" % [aim.x,aim.y])
	check(sees(pl.global_position+eye,shop_sign),"clear line from the lift to the shop sign")
	var band: Vector2 = await stride(19.2,-26,"out of the lift")
	check(band.x>-.24 and band.y<.12,"feet on the deck and paving (%.2f to %.2f m)" % [band.x,band.y])
	band = await stride(1.5,-9,"floor inlay to the awning")
	check(band.x>-.03 and band.y<.06,"feet on the paving, not in it (%.2f to %.2f m)" % [band.x,band.y])
	await stride(1.4,-2.75,"up to the counter",.45)
	check(sees(pl.global_position+eye,lift_sign),"lift sign visible from the counter")
	await stride(1.5,-5.2,"back from the counter")
	await stride(8,-3.4,"to the passage by the lift side")
	await stride(8,3.6,"through the first passage")
	check(sees(pl.global_position+eye,lift_sign),"lift sign visible from the first passage")
	await stride(4.6,8.2,"round the pallet")
	await stride(.7,11.2,"past the cart")
	check(sees(spot(20,12)+eye,lift_sign),"lift sign visible from the street, under the arcade")
	await stride(-7.8,9.4,"past the loading bay")
	await stride(-8,-3.6,"back through the second passage")
	check(sees(pl.global_position+eye,lift_sign),"lift sign visible from the second passage")
	await stride(-6.2,-9.2,"round the standing tables")
	await stride(1.5,-9.4,"onto the inlay")
	await stride(19.2,-26,"inlay back to the lift")
	await stride(19.2,-34.9,"to the lift doors",.5)
	for i in 6: await process_frame
	check(game.hud.prompt_txt=="Call the lift","lift answers at the doors (\"%s\")" % game.hud.prompt_txt)
	# Solid props must not trap anyone who walks straight at them.
	for aimed in [[Vector2(-1,-6),Vector2(-1,1),"counter"],[Vector2(-7.6,8.2),Vector2(-2.7,8.2),"cart"],[Vector2(2.7,8.4),Vector2(2.7,4),"pallet"]]:
		pl.global_position = spot(aimed[0].x,aimed[0].y)+Vector3.UP*.1
		goal = spot(aimed[1].x,aimed[1].y)
		walking = true
		Input.action_press("f")
		for i in 100: await physics_frame
		Input.action_release("f")
		walking = false
		var p := to_shop(pl.global_position)
		var outside := absf(p.x)>6.3 or p.z<-2.4 or p.z>3
		check(outside and p.y<.15 and p.y>-.05,"%s stops the player at (%.2f, %.2f), height %.2f" % [aimed[2],p.x,p.z,p.y])
	# Everyone on the street stands on its paving. Measured against collision, not the formula that placed them.
	var space: PhysicsDirectSpaceState3D = pl.get_world_3d().direct_space_state
	var up := st.global_basis.y.normalized()
	var low := 0.
	var high := 0.
	var counted := 0
	for id in shore.npcs:
		var n: Dictionary = shore.npcs[id]
		var p: Vector3 = n.a.global_position
		if st.city.zone_of(st.to_local(p))!="canyon" or absf(st.to_local(p).x)>690. or n.a.state=="sit": continue
		var q := PhysicsRayQueryParameters3D.create(p+up*1.2,p-up*2.)
		var skip := [pl.get_rid()]
		for body in n.a.find_children("*","CollisionObject3D",true,false): skip.append(body.get_rid())
		q.exclude = skip
		var hit := space.intersect_ray(q)
		if hit.is_empty(): check(false,"%s has nothing under foot" % id); continue
		if id=="teahand": continue        # stands on the kiosk plinth, inside its collision
		var h := up.dot(p-hit.position)
		low = minf(low,h)
		high = maxf(high,h)
		counted += 1
	check(counted>15 and low>-.06 and high<.06,"%d people stand on the paving (%.2f to %.2f m)" % [counted,low,high])

const District = preload("res://scripts/relay_district.gd")
const Garden = preload("res://scripts/relay_garden.gd")
const Transit = preload("res://scripts/relay_transit.gd")

func stroll(place: Vector3, label: String, tolerance := .45) -> float:
	# Like stride, for anywhere: walks to a point in station space. Gives back the height gained, along local up.
	goal = st.to_global(place)
	walking = true
	Input.action_press("f")
	var started: Vector3 = pl.global_position
	var budget := int(Vector2(goal.x-started.x,goal.z-started.z).length()/pl.jog*60.*1.8)+90
	var n := 0
	while n<budget:
		await physics_frame
		n += 1
		var left: Vector3 = goal-pl.global_position
		left.y = 0
		if left.length()<tolerance: break
	Input.action_release("f")
	walking = false
	var miss: Vector3 = goal-pl.global_position
	miss.y = 0
	check(miss.length()<tolerance+.35,"%s in %.1f s (%.2f m off)" % [label,n/60.,miss.length()])
	return pl.global_position.y-started.y

func walk_line3():
	print("LINE 3 WALK")
	var at := func(x: float, z: float) -> Vector3: return District.street(x,z).origin
	pl.global_position = st.to_global(at.call(0.,346.))+Vector3.UP*.2
	for i in 20: await physics_frame
	await stroll(at.call(4.4,384.),"from the lift toward the trams")
	await stroll(at.call(4.4,412.),"between the shops")
	await stroll(at.call(-18.6,414.),"along the back of the row")
	await stroll(at.call(-18.2,422.1),"to the foot of the stair")
	var up: float = await stroll(at.call(8.,422.1),"up the stair")
	check(absf(up-Transit.DECK)<.5,"on the platform (%.2f m up, %.2f wanted)" % [up,Transit.DECK])
	await stroll(at.call(44.,422.6),"along the platform")
	check(absf(st.to_local(pl.global_position).y-(at.call(44.,422.6).y+Transit.DECK))<.5,"still on the platform")
	goal = st.to_global(at.call(44.,430.))
	walking = true
	Input.action_press("f")
	for i in 120: await physics_frame
	Input.action_release("f")
	walking = false
	check(st.to_local(pl.global_position).z<425.2,"the platform edge stops the player (z %.2f)" % st.to_local(pl.global_position).z)
	await stroll(at.call(8.,422.1),"back along the platform",.6)
	var down: float = await stroll(at.call(-18.2,422.1),"down the stair",.6)
	check(absf(down+Transit.DECK)<.6,"back on the street (%.2f m)" % down)

func walk_park():
	print("PARK WALK")
	await ch.shore.test_lift("home")
	for i in 170: await physics_frame
	while game.hud.dialogue_active(): game.hud.advance(); await physics_frame
	var at := func(x: float, z: float) -> Vector3: return Garden.spot(x,z).origin
	await stroll(at.call(3.,372.),"out of the lift")
	await stroll(at.call(30.,388.),"across the lawn")
	await stroll(at.call(66.,388.),"to the cafe tables",.9)
	await stroll(at.call(52.,430.),"to the middle walk")
	await stroll(at.call(52.,Garden.stream_z(52.)-6.),"to the footbridge")
	await stroll(at.call(52.,Garden.stream_z(52.)+6.),"over the stream")
	await stroll(at.call(0.,430.),"back to the middle walk",.9)
	await stroll(at.call(-118.,446.),"down the walk",1.)
	await stroll(Vector3(st.city.pt.telescope.x,st.city.pt.telescope.y,st.city.pt.telescope.z),"to the telescope",.9)
	for i in 6: await process_frame
	check(game.hud.prompt_txt=="Look through the telescope","telescope answers (\"%s\")" % game.hud.prompt_txt)

func timetable():
	# One whole round of every train in quarter seconds: they stop where the platforms are, open their doors
	# only at a stand, and never pull harder than standing passengers can take.
	print("LINE 3 TIMETABLE")
	var line = st.city.transit
	var worst := 0.
	var ajar := 0.
	var stood := {}
	for way in [1,-1]:
		var before := Vector2(line._place(way,0.).x,0.)
		var speed := 0.
		for i in range(1,int(line.round_time*4.)):
			var now: Vector2 = line._place(way,i*.25)
			var v := (now.x-before.x)/.25
			if i>1: worst = maxf(worst,absf(v-speed)/.25)
			if now.y>.01:
				ajar = maxf(ajar,absf(v))
				for s in Transit.STOPS:
					if absf(now.x-s)<.05: stood["%d %d" % [way,int(s)]] = true
			speed = v
			before = now
	check(stood.size()==Transit.STOPS.size()*2,"doors open at %d of %d platforms" % [stood.size(),Transit.STOPS.size()*2])
	check(ajar<.01,"doors stay shut while moving (%.3f m/s)" % ajar)
	check(worst<Transit.PULL*1.15,"hardest pull %.2f m/s2" % worst)
	print("  a round takes %.0f s, so a train every %.0f s" % [line.round_time,line.round_time/Transit.SERVICE])

# ------------------------------------------------------------------ in flight
func lanes():
	print("FLIGHT LANES")
	# Lanes run straight down z, so the gap is the distance in the plane across them. Every vertex of the solid
	# exterior and every box of the tunnel lining counts, from the hall wall to well past the arcs, with the arcs
	# checked through a full turn.
	for lane in [["inbound",18.],["outbound",-18.]]:
		var gap := 999.
		var seen := 0
		var who := ""
		for step in 12:
			for hub in st.outside.arcs: hub.rotation.z = TAU*step/12.
			for n in get_nodes_in_group("relay_hull") if step==0 else st.outside.arcs.map(func(h): return h.get_child(0)):
				var places := []
				var mesh: Mesh
				var to_station: Transform3D = st.global_transform.affine_inverse()*n.global_transform
				if n is MultiMeshInstance3D:
					mesh = n.multimesh.mesh
					for i in n.multimesh.instance_count: places.append(to_station*n.multimesh.get_instance_transform(i))
				else:
					mesh = n.mesh
					places.append(to_station)
				if not mesh is ArrayMesh: continue
				for t: Transform3D in places:
					var box := t*mesh.get_aabb()
					if box.position.x>420. or box.end.x<-420. or box.position.y>260. or box.end.z<655.: continue
					var arrays := mesh.surface_get_arrays(0)
					var used := {}               # corners of the triangles drawn, not spare points of the grid
					for k in arrays[Mesh.ARRAY_INDEX]: used[k] = true
					for k in used:
						var p: Vector3 = t*arrays[Mesh.ARRAY_VERTEX][k]
						if p.z<655. or p.z>2300.: continue
						seen += 1
						var d := Vector2(p.x-lane[1],p.y-(Station.TUN_CY-2.)).length()
						if d<gap:
							gap = d
							who = n.name
		var lining := st.get_node("InboundAirlock")
		for batch in lining.find_children("*","MultiMeshInstance3D",true,false):
			for i in batch.multimesh.instance_count:
				var t: Transform3D = batch.multimesh.get_instance_transform(i)
				if t.origin.length()<1.: continue
				seen += 1
				var half: Vector3 = t.basis.get_scale()*.5
				var q := Transform3D(t.basis.orthonormalized(),t.origin).affine_inverse()*Vector3(lane[1],Station.TUN_CY-2.,t.origin.z)
				var d := (q.abs()-half).clamp(Vector3.ZERO,Vector3.INF).length()
				if d<gap:
					gap = d
					who = "tunnel "+batch.name
		print("  LANE ",lane[0]," nearest of ",seen," points: ",snappedf(gap,.01)," m  ",who)
		check(seen>5000 and gap>=22.,"%s lane keeps the ship's 22 m collision radius" % lane[0])

func traffic():
	# The ships fly in the vertex shader, so their paths are worked out again here, the same way, for every ship
	# in every lane through ten minutes, against the two lines a pilot flies from 1.7 km out to the door.
	print("TRAFFIC")
	var near := 1e9
	var who := ""
	var ships := 0
	for mi in st.get_node("Traffic").get_children():
		if not mi is MultiMeshInstance3D or not mi.material_override is ShaderMaterial: continue
		var m: ShaderMaterial = mi.material_override
		if m.get_shader_parameter("lane")==null or str(mi.name).ends_with("Wake"): continue
		var got := func(k: String, d): 
			var v = m.get_shader_parameter(k)
			return d if v==null else v
		var lane: int = got.call("lane",0)
		var r: float = got.call("radius",4560.)
		var depth: float = got.call("depth",1180.)
		var spread: Vector2 = got.call("spread",Vector2(30,60))
		var speed: float = got.call("speed",60.)
		var over: float = got.call("over",0.)
		var cycle: Vector3 = got.call("cycle",Vector3(70,2600,3912))
		var reach: float = got.call("reach",.05)
		var half: float = mi.multimesh.mesh.get_aabb().size.length()*.5*float(got.call("size",1.))
		for i in mi.multimesh.instance_count:
			var me: Color = mi.multimesh.get_instance_custom_data(i)
			ships += 1
			for step in 600:
				var t := float(step)
				var p := Vector3.ZERO
				match lane:
					0:
						var a := TAU*me.r+t*speed/r
						var b := wrapf(a,-PI,PI)
						p = Station.ring_at(a,r+over*exp(-b*b/.0169)+spread.x*(me.b*2.-1.),depth+spread.y*(fposmod(me.b*7.3,1.)*2.-1.))
					1:
						var a := TAU*me.r
						var u := fposmod(t/(cycle.x*(.85+.3*me.g))+me.b,1.)
						var way := 1. if u<.5 else -1.
						var v := fposmod(u*2.,1.)
						var s := 1.-v if u<.5 else v
						var bow := pow(s,1.6)*(500.+500.*me.a)*signf(sin(a)+.001)*way
						p = Station.ring_at(a,cycle.z+s*s*(200.+500.*me.a),821.+cycle.y*pow(s,2.4))+Vector3(cos(a),sin(a),0)*(way*10.*smoothstep(0.,.1,s)+bow)
					3:
						var a := TAU*me.r+reach*sin(t*speed/(r*reach)*(.8+.4*me.g)+me.a*TAU)
						p = Station.ring_at(a,r+spread.x*(fposmod(me.b*5.1,1.)*2.-1.),depth+spread.y*(me.b*2.-1.))
					_: 
						var from: Vector3 = m.get_shader_parameter("from")
						var to: Vector3 = m.get_shader_parameter("to")
						p = from.lerp(to,fposmod(me.r+t*speed/from.distance_to(to),1.))
				if p.z<865. or p.z>2600.: continue
				var d := Vector2(maxf(absf(p.x)-18.,0.),p.y+142.).length()-half
				if d<near:
					near = d
					who = mi.name
	print("  nearest any of ",ships," ships comes to the approach: ",snappedf(near,1.)," m  ",who)
	check(ships>200 and near>150.,"traffic keeps clear of the approach")

func solids():
	print("FLIGHT COLLISION")
	var r := 22.
	for spot in [[Vector3(170,-140,965),"dock arc, right"],[Vector3(0,34,965),"dock arc, top"],[Station.ring_at(.4,3050,410),"inner ring"],[Station.ring_at(PI*.125,4250,410),"radiator"],[Vector3(100,-76,900),"funnel"],[Station.ring_at(deg_to_rad(11.25),4150,661),"pier"],[Station.ring_at(deg_to_rad(-33.75),4200,700),"far pier"]]:
		var inside := st.to_global(spot[0])
		var out := st.resolve(inside,r)
		var p := st.to_local(out)
		check(out.distance_to(inside)>5. and st.resolve(out,r).distance_to(out)<.1,"%s pushes a ship clear to (%.0f, %.0f, %.0f)" % [spot[1],p.x,p.y,p.z])
	for p in [Vector3(18,-142,1700),Vector3(18,-142,965),Vector3(-18,-142,965),Vector3(18,-142,901),Vector3(-18,-142,905),Vector3(18,-142,870)]:
		var w := st.to_global(p)
		check(st.resolve(w,r).distance_to(w)<.01,"lane point (%d, %d, %d) is free" % [int(p.x),int(p.y),int(p.z)])
