extends RefCounted
## Jointed sandstone columns. Strong beds overhang the softer, undercut layers.
## Build in local metres, then share the whole outcrop between gravity facets.
const F=preload("res://scripts/relay_forge.gd")
const Y:=Vector3.UP
const N:=41
const BEDS:=[
	Vector2(2.44,-.29),Vector2(2.30,.21),Vector2(2.01,.77),Vector2(1.99,1.13),
	Vector2(2.12,1.26),Vector2(2.06,2.),Vector2(1.86,2.14),Vector2(1.57,2.28),
	Vector2(1.39,3.59),Vector2(1.17,4.16),Vector2(1.38,4.33),Vector2(1.49,4.78),
	Vector2(1.38,4.98),Vector2(1.11,5.12),Vector2(.99,6.16),Vector2(.88,6.85),
	Vector2(1.19,7.03),Vector2(1.49,7.12),Vector2(1.53,7.82),Vector2(1.44,8.13),
	Vector2(1.16,8.28),Vector2(1.05,9.85),Vector2(.93,10.23),Vector2(.73,10.51),
	Vector2(.64,11.57),Vector2(.55,12.35),Vector2(.81,12.47),Vector2(.84,13.01),
	Vector2(.62,13.27),Vector2(.29,13.31)]
const COLOURS:=[Color("a5755b"),Color("ba896c"),Color("daa477"),Color("e9c591")]

static func material()->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_texture=preload("res://assets/surfaces/worn_rock_natural_01_diff_1k.jpg")
	m.normal_enabled=true
	m.normal_texture=preload("res://assets/surfaces/worn_rock_natural_01_nor_gl_1k.jpg")
	m.normal_scale=1.17
	m.roughness_texture=preload("res://assets/surfaces/worn_rock_natural_01_rough_1k.jpg")
	m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.uv1_triplanar=true
	m.uv1_triplanar_sharpness=4.
	m.uv1_scale=Vector3(.38,.47,.38)
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

# A shorter, broader outcrop forms the planting sockets. Its top is flush
# with the roots at 5.10 m. Long beds split around smaller weathered ledges.
const BASIN:=[
	Vector2(1.63,-.17),Vector2(1.51,.43),Vector2(1.33,.56),Vector2(1.39,.74),
	Vector2(1.17,1.18),Vector2(1.11,1.44),Vector2(1.41,1.56),Vector2(1.44,1.81),
	Vector2(1.37,2.18),Vector2(.96,2.33),Vector2(.83,2.95),Vector2(.99,3.27),
	Vector2(1.22,3.37),Vector2(1.16,3.92),Vector2(.94,4.03),Vector2(.88,4.66),
	Vector2(1.01,4.83),Vector2(.93,5.02),Vector2(.73,5.10)]
static func build(f:F,basin:=false):
	var rng:=RandomNumberGenerator.new()
	rng.seed=31889 if basin else 14777
	var strata:Array=BASIN if basin else BEDS
	var rings:=[]
	var shades:=[]
	for j in strata.size():
		var bed:Vector2=strata[j]
		var row:=PackedVector3Array()
		for i in N:
			var a:=i*TAU/N+.032*sin(i*2.37)+.016*sin(bed.y*3.+i)
			var ray:=Vector3(cos(a),0,sin(a))
			var cut:=pow(maxf(0.,cos(5.*a+.13*bed.y)),15.)
			var radius:=bed.x*(1.-cut*.23+.086*sin(3.*a+.42*bed.y)+.047*sin(i*22.1)+rng.randf_range(-.054,.054))
			var slope:=.083*cos(a)+.127*sin(a*2.+.34*bed.y)+rng.randf_range(-.043,.043)
			var offset:=Vector3(.35*sin(.56*bed.y),0.,.22*cos(.87*bed.y))
			if basin:
				offset*=.41
				slope*=.52
				if j==strata.size()-1:
					slope=0.
					offset=Vector3.ZERO
					radius=bed.x
			row.append(ray*radius+offset+Y*(bed.y+slope))
		rings.append(row)
	# Blend adjacent facets around the column but keep vertical breaks
	# across hard beds. Overhangs keep their own dark, downward normals.
	for j in strata.size()-1:
		var normals:=PackedVector3Array()
		for i in N:
			var next:=(i+1)%N
			var diagonal:Vector3=rings[j+1][next]-rings[j][i]
			var opposite:Vector3=rings[j][next]-rings[j+1][i]
			normals.append(diagonal.cross(opposite).normalized())
		shades.append(normals)
	for j in strata.size()-1:
		var tone:Color=COLOURS[[1,2,0,3,2,2,1,1,1,0,2,3,2,1,0,0,1,3,2,2,1,2,2,1,1,0,3,3,2][j]]
		for i in N:
			var next:=(i+1)%N
			var a:Vector3=rings[j][i]
			var b:Vector3=rings[j][next]
			var c:Vector3=rings[j+1][i]
			var d:Vector3=rings[j+1][next]
			var n:Vector3=shades[j][i]
			var left:Vector3=n.lerp(shades[j][posmod(i-1,N)],.425).normalized()
			var right:Vector3=n.lerp(shades[j][next],.425).normalized()
			f.paint(tone.lightened(rng.randf_range(.14,.21)).darkened(maxf(0.,-n.y)*.31))
			f._tag=0.
			var k:=f._pos.size()
			f._v(a,left,Vector2.ZERO,Vector2.ONE)
			f._v(b,right,Vector2.ZERO,Vector2.ONE)
			f._v(c,left,Vector2.ZERO,Vector2.ONE)
			f._v(d,right,Vector2.ZERO,Vector2.ONE)
			f._idx.append_array(PackedInt32Array([k,k+1,k+2,k+1,k+3,k+2]))
	var top:PackedVector3Array=rings.back()
	var centre:=Vector3.ZERO
	for pt in top:centre+=pt/N
	for i in N:
		var k:=f._pos.size()
		for pt:Vector3 in [centre,top[i],top[(i+1)%N]]:f._v(pt,Y,Vector2.ZERO,Vector2.ONE)
		f._idx.append_array(PackedInt32Array([k,k+1,k+2]))
	if basin:return
	for j in 25:
		var a:=rng.randf_range(0.,TAU)
		var r:=rng.randf_range(.068,.46)
		var p:=Vector3(cos(a),0,sin(a))*rng.randf_range(1.87,2.66)
		f.paint(COLOURS[j%4])
		f.ball(p,Vector3(r,r*.69,r*.82),6,4,Basis(Y,a)*Basis(Vector3.RIGHT,a))
