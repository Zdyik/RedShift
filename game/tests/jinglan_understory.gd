extends SceneTree
## Paired ablation on one terrain: identical seeds and populations, with
## and without the colonies rooted around measured adult-tree positions.
const Atlas = preload("res://worlds/jing/atlas.gd")
const Terrain = preload("res://worlds/jing/terrain.gd")
const Districts = preload("res://worlds/jing/districts.gd")
const Plants = preload("res://worlds/jing/wilds_plants.gd")
const AREA := Rect2(0,832,192,128)
const RADIUS := 2.5
# Godot's headless dummy backend discards MultiMesh buffers. Keep a
# reference to the source transforms for CI, and check the uploaded
# buffers as well when run on a rendering device.
class Survey:
	extends "res://worlds/jing/wilds.gd"
	var source := {}
	func _add(batches: Dictionary,item: int,t: Transform3D,tint: Color) -> void:
		super._add(batches,item,t,tint)
		source = batches

var survey := Survey.new()
var errors := 0
var land := Terrain.new()
var atlas := Atlas.new()
var district := Districts.new()
var centres := PackedVector2Array()
var paired := [PackedVector2Array(),PackedVector2Array()]
var by_kind := {Plants.BRUSH:0, Plants.BRAKE:0, Plants.HERBS:0}
var max_error := 0.

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool,what: String) -> void:
	if ok: return
	if errors<8: printerr("FAIL ",what)
	errors += 1

func _run() -> void:
	atlas.photo = true
	land.setup(atlas)
	root.add_child(land)
	district.atlas = atlas
	district.ground = land
	root.add_child(district)
	# Build a guard ring as well, including the soil beneath offshoots
	# owned by a trunk on the opposite side of a district boundary.
	for y in range(12,16):
		for x in range(-1,4):
			land._build(Vector3i(x*64,y*64,64))
	var hosts := {}
	for y in range(13,15):
		for x in range(3):
			var key := Vector2i(x,y)
			var start := Vector2(key*64)
			var families := {}
			district._scatter(key,start,0,families,null)
			hosts[key] = families
			for family: Array in families.values():
				if family[0] not in ["pine","maple","willow","blossom","jl_tree","hackberry","juniper","dawn_redwood"]: continue
				for t: Transform3D in family[2]:
					var p := start+Vector2(t.origin.x,t.origin.z)
					# Each retained disk has one owner tile plus a margin
					# larger than the maximum reach of a flower colony.
					if AREA.grow(-16.).has_point(p): centres.append(p)
	for key: Vector2i in hosts:
		_measure(key,{},0)
		var records := _measure(key,hosts[key],1)
		land.rebase(land.offset+Vector2(512.,-512.))
		var restored := _measure(key,hosts[key],2)
		_check(records.size()==restored.size(),"batch count changed after rebase")
		for id in records:
			_check(restored.has(id) and records[id]==restored[id],"rebase drift "+str(key)+" "+id)
	# Window centres come from the live scatter. A root can belong to two
	# overlapping windows, once each. This is an average per tree, never a
	# claim about all vegetation, the whole map or the previous build.
	var area := centres.size()*PI*RADIUS*RADIUS
	var counts := [0,0]
	for p in centres:
		for version in 2:
			for q in paired[version]:
				if q.distance_squared_to(p)<=RADIUS*RADIUS: counts[version]+=1
	_check(centres.size()>0 and counts[0]>0 and counts[1]>counts[0],"tree-window density did not increase")
	for species in by_kind:
		_check(by_kind[species]>0,"missing species "+str(species))
	print("Tree windows ",centres.size()," radius ",RADIUS," m. Root counts control / enabled ",counts)
	print("Mean wild plant clumps per square metre control / enabled %.4f / %.4f"%
			[counts[0]/maxf(area,1.),counts[1]/maxf(area,1.)])
	print("Six owner tiles, brush / bracken / herbs ",by_kind,". Max soil anchor error ",max_error," m")
	district.free()
	land.free()
	print("Understory checks: ",errors," failures")
	quit(1 if errors else 0)

func _measure(key: Vector2i,trees: Dictionary,version: int) -> Dictionary:
	var start := Vector2(key*64)
	var tile := Node3D.new()
	var meshes := {}
	survey.source = {}
	survey.populate(key,start,0,tile,atlas,land,trees)
	var gpu := DisplayServer.get_name()!="headless"
	for layer: MultiMeshInstance3D in tile.get_children():
		var kind := int(String(layer.name).trim_prefix("Wild_"))
		var mm := layer.multimesh
		if kind in [Plants.SHINGLE,Plants.LOTUS,Plants.PADS,Plants.REEDS,Plants.MOONCAP]: continue
		var source: Array = survey.source[kind][0]
		_check(source.size()==mm.instance_count,"batch size mismatch")
		if by_kind.has(kind):
			meshes[String(layer.name)] = survey.source[kind]
			if version==1: by_kind[kind] += mm.instance_count
			if gpu: _check(mm.buffer.size()==mm.instance_count*16,"invalid instancing stream")
			_check(layer.visibility_range_end>=Plants.COLONY_REACH[kind]+51.,"early culling")
			var mat := mm.mesh.surface_get_material(0) as ShaderMaterial
			_check(mat!=null and mat.get_shader_parameter("colony_reach")==Plants.COLONY_REACH[kind],"fade mismatch")
		if version==2: continue
		for i in mm.instance_count:
			var t: Transform3D = source[i]
			if gpu: _check(t.is_equal_approx(mm.get_instance_transform(i)),"incorrect GPU transform")
			var p := start+Vector2(t.origin.x,t.origin.z)
			paired[version].append(p)
			if version!=1 or not by_kind.has(kind): continue
			var y := land.height(p)-t.origin.y
			var gap := minf(absf(y-.014),absf(y-.019))
			max_error = maxf(max_error,gap)
			_check(gap<.002 and t.basis.determinant()>0.,"floating plant at "+str(p))
			_check(atlas.road_distance(p)>=4.54,"tree colony on a road "+str(p))
	tile.free()
	return meshes
