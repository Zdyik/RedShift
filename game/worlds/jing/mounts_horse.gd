extends Node3D
## The barrel, neck and limbs are lofts through elliptical sections. The rider
## follows the saddle. The feet instead use a four-beat walk, diagonal trot or
## a collected gallop with a suspension phase, and a two-link knee solve.
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const COAT := Color("884024")
const BAY := Color("5a291d")
const MANE := Color("241823")
const HIDE := Color("36201d")
const SOCK := Color("d8c9ae")
const GILT := Color("dfad59")
const JADE := Color("2d706c")
const VERMILION := Color("ab2e24")
const SHOULDER := Vector3(0,1.27,-.49)
const DOCK := Vector3(0,1.36,.81)
var _material := ShaderMaterial.new()
var _body: MeshInstance3D
var _neck: MeshInstance3D
var _tail: MeshInstance3D
var _legs: Array[MeshInstance3D] = []
var _phase := 0.0
var _stamps := [false,false,false,false]
var _f: Forge

func _ready() -> void:
	_material.shader = preload("mounts_finish.gdshader")
	_f = Forge.new()
	_barrel()
	_body = _finish(self)
	_head()
	_neck = _finish(_body)
	_neck.position = SHOULDER
	_hair()
	_tail = _finish(_body)
	_tail.position = DOCK
	for i in 4:
		_leg(i>=2)

func _finish(parent: Node3D) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _f._pos
	arrays[Mesh.ARRAY_NORMAL] = _f._nor
	arrays[Mesh.ARRAY_INDEX] = _f._idx
	arrays[Mesh.ARRAY_TEX_UV] = _f._uv
	arrays[Mesh.ARRAY_COLOR] = _f._col
	arrays[Mesh.ARRAY_CUSTOM0] = _f._pay
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _material
	parent.add_child(part)
	_f = Forge.new()
	return part

# Rows contain centre height, lengthwise coordinate, width and depth radii.
func _loft(rows: Array,coat: Color,segments := 20) -> void:
	var pts := PackedVector3Array()
	var first := _f._pos.size()
	for i in rows.size():
		var cur: Vector4 = rows[i]
		var d: Vector4 = rows[mini(rows.size()-1,i+1)]-rows[maxi(0,i-1)]
		var normal := Vector3(0,d.y,-d.x).normalized()
		for j in segments:
			var a := TAU*j/segments
			pts.push_back(Vector3(0,cur.x,cur.y)+X*(cur.z*cos(a))+normal*(cur.w*sin(a)))
	for i in rows.size():
		for j in segments:
			var ix := i*segments+j
			var next := i*segments+(j+1)%segments
			var tang := pts[next]-pts[i*segments+posmod(j-1,segments)]
			var along := pts[mini(rows.size()-1,i+1)*segments+j]-pts[maxi(0,i-1)*segments+j]
			var norm := tang.cross(along).normalized()
			_f.paint(coat.darkened(.14*(1.0-norm.y)),.51,.0,.0,2)
			_f._v(pts[ix],norm,Vector2(i*.19,j*.085),Vector2.ONE)
			if i+1 < rows.size():
				var a := first+ix
				var b := first+next
				_f._idx.append_array(PackedInt32Array([a,a+segments,b,b,a+segments,b+segments]))

