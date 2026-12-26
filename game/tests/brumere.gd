extends SceneTree
## godot --headless --path game --fixed-fps 60 -s res://tests/brumere.gd
const Atlas = preload("res://worlds/brumere/atlas.gd")
var world
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	if failures<20: printerr("FAIL ",message)

func start_fixture(id: int) -> void:
	# Isolated start positions for local collision tests. The player cannot
	# perform this operation in the live world.
	if world: world.free()
	world = preload("res://worlds/brumere/brumere.tscn").instantiate()
	world.headless = true
	world.stop = id
	root.add_child(world)
	await settle()

func run() -> void:
	await start_fixture(0)
	var a: Atlas = world.atlas
	check(2.*Atlas.LIMIT/world.walker.run>7200.,"World too small for two hours' sprinting")
	print("Sprint crossing: ",2.*Atlas.LIMIT/world.walker.run,"s, jog ",2.*Atlas.LIMIT/world.walker.jog,"s")
	check_survey(a)
	key(KEY_G)
	check(world.survey.current,"Survey camera")
	key(KEY_G)
	key(KEY_V)
	check(world.walker.first_person==0. and world.walker.cam.current,"Third person")
	var traveller: PlayerTP = world.walker
	var start: Vector2 = world.at()
	for i in a.stops.size():
		key(KEY_1+i)
		check(world.overlay.waypoint==i,"Number key should set a pin")
		check(world.walker==traveller and world.at()==start,"Number key moved or replaced player")
		check(not world.arriving and not world.overlay.loading,"Number key triggered a load")
	key(KEY_9)
	check(world.overlay.waypoint==-1,"Clear waypoint with same key")
	key(KEY_M)
	await process_frame
	check(world.overlay.show_map,"Open map")
	for i in a.stops.size():
		check(world.overlay._hit(world.overlay._project(a.stops[i]))==i,"Map target "+str(i))
	var press := InputEventMouseButton.new()
	press.position = world.overlay._project(a.stops[5])
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	world.overlay._gui_input(press)
	await process_frame
	check(world.overlay.waypoint==5 and world.overlay.show_map,"Pin on chart")
	check(world.at()==start and not world.arriving and not world.overlay.loading,"Chart initiated travel")
	key(KEY_ESCAPE)
	check(world.walker==traveller and traveller.first_person==0. and not world.overlay.show_map,"Lost traveller or camera state")
	key(KEY_V)
	for i in 5:
		if i>0: await start_fixture(i)
		check(world.at().distance_to(a.stops[i])<.04,"Spawn "+str(i))
		await sprint(0,642)
		var expected: Vector2 = Atlas.CITIES[i]+Vector2(0,1.54)
		check(world.at().distance_to(expected)<1.6,"Blocked approach at "+str(i)+" "+str(world.at()))
		check(world.walker.is_on_floor(),"Platform or track floor "+str(i))
		print(Atlas.NAMES[i]," platform ",world.at()," count ",world.district.active.size())
	await start_fixture(5)
	check(absf(world.walker.position.y-46.075)<.02,"Viaduct deck")
	# Follow the middle of the double track across the entire river under physics.
	world.walker.position.z -= 5.
	await settle()
	await sprint(-90.,1580)
	check(world.at().x>Atlas.VIADUCT+203.,"Viaduct blocked")
	check(world.walker.is_on_floor(),"Viaduct ground")
	for i in [6,7,8]:
		await start_fixture(i)
		check(world.walker.is_on_floor(),"Ground contact "+str(i))
		check(world.at().distance_to(a.stops[i])<.2,"Landing obstructed "+str(i))
		print(Atlas.NAMES[i]," ",world.at()," y=",world.walker.position.y)
		if i==8:
			await sprint(180.,628)
			check(world.at().y>Atlas.PIER.y+75. and world.walker.position.y>4.1,"Pier blocked")
	# Move between ground patches overlapping a floating-origin threshold. Sample
	# every new patch from physics, including a graded curve and the map edges.
	var changes := 0
	await start_fixture(7)
	key(KEY_2)
	traveller = world.walker
	var pts := a.routes[3]
	for j in range(0,97,3):
		var p := pts[(pts.size()>>1)+j]
		var before: Vector2 = world.offset
		var level := a.grade(p.y)
		world.walker.position = Vector3(p.x-before.x,level+.35,p.y-before.y)
		world.walker.velocity = Vector3.ZERO
		world._physics_process(0.)
		world._stream(2000000)
		if before!=world.offset: changes += 1
		await physics_frame
		check(world.walker==traveller and world.overlay.waypoint==1 and not world.arriving and not world.overlay.loading,"Rebase interrupted travel")
		check(world.at().distance_to(p)<.1,"Survey drift")
		var ray := Vector3(p.x-world.offset.x,level+1.,p.y-world.offset.y)
		var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(ray,ray-Vector3.UP*2.,1,[world.walker.get_rid()]))
		check(not hit.is_empty() and absf(hit.position.y-level-.075)<.08,"Track seam "+str(p))
	check(changes>0,"No origin change")
	print("Origin changes ",changes," tiles ",world.ground.tiles.size()," sectors ",world.district.active.size())
	check(world.ground.tiles.size()<260 and world.district.active.size()<220,"Stale sectors after travel")
	for signum in [-1.,1.]:
		var p := Vector2(Atlas.LIMIT*signum,0)
		world.walker.position = Vector3(p.x+10.*signum-world.offset.x,47.,-world.offset.y)
		world._physics_process(0.)
		world._stream(2000000)
		await settle()
		check(world.at().distance_to(p)<.02 and world.walker.is_on_floor(),"Edge "+str(p))
	print("BRUMERE ",failures," failures")
	quit(1 if failures else 0)

