extends SceneTree
## Deterministic geometric data, no scene lighting or photographed shadows.
## Run via --headless -s res://tests/brumere_contact_bake.gd after importing
## a replacement for brumere_outcrops.glb. Not part of startup or streaming.
const Shapes = preload("res://worlds/brumere/contact_shapes.gd")
const SIZE := Shapes.SIZE
const FILE := "res://worlds/brumere/nature/outcrop/horizons.res"
const SECTORS := 16
var low := PackedFloat32Array()
var high := PackedFloat32Array()
var library := preload("res://worlds/brumere/outcrops.gd").new()

func _initialize() -> void:
	var grid := Image.create_empty(SIZE*Shapes.COLS,SIZE*Shapes.ROWS,false,Image.FORMAT_RGB8)
	low.resize(SIZE*SIZE)
	high.resize(SIZE*SIZE)
	for id in Shapes.SLICES:
		var limits := Shapes.shape(id)
		low.fill(10.)
		high.fill(-10.)
		if id==15 or id==13 or id==14:
			# Approximate the portion of the bole above exposed roots.
			for y in SIZE:
				for x in SIZE:
					var p := ((Vector2(x,y)+Vector2(.5,.5))/SIZE*2.-Vector2.ONE)*Vector2(limits.x,limits.y)
					if p.length()<.24+.02*sin(p.angle()*5.):
						low[y*SIZE+x] = -.03
						high[y*SIZE+x] = .66
		if id!=15:
			var key := (id-16)%6 if id>=16 else id
			var kind := "stone"
			for n: String in Shapes.FIRST:
				if Shapes.FIRST[n]<=key: kind = n
			var scan := library.mesh(kind,key-Shapes.FIRST[kind],0)
			raster(scan,limits)
		var tile := integrate(limits)
		grid.blit_rect(tile,Rect2i(0,0,SIZE,SIZE),Vector2i(id%Shapes.COLS,id/Shapes.COLS)*SIZE)
		print("Integrated contact slice ",id)
	grid.generate_mipmaps()
	var result := ResourceSaver.save(grid,FILE,ResourceSaver.FLAG_COMPRESS)
	print("Saved contact data ",error_string(result))
	quit(0 if result==OK else 1)

# Rasterise both envelopes instead of the AABB or just the top surface.
# A branch spanning a hollow can obscure the sky without touching the mud.
func raster(scan: Mesh, limits: Vector4) -> void:
	var extent := Vector2(limits.x,limits.y)
	var tris := scan.get_faces()
	for i in range(0,tris.size(),3):
		var t := PackedVector2Array()
		for j in 3:
			var pt := tris[i+j]
			t.append((Vector2(pt.x,pt.z)/extent+Vector2.ONE)*(.5*SIZE)-Vector2(.5,.5))
		var a := t[0]
		var b := t[1]-a
		var c := t[2]-a
		var det := b.cross(c)
		if absf(det)<.00001: continue
		var start := Vector2i(a.min(t[1]).min(t[2]).ceil())
		var end := Vector2i(a.max(t[1]).max(t[2]).floor())
		for y in range(maxi(0,start.y),mini(SIZE,end.y+1)):
			for x in range(maxi(0,start.x),mini(SIZE,end.x+1)):
				var q := Vector2(x,y)-a
				var u := q.cross(c)/det
				var v := b.cross(q)/det
				if u<0. or v<0. or u+v>1.: continue
				var h := (1.-u-v)*tris[i].y+u*tris[i+1].y+v*tris[i+2].y-limits.z
				var at := y*SIZE+x
				low[at] = minf(low[at],h)
				high[at] = maxf(high[at],h)

# An azimuth sector subtends sin²(upper elevation) - sin²(lower elevation)
# of its cosine-weighted hemisphere. Use the strongest visible interval
# along that direction. A compact falloff leaves distant visibility to SSAO.
func integrate(limits: Vector4) -> Image:
	var texel := Vector2(limits.x,limits.y)*(2./SIZE)
	var pitch := minf(texel.x,texel.y)
	var reach := limits.w
	var kernels: Array[Array] = []
	for j in SECTORS:
		var ray := Vector2.from_angle(TAU*(j+.32)/SECTORS)
		var taps := []
		var last := Vector2i.ZERO
		var d := pitch
		while d<reach:
			var offset := Vector2i((ray*d/texel).round())
			if offset!=last:
				var length := (Vector2(offset)*texel).length()
				taps.append(Vector4(offset.x,offset.y,length*length,1.-smoothstep(reach*.14,reach,length)))
				last = offset
			d += maxf(pitch,d*.235)
		kernels.append(taps)
	var result := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var at := x+y*SIZE
			var seal := 0.
			var shade := 0.
			var wick := 0.
			var gap := maxf(0.,low[at])
			if high[at]>=0.:
				seal = 1.-smoothstep(.002,.048,gap)
				wick = 1.-smoothstep(.0,.065,gap)
			if seal<.995:
				for ray in kernels:
					var visibility := 0.
					for tap: Vector4 in ray:
						var i := x+int(tap.x)
						var j := y+int(tap.y)
						if i<0 or i>=SIZE or j<0 or j>=SIZE: break
						var k := j*SIZE+i
						var h := high[k]
						if h<=.0: continue
						var bottom := maxf(0.,low[k])
						var v := h*h/(tap.z+h*h) - bottom*bottom/(tap.z+bottom*bottom)
						visibility = maxf(visibility,v*tap.w)
						var d2 := tap.z+bottom*bottom*2.
						wick = maxf(wick,1.-smoothstep(0.,reach*reach*.21,d2))
						seal = maxf(seal,1.-smoothstep(.0,minf(.004,reach*reach*.065),d2))
					shade += visibility/SECTORS
			else: shade = 1.
			var edge := smoothstep(0.,6.,minf(minf(x,y),minf(SIZE-1-x,SIZE-1-y)))
			result.set_pixel(x,y,Color(shade*edge,seal*edge,wick*edge))
	return result
