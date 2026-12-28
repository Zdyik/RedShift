extends RefCounted
## Ash sides and tailboards. Sweep a chamfered section along each plank's
## grain, including broad cupping, local damage and end splits at the posts.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SECTION := [
	Vector2(.030,-.069), Vector2(.031,-.052), Vector2(.032,.006),
	Vector2(.031,.056), Vector2(.030,.071), Vector2(.026,.077),
	Vector2(.014,.079), Vector2(-.021,.079), Vector2(-.03,.072),
	Vector2(-.031,-.071), Vector2(-.023,-.078), Vector2(.017,-.079),
	Vector2(.026,-.076)]
var points := PackedVector3Array()
var normals := PackedVector3Array()
var atlas := PackedVector2Array()
var grain := PackedVector2Array()
var index := PackedInt32Array()

func _board(out: Vector3, row: int, cut: int, end: bool) -> void:
	var centre := out*(1.088 if end else .728)+Y*(.139+row*.183)
	var along := out.cross(Y)
	var half := .751 if end else 1.055
	var n := SECTION.size()
	var strips := 13 if end else 24
	var start := points.size()
	var seed := cut*3.413
	var scar := .147+.47*sin(seed)
	for i in strips+1:
		var z := (2.*i/strips-1.)*half
		var bend := .0057*sin(z*4.44+seed)+.0018*cos(z*12.-seed)
		var high := .0042*cos(z*4.1+seed)+.0013*sin(z*16.+seed)
		var knock := 1.-smoothstep(.018,.137,absf(z-scar))
		var split := smoothstep(half-.12,half,absf(z))
		for j in n:
			var q: Vector2 = SECTION[j]
			var section: Vector2 = SECTION[(j+1)%n]-SECTION[(j+n-1)%n]
			var normal := (out*section.y-Y*section.x).normalized()
			# A torn lip slopes inwards through the thickness of the board.
			var side := q.y*(1. if cut%3 else -1.)
			var edge := smoothstep(.028,.065,side)*smoothstep(-.02,.029,q.x)
			var chip := edge*knock+split*edge*.44
			var x := q.x+bend-.008*chip
			var y := q.y+high-signf(q.y)*chip*.021
			var tear := split*(.005+.004*cos(j*2.89+seed))
			points.append(centre+out*x+Y*y+along*(z-signf(z)*tear))
			var slope := -.025*cos(z*4.44+seed)+.0216*sin(z*12.-seed)
			normals.append((normal+along*slope*normal.dot(out)).normalized())
			# Each 79 px strip in the weathered timber scan is one board.
			# Crop inside the photographed joints to avoid a second bevel.
			atlas.append(Vector2(z*.493+seed,(1.+cut%12)*.077-q.y*.431))
			grain.append(Vector2(z,y-high))
			if i==strips: continue
			var k := start+i*n+j
			var l := start+i*n+(j+1)%n
			index.append_array(PackedInt32Array([k,k+n,l,l,k+n,l+n]))
	# End grain needs its own chart and normals perpendicular to the fibres.
	for h in 2:
		var k := start+h*strips*n
		var cap := points.size()
		points.append(centre+along*(h*2-1)*(half-.007))
		normals.append(along*(h*2-1))
		atlas.append(Vector2(.5,(1.+cut%12)*.077))
		grain.append(Vector2(half,0.))
		for j in n:
			points.append(points[k+j])
			normals.append(normals[cap])
			atlas.append(atlas[cap]+Vector2(SECTION[j].x,SECTION[j].y)*.421)
			grain.append(grain[k+j])
			var a := cap+j+1
			var c := cap+(j+1)%n+1
			if h: index.append_array(PackedInt32Array([cap,c,a]))
			else: index.append_array(PackedInt32Array([cap,a,c]))

func build() -> ArrayMesh:
	for j in 4:
		_board(X,j,2*j,false)
		_board(-X,j,2*j+1,false)
		_board(Z,j,j+8,true)
		_board(-Z,j,(j+3)%8,true)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = atlas
	arrays[Mesh.ARRAY_TEX_UV2] = grain
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func prepare(palette: Dictionary) -> void:
	if palette.has("dray_oak"): return
	var stock := ShaderMaterial.new()
	stock.shader = preload("dray_oak.gdshader")
	stock.set_shader_parameter("oak",preload("res://assets/surfaces/weathered_brown_planks_diff_1k.jpg"))
	stock.set_shader_parameter("pores",preload("res://assets/surfaces/weathered_brown_planks_nor_gl_1k.jpg"))
	stock.set_shader_parameter("dry",preload("res://assets/surfaces/weathered_brown_planks_rough_1k.jpg"))
	stock.set_shader_parameter("scrape",preload("res://assets/surfaces/metal_plate_02_diff_1k.jpg"))
	palette.dray_oak = stock
	palette.meshes.dray_sides = new().build()
