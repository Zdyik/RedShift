extends SceneTree
## godot --headless --path game -s res://tests/jinglan_trees.gd
const Trees = preload("res://worlds/jing/trees/whole_tree.gd")
const Flora = preload("res://worlds/jing/flora.gd")
const ShaderFile = preload("res://worlds/jing/flora_photo.gdshader")
const SLOTS = ["pine_bark","pine_n","pine_arm","bark","bark_n","bark_r","stone","stone_n",
		"needles","needles_a","needles_n","leaflet","leaflet_a","leaflet_n","single","single_n","single_a","sprays"]
var failures := 0
var fingerprints := {}
var triangles := 0
var vertices := 0
var material: ShaderMaterial
var live := Flora.new()
var source := Flora.new()

func _check(ok: bool,label: String) -> void:
	if ok: return
	if failures<20: printerr("FAIL ",label)
	failures+=1

func _initialize() -> void:
	live.set_photo(true)
	source.set_photo(true)
	source.bake=true
	material=load(Trees.FOLDER+"crown_material.res") as ShaderMaterial
	if material:
		_check(material.shader==ShaderFile,"Tree shader")
		for slot in SLOTS:
			var tex := material.get_shader_parameter(slot) as Texture2D
			_check(tex!=null and tex.get_width()>0 and tex.get_height()>0,"Missing or empty "+slot)
	else: _check(false,"No shared tree material")
	for species: String in Trees.SPECIES:
		for style in 3:
			_inspect(species,style)
	for style in 3:
		var sapling := live.mesh("sapling",style,0) as ArrayMesh
		var shoots: PackedVector2Array = sapling.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		var pins := 0
		for uv in shoots:
			if roundi(uv.x)==9: pins+=1
		_check(pins>=3*1500,"Missing juvenile needles")
		print("sapling_%d independent needles=%d"%[style,pins/3])
	_check(fingerprints.size()==12,"Expected twelve different full trees")
	print("Distinct baked trees ",fingerprints.size()," vertices ",vertices," triangles ",triangles)
	print("Jinglan tree checks: ",failures," failures")
	quit(1 if failures else 0)

func _inspect(species: String,style: int) -> void:
	var path := Trees.path(species,style)
	var mesh := live.mesh(species,style,0) as ArrayMesh
	if not mesh or mesh.resource_path!=path or mesh.get_surface_count()!=1:
		_check(false,"Missing single-surface baked mesh "+path)
		return
	_check(mesh.surface_get_material(0)==material,"Non-shared material "+path)
	var arrays := mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var palette: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var meta: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var length := pos.size()
	var tris := idx.size()/3
	vertices += length
	triangles += tris
	var fingerprint := hash(pos)
	_check(not fingerprints.has(fingerprint),"Identical vertex data "+path)
	fingerprints[fingerprint]=path
	var regenerated := source.mesh(species,style,0).surface_get_arrays(0)
	_check(pos==regenerated[Mesh.ARRAY_VERTEX] and idx==regenerated[Mesh.ARRAY_INDEX],"Outdated baked geometry "+path)
	if length==0 or length!=n.size() or length!=palette.size() or length!=uv.size() or length!=meta.size():
		_check(false,"Incomplete vertex streams "+path)
		return
	var modes := {}
	for i in length:
		if not pos[i].is_finite() or not n[i].is_finite() or not uv[i].is_finite() or not meta[i].is_finite() or n[i].length_squared()<.85:
			_check(false,"Invalid vertex "+path+" #"+str(i))
			break
		var code := roundi(meta[i].x)
		modes[code]=modes.get(code,0)+1
	_check(modes.has(0) and modes.has(7) and modes.has(4 if species=="pine" else 5),"Missing branches, branch scars or leaves "+path)
	_check(modes.has(9 if species=="pine" else 10) and not modes.has(3),"Missing leaf details or coarse foliage "+path)
	if species=="pine":
		_check(modes.has(-1) and modes.has(6),"Missing pine bark or cones "+path)
		var pins := int(modes.get(9,0))/3
		_check(pins>=6000,"Missing pine needles "+path)
		print(path.get_file()," independent needles=",pins)
	if species=="blossom": _check(modes.has(8),"Missing blossom petals "+path)
	for i in idx:
		if i<0 or i>=length:
			_check(false,"Out-of-bounds index "+path)
			break
	var bounds := mesh.get_aabb()
	_check(bounds.position.y<0. and bounds.end.y>4. and bounds.size.x>2.,"Missing roots or crown "+path)
	_check(tris>=9000 and idx.size()%3==0,"Incomplete topology "+path)
	var middle := (live.mesh(species,style,1) as ArrayMesh).surface_get_array_index_len(0)/3
	var far := (live.mesh(species,style,2) as ArrayMesh).surface_get_array_index_len(0)/3
	_check(tris>middle and middle>far and far>=300,"LOD triangle order "+path)
	# Both outer tiers must retain separate limbs and a texture with
	# transparent gaps between needles, including in its averaged mips.
	for level in [1,2]:
		var proxy := live.mesh(species,style,level) as ArrayMesh
		var proxy_mat := proxy.surface_get_material(0) as ShaderMaterial
		var tex := proxy_mat.get_shader_parameter("tufts") as Texture2D
		_check(tex and tex.get_size()==Vector2(1024,1024),"Missing scanned boughs "+path)
		var attrs := proxy.surface_get_arrays(0)
		var xy: PackedVector2Array = attrs[Mesh.ARRAY_TEX_UV2]
		var vtx: PackedVector3Array = attrs[Mesh.ARRAY_VERTEX]
		var branch_count := 0
		for k in xy.size():
			if xy[k].x==0. and vtx[k].y>.9 and Vector2(vtx[k].x,vtx[k].z).length()>.54:
				branch_count+=1
		_check(branch_count>=12,"Missing distant limb geometry "+path)
		_check(absf(bounds.end.y-proxy.get_aabb().end.y)<2.8,"Crown height changed "+path)
	print("%s verts=%d tris=%d/%d/%d height=%.2f m"%[path.get_file(),length,tris,middle,far,bounds.size.y])
