extends SceneTree
## godot --headless --path game --script res://tests/face_clearance.gd
## Sample the generated geometry. A screenshot can miss a depth tie when one
## surface wins that pixel consistently for a particular camera or GPU.
const Forge = preload("res://scripts/relay_forge.gd")
const District = preload("res://scripts/relay_district.gd")
const Jing = preload("res://worlds/jing/architecture.gd")
const Terminal = preload("res://worlds/brumere/terminal.gd")
const Batch = preload("res://worlds/brumere/batch.gd")
const Tower = preload("res://scripts/vesper/architecture.gd")
var faults := 0
var checks := 0

func _check(ok: bool, what: String) -> void:
	checks += 1
	if ok: return
	faults += 1
	printerr("FAIL ",what)

func _initialize() -> void:
	_market()
	_settlement()
	_platform()
	_skyline()
	if checks!=44:
		printerr("Not all geometry probes ran")
		faults += 1
	print("FACE CLEARANCE ", checks, " checks, ", faults, " failures")
	quit(1 if faults else 0)

# Sample off the triangle diagonals. Only count faces in the requested
# plane, so a second surface with genuine relief does not trip the test.
func _layers(f: Forge, axis: int, at: Vector3) -> int:
	var layers := 0
	for i in range(0,f._idx.size(),3):
		var a := f._pos[f._idx[i]]-at
		var b := f._pos[f._idx[i+1]]-at
		var c := f._pos[f._idx[i+2]]-at
		if maxf(absf(a[axis]),maxf(absf(b[axis]),absf(c[axis])))>.00002: continue
		var u := a.cross(b)[axis]
		var v := b.cross(c)[axis]
		var w := c.cross(a)[axis]
		if (u>0. and v>0. and w>0.) or (u<0. and v<0. and w<0.): layers += 1
	return layers

func _market() -> void:
	var f := Forge.new()
	District.blade_sign(f,District.NOODLE,Vector3.ZERO,Vector2(2.75,1.38))
	_check(_layers(f,1,Vector3(.031,.76,.413))==1,"one top return on M2 blade")
	for side: float in [-1.,1.]:
		_check(_layers(f,0,Vector3(.077*side,.176,.4))==1,"retained diffuser %s"%side)
	f = Forge.new()
	var pose := District.new()._roof_frame(f,Transform3D.IDENTITY,10.,0.)
	for x: float in [-1.,1.]:
		for y: float in [-1.,1.]:
			var point := pose*Vector3(x*5.092,y*2.562,.055)
			_check(_layers(f,2,point)==1,"billboard corner %s"%point)

# The Jing builder emits four vertices per face. Compare only rectangles
# sharing a vertical plane and winding. Exclude the back of a closed joint.
func _ties(mesh: Mesh) -> int:
	var data := mesh.surface_get_arrays(0)
	var pts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var planes := {}
	var ties := 0
	for i in range(0,pts.size()-3,4):
		var a := pts[i]
		var b := pts[i+1]
		var c := pts[i+2]
		var d := pts[i+3]
		var cross := (c-a).cross(d-b)
		var axis := cross.abs().max_axis_index()
		if axis==1: continue
		var lo := a.min(b).min(c).min(d)
		var hi := a.max(b).max(c).max(d)
		if hi[axis]-lo[axis]>.00002: continue
		var rect := Rect2(Vector2(lo[2-axis],lo.y),Vector2(hi[2-axis]-lo[2-axis],hi.y-lo.y))
		if rect.get_area()<.002 or absf(absf(cross[axis])*.5-rect.get_area())>.0001: continue
		var key := Vector2i((axis+1)*signi(roundi(cross[axis]*1000.)),roundi(lo[axis]*10000.))
		var mat := roundi(colors[i].a*255.)%32
		if not planes.has(key): planes[key]=[]
		for face: Array in planes[key]:
			# Overlaid plaster courses have distinct UV origins even with one paint.
			if mat==face[0] and mat!=Jing.PLASTER: continue
			var shared := rect.intersection(face[1])
			if shared.get_area()>.002 and minf(shared.size.x,shared.size.y)>.0002: ties += 1
		planes[key].append([mat,rect])
	return ties

func _settlement() -> void:
	for photo in [false,true]:
		var buildings := Jing.new()
		buildings.set_photo(photo)
		for kind in ["shop","house","hall","pagoda","gate","tower","wall"]:
			for lod in [0,1]:
				var mesh := buildings.mesh(kind,1,lod)
				var count := _ties(mesh)
				_check(count==0,"%s photo %s LOD %d has %d overlapping faces"%[kind,photo,lod,count])
		if photo:
			for kind in ["shop","house"]:
				_check(_ties(buildings.mesh(kind,3,0))==0,"gable return "+kind)

func _platform() -> void:
	var t := Terminal.new()
	var b := Batch.new(Batch.make_palette())
	t.b = b
	t._passenger_services()
	var boxes: PackedFloat32Array = b.buffers["box"]
	var straps := 0
	var ties := 0
	var uprights := 0
	# Instance stream contains a 3x4 transform followed by colour and finish.
	for i in range(0,boxes.size(),20):
		var w := boxes[i]
		var top := boxes[i+7]+.5*boxes[i+5]
		if is_equal_approx(w,.038) and is_equal_approx(boxes[i+10],.049):
			uprights += 1
			if top>5.8311: ties += 1
		if is_equal_approx(w,.84) and is_equal_approx(boxes[i+10],.048):
			straps += 1
			if top<=.923: ties += 1
		if is_equal_approx(w,.063) and is_equal_approx(boxes[i+10],.767):
			straps += 1
			if top<=1.473: ties += 1
	_check(straps==40 and uprights==16 and ties==0,
		"platform straps %d, poster uprights %d, depth ties %d"%[straps,uprights,ties])
	b.root.free()

class DrumProbe:
	var tops := {}
	var bottoms := {}
	var panels := 0
	func box(p: Vector3,s: Vector3,_color,_material,_yaw := 0.) -> void:
		if s.z<8.: return
		panels += 1
		tops[roundi((p.y+s.y*.5)*1000.)] = true
		bottoms[roundi((p.y-s.y*.5)*1000.)] = true
	func beam(_a,_b,_w,_h,_color,_material) -> void:
		pass

func _skyline() -> void:
	var tower := Tower.new()
	for lod in 3:
		var probe := DrumProbe.new()
		tower._rotunda(probe,Vector3.ZERO,21.,17.,30,Color.WHITE,lod,true)
		_check(probe.panels>=18 and probe.tops.size()==probe.panels,"Vesper caps LOD %d"%lod)
		_check(probe.bottoms.size()==probe.panels,"Vesper soffits LOD %d"%lod)
