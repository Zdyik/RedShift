extends SceneTree
# Pack a 4x4x4 grid of 64x80x64 scalar fields. No mip levels across tile borders.
func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		push_error("The 3D texture packer needs a graphics device to serialize volume slices.")
		quit(1)
		return
	var bytes:=FileAccess.get_file_as_bytes("res://../qa/fire_heat.bin")
	if bytes.size()!=256*320*256:
		quit(1)
		return
	var layers:Array[Image]=[]
	var energy:=PackedFloat32Array()
	energy.resize(64)
	var heights:=PackedInt32Array()
	heights.resize(80)
	for z in 256:
		var layer:=bytes.slice(z*81920,(z+1)*81920)
		layers.append(Image.create_from_data(256,320,false,Image.FORMAT_R8,layer))
		for y in 320:
			for x in 256:
				var q:=layer[y*256+x]
				if q>48:
					heights[y%80]+=1
					energy[x/64+y/80*4+z/64*16]+=minf(1.,(q-48)/45.)*minf(1.,(255.-q)/89.)
	var mean:=0.
	for e in energy:mean+=e/64.
	if mean<=0.:
		quit(1)
		return
	for i in 64:energy[i]/=mean
	print(heights)
	print(energy)
	var volume:=ImageTexture3D.new()
	if volume.create(Image.FORMAT_R8,256,320,256,false,layers)!=OK:
		quit(1)
		return
	volume.set_meta("flux",energy)
	quit(ResourceSaver.save(volume,"res://assets/fire/hearth.res",ResourceSaver.FLAG_COMPRESS))
