extends RefCounted
## Small fittings shared by the railway workshops and rolling stock.
const Batch = preload("batch.gd")
const Type = preload("rail_type.gd")
const SurfaceType = preload("res://scripts/surface_type.gd")
const INK := Color("151b1c")
const BONE := Color("e6d5a5")
const BRASS := Color("cd9249")
const RED := Color("ad3122")

static func print_mark(b: Batch, c: Vector3, front: Vector3, up: Vector3, content: String,
		width: float, line_height: float, colour: Color, serif := true) -> void:
	var face: Font = Type.ROMAN if serif else Type.TYPEWRITER
	var letters := Label3D.new()
	letters.font = face
	letters.font_size = 64
	letters.line_spacing = 0.
	letters.position = c+b.shift
	letters.basis = Basis(up.cross(front),up,front)
	letters.text = content
	letters.modulate = colour
	letters.visibility_range_end = 11.
	var span := face.get_multiline_string_size(content,HORIZONTAL_ALIGNMENT_LEFT,-1.,64)
	letters.pixel_size = minf(line_height/face.get_height(64),width/maxf(1.,span.x))
	SurfaceType.apply(letters,"ink" if colour.get_luminance()<.22 else "paint")
	b.root.add_child(letters)

static func dial(b: Batch, c: Vector3, front: Vector3, radius: float, reading: float, mark := "LBS / IN²") -> void:
	var up := Vector3.UP
	var right := up.cross(front)
	var r := radius
	var n := front*r
	# Deep cast case, enamel dial, rolled bezel and spindle. The enamel
	# receives the local light separately from the polished brass rim.
	b.rod(c-n*.41,c,r,INK,"iron")
	b.rod(c-n*.073,c+n*.061,r*.984,BRASS,"brass")
	b.rod(c+n*.06,c+n*.087,r*.865,BONE,"ceramic")
	b.part("torus",c+n*.063,Vector3(1.97,1.51,1.97)*r,BRASS,"brass",Basis(Quaternion(up,front)))
	for k in 33:
		var t := (k-16)*.119
		var d := (up*cos(t)+right*sin(t))*r
		var p := c+n*.095
		var major := k%4 == 0
		b.beam(p+d*(.566 if major else .69),p+d*.802,r*.05 if major else r*.029,
			r*.02,RED if k>27 else INK,"enamel")
	# Cache the complete scale in a single mesh, not a label per division.
	var step: int = {"GAL":5,"M.P.H.":10,"IN / HG":5,"LB / IN²":20,"LBS / IN²":20}.get(mark,0)
	if step:
		var key := "dial_scale_%d"%step
		if not b.palette.meshes.has(key):
			var tool := SurfaceTool.new()
			for j in 5:
				var angle := (j-2)*.952
				var text := TextMesh.new()
				text.font = Type.ROMAN
				text.text = str(2*j*step)
				text.font_size = 32
				text.curve_step = 2.2
				text.depth = 0.
				var bounds := text.get_aabb()
				var size := minf(.112/maxf(.001,bounds.size.y),.209/maxf(.001,bounds.size.x))
				var place := Vector3(sin(angle)*.421,cos(angle)*.421,.089)
				tool.append_from(text,0,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),place-bounds.get_center()*size))
			b.palette.meshes[key] = tool.commit()
		b.part(key,c,Vector3.ONE*r,INK,"printing_ink",Basis(right,up,front))
	var needle := (up*cos(reading)+right*sin(reading))*r
	b.rod(c+n*.122-needle*.24,c+n*.122+needle*.692,r*.041,RED,"enamel")
	b.rod(c+n*.087,c+n*.18,r*.118,INK,"iron")
	b.rod(c+n*.18,c+n*.202,r*.062,BRASS,"brass")
	print_mark(b,c+n*.089-up*r*.411,front,up,mark,r*.841,r*.234,INK)
	var p := c+n*.1-up*r*.539
	b.rod(p-right*r*.233,p+right*r*.233,r*.012,INK)

static func flange(b: Batch, c: Vector3, axis: Vector3, r: float) -> void:
	var n := axis*r
	var along := axis.cross(Vector3.RIGHT if absf(axis.x)<.94 else Vector3.UP).normalized()
	b.rod(c-n*.63,c+n*.63,r*1.16,INK,"iron")
	for s: float in [-1.,1.]:
		b.rod(c+n*s*.081,c+n*s*.352,r*1.55,BRASS,"brass")
	for i in 6:
		var p := c+along.rotated(axis,i*PI/3.)*r*1.24
		b.rod(p-n*.497,p+n*.497,r*.135,INK,"iron")
