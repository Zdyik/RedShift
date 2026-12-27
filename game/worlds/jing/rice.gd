extends RefCounted
## Close-up rice for the level beds. A batch spans one terrain tile. Twelve
## independently bowed sheaves share two painted silhouettes and one draw.
const GRID := 43
const CELL := 64./GRID
const Y := Vector3.UP
var _mesh: ArrayMesh
var _stack: ArrayMesh
var _rng := RandomNumberGenerator.new()

func populate(key: Vector2i,start: Vector2,lod: int,parent: Node3D,atlas,ground) -> void:
	if lod!=0: return
	var centre := start+Vector2.ONE*32.
	var site: Dictionary = atlas.sites[atlas.cell(centre)]
	if not site.rice: return
	var r := ((centre-Vector2(site.pos))*Vector2(1.,.89)).length()
	if r>433. or r<68.: return
	if atlas.photo: _harvest(key,start,parent,site,atlas,ground)
	_rng.seed = hash(key)+118174
	var stalks: Array[Transform3D] = []
	var variation := PackedColorArray()
	for j in GRID:
		for i in GRID:
			var local := (Vector2(i+.5,j+.5)+Vector2(_rng.randf()-.5,_rng.randf()-.5)*.42)*CELL
			var p := start+local
			var level: float = atlas.terrace(p-site.pos)
			var lip := fposmod(level,1.)
			if lip>.747 or lip<.025: continue
			var strength: float = atlas.field(site,p)
			if strength<.71: continue
			var h: float = ground.height(p)
			# The texture atlas is analytic, the land is triangulated. Trim
			# isolated sheaves when a steep terrace lip crosses a triangle.
			var dx := 0.
			var dz := 0.
			if strength<.98 or lip<.09 or lip>.61:
				dx = ground.height(p+Vector2.RIGHT)-h
				dz = ground.height(p+Vector2.DOWN)-h
			if dx*dx+dz*dz>.275: continue
			var season := .5+.48*sin(floorf(level)*2.7+.4)
			var vigour := _rng.randf_range(.88,1.17)*smoothstep(.6,.9,strength)
			var basis := Basis(Vector3.UP,_rng.randf()*TAU)
			var sample_tint := _rng.randf()
			if atlas.photo:
				# Leave gaps over the feeder ditches in rice_land.gdshaderinc.
				var strip := floorf(level)
				var plot := (p.x*.81+p.y*.58+4.7*sin(p.x*.076-p.y*.033))/34.+.47*sin(strip*1.79)
				var bank := absf(fposmod(plot+.5,1.)-.5)
				if bank<.028 or lip>.647: continue
				var wet := .46+.31*cos(floorf(plot)*2.34+strip*4.)
				var age := .5+.26*sin(strip*2.7+.4)+.25*sin(3.81*floorf(plot)+strip*1.21)
				if wet>.68 and age<.41: continue
				var drifts := sin(p.x*.28+p.y*.22)+.54*sin(p.y*.68-p.x*.29)
				season = clampf(.5+.26*sin(strip*2.7+.4)+.25*sin(3.81*floorf(plot)+strip*1.21)+.081*drifts,.04,.98)
				vigour *= (.95+.062*drifts)*(.58+.42*smoothstep(.02,.17,minf(lip,.75-lip)))
				vigour *= .73+.27*smoothstep(.013,.04,bank)
			basis = Basis(Quaternion(Y,Vector3(-dx,1.,-dz).normalized()))*basis
			stalks.append(Transform3D(basis*Basis.from_scale(Vector3(1.,vigour,1.)),Vector3(local.x,h,local.y)))
			variation.append(Color(season,sample_tint,0,1))
	if stalks.is_empty(): return
	if not _mesh: _mesh = _build(atlas.photo)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = _mesh
	batch.instance_count = stalks.size()
	for i in stalks.size():
		batch.set_instance_transform(i,stalks[i])
		batch.set_instance_custom_data(i,variation[i])
	var layer := MultiMeshInstance3D.new()
	layer.name = "Rice"
	layer.multimesh = batch
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layer.visibility_range_end = 107.
	parent.add_child(layer)

