extends SceneTree
## Test the real 64-page upload policy without requiring framebuffer readback.
const Shingle=preload("res://worlds/brumere/shingle.gd")
var fails:=0

func expect(ok:bool,label:String)->void:
	if ok:print("PASS ",label)
	else:
		printerr("FAIL ",label)
		fails+=1

func _initialize()->void:
	var stones:=Shingle.new()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://worlds/brumere/moor.gdshader")
	stones.bind(mat)
	expect(stones.footprints.get_layers()==64,"fixed 64 layers")
	var surface:=PackedVector3Array()
	for y in 25:
		for x in 25:surface.append(Vector3(x*4.,-.52,y*4.))
	var bed:=Node3D.new()
	var tile:=Vector3i(-96,192,96)
	var wrapped:=tile+Vector3i(768,0,0)
	for k:Vector3i in [tile,wrapped,Vector3i(0,192,96),Vector3i(0,96,96)]:
		var pose:=Transform3D(Basis.IDENTITY,Vector3(18.,-.55,20.))
		stones.scatter(bed,k,surface,{"chips":{0:[pose]}})
	expect(stones._resident.is_empty() and stones._pages.size()==4,"no speculative writes")
	# The wider lens excludes the tiles 38 m away. Zoom promotes them.
	var world_eye:=Vector3(38.,1.,192.)
	var slot:=Shingle.slot(tile)
	stones.stream(world_eye,1.)
	expect(not stones._resident.has(slot) and stones._resident.size()==2,"wide lens page budget")
	stones.stream(world_eye,7.)
	expect(stones._resident.get(slot)==tile and stones._resident.size()==3,"narrow lens page promotion")
	var origin:=Vector3(512.,0.,-512.)
	stones.stream((world_eye-origin)+origin,7.)
	expect(stones._resident.get(slot)==tile,"same survey key after 512 m origin shift")
	stones.stream(world_eye+Vector3.RIGHT*768.,7.)
	expect(stones._resident.get(slot)==wrapped,"wrapped slot has new owner")
	stones.retire(tile)
	expect(stones._resident.get(slot)==wrapped,"older tile cannot clear newer owner")
	stones.retire(wrapped)
	expect(not stones._resident.has(slot),"eviction clears stale shadow")
	bed.free()
	print("BRUMERE GROUND ",fails," failures")
	quit(1 if fails else 0)
