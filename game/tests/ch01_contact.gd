extends "res://tests/ch01_ops.gd"
## Measurements use the physics world and deck-local coordinates. Probe both
## empty space and material. A broad blocker cannot satisfy both sets of checks.
var wing
var space:PhysicsDirectSpaceState3D
var ball:=SphereShape3D.new()
var checks:=0

func occupied(frame:Node3D,at:Vector3)->bool:
	var q:=PhysicsShapeQueryParameters3D.new()
	q.exclude=[p.get_rid()]
	q.shape=ball
	q.transform=Transform3D(Basis.IDENTITY,frame.to_global(at))
	return not space.intersect_shape(q,1).is_empty()

func expect(frame:Node3D,at:Vector3,solid:bool,label:String):
	checks+=1
	var match_shape:=occupied(frame,at)==solid
	if not match_shape:check(false,label+" "+str(at)+" expected "+("solid" if solid else "free"))

func deck(at:Vector3,solid:bool,label:String):
	expect(st,at-Vector3.UP*205.,solid,label)

func rooms():
	var a:Node3D=wing.rooms[0]
	expect(a,Vector3(2.25,.66,-8.35),false,"round planter corner")
	expect(a,Vector3(2.72,.78,-10.6),true,"round planter rim")
	expect(a,Vector3(0,1.36,-10.6),true,"tree")
	expect(a,Vector3(7.38,1.69,-4.15),false,"above seed tray")
	expect(a,Vector3(7.38,5.33,-4.15),true,"grow lamp")
	for r in wing.rooms:
		expect(r,Vector3(9.48,2.,-6.48),true,"wall rib")
		expect(r,Vector3(9.24,1.85,-8.44),false,"side walkway")
		expect(r,Vector3(9.62,.48,-8.44),true,"wall base")
		expect(r,Vector3(0,1.2,-2.7),false,"threshold lane")
		expect(r,Vector3(0,-.15,-.42),true,"ground behind seam")
		expect(r,Vector3(0,-.15,.42),true,"ground outside seam")
		expect(r,Vector3(0,1.4,-.98 if r==a or r==wing.rooms[1] else -.5),true,"closed door")
	a=wing.rooms[1]
	expect(a,Vector3(3.53,1.,-6.81),false,"round work stand corner")
	expect(a,Vector3(4.03,.18,-10.34),true,"work stand lip")
	expect(a,Vector3(0,.88,-10.34),false,"clear under display rig")
	a=wing.rooms[2]
	expect(a,Vector3(8.93,1.81,-4.33),true,"seat back")
	expect(a,Vector3(6.39,1.38,-4.33),true,"round table")
	expect(a,Vector3(5.59,1.16,-3.02),false,"free beside table")
	a=wing.rooms[3]
	expect(a,Vector3(1.48,1.36,-9.34),false,"bed side")
	expect(a,Vector3(7.41,4.,-4.22),true,"tank")
	expect(a,Vector3(8.45,4.,-3.18),false,"tank corner")
	expect(wing.scanner,Vector3.ZERO,false,"scanner aperture")
	expect(wing.scanner,Vector3(1.89,0,0),true,"scanner rim")
	expect(wing.scanner,Vector3(2.,1.83,0),false,"scanner corner")
	a=wing.rooms[4]
	expect(a,Vector3(0,1.19,-10.25),true,"power rail")
	a=wing.rooms[5]
	expect(a,Vector3(3.54,.36,-7.33),false,"orrery corner")
	expect(a,Vector3(3.94,.14,-10.87),true,"orrery rim")
	expect(a,Vector3(7.25,.13,-10.87),true,"planetarium base")
	expect(a,Vector3(6.95,1.72,-10.87),false,"beside planetarium spindle")

