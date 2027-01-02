extends SceneTree
## Verify the seven island and five garden stream frames, including the
## largest rear drop, rebase, material sharing and the alternate GI shader.
const Heights=preload("res://worlds/jing/taixu_heights.gd")
const Day=preload("res://worlds/jing/daylight.gd")
const Springs=preload("res://worlds/jing/spring_falls.gd")
var faults:=0

func check(valid:bool,label:String)->void:
	if not valid:
		faults+=1
		printerr("FAIL ",label)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var rock:=preload("res://worlds/jing/geology.gd").new()
	var material:=ShaderMaterial.new()
	material.shader=preload("res://worlds/jing/mistfall.gdshader")
	var falls:=Springs.new(material)
	for shader:Shader in [material.shader,preload("res://worlds/jing/indirect/mistfall.gdshader"),
			falls.glints.shader,falls.spray.shader,preload("res://worlds/jing/cloud_veil.gdshader")]:
		check(not shader.get_shader_uniform_list().is_empty(),shader.resource_path)
	for hour in 4:
		falls.time_of_day(hour)
		for air:ShaderMaterial in [falls.spray,falls.glints]:
			var axis:Vector3=air.get_shader_parameter("sun_axis")
			check(axis.is_equal_approx(Day.sun_vector(hour)),"mist light direction")
			check((air.get_shader_parameter("daylight")>0.)==(hour!=2),"mist bow night gate")
	var lips:=[]
	for side:float in [-1.,1.]:
		lips.append([Heights.MAIN_LIP*Vector3(side,1,1),Heights.MAIN_DROP,Vector3.ZERO])
		lips.append([Heights.WING_LIP,Heights.WING_DROP,Vector3(68.*side,0,0)])
	for i in Heights.REAR.size():
		var q:Vector4=Heights.REAR[i]
		lips.append([Heights.REAR_LIP*q.w,Heights.REAR_DROP[i],Vector3(q.x,q.y,q.z)])
	for q:Vector3 in preload("res://worlds/jing/materials/sect1.res").get_meta("falls"):
		lips.append([Vector3(0,0,22),156.+q.y,q-Vector3(0,0,22)])
	check(lips.size()==12,"number of outlets")
	for item:Array in lips:
		var group:=Node3D.new()
		root.add_child(group)
		group.position=item[2]
		falls.place(group,item[0],item[1],rock.meshes[rock.ROCK],rock.meshes.fern_02_b)
		var lip:Node3D=group.get_node("MountainSpring")
		var body:MeshInstance3D=lip.get_child(0)
		var glints:MultiMeshInstance3D=lip.get_node("FallingSpray")
		var stream:Vector4=body.get_instance_shader_parameter("stream")
		check(glints.multimesh==falls.drops,"shared droplet batch")
		check(glints.get_instance_shader_parameter("stream")==stream,"spray trajectory parameters")
		check(is_equal_approx(stream.x,item[1]) and body.custom_aabb.has_point(Vector3.DOWN*stream.x),"drop bounds")
		var initial:=glints.global_position
		group.position+=Vector3(512,0,-512)
		check(glints.global_position.is_equal_approx(initial+Vector3(512,0,-512)),"rebase")
		check(glints.global_transform==body.global_transform,"spray detached from outlet")
		group.free()
	print("JING SPRAY ",lips.size()," outlets, ",faults," failures")
	quit(int(faults>0))
