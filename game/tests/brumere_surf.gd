extends SceneTree
## godot --headless --path game -s res://tests/brumere_surf.gd
const Atlas = preload("res://worlds/brumere/atlas.gd")
const Surf = preload("res://worlds/brumere/surf.gd")
const TIDE := Vector2(-.4,-.64)
var failed := false

func verify(ok: bool,label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL ",label)
	else: print("PASS ",label)

func _initialize() -> void:
	run.call_deferred()

func check_breakup(mesh: ArrayMesh) -> void:
	var data:=mesh.surface_get_arrays(0)
	var tags:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var arcs:={}
	var packets:={}
	var edges:={}
	var valid:=true
	var bound:={}
	var patch:={}
	for i in tags.size():
		var tag:=tags[i]
		if tag.y>=64.:
			packets[int(tag.y)-64]=true
			if uv[i].y>2.5: bound[int(tag.y)-64]=true
		elif tag.y>=32.: arcs[int(tag.y)-32]=true
		elif tag.y==28.: patch[uv[i]]=true
	verify(arcs.size()==Surf.LIP_ARCS and packets.size()==Surf.FOAM_PACKETS,
		"Near surface includes all lip sections and foam clusters")
	verify(bound.size()==Surf.BOUND_PACKETS and patch.size()==53*25
		and patch.has(Vector2.ZERO) and patch.has(Vector2.ONE),
		"Continuous near-field wash patch and trapped air packets")
	# Every directed edge of a bubble must have one matching reverse
	# edge. Open or unwound sections cause flashes at grazing angles.
	for i in range(0,indices.size(),3):
		var first:=tags[indices[i]]
		if first.y<64.: continue
		for j in 3:
			var a:=indices[i+j]
			var b:=indices[i+(j+1)%3]
			var edge:=Vector2i(a,b)
			valid=valid and a!=b and tags[b]==first and not edges.has(edge)
			edges[edge]=true
	for edge:Vector2i in edges:
		valid=valid and edges.has(Vector2i(edge.y,edge.x))
	verify(valid and edges.size()==Surf.FOAM_PACKETS*3*20*3,
		"All three foam lobes per packet are closed and consistently wound")

func run() -> void:
	var foam := Surf.new()
	foam.build(true,TIDE)
	root.add_child(foam)
	var shader: Shader = foam.material_override.shader
	verify(not shader.get_shader_uniform_list().is_empty(),"Surf shader compiles and exposes its uniforms")
	var height := Image.create(192,192,false,Image.FORMAT_RF)
	var site := Atlas.PIER+Vector2(120.,32.)
	height.fill(Color(-4.,0.,0.))
	foam.refresh(site,site,height)
	verify(foam._used==0 and not foam.visible,"No spray on flat open water")
	var p := Vector2i(site/4.)
	for j in range(-9,10):
		for i in range(-9,10):
			height.set_pixel(posmod(p.x+i,192),posmod(p.y+j,192),Color(-float(j),0.,0.))
	foam.refresh(site,site,height,true)
	verify(foam._used>0 and foam._used<foam.CAPACITY and foam.visible,"Shoreline passing precisely through survey vertices")
	var count := foam._used
	foam.rebase(site+Vector2(64.,-128.))
	verify(foam.position.is_equal_approx(Vector3(-64.,0.,128.)) and foam._used==count,"World origin shift retains sources")
	foam.refresh(site,site+Vector2(250.,0.),height)
	verify(not foam.visible,"No stale shore beyond the survey")
	height.fill(Color(-12.,0.,0.))
	var pier := Atlas.PIER+Vector2(4.,32.)
	foam.refresh(pier,pier,height,true)
	verify(foam._used==10 and foam.visible,"Five pile rows and two sides")
	verify(foam._close_spray.visible_instance_count==4,"Only the nearest piles carry the dense fan")
	check_breakup(foam._close_spray.mesh)
	var faces := foam.multimesh.mesh.surface_get_arrays(0)
	var tags: PackedVector2Array = faces[Mesh.ARRAY_TEX_UV2]
	var heavy := {}
	var skirts := {}
	for tag in tags:
		if tag.x>0. and tag.y==0.: heavy[int(tag.x)] = true
		if tag.x<0.: skirts[int(-tag.x)] = true
	var matched := skirts.size()==Surf.CROWNS
	for parent in skirts: matched = matched and heavy.has(parent)
	verify(matched,"Each re-entry skirt references an existing heavy drop")
	var low := Surf.new()
	low.build(false,TIDE)
	low.refresh(pier,pier,height,true)
	verify(not low._close_spray and low._used==10 and low.multimesh.mesh.surface_get_array_len(0)<1800,
		"Low quality keeps both pile rows without the fine fan")
	low.free()
	height.fill(Color(4.,0.,0.))
	foam.refresh(pier,pier,height,true)
	verify(not foam.visible and foam._close_spray.visible_instance_count==0,"Dry pilings suppress both spray batches")
	foam.refresh(site,site,height,true)
	verify(foam._used==0 and not foam.visible,"Dry page removes geometry")
	# A synthetic inland beach with the same 4 m grid. Include both
	# positive and negative indices in the toroidal elevation atlas.
	var lake := Vector2(-128.,-96.)
	foam.refresh(lake,lake,height)
	verify(foam._used==0 and not foam.visible,"Dry inland terrain remains inactive")
	height.fill(Color(-8.,0.,0.))
	foam.refresh(lake,lake,height,true)
	verify(foam._used==0 and not foam.visible,"Deep lake remains inactive")
	for j in range(-9,10):
		for i in range(-9,10):
			height.set_pixel(posmod(-32+i,192),posmod(-24+j,192),Color(.44*i+.14*j+.06,0.,0.))
	foam.refresh(lake,lake,height,true)
	verify(foam._used>0 and foam.visible,"Diagonal inland shoreline activates from actual soundings")
	foam.queue_free()
	await process_frame
	quit(int(failed))
