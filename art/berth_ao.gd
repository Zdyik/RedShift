extends SceneTree
## Rebuild after moving the service kit or reauthoring a clamp. From repo root:
##   g++ -std=c++17 -O3 -o raster art/berth_ao.cpp
##   godot --headless --path game --script ../art/berth_ao.gd -- <absolute path to raster>
##   For the flight deck, omit --headless and append cockpit after the executable.
##   The null renderer does not retain MultiMesh instance transforms.
## No compiler, collision queries, readbacks or CPU-side atlas assembly in play.
const Dressing = preload("res://scripts/bay_dressing.gd")
const Refit = preload("res://scripts/kestrel_refit.gd")
const W := 1024
const H := 2048
var stream: FileAccess

# The bounds and tile addresses are paired with relay_berth.gdshaderinc.
func tile(pixels: Rect2i, bounds: Rect2, radius: float, faces: PackedVector3Array):
	assert(faces.size() > 0)
	for i in [pixels.position.x,pixels.position.y,pixels.size.x,pixels.size.y]: stream.store_32(i)
	for x in [bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y,radius]: stream.store_float(x)
	stream.store_32(faces.size())
	stream.store_buffer(faces.to_byte_array())

func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not FileAccess.file_exists(args[0]):
		printerr("Pass the raster executable path after --")
		quit(1)
		return
	var input := args[0]+".geometry"
	var output := args[0]+".r8"
	stream = FileAccess.open(input,FileAccess.WRITE)
	stream.store_32(W)
	stream.store_32(H)
	var cabin := args.size()>1 and args[1]=="cockpit"
	if cabin and DisplayServer.get_name()=="headless":
		printerr("Cockpit needs the real renderer for MultiMesh transforms")
		quit(1)
		return
	if cabin: console()
	else: hangar()
	stream.close()
	var status := OS.execute(args[0],[input,output])
	if status!=0:
		printerr("Receiver bake failed ",status)
		quit(1)
		return
	var data := FileAccess.get_file_as_bytes(output)
	assert(data.size()==W*H)
	var img := Image.create_from_data(W,H,false,Image.FORMAT_R8,data)
	img.generate_mipmaps()
	var path := "res://assets/models/helm_ao.res" if cabin else "res://assets/models/berth_ao.res"
	var result := ResourceSaver.save(ImageTexture.create_from_image(img),path,ResourceSaver.FLAG_COMPRESS)
	print(path," visibility ",W," x ",H," ",error_string(result))
	quit(0 if result==OK else 1)

func hangar():
	var hall := Node3D.new()
	Dressing.berth(hall,Vector3.ZERO)
	var kit := PackedVector3Array()
	for item in hall.get_node("Berth3").get_children():
		var part := item as MeshInstance3D
		if part and part.name != &"Labels":
			kit.append_array(part.transform * part.mesh.get_faces())
	hall.free()
	# One unbroken projection per cluster. Include the ladder treads,
	# power cable, wheel struts and any overlapping freight just once.
	tile(Rect2i(0,0,1024,960), Rect2(4,30,16,20), 3.4, kit)
	tile(Rect2i(0,960,1024,576), Rect2(5,13,12,11), 3.6, kit)
	var parts := Refit.parts(false)
	for i in 4:
		var name: String = ["Shoe","Heel","ClampJaw","ClampBase"][i]
		var origin: Vector3 = [Vector3(0,3.4,0),Vector3(0,3.1,0),Vector3(-.63,0,0),Vector3.ZERO][i]
		var extent: float = [5.,5.,4.,7.][i]
		var xf := Transform3D(Basis.IDENTITY,origin)
		tile(Rect2i(256*i,1536,256,256),Rect2(-extent*.5,-extent*.5,extent,extent),extent*.46,xf * parts[name].get_faces())
	for i in 2:
		tile(Rect2i(i*256,1792,256,256),Rect2(-5.6+8.*i,9.4,3.2,4.8),.8,kit)
	var hall_station := Station.new()
	tile(Rect2i(512,1792,512,256),Rect2(-4,-4,8,8),3.2,hall_station._tug_shell().get_faces())
	hall_station.free()

# Local to the cockpit. No window, animated handle, HUD, light card or
# exterior surface can become a permanent mark on an instrument.
func local_pose(node:Node3D, pit:Cockpit) -> Transform3D:
	var pose := Transform3D.IDENTITY
	while node != pit:
		pose = node.transform * pose
		node = node.get_parent() as Node3D
	return pose

func console():
	Ui.init()
	var pit := Cockpit.new()
	pit.with_frame = false
	pit.build(Ui.body)
	var fixed := []
	for child in pit.find_children("*","GeometryInstance3D",true,false):
		if child is not MeshInstance3D and child is not MultiMeshInstance3D: continue
		if child.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
		if pit.stick.is_ancestor_of(child) or pit.throttle_lever.is_ancestor_of(child) or pit.dial_pointer.is_ancestor_of(child): continue
		if pit.projections.is_ancestor_of(child): continue
		var frame := local_pose(child,pit)
		if child is MeshInstance3D:
			if child.mesh and not child.mesh is QuadMesh:
				fixed.append([child,frame,child.mesh])
		else:
			var multi:MultiMesh = child.multimesh
			for i in multi.instance_count:
				fixed.append([child,frame*multi.get_instance_transform(i),multi.mesh])
	for slot in Cockpit.CONTACT_TILES:
		var plate := pit.find_child(slot,true,false) as MeshInstance3D
		var base := plate.get_aabb().end
		var on_dial:bool = slot=="SelectorSeat"
		var normal := Vector3.UP if on_dial else Vector3.BACK
		var align := Basis.IDENTITY if on_dial else Basis(Vector3.RIGHT,Vector3.BACK,Vector3.UP)
		var transform := Transform3D(align,Vector3.DOWN*(base.dot(normal)+.000045))*local_pose(plate,pit).affine_inverse()
		var chart := Cockpit.contact_bounds(plate)
		var field := AABB(Vector3(chart.position.x,0.,chart.position.y),Vector3(chart.size.x,.041,chart.size.y)).grow(.041)
		var triangles := PackedVector3Array()
		for piece in fixed:
			if piece[0]==plate: continue
			# Only this module and the shared key and fastener batches.
			# Restricting the assembly also avoids projecting a mirrored
			# copy of the neighbouring pod into its shared UV chart.
			if piece[0] is MeshInstance3D and piece[0].get_parent()!=plate.get_parent(): continue
			var to_surface:Transform3D = transform * piece[1]
			var mesh:Mesh = piece[2]
			var bounds := to_surface * mesh.get_aabb()
			if bounds.end.y<0. or not field.intersects(bounds): continue
			triangles.append_array(to_surface*mesh.get_faces())
		print(slot,"  ",chart,"  ",triangles.size()/3," faces")
		tile(Cockpit.CONTACT_TILES[slot],chart,.041,triangles)
	pit.free()
