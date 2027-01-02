extends SceneTree
## Water, spray and free drops must share a field and launch pose in both
## profiles. Test the cross section before GPU extrusion, including the seam.
const Springs=preload("res://worlds/jing/spring_falls.gd")
const Heights=preload("res://worlds/jing/taixu_heights.gd")
var failures:=0

func _check(ok:bool,message:String)->void:
	if ok:return
	failures+=1
	push_error(message)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var source:=preload("res://worlds/jing/geology.gd").new()
	for fine:bool in [false,true]:
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://worlds/jing/mistfall.gdshader")
		var springs:=Springs.new(mat,fine)
		for part:ShaderMaterial in [mat,springs.spray,springs.glints]:
			_check(part.get_shader_parameter("reach_map")==springs.table,"Same discharge map")
		var arrays:=springs.water.surface_get_arrays(0)
		var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var pos:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var lanes:=32 if fine else 16
		var sides:=8 if fine else 6
		var rings:=0
		var lane_count:=0
		var start:=0
		while start<pos.size() and pos[start].z<0.:start+=1
		for i in range(start,pos.size(),sides+1):
			rings+=1
			var last:=i+sides
			_check(uv[i].is_equal_approx(uv[last]),"Closed jet seam")
			_check(is_zero_approx(pos[i].x) and is_equal_approx(pos[last].x,1.),"Full turn")
			if is_zero_approx(pos[i].y):
				_check(is_zero_approx(uv[i].y),"Starts on release line")
				_check(is_equal_approx(uv[i].x,-1.5+3.*lane_count/lanes),"Continuous aperture")
				lane_count+=1
			else:
				_check(uv[i].y>uv[i-sides-1].y,"Increasing age at release")
			_check(is_equal_approx(uv[i+sides/2].x-uv[i].x,3./lanes),"Unbroken jet width")
		_check(lane_count==lanes,"Independent jets")
		var host:=Node3D.new()
		root.add_child(host)
		for hour in 4:springs.time_of_day(hour)
		if fine:springs.place(host,Heights.MAIN_LIP,Heights.MAIN_DROP,source.meshes[source.ROCK],source.meshes.fern_02_b)
		else:springs.place(host,Heights.MAIN_LIP,Heights.MAIN_DROP)
		var spring:=host.get_node("MountainSpring")
		var sheet:=spring.get_child(0) as MeshInstance3D
		var stamp:Vector4=sheet.get_instance_shader_parameter("stream")
		_check(sheet.mesh==springs.water and stamp.y>1.3,"Full width waterfall")
		_check(spring.has_node("SpringBank") and spring.has_node("Riverbed"),"Bed and stone collision")
		_check(spring.has_node("Breakup")==fine,"Near breakup budget")
		for part in spring.get_children():
			if part is GeometryInstance3D and part.get_instance_shader_parameter("stream")!=null:
				_check(part.get_instance_shader_parameter("stream")==stamp,"Shared stream frame")
		host.free()
		print("JING CASCADE photo=",fine," jets=",lanes," rings=",rings," triangles=",springs.water.surface_get_array_index_len(0)/3)
	print("JING CATARACTS ",failures," failures")
	quit(int(failures>0))