func _barrel() -> void:
	_loft([
		Vector4(1.19,-.93,.008,.01),Vector4(1.19,-.88,.174,.19),
		Vector4(1.2,-.76,.277,.305),Vector4(1.21,-.56,.336,.38),
		Vector4(1.18,-.34,.35,.404),Vector4(1.16,-.16,.371,.396),
		Vector4(1.14,.08,.38,.416),Vector4(1.16,.31,.331,.372),
		Vector4(1.21,.54,.346,.353),Vector4(1.23,.69,.337,.34),
		Vector4(1.22,.83,.261,.249),Vector4(1.21,.91,.133,.16),
		Vector4(1.21,.948,.006,.009)],COAT,28)
	# Teal saddlecloth with braid, leather bags, stirrups and harness.
	for side: float in [-1.,1.]:
		var curve := []
		for i in 13:
			var a := 1.83*i/12.
			curve.append(Vector3(side*.389*sin(a),1.165+.42*cos(a),.117))
		for i in 12:
			var p: Vector3 = curve[i]
			var q: Vector3 = curve[i+1]
			var b := Basis(X*side,(q-p).normalized(),Z)
			b.x = b.y.cross(Z)
			_f.paint(JADE,.8)
			_f.box((p+q)*.5,Vector3(.022,p.distance_to(q)+.006,.76),b)
			_f.paint(GILT,.4,.45)
			for z in [-.35,.35]:
				_f.rod(p+Z*z,q+Z*z,.017)
		_f.rod(curve[-1]-Z*.36,curve[-1]+Z*.36,.016)
		_f.paint(HIDE)
		_f.bevel(Vector3(.397*side,1.275,.358),Vector3(.155,.314,.237),Basis.IDENTITY,.045)
		_f.paint(BAY)
		_f.bevel(Vector3(.429*side,1.35,.358),Vector3(.12,.17,.253),Basis.IDENTITY,.028)
		_f.paint(GILT,.29,.65)
		_f.ball(Vector3(.49*side,1.309,.352),Vector3(.011,.031,.031),12,5)
		_f.ring(Vector3(.445*side,.974,-.16),Z,.093,.011,18,6)
		_f.box(Vector3(.445*side,.891,-.16),Vector3(.121,.019,.093))
		_f.paint(HIDE)
		_f.pipe([Vector3(.245*side,1.59,-.07),Vector3(.416*side,1.31,-.138),Vector3(.445*side,1.055,-.16)],.022)
		_f.pipe([Vector3(.197*side,1.53,-.34),Vector3(.323*side,1.32,-.69),Vector3(.232*side,1.15,-.863),Vector3(0,1.08,-.939)],.031)
		_f.paint(GILT,.34,.66)
		_f.ring(Vector3(.321*side,1.32,-.69),X,.049,.013)
	_f.paint(VERMILION)
	_f.ball(Vector3(0,1.584,.071),Vector3(.297,.056,.345))
	_f.paint(HIDE)
	for z in [-.207,.342]:
		_f.ball(Vector3(0,1.609,z),Vector3(.254,.092,.066),14,8)
	_f.paint(GILT,.28,.67)
	_f.ring(Vector3(0,1.084,-.951),Z,.073,.014)
	_f.paint(JADE,.21,.2)
	_f.ball(Vector3(0,1.084,-.954),Vector3(.066,.066,.022))

