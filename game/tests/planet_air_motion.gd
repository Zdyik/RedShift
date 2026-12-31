extends SceneTree
## godot --path game --headless -s res://tests/planet_air_motion.gd
## Validate attachment data on geometry actually submitted to each shader.
## Animated illumination and motion vectors require the Forward+ camera test.
const Vow = preload("res://worlds/jing/vow_tree.gd")
const Cliff = preload("res://worlds/jing/precipice.gd")
const Blade = preload("res://worlds/jing/trees/rain_blades.gd")
const Woodland = preload("res://worlds/brumere/woodland.gd")
const Crown = preload("res://worlds/brumere/canopy_detail.gd")
const SHADERS := [
	"jing/flora_photo","jing/flora","jing/trees/boughs","jing/trees/banyan_leaf",
	"jing/trees/rain_blades","jing/trees/rain_litter","jing/scan_leaf","jing/wilds_surface",
	"jing/groundcover","jing/rice","jing/street_photo","jing/settlement_street",
	"jing/quay_finish","jing/precipice_finish","jing/vow_tree","brumere/woodland",
	"brumere/understory","brumere/rushes","brumere/terminal_banner"
]
var failures := 0

func check(ok:bool, what:String) -> void:
	if ok: return
	if failures<12: printerr("FAIL ",what)
	failures+=1

func _pendants() -> void:
	for detailed in [false,true]:
		var tree := Vow.new()
		tree.photo=detailed
		tree.rng.seed=8212
		var f := tree.crown
		for j in 4:
			var a := Vector3(2.75-j*1.14,4.78+2.*j,-3.5)
			var first := f._pos.size()
			tree._wish(a,Basis(Vector3.UP,.77*j))
			var marker := Vector2(a.x+128.,a.z+128.)
			var drop := f._uv[first]
			var tail := false
			check(drop.x==a.y and drop.y<a.y,"invalid hanger length")
			for i in range(first,f._pos.size()):
				check(f._uv2[i]==marker and f._uv[i]==drop,"plaque, cord or fringe has a different hinge")
				tail=tail or f._pos[i].y<drop.y-.42
			check(tail,"missing secondary tassel")
		var data := f.mesh().surface_get_arrays(0)
		check(data[Mesh.ARRAY_TEX_UV2].size()==f._pos.size(),"missing hinge stream")

func _cloth() -> void:
	var cliff := Cliff.new()
	cliff._banner(Vector3(714,84,272),23.,4.2)
	var f := cliff._geo
	var top := 0
	var bottom := 0
	var across := {}
	for i in f._pos.size():
		if roundi(f._pay[i*4+3]*32./255.)!=cliff.SILK: continue
		var uv := f._uv[i]
		across[uv.x]=true
		if uv.y==0.:
			top+=1
			check(is_equal_approx(f._pos[i].y,106.57),"flag slips off its rail")
		if uv.y==1.: bottom+=1
	check(across.size()>=12 and top==across.size() and top==bottom,"missing cloth folds or hem")
	cliff.free()
	var sheet := PlaneMesh.new()
	sheet.orientation=PlaneMesh.FACE_Z
	var arrays := sheet.get_mesh_arrays()
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		if arrays[Mesh.ARRAY_VERTEX][i].y>0.:
			check(arrays[Mesh.ARRAY_TEX_UV][i].y==0.,"Brumere sheet edge must stay at the clips")

func _margins() -> void:
	var wood := Woodland.new()
	for form in 4:
		for curl in [true,false]:
			var first := wood.v.size()
			Crown._blade(wood,Vector3.UP,Vector3(.13,.06,.22),Color.WHITE,1.21+form,form,true,curl)
			check(wood.mode[first].y==0. and wood.mode[-1].y>.2,"leaf heel and tip weights")
			for i in range(first,wood.v.size(),2):
				check(wood.colour[i].a==0. and wood.colour[i+1].a==1.,"leaf margins")
				check(wood.mode[i]==wood.mode[i+1],"paired margins have mismatched parent sway")
	var plant := Blade.new()
	for form in 4:
		for tier in 3:
			var data := plant.mesh(form,0,tier).surface_get_arrays(0)
			var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
			var coords:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
			var rooted := false
			var tissue := false
			var keel := false
			for i in colors.size():
				var c := colors[i]
				if absf(c.a-.5)<.01 and c.b==0.: rooted=true
				if absf(c.a-.65)<.01: keel=true
				if c.a<.99 or absf(coords[i].x)>.001: continue
				var t := coords[i].y
				check(absf(c.b-(.17+.38*t*t))<.006,"midrib flex discontinuity")
				if t>.98: tissue=true
			var has_rib := tier==0 and (form==Blade.SHIELD or form==Blade.PLANTAIN)
			check(rooted and tissue and keel==has_rib,"broken stalk, tip or keel")

func _initialize() -> void:
	for name in SHADERS:
		var shader := load("res://worlds/"+name+".gdshader") as Shader
		check(shader!=null,"failed to load "+name)
		if shader: shader.get_shader_uniform_list()
	_pendants()
	_cloth()
	_margins()
	print("Planet wind: %d materials, 8 pendants, 2 banner types, 8 temperate blades, 12 monsoon meshes, %d failures" % [SHADERS.size(),failures])
	quit(1 if failures else 0)
