extends RefCounted
## "Kestrel" civilian twin. Both LODs share the same airframe stations,
## running lights, rotor axes and tail registration across district boundaries.
const F=preload("res://scripts/relay_forge.gd")
const Typeset=preload("res://scripts/vesper/motor_wheels.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const DARK:=Color("24303c")
const STEEL:=Color("8e9ca2")
const TITANIUM:=Color("c3c4b2")
const BLACK:=Color("0c1319")
const COATS:=[
	["ff5124","ffefd6","303d50"], # rescue
	["244b88","e7f1f2","51c7ec"], # patrol
	["e6e6d5","217774","cf9f5b"], # shuttle
	["ffb10d","474f59","e7eee7"], # freight
]
const HULL:=1
const BOOM:=2
const PRIMARY:=3
const BAND:=4
const MAIN:=5
const TAIL:=6
const RUNNING:=7
const FLASH:=8
const LANDING:=9
const HUB:=Vector3(0.,2.28,-.45)
const GEARBOX:=Vector3(.43,1.36,8.42)
const SWEEP:=AABB(Vector3(-6.95,-1.92,-7.4),Vector3(13.9,4.69,17.2))
var tooling:Dictionary
var finish:Dictionary
var solid:F
var motion:F
var low:bool

func build(variant:int,distant:bool)->Node3D:
	if not tooling.has(distant):
		low=distant
		solid=F.new()
		motion=F.new()
		_airframe()
		_tail()
		for side:float in [-1.,1.]:
			_powerplant(side)
			_gear(side)
		_rotor(false)
		_rotor(true)
		_lights()
		tooling[distant]=[_bake(solid),_bake(motion)]
		solid=null
		motion=null
	var id:=posmod(variant,COATS.size())
	if not finish.has(id):
		var skin:=ShaderMaterial.new()
		skin.shader=preload("res://shaders/vesper/rotorcraft.gdshader")
		skin.set_shader_parameter("paint",Color(COATS[id][0]))
		skin.set_shader_parameter("band",Color(COATS[id][1]))
		skin.set_shader_parameter("trim",Color(COATS[id][2]))
		skin.set_shader_parameter("letters",Typeset.badges())
		skin.set_shader_parameter("brushing",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		skin.set_shader_parameter("night",preload("res://assets/vesper/modern_buildings_night_2k.hdr"))
		var blur:=ShaderMaterial.new()
		blur.shader=preload("res://shaders/vesper/rotorcraft_sweep.gdshader")
		for mat:ShaderMaterial in [skin,blur]:mat.set_shader_parameter("service",id)
		finish[id]=[skin,blur]
	var aircraft:=Node3D.new()
	aircraft.name="Kestrel"
	for pass_id in 2:
		var part:=MeshInstance3D.new()
		part.name="Airframe" if pass_id==0 else "Rotors"
		part.mesh=tooling[distant][pass_id]
		part.material_override=finish[id][pass_id]
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		aircraft.add_child(part)
	return aircraft

func _bake(f:F)->ArrayMesh:
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,f._arrays(),[],{},F.FORM)
	mesh.custom_aabb=SWEEP
	return mesh

# Each frame gives station, waterline, beam radius and height radius.
# The belly transitions from a rounded radome to a flatter cabin keel.
func _loft(frames:Array,steps:int,offset:=0.,power:=.77)->void:
	var base:=solid._pos.size()
	for frame:Vector4 in frames:
		for j in steps:
			var a:=TAU*j/steps
			var x:=signf(cos(a))*pow(absf(cos(a)),power)
			var y:=signf(sin(a))*pow(absf(sin(a)),power)
			solid._v(Vector3(offset+x*frame.z,frame.y+y*frame.w,frame.x),
				Z,Vector2(frame.x,a),Vector2.ZERO)
	var last:=frames.size()-1
	for i in frames.size():
		for j in steps:
			var k:=base+i*steps
			var a:=k+j
			var b:=k+(j+1)%steps
			var around:=solid._pos[b]-solid._pos[k+posmod(j-1,steps)]
			var along:=solid._pos[a+(steps if i<last else 0)]-solid._pos[a-(steps if i else 0)]
			solid._nor[a]=around.cross(along).normalized()
			if i<last:
				solid._idx.append_array([a,a+steps,b,b,a+steps,b+steps])
	for i in range(1,steps-1):
		var k:=base+last*steps
		solid._idx.append_array([base,base+i,base+i+1,k,k+i+1,k+i])

func _airframe()->void:
	solid.paint(Color.WHITE,.31,.25,0.,HULL)
	_loft([Vector4(-4.61,-.406,.058,.05),Vector4(-4.55,-.42,.442,.247),
		Vector4(-4.40,-.42,.74,.434),Vector4(-4.15,-.39,.94,.635),
		Vector4(-3.62,-.28,1.097,.887),Vector4(-3.16,-.167,1.164,1.06),
		Vector4(-2.72,-.102,1.21,1.17),Vector4(-2.29,-.068,1.244,1.219),
		Vector4(-1.52,-.049,1.28,1.247),Vector4(.78,-.026,1.301,1.262),
		Vector4(1.62,.005,1.26,1.203),Vector4(2.21,.052,1.158,1.088),
		Vector4(2.82,.137,.947,.844),Vector4(3.61,.271,.66,.566),
		Vector4(4.02,.362,.431,.398),Vector4(4.3,.413,.29,.27)],12 if low else 32)
	solid.paint(DARK,.44,.49)
	solid.rod(Vector3(0,1.,-.45),Vector3(0,1.62,-.45),.745,.457,12)
	solid.paint(STEEL,.26,.77)
	solid.rod(HUB-Y*.78,HUB,.155,.114,10)
	solid.paint(DARK,.48,.31)
	solid.ball(Vector3(0,-1.09,-3.5),Vector3(.33,.333,.343),9,6)
	if low:return
	# Chin gimbal, retractable winch, fairings, cable-cutters and aerials.
	solid.paint(STEEL,.25,.62)
	solid.ring(Vector3(0,-1.097,-3.515),X,.313,.031,16,6)
	solid.paint(BLACK,.15,.62)
	solid.rod(Vector3(0,-1.12,-3.64),Vector3(0,-1.214,-3.833),.194,.174,12)
	solid.paint(DARK,.41,.48)
	solid.bevel(Vector3(1.25,.91,-.51),Vector3(.73,.27,.3),Basis.IDENTITY,.047)
	solid.rod(Vector3(1.564,.91,-.786),Vector3(1.564,.91,-.306),.181,.15,12)
	solid.rod(Vector3(1.564,.845,-.548),Vector3(1.564,.59,-.548),.035,.036,7)
	solid.paint(TITANIUM,.32,.52)
	solid.ring(Vector3(1.564,.543,-.548),Z,.072,.021,12,6,.07,PI*1.69)
	solid.paint(STEEL,.31,.45)
	solid.rod(Vector3(0.,1.095,-2.375),Vector3(0.,1.69,-2.947),.052,.009,6)
	solid.rod(Vector3(0.,1.451,-2.709),Vector3(0.,1.158,-1.959),.025,.043,5)
	solid.paint(DARK,.36,.29)
	solid.rod(Vector3(0.,-1.11,1.54),Vector3(0.,-1.61,1.71),.079,.018,6)
	solid.bevel(Vector3(0,-1.28,.41),Vector3(.78,.123,1.79))
	for sign_x:float in [-1.,1.]:
		solid.paint(BLACK,.47,.15)
		var arm:=Vector3(sign_x*.411,-.2,-4.552)
		var pivot:=Vector3(sign_x*.513,.285,-4.07)
		var clip:=Vector3(sign_x*.65,.327,-3.925)
		solid.rod(arm+Z*.134,arm,.043,.039,7)
		solid.rod(arm,Vector3(sign_x*.38,.015,-4.42),.021,.018,5)
		solid.rod(Vector3(sign_x*.38,.015,-4.42),pivot,.018,.018,5)
		solid.rod(pivot,clip,.018,.018,5)
		solid.rod(Vector3(sign_x*.51,.501,-3.726),clip,.018,.025,5)
		solid.rod(clip,Vector3(sign_x*.739,.165,-4.064),.025,.02,5)
		solid.rod(Vector3(sign_x*.739,.165,-4.064),Vector3(sign_x*.81,.082,-4.094),.02,.016,5)
		solid.paint(DARK,.42,.54)
		solid.rod(Vector3(sign_x*.627,-.698,-4.093),Vector3(sign_x*.649,-.727,-4.738),.023,.013,6)

func _gear(s:float)->void:
	var x:=s*1.429
	solid.paint(STEEL,.34,.69)
	for z:float in [-1.91,1.039]:
		var foot:=Vector3(x,-1.738,z+.152)
		solid.rod(Vector3(s*.678,-1.015,z),foot,.104,.079,6)
		if not low:
			solid.rod(Vector3(s*1.084,-.836,z-.396),foot,.045,.039,6)
			solid.paint(DARK,.53,.47)
			solid.rod(foot-Z*.14,foot+Z*.14,.095,.095,8)
			solid.paint(STEEL,.34,.69)
	solid.paint(DARK,.43,.52)
	solid.rod(Vector3(x,-1.745,-2.659),Vector3(x,-1.745,2.039),.067,.058,8)
	solid.rod(Vector3(x,-1.745,-2.659),Vector3(x,-1.615,-3.),.067,.061,8)
	solid.rod(Vector3(x,-1.615,-3.),Vector3(x,-1.39,-3.214),.061,.046,8)
	if low:return
	solid.paint(STEEL,.43,.45)
	solid.bevel(Vector3(x,-1.221,-.334),Vector3(.159,.058,3.175))
	for z:float in [-1.63,.964]:
		solid.rod(Vector3(s*.82,-1.1,z),Vector3(x,-1.218,z),.035,.028,5)
	solid.paint(DARK,.33,.53)
	solid.rod(Vector3(s*1.304,-.719,-.92),Vector3(s*1.296,-.648,1.607),.032,.032,7)
	for z:float in [-.912,.855,1.597]:
		var y:=lerpf(-.719,-.648,(z+.92)/2.527)
		solid.rod(Vector3(s*1.036,y,z),Vector3(s*1.30,y,z),.048,.036,7)
	for z:float in [-1.666,-.805]:
		solid.bevel(Vector3(s*1.278,-.245,z),Vector3(.088,.067,.244))
		solid.paint(TITANIUM,.23,.52)
		solid.bevel(Vector3(s*1.327,-.236,z),Vector3(.039,.039,.182))

func _powerplant(s:float)->void:
	var x:=s*.612
	solid.paint(Color.WHITE,.30,.39,0.,PRIMARY)
	_loft([Vector4(-1.821,1.019,.27,.254),Vector4(-1.441,1.145,.43,.406),
		Vector4(-.838,1.179,.51,.488),Vector4(.598,1.19,.545,.55),
		Vector4(1.387,1.219,.52,.475),Vector4(1.935,1.22,.384,.33),
		Vector4(2.11,1.211,.306,.29)],8 if low else 16,x,.84)
	var intake:=Vector3(x,1.322,-1.671)
	solid.paint(DARK,.31,.62)
	solid.rod(intake+Z*.283,intake,.334,.258,11)
	solid.paint(BLACK,.65,.26)
	solid.rod(intake,intake-Z*.018,.234,.225,11)
	var hot:=Vector3(s*.757,1.324,2.416)
	var axis:=Vector3(s*.246,.069,1.).normalized()
	solid.paint(STEEL,.29,.74)
	solid.rod(Vector3(x,1.211,1.856),hot,.312,.25,12)
	solid.paint(BLACK,.78,.35)
	solid.rod(hot-axis*.11,hot+axis*.012,.219,.24,12)
	if low:return
	solid.paint(TITANIUM,.25,.69)
	solid.ring(hot,axis,.246,.022,16,6)
	solid.ring(intake,Z,.24,.019,16,5)
	for i in range(-3,4):
		var u:=i*.054
		var rise:=sqrt(.056-u*u)
		solid.rod(intake+Vector3(u,rise,-.021),intake+Vector3(u,-rise,-.021),.009,.009,5)
	solid.paint(DARK,.45,.32)
	for i in 8:
		solid.bevel(Vector3(1.154*s,1.28,.205+i*.104),Vector3(.04,.347,.055),Basis(X,.26),.012)

func _tail()->void:
	solid.paint(Color.WHITE,.355,.29,0.,BOOM)
	_loft([Vector4(2.908,.267,.68,.65),Vector4(3.571,.317,.64,.549),
		Vector4(4.315,.407,.477,.409),Vector4(7.571,.731,.212,.212),
		Vector4(8.323,.809,.181,.174)],8 if low else 16,0.,.917)
	solid.paint(Color.WHITE,.345,.34,0.,PRIMARY)
	# Transform a local loft to run along the leading edge of each foil.
	solid.at=Transform3D(Basis(X,-Z,Y),Vector3(0,0,8.14))
	_loft([Vector4(-.14,.11,.036,.171),Vector4(.12,.072,.094,.283),
		Vector4(.795,.084,.179,.494),Vector4(1.96,-.369,.077,.311),
		Vector4(2.305,-.548,.066,.205),Vector4(2.362,-.567,.041,.146)],10)
	solid.at=Transform3D.IDENTITY
	solid.paint(DARK,.35,.65)
	solid.rod(GEARBOX-X*.572,GEARBOX,.206,.083,9)
	for s:float in [-1.,1.]:
		solid.paint(Color.WHITE,.321,.28,0.,BAND)
		solid.at=Transform3D(Basis(-Z*s,Y,X*s),Vector3(0,.737,6.331))
		_loft([Vector4(0,0,.396,.099),Vector4(.933,.029,.345,.067),
			Vector4(1.879,.119,.218,.049),Vector4(1.998,.128,.131,.035)],8)
		solid.at=Transform3D.IDENTITY
		solid.paint(Color.WHITE,.31,.35,0.,PRIMARY)
		solid.ball(Vector3(s*1.943,.899,6.369),Vector3(.044,.365,.228),8,5,Basis(X,.52))
	if low:return
	solid.paint(STEEL,.298,.592)
	solid.rod(Vector3(0.,-.109,8.012),Vector3(0.,-.346,8.944),.029,.015,5)
	solid.rod(Vector3(0.,.773,7.836),Vector3(0.,-.271,8.683),.025,.017,5)
	solid.paint(DARK,.365,.416)
	solid.rod(Vector3(0.,.804,3.767),Vector3(0.,.984,7.994),.074,.049,6)
	for i in range(5):
		var z:=4.46+i*.845
		solid.rod(Vector3(0.,.648,z),Vector3(0.,.813+(z-3.767)*.043,z),.076,.068,6)

func _rotor(tail:bool)->void:
	var centre:=GEARBOX if tail else HUB
	var axis:=Basis(Z,X,Y) if tail else Basis.IDENTITY
	var kind:=TAIL if tail else MAIN
	var blades:=4 if tail else 5
	var radius:=1.186 if tail else 6.8
	solid.at=Transform3D(axis,centre)
	solid.paint(DARK,.359,.651)
	solid.rod(-Y*.18,Y*.091,.114 if tail else .257,.079 if tail else .238,10)
	solid.paint(STEEL,.286,.739)
	solid.ball(Y*.092,Vector3(.113,.07,.113) if tail else Vector3(.309,.144,.309),10,5)
	if not tail:
		solid.rod(-Y*.44,-Y*.382,.317,.309,14)
		solid.rod(-Y*.296,-Y*.215,.218,.248,12)
	for i in blades:
		var spin:=axis*Basis(Y,TAU*i/blades)
		solid.at=Transform3D(spin,centre)
		motion.at=solid.at
		var reach:=.321 if tail else .978
		var fat:=.044 if tail else .09
		solid.paint(STEEL,.296,.684,0.,kind)
		solid.rod(X*.061,X*reach,fat,fat*.67,6)
		if not tail and not low:
			solid.rod(Vector3(.252,-.41,.085),Vector3(.542,-.052,.129),.028,.034,6)
			solid.paint(DARK,.347,.611,0.,MAIN)
			solid.bevel(Vector3(.436,0,.048),Vector3(.342,.161,.233))
			solid.rod(X*.482,X*.771,.104,.086,8)
		# Swept, coned blades. The shader integrates the exposed chord across
		# a short shutter interval at each radius, including the safety tips.
		motion.paint(Color.WHITE,.32,.18,0.,kind)
		var count:=4 if low else 8
		for station:float in [.115,.198,.571,.893,.967,1.]:
			var r:=maxf(reach*.727,station*radius)
			var chord:=(.153 if tail else .406)*(.63+.37*smoothstep(.106,.194,station))
			var sweep:=.041*smoothstep(.838,1.,station)
			var shutter:=.522 if tail else .111
			var span:=shutter+.51*chord/r
			var base:=motion._pos.size()
			for col in count+1:
				var a:=span*(2.*col/count-1.)
				var rise:=(.017 if tail else .029)*(r-reach)-.064*a
				var p:=Vector3(r*cos(a+sweep),rise,r*sin(a+sweep))
				motion._v(p,Y,Vector2(station,a),Vector2(.5*chord/r,shutter))
				if station>.116 and col:
					var k:=base+col
					var j:=k-count-1
					motion._idx.append_array([j-1,k-1,j,j,k-1,k])
	solid.at=Transform3D.IDENTITY
	motion.at=Transform3D.IDENTITY

func _bulb(at:Vector3,c:Color,kind:int,r:float)->void:
	solid.paint(c,.15,.13,6.8,kind)
	solid.ball(at,Vector3.ONE*r,7,4)
	motion.paint(c,.21,.11,1.,kind)
	motion.panel(at,Vector2.ONE*r*13.)

func _lights()->void:
	_bulb(Vector3(0,2.382,8.694),Color("ff2820"),FLASH,.066)
	_bulb(Vector3(0,-1.361,-.085),Color("ff2517"),FLASH,.074)
	_bulb(Vector3(0.,1.043,8.411),Color("dddfff"),RUNNING,.056)
	for side:float in [-1.,1.]:
		var wing:=Vector3(side*1.962,.918,6.139)
		_bulb(wing,Color("fb2720" if side<0. else "20ffc1"),RUNNING,.071)
		var chin:=Vector3(side*.394,-.751,-4.478)
		solid.paint(DARK,.43,.22)
		solid.rod(chin+Z*.27,chin,.153,.128,9)
		_bulb(chin-Z*.032,Color("ffeecb"),LANDING,.094)
