extends SceneTree
## Exercise the real island shells, landings and moorings at altitude without
## generating the unrelated ground-level streets or decoration.
const Realm = preload("res://worlds/jing/realm.gd")
const Heights = preload("res://worlds/jing/taixu_heights.gd")
const U := Vector3.UP
var errors := 0

class EmptyGarden:
	func crags(_group: Node3D, _scale_m: float, _pos: Vector3) -> void: pass

class City extends Node3D:
	var photo := false
	var district := {"geology":EmptyGarden.new()}

func _initialize() -> void:
	_run.call_deferred()

func _expect(ok: bool, label: String) -> void:
	if not ok:
		errors+=1
		push_error("Ascent: "+label)

func _run() -> void:
	for photo:bool in [false,true]:
		var host:=City.new()
		root.add_child(host)
		host.photo=photo
		var realm:=Realm.new()
		realm.world=host
		host.add_child(realm)
		host.position=Vector3(-37,4,26)
		var main:=realm._island(realm,Realm.SHRINE,1.)
		var islands:Array[Node3D]=[main]
		for side:int in [-1,1]:
			islands.append(realm._island(main,Vector3(68*side,0,0),.72))
			realm._bridge(main,side)
		for data:Vector4 in Heights.REAR:
			islands.append(realm._island(main,Vector3(data.x,data.y,data.z),data.w))
		await physics_frame
		await physics_frame
		var space:=main.get_world_3d().direct_space_state
		_expect(islands.size()==6 and is_equal_approx(main.global_position.y,349.),"island count and capital height")
		var spawn:=host.to_global(Realm.LANDINGS[0])
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(spawn+U,spawn-U))
		_expect(not hit.is_empty() and absf(hit.position.y-main.global_position.y)<.001,"arrival")
		for isle in islands:
			var at:=isle.global_position
			hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+U,at-U))
			_expect(not hit.is_empty() and absf(hit.position.y-at.y)<.001,"surface %s"%at)
			hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(at-U*96.,at-U*8.))
			_expect(not hit.is_empty() and hit.collider==isle.get_node("FlightCliffs"),"underhang %s"%at)
			_expect(not hit.is_empty() and hit.position.y>host.position.y+275.,"clearance %s"%at)
		var posts:=main.get_node("VotiveCords/Moorings")
		_expect(posts.get_child_count()==8,"moorings")
		for post:CollisionShape3D in posts.get_children():
			var head:=post.global_position
			hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(head-Vector3.RIGHT,head+Vector3.RIGHT))
			_expect(not hit.is_empty() and hit.collider==posts,"post solid")
		var old:=host.to_global(Vector3(Realm.SHRINE.x,91.,Realm.SHRINE.z))
		_expect(space.intersect_ray(PhysicsRayQueryParameters3D.create(old-U*65.,old+U*150.)).is_empty(),"old flight path clear")
		host.free()
	print("TAIXU ASCENT ",errors," failures")
	quit(int(errors!=0))
