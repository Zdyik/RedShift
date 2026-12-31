extends RefCounted
## One articulated projection shared by all streets. Mesh units are body
## lengths, +X towards the snout and +Z towards the opposite pavement.

static var _mesh: ArrayMesh

static func place(parent: Node3D, centre: Vector3, yaw: float, length_m: float, phase: float) -> void:
	if not _mesh:
		_mesh = Weaver.new().build()
	var fish := MeshInstance3D.new()
	fish.name = "RelayKoi"
	fish.mesh = _mesh
	fish.transform = Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*length_m),centre)
	fish.custom_aabb = AABB(Vector3(-.66,-.41,-.23),Vector3(1.32,.82,.46))
	fish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fish.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	fish.visibility_range_end = 620.
	fish.set_instance_shader_parameter("spawn_phase",phase)
	parent.add_child(fish)

class Weaver:
	# Cross sections of the lips, forehead, shoulder, flank and peduncle.
	# Each station stores axial position, spine height and the two radii.
	const FORM := [
		Vector4(.47,-.017,.002,.012), Vector4(.465,-.016,.017,.035),
		Vector4(.456,-.015,.021,.039), Vector4(.45,-.014,.019,.036),
		Vector4(.437,-.01,.038,.05), Vector4(.415,-.006,.056,.065),
		Vector4(.392,.0,.071,.073), Vector4(.355,.004,.091,.081),
		Vector4(.305,.011,.113,.092), Vector4(.248,.016,.13,.098),
		Vector4(.19,.02,.14,.102), Vector4(.131,.022,.141,.099),
		Vector4(.07,.022,.131,.089), Vector4(.016,.021,.118,.078),
		Vector4(-.034,.02,.101,.065), Vector4(-.081,.019,.08,.052),
		Vector4(-.12,.017,.061,.038), Vector4(-.156,.014,.046,.03),
		Vector4(-.182,.012,.043,.026), Vector4(-.215,.008,.047,.013),
		Vector4(-.226,.008,.032,.003)
	]
	const SIDES := 32
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var parts := PackedVector2Array()
	var triangles := PackedInt32Array()

	func _vertex(pos: Vector3, normal: Vector3, s: float, t: float, part: int, flank := 0.) -> void:
		points.append(pos)
		normals.append(normal)
		uv.append(Vector2(s,t))
		parts.append(Vector2(part,flank))

	func _grid(base: int, rows: int, columns: int) -> void:
		for i in rows:
			for j in columns:
				var a := base+i*(columns+1)+j
				var b := a+columns+1
				triangles.append_array(PackedInt32Array([a,b,b+1,a,b+1,a+1]))

	func _station(i: int, phi: float) -> Vector3:
		var ring: Vector4 = FORM[clampi(i,0,FORM.size()-1)]
		return Vector3(ring.x,ring.y+sin(phi)*ring.z,cos(phi)*ring.w)

	func _body() -> void:
		for i in FORM.size():
			for j in SIDES+1:
				var phi := TAU*j/SIDES
				var along := _station(i-1,phi)-_station(i+1,phi)
				var across := _station(i,phi+.03)-_station(i,phi-.03)
				var p := _station(i,phi)
				_vertex(p,along.cross(across).normalized(),.47-p.x,phi/TAU,0)
		_grid(0,FORM.size()-1,SIDES)

	# A fan of curved, independently flexing rays. U runs along a ray,
	# V along its silk margin. Each lobe meets the body inside its skin.
	func _fan(part: int, side: float, a: Vector3, b: Vector3, tip: Vector3,
			middle: Vector3, end: Vector3, bow: Vector3) -> void:
		var first := points.size()
		var columns := 16 if part==1 else 10
		var rows := 12 if part==1 else 8
		for i in rows+1:
			var t := float(i)/rows
			for j in columns+1:
				var v := float(j)/columns
				var root := a.lerp(b,v)
				var edge := tip.lerp(middle,v).lerp(middle.lerp(end,v),v)
				var p := root.lerp(edge,t)+bow*(sin(PI*t)*(1.-v*.81))
				p.z += .005*sin(v*PI*7.)*t
				p.z *= side
				_vertex(p,Vector3.BACK,t,v,part,side)
		_grid(first,rows,columns)

	func _eye(side: float) -> void:
		var first := points.size()
		var n := Vector3(.47,.21,side).normalized()
		var across := Vector3(side,0.,-.47).normalized()
		var top := n.cross(across)
		for i in 6:
			var r := (.004 if i==0 else i*.2)
			for j in 21:
				var a := TAU*j/20.
				var radial := across*cos(a)+top*sin(a)
				var p := Vector3(.397,.018,.066*side)+n*(.014-.012*r*r)+radial*(r*.022)
				_vertex(p,(n+radial*r).normalized(),cos(a)*r,sin(a)*r,4,side)
		_grid(first,5,20)

	func _whisker(side: float, short: bool) -> void:
		var first := points.size()
		for i in 17:
			var t := i/16.
			var p := Vector3(.456,-.021,.028)
			if short:
				p+=Vector3(.012*sin(t*PI)-.069*t,-.047*t,.053*t)
			else:
				p+=Vector3(.021*sin(t*TAU*.6)-.142*t,-.103*t+.018*sin(t*TAU),.091*t)
			p.z*=side
			for edge:float in [-1.,1.]:
				_vertex(p+Vector3.UP*edge*(.0039-.0027*t),Vector3.BACK,t,edge,5,side)
		_grid(first,16,1)

	func build() -> ArrayMesh:
		_body()
		# The caudal fin has a deeply forked trailing edge and two long tips.
		for sign_y:float in [-1.,1.]:
			_fan(1,1.,Vector3(-.185,.038*sign_y,.0),Vector3(-.19,.008,.0),
				Vector3(-.502,.195*sign_y+.021,.0),Vector3(-.393,.03*sign_y,.012),
				Vector3(-.329,.008,.0),Vector3(.009,.039*sign_y,.031))
		_fan(2,1.,Vector3(.19,.14,.0),Vector3(-.131,.059,.0),
			Vector3(.104,.218,.0),Vector3(-.014,.199,.0),Vector3(-.169,.082,.0),
			Vector3(.029,.023,.019))
		for side:float in [-1.,1.]:
			_fan(3,side,Vector3(.296,-.019,.063),Vector3(.202,-.028,.053),
				Vector3(.107,-.185,.154),Vector3(.016,-.171,.14),
				Vector3(.054,-.067,.105),Vector3(.053,-.044,.022))
			_fan(3,side,Vector3(.055,-.065,.034),Vector3(-.006,-.061,.025),
				Vector3(-.074,-.168,.082),Vector3(-.111,-.132,.085),
				Vector3(-.125,-.075,.058),Vector3(.027,-.028,.012))
			_eye(side)
			_whisker(side,false)
			_whisker(side,true)
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=points
		data[Mesh.ARRAY_NORMAL]=normals
		data[Mesh.ARRAY_TEX_UV]=uv
		data[Mesh.ARRAY_TEX_UV2]=parts
		data[Mesh.ARRAY_INDEX]=triangles
		var result := ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		var film := ShaderMaterial.new()
		film.shader=preload("res://shaders/vesper/relay_koi.gdshader")
		result.surface_set_material(0,film)
		return result
