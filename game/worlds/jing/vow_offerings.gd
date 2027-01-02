extends RefCounted
## The poles, ropes and pendants are batched together. Local drop and
## distance to the hinge survive the LOD bake in UV2, leaving UV for ink.
const Forge = preload("res://scripts/relay_forge.gd")
const Rubbing = preload("materials/lettering/tablet.gd")
const Y := Vector3.UP
const Z := Vector3.BACK
const WORDS := ["云归","听雨","春回","望月","青山","归雁","白鹤","千愿","听泉","春风","朝霞","松风","照水","星月"]
const DYES := [Color("ac2b1b"),Color("7d1919"),Color("b42920"),Color("91201b"),Color("cc4732"),Color("962422")]
const BRASS := Color("b8844a")
const ROPE := 1
const CLOTH := 2
const BOARD := 3
const SCRIPT := 4
const TIMBER := 5
const STONE := 6
const BRONZE := 7
const PAPER := 8
var f := Forge.new()
var rng := RandomNumberGenerator.new()
var book := Rubbing.new()
var sources := PackedVector3Array()
var posts := PackedVector3Array()
var phrase := 0

func _init() -> void:
	rng.seed=26074
	# Zero marks a fixed part regardless of how Forge lays out its UV charts.
	f.pivot=Vector2.ZERO

func _tie(first: int, pin: Vector3, reach: float) -> void:
	var phase := rng.randf_range(.02,.98)
	for j in range(first,f._pos.size()):
		f._uv2[j]=Vector2(reach,maxf(0.,pin.y-f._pos[j].y))
		f._col[j].a=phase

func _ribbon(pin: Vector3, turn: Basis, length_m: float, width: float) -> void:
	var start := f._pos.size()
	var twist := rng.randf_range(-1.84,1.84)
	var slant := rng.randf_range(-.21,.23)
	var phase := rng.randf()*TAU
	f.paint(DYES[rng.randi()%DYES.size()],.73,0.,0.,CLOTH)
	var rows := 12 if length_m>1. else 7
	for j in rows+1:
		var t := float(j)/rows
		var edge := turn.x.rotated(Y,twist*t+.46*sin(t*6.+phase))
		var front := edge.cross(Y)
		var spine := pin-Y*t*length_m+turn.x*(t*slant+.04*sin(8.*t+phase)*t)*length_m
		var opening := .19+.81*smoothstep(0.,.33,t)
		for k in 5:
			var u := .25*k
			var ripple := 8.*u+1.3*sin(t*4.2+phase)
			var p := spine+(edge*(u-.5)+front*.084*sin(ripple))*opening*width
			if j==rows: p.y+=width*(.36*(1.-absf(2.*u-1.))+.057*sin(phase+k*7.))
			var i := f._pos.size()
			if k<4 and j<rows:
				f._idx.append_array(PackedInt32Array([i,i+5,i+1,i+1,i+5,i+6]))
			f._v(p,front-edge*(.67*cos(ripple))+Y*(slant*.13),Vector2(u,t),Vector2.ZERO)
	_tie(start,pin,length_m)

func _knot(pin: Vector3, turn: Basis, span: float) -> void:
	f.paint(Color("92201a"),.7,0.,0.,ROPE)
	f.ball(pin,Vector3(.066,.076,.059),7,4,turn)
	_ribbon(pin,turn,span,rng.randf_range(.117,.201))
	if rng.randf()>.39:
		_ribbon(pin-turn.z*.033,turn*Basis(Y,.84),span*.62,rng.randf_range(.055,.111))

func _tablet(pin: Vector3, turn: Basis, drop: float, scale_m := 1.) -> void:
	var first := f._pos.size()
	var size := rng.randf_range(.163,.233)*scale_m
	var mid := pin-Y*(drop+size)
	f.paint(Color("811f17"),.76,0.,0.,ROPE)
	f.rod(pin,mid+Y*size,.012,.009,5,false)
	f.paint(BRASS,.41,.68,0.,BRONZE)
	f.ring(mid+Y*(size+.022),turn.z,.033,.008,8,4)
	f.paint(Color("844120").lerp(Color("bf8048"),rng.randf()),.69,0.,0.,BOARD)
	var face := f._pos.size()
	f.bevel(mid,Vector3(size,size*2.,.032),turn,.007)
	# First two bevel flats face the reader on either side. Both have
	# their own right-handed chart so brushstrokes never read backwards.
	var text := book.indices(WORDS[phrase])
	phrase=(phrase+5)%WORDS.size()
	for j in range(face,face+8):
		f._pay[4*j]=int(text.x)
		f._pay[4*j+1]=int(text.y)
		f._pay[4*j+3]=roundi(SCRIPT*255./Forge.KINDS)
		f._uv[j]=f._uv[j]*Vector2(1.,-1.)/(size-.014)+Vector2(.5,1.)
	f.paint(Color("871612"),.71,0.,0.,ROPE)
	var bottom := mid-Y*size
	f.ball(bottom-Y*.019,Vector3(.034,.047,.034),6,4)
	for j in 4:
		var spread := turn.x*((j-1.5)*.013)
		f.rod(bottom-Y*.044+spread*.49,bottom-Y*(.148+.041*sin(float(j)))+spread,.009,.005,4,false)
	_tie(first,pin,drop+size)

