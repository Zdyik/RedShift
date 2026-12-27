extends SceneTree
## godot --path game --headless -s res://tests/jinglan_sanctuary.gd
const Sanctuary = preload("res://worlds/jing/shrine_understory.gd")
const Flora = preload("res://worlds/jing/flora.gd")
const Vow = preload("res://worlds/jing/vow_tree.gd")
var failures := 0

func check(ok: bool, what: String) -> void:
	if ok: return
	if failures<16: printerr("FAIL ",what)
	failures+=1

func _initialize() -> void:
	var garden := Sanctuary.new()
	var seeds := PackedVector2Array([Vector2(8,13),Vector2(-12,9),Vector2(-7,-15)])
	for radius: float in [0.,1.,.72,.64,.59,1.13]:
		var group := Node3D.new()
		group.position.x=-68.
		# The dummy renderer has no instance buffers. Verify the exact source
		# arrays submitted by dress, and the final counts on each node.
		var rows := garden.layout(group,radius,seeds)
		check(rows==garden.layout(group,radius,seeds),"seed changed after streaming")
		garden.dress(group,radius,seeds)
		var count := 0
		for key in rows:
			var m := group.get_node("ShrineGrowth%d"%key) as MultiMeshInstance3D
			check(m.multimesh.instance_count==rows[key].size(),"missing instances")
			check(m.multimesh.mesh.surface_get_material(0)!=null,"missing shader")
			for run in rows[key]:
				var p: Vector3 = run[0].origin
				var q := Vector2(p.x,p.z)
				check(p.y==0. and garden.open_soil(q,radius),"unrooted instance")
				if radius==0.:
					check(q.distance_to(Vector2(0.,15.))>4.9,"ritual circle")
				elif radius==.72:
					check(absf(q.y)>=3.,"bridge clearance")
				elif radius==1.:
					check(absf(q.y)>3.8 and absf(q.x)>4.61,"main crossing")
				count+=1
		check(count>65 and group.get_child_count()==rows.size(),"sparse bed or extra nodes")
		print("Bed ",radius,", groups ",rows.size(),", plants ",count)
		group.free()
	var flora := Flora.new()
	flora.set_photo(true)
	for style in 3:
		for level in 3:
			var bamboo := flora.mesh("bamboo",style,level)
			var data := bamboo.surface_get_arrays(0)
			var blades := 0
			for tag: Vector2 in data[Mesh.ARRAY_TEX_UV2]:
				if tag.x>2.5: blades+=1
			check(blades>=(10000 if level==0 else 140),"missing bamboo tips")
			check(bamboo.get_aabb().size.y>6.5,"collapsed bamboo")
			var mat := bamboo.surface_get_material(0) as ShaderMaterial
			check(mat.get_shader_parameter("leaflet" if level==0 else "tufts")!=null,"missing leaf chart")
			print("Bamboo ",style,"/",level," leaf vertices ",blades)
	var tree := Vow.new()
	var parent := Node3D.new()
	tree.place(parent,true)
	check(tree.finish.get_shader_parameter("sprays")!=null,"missing blossom chart")
	check(tree.foliage.surface_get_array_len(0)>80000,"missing petals")
	check(parent.find_children("*","StaticBody3D",false,false).size()==1,"vow collision")
	parent.free()
	print("Sanctuary checks: ",failures," failures")
	quit(1 if failures else 0)
