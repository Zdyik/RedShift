extends SceneTree
## Validate the three baked summits, both rendering profiles and every
## day/night transition independently from the moving camera scripts.
const Rites=preload("res://worlds/jing/summit_rites.gd")
const Banks=preload("res://worlds/jing/cloud_banks.gd")
const Sites=preload("res://worlds/jing/peak_sites.gd")
const Art=preload("res://worlds/jing/taixu.gd")
var errors:=0

func _initialize()->void:
	_run.call_deferred()

func _check(passed:bool,message:String)->void:
	if passed:return
	errors+=1
	push_error(message)

func _run()->void:
	var art:=Art.new(null)
	var orders:=preload("res://worlds/jing/peak_orders.gd").new()
	for photo:bool in [false,true]:
		var rites:=Rites.new()
		rites.setup({"photo":photo,"realm":{"art":art},"daylight":{"period":0}})
		_check(rites.cloud.get_shader_parameter("billows")==Banks.billows(),"Shared weather field")
		_check(rites.cloud.get_shader_parameter("vapour")==art.cloud.get_shader_parameter("vapour"),"Shared fine noise")
		for i in 3:
			var site:=Node3D.new()
			var mesh:ArrayMesh=load("res://worlds/jing/materials/sect%d.res"%i)
			root.add_child(site)
			site.position=Sites.THRONES[i]
			rites.mount(site,i,mesh,orders._craft(i))
			var valley:=site.get_node("PassClouds")
			_check(valley.get_child_count()==(8 if photo else 5),"Local cloud count")
			var origins:=PackedVector3Array()
			for bank:MeshInstance3D in valley.get_children():
				_check(bank.mesh.material==rites.cloud,"Shared shader")
				_check(bank.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Shadow disabled")
				_check(bank.visibility_range_end>bank.mesh.size.length()*.5,"Volume visible throughout")
				origins.append(bank.global_position)
			if i==0:
				var sword:=site.get_node("SwordSpirit") as MeshInstance3D
				_check(sword.get_aabb().size.y>4.9 and sword.position.y>2.5,"Blade clears the walker")
			elif i==1:
				var smoke:=site.get_node("Incense") as MeshInstance3D
				var lip:Vector3=mesh.get_meta("focus")+Vector3.UP*4.62
				_check(smoke.get_aabb().has_point(lip-smoke.position),"Censer source in the plume")
				for which:int in [-1,1]:_check(site.has_node("Dew"+str(which)),"Both herb beds")
			var motes:=site.get_node("Glimmers") as MultiMeshInstance3D
			_check(motes.multimesh.instance_count>100 and motes.multimesh.use_custom_data,"One particle batch")
			for hour in [1,2,3,0]:
				rites.set_period(hour)
				rites.light(site)
				_check(rites.cloud.get_shader_parameter("hour")==hour and rites.glints.get_shader_parameter("hour")==hour,"Cloud and motes clock")
				var light:Vector3=rites.cloud.get_shader_parameter("sun_dir")
				_check(light.is_normalized() and light.y>.0,"Sun direction")
				for lamp:OmniLight3D in site.get_node("ShrineLight").get_children():
					_check(is_equal_approx(lamp.light_energy,lamp.get_meta("intensity")[hour]),"Lamp cycle")
			var shift:=Vector3(512.,0.,-512.)
			site.position+=shift
			for k in valley.get_child_count():
				_check(valley.get_child(k).global_position.is_equal_approx(origins[k]+shift),"Rebase")
			print("Order ",i," photo ",photo," banks ",origins.size()," particles ",motes.multimesh.instance_count)
			site.free()
	orders.free()
	print("SUMMIT WEATHER ",errors," failures")
	quit(int(errors!=0))
