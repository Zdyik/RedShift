extends SceneTree
## Validate the imported scenes, batched stationery and optical coatings.
const Desk=preload("res://scripts/relay_desk_props.gd")
const KitType=preload("res://scripts/relay_block_kit.gd")
var failed:=false
func check(ok:bool,label:String):
	if not ok:
		failed=true
		printerr("FAIL ",label)
func _initialize():
	for kind in [6,5]:
		var k:=KitType.new()
		Desk.place(k,kind,3)
		check(k.fittings.size()==(3 if kind==6 else 4),"fittings")
		var glass:=0
		var lowest:=INF
		var highest:=-INF
		for item in k.fittings:
			var mesh:Mesh=item[0]
			var pose:Transform3D=item[1]
			for i in mesh.get_surface_count():
				var m:=mesh.surface_get_material(i)
				var verts:PackedVector3Array=mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				for v in verts:
					var pt:=pose*v
					lowest=minf(lowest,pt.y)
					highest=maxf(highest,pt.y)
					check(pt.y>.8998 and pt.y<1.16,"desk contact")
					check(absf(pt.z-(-.32 if kind==6 else -1.88))<.365,"worktop rim")
				if m is ShaderMaterial:
					if m.get_shader_parameter("glass"):
						glass+=1
					else:
						for param in ["pigment","surface_n","packed_arm"]:
							check(m.get_shader_parameter(param) is Texture2D,param)
				else:
					check(kind==6 and mesh.get_surface_count()==1 and verts.size()>1500,"stationery batch")
		print("Desk ",kind," y=",lowest,"..",highest," lens surfaces=",glass)
		check(glass==(1 if kind==6 else 2),"lens count")
		check(absf(lowest-.9)<.0002,"landing")
		if kind==6:check(highest>1.055,"pens stand up")
		var copy:=KitType.new()
		Desk.place(copy,kind,4)
		for i in k.fittings.size():
			check(k.fittings[i][0]==copy.fittings[i][0],"shared mesh")
	print("DESK PROPS ","FAIL" if failed else "OK")
	quit(int(failed))
