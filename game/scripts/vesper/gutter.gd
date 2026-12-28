extends RefCounted
## Small fittings use the same dimensions as pavement.gdshader. The modules
## stay below the step height or hug existing posts. No extra collision layer.
const F = preload("res://scripts/relay_forge.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const Avenue = preload("res://scripts/vesper/avenue.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const STEEL := Color("535557")
const RUBBER := Color("202228")
const ORANGE := Color("db5627")
const IVORY := Color("e2d6b3")
var iron := _inlet()
var refuse := [_debris(0),_debris(1),_debris(2)]
var warning := _cone()

func build(root: Node3D,cell: Vector2i) -> void:
	var drains := []
	var paper := [[],[],[]]
	var cones := []
	for side in 4:
		var axes := Basis(Y,side*PI*.5)
		# The corner crossings don't have drain covers. The kerb is 8 m off-axis.
		for n in range(8,96,12):
			if n==8: continue
			for s in [-1,1]:
				var at := Plan.CENTRE+axes*Vector3(s*(Plan.MID-n),0,Plan.MID-7.827)
				drains.append(Transform3D(axes,at))
				var key := hash(Vector3i(cell.x,side*256+s*n,cell.y))
				if key%4!=1 or n==20:
					# Keep the windfall beside the casting, where all leaves
					# can conform to the asphalt instead of hovering at grate height.
					var t := (2.13+float((key>>5)%17)*.056)*(-1. if key&1 else 1.)
					paper[key%3].append(Transform3D(axes,at+axes.x*t))
		if Plan.square(cell): continue
		var choice := hash(cell+Vector2i(3,19)*side)
		for n in Plan.LAMPS.size():
			if (choice+n*17)%5!=0 and not (side==3 and n==1 and Plan.STOPS.has(cell)): continue
			var place := Vector3(Plan.LAMPS[n]+.53,.121,Plan.MID-8.64)
			cones.append(Transform3D(axes*Basis(Y,.18*n),Plan.CENTRE+axes*place))
	F.many(root,"Storm inlets",iron,Avenue.finish,drains,[],28.,false,0.,48.)
	for i in 3:
		F.many(root,"Windfall"+str(i),refuse[i],Avenue.finish,paper[i],[],22.,false,0.,66.)
	F.many(root,"Roadwork",warning,Avenue.finish,cones,[],45.,true,0.,65.)

func _inlet() -> Mesh:
	var f := F.new()
	# Coarse bituminous bedding, a return flange and the recessed slot
	# bottoms are separate surfaces. The outer edge sits below road level.
	f.paint(Color("43372c"),.76,.05,0.,30)
	f.bevel(-Y*.002,Vector3(2.113,.013,.339),Basis.IDENTITY,.003)
	f.paint(Color("151415"),.84,.03,0.,30)
	f.bevel(Y*.004,Vector3(2.079,.007,.318),Basis.IDENTITY,.002)
	f.paint(Color("0d1113"),.88,.04)
	f.box(Y*.007,Vector3(2.046,.004,.282))
	f.paint(Color("3c403e"),.74,.29)
	f.box(Y*.009,Vector3(1.973,.005,.012))
	for n in range(-10,11):
		# Cast bars widen where they enter the rim. The recessed feet
		# catch rust, while tyres polish their slightly crowned tops.
		f.paint(Color("5a3f33"),.67,.34)
		f.box(X*n*.094+Y*.011,Vector3(.04,.005,.252))
		f.paint(STEEL,.45,.63,0.,30)
		f.bevel(X*n*.094+Y*.016,Vector3(.032,.009,.248),Basis.IDENTITY,.002)
	for s: float in [-1.,1.]:
		f.paint(Color("534f45"),.59,.57,0.,30)
		f.bevel(Z*s*.137+Y*.014,Vector3(2.06,.014,.03),Basis.IDENTITY,.003)
		f.bevel(X*s*.988+Y*.015,Vector3(.065,.014,.246),Basis.IDENTITY,.003)
		f.paint(Color("77432b"),.71,.22)
		f.box(Z*s*.119+Y*.011,Vector3(1.922,.005,.012))
		for j: float in [-1.,1.]:
			var p := X*s*.988+Z*j*.081
			f.paint(Color("191e23"),.66,.21,0.,30)
			f.rod(p+Y*.022,p+Y*.025,.022,-1.,10)
			f.paint(Color("84817d"),.39,.66)
			f.rod(p+Y*.025,p+Y*.032,.016,.014,6)
	# Inset reflector in the lane edge, with sloped rubber cheeks.
	f.paint(RUBBER,.6,.2)
	f.bevel(Z*.826+Y*.013,Vector3(.138,.026,.1),Basis.IDENTITY,.011)
	f.paint(Color("ffb446"),.27,.19,.57)
	for s: float in [-1.,1.]:
		f.box(Z*.826+X*s*.062+Y*.014,Vector3(.011,.014,.066))
	return Batch.near_mesh(f)

func _cone() -> Mesh:
	var f := F.new()
	f.paint(RUBBER,.55,.03)
	f.bevel(Y*.026,Vector3(.404,.052,.404),Basis.IDENTITY,.019)
	f.paint(ORANGE,.44,.03)
	f.ring(Y*.056,Y,.145,.009,18,5)
	var levels := [.051,.205,.278,.394,.461,.555]
	for j in levels.size()-1:
		var a: float = levels[j]
		var b: float = levels[j+1]
		f.paint(ORANGE if j%2==0 else IVORY,.41,.05,0. if j%2==0 else .14)
		f.rod(Y*a,Y*b,.143-.19*a,.143-.19*b,18,false)
	f.paint(RUBBER,.57,.03)
	f.rod(Y*.499,Y*.529,.039,.037,16)
	return Batch.near_mesh(f)

func _debris(id: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 15534+id
	var f := F.new()
	# Wet leaves lodge in front of the slots. Two halves share a raised midrib.
	for j in 19:
		var a := Vector3(rng.randf_range(-1.,1.),.0008+float(j%4)*.00032,rng.randf_range(.012,.29))
		var rot := Basis(Y,rng.randf_range(-PI,PI))
		var length := rng.randf_range(.036,.13)
		for s: float in [-1.,1.]:
			f.paint(Color("543e21").lerp(Color("b68334"),rng.randf()*.85),.41,.04)
			var k := f._pos.size()
			for p: Vector3 in [X*-.54,Z*s*.17+X*-.13+Y*.03,X*.51+Y*.12,Y*.099]:
				f._v(a+rot*p*length,Y,Vector2.ZERO,Vector2.ONE)
			if s<0: f._idx.append_array([k,k+1,k+3,k+3,k+1,k+2])
			else: f._idx.append_array([k,k+3,k+1,k+3,k+2,k+1])
	if id==1: return Batch.near_mesh(f)
	f.at = Transform3D(Basis(Y,.4-id*.73),Vector3(.385,.002,.71))
	f.paint(Color("b7a990"),.76,.01)
	f.box(Vector3.ZERO,Vector3(.109,.003,.214))
	for n in 8:
		f.paint(Color("753c2d") if n==0 else STEEL,.65,.06)
		f.box(Vector3(-.003,.002,n*.018-.082),Vector3(.078-.009*(n%4),.002,.013 if n==0 else .003))
	if id==0:
		f.at = Transform3D(Basis(Y,-.28)*Basis(Z,.11),Vector3(-.1,.04,.206))
		f.paint(Color("994132"),.37,.07)
		f.rod(-X*.063,X*.062,.032,.046,12)
		f.paint(IVORY,.42,.05)
		f.ring(X*.062,X,.044,.0035,12,5)
		f.rod(-X*.035,-X*.018,.036,.038,12)
	return Batch.near_mesh(f)
