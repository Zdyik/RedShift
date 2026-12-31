extends MultiMeshInstance3D
## Nearby alluvial gravel. One patch for each two-metre pair of terrain
## triangles. The four heights are enough to seat every pebble exactly.
const WIDTH := 7
const SURFACE := "res://assets/water/bed/ganges_river_pebbles_"
var ground: Node3D
var _anchor := Vector2.INF
var _origin := Vector2.INF
var _eye := Vector3.INF
var _look := Vector3.ZERO
var _material := ShaderMaterial.new()

func _ready() -> void:
	ground = get_parent()
	_material.shader = preload("river_gravel.gdshader")
	_material.set_shader_parameter("stone",preload("materials/mossy_rock_diff_1k.jpg"))
	_material.set_shader_parameter("pores",preload("materials/mossy_rock_nor_gl_1k.jpg"))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _alluvium()
	multimesh.instance_count = WIDTH*WIDTH
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	extra_cull_margin = 2.

func _process(_dt: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera or not ground.is_visible_in_tree(): return
	var eye := camera.global_position
	if eye.y>3.6:
		if visible: hide()
		return
	var at: Vector2 = (Vector2(eye.x,eye.z)*.5).floor()*2.+ground.offset
	var view := -camera.global_basis.z
	if at==_anchor and _origin==ground.offset and _eye.distance_to(eye)<.42 and view.dot(_look)>.988:
		visible = multimesh.visible_instance_count>0
		return
	var count := 0
	var loaded := true
	var low := 0.
	for j in WIDTH:
		for i in WIDTH:
			var pos := at+Vector2(i-3,j-3)*2.
			var k := Vector3i(floori(pos.x/64.)*64,floori(pos.y/64.)*64,64)
			var tile: Node3D = ground.tiles.get(k)
			if not tile:
				loaded = false
				continue
			var field: PackedFloat32Array = tile.get_meta("h")
			var index := (int(pos.y-k.y)/2+1)*35+int(pos.x-k.x)/2+1
			var h := Color(field[index],field[index+1],field[index+35],field[index+36])
			var floor_y := minf(minf(h.r,h.g),minf(h.b,h.a))
			if floor_y>-.035: continue
			var near_y:=minf(.0,maxf(maxf(h.r,h.g),maxf(h.b,h.a)))
			# Cull whole patches behind the camera and beyond the vertex
			# shader's fade, allowing for the movement between updates.
			var delta:=Vector3(pos.x-ground.offset.x+1.,(floor_y+near_y)*.5,pos.y-ground.offset.y+1.)-eye
			var radius:=1.57+.5*(near_y-floor_y)
			if delta.length()>6.1+radius or view.dot(delta)<-1.76-radius: continue
			low = minf(low,floor_y)
			var origin := Vector3(pos.x-at.x,0.,pos.y-at.y)
			multimesh.set_instance_transform(count,Transform3D(Basis.IDENTITY,origin))
			multimesh.set_instance_custom_data(count,h)
			count += 1
	if loaded:
		_anchor = at
		_eye = eye
		_look = view
	_origin=ground.offset
	_material.set_shader_parameter("atlas_offset",_origin)
	var local: Vector2 = at-ground.offset
	position = Vector3(local.x,0.,local.y)
	multimesh.visible_instance_count = count
	if count>0: custom_aabb = AABB(Vector3(-6.3,low-.45,-6.3),Vector3(14.6,1.1-low,14.6))
	visible = count>0

# Dart throwing on a torus keeps the clearances across the tile seams.
# Start with the largest fragments. Fine chips fill only the interstices.
func _alluvium() -> ArrayMesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=927312
	var disks := PackedVector3Array()
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for trial in 410:
		var radius:=rng.randf_range(.075,.139) if trial<32 else rng.randf_range(.017,.064)
		var p:=Vector2(2.*rng.randf(),2.*rng.randf())
		var clear:=true
		for d in disks:
			var diff:=(Vector2(d.x,d.y)-p).abs()
			diff=diff.min(Vector2.ONE*2.-diff)
			if diff.length_squared()<.80*(radius+d.z)*(radius+d.z):
				clear=false
				break
		if not clear: continue
		disks.append(Vector3(p.x,p.y,radius))
		var large:=radius>.07
		var sides:=11 if large else 8
		var rows:=4 if large else 3
		var axes:=Vector3(1.,rng.randf_range(.32,.79),rng.randf_range(.56,.96))*radius
		var roll:=Basis(Vector3.UP,rng.randf()*TAU)
		var split:=(roll*Vector3(.48,.65,.57)).normalized()
		var hard:=rng.randf_range(.53,.95)
		var start:=v.size()
		var first:=indices.size()
		for row in rows+1:
			var t:=lerpf(-.54,.5*PI,(row+.0)/(rows+.16))
			for k in sides:
				var angle:=(k+.29*(row%2)+rng.randf_range(-.06,.06))*TAU/sides
				var dir:=Vector3(cos(angle)*cos(t),sin(t),sin(angle)*cos(t))
				var point:=dir*rng.randf_range(.91,1.09)
				point-=split*maxf(.0,point.dot(split)-hard)
				point.y+=.08*point.z-.09*point.x
				v.append(roll*(point*axes))
				n.append((roll*(dir/axes)).normalized()*.45)
				uv.append(p)
				var a:=start+row*sides+k
				var b:=start+row*sides+(k+1)%sides
				if row<rows:
					indices.append_array(PackedInt32Array([a,b,b+sides,a,b+sides,a+sides]))
				else:
					indices.append_array(PackedInt32Array([a,b,start+(rows+1)*sides]))
		v.append(Vector3.UP*axes.y)
		n.append(Vector3.UP)
		uv.append(p)
		for i in range(first,indices.size(),3):
			var a:=indices[i]
			var b:=indices[i+1]
			var c:=indices[i+2]
			var normal:=(v[c]-v[a]).cross(v[b]-v[a]).normalized()
			n[a]+=normal
			n[b]+=normal
			n[c]+=normal
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	for j in n.size(): n[j]=n[j].normalized()
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_NORMAL]=n
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,_material)
	_grounding(disks)
	return mesh

# A nearest-centre lookup generated from the same packing as the geometry.
# The fragment shader can shade contact beyond each silhouette without
# projecting a decal through the water, even with shadows disabled.
func _grounding(disks: PackedVector3Array) -> void:
	const N := 160
	var seeds:=Image.create_empty(N,N,false,Image.FORMAT_RGBAH)
	var score:=PackedFloat32Array()
	score.resize(N*N)
	score.fill(8.)
	for d in disks:
		var mid:=Vector2(d.x,d.y)*(.5*N)
		var span:=ceili(.92*N*d.z)
		for j in range(int(mid.y)-span,int(mid.y)+span+1):
			for i in range(int(mid.x)-span,int(mid.x)+span+1):
				var id:=posmod(i,N)+N*posmod(j,N)
				var r:=mid.distance_squared_to(Vector2(i+.5,j+.5))/pow(d.z*.5*N,2.)
				if r>=score[id]: continue
				score[id]=r
				seeds.set_pixel(posmod(i,N),posmod(j,N),Color(d.x*.5,d.y*.5,d.z,1.))
	ground.surface.set_shader_parameter("pebble_sites",ImageTexture.create_from_image(seeds))
