extends SceneTree
## Exercise the alley gap at the outdoor tea stall, the paired leaves,
## the rear lattice wall and the return trip on the same harbour deck.
const Atlas = preload("res://worlds/jing/atlas.gd")
var world
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool,what: String) -> void:
	if ok: return
	failures += 1
	printerr("FAIL ",what)

func _walk(yaw: float,frames: int) -> void:
	world.walker.yaw = yaw
	Input.action_press("f")
	for i in frames: await physics_frame
	Input.action_release("f")
	for i in 14: await physics_frame

func _run() -> void:
	world = preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
	world.headless = true
	root.add_child(world)
	# Fixed-FPS physics runs faster than the dummy audio mixer. This is
	# a clearance test, so leave the one-shot players idle during the walk.
	world.sfx.pool.clear()
	world.visit(Atlas.CITIES[1],false,false,7)
	world._advance(30000000)
	var hall := world.realm.sites[Atlas.CITIES[1]].find_child("RiverTea",true,false) as Node3D
	if not hall:
		printerr("FAIL missing tea hall")
		quit(1)
		return
	var actor: CharacterBody3D = world.walker
	actor.global_position = hall.to_global(Vector3(.55,.09,11.))
	for i in 24: await physics_frame
	_check(actor.is_on_floor(),"Wharf floor")
	for part: String in ["TeaService","Cabinetry"]:
		var batch := hall.get_node(part) as MeshInstance3D
		_check(batch.mesh.get_surface_count()==1 and batch.visibility_range_end<=84.,part+" batching")
		print(part," triangles: ",batch.mesh.get_faces().size()/3)
	var aisle := actor.global_transform
	aisle.origin = hall.to_global(Vector3(.55,.09,-.36))
	for side in [Vector3.LEFT,Vector3.RIGHT]:
		_check(not actor.test_move(aisle,side*1.08),"Aisle obstruction")
		_check(actor.test_move(aisle,side*2.1),"Missing table or bar collision")
	await _walk(0.,310)
	var p := hall.to_local(actor.global_position)
	print("Entered and stopped by rear screen ",p)
	_check(p.z > -3.91 and p.z < -3.0 and actor.is_on_floor(),"Entry clearance or rear collision")
	_check(not world.arriving and world.walker==actor,"Unexpected transition")
	await _walk(180.,250)
	p = hall.to_local(actor.global_position)
	print("Returned to wharf ",p)
	_check(p.z>8.3 and p.z<17. and actor.is_on_floor(),"Could not exit to deck")
	_check(not world.arriving and world.walker==actor,"Unexpected transition")
	print("RiverTea checks: ",failures," failures")
	world.queue_free()
	world = null
	await process_frame
	await process_frame
	quit(failures)
