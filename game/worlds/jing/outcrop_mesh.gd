extends RefCounted
## Continuous ring loft for freestanding cliffs and the suspended terraces.
## The final row and the first share their edges with the unmodified landings.
## The side walls alone receive the displacement. Positions are in the local
## coordinate frame of the landmark, independent of the floating origin.
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var mask := PackedVector2Array()
var indices := PackedInt32Array()
var middle := PackedInt32Array()
var far := PackedInt32Array()
var fault := FastNoiseLite.new()
var _cut := false

func _init() -> void:
	fault.seed = 33654
	fault.frequency = .21
	fault.fractal_octaves = 2

static func finish() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("outcrop_surface.gdshader")
	preload("res://scripts/finish_detail.gd").bind(m)
	preload("geology.gd").mineral_maps(m)
	m.set_shader_parameter("elevation",preload("materials/forest/rock_face_disp_1k.jpg"))
	m.set_shader_parameter("marble",preload("materials/forest/marble_cliff_03_diff_2k.jpg"))
	m.set_shader_parameter("cleavage",preload("materials/forest/marble_cliff_03_nor_gl_2k.jpg"))
	m.set_shader_parameter("strata",preload("materials/forest/marble_cliff_03_disp_2k.jpg"))
	m.set_shader_parameter("weather",preload("materials/forest/marble_cliff_03_arm_2k.jpg"))
	return m

# Each band adapts to the vertical spacing of the authored rock beds. Its
# horizontal subdivision stays constant around a whole peak. No duplicate
# border, zipper or T junction occurs between strata or across the wrap.
func loft(rows: Array[PackedVector3Array], across: int, spacing: float, island := false,
		clearance := Callable()) -> void:
	var samples := rows[0].size()
	var stride := samples*across
	var lower := vertices.size()
	var row_start := lower
	var weights := PackedFloat32Array()
	var prior := PackedVector3Array()
	var prior_weight := PackedFloat32Array()
	var base_y := rows[0][0].y
	var crown_y := rows[-1][0].y if not island else base_y
	for k in rows.size():
		var ring := rows[k]
		var rim := k==0 or k==rows.size()-1
		var row := PackedVector3Array()
		row.resize(stride)
		weights.resize(stride)
		var span := 0.
		var longest := 0.
		for i in samples:
			var a := ring[i]
			var b := ring[(i+1)%samples]
			# Pull the inner samples off the long straight chord without
			# overshooting the original support points at a sharp notch.
			var ha := (b-ring[posmod(i-1,samples)])*.5
			var hb := (ring[(i+2)%samples]-a)*.5
			var strength := 0. if rim else 1.
			if strength!=0. and clearance.is_valid():
				if clearance.call(a)!=INF or clearance.call(b)!=INF: strength = 0.
			if k>0:
				var rise:=a.distance_to(rows[k-1][i])
				span+=rise
				longest=maxf(longest,rise)
			for j in across:
				var t := float(j)/across
				var v := a.lerp(b,t)
				if j>0:
					var curve := a.bezier_interpolate(a+ha/3.,b-hb/3.,b,t)
					v += (curve-v).limit_length(.52)*strength*.64
				row[across*i+j] = v
				weights[across*i+j] = strength
		if k==0:
			prior = row
			prior_weight = weights.duplicate()
			continue
		var divs := clampi(ceili(maxf(span/samples,longest*.47)/spacing),1,12)
		if not island and (ring[0].y<1. or k==1): divs = mini(divs,2)
		var first := row_start
		for s in range(0 if k==1 else 1,divs+1):
			var u := float(s)/divs
			var idx := vertices.size()
			for i in stride:
				var v := prior[i].lerp(row[i],u)
				var w := lerpf(prior_weight[i],weights[i],u)
				# Hold the old control points close to ledge props and the
				# collision cage. Let the interpolated face split further.
				if i%across==0 and (s==divs or s==0): w *= .36
				var dz := row[i]-prior[i]
				var il := posmod(i-1,stride)
				var ir := (i+1)%stride
				var along := (prior[ir]-prior[il]).lerp(row[ir]-row[il],u)
				var outward := along.cross(dz).normalized()
				if outward.is_zero_approx(): outward = Vector3.RIGHT
				# Dip the sediment in the same direction as the shader.
				var h := v.y+.08*v.x-.112*v.z
				var plane := fault.get_noise_3d(v.x*.33,h*1.39,v.z*.35)
				var notch := 1.-smoothstep(.014,.154,absf(plane+.16))
				# A second, steep joint system interrupts the bedding. Recess
				# one flank and expose the broken edge on its uphill side.
				var strike:=fault.get_noise_3d(v.x*1.42,h*.34,v.z*1.61)
				var wall:=strike+.12*plane-.08
				var cleft:=1.-smoothstep(.015,.174,absf(wall))
				var shelf:=smoothstep(-.035,.087,wall)*(1.-smoothstep(.14,.41,wall))
				var relief := .35*plane-.21*notch+.067*smoothstep(-.05,.15,plane)
				relief+=(.12*shelf-.24*cleft)*smoothstep(-.57,.22,plane+.21)
				# Tightly pinched spacings can invert if the full height
				# field is applied on a concave corner.
				var gap := minf(dz.length()/divs,along.length()*.5)
				var strength := w*(.54 if island else 1.)*smoothstep(.085,.63,gap)
				var excursion:=clampf(relief,-.41*gap,.38*gap)
				vertices.append(v+outward*excursion*strength)
				normals.append(outward)
				mask.append(Vector2(strength,1.-smoothstep(1.,8.,absf(crown_y-v.y))))
			if s!=0:
				_join(indices,row_start,idx,stride,1)
				if s%2==0 or s==divs:
					var back := idx-stride*(1 if s%2 else 2)
					_join(middle,back,idx,stride,3 if across==6 else mini(across,2))
			row_start = idx
		_join(far,first,row_start,stride,across)
		prior = row
		prior_weight = weights.duplicate()
	# Normals cross bed boundaries as well as sample boundaries. A rock
	# corner retains some of its own plane but no flat quad-wide normal.
	for at in range(lower,vertices.size(),stride):
		var prev := maxi(lower,at-stride)
		var next := mini(row_start,at+stride)
		for i in stride:
			var tangent := vertices[at+(i+1)%stride]-vertices[at+posmod(i-1,stride)]
			var axis := vertices[next+i]-vertices[prev+i]
			var n := tangent.cross(axis).normalized()
			if not n.is_zero_approx(): normals[at+i] = n

