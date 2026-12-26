extends RefCounted
## The covered approach to a civic monument. The structural ribs land on the
## seat plinths. Twelve metre axial aisles remain clear between them.
const F = preload("res://scripts/relay_forge.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const Atlas = preload("res://scripts/vesper/atlas.gd")
const Avenue = preload("res://scripts/vesper/avenue.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const STEEL := Color("516679")
const INK := Color("243048")
const BONE := Color("b1c0b9")
const BRASS := Color("c78642")
const WARM := Color("ffd295")
const BLOOM := [Color("ff7072"),Color("ffb24e"),Color("79baff"),Color("ff71de"),Color("a7ed51"),Color("ff982e")]
const GREEN := [Color("1d8179"),Color("947338"),Color("3d7890"),Color("715899"),Color("399348"),Color("b26834")]
var shades := {}
var beds := {}
var trim := {}
var roof := ShaderMaterial.new()

func _init() -> void:
	roof.shader = preload("res://shaders/vesper/collector.gdshader")

func build(b,cell: Vector2i,district: int,lod: int,plots: Array) -> void:
	var main: bool = cell==Plan.STOPS[district]+Vector2i.UP
	if lod!=0: return
	var center := Plan.CENTRE+Y*.12
	var tint: Color = Plan.INK[district]
	if not beds.has(district): beds[district] = _plants(district)
	var plantings := []
	for pose: Transform3D in plots:
		for j in 3:
			var rotate := Basis(Y,PI if j==1 else 0.)
			plantings.append(pose*Transform3D(rotate,X*4.*(j-1)))
	F.many(b.root,"Terrace beds",beds[district],Avenue.finish,plantings,[],95.,false,0.,58.)
	if not main: return
	if not shades.has(district):
		shades[district] = _petal(district)
		trim[district] = _dais(district)
	var runners := []
	for i in 4:
		var turn := Basis(Y,i*PI*.5)
		var at := center+turn.z*11.32
		var station := Kit.label(b.root,Atlas.PLACE[district].to_upper(),at+Y*1.2,196,Color(WARM,1.),1.21,Vector3(0,i*90,0),Atlas.TEXT)
		station.pixel_size = 10.3/Atlas.TEXT.get_string_size(station.text,HORIZONTAL_ALIGNMENT_CENTER,-1,196).x
		station.visibility_range_end = 158.
		station.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s: float in [-1.,1.]:
			var seat := center+turn*Vector3(s*10.7,0.,28.4)
			var pose := Transform3D(turn*Basis(Y,0. if s>0. else PI),seat)
			runners.append(pose)
			b.solid(seat+Y*.41,Vector3(3.66,.82,3.66))
			b.solid(seat+Y*3.8,Vector3(.87,7.6,.87))
			var post := seat+Y*3.78
			var lamp := Kit.omni(b.root,post,tint.lerp(WARM,.28),9.1,9.7)
			lamp.light_volumetric_fog_energy = .17
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 47.
			lamp.distance_fade_length = 12.
		var wash := Kit.omni(b.root,center+turn.z*13.+Y*3.8,tint,18.,14.)
		wash.light_volumetric_fog_energy = .14
	var parts: Array = shades[district]
	F.many(b.root,"Rain lilies",parts[0],Avenue.finish,runners,[],227.,true)
	F.many(b.root,"Fluted glass",parts[1],roof,runners,[],201.,false)
	Kit.mi(b.root,trim[district],Avenue.finish,center).visibility_range_end = 222.

func _dais(id: int) -> ArrayMesh:
	var f := F.new()
	var tint: Color = Plan.INK[id]
	for i in 4:
		f.at = Transform3D(Basis(Y,i*PI*.5),Vector3.ZERO)
		f.paint(INK,.29,.51)
		f.bevel(Vector3(0,1.14,11.14),Vector3(12.76,1.88,.27),Basis.IDENTITY,.069)
		for h in [.29,2.01]:
			f.paint(BRASS,.25,.72)
			f.box(Vector3(0,h,11.3),Vector3(12.44,.059,.024))
		for side: float in [-1.,1.]:
			for j in 7:
				f.paint(BRASS,.26,.71)
				f.rod(Vector3(side*(6.94+.56*j),.15,11.19),Vector3(side*(6.94+.56*j),2.12,11.19),.091,-1.,8)
				f.paint(tint,.36,.12,2.8,F.PULSE)
				f.rod(Vector3(side*(6.94+.56*j),.47,11.284),Vector3(side*(6.94+.56*j),1.82,11.284),.019,-1.,6)
		# Upper rail with an open strip for the stepped light box.
		for k in 23:
			f.paint(BRASS,.29,.65)
			f.rod(Vector3(k-11,2.26,10.92),Vector3(k-11,3.22,10.92),.04,-1.,7)
		for h in [2.62,3.22]:
			f.paint(BONE,.26,.67)
			f.rod(Vector3(-11,h,10.92),Vector3(11,h,10.92),.046,-1.,7)
		for k in 11:
			f.paint(tint,.22,.32,2.56)
			f.box(Vector3(2*k-10,2.49,10.89),Vector3(1.81,.06,.088))
	return f.mesh()

func _curve(phi: float, t: float, id: int) -> Vector3:
	# Each fin has a low throat and a turned-up outer rain lip.
	var radius := .56+t*(6.18+.66*cos(6.*phi))
	var rise := t*(5.+1.22*cos(phi))+.83*sin(t*PI)+.7*t*t*cos(6.*phi)
	match id:
		1: # Faceted heat shields, shallow with copper flanges.
			radius = .56+t*(5.9+.38*cos(8.*phi))
			rise = t*1.62+sin(t*PI)*2.88+.15*t*cos(8.*phi)
		2: # A swept crystalline prow above the office arcades.
			radius = .56+t*(4.02+2.17*absf(cos(phi)))
			rise = t*(7.+5.6*cos(phi))+t*t*1.17*cos(4.*phi)
		3: # Helical ribs and a scalloped lip.
			rise = t*3.8+sin(t*PI)*1.53+2.5*t*cos(phi*3.)
			phi += t*.99
		4: # Deeply split rain collector petals.
			radius = .56+t*(5.62+1.84*cos(4.*phi))
			rise = t*(6.52+2.*cos(4.*phi))-.7*sin(PI*t)
		5: # Round brass parasol with a rising centre.
			radius = .56+t*6.74
			rise = 3.2*sin(t*PI*.84)+.64*t*cos(12.*phi)
	return Vector3(radius*cos(phi),6.+rise,radius*sin(phi))

func _petal(id: int) -> Array:
	var f := F.new()
	var glass := F.new()
	var tint: Color = Plan.INK[id]
	f.paint(INK,.28,.52)
	f.rod(Vector3.ZERO,Y*.63,1.65,1.42,40)
	f.paint(BRASS,.29,.72)
	f.rod(Y*.59,Y*.74,1.78,1.78,48)
	f.paint(tint,.23,.12,2.57)
	f.ring(Y*.47,Y,1.59,.04,40,6)
	for i in 32:
		var turn := Basis(Y,TAU*i/32.)
		f.paint(Color("ae744c"),.39,.14)
		f.box(turn.z*1.35+Y*.783,Vector3(.25,.104,.87),turn)
	f.paint(STEEL,.28,.71)
	f.rod(Y*.64,Y*6.92,.51,.29,18)
	for j in 8:
		var phi := TAU*j/8.
		var side := X*cos(phi)+Z*sin(phi)
		f.paint(BRASS,.29,.67)
		f.rod(Y*.72+side*.72,Y*4.3+side*.43,.068,.038,8)
		f.paint(tint,.23,.28,2.2)
		f.rod(Y*1.2+side*.66,Y*4.4+side*.415,.036,-1.,6)
	for j in 3:
		f.paint(INK.lerp(BLOOM[id],.41),.3,.57)
		f.ring(Y*(5.5+.32*j),Y,.8+.31*j,.117,28,5)
	f.paint(WARM,.28,.31,2.22)
	f.ring(Y*5.18,Y,1.26,.045,28,6)
	# Curved radials with a separate translucent, ribbed glazing mesh.
	for j in 24:
		var phi := TAU*j/24.
		var end := _curve(phi,1.,id)
		if j%2 == 0:
			f.paint(BONE,.32,.42)
			f.rod(Y*3.91,_curve(phi,.61,id),.13,.06,7)
		for k in 5:
			var a := _curve(phi,k*.2,id)
			var b := _curve(phi,k*.2+.2,id)
			var c := _curve(phi+TAU/24.,k*.2+.2,id)
			var d := _curve(phi+TAU/24.,k*.2,id)
			f.paint(BONE,.31,.54)
			f.rod(a,b,.106,.084,8,false)
			if j%2 == 0:
				f.paint(tint,.21,.28,2.32)
				f.rod(a-Y*.106,b-Y*.091,.041,-1.,6,false)
			var normal := (c-a).cross(b-a).normalized()
			glass.paint(tint.lerp(BLOOM[id],.14 if j%2 else .41))
			var base := glass._pos.size()
			for v: Vector3 in [a,b,c,d]:
				glass._v(v,normal,Vector2(0 if v==a or v==b else 1,k*.2+(.2 if v==b or v==c else 0.)),Vector2.ONE)
			glass._idx.append_array(PackedInt32Array([base,base+1,base+2,base,base+2,base+3]))
		var other := _curve(phi+TAU/24.,1.,id)
		f.paint(BRASS,.24,.64)
		f.rod(end,other,.13,-1.,8)
		f.paint(tint,.25,.18,2.75)
		f.rod(end-Y*.14,other-Y*.14,.05,-1.,6)
		if j%4==0:
			f.paint(BRASS,.34,.68)
			f.rod(end,end-Y*1.3,.022,-1.,5)
			f.paint(WARM,.27,.14,3.,F.PULSE)
			f.ball(end-Y*1.43,Vector3(.152,.42,.152),10,6)
	return [f.mesh(),glass.mesh()]

func _plants(id: int) -> ArrayMesh:
	var f := F.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9923+id
	for j in 20:
		var base := Vector3(rng.randf_range(-1.86,1.86),0.,rng.randf_range(-.96,.96))
		var size := rng.randf_range(.36,1.19)
		for leaf in 8:
			var angle := rng.randf_range(0,TAU)
			var dir := X.rotated(Y,angle)
			var w := dir.cross(Y)
			var lift := rng.randf_range(.56,1.67)
			var arch := rng.randf_range(.31,.89)
			var color: Color = GREEN[id].lerp(Color("96b453"),rng.randf()*.54)
			f.paint(color,.39,.08,0.,F.SWAY)
			for k in 5:
				var t := k*.25
				var blade := base+(Y*(t*lift+.37*sin(t*PI))+dir*(.067+t*t*arch))*size
				var normal := (Y*(lift+1.16*cos(t*PI))+dir*2.*arch*t).cross(w).normalized()
				for e in 3:
					var across := e-1.
					var v := blade+(w*across+normal*absf(across)*.34)*(.004+sin(t*PI)*.078)*size
					f._v(v,(normal-w*across*.32).normalized(),Vector2(across,t),Vector2.ONE)
					if e>0 and k>0:
						var a := f._pos.size()-1
						f._idx.append_array(PackedInt32Array([a-4,a-1,a,a,a-3,a-4,a-4,a-3,a,a,a-1,a-4]))
		var p := base+Y*(size*1.64)
		f.paint(GREEN[id],.37,.21)
		f.rod(base,p,.014,.009,5,false)
		f.paint(BLOOM[id],.4,.1,1.02,F.PULSE)
		for j2 in 5:
			var turn := Basis(Y,j2*TAU*.2)*Basis(X,-.57)
			f.ball(p+turn.z*.107,Vector3(.044,.039,.136),5,3,turn)
		f.paint(WARM,.28,.12,2.16)
		f.ball(p+Y*.062,Vector3.ONE*.05,6,4)
	return f.mesh()
