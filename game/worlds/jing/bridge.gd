extends Node3D
## Five elliptical spans. Local zero is the height of the two riverbanks.
## The walking surface and its physics use the same strip of two-metre bays.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const EDGE := 6.5
const RAIL := 6.2
const SPRING := -4.48
const Stonework = preload("bridge_masonry.gd")
const BridgeIndices = preload("bridge_indices.gd")
enum { PAVING, MASONRY, VOUSSOIR, MARBLE, TRIM, VERMILION, BRASS, BRONZE, SILK, FRINGE }
const TONES := [
	"acaba0","767773","a7a69b","d0c9b6","858678",
	"993330","d09a46","423c34","fa3c19","c52119"
]
var _paint := PackedColorArray()
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _colors := PackedColorArray()
var _joints := PackedVector2Array()
var _indices := PackedInt32Array()
var _profiles: BridgeIndices
var _collision := PackedVector3Array()
var _photo := false

static func rise(z: float) -> float:
	return .10 + 2.35*maxf(0.,1.-z*z/4096.)

var mat := ShaderMaterial.new()

func build(style: int, photo := false) -> void:
	_photo = photo
	if photo: _profiles = BridgeIndices.new()
	for i in TONES.size():
		var c := Color(TONES[i])
		if style == 1 and i <= TRIM:
			c = c.lerp(Color("91a3a4"),.24)
		c.a = i/255.
		_paint.append(c)
	_deck()
	# For every gap, the intrados, its facing stones and the spandrels
	# follow the same ellipse. Piers extend down into the riverbed.
	_arch(0.,12.)
	for side in [-1.,1.]:
		_arch(side*24.5,9.5)
		_arch(side*44.,7.)
		_pier(side*13.5,3.)
		_pier(side*35.5,3.)
		_pier(side*57.5,13.)
		_parapet(side)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _v
	data[Mesh.ARRAY_NORMAL] = _n
	data[Mesh.ARRAY_COLOR] = _colors
	if photo: data[Mesh.ARRAY_TEX_UV] = _joints
	data[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],_profiles.finish(_indices) if _profiles else {})
	_profiles=null
	mat.shader = preload("res://worlds/jing/bridge.gdshader")
	if photo:
		mat.set_shader_parameter("photo",true)
		preload("res://scripts/finish_detail.gd").bind(mat)
		preload("workshop.gd").bind(mat)
		preload("workshop.gd").bind_prints(mat,["quarry_sheet"])
		mat.set_shader_parameter("lantern_sheet",preload("materials/artisan/lamps.png"))
		mat.set_shader_parameter("stone",load("res://assets/surfaces/concrete_floor_diff_1k.jpg"))
		mat.set_shader_parameter("stone_normal",load("res://assets/surfaces/concrete_floor_nor_gl_1k.jpg"))
		mat.set_shader_parameter("blocks",preload("materials/scans/stone_wall_diff_1k.jpg"))
		mat.set_shader_parameter("block_n",preload("materials/scans/stone_wall_nor_gl_1k.jpg"))
	mesh.surface_set_material(0,mat)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	add_child(visual)
	const Jets = preload("breaking_water.gd")
	var rapids := Jets.attach(self,Jets.new().build(Jets.PIER),AABB(Vector3(-11.,-.3,-39.),Vector3(7.,1.1,78.)))
	rapids.position.y = -4.
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(_collision)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collider)
	add_child(body)
	_v.clear()
	_n.clear()
	_colors.clear()
	_joints.clear()
	_indices.clear()
	_collision.clear()

func _solid(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_collision.append_array(PackedVector3Array([a,c,b,a,d,c]))

# Points wind anticlockwise as seen from outside.
func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, finish: int, solid := false, wedge := false) -> void:
	var n := (c-a).cross(d-b).normalized()
	var k := _v.size()
	_v.append_array(PackedVector3Array([a,b,c,d]))
	if _photo:
		if wedge:
			# Measure joints against the actual wedge, including the keystone.
			var half := .25*(a.distance_to(b)+d.distance_to(c))
			_joints.append_array(PackedVector2Array([Vector2(-half,0),Vector2(half,0),
				Vector2(half,.55),Vector2(-half,.55)]))
	for i in 4:
		if _photo and not wedge: _joints.append(Vector2.ZERO)
		_n.append(n)
		_colors.append(_paint[finish])
	_indices.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+2]))
	if solid:
		_solid(a,b,c,d)