func _head() -> void:
	_loft([Vector4(-.157,.067,.207,.215),Vector4(.013,-.051,.272,.319),
		Vector4(.263,-.186,.243,.288),Vector4(.505,-.332,.187,.216),
		Vector4(.687,-.49,.134,.172),Vector4(.744,-.603,.114,.128)],COAT)
	_loft([Vector4(.832,-.514,.047,.08),Vector4(.78,-.574,.119,.135),
		Vector4(.691,-.665,.162,.178),Vector4(.562,-.737,.139,.158),
		Vector4(.439,-.836,.113,.114),Vector4(.329,-.895,.128,.123),
		Vector4(.266,-.93,.105,.091),Vector4(.221,-.943,.008,.008)],COAT)
	_f.paint(Color("402a2a"))
	_f.ball(Vector3(0,.285,-.922),Vector3(.125,.079,.105),16,8,Basis(X,.84))
	for side: float in [-1.,1.]:
		var at := Vector3(side*.097,.814,-.581)
		_f.paint(BAY)
		_f.rod(at,at+Vector3(side*.029,.102,-.029),.043,.052,12)
		_f.rod(at+Vector3(side*.029,.102,-.029),at+Vector3(side*.05,.228,-.039),.052,.004,12)
		_f.paint(MANE)
		_f.ball(at+Vector3(side*.029,.118,-.071),Vector3(.024,.07,.011))
		_f.ball(Vector3(side*.091,.337,-.992),Vector3(.029,.019,.019))
		_f.paint(Color("181112"),.19)
		_f.ball(Vector3(side*.145,.674,-.739),Vector3(.023,.042,.042))
		_f.paint(SOCK)
		_f.ball(Vector3(side*.164,.688,-.753),Vector3.ONE*.008,8,4)
		_f.paint(HIDE,.37)
		var bit := Vector3(side*.141,.37,-.899)
		_f.pipe([Vector3(side*.11,.82,-.569),Vector3(side*.168,.624,-.665),bit,Vector3(0,.444,-.976)],.018)
		_f.pipe([bit,Vector3(side*.214,.326,-.611),Vector3(side*.262,.42,-.262),Vector3(side*.188,.537,.194)],.011)
		_f.paint(VERMILION)
		_f.rod(Vector3(side*.148,.757,-.664),Vector3(0,.744,-.826),.026)
		_f.paint(GILT,.27,.74)
		_f.ring(bit,X,.047,.009,16,6)
		_f.ball(Vector3(side*.169,.619,-.661),Vector3(.008,.024,.024))
	_f.paint(SOCK)
	_f.ball(Vector3(0,.625,-.819),Vector3(.034,.171,.026),12,8,Basis(X,.568))
	_f.paint(GILT,.36,.71)
	_f.ball(Vector3(0,.741,-.829),Vector3(.038,.056,.02))
	# Locks overlap down the crest; the forelock breaks its smooth silhouette.
	for i in 23:
		var t := i/22.
		var p := Vector3(.012*sin(i),.32+.57*t,-.055-.509*t)
		var q := p+Vector3(-.075,.046,.021)
		_f.paint(MANE.lightened(.045*(1+sin(i*2.45))),.68)
		_f.rod(p-X*.05-Y*.132,q,.057,.037)
		_f.rod(q,q+Vector3(-.17+.087*t,-.233-.07*sin(i*1.56),.049),.044,.003)
	_f.paint(MANE)
	_f.rod(Vector3(0,.877,-.603),Vector3(-.062,.74,-.85),.067,.018,10)

func _hair() -> void:
	for i in 25:
		var a := i*2.4
		var spread := sqrt((1.+i)/26.)
		var p := Vector3(.077*sin(a),.077*cos(a),0)*spread
		_f.paint(MANE.lightened(.039+.038*sin(i)),.58)
		for j in 8:
			var t := (j+1)/8.
			var q := Vector3(.12*sin(a+t*1.82)*spread,-t*t*(.91+.13*cos(i)),.29*t*(2.-t)+.086*cos(a)*spread)
			_f.rod(p,q,.036-.019*t,.03-.028*t,6,false)
			p = q
	_f.paint(VERMILION)
	_f.rod(Vector3(0,-.093,.115),Vector3(0,-.153,.18),.12,.105)

func _leg(hind: bool) -> void:
	var r := .19 if hind else .155
	_loft([Vector4(.218,0,.044,.07),Vector4(.131,.02,r*.72,r),
		Vector4(-.032,0,r,r*1.32),Vector4(-.21,0,r*.85,r),
		Vector4(-.362,0,.081,.097),Vector4(-.431,0,.035,.04)],COAT,16)
	_legs.append(_finish(self))
	_loft([Vector4(.076,0,.067,.062),Vector4(.0,0,.091,.094),
		Vector4(-.11,0,.083,.087),Vector4(-.32,0,.052,.067),Vector4(-.409,0,.058,.065)],BAY,14)
	_legs.append(_finish(self))
	_f.paint(HIDE)
	_f.ball(Vector3.ZERO,Vector3(.062,.082,.078))
	_f.rod(Vector3.ZERO,-Y*.245,.052,.039)
	_f.paint(SOCK)
	_f.rod(-Y*.242,-Y*.427,.041,.053)
	_f.ball(-Y*.406,Vector3(.059,.07,.063))
	_legs.append(_finish(self))
	_f.paint(SOCK)
	_f.rod(Vector3(0,.173,0),Vector3(0,.08,-.039),.042,.059)
	_f.paint(HIDE,.39)
	_f.rod(Vector3(0,.01,-.055),Vector3(0,.096,-.034),.087,.062)
	_f.paint(Color("403837"),.32,.68)
	_f.rod(Vector3(0,.001,-.055),Vector3(0,.018,-.055),.086)
	_legs.append(_finish(self))

