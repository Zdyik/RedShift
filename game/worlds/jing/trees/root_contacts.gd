extends RefCounted
## Four fixed banyans, near LOD only. Sample the wood surface where its
## triangles cross the actual relief, independently of the canopy stamps.
const Banyan = preload("banyan.gd")
const SIDE := 256
const GRID := 32
const HALF := 4.
var sites := PackedVector4Array()
var receivers: Array[ShaderMaterial] = []
var lines: Image
var heights: Image
var mask: ImageTexture
var floor_map: ImageTexture
var enabled := true
var dirty := false
var reused := 0
var reuse_us := 0
var baking := false

func set_enabled(value: bool) -> void:
	enabled = value
	for mat in receivers: mat.set_shader_parameter("root_contact",value)

func record(at: Vector2, pose: Transform3D, style: int, ground) -> void:
	var slot := sites.size()
	for s in sites:
		if at.distance_squared_to(Vector2(s.x,s.y)) < .01: return
	if slot >= 4: return
	var begin:=Time.get_ticks_usec()
	if not ResourceLoader.exists(Banyan.path(style)): return
	var mesh := load(Banyan.path(style)) as ArrayMesh
	if not mesh: return
	var bark := mesh.surface_get_material(Banyan.WOOD) as ShaderMaterial
	if not bark: return
	if not lines:
		lines = Image.create(SIDE*2,SIDE*2,false,Image.FORMAT_R8)
		heights = Image.create(2*(GRID+1),2*(GRID+1),false,Image.FORMAT_RH)
		receivers.append(ground.surface)
	if bark not in receivers: receivers.append(bark)
	var tile := Vector2i(slot%2,slot/2)
	var base := tile*(GRID+1)
	# Reconstruct only the fig's old radial imprint. Leave any stronger
	# coincident stone or log mark in the floor map untouched.
	var scale := pose.basis.y.length()
	var old_radius := roundf(7.9*4.*(.72 if scale<.89 else (1.36 if scale>1.21 else 1.)))*.25
	sites.append(Vector4(at.x,at.y,87./(old_radius*old_radius),1.))
	for j in GRID+1:
		for i in GRID+1:
			var p := at+Vector2(i,j)*(2.*HALF/GRID)-Vector2.ONE*HALF
			heights.set_pixel(base.x+i,base.y+j,Color(ground.height(p)-pose.origin.y,0.,0.))

	# The same three rooted trees recur when streaming the valley. Match
	# the bark, pose and actual support before reusing their intersections.
	var file:="res://worlds/jing/trees/root_%d_%d.res"%[roundi(at.x*10.),roundi(at.y*10.)]
	var floor_data:=heights.get_region(Rect2i(base,Vector2i.ONE*(GRID+1))).get_data()
	var offset := tile*SIDE
	var extent := Vector2i.ONE*SIDE
	if not baking and ResourceLoader.exists(file):
		var saved:=load(file) as Image
		if saved and saved.get_size()==extent and saved.get_format()==Image.FORMAT_R8 \
				and saved.get_meta("style",-1)==style and saved.get_meta("basis",Basis.IDENTITY)==pose.basis \
				and saved.get_meta("bounds",AABB())==mesh.get_aabb() and saved.get_meta("soil",null)==floor_data:
			lines.blit_rect(saved,Rect2i(Vector2i.ZERO,extent),offset)
			dirty=true
			reused+=1
			reuse_us+=Time.get_ticks_usec()-begin
			return

	# Intersect the transformed bark mesh with the sampled soil. Work
	# relative to the root to preserve precision on the distant riverbank.
	var arrays := mesh.surface_get_arrays(Banyan.WOOD)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var sampled := PackedVector3Array()
	sampled.resize(verts.size())
	for i in verts.size():
		var v := verts[i]
		if v.y > 2.:
			sampled[i]=Vector3.UP*10.
			continue
		var q := pose.basis*v
		var pt := Vector2(q.x,q.z)
		sampled[i]=Vector3(pt.x,pose.origin.y+q.y-ground.height(at+pt),pt.y)
	for i in range(0,index.size(),3):
		var a := sampled[index[i]]
		var b := sampled[index[i+1]]
		var c := sampled[index[i+2]]
		if minf(a.y,minf(b.y,c.y))>.16 or maxf(a.y,maxf(b.y,c.y))<-.045: continue
		# The three closest points along the edges include the actual
		# intersection endpoints. An elevated buttress casts a weaker mark.
		var ab := closest(a,b)
		var bc := closest(b,c)
		var ca := closest(c,a)
		_line(ab,bc,offset)
		_line(bc,ca,offset)
		_line(ca,ab,offset)
	dirty=true
	if baking:
		var imprint:=lines.get_region(Rect2i(offset,extent))
		imprint.set_meta("style",style)
		imprint.set_meta("basis",pose.basis)
		imprint.set_meta("bounds",mesh.get_aabb())
		imprint.set_meta("soil",floor_data)
		if ResourceSaver.save(imprint,file,ResourceSaver.FLAG_COMPRESS)!=OK:
			push_error("Could not bake "+file)

static func closest(a:Vector3,b:Vector3)->Vector3:
	if absf(a.y-b.y)<.00001: return a
	return a.lerp(b,clampf(a.y/(a.y-b.y),0.,1.))

func _line(a:Vector3,b:Vector3,offset:Vector2i)->void:
	var steps := maxi(1,ceili(maxf(absf(a.x-b.x),absf(a.z-b.z))*SIDE/(2.*HALF)))
	for i in steps+1:
		var q := a.lerp(b,i/float(steps))
		var value := 1.-smoothstep(.008,.16,maxf(q.y,-q.y*3.5))
		if value<=.0: continue
		var p := Vector2i(((Vector2(q.x,q.z)/(2.*HALF)+Vector2.ONE*.5)*SIDE).floor())
		if p.x<0 or p.y<0 or p.x>=SIDE or p.y>=SIDE: continue
		p+=offset
		if value>lines.get_pixelv(p).r: lines.set_pixelv(p,Color(value,0.,0.))

func publish()->void:
	if not dirty:return
	dirty=false
	lines.generate_mipmaps()
	if mask:
		mask.update(lines)
		floor_map.update(heights)
	else:
		mask=ImageTexture.create_from_image(lines)
		floor_map=ImageTexture.create_from_image(heights)
	var anchors:=sites.duplicate()
	anchors.resize(4)
	for mat in receivers:
		mat.set_shader_parameter("root_sites",anchors)
		mat.set_shader_parameter("root_contact",enabled)
		if mat==receivers[0]:
			mat.set_shader_parameter("root_lines",mask)
		else:
			mat.set_shader_parameter("root_heights",floor_map)