func dock():
	var ramp:=ch.vessel.model.find_child("RAMP",true,false) as Node3D
	expect(ramp,Vector3(2.81,.63,.67),false,"starboard stair exit")
	expect(ramp,Vector3(2.81,.63,1.55),true,"guard after stair exit")
	expect(ramp,Vector3(-2.81,.63,.67),true,"port guard at hinge")
	deck(Vector3(129,1.,413),false,"below gantry")
	deck(Vector3(126.5,3.,404),true,"gantry post")
	deck(Vector3(129,7.,413),true,"upper catwalk")
	deck(Vector3(-48.2,1.,220.4),true,"freight on cargo lift")
	deck(Vector3(-37.8,1.,220.7),true,"cargo door frame")
	for e in [[-110.,538.,.4],[-112.,404.,-.3],[-62.,272.,PI+.5],[116.,296.,2.7],[118.,540.,PI]]:
		var t:=Transform3D(Basis(Vector3.UP,e[2]),Vector3(e[0],0,e[1]))
		deck(t*Vector3(-7.,2.14,-3.),true,"bowser tank")
		deck(t*Vector3(-4.,1.55,-.93),false,"beside angled bowser")
		deck(t*Vector3(-10.91,1.67,-3.),true,"bowser cab")
		deck(t*Vector3(0,.78,0),true,"tool trolley")
		deck(t*Vector3(8.2,1.1,0),false,"walk below work stand")
		deck(t*Vector3(8.2,3.2,0),true,"work stand")
		deck(t*Vector3(7.,1.29,1.),true,"work stand leg")
	for t in st.tugs:
		expect(t,Vector3(0,2.34,-.65),true,"tug cab")
		expect(t,Vector3(0,1.97,1.56),false,"above truck bed")
		expect(t,Vector3(1.4,.46,1.31),true,"tug tire")
	var skiff:Node3D=ops.shuttle
	expect(skiff,Vector3(0,1.25,-2.98),true,"shuttle nose")
	expect(skiff,Vector3(.93,2.41,2.53),false,"shuttle aft corner")
	expect(skiff,Vector3(3.31,1.26,.17),false,"beside round rotor")
	expect(skiff,Vector3(2.47,1.34,1.15),true,"rotor")
	for c in st.couriers.values():
		var d:float=c.position.y-5.05*c.scale.y+204.8
		check(absf(d)<.08,"courier rests on pad, gap %.3fm"%d)
		expect(c,Vector3(0,-4.53,10.),true,"lower freight bay")
		expect(c,Vector3(0,-4.53,-10.),false,"clear under courier nose")

func public_areas():
	for j in 7:deck(Vector3(-54.3,.5,151.+j*3.4),true,"barstool")
	deck(Vector3(-55.2,1.14,163.),true,"bar lip")
	deck(Vector3(-46,.37,146.),true,"table support")
	deck(Vector3(3.4,1.39,161.4),false,"round projector upper corner")
	deck(Vector3(3.79,1.29,158.),true,"projector rim")
	deck(Vector3(30,2.,118.25),true,"job board")
	for j in 9:deck(Vector3(-64+j*16,51.51,204.5),true,"control console screen")
	deck(Vector3(42.,50.7,213.),true,"gallery parapet")
	for s in [-1.,1.]:
		expect(ch.vessel,Vector3(s*4.6,-5.75,12.),true,"aft landing foot")
		expect(ch.vessel,Vector3(s*2.6,-5.71,-20.),true,"forward landing foot")
		expect(ch.vessel,Vector3(s*4.07,1.8,26.38),true,"cargo frame")
		expect(ch.vessel,Vector3(s*2.91,1.4,31.65),true,"aft ramp jamb")
	expect(ch.vessel,Vector3(3.29,2.96,19.2),true,"stair rail")
	expect(ch.vessel,Vector3(3.82,3.15,19.2),false,"free above tread")
	expect(ch.vessel,Vector3(0,1.11,23.41),false,"ramp access")

func place_on(frame:Node3D,at:Vector3):
	p.velocity=Vector3.ZERO
	p.global_position=frame.to_global(at+Vector3.UP*.045)
	p.face(rad_to_deg(frame.global_basis.get_euler().y))
	p.pitch=-6.
	for j in 20:await physics_frame

func walk_to(frame:Node3D,target:Vector3,action:String,label:String,fast:=false):
	var axis:=0 if action in ["l","r"] else 2
	var sign_:float=-1. if action in ["l","f"] else 1.
	var blocked:=0
	Input.action_press(action)
	if fast:Input.action_press("sprint")
	for j in 310:
		await physics_frame
		var pt:=frame.to_local(p.global_position)
		if (target[axis]-pt[axis])*sign_<(.18 if fast else .105):break
		if j%3==0:
			var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*1.5,p.cam.global_position,1,[p.get_rid()])
			if not space.intersect_ray(ray).is_empty():blocked+=1
	Input.action_release(action)
	if fast:Input.action_release("sprint")
	for j in 24:await physics_frame
	var end:=frame.to_local(p.global_position)
	check(end.distance_to(target)<.42 and p.is_on_floor(),label+" end "+str(end))
	check(blocked==0,label+" camera obstructions "+str(blocked))

