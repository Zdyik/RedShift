extends SceneTree
## godot --headless --path game -s res://tests/jing_vow.gd
const Vow = preload("res://worlds/jing/vow_tree.gd")
const Gifts = preload("res://worlds/jing/vow_offerings.gd")
var failed := 0

func _check(ok: bool, label: String) -> void:
	if ok: return
	if failed<10: printerr("FAIL ",label)
	failed+=1

func _initialize() -> void:
	_check_grove.call_deferred()

func _check_grove() -> void:
	for realistic:bool in [true,false]:
		await _check_profile(realistic)
	quit(int(failed>0))

func _check_profile(realistic: bool) -> void:
	var tree := Vow.new()
	var grove := Node3D.new()
	root.add_child(grove)
	tree.set_period(2)
	tree.place(grove,realistic)
	_check(tree.sources.size()==6 and tree.lamps.size()==6,"lamp budget")
	for j in tree.lamps.size():
		var lamp: OmniLight3D=tree.lamps[j].get_ref()
		_check(lamp.visible and lamp.position.is_equal_approx(tree.sources[j]),"no lamp at this light source")
	var a := tree.offerings.surface_get_arrays(0)
	var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var codes: PackedByteArray = a[Mesh.ARRAY_CUSTOM0]
	var folds: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var glyphs := {}
	var hinges := 0
	var free := 0
	var warm := 0
	for j in vertices.size():
		var p := vertices[j]
		var w := folds[j]
		_check(p.is_finite() and w.is_finite(),"invalid vertex")
		var kind := roundi(codes[4*j+3]*32./255.)
		if kind==Gifts.SCRIPT:
			glyphs[Vector2i(codes[4*j],codes[4*j+1])]=true
			_check(w.x>0.,"plaque hinge")
		if kind==Gifts.CLOTH:
			if w.y<.0001: hinges+=1
			if w.y>=w.x*.95: free+=1
		if kind==Gifts.PAPER: warm+=1
		_check(p.y>1.9 or (absf(p.x)>4.8 or p.z<8.),"blocked approach")
		if kind==Gifts.STONE or kind==Gifts.TIMBER:
			_check(w==Vector2.ZERO,"moving post")
	_check(hinges>120 and free>120 and warm>200 and glyphs.size()>8,"silk, light and names")
	print("Groves | wood ",tree.trunk.surface_get_array_index_len(0)/3,
		" foliage ",tree.foliage.surface_get_array_index_len(0)/3,
		" offerings ",tree.offerings.surface_get_array_index_len(0)/3,
		" root collision ",tree.footing.get_faces().size()/3,
		" titles ",glyphs.size()," ribbon pins ",hinges)
	var night: float=tree.votive.get_shader_parameter("wick")
	tree.set_period(0)
	_check(tree.votive.get_shader_parameter("wick")<night and not tree.lamps[0].get_ref().visible,"daylight response")
	await physics_frame
	await physics_frame
	var space := grove.get_world_3d().direct_space_state
	for head in tree.posts:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(head+Vector3.UP,head-Vector3.UP))
		_check(not hit.is_empty(),"missing solid post")
	var hits := 0
	for j in 48:
		var base := Basis(Vector3.UP,j*TAU/48.).z*5.23
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(base+Vector3.UP*4.,base-Vector3.UP*.01)).is_empty():
			hits+=1
	_check(hits>16,"missing buttress collisions")
	var path := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,1.2,24),Vector3(0,1.2,8.)))
	_check(path.is_empty(),"central path obstruction")
	grove.free()
	tree.set_period(1)
	_check(tree.lamps.is_empty(),"retained lights")
	var next := Node3D.new()
	tree.place(next,realistic)
	_check(tree.lamps.size()==6 and next.get_child(2).mesh==tree.offerings,"streaming cache")
	next.free()
	print("Grove | photo ",realistic," root hits ",hits,"/48 failures ",failed)