func _box(center: Vector3, size: Vector3, finish: int, pitch := 0., roll := 0.) -> void:
	var b := Basis(X,pitch)*Basis(Z,roll)
	var r := b.x*size.x
	var u := b.y*size.y
	var f := -b.z*size.z
	var p := center-(r+u+f)*.5
	_face(p,p+r,p+r+u,p+u,finish)
	_face(p+f+r,p+f,p+f+u,p+r+f+u,finish)
	_face(p+u,p+u+r,p+u+r+f,p+u+f,finish)
	_face(p+f,p+r+f,p+r,p,finish)
	_face(p+r,p+r+f,p+r+f+u,p+r+u,finish)
	_face(p+f,p,p+u,p+f+u,finish)

func _ring(at: Vector3, h: float, r0: float, r1: float, finish: int, n := 8) -> void:
	var prev := X
	for i in range(1,n+1):
		var a := TAU*i/n
		var d := Vector3(cos(a),0,sin(a))
		_face(at+prev*r0,at+Y*h+prev*r1,at+Y*h+d*r1,at+d*r0,finish)
		prev = d

# Turn a radius/height profile. Neighbouring rows share vertices, while
# the closing column duplicates only the UV seam. Keep the stone and silk
# in the bridge's single mesh and leave the walking collision untouched.
func _turned(at: Vector3, profile: Array[Vector2], finish: int, sides: int) -> void:
	var start := _v.size()
	var first := _indices.size()
	var step := sides+1
	var extent := profile[-1].y-profile[0].y
	for row in profile.size():
		var section := profile[row]
		var slope := profile[mini(row+1,profile.size()-1)]-profile[maxi(row-1,0)]
		var v := (section.y-profile[0].y)/extent
		for j in step:
			var a := TAU*(j%sides)/sides
			var ray := Vector3(cos(a),0,sin(a))
			var normal := (ray*slope.y-Y*slope.x).normalized()
			var radius := section.x
			var lift:=.0
			if finish==MARBLE:
				# Alternating petals emerge from the carved neck. The cuts
				# spiral into the tip but leave the bearing and collar true.
				var phase:=6.*a+v*1.28+.38*cos(at.x+at.z)
				var carved:=smoothstep(.21,.38,v)*(1.-smoothstep(.75,1.,v))
				radius*=1.+carved*(.126*cos(phase)+.02*sin(3.*a+at.z))
				lift=carved*(.023*cos(phase-.52)+.005*sin(a*4.+at.z))
				normal=(normal+ray.cross(Y)*(.68*carved*sin(phase))).normalized()
			if finish==SILK:
				# The paper pulls in slightly between the twelve stays.
				radius *= 1.-.018*sin(PI*v)*(.5-.5*cos(12.*a))
				normal = (normal+Y.cross(ray)*(.094*sin(PI*v)*sin(12.*a))).normalized()
			_v.append(at+ray*radius+Y*(section.y+lift))
			_n.append(normal)
			_colors.append(_paint[finish])
			_joints.append(Vector2(float(j)/sides,v) if finish==SILK else Vector2.ZERO)
			if row==0 or j==0: continue
			var k := start+(row-1)*step+j-1
			if section.x>0.:
				_indices.append_array(PackedInt32Array([k,k+step+1,k+step]))
			_indices.append_array(PackedInt32Array([k,k+1,k+step+1]))
	if _profiles: _profiles.turn(_indices,first,start,sides,profile)

func _deck() -> void:
	for z in range(-64,64,2):
		var a := Vector3(0,rise(z),z)
		var b := Vector3(0,rise(z+2),z+2)
		var right := X*EDGE
		_face(a+right,a-right,b-right,b+right,PAVING,true)
		if z == -64:
			_face(a-right,a+right,a+right-Y*.31,a-right-Y*.31,TRIM,true)
		if z == 62:
			_face(b+right,b-right,b-right-Y*.31,b+right-Y*.31,TRIM,true)
		for side in [-1.,1.]:
			var p: Vector3 = a+right*side
			var q: Vector3 = b+right*side
			_face(p,q,q-Y*.31,p-Y*.31,TRIM,true)
			# The post line sits entirely over this solid curb. Model the
			# railing as a continuous collision band to prevent snagging.
			var u := Y*1.16
			var w: Vector3 = X*.59*side
			_solid(p-w,q-w,q-w+u,p-w+u)
			_solid(p+u,q+u,q-w+u,p-w+u)
			_solid(p,q,q+u,p+u)
			if z == -64:
				_solid(p,p-w,p-w+u,p+u)
			if z == 62:
				_solid(q,q-w,q-w+u,q+u)

