extends RefCounted
## Animated light sculptures in normalized units. A school shares one surface
## per species, including its eyes, fins and ribbons. Forward is -Z.
const MANTA := 0
const JELLY := 1
static var _meshes: Dictionary[int, ArrayMesh] = {}

func place(parent: Node3D, kind: int, centre: Vector3, yaw: float, size: float, phase: float) -> void:
	if not _meshes.has(kind):
		_meshes[kind] = Sculpture.new().weave(kind)
	var animal := MeshInstance3D.new()
	animal.name = "TideRay" if kind == MANTA else "SeaNettle"
	animal.mesh = _meshes[kind]
	animal.transform = Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),centre)
	animal.custom_aabb = AABB(-Vector3.ONE*.65,Vector3.ONE*1.3)
	animal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	animal.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	animal.visibility_range_end = 880.
	animal.set_instance_shader_parameter(&"tide",phase)
	parent.add_child(animal)

class Sculpture:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var coords := PackedVector2Array()
	var tissue := PackedVector2Array()
	var indices := PackedInt32Array()

	func vertex(p: Vector3, n: Vector3, u: float, v: float, organ: float, sub := 0.) -> void:
		points.append(p)
		normals.append(n)
		coords.append(Vector2(u,v))
		tissue.append(Vector2(organ,sub))

	# Stitch the last (rows+1)*(cols+1) vertices. Only surfaces with
	# changing sections need normals recovered from the adjacent rings.
	func stitch(rows: int, cols: int, smooth_rings := false) -> void:
		var stride := cols+1
		var base := points.size()-stride*(rows+1)
		for row in rows+1:
			for col in cols+1:
				var a := base+row*stride+col
				if smooth_rings:
					var u := points[a+stride if row<rows else a]-points[a-stride if row>0 else a]
					var v := points[a+1 if col<cols else a-cols+1]-points[a-1 if col>0 else a+cols-1]
					normals[a] = v.cross(u).normalized()
				if row<rows and col<cols:
					var b := a+stride
					indices.append_array(PackedInt32Array([a,b,b+1,a,b+1,a+1]))

	# Span, leading edge, trailing edge, section half-thickness. The
	# shoulder continues into each wing as one uninterrupted airfoil.
	const STATIONS := [
		Vector4(0.,-.235,.196,.062),Vector4(.018,-.235,.192,.061),
		Vector4(.036,-.234,.18,.058),Vector4(.055,-.232,.17,.054),
		Vector4(.071,-.227,.177,.05),Vector4(.082,-.222,.186,.046),
		Vector4(.091,-.213,.182,.042),Vector4(.103,-.197,.157,.038),
		Vector4(.118,-.178,.135,.034),Vector4(.133,-.167,.123,.031),
		Vector4(.15,-.16,.114,.028),Vector4(.17,-.152,.106,.025),
		Vector4(.19,-.143,.098,.022),Vector4(.21,-.133,.092,.02),
		Vector4(.23,-.122,.088,.018),Vector4(.25,-.11,.085,.016),
		Vector4(.27,-.097,.083,.014),Vector4(.29,-.084,.082,.013),
		Vector4(.31,-.071,.083,.012),Vector4(.33,-.058,.085,.011),
		Vector4(.35,-.045,.088,.01),Vector4(.37,-.032,.092,.009),
		Vector4(.39,-.018,.098,.008),Vector4(.41,-.004,.105,.007),
		Vector4(.43,.012,.112,.006),Vector4(.45,.029,.119,.005),
		Vector4(.468,.046,.124,.004),Vector4(.482,.064,.126,.003),
		Vector4(.491,.078,.123,.002),Vector4(.498,.091,.117,.0014),
		Vector4(.5,.102,.11,.0006)
	]

	func manta() -> void:
		var half := STATIONS.size()-1
		for i in range(-half,half+1):
			var form:Vector4 = STATIONS[absi(i)]
			for j in 41:
				var angle := TAU*j/40.
				var chord := .5-.5*cos(angle)
				var y := form.w*sin(angle)*(1.32-.69*chord)
				y += .010*sin(PI*chord)-.014*chord+.028*form.x
				var z := lerpf(form.y,form.z,chord)
				vertex(Vector3(form.x*signi(i),y,z),Vector3.UP,form.x*2.,chord,0,sin(angle))
		stitch(2*half,40,true)
		for side: float in [-1.,1.]:
			# Paired rolled cephalic fins at the corners of the wide mouth.
			for i in 16:
				var t := float(i)/15.
				var r := .026-.011*t
				for j in 15:
					var h := float(j)/14.
					var a := (h-.5)*(2.6+2.86*t)+1.7*t
					var p := Vector3(side*(.059+.023*sin(t*3.)-r*cos(a)),
						-.002-.039*t+.056*t*t+r*sin(a),-.192-.151*t+.021*h*t)
					vertex(p,Vector3(-side*cos(a),sin(a),0.),t,h,1)
			stitch(15,14)
			var axis := Vector3(side,.14,-.62).normalized()
			var tangent := axis.cross(Vector3.UP).normalized()
			for i in 7:
				var r := maxf(.001,i/6.)
				for j in 21:
					var a := TAU*j/20.
					var n := tangent*cos(a)+tangent.cross(axis)*sin(a)
					var p := Vector3(side*.091,.009,-.197)+n*r*.016+axis*.012*(1.-r*r)
					vertex(p,(axis+n*r).normalized(),r,a,2)
			stitch(6,20)
		# Dorsal sail and tapering whip tail.
		for i in 11:
			var t := float(i)/10.
			for j in 9:
				var f := j/8.
				var z := lerpf(.072+.097*t,.21-.041*t,f)
				vertex(Vector3(0,.012+.067*t+.008*sin(PI*f),z),Vector3.RIGHT,t,f,3)
		stitch(10,8)
		for i in 33:
			var t := i/32.
			for j in 9:
				var a := TAU*j/8.
				var n := Vector3(cos(a),sin(a),0)
				var p := Vector3(0.,-.009-.031*t,.137+.349*t)+n*(.0013+.017*pow(1.-t,4.))
				vertex(p,n,t,j/8.,4)
		stitch(32,8)

	# The outer bell curls back underneath into a scalloped, fluted rim.
	# Angles double as the radial canal coordinates in the film shader.
	const BELL := [
		Vector2(.001,.462),Vector2(.022,.461),Vector2(.044,.459),
		Vector2(.069,.455),Vector2(.094,.448),Vector2(.119,.439),
		Vector2(.144,.427),Vector2(.168,.412),Vector2(.194,.395),
		Vector2(.217,.373),Vector2(.236,.35),Vector2(.25,.325),
		Vector2(.258,.302),Vector2(.263,.279),Vector2(.264,.259),
		Vector2(.262,.239),Vector2(.259,.22),Vector2(.26,.206),
		Vector2(.255,.202),Vector2(.244,.209),Vector2(.231,.219),
		Vector2(.216,.228),Vector2(.193,.242),Vector2(.168,.255),
		Vector2(.133,.268),Vector2(.1,.275),Vector2(.058,.278),
		Vector2(.001,.278)
	]
	func nettle() -> void:
		for i in BELL.size():
			var profile: Vector2 = BELL[i]
			var fold := sin(PI*i/(BELL.size()-1.))
			for j in 129:
				var a := TAU*j/128.
				var ray := Vector3(cos(a),0.,sin(a))
				var r := profile.x+fold*(.004*cos(16.*a)+.002*cos(8.*a))
				var edge := smoothstep(.245,.203,profile.y)
				var y := profile.y+edge*(.008*cos(16.*a)+.006*cos(32.*a))+.003*fold*sin(a*5.)
				vertex(ray*r+Vector3.UP*y,ray,j/128.,i/18.,0)
		stitch(BELL.size()-1,128,true)
		# Four folded oral arms. Broad frills surround the bright stomach;
		# their edges taper to asymmetrical, twisting points.
		for i in 4:
			var a := TAU*i/4.
			var reach := .53+.052*sin(2.4*i)
			for j in 49:
				var t := j/48.
				var b := a+2.8*t+.47*sin(9.*t+a)
				var ray := Vector3(cos(b),0.,sin(b))
				var w := .071*pow(1.-t,.57)
				var centre := ray*(.045+.038*t)+Vector3.UP*(.305-reach*t)
				for k in 11:
					var s := k/5.-1.
					var curl := 1.7*s+12.*t+.65*sin(24.*t+a)
					var offset := ray*(.51+.32*sin(79.*t+a))
					offset += ray.cross(Vector3.UP)*sin(curl)+ray*cos(curl)
					var p := centre+offset*(s*w)+Vector3.UP*(.009*s*sin(65.*t+s))
					vertex(p,ray,t,s,1,a)
			stitch(48,10)
		# Staggered long and short stinging filaments, each with a
		# cylindrical cross-section so they remain visible from all sides.
		for i in 24:
			var a := TAU*(i+.28*sin(i*4.))/24.
			var reach := .697-.125*(1.-cos(i*2.41))-.123*(i%2)
			var radius := .224+.019*cos(i*4.7)
			var width := .0038 if i%2==0 else .002
			for j in 29:
				var t := float(j)/28.
				var b := a+.51*t+.13*sin(t*11.+i)*t
				var r := radius*(1.-.55*t)+.011*t*sin(18.*t+i)
				var p := Vector3(cos(b)*r,.23-t*reach,sin(b)*r)
				for k in 5:
					var c := TAU*k/4.
					var n := Vector3(cos(c),0.,sin(c))
					vertex(p+n*width*(1.-.77*t),n,t,k/4.,2,a)
			stitch(28,4)

	func weave(kind: int) -> ArrayMesh:
		var film := ShaderMaterial.new()
		if kind==MANTA:
			manta()
			film.shader = preload("res://shaders/vesper/sky_fauna_ray.gdshader")
		else:
			nettle()
			film.shader = preload("res://shaders/vesper/sky_fauna_nettle.gdshader")
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_TEX_UV] = coords
		data[Mesh.ARRAY_TEX_UV2] = tissue
		data[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh.surface_set_material(0,film)
		return mesh
