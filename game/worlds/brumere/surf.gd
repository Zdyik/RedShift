extends MultiMeshInstance3D
## One world-space source per exposed shoreline segment or iron pile. The
## GPU unfolds a sheet, the smaller curling lips and individual water drops
## from the same wave phase. No CPU particle update or per-drop colliders.

const Atlas = preload("atlas.gd")
const CELL := 4
const RADIUS := 6
const CAPACITY := 96
const REACH := 21.
const CROWNS := 16
const FINE_DROPS := 3456
const LIP_ARCS := 24
const FREE_PACKETS := 68
const BOUND_PACKETS := 24
const FOAM_PACKETS := FREE_PACKETS + BOUND_PACKETS
const ROLLERS := 8
const FORKS := 17
const OCTAHEDRON := [
	0,2,4, 0,4,3, 0,3,5, 0,5,2, 1,4,2, 1,3,4, 1,5,3, 1,2,5]
var _anchor := Vector2.INF
var _used := 0
var _near_count := 0
var _close_spray: MultiMesh
var _origin := Vector2.ZERO
var _material := ShaderMaterial.new()

func build(fine: bool, tide: Vector2, current: Texture2D = null) -> void:
	name = "Breakers"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shader = preload("surf.gdshader")
	_material.set_shader_parameter("jetty",Atlas.PIER)
	_material.set_shader_parameter("tide",tide)
	_material.set_shader_parameter("rapid_field",current)
	_material.set_shader_parameter("close_breakup",fine)
	material_override = _material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _splash_mesh(fine)
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	custom_aabb = AABB(Vector3(-25.,-1.,-25.),Vector3(50.,3.,50.))
	if fine:
		if RenderingServer.get_rendering_device():
			_material.set_shader_parameter("froth_map", ImageTexture.create_from_image(preload("froth.res")))
		# Limit the denser fan to emitters within 7.5 m, plus the largest
		# displacement between the snapped origin and the viewer.
		var nearby := MultiMeshInstance3D.new()
		nearby.name = "Spindrift"
		nearby.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nearby.material_override = _material
		nearby.custom_aabb = AABB(Vector3(-15.,-1.,-15.),Vector3(30.,3.,30.))
		_close_spray = MultiMesh.new()
		_close_spray.transform_format = MultiMesh.TRANSFORM_3D
		_close_spray.use_custom_data = true
		_close_spray.mesh = _spray_mesh()
		_close_spray.instance_count = CAPACITY
		_close_spray.visible_instance_count = 0
		nearby.multimesh = _close_spray
		add_child(nearby)
	hide()

# Negative UV2.y identifies a pressurised volume. The two poles are
# shared by all sides, including at the seaward root. UV.y measures
# travel time along the curved path. VERTEX.xy encodes its cross section.
func _rollers(points: PackedVector3Array,uv: PackedVector2Array,tag: PackedVector2Array,
		indices: PackedInt32Array,forks: bool,rows: int,sides: int) -> void:
	var count:=FORKS if forks else ROLLERS
	for arm in count:
		var start:=points.size()
		var end:=start+1+rows*sides
		var label:=Vector2(0.,-1-arm-(ROLLERS if forks else 0))
		var u:=(arm+.5)/count
		for j in rows+2:
			var cap:=j==0 or j==rows+1
			var v:=float(j)/(rows+1)
			for k in (1 if cap else sides):
				var angle:=TAU*k/sides
				points.append(Vector3.ZERO if cap else Vector3(cos(angle),sin(angle),0.))
				uv.append(Vector2(u,v))
				tag.append(label)
				if cap: continue
				var a:=start+1+(j-1)*sides
				var l:=a+k
				var r:=a+(k+1)%sides
				if j==1: indices.append_array(PackedInt32Array([start,r,l]))
				if j==rows:
					indices.append_array(PackedInt32Array([end,l,r]))
				else:
					indices.append_array(PackedInt32Array([l,r,l+sides,r,r+sides,l+sides]))

func _strip(points: PackedVector3Array, uv: PackedVector2Array, tag: PackedVector2Array,
		indices: PackedInt32Array, label: int, cols: int, rows: int) -> void:
	var start := points.size()
	for j in rows+1:
		for i in cols+1:
			var param := Vector2(float(i)/cols,float(j)/rows)
			points.append(Vector3(param.x,param.y,0.))
			uv.append(param)
			tag.append(Vector2(0.,label))
			if i<cols and j<rows:
				var a := start+j*(cols+1)+i
				var b := a+cols+1
				indices.append_array(PackedInt32Array([a,b,a+1,a+1,b,b+1]))

