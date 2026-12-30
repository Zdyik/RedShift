extends "res://tests/ch01_contact.gd"
## Additional deck probes, unobstructed camera orbits and a real boarding cycle.
const Garden=preload("res://scripts/relay_garden.gd")
var views:=0

func fixtures():
	# Service equipment and its solids share the raised deck datum.
	var stand: Node3D = st.hangar.get_node("Berth3")
	check(stand.position.is_equal_approx(Station.PAD3), "stand level with long berth")
	check(is_equal_approx(ops.PADS[0].y, Station.PAD3.y), "Pipit home pad level")
	check(is_equal_approx(ops.PADS[1].y, Station.HALL_Y0), "customs pad stays on hall floor")
	for item in [[10.4,35.2,1.3], [7.4,38.4,1.3], [14.5,45.2,1.25], [-3.,42.65,2.]]:
		var top := Station.PAD3 + Vector3(item[0],item[2],item[1])
		expect(st,top-Vector3.UP*.09,true,"berth equipment top")
		expect(st,top+Vector3.UP*.09,false,"air above berth equipment")
	for tug in st.tugs:
		var point: Vector3 = tug.position
		var ray := PhysicsRayQueryParameters3D.create(st.to_global(point+Vector3(.7,.27,0)),st.to_global(point+Vector3(.7,-.24,0)))
		var hit := space.intersect_ray(ray)
		check(not hit.is_empty() and absf(st.to_local(hit.position).y-point.y)<.012, "tug wheels rest on deck")
	for z in [41.,44.,47.,51.,54.]:
		expect(st,Station.PAD3+Vector3(0,.31,z),false,"walk off the ramp")
	var ramp:Node3D=ch.vessel.find_child("RAMP",true,false)
	expect(ramp,Vector3(2.81,.62,.62),false,"open passage from the starboard stair")
	expect(ramp,Vector3(-2.81,.62,.62),true,"port guard reaches the sill")
	expect(ramp,Vector3(2.81,.62,1.65),true,"starboard guard resumes after the stair")
	for x in [-1.,1.]:
		expect(ramp,Vector3(x*2.81,.62,5.),true,"deployed ramp side guard")
		expect(ramp,Vector3(x*2.25,.62,5.),false,"ramp approach remains free")
	for x in [-46.,-37.]:
		for z in [146.,172.]:
			for side in [-1.,1.]:
				deck(Vector3(x+.78,.95,z+side*2.),true,"booth back")
				deck(Vector3(x+.78,.95,z+side*2.27),false,"booth aisle")
				deck(Vector3(x+.78,.95,z+side*1.65),false,"over cushion")
	for at in ch.shore.lift.stops:
		for x in [-1.,1.]:
			for z in [-1.,1.]:
				expect(st,at+Vector3(x*2.37,1.57,z*2.39),true,"corner post")
				expect(st,at+Vector3(x*2.13,1.57,z*2.13),false,"inside cabin")
		expect(st,at+Vector3(0,4.15,0),true,"roof")
		expect(st,at+Vector3(0,1.24,2.34),false,"open exit")
	for side in [-1.,1.]:
		deck(Vector3(-63+1.24*6.,1.45,162+side*25.42),true,"timber slat")
		deck(Vector3(-63+1.24*6.,1.45,162+side*24.95),false,"clear beside slat")
	for id in ["cass","rook","jogger","nima"]:
		var npc:Node3D=ch.shore.npcs[id].a
		expect(npc,Vector3.UP,true,"on-duty "+id)
	var porch:=Garden.spot(0.,497.96,PI,.1)
	await place_on(st,porch*Vector3(0.,0.,2.7))
	expect(st,porch*Vector3(-1.1,.14,.42),true,"porch step")
	expect(st,porch*Vector3(2.4,.35,.55),true,"porch pot")
	expect(st,porch*Vector3(-4.7,.46,.7),true,"porch bench")
	expect(st,porch*Vector3(-1.1,.67,1.1),false,"porch clearance")
	var raised:=0
	for j in 24:
		var x:float=70.+j*.52
		var bank:=Garden.spot(x,Garden.stream_z(x)+Garden.stream_half(x)+.1)
		var ray:=PhysicsRayQueryParameters3D.create(st.to_global(bank*Vector3(0,1,0)),st.to_global(bank*Vector3(0,.21,0)))
		if space.intersect_ray(ray):raised+=1
	check(raised>=15,"stone bank hits %d/24"%raised)
	for z in [363.,397.,430.,497.]:
		var pose:=Garden.spot(37.,z)
		var top:Vector3=st.to_global(pose*(Vector3.UP*.33))
		var bottom:Vector3=st.to_global(pose*(Vector3.DOWN*.25))
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(top,bottom))
		var height:float=(pose.affine_inverse()*st.to_local(hit.position)).y if hit else -1.
		check(absf(height-(.04 if z==397. else .1))<.012,"terrace z %.1f floor %.3f"%[z,height])

