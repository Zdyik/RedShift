extends RefCounted
## Vesper's Meridian-class rigid airship. The origin is the centre of the
## lifting cells, +Y dorsal, -Z forward. Both meshes share the same cradle,
## engine mounts and frame stations. All moving hardware runs in the shader.
const Forge=preload("res://scripts/relay_forge.gd")
const Letters=preload("res://scripts/vesper/motor_wheels.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const TAR:=Color("15202a")
const OIL:=Color("303e50")
const ALLOY:=Color("99a9b1")
const PEARL:=Color("e7e5d7")
const RED:=Color("ff301d")
const WARM:=Color("ffbd6c")
const ICE:=Color("dbfaff")
const REELS:=[
	preload("res://assets/vesper/adverts/sky_horizon.png"),
	preload("res://assets/vesper/adverts/sky_chroma.png"),
	preload("res://assets/vesper/adverts/sky_meridian.png"),
]
const ACCENTS:=[Color("ffa335"),Color("37efe9"),Color("ff6257")]
const TRIMS:=[Color("a7431b"),Color("135c71"),Color("87263e")]
const FABRIC:=7
const TRIM:=8
const ENAMEL:=9
const BLADE:=10
const CABIN:=11
const MARKER:=12
const FLASH:=13
const VENT:=14

var _meshes:Dictionary
var _materials:Dictionary
var _near:bool
var _f:Forge

func build(variant:int,distant:bool)->Node3D:
	var id:=posmod(variant,REELS.size())
	if not _meshes.has(distant):
		_near=not distant
		_f=Forge.new()
		_skin()
		_frame()
		_empennage()
		_car()
		_power()
		_fittings()
		var hull:=_bake()
		_f=Forge.new()
		_ribbons()
		_meshes[distant]=[hull,_bake()]
		_f=null
	if not _materials.has(id):
		var hull:=ShaderMaterial.new()
		hull.shader=preload("res://shaders/vesper/aerostat.gdshader")
		hull.set_shader_parameter("grime",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		hull.set_shader_parameter("registration",Letters.badges())
		hull.set_shader_parameter("trim",TRIMS[id])
		hull.set_shader_parameter("accent",ACCENTS[id])
		hull.set_shader_parameter("serial",float(id))
		var ribbon:=ShaderMaterial.new()
		ribbon.shader=preload("res://shaders/vesper/aerostat_screen.gdshader")
		ribbon.set_shader_parameter("reel",REELS[id])
		ribbon.set_shader_parameter("delay",id*5.62)
		_materials[id]=[hull,ribbon]
	var ship:=Node3D.new()
	ship.name="MeridianAirship"
	for i in 2:
		var part:=MeshInstance3D.new()
		part.name="Keel" if i==0 else "FlightMedia"
		part.mesh=_meshes[distant][i]
		part.material_override=_materials[id][i]
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		ship.add_child(part)
	return ship

func _bake()->ArrayMesh:
	# Two authored detail levels keep the flexible display just outside the
	# curved skin without decimating its panels separately from the hull.
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_f._arrays(),[],{},Forge.FORM)
	return mesh

func _quad(a:int,b:int,c:int,d:int)->void:
	_f._idx.append_array(PackedInt32Array([a,c,b,b,c,d]))

# The bow has a short, round shoulder. The long run aft fairings narrow
# progressively to meet the stern motor. Angular charts follow the gores.
func _surface(z:float,q:float,lift:=0.)->Vector3:
	var t:=(z+9.)/(33. if z< -9. else 51.)
	var r:=8.72*pow(maxf(0.,1.-t*t),.49 if t<0. else .77)
	var rib:=.039*cos(24.*q)+.025*cos(z*TAU/4.4) if _near else 0.
	r+=rib*minf(1.,r*.18)+lift
	return Vector3(r*cos(q),.35*t+r*.964*sin(q),z)

func _skin()->void:
	var sections:=72 if _near else 20
	var sides:=48 if _near else 20
	_f.paint(PEARL,.57,.24,0.,FABRIC)
	for i in sections+1:
		# Concentrate samples at the poles for a round profile.
		var z:=-42.*cos(PI*(.004+.992*float(i)/sections))
		for j in sides+1:
			var q:=TAU*j/sides
			var p:=_surface(z,q)
			var n:=Vector3(-sin(q),.964*cos(q),0.).cross(_surface(z+.024,q)-_surface(z-.024,q)).normalized()
			var a:=_f._pos.size()
			_f._v(p,n,Vector2(z,q),Vector2.ZERO)
			if i>0 and j>0:_quad(a-sides-2,a-sides-1,a-1,a)

# The printed tiles share their perimeter with a dark return. Stitch it
# back into the skin so the display can't float at a shallow viewing angle.
func _tile(side:float,u:float,v:float)->Vector2:
	return Vector2(-7.25-side*(u-.5)*32.4,(0. if side>0. else PI)+side*lerpf(-.87,.41,v))

func _frame()->void:
	_f.paint(OIL,.34,.51)
	for side:float in [-1.,1.]:
		for j in 4:
			var count:=(20 if _near else 8) if j%2==0 else (12 if _near else 6)
			var start:=_f._pos.size()
			for i in count+1:
				var t:=float(i)/count
				var uv:Vector2=[Vector2(t,0.),Vector2(1.,t),Vector2(1.-t,1.),Vector2(0.,1.-t)][j]
				var at:=_tile(side,uv.x,uv.y)
				var p:=_surface(at.x,at.y,.185 if _near else .27)
				var n:Vector3=[Vector3(side*sin(at.y),-side*cos(at.y),0.),-Z*side,
					Vector3(-side*sin(at.y),side*cos(at.y),0.),Z*side][j]
				_f._v(_surface(at.x,at.y,-.21),n,Vector2(t,0.),Vector2.ZERO)
				_f._v(p,n,Vector2(t,.4),Vector2.ZERO)
				if i>0:
					var a:=start+i*2
					_quad(a-2,a,a-1,a+1)

func _ribbons()->void:
	var nu:=20 if _near else 8
	var nv:=12 if _near else 6
	# The right-hand print runs in reverse station order so lettering
	# reads correctly from either pavement. Both faces lean down 13 degrees.
	for side:float in [-1.,1.]:
		for i in nu+1:
			var u:=float(i)/nu
			for j in nv+1:
				var v:=float(j)/nv
				var at:=_tile(side,u,v)
				var z:=at.x
				var q:=at.y
				var p:=_surface(z,q,.185 if _near else .27)
				var n:=Vector3(-sin(q),.964*cos(q),0.).cross(_surface(z+.1,q)-_surface(z-.1,q)).normalized()
				var a:=_f._pos.size()
				_f._v(p,n,Vector2(u,1.-v),Vector2.ZERO)
				if i>0 and j>0:_quad(a-nv-2,a-1,a-nv-1,a)

# Four swept, tapered airfoils. Each hinge follows the trailing spar,
# the root runs under the envelope rather than floating off its skin.
func _empennage()->void:
	const SECTIONS:=[
		Vector4(2.1,16.6,39.8,.92),Vector4(6.4,23.,40.8,.73),
		Vector4(13.8,34.1,42.4,.32),Vector4(14.26,35.3,42.1,.14)]
	var count:=20 if _near else 10
	for k in 4:
		_f.at=Transform3D(Basis(Z,(k+.5)*PI*.5),Vector3.ZERO)
		for i in SECTIONS.size():
			var section:Vector4=SECTIONS[i]
			var chord:=section.z-section.y
			var tangent:=Vector3(0.,1.,1.05)
			for j in count+1:
				var q:=TAU*j/count
				var u:=.5-.5*cos(q)
				var width:=section.w*(1.24-.68*u)
				var p:=Vector3(width*sin(q),section.x,section.y+u*chord)
				var normal:=tangent.cross(Vector3(width*cos(q),0.,chord*.5*sin(q))).normalized()
				var a:=_f._pos.size()
				_f.paint(PEARL,.36,.44,0.,ENAMEL)
				_f._v(p,normal,Vector2(u,section.x),Vector2.ZERO)
				if i>0 and j>0:_quad(a-count-2,a-1,a-count-1,a)
		_f.paint(TAR,.42,.51)
		_f.rod(Vector3(0,14.18,35.25),Vector3(0,14.18,42.06),.195,.147,8)
		var tip:=Vector3(0.,14.19,41.6)
		_f.paint(RED if k<2 else Color("22ff9b"),.14,.18,6.,MARKER)
		_f.ball(tip,Vector3(.19,.22,.46),8,5)
		if _near:
			_f.paint(ALLOY,.21,.83)
			for side:float in [-1.,1.]:
				_f.rod(Vector3(.35*side,7.6,37.5),Vector3(.17*side,13.96,40.2),.061,.044,6)
			_f.paint(ICE,.29,.15,6.,FLASH)
			_f.ball(Vector3(0.,14.18,35.62),Vector3(.19,.21,.28),8,4)
	_f.at=Transform3D.IDENTITY

# The keel car is a single pressurised cabin with a wraparound cockpit.
# Each section gives the z station, half-beam, roof and belly.
func _car()->void:
	const SECTIONS:=[
		Vector4(-25.6,.26,-9.62,-10.1),Vector4(-25.05,1.28,-8.86,-10.72),
		Vector4(-23.05,2.02,-7.39,-11.36),Vector4(-20.65,2.24,-7.24,-11.62),
		Vector4(-4.5,2.24,-7.49,-11.62),Vector4(-.5,1.82,-7.81,-11.05),
		Vector4(3.68,.72,-7.56,-9.21),Vector4(4.28,.15,-7.69,-8.34)]
	const EDGE:=[
		Vector2(.82,.02),Vector2(.965,.291),Vector2(1.,.625),
		Vector2(.93,.86),Vector2(.69,.993),Vector2(0.,1.),
		Vector2(-.69,.993),Vector2(-.93,.86),Vector2(-1.,.625),
		Vector2(-.965,.291),Vector2(-.82,.02),Vector2(0.,0.)]
	# One broad strip of thermal glazing subdivided by mullions in the finish.
	for j in EDGE.size():
		var glass:=j==1 or j==8
		if glass:_f.paint(Color("304969"),.13,.48,0.,CABIN)
		elif j in [2,7]:_f.paint(PEARL,.27,.37,0.,TRIM)
		else:_f.paint(ALLOY if j in [0,9,3,6] else OIL,.37,.55)
		for i in SECTIONS.size():
			var s:Vector4=SECTIONS[i]
			var r:Vector4=SECTIONS[maxi(0,i-1)]
			var t:Vector4=SECTIONS[mini(SECTIONS.size()-1,i+1)]
			var a:=_f._pos.size()
			var p:Vector2=EDGE[j]
			var b:Vector2=EDGE[(j+1)%EDGE.size()]
			var edge:=Vector3((b.x-p.x)*s.y,(b.y-p.y)*(s.w-s.z),0.)
			for k in 2:
				var uv:=b if k else p
				var axis:=Vector3(uv.x*(t.y-r.y),lerpf(t.z-r.z,t.w-r.w,uv.y),t.x-r.x)
				var point:=Vector3(uv.x*s.y,lerpf(s.z,s.w,uv.y),s.x)
				_f._v(point,axis.cross(edge).normalized(),Vector2(s.x,float(k)),Vector2.ZERO)
			if i>0:_quad(a-2,a,a-1,a+1)
	_f.paint(OIL,.36,.42)
	_f.ball(Vector3(0.,-9.88,-25.58),Vector3(.39,.335,.235),10,6)
	_f.ball(Vector3(0.,-8.04,4.17),Vector3(.25,.4,.32),8,5)
	_f.paint(TAR,.39,.6)
	_f.rod(Vector3(0.,-11.26,-20.),Vector3(0.,-11.62,-20.),.72,.55,12)
	_f.paint(ICE,.17,.24,3.2,MARKER)
	_f.ball(Vector3(0.,-11.6,-20.),Vector3(.49,.12,.49),12,4)
	for side:float in [-1.,1.]:
		var forward:=Vector3(1.13*side,-10.17,-25.12)
		_f.paint(ICE,.18,.14,8.,MARKER)
		_f.ball(forward,Vector3(.2,.18,.225),8,5)
		if not _near:continue
		_f.paint(ALLOY,.28,.6)
		_f.rod(Vector3(1.21*side,-11.68,-22.8),Vector3(1.21*side,-11.82,-4.),.081,.081,6)
		for z:float in [-22.32,-16.6,-10.6,-4.44]:
			_f.rod(Vector3(.98*side,-11.31,z),Vector3(1.21*side,-11.79,z),.066,.079,6)
		_f.paint(TAR,.49,.45)
		_f.bevel(Vector3(2.222*side,-9.99,-8.1),Vector3(.155,1.95,1.24),Basis.IDENTITY,.074)
		_f.paint(ALLOY,.41,.52)
		_f.bevel(Vector3(2.27*side,-9.99,-8.1),Vector3(.115,1.85,1.11),Basis.IDENTITY,.05)
		_f.paint(OIL,.16,.45)
		_f.soft_box(Vector3(2.325*side,-9.6,-8.1),Vector3(.09,.67,.6),.043)
		_f.paint(WARM,.28,.17,1.8,MARKER)
		_f.rod(Vector3(side*2.25,-10.09,-20.6),Vector3(side*2.25,-10.09,-9.05),.048,.048,6)

func _power()->void:
	# Counter-rotating pairs flank the stern propeller. The motor fairings
	# are separated from the turning discs and tied to two frame stations.
	for side:float in [-1.,1.]:
		for z:float in [-27.6,13.]:
			# Keep both forward pylons and the swept propeller discs
			# outside the illuminated panel, including at the bow shoulder.
			var c:=Vector3((8.7 if z<0. else 9.43)*side,-5.62,z)
			var mount:=Vector3((3.68 if z<0. else 4.83)*side,-4.33,z)
			_f.paint(OIL,.34,.52)
			_f.rod(mount-Z*2.1,c-Z*1.22,.38,.25,8)
			_f.rod(mount+Z*1.87,c+Z*.64,.33,.24,8)
			_f.paint(ALLOY,.29,.78)
			_f.rod(mount-Y*1.2,c+Z*.7,.168,.16,6)
			_f.paint(PEARL,.29,.55,0.,TRIM)
			_f.rod(c-Z*1.86,c+Z*.82,.88,.82,14)
			_f.paint(TAR,.49,.48,0.,VENT)
			_f.rod(c+Z*.81,c+Z*1.65,.78,.55,12)
			_f.paint(OIL,.23,.71)
			_f.rod(c-Z*2.07,c-Z*1.83,.681,.88,14)
			_f.paint(ICE,.18,.2,1.35,MARKER)
			_f.rod(c-Z*2.12,c-Z*2.07,.676,.681,14)
			_f.paint(TAR,.33,.58)
			_f.rod(c-Z*2.165,c-Z*2.11,.53,.57,12)
			_f.paint(RED if side<0. else Color("21f696"),.16,.14,6.,MARKER)
			_f.ball(c+X*side*.83,Vector3(.129,.123,.42),8,4)
			if _near:
				_f.paint(ALLOY,.32,.78)
				_f.rod(c-Z*1.41,c-Z*1.24,.894,.894,14,false)
				_f.rod(c+Z*.43,c+Z*.56,.855,.855,14,false)
				for j in 6:
					var d:=Vector3(cos(j*TAU/6.),sin(j*TAU/6.),0.)
					_f.rod(c-Z*2.19+d*.07,c-Z*2.19+d*.61,.041,.04,5)
				_f.rod(c-Z*2.5,c-Z*2.16,.06,.24,8)
			_prop(c+Z*1.98,1.99 if z<0. else 2.21)
	_f.paint(TAR,.39,.48)
	_f.rod(Z*40.+Y*.35,Z*42.+Y*.35,1.18,.65,14)
	_prop(Z*42.31+Y*.35,2.78)

func _prop(c:Vector3,r:float)->void:
	_f.paint(ALLOY,.28,.81)
	_f.rod(c-Z*.53,c+Z*.21,.34,.28,10)
	_f.paint(TAR,.4,.35)
	_f.rod(c+Z*.21,c+Z*.46,.28,.035,10)
	if not _near:return
	_f.pivot=Vector2(c.x,c.y)
	for i in 5:
		var turn:=Basis(Z,TAU*i/5.)
		var blade:=turn*Basis(Y,.36*signf(c.x+.1))*Basis(Z,.113)
		var shoulder:=c+turn*Y*.24
		_f.paint(OIL,.26,.49,0.,BLADE)
		_f.bevel(shoulder+blade*Y*(r*.46-.12),Vector3(.215,r*.92-.24,.066),blade,.022)
		_f.paint(PEARL,.32,.39,0.,BLADE)
		_f.box(shoulder+blade*Y*(r*.96-.24),Vector3(.212,r*.08,.064),blade)
	_f.pivot=Vector2.INF

func _fittings()->void:
	_f.paint(OIL,.42,.63)
	_f.rod(-Z*42.67-Y*.35,-Z*41.59-Y*.35,.66,1.79,20)
	_f.paint(ALLOY,.31,.69)
	_f.rod(-Z*43.48-Y*.35,-Z*42.61-Y*.35,.26,.53,14)
	_f.paint(ICE,.19,.19,4.,MARKER)
	_f.rod(-Z*42.6-Y*.35,-Z*42.48-Y*.35,.752,.92,20)
	for z:float in [-11.,17.]:
		var p:=_surface(z,PI*.5)
		_f.paint(TAR,.42,.52)
		_f.rod(p-Y*.3,p+Y*.31,.59,.32,10)
		_f.paint(RED,.16,.22,9.,FLASH)
		_f.ball(p+Y*.4,Vector3(.28,.29,.28),10,6)
	if not _near:return
	# Recessed radio array and temperature probes in the aft keel.
	_f.paint(OIL,.32,.55)
	_f.soft_box(Vector3(0.,-8.043,8.4),Vector3(1.62,.72,4.07),.28,Basis(X,-.104))
	_f.paint(ALLOY,.33,.69)
	_f.ball(Vector3(0.,-8.3,7.53),Vector3(.593,.49,.72),12,6)
	_f.paint(TAR,.15,.37)
	_f.ball(Vector3(.0,-8.51,7.32),Vector3(.442,.345,.582),12,6)
	for side:float in [-1.,1.]:
		_f.paint(ALLOY,.26,.71)
		_f.rod(Vector3(.57*side,-8.13,9.68),Vector3(.59*side,-9.73,10.22),.083,.031,6)
	for q:float in [PI*.5,PI*1.5]:
		var last:=_surface(-37.,q,.05)
		_f.paint(OIL,.46,.51)
		for i in 32:
			var next:=_surface(-37.+(i+1)*2.14,q,.05)
			_f.rod(last,next,.121,.121,6,false)
			last=next
	for z:float in [-7.,-1.,11.]:
		var p:=_surface(z,PI*.5)
		_f.paint(OIL,.32,.58)
		_f.rod(p-Y*.21,p+Vector3(0.,1.21,.34),.14,.04,6)
		_f.paint(PEARL,.32,.35)
		_f.ball(p+Vector3(0.,1.23,.34),Vector3(.22,.11,.33),8,4)
