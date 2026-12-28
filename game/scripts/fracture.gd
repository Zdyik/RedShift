extends RefCounted
## A pane is a single moving mesh. Split cells against the perpendicular
## bisectors of their Delaunay neighbours, then cut an actual edge profile.
const LO := Vector2(-.985,-1.31)
const HI := -LO
enum Hit { BLOCKED, WEB, BROKEN }
const Web=preload("res://scripts/glass_web.gd")

# The first roll depends on the round. A close follow-up joins the old
# stress field, and at most two separate scars can be held by the laminate.
static func outcome(scars:Array,point:Vector2,chance:float,roll:float) -> Hit:
	if chance>=1. or scars.size()>=2:return Hit.BROKEN
	if not scars.is_empty():
		var distance:=point.distance_to(scars[0].point)
		if distance<=.27:return Hit.BROKEN
		chance+=.31+.26*(1.-smoothstep(.27,.63,distance))
	return Hit.BROKEN if roll<chance else Hit.WEB

const GLASS := preload("res://shaders/fracture.gdshader")
var random := RandomNumberGenerator.new()
var mesh := SurfaceTool.new()

static func finish(source: ShaderMaterial = null, moving := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader=GLASS
	m.set_shader_parameter("ballistic",moving)
	if source:
		for key in ["skyline_map","has_capture"]:
			m.set_shader_parameter(key,source.get_shader_parameter(key))
	return m

func _cell(poly: PackedVector2Array, p: Vector2, q: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	if poly.is_empty(): return points
	var plane := q-p
	var mid := (p+q)*.5
	var last := poly[-1]
	var a := (last-mid).dot(plane)
	for next in poly:
		var b := (next-mid).dot(plane)
		if (a>0.) != (b>0.): points.append(last.lerp(next,a/(a-b)))
		if b<=0.: points.append(next)
		a=b
		last=next
	return points

func _pt(p: Vector2, depth: float, edge: float, d := .0) -> void:
	mesh.set_uv(Vector2(edge,d))
	mesh.add_vertex(Vector3(p.x,p.y,depth))

func _facet(poly: PackedVector2Array, hit: Vector2, force: Vector3, mobile: bool, chip:=-1) -> void:
	if poly.size()<3: return
	var center := Vector2.ZERO
	for p in poly: center+=p
	center/=poly.size()
	var ray := center-hit
	var r := ray.length()
	var spin := Vector3(random.randfn(),random.randfn(),random.randfn()).normalized()
	var local := 1./(.27+r*2.2)
	var impulse := force*(.29+local)*random.randf_range(.54,2.35)
	impulse+=Vector3(ray.x,ray.y,0.).normalized()*local*random.randf_range(.37,1.65)
	impulse+=spin*random.randf_range(.3,1.83)+Vector3.UP*.24
	var wait:=minf(.154,.019+r*random.randf_range(.044,.099))
	mesh.set_custom(0,Color(center.x,center.y,wait,float(chip) if chip>=0 else minf(.94,r)))
	mesh.set_custom(1,Color(spin.x,spin.y,spin.z,random.randf_range(4.,13.)*(.76+local*.4)))
	mesh.set_custom(2,Color(impulse.x,impulse.y,impulse.z,0.))
	var depth := .0029 if chip>=0 else (.0036 if mobile else .0042)
	for i in poly.size():
		var a:=poly[i]
		var b:=poly[(i+1)%poly.size()]
		var v:=b-a
		if v.length_squared()<.000001:continue
		var normal := v.orthogonal().normalized()
		var d := absf((center-a).dot(normal))
		if d<.0001:continue
		if chip>=0:
			# Soft occlusion directly beneath the settled shard. The same
			# surface submits this footprint, collapsed until contact.
			mesh.set_normal(Vector3.BACK)
			_pt(center,0.,-1.,1.)
			_pt(a.lerp(center,-.16),0.,-1.,0.)
			_pt(b.lerp(center,-.16),0.,-1.,0.)
		# Adjacent sections share their inset and break height. The thin
		# lip varies along a split instead of forming a machined chamfer.
		var va:=a-center
		var vb:=b-center
		var ka:=clampf(.00046/maxf(.002,va.length()),.002,.18)
		var kb:=clampf(.00046/maxf(.002,vb.length()),.002,.18)
		var ai:=a.lerp(center,ka)
		var bi:=b.lerp(center,kb)
		var za:=depth*(.78+.126*sin(va.x*337.+va.y*281.))
		var zb:=depth*(.78+.126*sin(vb.x*337.+vb.y*281.))
		mesh.set_normal(Vector3.BACK)
		_pt(center,depth,0.,d)
		_pt(ai,depth,0.,d*ka)
		_pt(bi,depth,0.,d*kb)
		if normal.dot(va)<0.:normal=-normal
		mesh.set_normal(Vector3(normal.x,normal.y,random.randf_range(.22,1.35)).normalized())
		_pt(ai,depth,.5,1.)
		_pt(a,za,.5,0.)
		_pt(b,zb,.5,0.)
		_pt(ai,depth,.5,1.)
		_pt(b,zb,.5,0.)
		_pt(bi,depth,.5,1.)
		if chip>=0:
			# Let light run across a torn edge, breaking it only at a
			# sharp corner. A different flat normal per nick looks tiled.
			var prev:=(a-poly[i-1]).orthogonal().normalized()
			var next:=(poly[(i+2)%poly.size()]-b).orthogonal().normalized()
			if prev.dot(va)<0.:prev=-prev
			if next.dot(vb)<0.:next=-next
			var na:=(prev+normal).normalized() if prev.dot(normal)>.86 else normal
			var nb:=(next+normal).normalized() if next.dot(normal)>.86 else normal
			var left:=Vector3(na.x,na.y,(za-depth*.78)*285.).normalized()
			var right:=Vector3(nb.x,nb.y,(zb-depth*.78)*285.).normalized()
			mesh.set_normal(left)
			_pt(a,za,1.,1.)
			_pt(a,-depth,1.,0.)
			mesh.set_normal(right)
			_pt(b,-depth,1.,0.)
			mesh.set_normal(left)
			_pt(a,za,1.,1.)
			mesh.set_normal(right)
			_pt(b,-depth,1.,0.)
			_pt(b,zb,1.,1.)
		else:
			mesh.set_normal(Vector3(normal.x,normal.y,(za-zb)*311.).normalized())
			_pt(a,za,1.,1.)
			_pt(a,-depth,1.,0.)
			_pt(b,-depth,1.,0.)
			_pt(a,za,1.,1.)
			_pt(b,-depth,1.,0.)
			_pt(b,zb,1.,1.)

func _begin() -> void:
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for channel in 3: mesh.set_custom_format(channel,SurfaceTool.CUSTOM_RGBA_FLOAT)

# Each polygon is expressed in its own rigid body's coordinates. The
# fourth component of CUSTOM0 selects its transform in the shared draw.
func chips(parts:Array[PackedVector2Array],key:int) -> ArrayMesh:
	_begin()
	random.seed=key
	# Only the handful of flying chips receive a jagged silhouette. Keep
	# the weight and collision box of the original cell and one draw call.
	for i in parts.size():
		var outline:=PackedVector2Array()
		var poly:=parts[i]
		for j in poly.size():
			var a:=poly[j]
			var b:=poly[(j+1)%poly.size()]
			outline.append(a)
			var cuts:=mini(4,int(a.distance_to(b)/.011))
			if not cuts:continue
			var cross_edge:=a.direction_to(b).orthogonal()
			for k in cuts:
				var f:=(k+random.randf_range(.66,1.29))/(cuts+1.)
				outline.append(a.lerp(b,f)+cross_edge*random.randf_range(-.00067,.00067))
		_facet(outline,Vector2.ZERO,Vector3.ZERO,false,i)
	var result:=mesh.commit()
	result.custom_aabb=AABB(Vector3(-4.,-5.,-4.),Vector3(8.,8.,8.))
	return result

func pane(contact: Vector3, force: Vector3, key: int, high: bool, old_hits:=PackedVector2Array()) -> ArrayMesh:
	_begin()
	random.seed=key
	var hit:=Vector2(contact.x,contact.y).clamp(LO+.002*Vector2.ONE,HI-.002*Vector2.ONE)
	var sites:=PackedVector2Array([hit])
	# Fine grit at the point of impact, long slivers along radial cracks,
	# then wider plates. A hit near a stile breaks asymmetrically.
	var rays:=random.randi_range(13,17)
	for j in rays:
		var theta:float=TAU*(j+random.randf_range(-.32,.32))/rays
		var radius:=random.randf_range(.016,.048)
		while radius<3.3:
			var pt:=hit+Vector2.from_angle(theta+random.randf_range(-.069,.069))*radius
			if pt!=pt.clamp(LO,HI):break
			sites.append(pt)
			radius=radius*random.randf_range(1.45,1.87)+.026
	for i in (132 if high else 67):
		sites.append(Vector2(random.randf_range(LO.x,HI.x),random.randf_range(LO.y,HI.y)))
	# Leave smaller fragments around the crushed sites of earlier shots.
	for wound in old_hits:
		for i in 18:
			var chip:=wound+Vector2.from_angle(random.randf()*TAU)*random.randf_range(.011,.21)
			if chip==chip.clamp(LO,HI):sites.append(chip)
	var links: Array[Dictionary]=[]
	for i in sites.size():links.append({})
	var triangles:=Geometry2D.triangulate_delaunay(sites)
	for i in range(0,triangles.size(),3):
		for j in 3:
			var a:=triangles[i+j]
			var b:=triangles[i+(j+1)%3]
			links[a][b]=true
			links[b][a]=true
	for i in sites.size():
		if links[i].is_empty():continue
		var poly:=PackedVector2Array([LO,Vector2(HI.x,LO.y),HI,Vector2(LO.x,HI.y)])
		for other in links[i]:poly=_cell(poly,sites[i],sites[other])
		_facet(poly,hit,force,true)
	var result:=mesh.commit()
	result.custom_aabb=AABB(Vector3(-5.,-2.,-7.),Vector3(10.,6.,14.))
	return result

# Fragments trapped under the rubber seal travel with the empty sash.
func lip(rect: Node3D, source: ShaderMaterial, key: int) -> void:
	_begin()
	random.seed=key
	var corners:=[LO,Vector2(HI.x,LO.y),HI,Vector2(LO.x,HI.y)]
	for j in 4:
		var a:Vector2=corners[j]
		var b:Vector2=corners[(j+1)%4]
		var n:=a.direction_to(b).orthogonal()
		var t:=0.
		while t<1.:
			var end:=minf(1.,t+random.randf_range(.012,.079))
			var reach:=random.randf_range(.009,.057)*(2.9 if t<.09 or end>.91 else 1.)
			if t<.15 or end>.85 or random.randf()<.54:
				var p:=a.lerp(b,t)
				var q:=a.lerp(b,end)
				var c:=p.lerp(q,random.randf_range(.24,.8))
				var tip:=c-n*reach
				var l:=p.lerp(c,random.randf_range(.07,.7))-n*reach*random.randf_range(.54,.88)
				var r:=q.lerp(c,random.randf_range(.04,.56))-n*reach*random.randf_range(.61,.88)
				_facet(PackedVector2Array([p,q,r,tip,l]),c,Vector3.ZERO,false)
			t=end
	var remnant:=MeshInstance3D.new()
	remnant.name="GlassInSeal"
	remnant.mesh=mesh.commit()
	remnant.material_override=finish(source)
	remnant.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rect.add_child(remnant)
