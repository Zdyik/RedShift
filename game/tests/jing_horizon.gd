extends SceneTree
## Verify the geometry uploaded to Godot (including its per-LOD index
## buffers). Keep the original physics/district boundary tests separate.
const Architecture = preload("res://worlds/jing/architecture.gd")
const Bridge = preload("res://worlds/jing/bridge.gd")
const District = preload("res://worlds/jing/districts.gd")
class Perch extends Node3D:
	var photo := true
	var atlas := preload("res://worlds/jing/atlas.gd").new()
	var offset := Vector2.ZERO

class Migration extends "res://worlds/jing/skylife.gd":
	var samples := {}
	func _pose(i: int,at: Vector2,h: float,dir: Vector3,roll: float,size: float,phase: float) -> void:
		samples[i]=Vector4(at.x,at.y,h,phase)
		super._pose(i,at,h,dir,roll,size,phase)

var failures := 0
var bytes := 0
var sets := 0

func check(ok: bool, issue: String) -> void:
	if not ok:
		printerr("FAIL ",issue)
		failures += 1

func profile(source: ArrayMesh, label: String, minimum: int) -> void:
	check(source.get_surface_count()==1,label+" draw count")
	if source.get_surface_count()!=1:return
	var surface: Dictionary = source.get("_surfaces")[0]
	var points: PackedVector3Array = source.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var lods: Array = surface.get("lods",[])
	check(lods.size()>=minimum*2,label+" missing index levels")
	var near: PackedInt32Array = source.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var report := PackedInt32Array([near.size()/3])
	var count := near.size()
	var extent := source.get_aabb()
	var previous := 0.
	for key in ["vertex_data","attribute_data","index_data"]:
		bytes += surface.get(key,PackedByteArray()).size()
	for i in range(0,lods.size(),2):
		sets += 1
		var error: float = lods[i]
		check(error>previous,label+" unordered errors")
		previous=error
		var serial: PackedByteArray = lods[i+1]
		bytes += serial.size()
		var step := 2 if points.size()<=65536 else 4
		var n := serial.size()/step
		check(n>0 and n%3==0 and n<count,label+" non-decreasing tiers")
		count=n
		report.append(n/3)
		var bounds := AABB(points[serial.decode_u16(0) if step==2 else serial.decode_u32(0)],Vector3.ZERO)
		var collapsed := 0
		for j in range(0,serial.size(),step*3):
			var a := serial.decode_u16(j) if step==2 else serial.decode_u32(j)
			var b := serial.decode_u16(j+step) if step==2 else serial.decode_u32(j+step)
			var c := serial.decode_u16(j+step*2) if step==2 else serial.decode_u32(j+step*2)
			if maxi(a,maxi(b,c))>=points.size():
				check(false,label+" invalid vertex")
				return
			if (points[b]-points[a]).cross(points[c]-points[a]).length_squared()<1.e-16:
				collapsed += 1
			bounds=bounds.expand(points[a]).expand(points[b]).expand(points[c])
		check(collapsed==0,label+" collapsed faces")
		check(extent.end.y-bounds.end.y<.36,label+" lost crown height "+str(extent.end.y-bounds.end.y))
		for axis in [0,2]:
			var loss := maxf(extent.end[axis]-bounds.end[axis],bounds.position[axis]-extent.position[axis])
			check(loss<.52,label+" lost projection on axis "+str(axis)+" by "+str(loss))
	if label.ends_with("0"): print(label," triangles ",report)

func birds() -> void:
	var perch := Perch.new()
	var sky := Migration.new()
	perch.add_child(sky)
	sky.setup(perch)
	var batches := {}
	for i in sky._birds.size():
		var batch := sky._birds[i]
		if not batches.has(batch): batches[batch] = []
		check(batch.use_custom_data and sky._slots[i]<batch.instance_count and sky._slots[i] not in batches[batch],"flight slot")
		batches[batch].append(sky._slots[i])
	check(batches.size()==3 and sky._birds.size()==31,"flight batches")
	for j in 2: sky._distant(j,Vector2.ZERO)
	var prior := sky.samples.duplicate()
	check(prior.size()==14,"missing migration")
	perch.offset = Vector2(512.,0.)
	for j in 2: sky._distant(j,Vector2.ZERO)
	check(sky.samples==prior,"origin affected atlas tracks")
	sky._time += .016
	for j in 2: sky._distant(j,Vector2.ZERO)
	for i in prior:
		var a:Vector4=prior[i]
		var b:Vector4=sky.samples[i]
		check(a.w!=b.w and a.distance_to(b)<1.,"discontinuous movement")
	print("SKY ",batches.size()," batches, ",sky._birds.size()," slots, ",prior.size()," distant tracks")
	perch.free()

func _initialize() -> void:
	check(District.SIGHT>2000. and District.RELEASE-District.SIGHT>District.SIZE,"unsafe residency margin")
	var builder:=Architecture.new()
	builder.set_photo(true)
	for kind in ["gate","house","shop","pavilion","arch","hall","wall","tower","pagoda"]:
		for style in (9 if kind in ["house","shop"] else 3):
			var prototype:=builder.projected(kind,style)
			check(prototype==builder.projected(kind,style,2),kind+" tied to district")
			profile(prototype,kind+str(style),2 if kind=="wall" else 3)
	print("TOWN ",builder._screen.size()," prototypes ",sets," index sets ",bytes," bytes")
	check(builder._screen.size()==39 and builder._cache.is_empty(),"prototype lifetime")
	var bridge := Bridge.new()
	bridge.build(0,true)
	profile(bridge.get_child(0).mesh,"bridge0",2)
	bridge.free()
	birds()
	print("JING HORIZON ", failures, " failures")
	quit(1 if failures else 0)