func _lantern(pin: Vector3, drop: float, radius: float, active: bool) -> void:
	var first := f._pos.size()
	var centre := pin-Y*(drop+radius*1.25)
	if active: sources.append(centre)
	f.paint(BRASS,.45,.73,0.,BRONZE)
	f.rod(pin,centre+Y*radius,.014,.014,6,false)
	var turn := Basis(Y,rng.randf_range(-.28,.28))
	for s: float in [-1.,1.]:
		var rim := centre+Y*(s*radius)
		f.bevel(rim,Vector3(1.66,.17,1.66)*radius,turn,.014)
		f.bevel(rim+Y*(s*radius*.15),Vector3(1.26,.18,1.26)*radius,turn,.018)
		f.turned(rim+Y*radius*s*.22,[Vector2(.47*radius,0.),Vector2(.27*radius,radius*.14*s),Vector2(.001,radius*.14*s)],8)
	for j in 4:
		var side := turn*Basis(Y,j*PI*.5)
		var p := centre+side.z*radius*.681
		f.paint(BRASS,.45,.71,0.,BRONZE)
		f.box(p+side.x*radius*.68,Vector3(.13,2.,.13)*radius,side)
		for h: float in [-.58,.58]:
			f.box(p+Y*(h*radius),Vector3(1.38,.048,.048)*radius,side)
		f.box(p,Vector3(.039,2.,.039)*radius,side)
		f.paint(Color("e59850").lerp(Color("e8ae7e"),.5),.79,0.,0.,PAPER)
		var i := f._pos.size()
		for v in 2:
			for u in 2:
				var q := p+radius*(side.x*(1.36*u-.68)+Y*(2.*v-1.))
				f._v(q,side.z,Vector2(u,v),Vector2.ZERO)
		f._idx.append_array(PackedInt32Array([i,i+2,i+1,i+1,i+2,i+3]))
	f.paint(Color("941c12"),.77,0.,0.,ROPE)
	var base := centre-Y*radius*1.21
	f.rod(base,base-Y*.33,.029,.048,9)
	f.ball(base-Y*.061,Vector3(.063,.077,.063),9,5)
	_tie(first,pin,drop+radius*1.25)

# Evaluate the sagging rope at every tie and use the same points on the
# mesh, so both ends are seated and no ornament starts in empty air.
func _line(a: Vector3, b: Vector3, sag: float, lit := false) -> void:
	var turn := Basis.looking_at((b-a).cross(Y),Y,true)
	var steps := maxi(6,roundi(a.distance_to(b)/.46))
	var previous := a
	var lower := a-Y*.56
	for j in range(1,steps+1):
		var t := float(j)/steps
		var p := a.lerp(b,t)-Y*(4.*sag*t*(1.-t))
		f.paint(Color("a67a49"),.89,0.,0.,ROPE)
		f.rod(previous,p,.034,.034,7,false)
		previous=p
		if lit:
			var second := p-Y*(.56-.43*t)
			f.paint(Color("82432a"),.87,0.,0.,ROPE)
			f.rod(lower,second,.024,.024,6,false)
			lower=second
			if j==4:
				_lantern(p,.67,.242,true)
				continue
			if j==3 or j==5: continue
			if j%3!=0: p=second
		if j==steps or rng.randf()<.19: continue
		var facing := turn*Basis(Y,rng.randf_range(-.58,.58))
		var span := maxf(.36,minf(2.8,p.y-2.1))
		if rng.randf()<.56:
			_knot(p,facing,span*rng.randf_range(.38,1.))
		else:
			_tablet(p,facing,rng.randf_range(.1,maxf(.14,span*.78-.34)))

func _post(p: Vector3, high: float, facing: Vector3, active := true) -> Vector3:
	var turn := Basis.looking_at(facing,Y,true)
	var head := p+Y*high
	posts.append(head)
	f.paint(Color("655f53"),.84,0.,0.,STONE)
	f.bevel(p+Y*.108,Vector3(.71,.36,.71),turn,.055)
	f.bevel(p+Y*.331,Vector3(.58,.172,.58),turn,.038)
	f.turned(p,[Vector2(.286,.389),Vector2(.246,.469),Vector2(.225,.676),Vector2(.261,.711),Vector2(.23,.764),Vector2(.1,.77)],8)
	f.paint(Color("643625"),.77,0.,0.,TIMBER)
	f.bevel(p+Y*high*.51,Vector3(.277,high,.277),turn,.037)
	f.bevel(head-Y*.41+facing*.273,Vector3(.163,.197,1.36),turn,.024)
	f.rod(head-Y*1.03,head+facing*.66-Y*.446,.074,.062,7,false)
	f.paint(BRASS,.51,.72,0.,BRONZE)
	for y: float in [.81,high-1.03,high-.59,high-.18,high-.076]:
		f.bevel(p+Y*y,Vector3(.312,.063,.312),turn,.012)
	f.turned(head,[Vector2(.24,-.07),Vector2(.242,.014),Vector2(.109,.139),Vector2(.051,.163),Vector2(.0,.29)],8)
	for side: float in [-1.,1.]:
		var curl := head+turn.x*side*.176+Y*.128
		f.ring(curl,facing,.126,.041,18,6,.05,TAU-.48)
		f.rod(curl-turn.x*.111+Y*.059,curl+turn.x*side*.033,.041,.039,7,false)
		f.ball(curl+turn.x*side*.033,Vector3(.046,.064,.038),8,5,turn)
		for h: float in [1.02,high-1.06,high-.42]:
			f.ball(p+Y*h+facing*.141+turn.x*side*.073,Vector3.ONE*.023,7,4)
	f.paint(Color("8c3926"),.82,0.,0.,ROPE)
	for i in 4:
		f.ring(head-Y*(.66+i*.058),Y,.17,.031,8,5)
	_knot(head-Y*.736+turn.x*.183,turn,1.67)
	_lantern(head-Y*.51+facing*.756,.28,.328,active)
	return head-Y*.729