func check_survey(a: Atlas) -> void:
	var length := 0.
	var grade := 0.
	var blocks := 0
	for i in Atlas.CITIES.size():
		var count := 0
		for j in range(-24,25):
			for k in range(-24,25):
				if a.occupied(Vector2i(k,j),i): count += 1
		print(Atlas.NAMES[i]," surveyed city cells ",count)
		check(count>760,"City size "+str(i))
		blocks += count
		check(a.closest(Atlas.CITIES[i]).z<.025,"Station not served")
	# All six curved links must join the shared trunk and the matching cross-city track.
	check(a.routes.size()==9,"Trunk + two station throats + six chords")
	for i in a.routes.size():
		var path := a.routes[i]
		length += a.distances[i][-1]
		if i>=3:
			check(path[0].y==0. and absf(path[0].x)<Atlas.LIMIT,"Missing main junction")
			check(absf(path[-1].y)==21600. and absf(path[-1].x)<=3200.,"Missing outer junction")
			for s in [-24.,a.distances[i][-1]+24.]:
				check(a.track_distance(a.point(i,s))<1.,"Train left the rails at a switch")
		for j in range(1,path.size()):
			var distance := path[j-1].distance_to(path[j])
			grade = maxf(grade,absf(a.grade(path[j].y)-a.grade(path[j-1].y))/distance)
			check(distance>7. and distance<25.,"Track panel length")
			check(a.sample(path[j]).x<=a.grade(path[j].y)+.02,"Buried rail "+str(path[j]))
	for x in range(-32000,32001,2):
		check(a.sample(Vector2(x,0)).x<=46.01,"Obstruction on west-east trunk at "+str(x))
	print("Cities ",blocks," cells, mapped km ",length/1000.," maximum grade ",grade*100.,"%")
	check(grade<=.02,"Grade too steep")

func key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	world._input(e)

func settle() -> void:
	for i in 900:
		if not world.arriving: break
		await process_frame
	if world.arriving:
		printerr("Arrival timed out")
		quit(1)
		return
	for i in 36: await physics_frame

func sprint(yaw: float, frames: int) -> void:
	world.walker.face(yaw)
	Input.action_press("f")
	Input.action_press("sprint")
	for i in frames: await physics_frame
	Input.action_release("f")
	Input.action_release("sprint")
	for i in 5: await physics_frame