func orbit(frame:Node3D,at:Vector3,label:String):
	await place_on(frame,at)
	var blocked:=0
	var anchor:Vector3=p.global_position+Vector3.UP*1.5
	var ray:=PhysicsRayQueryParameters3D.create(anchor,anchor,1,[p.get_rid()])
	var lens:=SphereShape3D.new()
	lens.radius=.134
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=lens
	q.exclude=ray.exclude
	for pitch in [-55.,-15.,0.,25.,40.]:
		for j in 36:
			p._place_camera(p.global_position,Basis.from_euler(Vector3(deg_to_rad(pitch),j*PI/18.,0)),.75)
			var end:Vector3=p.cam.global_position
			ray.to=end
			q.transform=Transform3D(Basis.IDENTITY,end)
			views+=1
			if not space.intersect_shape(q,1).is_empty() or not space.intersect_ray(ray).is_empty():
				blocked+=1
				if blocked==1:print("blocked ",frame.to_local(end)," at ",pitch," / ",j*10)
	check(blocked==0 and p.is_on_floor(),"%s blocked %d/180 at "%[label,blocked]+str(frame.to_local(p.global_position)))
	if label=="stairs":
		p._place_camera(p.global_position,frame.global_basis,.9)
		var lens_x:=frame.to_local(p.cam.global_position).x
		check(lens_x<4.,"stair camera recenters away from trim x %.3f"%lens_x)
	if render:
		if label.begins_with("cabin") or label=="ramp":p.face(rad_to_deg(frame.global_basis.get_euler().y)+180.)
		for j in 16:await process_frame
		await shot(label)

func seats():
	for i in 2:
		var guest:Actor=ch.shore.npcs["patron%d"%i].a
		var center:Vector3=st.interiors.pt["table_%d"%[0,3][i]]
		await place_on(st,center+Vector3(2.38,0.,1.6 if i==0 else -1.6))
		p.face(rad_to_deg(st.global_basis.get_euler().y)+90.)
		for j in 28:await process_frame
		var hip:Vector3=st.to_local(guest.J.hip_l.global_position)-center
		var knee:Vector3=st.to_local(guest.J.kn_l.global_position)-center
		check(absf(knee.z)<absf(hip.z)-.32 and absf(knee.z)>1.15 and hip.y>.585,"patron %d faces own table, hips clear cushion "%i+str(hip)+" knee "+str(knee))
		if render:await shot("seat%d"%i)

func shot(id:String):
	if not render:return
	await RenderingServer.frame_post_draw
	var dir:=ProjectSettings.globalize_path("res://../qa/evidence/traversal/")
	DirAccess.make_dir_recursive_absolute(dir)
	check(root.get_texture().get_image().save_jpg(dir+id+".jpg",.94)==OK,"capture "+id)

