extends SceneTree
## Offline only. Rebuild with --headless --path game -s res://worlds/jing/bake_foam.gd
## One seamless tile stores independent lattice values (R), coarse bubble
## interiors (G), their raised films (B), and fine foam wall coverage (A).
## The two scales have different cell counts, so no centres line up.
const SIDE := 512
const FILE := "res://worlds/jing/river_foam.res"

func _cells(p: Vector2, n: int, seeds: PackedVector3Array) -> Vector2:
	var at := Vector2i(p.floor())
	var first := 10.
	var second := 10.
	var radius := 0.
	for j in range(at.y-1,at.y+2):
		for i in range(at.x-1,at.x+2):
			var seed := seeds[posmod(i,n)+posmod(j,n)*n]
			var r2 := p.distance_squared_to(Vector2(i+seed.x,j+seed.y))
			if r2<first:
				second = first
				first = r2
				radius = seed.z
			elif r2<second: second=r2
	# The smaller of an isolated bubble and its shared wall in a raft.
	var d := sqrt(first)
	var edge := minf(.5*(sqrt(second)-d),radius-d)
	return Vector2(smoothstep(-.023,.096,edge),1.-smoothstep(.0,.093,absf(edge)))

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3645837
	var sites := PackedVector3Array()
	for i in 73*73:
		sites.append(Vector3(rng.randf_range(.074,.926),rng.randf_range(.074,.926),rng.randf_range(.11,.67)))
	var image := Image.create_empty(SIDE,SIDE,false,Image.FORMAT_RGBA8)
	for j in SIDE:
		for i in SIDE:
			var uv := Vector2(i+.5,j+.5)/SIDE
			var cap := _cells(uv*23.,23,sites)
			var rim := _cells(uv*73.,73,sites).y
			# Preserve RGB data even with a codec that drops fully clear texels.
			image.set_pixel(i,j,Color(rng.randf(),cap.x,cap.y,maxf(.004,rim)))
	image.generate_mipmaps()
	var texture := PortableCompressedTexture2D.new()
	texture.set_keep_compressed_buffer(true)
	texture.create_from_image(image,PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
	if ResourceSaver.save(texture,FILE)!=OK:
		quit(1)
		return
	var verify := load(FILE) as Texture2D
	var size := FileAccess.get_file_as_bytes(FILE).size()
	print("Foam tile ",verify.get_size()," ",image.get_mipmap_count()," mip levels, bytes ",size)
	quit(0 if verify.get_size()==Vector2(SIDE,SIDE) and size>SIDE*SIDE else 1)
