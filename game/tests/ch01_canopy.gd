extends SceneTree
## godot --headless --path game --script res://tests/ch01_canopy.gd
const G=preload("res://scripts/relay_garden.gd")
const B=preload("res://scripts/relay_botany.gd")
const F=preload("res://scripts/relay_forge.gd")
const C=preload("res://scripts/relay_canopy.gd")
var failures:=0

func check(ok:bool,why:String)->void:
	if ok:return
	if failures<8:printerr("FAIL ",why)
	failures+=1

func inspect(m:ArrayMesh,code:int)->void:
	var a:=m.surface_get_arrays(0)
	var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var u:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var data:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var masks:={}
	for j in p.size():
		check(p[j].is_finite() and n[j].is_normalized(),"Invalid canopy")
		check(u[j].x>=-.001 and u[j].x<1.001 and u[j].y>=-.001 and u[j].y<1.001,"Outside scan")
		masks[floori(data[j].x*.5)]=true
	for j in idx:check(j>=0 and j<p.size(),"Index out of bounds")
	if code<4 or code==5:check(masks.has(C.LEAF) and masks.has(C.TWIG),"Detached leaves")
	if code==2:check(masks.has(C.BUD),"Missing petals")
	if code==4:check(masks.has(C.PALM),"Missing palm fronds")
	if code==6:check(masks.has(C.SPRUCE) and masks.has(C.FROST),"Missing fir branches")
	print("Station canopy ",code," triangles ",idx.size()/3," modes ",masks.keys())

func inspect_garden()->void:
	var park:=G.new()
	park.root=Node3D.new()
	var grove:=[[G.spot(-32.,479.),G.spot(5.,407.),G.spot(-80.,430.)]]
	park._litter(grove)
	var plants:=0
	for patch:MultiMeshInstance3D in park.root.get_children():
		plants+=patch.multimesh.instance_count
		check(patch.material_override.get_shader_parameter("understory"),"Missing root shading")
	check(plants==11,"Patches on paths or missing in grove")
	var lawn:=Mats.sm("relay_meadow")
	park._root_map(grove,lawn)
	var mask:Texture2D=lawn.get_shader_parameter("root_map")
	check(mask!=null and mask.get_width()==2048 and mask.get_height()==256,"Missing contact map")
	for i in 3:
		var rock:=park._shingle(i)
		check(rock.get_faces().size()>=18*10*6,"Low resolution shingle")
		for normal in rock.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:
			check(normal.is_normalized(),"Invalid shingle normals")
	park.root.free()

func _initialize():
	inspect_garden()
	var mat:=C.material()
	for slot in ["blade_d","blade_a","blade_n","needle_d","needle_a","branch_atlas"]:
		check(mat.get_shader_parameter(slot)!=null,"Missing texture "+slot)
	for i in 4:
		var tree:=G.tree(i,1)
		var m:ArrayMesh=tree[1]
		check(tree[2].y>1. and tree[3]>.10,"Collision anchor")
		inspect(m,i)
		var copy:ArrayMesh=G.tree(i,1)[1]
		check(copy.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX],"Unstable seed")
	for deck in range(4,7):
		var f:=F.new()
		var crown:=C.new()
		B.tree(f,deck,crown)
		check(crown.full.size()>crown.medium.size() and crown.medium.size()>=crown.coarse.size() and crown.coarse.size()>0,"Canopy LOD")
		inspect(crown.mesh(),deck)
		var districts:=preload("res://scripts/relay_biomes.gd").new()
		var host:=Node3D.new()
		var placements:=[Transform3D.IDENTITY,Transform3D(Basis(Vector3.UP,.99),Vector3(9.,.34,3.))]
		districts.plant_trees(host,deck,placements,"District1",410.)
		districts.plant_trees(host,deck,placements,"AvenueTrees",510.)
		check(host.get_child_count()==4,"Missing paired tree layers")
		for pair in ["District1","AvenueTrees"]:
			var wood:MultiMesh=host.get_node(pair).multimesh
			var foliage:MultiMesh=host.get_node(pair+"Foliage").multimesh
			check(wood.instance_count==2 and foliage.instance_count==2,"Unpaired tree anchors")
			check(foliage.mesh==districts.climate_trees[deck][1],"Crown mesh duplicated")
		host.free()
		districts.free()
	print("Station canopy checks ",failures," failures")
	quit(1 if failures else 0)