func _arch(z: float, r: float) -> void:
	# Keep the established collision chords even when the visible stones
	# use a denser segmentation adjusted to each span.
	if _photo: Stonework.arch(self,z,r)
	var crown := rise(z)-1.38-SPRING
	var parts := 23
	var a := Vector3(0,SPRING,z-r)
	var outer := a-Z*.55
	for i in range(1,parts+1):
		var t := PI*i/parts
		var b := Vector3(0,SPRING+crown*sin(t),z-r*cos(t))
		var rim := b+Vector3(0,.55*sin(t),-.55*cos(t))
		var w := X*EDGE
		if _photo: _solid(a-w,a+w,b+w,b-w)
		else: _face(a-w,a+w,b+w,b-w,MASONRY,true)
		for side in [-1.,1.]:
			var offset: Vector3 = w*side
			# Meet the coping behind its lip despite uneven arch subdivisions.
			var p: Vector3 = Vector3(0,rise(a.z)-.275,a.z)+offset-X*side*.01
			var q: Vector3 = Vector3(0,rise(b.z)-.275,b.z)+offset-X*side*.01
			if _photo:
				_solid(a+offset,b+offset,q,p)
				continue
			_face(a+offset,b+offset,q,p,MASONRY,true)
			var lip: Vector3 = X*side*(.145 if i==12 else .086)
			var ta := a+offset+lip
			var tb := b+offset+lip
			var oa := outer+offset+lip
			var ob := rim+offset+lip
			_face(ta,tb,ob,oa,VOUSSOIR if i%2 else MARBLE,false,true)
			_face(oa,ob,ob-lip,oa-lip,TRIM)
			_face(ta,tb,tb-lip,ta-lip,TRIM)
		a = b
		outer = rim

func _pier(z: float, width: float) -> void:
	var a := Vector3(0,SPRING,z-width*.5)
	var b := a+Z*width
	var w := X*EDGE
	for side in [-1.,1.]:
		var shift: Vector3 = w*side
		var p := Vector3(0,rise(a.z)-.31,a.z)+shift
		var q := Vector3(0,rise(b.z)-.31,b.z)+shift
		_face(a+shift-Y*9.,b+shift-Y*9.,q,p,MASONRY,true)
		var foot := Vector3(0,SPRING,z+side*width*.5)
		_face(foot-w-Y*9.,foot+w-Y*9.,foot+w,foot-w,MASONRY,true)
		if width > 4.:
			_face(foot-w,foot+w,foot+w+Y*(rise(foot.z)-.31-SPRING),foot-w+Y*(rise(foot.z)-.31-SPRING),MASONRY,true)
		if width < 4.:
			# The starlings split the stream ahead of the pier.
			var prow := Vector3(side*(EDGE+2.34),-2.96,z)
			var l := Vector3(side*EDGE,-2.96,a.z)
			var r := Vector3(side*EDGE,-2.96,b.z)
			for edge in [l,r]:
				_face(edge,prow,prow-Y*11.,edge-Y*11.,MASONRY,true)
			var mid := (l+r)*.5
			var crest := mid+Y*.17
			_face(l,prow,crest,mid,MARBLE,true)
			_face(r,mid,crest,prow,MARBLE,true)
			_box(Vector3(side*(EDGE+.07),-1.62,z),Vector3(.26,2.05,1.08),TRIM)
			_box(Vector3(side*(EDGE+.18),-.63,z),Vector3(.29,.28,1.49),MARBLE)
			if _photo:
				# The rectangular pier shaft used to stop above the sloping
				# cutwater. Two dressed courses seat it on the crest.
				_box(Vector3(side*(EDGE+.21),-2.79,z),Vector3(.52,.24,1.63),TRIM)
				_box(Vector3(side*(EDGE+.15),-2.635,z),Vector3(.38,.126,1.36),MARBLE)
				for s in [-1.,1.]:
					_box(Vector3(side*(EDGE+.20),-1.615,z+.47*s),Vector3(.091,1.946,.092),TRIM)