func _join(dst: PackedInt32Array,lo: int,hi: int,width: int,step: int) -> void:
	for i in range(0,width,step):
		var j := (i+step)%width
		dst.append(lo+i)
		dst.append(hi+j)
		dst.append(lo+j)
		dst.append(lo+i)
		dst.append(hi+i)
		dst.append(hi+j)

# Recess one side of the fracture and lift a broken lip on the other.
# Replace the two near triangles in place. All four perimeter edges still
# belong to the original wall, including after shader displacement. This
# avoids loose decal-like chips, extra draws and cracks on steep corners.
func break_faces() -> void:
	if _cut: return
	_cut = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 76523
	var stop := indices.size()
	var at := 0
	while at<stop:
		var start := at
		at += 6*rng.randi_range(7,31)
		var a := indices[start]
		var b := indices[start+2]
		var c := indices[start+1]
		var d := indices[start+4]
		if minf(minf(mask[a].x,mask[b].x),minf(mask[c].x,mask[d].x))<.16: continue
		if mask[a].y>.72 or mask[c].y>.72: continue
		var u := vertices[b]-vertices[a]
		var v := vertices[d]-vertices[a]
		var n := u.cross(v).normalized()
		var width := u.length()
		var rise := v.length()
		var size := minf(width,rise)
		if size<.43 or maxf(width,rise)>3.5 or absf(n.y)>.82: continue
		var back := (vertices[d]-vertices[c]).cross(vertices[b]-vertices[c]).normalized()
		if n.dot(back)<.75 or n.dot(normals[a])<.56: continue
		n = (n+back).normalized()
		var depth := clampf(size*rng.randf_range(.16,.37),.074,.36)
		var lo := rng.randf_range(.12,.42)
		var hi := minf(.89,lo+rng.randf_range(.26,.53))
		var k := vertices.size()
		var lip := rng.randf_range(.53,.94)
		var hinge:=rng.randf_range(.35,.64)
		# Two joined flakes. The intermediate shoulder stops each lip
		# from leaving a straight trapezoid across the full rock bed.
		var cuts := PackedVector3Array([
			Vector3(.08,lo,-.31),Vector3(hinge,lo-.062,-.51),
			Vector3(.88,lo+.031,.17),Vector3(.94,hi-.061,lip),
			Vector3(hinge+.03,hi+.054,1.),Vector3(.16,hi,.63)])
		for s in cuts:
			var foot := vertices[a].lerp(vertices[b],s.x)
			var head := vertices[d].lerp(vertices[c],s.x)
			vertices.append(foot.lerp(head,s.y)+n*depth*s.z)
			normals.append(n)
			mask.append(Vector2(0.,-1.))
		indices[start] = k
		indices[start+1] = k+4
		indices[start+2] = k+1
		indices[start+3] = k
		indices[start+4] = k+5
		indices[start+5] = k+4
		indices.append_array(PackedInt32Array([
			k+1,k+3,k+2,k+1,k+4,k+3,
			a,k+1,b,a,k,k+1,b,k+1,k+2,b,k+3,c,b,k+2,k+3,
			c,k+4,d,c,k+3,k+4,d,k+4,k+5,d,k,a,d,k+5,k]))

func mesh(material: ShaderMaterial) -> ArrayMesh:
	break_faces()
	var buffers := []
	buffers.resize(Mesh.ARRAY_MAX)
	buffers[Mesh.ARRAY_VERTEX] = vertices
	buffers[Mesh.ARRAY_NORMAL] = normals
	buffers[Mesh.ARRAY_TEX_UV] = mask
	buffers[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buffers,[],{.092:middle,.36:far})
	result.surface_set_material(0,material)
	return result