func traverse():
	var gantry:Node3D=st.hangar.get_node("Service/GantryFrame")
	await place_on(gantry,Vector3(6.42,0,-15.6))
	await walk_to(gantry,Vector3(6.42,7.11,-4.04),"b","gantry climb 1")
	await walk_to(gantry,Vector3(8.26,7.11,-4.04),"r","gantry landing")
	await walk_to(gantry,Vector3(8.26,14.11,-15.1),"f","gantry climb 2")
	await walk_to(gantry,Vector3(8.26,7.11,-4.04),"b","gantry descend 2")
	await walk_to(gantry,Vector3(6.42,7.11,-4.04),"l","gantry turn")
	await walk_to(gantry,Vector3(6.42,0,-15.6),"f","gantry descend 1")
	await place_on(gantry,Vector3(-3.1,0,9))
	await walk_to(gantry,Vector3(9.8,0,9),"r","walk below gantry",true)
	await place_on(st,Vector3(0,-205,223.6))
	await walk_to(st,Vector3(0,-205,200.9),"f","sprint through customs",true)
	await walk_to(st,Vector3(0,-205,223.6),"b","return to hangar",true)
	var n:Node3D=wing.rooms[0]
	await place_on(n,Vector3(1.47,0,8.36))
	await walk_to(n,Vector3(1.47,0,-3.43),"f","sprint through side of door",true)
	await walk_to(n,Vector3(1.47,0,9.),"b","door exit",true)
	await create_timer(.92).timeout
	expect(n,Vector3(1.18,1.1,-.98),true,"door closed on exit")
	var lab:Node3D=wing.rooms[3]
	await place_on(lab,Vector3(2.01,0,-9.68))
	wing._scan()
	await create_timer(.62).timeout
	check(is_equal_approx(wing.scanning,3.6),"scanner holds for nearby character")
	await walk_to(lab,Vector3(3.63,0,-9.68),"r","step clear of scanner")
	await create_timer(3.85).timeout
	check(wing.scanning==0.,"scanner resumes")
	for side in [-1.,1.]:
		await place_on(ch.vessel,Vector3(side*1.99,0,20.75))
		Input.action_press("b")
		for j in 260:
			await physics_frame
			if ch.vessel.to_local(p.global_position).z>36.9:break
		Input.action_release("b")
		var foot:Vector3=ch.vessel.to_local(p.global_position)
		check(foot.z>36.8 and absf(foot.y+6.7)<.55,"leave by ramp "+str(foot))
		Input.action_press("f")
		for j in 260:
			await physics_frame
			if ch.vessel.to_local(p.global_position).z<20.85:break
		Input.action_release("f")
		foot=ch.vessel.to_local(p.global_position)
		check(foot.z<20.9 and absf(foot.y)<.12,"return up ramp onto flat hold deck "+str(foot))

func terrace():
	const Garden=preload("res://scripts/relay_garden.gd")
	const Quarters=preload("res://scripts/relay_quarters.gd")
	# Count actual physics resources, not the visual meshes. The main
	# cherry walk still has independent capsules with different heights.
	var avenue_shapes:={}
	var copies:=0
	for layer in range(2,7):
		var street:StaticBody3D=st.city.districts.hosts[layer].get_node("Promenade")
		for id in street.get_shape_owners():
			if street.shape_owner_get_owner(id)!=street:continue
			for j in street.shape_owner_get_shape_count(id):
				copies+=1
				avenue_shapes[street.shape_owner_get_shape(id,j)]=true
	print("AVENUES ",copies," fixed placements, ",avenue_shapes.size()," unique shapes")
	check(copies>0 and avenue_shapes.size()<copies,"Shared promenade shapes")
	# The third crossing in the centre facet has an overhead district
	# sign, two planted seats and an uninterrupted north-south walk.
	var road:=Quarters.frame(3,0.,Quarters.AVENUES[2])
	for side in [-1.,1.]:
		expect(st,road*Vector3(1.7,1.24,side*7.81),true,"timber portal upright")
		expect(st,road*Vector3(1.7,1.24,side*6.2),false,"portal clearance")
		expect(st,road*Vector3(9.4,1.24,side*7.81),false,"cycle lane")
	expect(st,road*Vector3(1.7,6.76,0),true,"suspended wayfinding")
	expect(st,road*Vector3(1.7,1.64,0),false,"under sign")
	expect(st,road*Vector3(-24.,.45,7.364),true,"bench footing")
	expect(st,road*Vector3(-24.,.51,6.91),true,"wooden seat")
	expect(st,road*Vector3(-24.,.69,6.91),false,"clear above seat")
	expect(st,road*Vector3(-24.,.69,7.62),true,"raised planter")
	expect(st,road*Vector3(-24.,1.6,7.364),false,"above flower box")
	expect(st,road*Vector3(29.,.44,-7.364),true,"opposite bench")
	var arcade:=road.translated_local(Vector3(-36.,0.,0.))
	expect(st,arcade*Vector3(0.,10.86,0.),true,"glass arcade deck")
	expect(st,arcade*Vector3(0.,1.64,0.),false,"under glass arcade")
	for side in [-1.,1.]:
		expect(st,arcade*Vector3(0.,5.8,side*8.48),true,"arcade supports")
		expect(st,arcade*Vector3(0.,.96,side*11.05),false,"arcade taxi lanes")
	for level in [Vector3(0.,17.,-6.),Vector3(0.,26.,6.)]:
		expect(st,arcade*level,false,"arcade express clearance")
	var bridge:=Garden.spot(52.,Garden.stream_z(52.))
	expect(st,bridge*Vector3(0,.61,0),true,"deck above stream")
	expect(st,bridge*Vector3(1.25,1.52,0),true,"bridge handrail")
	expect(st,bridge*Vector3(0,1.52,0),false,"bridge aisle")
	var lookout:=Garden.spot(Garden.SCOPE_X,473.)
	expect(st,lookout*Vector3(0,.8,-3.),true,"telescope base")
	expect(st,lookout*Vector3(1.28,1.15,-6.),false,"path into lookout")
	expect(st,lookout*Vector3(-2.,1.15,-6.),true,"lookout rail")
	var cafe:=Garden.spot(Garden.CAFE_X,375.2)
	expect(st,cafe*Vector3(-7.6,.84,4.6),true,"cafe table")
	var shelter:=Garden.spot(-46.,384.,0.,.03)
	expect(st,shelter*Vector3(4.4,1.44,1.9),true,"pergola")
	expect(st,shelter*Vector3(-2.2,.46,-1.35),true,"bench")
	expect(st,shelter*Vector3(.1,1.2,0.),false,"open central aisle")

