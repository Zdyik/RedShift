extends SceneTree
## Rebuild with --headless -s res://tests/brumere_sections.gd when a stone
## scan changes. Six rows of 32 horizontal sections. Units are model metres.
const OUT := "res://worlds/brumere/nature/outcrop/water_sections.res"
const N := 64
const COUNT := 32
const STEP := 2.88 / N
const RANGE := .54

func _initialize() -> void:
	var grid := Image.create_empty(N*COUNT,N*6,false,Image.FORMAT_R8)
	var scans := preload("res://worlds/brumere/outcrops.gd").new()
	for style in 6:
		var mesh := scans.mesh("stone",style,0)
		var verts := mesh.get_faces()
		for row in COUNT:
			var section := slice(verts,-.17+.05*row)
			grid.blit_rect(section,Rect2i(0,0,N,N),Vector2i(row*N,style*N))
			if row==9:
				var pixels := 0
				for d in section.get_data():
					if d<22: pixels+=1
				if section.get_pixel(0,0).r<.99 or pixels<24:
					printerr("Invalid contour ",style)
					quit(1)
					return
				print("Rock ",style," contour samples ",pixels)
	var err := ResourceSaver.save(grid,OUT,ResourceSaver.FLAG_COMPRESS)
	print("Rock sections ",error_string(err))
	quit(0 if err==OK else 1)

# Intersect the actual triangle soup instead of projecting an entire rock
# onto the top of the water. Both ledges and undercuts can meet a wave.
func slice(tris: PackedVector3Array, h: float) -> Image:
	var field := PackedFloat32Array()
	field.resize(N*N)
	field.fill(RANGE/STEP)
	for i in range(0,tris.size(),3):
		var a := tris[i]
		var b := tris[i+1]
		var c := tris[i+2]
		if minf(a.y,minf(b.y,c.y))>h or maxf(a.y,maxf(b.y,c.y))<=h: continue
		# Rotate so that a is the lone vertex on its side of the plane.
		if (a.y>h)==(b.y>h):
			a = c
			c = tris[i]
		elif (a.y>h)==(c.y>h):
			a = b
			b = tris[i]
		b = a.lerp(b,(h-a.y)/(b.y-a.y))
		c = a.lerp(c,(h-a.y)/(c.y-a.y))
		var u := Vector2(b.x,b.z)/STEP+Vector2.ONE*(N*.5-.5)
		var v := Vector2(c.x,c.z)/STEP+Vector2.ONE*(N*.5-.5)
		var lo := Vector2i(u.min(v).floor())
		var hi := Vector2i(u.max(v).ceil())
		var d := v-u
		var denom := maxf(d.length_squared(),1e-10)
		for z in range(maxi(0,lo.y),mini(N,hi.y+1)):
			for x in range(maxi(0,lo.x),mini(N,hi.x+1)):
				var p := Vector2(x,z)-u
				var dist := (p-d*clampf(p.dot(d)/denom,0.,1.)).length()
				field[x+z*N] = minf(field[x+z*N],dist)
	# Propagate the subpixel distances away from the contour.
	for s: int in [1,-1]:
		var start := 1 if s>0 else N-2
		for z in range(start,start+s*(N-2),s):
			for x in range(start,start+s*(N-2),s):
				var k := x+N*z
				field[k] = minf(field[k],minf(1.+minf(field[k-s],field[k-N*s]),
					1.414214+minf(field[k-N*s-1],field[k-N*s+1])))
	var image := Image.create_empty(N,N,false,Image.FORMAT_R8)
	for z in N:
		for x in N:
			image.set_pixel(x,z,Color(field[x+z*N]*STEP/RANGE,0.,0.))
	return image
