extends RefCounted
## Sections of the outer ply retained on the laminate. Build one mesh from
## the crack junctions, with a separately tilted face and a cut edge on
## each piece. Geometry is local to the impact and follows the sash.
const OPTICS:=preload("res://shaders/glass_scales.gdshader")
var mesh:=SurfaceTool.new()
var random:=RandomNumberGenerator.new()
var count:=0
var strike:Vector2
var limit:int
var chips:Array[PackedVector2Array]=[]
var centers:=PackedVector2Array()
var edges:=RandomNumberGenerator.new()

func _init(scar:Dictionary) -> void:
	random.seed=scar.seed^0x7147
	# Edge detail must not advance the sector RNG when a plate is shed.
	edges.seed=scar.seed^0x5197
	strike=scar.point
	limit=scar.get("shed",0)
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)

func _put(p:Vector3,part:float,d:float,light:float) -> void:
	mesh.set_uv(Vector2(part,d))
	mesh.set_uv2(Vector2(light,0.))
	mesh.add_vertex(p)

# Keep the socket in the same place across room streaming. The original
# budget travels with the seed, even if the graphics preset later changes.
func _peel(points:PackedVector2Array,center:Vector2) -> bool:
	if chips.size()>=limit:return false
	var r:=center.length()
	if r<.066 or r>.225:return false
	for near in centers:
		if near.distance_squared_to(center)<.0081:return false
	var area:=.0
	var prev:=points[-1]
	for pt in points:
		var q:=pt+strike
		if absf(q.x)>.976 or absf(q.y)>1.30 or (q.x<-.81 and absf(q.y+.55)<.09):return false
		if pt.distance_squared_to(center)>.0036:return false
		area+=(prev-center).cross(pt-center)
		prev=pt
	# Twice the signed area. Reject needles and large sheet sections.
	if absf(area)<.00105 or absf(area)>.0058:return false
	centers.append(center)
	chips.append(points)
	return true

func _plate(points:PackedVector2Array) -> void:
	var center:=Vector2.ZERO
	for p in points:center+=p
	center/=points.size()
	var radius:=center.length()
	if radius<.032 or radius>.43:return
	var vertical:=center.normalized()
	var fall:=1.-smoothstep(.077,.425,radius)
	if random.randf()>.47+.53*fall:return
	# The laminate anchors one edge of each chip. Near the impact a few
	# wedges stand proud while their neighbours remain almost seated.
	var axis:=vertical.rotated(random.randf_range(-1.64,1.64))
	if random.randf()<.29:axis=-axis
	var arm:=0.
	var root:=0.
	for p in points:
		arm=maxf(arm,axis.dot(p-center))
		root=minf(root,axis.dot(p-center))
	var span:=arm-root
	if span<.004:return
	var lift:=minf(span*.49,random.randf_range(.0016,.0145)*fall+.0006)
	if random.randf()<.23:lift*=.22
	var slope:=lift/span
	var head:=Vector3(axis.x*slope,axis.y*slope,1.).normalized()
	var gap:=random.randf_range(.00016,.00069)
	var rough:=random.randf_range(.18,1.)
	var peak:=Vector3(center.x,center.y,.03085+slope*arm)
	# A lifted, small cell can come away whole. Exclude the exact same
	# polygon from the retained surface before it is ever submitted.
	if lift>.0026 and _peel(points,center):return
	var corners:=PackedVector3Array()
	for pt in points:
		var p:=pt.move_toward(center,gap)
		corners.append(Vector3(p.x,p.y,.03085+slope*(arm-axis.dot(p-center))))
	# Share bevel endpoints between both incident faces. Different per-edge
	# offsets leave pinholes that show bright pixels during a camera sweep.
	var cut:=clampf(.00041/maxf(span*.39,.002),.005,.12)
	var drop:=lerpf(.00033,.00074,rough)
	for i in corners.size():
		var a:=corners[i]
		var b:=corners[(i+1)%corners.size()]
		var edge:=b-a
		if edge.length_squared()<.0000005:continue
		var outward:=edge.cross(head).normalized()
		if outward.dot(a-peak)<0.:outward=-outward
		var width:float=absf(outward.dot(a-peak))
		if width<.00032:continue
		var left:=a.lerp(peak,cut)
		var right:=b.lerp(peak,cut)
		mesh.set_normal(head)
		_put(peak,0.,width,rough)
		_put(left,0.,width*cut,rough)
		_put(right,0.,width*cut,rough)
		# A bright micro-bevel terminates in a rough, thicker fracture wall.
		var rake:=edges.randf_range(.70,1.29)
		var aa:=a-Vector3.BACK*drop
		var bb:=b-Vector3.BACK*drop
		mesh.set_normal((outward+head*rake*edges.randf_range(.55,1.5)).normalized())
		for p:Vector3 in [left,aa,bb,left,bb,right]:_put(p,.5,0.,rough)
		var base_a:=Vector3(a.x,a.y,.0294)
		var base_b:=Vector3(b.x,b.y,.0294)
		mesh.set_normal((outward+head*edges.randf_range(-.12,.32)).normalized())
		_put(aa,1.,1.,rough)
		_put(bb,1.,1.,rough)
		_put(base_b,1.,0.,rough)
		_put(aa,1.,1.,rough)
		_put(base_b,1.,0.,rough)
		_put(base_a,1.,0.,rough)
	count+=1

func sector(a:PackedVector2Array,b:PackedVector2Array) -> void:
	var end:=mini(a.size(),b.size())-1
	var j:=random.randi_range(3,5)
	var k:=j
	var inner:=a[j].lerp(b[k],.5)*random.randf_range(.93,1.02)
	while j<end and k<end and j<10:
		var next:=mini(end,j+random.randi_range(1,2))
		var other:=clampi(next+random.randi_range(-1,1),k+1,end)
		var outer:=a[next].lerp(b[other],random.randf_range(.34,.65))*random.randf_range(.94,1.02)
		var outline:=PackedVector2Array([inner])
		for i in range(j,next+1):outline.append(a[i])
		outline.append(outer)
		for i in range(other,k-1,-1):outline.append(b[i])
		_plate(outline)
		inner=outer
		j=next
		k=other

func mount(web:MeshInstance3D,scar:Dictionary,fresh:bool) -> void:
	if count==0:return
	var pieces:=MeshInstance3D.new()
	pieces.name="RetainedGlass"
	pieces.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pieces.mesh=mesh.commit()
	var glass:=web.material_override as ShaderMaterial
	var mat:=ShaderMaterial.new()
	mat.shader=OPTICS
	mat.render_priority=3
	for key in ["skyline_map","has_capture","strike","entry_side"]:
		mat.set_shader_parameter(key,glass.get_shader_parameter(key))
	mat.set_shader_parameter("release",0. if fresh else 1.)
	pieces.material_override=mat
	pieces.set_meta("retained_count",count)
	web.add_child(pieces)
	if fresh:
		pieces.create_tween().tween_property(mat,"shader_parameter/release",1.,.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
