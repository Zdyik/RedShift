extends SceneTree
## Offline checks. The optional preview is a contact sheet of the actual
## rendered cameras. It is not used by the game or by the pixel detector.
const Inscriptions = preload("res://worlds/jing/inscription.gd")
const Architecture = preload("res://worlds/jing/architecture.gd")
const Street = preload("res://worlds/jing/street_photo.gd")
const Kites = preload("res://worlds/jing/skylife_models.gd")
const ROOT := "res://worlds/jing/materials/artisan/"
var faults := 0
var sources := {}

func _check(ok: bool, why: String) -> void:
	if ok: return
	printerr("FAIL ",why)
	faults += 1

func _sheet(mat: ShaderMaterial, key: String) -> void:
	var tex := mat.get_shader_parameter(key) as Texture2D
	_check(tex!=null,"missing "+key)
	if tex==null: return
	_check(tex.resource_path.begins_with(ROOT),"path "+key)
	_check(tex.get_width()>=1024 and tex.get_height()>=700,"texture resolution "+key)
	sources[tex.resource_path] = true

func _initialize() -> void:
	var painter := Inscriptions.new()
	var parent := Node3D.new()
	for i in Inscriptions.SHEETS.size():
		var grid: Vector2i = Inscriptions.GRIDS[i]
		for j in grid.x*grid.y:
			var board := painter.fit(parent,Transform3D.IDENTITY,Vector2.ONE,i,j,44.)
			_sheet(board.mesh.material,"sheet")
			var cell: Vector4 = board.get_instance_shader_parameter("cell")
			_check(cell.x>=0. and cell.y>=0. and cell.x+cell.z<=1.001 and cell.y+cell.w<=1.001,"board UV")
	parent.free()
	# Duplicate proposals either side of a stream boundary must resolve
	# identically on each visit and never reuse a nearby free alternative.
	var old := []
	for visit in 2:
		var blocks := {}
		var run := []
		for i in 16:
			var name_id := Inscriptions.choose(blocks,Vector3(43.+i*12.,0.,-1.),2)
			_check(not name_id in run.slice(maxi(0,i-2)),"duplicate neighbouring names")
			run.append(name_id)
		if visit: _check(run==old,"board assignment changed on reload")
		old = run
	var walls := Architecture.new()
	walls.set_photo(true)
	for key in ["art_paper","art_beams","art_panels","art_lamps"]:
		_sheet(walls._material,key)
	for harbour in [true,false]:
		var mat := ShaderMaterial.new()
		Street.configure(mat,harbour)
		for key in ["tea","lamps","porcelain","silk","valance","canopy","labels","scales","cakes"]:
			_sheet(mat,"art_"+key)
		if harbour:
			_sheet(mat,"art_harvest")
			_sheet(mat,"art_rush")
	var kites := Kites.new()
	_sheet(kites._material,"kite_paper")
	_sheet(kites._material,"bird_face")
	for kind in ["dragon","swallow"]:
		var mesh := kites.mesh(kind)
		var arrays := mesh.surface_get_arrays(0)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var seen := {}
		for i in colors.size():
			var id := roundi(colors[i].a*255.)
			if id<6: continue
			seen[id] = true
			_check(uv[i].is_equal_approx(uv[i].clamp(Vector2.ZERO,Vector2.ONE)),"out of bounds "+kind)
		_check(seen.has(6) and seen.has(7 if kind=="dragon" else 8),kind+" face and wings")
	_check(sources.size()==21,"expected 21 distinct PNG resources")
	print("Jinglan artisan textures ",sources.size(),", plaques 37")
	if "preview" in OS.get_cmdline_user_args(): _preview()
	print("Jinglan artisan checks: ",faults," failures")
	quit(1 if faults else 0)

func _preview() -> void:
	var dir := ProjectSettings.globalize_path("res://../qa/evidence/")
	var shots := ["tea_table","entrance","tiled_eave"]
	var frame := Image.create(1286,366*shots.size()-6,false,Image.FORMAT_RGB8)
	frame.fill(Color("152025"))
	for i in shots.size():
		for j in 2:
			var path: String = dir+"jing_photo/"+shots[i]+["_v6.png","_photo.png"][j]
			var shot := Image.load_from_file(path)
			_check(shot!=null and shot.get_size()==Vector2i(1600,900),path)
			if not shot: return
			shot.convert(Image.FORMAT_RGB8)
			shot.resize(640,360,Image.INTERPOLATE_LANCZOS)
			frame.blit_rect(shot,Rect2i(0,0,640,360),Vector2i(j*646,i*366))
	_check(frame.save_png(dir+"jing_audit/preview.png")==OK,"preview")
