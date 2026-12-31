extends RefCounted
## Broken ridges of shoveled snow. The inside toe sits on the plough line,
## the outer apron spills across the joint. Never span a marked crossing.
const Grid=preload("res://scripts/relay_detail_grid.gd")
const N:=34
const W:=8

static func _ridge()->ArrayMesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=95113
	var pts:=PackedVector3Array()
	for i in N+1:
		var x:=float(i)/N
		var end:=smoothstep(0.,.14,minf(x,1.-x))
		var crown:=(.118+.041*sin(17.*x)+.022*sin(38.*x)+rng.randf_range(-.021,.027))*end
		var depth:=.39+.07*sin(7.*x)+rng.randf_range(-.058,.04)
		var axis:=.045*sin(19.*x)+.08*cos(7.*x)
		for j in W+1:
			var t:=float(j)*2./W-1.
			var ridge:=pow(maxf(0.,1.-t*t),2.7 if t<0. else 1.23)
			var y:=ridge*(crown+rng.randf_range(-.019,.012))-.014
			pts.append(Vector3((x-.5)*6.7+rng.randf_range(-.065,.065),y,axis+depth*t))
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N+1:
		for j in W+1:
			var index:=i*(W+1)+j
			var pt:=pts[index]
			mesh.set_uv(Vector2(pt.x,pt.z)*.51)
			mesh.set_color(Color("e3ebed").darkened(.12*(1.-smoothstep(.0,.092,pt.y))))
			mesh.add_vertex(pt)
			if i>0 and j>0:
				for k:int in [index-W-2,index-1,index,index-W-2,index,index-W-1]:mesh.add_index(k)
	mesh.generate_normals()
	mesh.generate_tangents()
	return mesh.commit()

static func install(host:Node3D,main:Array,avenues:Array):
	var poses:=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=62740
	for road in [main,avenues]:
		var wide:bool=road.size()==main.size()
		for frame:Transform3D in road:
			for side:float in [-1.,1.]:
				var z:=8.67 if wide else 2.39
				for x:float in [-39.,-30.,-18.,-9.,11.,20.,31.,41.]:
					if rng.randf()<.23:continue
					var at:=Vector3(x+rng.randf_range(-1.9,1.9),.036,side*(z+rng.randf_range(-.052,.056)))
					var scale:=Vector3(rng.randf_range(.52,1.24),rng.randf_range(.49,1.22),1.28 if wide else .86)
					var tr:=frame.translated_local(at).rotated_local(Vector3.UP,PI if side<0. else 0.)
					poses.append(tr.scaled_local(scale))
	var m:=StandardMaterial3D.new()
	m.albedo_texture=preload("res://assets/surfaces/snow_02_diff_1k.jpg")
	m.normal_enabled=true
	m.normal_texture=preload("res://assets/surfaces/snow_02_nor_gl_1k.jpg")
	m.roughness_texture=preload("res://assets/surfaces/snow_02_rough_1k.jpg")
	m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	Grid.many(host,"Snowbanks",_ridge(),m,poses,[],64.,true,.0,83.)
