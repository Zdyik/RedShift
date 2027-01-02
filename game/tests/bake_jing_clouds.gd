extends SceneTree
# The neighbouring Z slice lives in green. A pair of filtered channels
# gives a seamless tri-linear 256^3 field with one texture lookup.
func _initialize()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=27071
	var image:=Image.create(256,256,false,Image.FORMAT_RG8)
	var values:=PackedByteArray()
	values.resize(65536)
	for i in 65536:values[i]=rng.randi()&255
	for y in 256:
		for x in 256:
			image.set_pixel(x,y,Color8(values[y*256+x],values[((y+17)&255)*256+((x+37)&255)],0))
	quit(ResourceSaver.save(image,"res://worlds/jing/materials/mountain_vapour.res",ResourceSaver.FLAG_COMPRESS))
