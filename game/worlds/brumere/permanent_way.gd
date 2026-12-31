extends RefCounted
## Shared track profiles in metres. The origin is always the surveyed grade,
## including for the rail section, chair, fishplate and sleeper.
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const TIE_WIDTH := .228
const BED_MAPS := {
	"aggregate": preload("nature/trackbed/gravel_stones_diff_2k.jpg"),
	"aggregate_n": preload("nature/trackbed/gravel_stones_nor_gl_2k.jpg"),
	"aggregate_arm": preload("nature/trackbed/gravel_stones_arm_2k.jpg"),
	"aggregate_h": preload("nature/trackbed/gravel_stones_disp_2k.jpg"),
}
var layout := PackedVector4Array()

func _init() -> void:
	# Position scatter, width and colour are read from one small table by
	# both geometry and ballast. No matching hash implementation on the GPU.
	for i in 256:
		var seed := hash(Vector2i(713,i))
		layout.append(Vector4((seed%13-6)*.0028,((seed>>5)%13-6)*.006,
			.219+.018*((seed>>9)%13)/13.,((seed>>15)%127)/127.))

func install(palette: Dictionary) -> void:
	if palette.has("rail_section"): return
	palette.ballast.set_shader_parameter("ties",layout)
	for key: String in BED_MAPS: palette.ballast.set_shader_parameter(key,BED_MAPS[key])
	var sleeper := Forge.new()
	sleeper.bevel(Y*.078,Vector3(TIE_WIDTH,.106,2.76),Basis.IDENTITY,.006)
	palette.meshes.rail_tie = sleeper.mesh()
	palette.meshes.rail_section = _section()
	palette.meshes.rail_chair = _chair()
	palette.meshes.rail_joint = _joint()
	palette.meshes.rail_grit = _grit()
	var chips := ShaderMaterial.new()
	chips.shader = preload("tamping.gdshader")
	chips.set_shader_parameter("aggregate",BED_MAPS.aggregate)
	chips.set_shader_parameter("aggregate_n",BED_MAPS.aggregate_n)
	palette.rail_grit = chips
	for key: String in ["rail_tie","rail_section","rail_chair","rail_joint"]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("permanent_way.gdshader")
		mat.set_shader_parameter("scars",preload("wear/Scratches001_1K-JPG_Opacity.jpg"))
		mat.set_shader_parameter("scale_map",preload("wear/SurfaceImperfections001_1K-JPG_Opacity.jpg"))
		preload("res://scripts/finish_detail.gd").bind(mat)
		mat.set_shader_parameter("piece",int({"rail_tie":0,"rail_section":1,"rail_chair":2,"rail_joint":3}[key]))
		for scan: String in ["sawn","sawn_n","flaking","flaking_n","flaking_arm"]:
			mat.set_shader_parameter(scan,palette.surface.get_shader_parameter(scan))
		palette[key] = mat

# Profile vertices are (half width, height). Flange, fillet, thin web,
# underside, gauge corner and a narrow polished crown meet edge to edge.
const PROFILE := [
	Vector2(.075,.142),Vector2(.075,.149),Vector2(.070,.152),
	Vector2(.018,.160),Vector2(.011,.166),Vector2(.011,.203),
	Vector2(.016,.208),Vector2(.034,.211),Vector2(.041,.215),
	Vector2(.041,.230),Vector2(.037,.236),Vector2(.029,.239),Vector2(.0,.240)]