func flight():
	await walk_fixture(ops.PADS[0]+Vector3(2.7,0,-1.69),103.)
	await key(KEY_F)
	await wait_for("manual")
	if ops.phase!="manual":return
	var pivot:Vector3=ops.ship.global_position+Vector3.UP*1.5
	var end:Vector3=ops.camera.global_position
	var wall:=StaticBody3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(12,12,.12)
	var col:=CollisionShape3D.new()
	col.shape=shape
	wall.add_child(col)
	root.add_child(wall)
	wall.global_position=pivot.lerp(end,.78)
	wall.look_at(pivot)
	for i in 6:await process_frame
	check(wall.to_local(ops.camera.global_position).z<-.2,"flight lens in front of obstruction")
	wall.queue_free()
	for i in 55:await process_frame
	check(ops.camera.global_position.distance_to(end)<.48,"flight camera returns after obstruction")
	var crate:=StaticBody3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(7.,1.8,7.)
	var part:=CollisionShape3D.new()
	part.shape=box
	crate.add_child(part)
	root.add_child(crate)
	crate.global_transform=st.global_transform*Transform3D(Basis.IDENTITY,ops.PADS[0]+Vector3(0,.9,-1.16))
	await key(KEY_F)
	await wait_for("manual")
	check(not p.control and ops.camera.current and ops.ship.position.y> -160.,"blocked pad returns control to pilot")
	box.size=Vector3(.72,1.8,.82)
	crate.global_position=st.to_global(ops.PADS[0]+Vector3(2.37,.9,-1.16))
	await key(KEY_F)
	await wait_for("release")
	var local:Vector3=st.to_local(p.global_position)-ops.PADS[0]
	var gap:=Vector2(absf(local.x-2.37)-.36,absf(local.z+1.16)-.41).max(Vector2.ZERO)
	check(gap.length()>=PlayerTP.RADIUS and local.length()<4. and absf(local.y)<.05,"blocked hatch clears crate and lands on pad "+str(local))
	crate.queue_free()
	check(p.collision_mask!=0,"touchdown checks walls before handover")
	await wait_for("idle")
	await create_timer(.45).timeout
	restored()

func paths():
	# All park crossings in both directions, with a running approach.
	for x in Garden.BRIDGES:
		var bridge:=Garden.spot(x,Garden.stream_z(x))
		var a:=bridge*Vector3(0,.04,-5.6)
		var b:=bridge*Vector3(0,.04,5.6)
		await place_on(st,a)
		await walk_to(st,b,"b","bridge %d outward"%x,true)
		await walk_to(st,a,"f","bridge %d return"%x,true)
	for door in ch.shore.ship_doors:
		var center:Vector3=door.at
		var side:=signf(center.x)
		if side==0.:
			await place_on(ch.vessel,Vector3(0,4,-20.))
			await walk_to(ch.vessel,Vector3(0,4,-26.25),"f","bridge entry",true)
			await walk_to(ch.vessel,Vector3(0,4,-22.),"b","bridge exit",true)
			continue
		await place_on(ch.vessel,Vector3(0,4,center.z))
		var action:="l" if side<0. else "r"
		if door.locked!="":
			Input.action_press(action)
			for j in 48:await physics_frame
			Input.action_release(action)
			var at:Vector3=ch.vessel.to_local(p.global_position)
			check(at.x<1. and at.x>.7 and door.k==0.,"armory remains sealed "+str(at))
			continue
		await walk_to(ch.vessel,center+Vector3.RIGHT*side*.85,action,"door "+str(center))
		await walk_to(ch.vessel,Vector3(0,4,center.z),"r" if side<0. else "l","return to corridor")

