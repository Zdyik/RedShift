extends SceneTree
## Run after bake_taixu. Checks the assets actually mounted by Realm.
const Art = preload("res://worlds/jing/taixu.gd")
var failures:=0

func verify(ok: bool, msg: String) -> void:
	if not ok:
		failures+=1
		push_error(msg)

func _initialize() -> void:
	var realm:=preload("res://worlds/jing/realm.gd").new()
	var art:=realm.art
	var group:=Node3D.new()
	realm.add_child(group)
	var court:=realm.kit.make("court")
	group.add_child(court)
	art.mount(group,Art.GATE,Vector3(0,0,10))
	art.mount(group,Art.SPIRE,Vector3(0,0,-12))
	art.mount(group,Art.ARMILLARY,Vector3(0,20.7,-23))
	art.mount(group,Art.DIAL,Vector3.UP*.02)
	art.mists(group)
	var gate:=group.get_node("LotusGate") as MeshInstance3D
	var dial:=group.get_node("Compass") as MeshInstance3D
	var orb:=group.get_node("Armillary") as MeshInstance3D
	var spire:=group.get_node("Chimes") as MeshInstance3D
	verify(art.mat.get_shader_parameter("letter")!=null,"brush chart missing")
	verify(art.mat.get_shader_parameter("characters")==realm.rubbing.indices("太虚宫"),"wrong title")
	verify(court.material_override==realm.kit.mat,"paper shader missing")
	verify(dial.get_aabb().end.y+dial.position.y<.2,"raised threshold")
	verify(orb.position.z+orb.get_aabb().end.z<spire.position.z-5.,"ring crosses pagoda walls")
	var verts:=gate.mesh.surface_get_arrays(0)
	var p:PackedVector3Array=verts[Mesh.ARRAY_VERTEX]
	var tags:PackedByteArray=verts[Mesh.ARRAY_CUSTOM0]
	var tension:PackedVector2Array=verts[Mesh.ARRAY_TEX_UV2]
	var cloth:=[0,0]
	var free:=0
	var fixed:=0
	for i in p.size():
		verify(absf(p[i].x)>4. or p[i].y>4.,"gate blocks arrival")
		if roundi(tags[i*4+3]*32./255.)==4:
			cloth[int(p[i].x>0)]+=1
			if tension[i].x<.001:fixed+=1
			if tension[i].x>.99:free+=1
			verify(p[i].z>0.,"duplicate banner at rear")
	verify(cloth[0]>0 and cloth[0]==cloth[1] and free>0 and fixed>0,"two anchored banners")
	for item:MeshInstance3D in [gate,dial,orb,spire,court]:
		verify(item.mesh.get_surface_count()==1,"split surface")
		verify(item.mesh.surface_get_array_len(0)>0,"mesh missing")
	for period in [2,0,1,3]:
		art.set_period(period)
		var n:float=art.mat.get_shader_parameter("night")
		verify(n==art.cloud.get_shader_parameter("night"),"desynchronised lights")
		verify(is_equal_approx(n,[.0,.65,1.,.17][period]),"phase")
	realm.free()
	print("Taixu | ",failures," failures")
	quit(int(failures!=0))