func moving_props():
	# Start in mid-run, outside the programmed wait at the end of a lane.
	st.service.cart_times[0]=.23
	st.service.stacker_time=.24
	for k in 4:await physics_frame
	var mast:Node3D=st.service.stacker
	expect(mast,Vector3(4.6,.8,2.),true,"moving stacker")
	deck(Vector3(-135.4,1.,519.),false,"clear track away from stacker")
	deck(Vector3(-142.,1.,448.6),true,"storage rack")
	for cart in st.service.carts:
		expect(cart,Vector3(0,2.1,0),true,"cart load follows chassis")
		expect(cart,Vector3(0,2.1,4.2),false,"cart rear clearance")
	var first:Node3D=st.service.carts[0]
	await place_on(st,first.position+Vector3.BACK*6.3)
	check(ch.shore._crate_placement(p)==null,"freight lane cannot be used as a crate drop")
	var stopped:=first.position
	print("Cart before ",stopped," cycle ",st.service.cart_times[0])
	await create_timer(.5).timeout
	check(stopped.distance_to(first.position)<.01,"cart yields to pedestrian")
	await place_on(st,Vector3(0,-205,350))
	await create_timer(.61).timeout
	check(stopped.distance_to(first.position)>.1,"cart resumes when clear "+str(first.position))
	expect(st,stopped+Vector3(0,1.93,0),false,"no collider left at previous cart location")
	await place_on(st,ops.PADS[0]+Vector3(2.76,0.,-.41))
	check(ch.shore._crate_placement(p)==null,"shuttle landing area stays clear")
	var shore=ch.shore
	shore._spawn_tea()
	var crate:Node3D=shore.flags.tea_node
	shore._pick_up(crate,"tea")
	await place_on(wing.rooms[0],Vector3(0,0,-4.45))
	p.actor.global_rotation.y=st.global_rotation.y+PI
	shore._drop(false)
	check(shore.carry==crate and shore.drop_it!=null,"blocked drop keeps item and interaction")
	if shore.carry!=crate:return
	await place_on(st,Vector3(1.,-205.,364.))
	shore._drop(false)
	for j in 3:await physics_frame
	check(shore.carry==null and absf(st.to_local(crate.global_position).y+205.)<.03,"level drop rests on deck")
	expect(crate,Vector3.UP*.35,true,"dropped crate solid")
	shore._pick_up(crate,"tea")
	for j in 3:await physics_frame
	check(shore.carry==crate,"can recover crate")

func run():
	seed(77601)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	st=ch.station
	await create_timer(2.25).timeout
	p=ch.pl
	ops=ch.shore.ops
	wing=st.interiors.wing
	space=p.get_world_3d().direct_space_state
	ball.radius=.044
	rooms()
	dock()
	public_areas()
	terrace()
	print("PROBES ",checks,"  faults ",errors)
	if not game.targs.has("static_only"):
		await traverse()
		await moving_props()
	print("SHAPE SAMPLES ",checks,"   TOTAL FAULTS ",errors)
	print("CONTACT OK" if errors==0 else "CONTACT FAIL")
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	game.queue_free()
	for j in 20:await process_frame
	quit(1 if errors else 0)