func _parapet(side: float) -> void:
	for z in range(-64,65,4):
		var o := Vector3(side*RAIL,rise(z),z)
		if _photo:
			Stonework.post(self,o)
		else:
			_box(o+Y*.67,Vector3(.37,1.31,.37),MARBLE)
			_box(o+Y*.23,Vector3(.52,.46,.53),TRIM)
			_box(o+Y*1.21,Vector3(.49,.11,.49),TRIM)
			_box(o+Y*1.31,Vector3(.46,.095,.46),MARBLE)
		if abs(z) in [12,36,60]:
			_lantern(o+Y*1.35,side)
		elif _photo:
			_turned(o+Y*1.35,[Vector2(.151,0.),Vector2(.15,.026),Vector2(.13,.045),
				Vector2(.087,.057),Vector2(.093,.078),Vector2(.149,.10),
				Vector2(.168,.154),Vector2(.151,.205),Vector2(.105,.255),
				Vector2(.064,.297),Vector2(.031,.349),Vector2(.014,.39),
				Vector2(0.,.397)],MARBLE,24)
			var first := _indices.size()
			Stonework.calyx(self,o+Y*1.35)
			if _profiles: _profiles.petal(_indices,first)
		else:
			_ring(o+Y*1.35,.135,.105,.192,MARBLE)
			_ring(o+Y*1.485,.18,.192,.007,MARBLE)
		if z == 64: break
		var pitch := -atan2(rise(z+4)-rise(z),4.)
		var center := Vector3(o.x,(rise(z)+rise(z+4))*.5,z+2)
		if _photo:
			Stonework.rail(self,center,pitch)
			continue
		_box(center+Y*.15,Vector3(.5,.34,4.04),TRIM,pitch)
		_box(center+Y*.39,Vector3(.37,.16,4.),MARBLE,pitch)
		_box(center+Y*.98,Vector3(.25,.13,4.),TRIM,pitch)
		_box(center+Y*1.10,Vector3(.32,.14,4.),MARBLE,pitch)
		for off in [-1.23,-.48,.48,1.23]:
			_box(center+Vector3(0,.67-off*sin(pitch),off),Vector3(.19,.62,.17),MARBLE,pitch)
		for sign_z in [-1.,1.]:
			_box(center+Vector3(0,.68,.192*sign_z),Vector3(.15,.096,.493),MARBLE,pitch+sign_z*.68)

func _lantern(base: Vector3, side: float) -> void:
	var inside := X*-side
	var post := base-Y*.19
	for dir in [X,-X,Z,-Z]:
		var p: Vector3 = post+dir*.14
		var w: Vector3 = Y.cross(dir)*.14
		_solid(p-w,p+w,p+w+Y*3.4,p-w+Y*3.4)
	_ring(base,2.96,.133,.091,VERMILION,12)
	for h in [.015,.28,2.24,2.74,2.94]:
		_ring(base+Y*h,.086,.158,.155,BRASS)
	_ring(base+Y*3.02,.25,.164,.002,BRONZE)
	_box(base+Y*2.69+inside*.43,Vector3(2.21,.175,.175),VERMILION)
	_box(base+Y*2.57+inside*.28,Vector3(1.55,.09,.22),BRONZE)
	_box(base+Y*2.39+inside*.33,Vector3(.91,.11,.123),BRASS,0.,-side*.62)
	_box(base+Y*2.87+inside*1.45,Vector3(.5,.117,.171),BRASS,0.,-side*.61)
	var p := base+inside*1.13+Y*1.33
	_ring(p+Y*1.00,.36,.027,.027,BRONZE)
	if _photo:
		preload("paper_lights.gd").add(self,p+Y*.411,.398)
		_turned(p,[Vector2(.283,.845),Vector2(.292,.853),Vector2(.29,.879),
			Vector2(.263,.896),Vector2(.224,.93),Vector2(.127,.973),
			Vector2(.069,1.01),Vector2(.024,1.034)],BRONZE,24)
		_turned(p,[Vector2(.21,.064),Vector2(.264,.09),Vector2(.336,.156),
			Vector2(.376,.241),Vector2(.393,.358),Vector2(.398,.454),
			Vector2(.392,.563),Vector2(.374,.674),Vector2(.336,.756),
			Vector2(.284,.823),Vector2(.205,.866)],SILK,36)
		_turned(p,[Vector2(.013,-.087),Vector2(.072,-.059),Vector2(.202,-.026),
			Vector2(.248,-.002),Vector2(.251,.026),Vector2(.241,.076)],BRASS,20)
		_turned(p,[Vector2(.049,-.376),Vector2(.058,-.33),Vector2(.043,-.21),
			Vector2(.029,-.151),Vector2(.018,-.076)],FRINGE,12)
		_ring(p-Y*.165,.064,.053,.053,BRASS,12)
		return
	_ring(p+Y*.89,.14,.288,.133,BRONZE,12)
	_ring(p+Y*.85,.05,.29,.289,BRASS,12)
	_ring(p+Y*.07,.16,.21,.39,SILK,16)
	_ring(p+Y*.23,.45,.39,.39,SILK,16)
	_ring(p+Y*.68,.17,.39,.21,SILK,16)
	_ring(p,.07,.247,.247,BRASS,12)
	_ring(p-Y*.086,.086,.014,.242,BRONZE,12)
	_ring(p-Y*.37,.29,.052,.022,FRINGE,10)
	_ring(p-Y*.165,.064,.053,.053,BRASS)
