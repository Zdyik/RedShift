extends SceneTree
## Godot --headless --path game -s res://worlds/brumere/bake_froth.gd
## Generated data, no external textures. R is the high-frequency lattice.
## GBA are distance to a bubble, thickness coordinate and local radius.
const CELLS := 64
const SAMPLES := 8
const N := CELLS*SAMPLES

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 948135
	var centres := PackedVector2Array()
	var radii := PackedFloat32Array()
	for i in CELLS*CELLS:
		centres.append(Vector2(rng.randf_range(.08,.92),rng.randf_range(.08,.92)))
		radii.append(rng.randf())
	var field := Image.create_empty(N,N,false,Image.FORMAT_RGBA8)
	for z in N:
		for x in N:
			var p := (Vector2(x,z)+Vector2.ONE*.5)/SAMPLES
			var first := INF
			var second := INF
			var radius := 0.
			for j in range(int(p.y)-1,int(p.y)+2):
				for i in range(int(p.x)-1,int(p.x)+2):
					var k := posmod(i,CELLS)+posmod(j,CELLS)*CELLS
					var d := p.distance_squared_to(Vector2(i,j)+centres[k])
					if d<first:
						second=first
						first=d
						radius=radii[k]
					elif d<second: second=d
			var d1 := sqrt(first)
			field.set_pixel(x,z,Color(rng.randf(),d1,sqrt(second)-d1,radius))
	field.generate_mipmaps()
	var err := ResourceSaver.save(field,"res://worlds/brumere/froth.res")
	print("Foam ",N,"x",N," ",error_string(err))
	quit(0 if err==OK else 1)
