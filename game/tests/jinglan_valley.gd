extends SceneTree
## godot --headless --path game --audio-driver Dummy --fixed-fps 60 -s res://tests/jinglan_valley.gd
const Atlas = preload("res://worlds/jing/atlas.gd")
const SCANS := ["jl_tree","jl_cliff","jl_face","fern_02_a","fern_02_b","fern_02_c","fern_02_d"]
var world
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool,what: String) -> void:
	if ok: return
	failures += 1
	printerr("FAIL ",what)

func _grove() -> void:
	var capital: Dictionary = world.atlas.sites[Atlas.CITIES[0]]
	var p: Vector2 = capital.pos + Vector2(10.,535.)
	var local: Vector2 = p - world.offset
	world.walker.position = Vector3(local.x,world.atlas.site_y(capital)+.23,local.y)
	world._plan(p)
	world._advance(30000000)
	_check(not world.arriving and world.daylight.period==0,"Capital daylight arrival")
	if not world.photo or not world.district.geology:
		_check(false,"Missing photographic geology")
		return
	var meshes: Dictionary = world.district.geology.meshes
	var scans := {}
	for kind: String in SCANS:
		var mesh := meshes.get(kind) as Mesh
		if not mesh or mesh.get_surface_count()==0:
			_check(false,"Missing scan mesh "+kind)
			continue
		for i in mesh.get_surface_count():
			_check(mesh.surface_get_material(i)!=null,"Missing material %s surface %d" % [kind,i])
		scans[mesh] = kind
		if kind=="jl_tree" or kind.begins_with("fern_"):
			var leaves := 0
			for i in mesh.get_surface_count():
				var foliage := mesh.surface_get_material(i) as ShaderMaterial
				if not foliage: continue
				for slot in ["blade","veins","coverage","surface"]:
					_check(foliage.get_shader_parameter(slot) is Texture2D,kind+" missing "+slot)
				leaves += 1
			_check(leaves==1,kind+" should have one cutout material")
	# Only count current tiles, excluding any replaced nodes pending queue_free.
	var trees := 0
	var ferns := 0
	for tile: Node3D in world.district.active.values():
		for draw: MultiMeshInstance3D in tile.find_children("*","MultiMeshInstance3D",true,false):
			var batch := draw.multimesh
			if not batch or not scans.has(batch.mesh): continue
			var kind: String = scans[batch.mesh]
			var count := batch.instance_count if batch.visible_instance_count<0 else batch.visible_instance_count
			if kind=="jl_tree": trees += count
			if kind.begins_with("fern_02_"): ferns += count
	print("Capital grove at ",p," trees=",trees," ferns=",ferns)
	_check(trees>0,"No scanned tree instances south of the capital")
	_check(ferns>0,"No ground fern instances south of the capital")

func _boat_key() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_B
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func _wake() -> Vector2:
	world.mounts.display(0.)
	var vessel: Variant = world.ground.water.mesh.material.get_shader_parameter("vessel")
	if not vessel is Vector4:
		_check(false,"Missing vessel uniform")
		return Vector2.ZERO
	var pos := Vector2(vessel.x,vessel.y)
	var velocity := Vector2(vessel.z,vessel.w)
	_check(pos.distance_to(world.at())<.01,"Wake origin %s differs from atlas position %s" % [pos,world.at()])
	_check(is_equal_approx(velocity.length(),absf(world.mounts._drive)),"Wake speed differs from boat drive")
	return velocity

func _bridge() -> void:
	# The second city's rebased bridge catches render-local wake coordinates.
	world.visit(Atlas.CITIES[1],true)
	world._advance(30000000)
	for i in 42: await physics_frame
	_check(not world.arriving and world.walker.is_on_floor(),"Bridge arrival")
	_boat_key()
	if world.mounts.mode!="boat":
		_check(false,"Could not board from the bridge")
		return
	_check(_wake().is_zero_approx(),"Wake on a stationary boat")
	var start: Vector2 = world.at()
	world.mounts._drive = 3.
	var slow := _wake()
	Input.action_press("f")
	for i in 24: await physics_frame
	Input.action_release("f")
	var fast := _wake()
	var drift: Vector2 = world.at()-start
	print("Bridge sail ",start," to ",world.at()," wake ",slow," to ",fast)
	var current = world.ground.current
	var pier: Vector2 = world.atlas.sites[Atlas.CITIES[1]].pos+Vector2(0.,Atlas.RIVER_Z)
	_check(current.waves.flow.is_equal_approx(Vector2(1.45,0.)),"Current must carry the wake downstream even while sailing upstream")
	_check(current.velocity(pier+Vector2(-8.,11.5)).y<-.5 and current.velocity(pier+Vector2(-8.,15.5)).y>.5,
		"Flow did not split around the cutwater")
	_check(current.velocity(pier+Vector2(8.,11.5)).y>.5,"Current did not turn back into the downstream lee")
	_check(current.velocity(pier+Vector2(0.,92.)).is_zero_approx(),"Current leaked past the river bank")
	_check(current.velocity(Vector2(-1660.,0.)).y>1.,"Missing current on the wild river")
	_check(drift.length()>.5 and fast.length()>slow.length(),"Boat did not accelerate")
	_check(fast.normalized().dot(drift.normalized())>.99,"Wake velocity disagrees with travel")
	var water: ShaderMaterial = world.ground.water.mesh.material
	_boat_key()
	_check(world.mounts.mode=="foot" and world.walker.position.y>4.,"Disembark onto bridge")
	_check(water.get_shader_parameter("vessel")==Vector4.ZERO,"Wake persisted after disembarking")
	_boat_key()
	if world.mounts.mode!="boat":
		_check(false,"Could not board for reset")
		return
	world.mounts._drive = 2.
	_check(_wake().length()>0.,"Missing wake before reset")
	world.mounts.reset()
	_check(water.get_shader_parameter("vessel")==Vector4.ZERO,"Wake persisted after reset")

func _ravine() -> void:
	var key: Vector2i = Atlas.CITIES[2]
	world.visit(key,true)
	world._advance(30000000)
	var area: Node3D = world.realm.sites[key]
	for id in ["jl_cliff","jl_face"]:
		var count := 0
		for draw: MultiMeshInstance3D in area.find_children("*","MultiMeshInstance3D",true,false):
			# The ravine also contains distance-activated window batches.
			# Before activation they have no mesh and cannot be either scan.
			var batch := draw.multimesh
			if not batch or batch.mesh!=world.district.geology.meshes[id]: continue
			count += batch.instance_count if batch.visible_instance_count<0 else batch.visible_instance_count
		print("Ravine ",id," count=",count)
		_check(count>0,"No visible batch for "+id)

func _run() -> void:
	world = preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
	world.headless = true
	root.add_child(world)
	_grove()
	await _bridge()
	_ravine()
	print("Valley checks: ",failures," failures")
	quit(failures)
