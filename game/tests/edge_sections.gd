extends SceneTree
## Export the actual high-detail mesh prototypes for side-lit profile checks.
## No world, GPU, additional game window or rendering driver is required.
const Panels=preload("res://scripts/vesper/window_profiles.gd")
const Bay=preload("res://worlds/brumere/bay_relief.gd")
const Jing=preload("res://worlds/jing/architecture.gd")
const Platform=preload("res://scripts/relay_platform_kit.gd")
const Forge=preload("res://scripts/relay_forge.gd")
var directory:String
var invalid:=0

func capture(key:String,mesh:Mesh,scale:=Vector3.ONE):
	if not mesh or mesh.get_surface_count()!=1:
		push_error("Missing or unbatched prototype "+key)
		invalid+=1
		return
	var a:=mesh.surface_get_arrays(0)
	var xyz:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	for j in xyz.size():
		xyz[j]*=scale
		normals[j]=(normals[j]/scale).normalized()
		if not xyz[j].is_finite() or not normals[j].is_finite():invalid+=1
	var out:=FileAccess.open(directory+key+".meshbin",FileAccess.WRITE)
	if not out:
		invalid+=1
		return
	out.store_32(xyz.size())
	out.store_32(idx.size())
	out.store_buffer(xyz.to_byte_array())
	out.store_buffer(normals.to_byte_array())
	out.store_buffer(idx.to_byte_array())
	out.close()
	print(key," ",xyz.size()," vertices ",idx.size()/3," triangles")

func station():
	var bay:=preload("res://scripts/relay_housefronts.gd").new()
	for kit in 6:
		bay.f=Forge.new()
		bay.details=Forge.new()
		bay.district=1
		bay.coast=bay.Q.TONES[1]
		bay.light=bay.Q.LIGHT[1].lerp(bay.CREAM,.47)
		bay.warm=Color("bea079").lerp(bay.coast,.22)
		bay._bay(kit,false)
		capture("arcade"+str(kit),bay.f.mesh())
		capture("arcade_trim"+str(kit),bay.details.mesh())
	var host:=Node3D.new()
	preload("res://scripts/kestrel_interior.gd").new()._passage(host)
	capture("rib",host.get_node("PressureRibs").multimesh.mesh)
	capture("passage",host.get_node("Deck02ServiceWalls").mesh)
	capture("liner",host.get_node("Deck02Liners").mesh)
	host.free()
	var room:=preload("res://scripts/relay_suite.gd").new()
	room.furnish(0,6)
	capture("office",room.shell.mesh())
	var counter:=Forge.new()
	preload("res://scripts/relay_last_orders.gd").new()._counter_lip(counter)
	capture("counter",counter.mesh())

func _initialize():
	var tag:="before" if "before" in OS.get_cmdline_user_args() else "after"
	directory=ProjectSettings.globalize_path("res://../qa/evidence/relief2/"+tag+"/")
	DirAccess.make_dir_recursive_absolute(directory)
	station()
	if "station" in OS.get_cmdline_user_args():
		quit(int(invalid>0))
		return
	var jing:=Jing.new()
	jing.set_photo(true)
	for key in ["shop","house","pagoda","hall"]:
		capture(key,jing.mesh(key,0,0))
	for kit in 7:capture("tower"+str(kit),Panels._die(kit),Vector3(5.25,4.,1.))
	for kit in 4:capture("stone"+str(kit),Bay._die(kit),Vector3(4.7,1.,1.))
	if tag=="after":
		for radius in [.68,.94,1.18]:
			capture("oriel"+str(roundi(radius*100.)),Bay.oriel(radius))
	var f:=Forge.new()
	Platform.bench(f,Vector3.ZERO,3.6,.61,.54,true)
	capture("platform",f.mesh())
	print("EDGE SECTIONS ",tag," failures ",invalid)
	quit(int(invalid>0))
