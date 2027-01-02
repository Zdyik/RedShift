extends SceneTree
const Air=preload("res://worlds/jing/sacred_air.gd")
const Sword=preload("res://worlds/jing/precipice.gd")
var failures:=0

func check(ok:bool,label:String)->void:
	if not ok:
		push_error(label)
		failures+=1

func _initialize()->void:
	_probe.call_deferred()

func _probe()->void:
	for photo:bool in [false,true]:
		var source:=Air.new()
		var garden:=Node3D.new()
		root.add_child(garden)
		var shrine:=Node3D.new()
		root.add_child(shrine)
		source.garlands.pin(Vector3(0,8,0),Basis.IDENTITY,1.,4)
		source.grove(garden,photo)
		source.ravine(shrine,Sword.HEART,photo)
		check(shrine.find_children("*","MeshInstance3D",false,false).size()==5,"sword chambers")
		check(shrine.get_node("JadeReturn")==source.jade,"guard bounce")
		var drift:MeshInstance3D=garden.get_node("RisingPetals")
		var coords:PackedVector2Array=drift.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		for p in coords:
			check(p.length()>4.2 and p.length()<12.7,"petal orbit range")
		check(garden.get_node("VotiveBlossoms").multimesh.instance_count==4,"flower forks")
		check(garden.get_node("RootFireflies").multimesh.instance_count>60,"beetles")
		var shaft:MeshInstance3D=shrine.get_node("TwinSwords")
		check(shaft.position.z+shaft.get_aabb().end.z<Sword.HEART.z-4.,"fog across the blade")
		for i in 4:
			source.set_period(i)
			for mat in [source.haze,source.embers,source.garlands.mat]:
				check(mat.get_shader_parameter("hour")==i,"season change")
		await process_frame
		for zone in [shrine,garden]:
			var before:Vector3=zone.get_child(0).global_position
			zone.position.x-=512.
			check(zone.get_child(0).global_position.is_equal_approx(before-Vector3.RIGHT*512.),"origin shift")
			zone.free()
	print("Sacred air | failures ",failures)
	quit(int(failures>0))