func hang(end: Vector3, knee: Vector3, spur: Vector3, turn: Basis) -> void:
	_lantern(end,rng.randf_range(1.19,2.31),.303,false)
	_lantern(knee.lerp(spur,.61),rng.randf_range(1.56,2.42),.232,false)
	_knot(spur,turn,rng.randf_range(1.21,2.47))

func _bell(pin: Vector3, drop: float) -> void:
	var first := f._pos.size()
	var top := pin-Y*drop
	f.paint(Color("613924"),.73,0.,0.,ROPE)
	f.rod(pin,top,.019,.017,6,false)
	f.paint(BRASS,.43,.79,0.,BRONZE)
	f.turned(top,[Vector2(.19,-.37),Vector2(.2,-.32),Vector2(.161,-.29),
		Vector2(.141,-.1),Vector2(.133,-.068),Vector2(.067,-.021),Vector2(.022,.027)],15)
	f.ring(top-Y*.138,Y,.147,.009,15,4)
	f.ring(top-Y*.163,Y,.151,.008,15,4)
	f.rod(top,top-Y*.44,.017,.017,6,false)
	f.ball(top-Y*.432,Vector3(.049,.073,.049),8,5)
	f.paint(Color("8d2316"),.72,0.,0.,ROPE)
	f.rod(top-Y*.45,top-Y*.74,.031,.066,9)
	_tie(first,pin,drop+.17)

func _binding(tree, y: float, row: int) -> void:
	const SECTIONS := 264
	var previous := PackedVector3Array()
	for j in SECTIONS+1:
		var a := TAU*j/SECTIONS
		var radial := Vector3(cos(a),0.,sin(a))
		var pin: Vector3 = tree._band_anchor(a,y+.058*sin(a*4.+row))
		for k in 3:
			var angle := a*34.+TAU*k/3.
			var point := pin+(Y*cos(angle)+radial*sin(angle))*.062
			if j>0:
				f.paint(Color("9a724a") if k!=1 else Color("816141"),.83,0.,0.,ROPE)
				f.rod(previous[k],point,.069,.069,6,false)
				previous[k]=point
			else: previous.append(point)
		if j%11==3:
			f.paint(Color("795028"),.78,0.,0.,ROPE)
			f.ring(pin,Y.cross(radial),.132,.024,10,5)
		if row!=0 or j%6!=0 or j==SECTIONS: continue
		var turn := Basis(Y,PI*.5-a)
		var p := pin+radial*.134
		if j%42==0: _bell(p,rng.randf_range(.29,.69))
		elif j%12==0: _tablet(p,turn,rng.randf_range(.22,.74),1.46)
		else: _knot(p,turn,rng.randf_range(.67,1.84))

func dress(tree) -> ArrayMesh:
	for sign_x: float in [-1.,1.]:
		var a := _post(Vector3(sign_x*8.14,0.,7.31),4.13+sign_x*.124,Vector3(-sign_x,0.,.43).normalized())
		var b := _post(Vector3(sign_x*11.6,0.,.76),5.15-sign_x*.21,Vector3(sign_x,0.,.24).normalized())
		var c := _post(Vector3(sign_x*4.14,0.,-9.7),4.47-sign_x*.22,Vector3(.26*sign_x,0.,-1.).normalized(),false)
		_line(tree._band_anchor(PI*.5-sign_x*.54,5.4),a,.82,true)
		_line(a,b,.72)
		_line(tree._band_anchor(0. if sign_x>0. else PI,4.83),b,.62)
		_line(tree._band_anchor(-PI*.5+sign_x*.48,5.4),c,.72)
	_binding(tree,4.83,0)
	_binding(tree,5.4,1)
	return f.mesh()

func bind_material(mat: ShaderMaterial) -> void:
	mat.shader=preload("vow_offerings.gdshader")
	mat.set_shader_parameter("letters",ImageTexture.create_from_image(preload("materials/lettering/marks.res")))
	mat.set_shader_parameter("plank",preload("materials/weathered_planks_diff_2k.jpg"))
	mat.set_shader_parameter("stone",preload("materials/mossy_rock_diff_1k.jpg"))
