extends RefCounted
## The covered approach to a civic monument. The structural ribs land on the
## seat plinths. Twelve metre axial aisles remain clear between them.
const F = preload("res://scripts/relay_forge.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const Atlas = preload("res://scripts/vesper/atlas.gd")
const Type = preload("res://scripts/vesper/typecase.gd")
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
const Bed = preload("res://scripts/vesper/rain_bed.gd")
const Arbor = preload("rain_arbor.gd")
var canopy := Bed.finish()
var turf := Bed.finish(true)
var shades := {}
var beds := {}
var trim := {}
var roof := ShaderMaterial.new()

func _init() -> void:
	roof.shader = preload("res://shaders/vesper/collector.gdshader")
	roof.set_shader_parameter("rain_film",preload("res://assets/finishes/canopy.png"))

func build(b,cell: Vector2i,district: int,lod: int,plots: Array) -> void:
	var main: bool = cell==Plan.STOPS[district]+Vector2i.UP
	var center := Plan.CENTRE+Y*.12
	var grove := []
	# Only uncovered terraces receive a tree. The other strip needs
	# clearance below the overhanging gutter. Keep the axial paths clear.
	for side in 4:
		var turn := Basis(Y,side*PI*.5)
		var sign_x := -1. if (hash(cell)>>side)&1 else 1.
		for hand: float in [-1.,1.]:
			if main and hand!=sign_x: continue
			var spot := center+turn*Vector3(hand*37.+1.78*sign_x,.95,68.)
			var twist := side*2.31+hand*1.97+district*.71
			var size := .73+.13*cos(twist)
			var axes := (turn*Basis(Y,twist)).scaled_local(Vector3(.72*size,size,.61*size))
			grove.append(Transform3D(axes,spot))
	Arbor.stand(b.root,district,grove,hash(cell)+1,true,lod!=0)
	if lod!=0: return
	var tint: Color = Plan.INK[district]
	if not beds.has(district): beds[district] = Bed.new().make(district)
	var plantings := []
	var climate := []
	var index := 0
	for pose: Transform3D in plots:
		# Each main concourse has four outer rain collectors. The closest
		# warm strip is 1.33 m towards the plaza, at y=3.90 over the paving.
		var side := index/9
		var shelter_x := 37. if (hash(cell)>>side)&1 else -37.
		var covered := main and absf(pose.basis.x.dot(pose.origin-center)-shelter_x)<.12
		for j in 3:
			var seed_value := hash(Vector3i(cell.x,cell.y,index))
			var height := (.77+float(seed_value%36)*.01)*(1.13 if district==4 else 1.)
			var rotate := Basis(Y,PI if seed_value&256 else 0.).scaled_local(Vector3(1.,height,1.))
			plantings.append(pose*Transform3D(rotate,X*Bed.WIDTH*(j-1)))
			var cover := (.0 if seed_value&256 else 1.) if covered else .5
			climate.append(Color((seed_value%67)/66.,((seed_value>>9)%83)/82.,((seed_value>>16)%47)/46.,cover))
			index += 1
	# The leaf masks, flower stems and individual blades cast from the
	# colour mesh. Retain the short 33 m residency of the densest growth.
	F.many(b.root,"Terrace beds",beds[district][0],canopy,plantings,climate,95.,true,.12,44.)
	F.many(b.root,"Sedge and litter",beds[district][1],turf,plantings,climate,33.,true,.12,14.)
	if not main: return
	if not shades.has(district):
		shades[district] = _petal(district)
		trim[district] = _dais(district)
	var runners := []
	for i in 4:
		var turn := Basis(Y,i*PI*.5)
		var at := center+turn.z*11.275
		var face := Type.ROMAN if district in [0,4,5] else Type.house(district)
		Type.raised(b.root,Atlas.PLACE[district].to_upper(),face,at+Y*1.15,
			i*PI*.5,Vector2(10.38,1.083),.061,WARM,.36,true,158.)
		for s: float in [-1.,1.]:
			var seat := center+turn*Vector3(s*10.7,0.,28.4)
			var twist := .09*sin(float(i+district)*2.4+s)
			var pose := Transform3D(turn*Basis(Y,twist+(0. if s>0. else PI)),seat)
			runners.append(pose)
			if b.ground: b.ground.disc(seat,1.65)
			b.solid(seat+Y*.41,Vector3(3.66,.82,3.66))
			b.solid(seat+Y*3.8,Vector3(.87,7.6,.87))
			var post := seat+Y*3.78
			var lamp := Kit.omni(b.root,post,tint.lerp(WARM,.81 if district==4 else .28),9.1,9.7)
			lamp.light_volumetric_fog_energy = .26
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 47.
			lamp.distance_fade_length = 12.
		var wash := Kit.omni(b.root,center+turn.z*13.+Y*3.8,tint,18.,14.)
		wash.light_volumetric_fog_energy = .14
	var parts: Array = shades[district]
	# The 218 m overlook is ~257 m from the square centre. Keep the glass
	# and frame together, including when seen across the intersection.
	F.many(b.root,"Rain lilies",parts[0],Avenue.finish,runners,[],342.,true)
	F.many(b.root,"Fluted glass",parts[1],roof,runners,[],342.,false)
	Kit.mi(b.root,trim[district],Avenue.finish,center).visibility_range_end = 342.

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
		4: # A flared, draining glass bowl with four shallow lobes. Both
			# the glass and the rain receiver sample these same 24 x 5 cells.
			radius = .56+t*(6.23+.52*cos(4.*phi))
			rise = 5.94*t*(1.87-.87*t)+.38*t*t*cos(4.*phi)
		5: # Round brass parasol with a rising centre.
			radius = .56+t*6.74
			rise = 3.2*sin(t*PI*.84)+.64*t*cos(12.*phi)
	return Vector3(radius*cos(phi),6.+rise,radius*sin(phi))

func _petal(id: int) -> Array:
	var f := F.new()
	var glass := F.new()
	var tint: Color = Plan.INK[id]
	var grove := id==4
	var bronze := Color("886844")
	var verdigris := Color("3e665b")
	f.paint(INK,.28,.52)
	f.rod(Vector3.ZERO,Y*.63,1.65,1.42,40)
	f.paint(BRASS,.29,.72)
	f.rod(Y*.59,Y*.74,1.78,1.78,48)
	f.paint(WARM if grove else tint,.23,.12,1.04 if grove else 2.57)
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
		if grove:
			f.paint(verdigris,.36,.54)
			f.rod(Y*4.24+side*.43,Y*5.5+side*.8,.09,.064,8)
			f.rod(Y*5.5+side*.8,Y*6.14+side*1.42,.064,.076,8)
			f.paint(WARM,.24,.15,1.27)
			f.rod(Y*2.64+side*.616,Y*4.18+side*.482,.04,-1.,10)
		else:
			f.paint(tint,.23,.28,2.2)
			f.rod(Y*1.2+side*.66,Y*4.4+side*.415,.036,-1.,6)
	for j in 3:
		f.paint(bronze if grove else INK.lerp(BLOOM[id],.41),.3,.57)
		f.ring(Y*(5.5+.32*j),Y,.8+.31*j,.117,28,5)
	f.paint(WARM,.28,.31,1.08 if grove else 2.22)
	f.ring(Y*5.18,Y,.71 if grove else 1.26,.045,28,6)
	# Curved radials with a separate translucent, ribbed glazing mesh.
	for j in 24:
		var phi := TAU*j/24.
		var end := _curve(phi,1.,id)
		if grove and j%2==0:
			var side := X*cos(phi)+Z*sin(phi)
			var joint := Y*6.14+side*1.42
			var knuckle := Y*8.53+side*2.58
			f.paint(verdigris,.32,.56)
			f.rod(joint,knuckle,.121,.087,9)
			f.rod(knuckle,_curve(phi,.6,id),.087,.047,8)
			f.paint(bronze,.26,.64)
			f.rod(knuckle-Y*.107,knuckle+Y*.107,.114,-1.,10)
		elif j%2 == 0:
			f.paint(BONE,.32,.42)
			f.rod(Y*3.91,_curve(phi,.61,id),.13,.06,7)
		for k in 5:
			var a := _curve(phi,k*.2,id)
			var b := _curve(phi,k*.2+.2,id)
			var c := _curve(phi+TAU/24.,k*.2+.2,id)
			var d := _curve(phi+TAU/24.,k*.2,id)
			if grove:
				f.paint(verdigris if j%2 else bronze,.31,.59)
				var gauge:=.059 if j%2 else .095
				f.rod(a,b,gauge,gauge,8,false)
				if k==2 or k==4:
					f.paint(verdigris,.37,.57)
					f.rod(a,d,.042,-1.,6,false)
			else:
				f.paint(BONE,.31,.54)
				f.rod(a,b,.106,.084,8,false)
			if j%2 == 0 and not grove:
				f.paint(tint,.21,.28,2.32)
				f.rod(a-Y*.106,b-Y*.091,.041,-1.,6,false)
			var normal := (c-a).cross(b-a).normalized()
			var pane:=tint.lerp(BLOOM[id],.14 if j%2 else .41)
			if grove: pane=Color("679887").lerp(Color("94bcad"),.51+.35*sin(2.41*j+.73*k))
			glass.paint(pane)
			var base := glass._pos.size()
			for v: Vector3 in [a,b,c,d]:
				glass._v(v,normal,Vector2(0 if v==a or v==b else 1,k*.2+(.2 if v==b or v==c else 0.)),Vector2.ONE)
			glass._idx.append_array(PackedInt32Array([base,base+1,base+2,base,base+2,base+3]))
		var other := _curve(phi+TAU/24.,1.,id)
		f.paint(BRASS,.24,.64)
		f.rod(end,other,.13,-1.,8)
		if grove:
			f.paint(verdigris,.28,.6)
			f.rod(end-Y*.12,other-Y*.12,.078,-1.,7)
			# Small downward-facing pendants fixed to the drainage gutter.
			if j%4==0:
				var bulb:=end-Y*(1.12+.22*cos(j))
				f.rod(end,bulb,.018,-1.,6)
				f.paint(bronze,.28,.65)
				f.rod(bulb+Y*.12,bulb,.055,.203,16)
				f.paint(WARM,.26,.11,1.68)
				f.rod(bulb,bulb-Y*.052,.157,.115,16)
			continue
		f.paint(tint,.25,.18,2.75)
		f.rod(end-Y*.14,other-Y*.14,.05,-1.,6)
		if j%4==0:
			f.paint(BRASS,.34,.68)
			f.rod(end,end-Y*1.3,.022,-1.,5)
			f.paint(WARM,.27,.14,3.,F.PULSE)
			f.ball(end-Y*1.43,Vector3(.152,.42,.152),10,6)
	return [f.mesh(),glass.mesh()]