func _bone(i: int,a: Vector3,b: Vector3,rest: float) -> void:
	var u := (a-b).normalized()
	var z := X.cross(u).normalized()
	_legs[i].transform = Transform3D(Basis(u.cross(z),(a-b)/rest,z),a)

func pose(dt: float,speed: float,time: float,effects: Node) -> Transform3D:
	var pace := absf(speed)
	var strength := smoothstep(.05,1.65,pace)
	var gallop := smoothstep(7.9,13.0,pace)
	var trot := smoothstep(2.75,5.3,pace)
	var hertz := lerpf(1.15+pace*.093,2.21+pace*.025,gallop)
	_phase = fposmod(_phase+dt*hertz*strength,1.0)
	var cycle := _phase*TAU
	var bob := lerpf(.031*sin(cycle*2.),.063*sin(cycle-.4),gallop)*strength
	_body.position.y = bob+.006*sin(time*2.22)
	_body.rotation.x = (.023+.036*gallop)*sin(cycle)*strength
	_neck.rotation.x = -.024+.027*sin(time*1.68)+.069*sin(cycle+.34)*strength
	_neck.rotation.y = .039*sin(time*1.95)
	_tail.rotation.x = -.048-.46*smoothstep(0.,16.,pace)
	_tail.rotation.z = .09*sin(time*2.7)+.061*sin(cycle)*strength
	for i in 4:
		var hind := i >= 2
		var side := 1.0 if i%2 else -1.0
		var walk_offset: float = [0.,.5,.75,.25][i]
		var stagger := lerpf(walk_offset,[0.,.5,.5,0.][i],trot)
		stagger = lerpf(stagger,[.19,0.,.73,.56][i],gallop)
		var strike := fposmod(_phase+stagger,1.)
		var stance := lerpf(.62,.32,trot)-.115*gallop
		var arc := clampf((strike-stance)/(1.-stance),0,1)
		var stride := minf(.72,pace*stance/hertz)
		var glide := strike/stance if strike<stance else .5+.5*cos(arc*PI)
		var lift := sin(arc*PI)*(.132+.077*trot+.059*gallop)*strength
		var x := side*(.191 if hind else .173)
		var z := .535 if hind else -.55
		var root := _body.transform*Vector3(x,1.236,z)
		var offset := (glide-.5)*stride*signf(speed)
		var foot := Vector3(x,lift,z+offset+(.093 if hind else -.03))
		var ankle := foot+Y*.172
		var elbow := root+Vector3(0,-.345,(-.162 if hind else .114)+offset*.32)
		var delta := ankle-elbow
		var length := .396 if hind else .372
		var bend := sqrt(maxf(.0025,length*length-delta.length_squared()*.25))
		var knee := (ankle+elbow)*.5+delta.cross(X).normalized()*bend*(1.0 if hind else -1.0)
		_bone(i*4,root,elbow,.36)
		_bone(i*4+1,elbow,knee,.4)
		_bone(i*4+2,knee,ankle,.406)
		var heel := Basis(X,-lift*1.9)
		_legs[i*4+3].transform = Transform3D(heel,ankle-heel.y*.172)
		var down := strike < stance
		if dt>0. and down and not _stamps[i] and strength>.18:
			effects.hoof(i,pace)
		_stamps[i] = down
	return _body.transform.translated_local(Vector3(0,1.64,.065))
