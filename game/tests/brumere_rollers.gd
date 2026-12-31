extends SceneTree
## Headless topology check for both ends of the pressure lobes.
const Surf=preload("res://worlds/brumere/surf.gd")

func manifold(mesh:ArrayMesh,first:int,count:int) -> bool:
	var arrays:=mesh.surface_get_arrays(0)
	var tags:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var edges:={}
	var ends:={}
	for i in tags.size():
		if tags[i].y>=0.: continue
		var arm:=-int(tags[i].y)
		if arm<first or arm>=first+count: return false
		if uv[i].y==0. or uv[i].y==1.:
			var key:=Vector2i(arm,int(uv[i].y))
			if ends.has(key): return false
			ends[key]=i
	if ends.size()!=2*count: return false
	for i in range(0,indices.size(),3):
		var tag:=tags[indices[i]]
		if tag.y>=0.: continue
		for j in 3:
			var a:=indices[i+j]
			var b:=indices[i+(j+1)%3]
			var edge:=Vector2i(a,b)
			if a==b or tags[b]!=tag or edges.has(edge): return false
			edges[edge]=true
	for edge:Vector2i in edges:
		if not edges.has(Vector2i(edge.y,edge.x)): return false
	return not edges.is_empty()

func _initialize() -> void:
	for fine in [false,true]:
		var surf:=Surf.new()
		surf.build(fine,Vector2(-.4,-.64))
		var valid:=manifold(surf.multimesh.mesh,1,Surf.ROLLERS)
		if fine:
			valid=valid and manifold(surf._close_spray.mesh,Surf.ROLLERS+1,Surf.FORKS)
		else:
			valid=valid and surf._close_spray==null
		surf.free()
		if not valid:
			printerr("FAIL Unclosed pressure front, fine ",fine)
			quit(1)
			return
		print("PASS Closed oriented pressure fronts with two unique caps per arm, fine ",fine)
	quit()
