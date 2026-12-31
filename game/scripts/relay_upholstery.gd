extends RefCounted
## The mahogany shell and its buttoned hide are distinct surfaces.
## Reuse a single mould across all 24 positions in the reef lounge.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK

static func _skin(u:float,v:float,back:bool)->Vector3:
	var z:=(v-.5)*.556
	var bulge:=pow(maxf(.00001,sin(PI*u)*sin(PI*v)),.46)
	if not back:
		var crown:=.061*bulge-.032*exp(-pow(3.8*(u-.56),2.)-pow(4.*(v-.5),2.))
		return Vector3(.039+1.226*u,.943+crown,z)
	var y:=.94+1.073*u
	var cut:=absf(y-1.49)-.241
	var d:=sqrt(z*z+cut*cut)
	var pinch:=exp(-d*d*136.)
	var crease:=cos(atan2(z,cut)*6.+.64)*exp(-d*14.)
	var rise:=bulge*.104-.070*pinch-.021*crease
	return Vector3(1.258+.161*(y-1.086)-rise,y,z)

static func _cover(f:F,back:bool):
	var along:=24 if back else 11
	var across:=14 if back else 8
	var start:=f._pos.size()
	for i in along+1:
		for j in across+1:
			var u:=float(i)/along
			var v:=float(j)/across
			var pt:=_skin(u,v,back)
			var a:=_skin(minf(1.,u+.012),v,back)-_skin(maxf(0.,u-.012),v,back)
			var b:=_skin(u,minf(1.,v+.016),back)-_skin(u,maxf(0.,v-.016),back)
			var n:=b.cross(a).normalized()
			f._v(pt,n,Vector2(pt.z,pt.y if back else pt.x),Vector2.ONE)
			if i>0 and j>0:
				var k:=start+i*(across+1)+j
				var l:=k-across-1
				f._idx.append_array(PackedInt32Array([l-1,k-1,k,l-1,k,l]))

static func install(parent:Node3D,spots:Array):
	var f:=F.new()
	f.paint(Color.WHITE)
	_cover(f,true)
	_cover(f,false)
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color("da7f80")
	m.albedo_texture=preload("res://assets/surfaces/fabric_leather_01_diff_1k.jpg")
	m.normal_enabled=true
	m.normal_texture=preload("res://assets/surfaces/fabric_leather_01_nor_gl_1k.jpg")
	m.normal_scale=.69
	m.roughness_texture=preload("res://assets/surfaces/fabric_leather_01_rough_1k.jpg")
	m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.roughness=.85
	m.uv1_scale=Vector3(1.48,1.48,1.)
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# Use the same tangent basis as the metre-scaled UVs on each cushion.
	var tool:=SurfaceTool.new()
	# StandardMaterial3D does not use the forge's packed byte channel.
	# SurfaceTool cannot extract those bytes when calculating tangents.
	var surface:=ArrayMesh.new()
	var arrays:=f._arrays()
	arrays[Mesh.ARRAY_CUSTOM0]=null
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	tool.create_from(surface,0)
	tool.generate_tangents()
	F.many(parent,"LeatherFacing",tool.commit(),m,spots,[],68.,false)