func _section() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var faces := PackedInt32Array()
	var path := PackedVector2Array(PROFILE)
	for i in range(PROFILE.size()-2,-1,-1):
		path.append(Vector2(-PROFILE[i].x,PROFILE[i].y))
	for i in path.size():
		var a := path[i]
		var b := path[(i+1)%path.size()]
		var k := v.size()
		var normal := Vector3(0.,a.x-b.x,b.y-a.y).normalized()
		for p: Vector2 in [a,b]:
			v.append(Vector3(-.5,p.y,p.x))
			v.append(Vector3(.5,p.y,p.x))
			n.append(normal)
			n.append(normal)
		faces.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
	# Dark end grain is visible through the narrow expansion joint.
	for direction: float in [-1.,1.]:
		for i in PROFILE.size()-1:
			var k := v.size()
			for p: Vector2 in [PROFILE[i],PROFILE[i+1]]:
				for sign_z: float in [-1.,1.]:
					v.append(Vector3(direction*.5,p.y,p.x*direction*sign_z))
					n.append(X*direction)
			faces.append_array(PackedInt32Array([k,k+1,k+2]))
			if i<PROFILE.size()-2:
				faces.append_array(PackedInt32Array([k+1,k+3,k+2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_INDEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _chair() -> ArrayMesh:
	var f := Forge.new()
	# Sleeper top .131, sole plate .130 to .142, flange .142 to .152.
	f.bevel(Y*.136,Vector3(.176,.012,.331),Basis.IDENTITY,.002)
	for s: float in [-1.,1.]:
		var pad := Z*(s*.117)
		# Two cast shoulders, with a tapered jaw bearing on the foot.
		f.bevel(pad+Y*.15,Vector3(.068,.018,.079),Basis.IDENTITY,.003)
		f.bevel(Z*s*.077+Y*.159,Vector3(.068,.013,.062),Basis(X,-s*.082),.002)
		for hand: float in [-1.,1.]:
			var cleat := X*hand*.033
			f.box(cleat+Z*s*.107+Y*.158,Vector3(.013,.019,.091),Basis(X,s*.16))
		f.rod(pad+Y*.158,pad+Y*.164,.026,.024,10)
		f.rod(pad+Y*.163,pad+Y*.183,.0195,.0195,6)
		f.rod(pad+Y*.183,pad+Y*.186,.0195,.016,6,false)
		f.rod(pad+Y*.185,pad+Y*.19,.011,.010,7)
	return f.mesh()

func _joint() -> ArrayMesh:
	var f := Forge.new()
	for s: float in [-1.,1.]:
		f.bevel(Y*.185+Z*s*.021,Vector3(.566,.044,.021),Basis.IDENTITY,.003)
		for lip: float in [-1.,1.]:
			f.bevel(Y*(.185+.02*lip)+Z*s*.031,Vector3(.55,.008,.012),Basis.IDENTITY,.002)
		for x: float in [-.206,-.071,.071,.206]:
			var bolt := X*x+Y*.185
			f.rod(bolt+Z*s*.031,bolt+Z*s*.035,.018,.017,10)
			f.rod(bolt+Z*s*.034,bolt+Z*s*.049,.0147,.014,6)
			f.rod(bolt+Z*s*.048,bolt+Z*s*.055,.009,.008,8)
	return f.mesh()

# Short groups of angular stones partly buried along the tamped edges.
# Flat facets on the broken surfaces survive an oblique view of the bed.
func _grit() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 98173
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	# A shallow tamped bank runs under each timber, then spills past both
	# ends. Bury the perimeter below the existing 28 mm trackbed surface.
	# Capture the profile and stones together to keep the same draw call.
	var rows:=PackedVector3Array()
	var cuts:=PackedFloat32Array([-.328,-.244,-.176,-.127,-.076,.076,.127,.176,.244,.328])
	var stride:=cuts.size()
	for i in 41:
		for j in stride:
			var x:=cuts[j]+rng.randf_range(-.012,.012)
			var z:=(i-20)*.082+rng.randf_range(-.024,.024)
			var gap:=Vector2(maxf(0.,absf(x)-.108),maxf(0.,absf(z)-1.37)).length()
			var y:=lerpf(.094,.006,smoothstep(.0,.21,gap))+rng.randf_range(-.012,.013)
			rows.append(Vector3(x,y,z))
	for i in 40:
		for j in stride-1:
			var k:=i*stride+j
			var a:=rows[k]
			var b:=rows[k+1]
			var c:=rows[k+stride]
			var d:=rows[k+stride+1]
			for tri in [[a,b,c],[c,b,d]]:
				var up:Vector3=(tri[2]-tri[0]).cross(tri[1]-tri[0]).normalized()
				for pos:Vector3 in tri:
					v.append(pos)
					n.append(up.lerp(Y,.27).normalized())
					uv.append(Vector2(-1.,0.))
	for i in 84:
		var ring := PackedVector3Array()
		var radius := rng.randf_range(.024,.049)
		var peak := Vector3(.19,.81,-.16)*radius
		for j in 5:
			var angle := (j+rng.randf_range(-.21,.21))*TAU/5.
			ring.append(Vector3(cos(angle),rng.randf_range(.056,.59),sin(angle)*.83)*radius*rng.randf_range(.76,1.24))
		for j in 5:
			var a := ring[j]
			var b := ring[(j+1)%5]
			var a0 := Vector3(a.x*.41,-.036,a.z*.41)
			var b0 := Vector3(b.x*.41,-.036,b.z*.41)
			for tri in [[peak,a,b],[a,a0,b],[b,a0,b0]]:
				var normal: Vector3 = (tri[2]-tri[0]).cross(tri[1]-tri[0]).normalized()
				for pos: Vector3 in tri:
					v.append(pos)
					n.append(normal)
					uv.append(Vector2(i,radius))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = v
	data[Mesh.ARRAY_NORMAL] = n
	data[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.custom_aabb = AABB(Vector3(-.35,-.05,-1.69),Vector3(.7,.22,3.38))
	return mesh