func stress():
	# Sample the real moving lens and capsule on the next tick, after the
	# previous frame's input, interpolation and camera smoothing have run.
	var sites:=[
		[ch.vessel,Vector3(3.82,2.45,19.2),"stairs"],
		[ch.vessel,Vector3(0,4,-5),"mess"],
		[ch.vessel,Vector3(0,4,-23.5),"bridge"],
		[ch.vessel,Vector3(1.95,0,26.35),"freight"],
		[st,Vector3(0,-205,223.6),"customs"],
		[st,Vector3(-45.25,-205,148.55),"booth"],
		[st,Vector3(4.52,-205,158.),"projector"],
		[st,Garden.spot(52.,Garden.stream_z(52.),0.,.66).origin,"footbridge"],
		[st,ops.PADS[0]+Vector3(2.7,0,-1.69),"skiff"]]
	for i in 4:sites.append([st,ch.shore.lift.stops[i]+Vector3(1.9,.02,-1.9),"car%d"%i])
	for i in wing.rooms.size():sites.append([wing.rooms[i],Vector3(0,0,-3.5),"annex%d"%i])
	var core:=CapsuleShape3D.new()
	core.radius=PlayerTP.RADIUS-.03
	core.height=PlayerTP.HEIGHT-.06
	var lens:=SphereShape3D.new()
	lens.radius=.125
	var query:=PhysicsShapeQueryParameters3D.new()
	query.exclude=[p.get_rid()]
	var steps:=0
	for site in sites:
		await place_on(site[0],site[1])
		var overlaps:=0
		var clips:=0
		var fastest:=0.
		for i in 180:
			if i%30==0:
				for a in ["l","r","f","b","sprint","jump"]:Input.action_release(a)
				Input.action_press(["f","r","b","l","f","b"][i/30])
				if i<90:Input.action_press("sprint")
				if i in [30,120]:Input.action_press("jump")
			game.mouse_delta=Vector2(-33.333,32.*cos(i*.081))
			var last:Vector3=p.global_position
			await physics_frame
			steps+=1
			fastest=maxf(fastest,p.global_position.distance_to(last))
			query.shape=core
			query.transform=Transform3D(Basis.IDENTITY,p.global_position+Vector3.UP*(PlayerTP.HEIGHT*.5))
			var contacts:=space.intersect_shape(query,1)
			if contacts:
				overlaps+=1
				var body:CollisionObject3D=contacts[0].collider
				var points:=space.collide_shape(query,4)
				var depth:=0.
				for j in range(0,points.size(),2):depth=maxf(depth,points[j].distance_to(points[j+1]))
				print("Body overlap ",site[2]," tick ",i," at ",site[0].to_local(p.global_position)," velocity ",p.velocity," step ",p._stepping," climb ",p.mantle_t," collider ",body.get_path()," part ",contacts[0].shape," depth ",depth)
			query.shape=lens
			query.transform=Transform3D(Basis.IDENTITY,p.cam.global_position)
			if space.intersect_shape(query,1):
				if not clips:print("First clip ",site[2]," tick ",i," camera ",site[0].to_local(p.cam.global_position))
				clips+=1
		for a in ["l","r","f","b","sprint","jump"]:Input.action_release(a)
		for i in 50:await physics_frame
		check(overlaps==0 and clips==0 and fastest<.62 and p.is_on_floor() and p.control,"%s core %d lens %d max step %.3f grounded %s"%[site[2],overlaps,clips,fastest,str(p.is_on_floor())])
	print("MOVING FRAMES ",steps)

func run():
	seed(77601)
	render=DisplayServer.get_name()!="headless"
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
	await fixtures()
	if game.targs.has("stress"):await stress()
	elif game.targs.has("paths"):await paths()
	else:
		for i in wing.rooms.size():
			await orbit(wing.rooms[i],Vector3(0,0,-3.5),"annex%d"%i)
		await orbit(st,Vector3(-45.25,-205,148.55),"booth")
		await seats()
		for i in 4:
			await orbit(st,ch.shore.lift.stops[i]+Vector3(1.9,.02,-1.9),"cabin%d"%i)
		await orbit(ch.vessel,Vector3(3.82,2.45,19.2),"stairs")
		await orbit(ch.vessel,Vector3(0.,-.37,23.),"ramp")
		await orbit(st,Vector3(0,-205,223.6),"concourse")
		await flight()
	print("FIXTURES ",checks,"   VIEWS ",views,"   FAULTS ",errors)
	print("CLEARANCE OK" if errors==0 else "CLEARANCE FAIL")
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	game.queue_free()
	for j in 20:await process_frame
	quit(1 if errors else 0)