func _splash_mesh(fine: bool) -> ArrayMesh:
	var points := PackedVector3Array()
	var uv := PackedVector2Array()
	var tag := PackedVector2Array()
	var indices := PackedInt32Array()
	_rollers(points,uv,tag,indices,false,10 if fine else 6,8 if fine else 6)
	# One continuous film, plus narrower lobes breaking away from its rim.
	for lobe in (19 if fine else 7):
		var cols := (100 if fine else 32) if lobe==0 else (6 if fine else 5)
		var rows := 12 if fine else 5
		_strip(points,uv,tag,indices,lobe,cols,rows)
	for drop in (560 if fine else 160):
		var start := points.size()
		for v in [Vector3.UP,Vector3.DOWN,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			points.append(v)
			uv.append(Vector2.ZERO)
			tag.append(Vector2(drop+1,drop%2))
		for k in OCTAHEDRON: indices.append(start+k)
	# The negative tag references an existing heavy drop. A narrow broken
	# skirt opens only when that drop descends through the moving surface.
	for j in (CROWNS if fine else 0):
		var start := points.size()
		for i in 11:
			for k in 2:
				points.append(Vector3(float(i)/10.,float(k),0.))
				uv.append(Vector2(float(i)/10.,float(k)))
				tag.append(Vector2(-1-2*j,0.))
			if i<10:
				var a := start+i*2
				indices.append_array(PackedInt32Array([a,a+1,a+2,a+2,a+1,a+3]))
	return _mesh(points,uv,tag,indices)

func _spray_mesh() -> ArrayMesh:
	var points := PackedVector3Array()
	var uv := PackedVector2Array()
	var tag := PackedVector2Array()
	var indices := PackedInt32Array()
	# The first eight rows follow the pile, the next sixteen meet the
	# displaced surface. Beaches use all 24 rows to follow the backwash.
	_strip(points,uv,tag,indices,28,52,24)
	_rollers(points,uv,tag,indices,true,12,8)
	# Small droplets use two triangles instead of eight. One bundle of
	# neighbouring trajectories detaches from each small patch of film.
	for j in FINE_DROPS:
		var start := points.size()
		for p in [Vector3(-1.,-1.,0.),Vector3(1.,-1.,0.),Vector3(-1.,1.,0.),Vector3(1.,1.,0.)]:
			points.append(p)
			uv.append(Vector2.ZERO)
			tag.append(Vector2(j+1,2.))
		indices.append_array(PackedInt32Array([start,start+1,start+2,start+2,start+1,start+3]))
	# The close batch also carries short sections of the rolled-up lip.
	# Closed rings give them a cross section even from below or end-on.
	for arc in LIP_ARCS:
		var start := points.size()
		for j in 13:
			for k in 7:
				var a := TAU*k/7.
				points.append(Vector3(cos(a),sin(a),0.))
				uv.append(Vector2((arc+.5)/LIP_ARCS,j/12.))
				tag.append(Vector2(0.,32.+arc))
				if j<12:
					var i := start+j*7+k
					var b := start+j*7+(k+1)%7
					indices.append_array(PackedInt32Array([i,i+7,b,b,i+7,b+7]))
	# Three adjoining, independently deformable icosahedra share a
	# launch time. Each pocket in the resulting raft is a closed volume.
	for packet in FOAM_PACKETS:
		var bound := packet >= FREE_PACKETS
		var along := (packet-FREE_PACKETS+.5)/BOUND_PACKETS if bound else (packet+.5)/FREE_PACKETS
		for lobe in 3:
			var start := points.size()
			for k in 12:
				var y := (1. if k%2==0 else -1.)*(1. if k>=10 else .4472136)
				var a := TAU*k/10.
				var r := .8944272 if k<10 else 0.
				points.append(Vector3(r*cos(a),y,r*sin(a)))
				uv.append(Vector2(along,lobe+3 if bound else lobe))
				tag.append(Vector2(0.,64.+packet))
			for k in 10:
				var i := start+k
				var b := start+(k+1)%10
				var c := start+(k+2)%10
				var pole := start+10+k%2
				if k%2==0: indices.append_array(PackedInt32Array([i,c,b,pole,c,i]))
				else: indices.append_array(PackedInt32Array([i,b,c,pole,i,c]))
	return _mesh(points,uv,tag,indices)

func _mesh(points: PackedVector3Array,uv: PackedVector2Array,tag: PackedVector2Array,indices: PackedInt32Array) -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_TEX_UV2] = tag
	data[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

func rebase(to: Vector2) -> void:
	_origin = to
	_material.set_shader_parameter("origin",to)
	if _anchor.is_finite(): _place()

func _place() -> void:
	var offset := _anchor-_origin
	position = Vector3(offset.x,0.,offset.y)

func _emit(at: Vector2, inland: Vector2, span: float, grade: float) -> void:
	var delta := at-_anchor
	if _used>=CAPACITY or delta.length_squared()>REACH*REACH: return
	var pos := Vector3(delta.x,0.,delta.y)
	multimesh.set_instance_transform(_used,Transform3D(Basis.IDENTITY,pos))
	multimesh.set_instance_custom_data(_used,Color(inland.x,inland.y,span,grade))
	if _close_spray and delta.length_squared()<10.5*10.5:
		_close_spray.set_instance_transform(_near_count,Transform3D(Basis.IDENTITY,pos))
		_close_spray.set_instance_custom_data(_near_count,Color(inland.x,inland.y,span,grade))
		_near_count += 1
	_used += 1

func _pile_has_water(at: Vector2,bottom: Image) -> bool:
	# Reject piles entirely above the reach of a crest on the landward
	# end of the pier. Use both bracketing soundings to keep sloping banks.
	var n := bottom.get_width()
	var cell := Vector2i((at/CELL).floor())
	var v := posmod(cell.y,n)
	return minf(bottom.get_pixel(posmod(cell.x,n),v).r,bottom.get_pixel(posmod(cell.x+1,n),v).r)<.52

func _coast(p: Vector2, h0: float, hx: float, hz: float, step: float) -> void:
	# Intersect the same two triangles as Terrain.faces with mean sea level.
	if minf(h0,minf(hx,hz))>=0. or maxf(h0,maxf(hx,hz))<0.: return
	var grade := Vector2(hx-h0,hz-h0)/step
	var slope := grade.length()
	if slope<.073: return
	var ends := PackedVector2Array()
	if (h0<0.)!=(hx<0.): ends.append(p+Vector2(step*h0/(h0-hx),0.))
	if (h0<0.)!=(hz<0.): ends.append(p+Vector2(0.,step*h0/(h0-hz)))
	if (hx<0.)!=(hz<0.): ends.append(p+Vector2(step,0.).lerp(Vector2(0.,step),hx/(hx-hz)))
	var length_m := ends[0].distance_to(ends[1])
	if length_m<.07: return
	var parts := ceili(length_m/1.63)
	for j in parts:
		_emit(ends[0].lerp(ends[1],(j+.5)/parts),grade/slope,length_m/parts,slope)

func refresh(focus: Vector2, survey: Vector2, bottom: Image, force := false) -> void:
	# Do not wrap an out-of-range survey into a different patch of coast.
	if not survey.is_finite() or focus.distance_squared_to(survey)>136.*136.:
		hide()
		_anchor = Vector2.INF
		return
	var centre := focus.snapped(Vector2.ONE*CELL)
	if not force and _anchor==centre: return
	_anchor = centre
	_place()
	_used = 0
	_near_count = 0
	if absf(centre.x-Atlas.PIER.x)<42. and absf(centre.y-Atlas.PIER.y-64.)<90.:
		for j in 17:
			var span := 4.64 if j<12 else 14.8
			for side: float in [-1.,1.]:
				var at := Atlas.PIER+Vector2(span*side,8.*j)
				if _pile_has_water(at,bottom): _emit(at,Vector2.ZERO,0.,-1.)
	var n := bottom.get_width()
	for j in range(-RADIUS,RADIUS):
		var z := int(centre.y)/CELL+j
		var v := posmod(z,n)
		var w := posmod(z+1,n)
		for i in range(-RADIUS,RADIUS):
			var x := int(centre.x)/CELL+i
			var s := posmod(x,n)
			var t := posmod(x+1,n)
			var a := bottom.get_pixel(s,v).r
			var b := bottom.get_pixel(t,v).r
			var c := bottom.get_pixel(s,w).r
			var d := bottom.get_pixel(t,w).r
			var p := Vector2(x,z)*CELL
			_coast(p,a,b,c,CELL)
			_coast(p+Vector2.ONE*CELL,d,c,b,-CELL)
	multimesh.visible_instance_count = _used
	if _close_spray: _close_spray.visible_instance_count = _near_count
	visible = _used>0
