extends SceneTree
## godot --headless --path game --script res://tests/vessel_liquids.gd
const Cargo = preload("res://scripts/cargo_list.gd")
const Hold = preload("res://scripts/cargo_hold.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const Goods = preload("res://worlds/jing/street_wares.gd")
var failed := false

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed=true

func check_mesh(mesh:Mesh, style: int, count: int) -> void:
	check(mesh.get_surface_count()==1,"Preserve the prop batch")
	var arrays := mesh.surface_get_arrays(0)
	var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var tags:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var idx:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var cups := 0
	var lip := false
	for i in tags.size():
		if int(tags[i].x)!=style: continue
		if uv[i].is_zero_approx(): cups+=1
		check(uv[i].length()<=tags[i].y+.00001,"UV outside the vessel")
		if normals[i].y<.83: lip=true
	for i in range(0,idx.size(),3):
		var k:=idx[i]
		if int(tags[k].x)!=style: continue
		var a:=verts[idx[i+1]]-verts[k]
		var b:=verts[idx[i+2]]-verts[k]
		check(a.cross(b).dot(normals[k])<0.,"Reversed or empty liquid face")
	check(cups==count and (count==0 or lip),"Expected %d vessels with meniscus, found %d"%[count,cups])

func _initialize() -> void:
	for path in ["shaders/cargo_finish","shaders/relay_prop","shaders/relay_clad",
			"shaders/vesper/foundry","shaders/relay_brew","worlds/brumere/patina",
			"worlds/jing/quay_finish","worlds/jing/settlement_street","worlds/jing/street_photo"]:
		var shader:Shader=load("res://"+path+".gdshader")
		check(shader!=null and not shader.get_shader_uniform_list().is_empty(),"Shader "+path)
	var models:=Hold.Models.new()
	check_mesh(models.get_mesh(Cargo.TEA),Forge.Drink.TEA,1)
	check_mesh(models.get_mesh(Cargo.MEAL),Forge.Drink.BROTH,1)
	check_mesh(preload("res://scripts/relay_garden.gd")._cup_and_light(),Forge.Drink.LATTE,1)
	var stall:Mesh=preload("res://scripts/vesper/piazza.gd").new()._equipment(0)[0]
	check_mesh(stall,Forge.Drink.COFFEE,5)
	check_mesh(stall,Forge.Drink.BROTH,3)
	for id in [Cargo.BOTTLE,Cargo.TONIC,Cargo.COFFEE,Cargo.CITRUS,Cargo.WATER]:
		var bottle:=models.get_mesh(id)
		var tags:PackedVector2Array=bottle.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		var fill:=tags[0].x-floorf(tags[0].x)
		check(fill>.5*bottle.get_aabb().size.y and fill<bottle.get_aabb().size.y,"Bottle fill")
		check((int(tags[0].x)==983)==(id==Cargo.CITRUS),"Carbonation")
	for full in [true,false]:
		var f:=Forge.new()
		Goods._cup(f,Vector3.ZERO,Goods.TEAL,full)
		check_mesh(f.mesh(),Forge.Drink.TEA,int(full))
	var counter:=preload("res://worlds/brumere/station_fittings.gd").new()
	counter.b=counter.Batch.new({"meshes":{}})
	counter._china(Vector3.ZERO,.16,.066)
	var tea:Mesh=counter.b.palette.meshes.tea_surface_66
	check(tea.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV][0].x==970.5,"Brumere tea shoulder")
	check(counter.b.buffers.tea_surface_66[16]==counter.Batch.FINISH.tea,"Brumere tea instance")
	counter.b.root.free()
	for bowl in [false,true]:
		for hz: int in [15,60,144]:
			var motion:=Hold.Slosh.new()
			var pose:=Transform3D.IDENTITY
			var step:=1./hz
			check(motion.sample(pose,step,bowl)==Vector2.ZERO,"Pick-up at rest")
			pose.origin.x=.01
			var tilt:=motion.sample(pose,step,bowl)
			check(tilt.x<0. and tilt.y==0.,"Wave opposes acceleration")
			var reversed:=false
			for i in hz*3:
				tilt=motion.sample(pose,step,bowl)
				check(tilt.is_finite() and tilt.length()<=.06401,"Spill limit")
				if tilt.x>0.: reversed=true
			check(reversed and tilt.length()<.0001,"Damped settling at %d Hz"%hz)
			pose.origin.z+=30.
			check(motion.sample(pose,step,bowl)==Vector2.ZERO,"Clear on teleport")
	print("VESSEL LIQUIDS ", "FAIL" if failed else "OK")
	quit(int(failed))