# Group sheaves around a drying pole on the flat side of a bund. Ground
# checks sample actual streamed triangles, including across tile borders.
func _harvest(key: Vector2i,start: Vector2,parent: Node3D,site: Dictionary,atlas,ground) -> void:
	_rng.seed = hash(key)+654
	var poses: Array[Transform3D] = []
	for i in 60:
		var local := Vector2(_rng.randf(),_rng.randf())*64.
		var p := start+local
		if atlas.field(site,p)<.975: continue
		var q: Vector2 = p-site.pos
		if q.distance_squared_to(Vector2(155.,184.))<49.: continue
		var t: float = atlas.terrace(q)
		var lip := fposmod(t,1.)
		if lip<.24 or lip>.588: continue
		var plot := (p.x*.81+p.y*.58+4.7*sin(p.x*.076-p.y*.033))/34.+.47*sin(floorf(t)*1.79)
		var age := .5+.26*sin(floorf(t)*2.7+.4)+.25*sin(3.81*floorf(plot)+floorf(t)*1.21)
		if age < .59: continue
		var y: float = ground.height(p)
		var uneven := false
		for dir in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
			if absf(ground.height(p+dir*1.05)-y)>.105: uneven = true
		if uneven: continue
		var b := Basis(Y,_rng.randf()*TAU).scaled(Vector3.ONE*_rng.randf_range(.69,1.18))
		poses.append(Transform3D(b,Vector3(local.x,y-.092,local.y)))
		if poses.size()>=4: break
	if poses.is_empty(): return
	if not _stack:
		var kit := preload("res://scripts/relay_forge.gd").new()
		kit.paint(Color("6c472a"),.89)
		kit.rod(-Y*.15,Y*2.35,.054,.037,8)
		for i in 8:
			var turn := Basis(Y,i*TAU/8.)
			var base := turn.z*.61
			var head := turn.z*.156+Y*1.32
			kit.paint(Color("b28442").darkened(.14*absf(sin(4.22*i))),.91)
			kit.rod(base,head,.272,.108,8)
			kit.rod(head,head+Y*(.31+.092*sin(i*4.)),.087,.193,7)
			for j in 7:
				var offset := turn.x*(j-3)*.066+turn.z*.22
				kit.paint(Color("d0a959").darkened(.22*absf(cos(i*13.+j))),.87)
				kit.rod(base+offset,head+offset*.41,.037,.018,3,false)
		kit.paint(Color("73512d"),.82)
		for h in [1.16,1.21,1.26]: kit.ring(Y*h,Y,.342-(h-1.16)*.32,.022,16,4)
		_stack = kit.mesh()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = .9
		_stack.surface_set_material(0,mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _stack
	mm.instance_count = poses.size()
	for i in poses.size(): mm.set_instance_transform(i,poses[i])
	var layer := MultiMeshInstance3D.new()
	layer.name = "DryingPoles"
	layer.multimesh = mm
	parent.add_child(layer)

func _build(photo := false) -> ArrayMesh:
	var v := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	for k in 12:
		var angle := k*2.39996
		var d := Vector3(cos(angle),0,sin(angle))
		var root := d*(.107+.059*k)
		var side := Y.cross(d).rotated(Y,.58*sin(k*3.6))
		var height := 1.04+.16*sin(4.3*k)
		var steps := 3 if photo else 2
		for row in steps+1:
			var t := float(row)/steps
			var a := root+Y*(height*t-.16)+d*(.157*t*t)
			var n := Y+d*(.19+.29*t)
			var span := side
			if photo:
				span = side.rotated(Y,.68*sin(k*1.21)*t)
				a += d*.11*t*t+Y*(.098*sin(PI*t)-.06*t*t)
				n += d*.28*sin(t*PI)
			var base := v.size()
			if row<steps:
				index.append_array(PackedInt32Array([base,base+2,base+1,base+1,base+2,base+3]))
			for s: float in [-1.,1.]:
				v.append(a+span*s*.44)
				normals.append((n+s*span*.23).normalized())
				uv.append(Vector2((k%2)*.5+.25+s*.247,1.-t))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = index
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat := ShaderMaterial.new()
	mat.shader = preload("rice.gdshader")
	mat.set_shader_parameter("photo",photo)
	mat.set_shader_parameter("panicles",_paint())
	result.surface_set_material(0,mat)
	return result

# The red channel stores shade, green distinguishes seed grains from foliage.
# Draw each arching head from the stem outwards, painting paired grains along
# its drooping rachis. Packed masks keep the cutout inexpensive in thick fields.
func _paint() -> ImageTexture:
	var sheet := Image.create_empty(768,512,false,Image.FORMAT_RGBA8)
	_rng.seed = 613
	for tile in 2:
		for plant in 13:
			var lean := _rng.randf_range(-38.,38.)
			var x := tile*384.+_rng.randf_range(91.,293.)
			var root := Vector2(x,512)
			var stalk := root+Vector2(lean+_rng.randf_range(-46.,46.),-_rng.randf_range(310.,447.))
			var shade := _rng.randf_range(.47,.89)
			_stroke(sheet,root,stalk,2.,Color(shade,0,0))
			for i in 5:
				var at := root.lerp(stalk,_rng.randf_range(.18,.74))
				var side := -1. if i%2 else 1.
				var end := at+Vector2(side*_rng.randf_range(36.,101.),-_rng.randf_range(64.,161.))
				var bend := at.lerp(end,.47)-Vector2(side*25.,95.)
				var prev := at
				for j in range(1,8):
					var t := j/7.
					var q := at.lerp(bend,t).lerp(bend.lerp(end,t),t)
					_stroke(sheet,prev,q,3.8*sin(.22+2.84*t),Color(shade+.12*t,0.,0.))
					prev = q
			var dir := -1. if plant%2 else 1.
			var last := stalk
			var run := dir*_rng.randf_range(43.,81.)
			var arc := _rng.randf_range(111.,173.)
			for j in range(1,16):
				var t := j/15.
				var q := stalk+Vector2(run*t,arc*t*t-121.*t)
				_stroke(sheet,last,q,1.5,Color(.69,.53,0))
				for side: float in [-1.,1.]:
					var start := q+Vector2(side*_rng.randf_range(2.,6.),2.)
					var tip := start+Vector2(side*3.+dir*2.,_rng.randf_range(7.,13.))
					_stroke(sheet,q,start,1.,Color(.53,1.,0.))
					_stroke(sheet,start,tip,2.,Color(_rng.randf_range(.34,.86),1.,0.))
				last = q
	sheet.generate_mipmaps()
	return ImageTexture.create_from_image(sheet)

func _stroke(sheet: Image,a: Vector2,b: Vector2,width: float,c: Color) -> void:
	var n := maxi(1,ceili(a.distance_to(b)))
	var w := int(width)
	var size := Vector2i.ONE*(1+2*w)
	for i in n:
		var p := Vector2i(a.lerp(b,float(i)/n))-Vector2i(w,w)
		if posmod(p.x,384)<5 or posmod(p.x,384)>371 or p.x<0 or p.x>758: continue
		if p.y>0 and p.y<503: sheet.fill_rect(Rect2i(p,size),c)
