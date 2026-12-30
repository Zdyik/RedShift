extends RefCounted
## Kestrel-only fittings. Positions/normals sampled from the R7_Pearl
## surface of kestrel_refit.glb in ship space. Keep flight controls free.
const F = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SEAL := Color("151e29")
const TITANIUM := Color("817e79")
const LIP := Color("abaeae")
const GRAPHITE := Color("39424d")
const COATING := Color("cacbcc")
const AMBER := Color("c58445")

static func _mount(p:Vector3,normal:Vector3) -> Transform3D:
	var n := normal.normalized()
	var x := n.cross(Z).normalized()
	return Transform3D(Basis(x,n,x.cross(n)),p)

static func _vent(f:F,at:Transform3D,width:float,length:float,rows:int):
	# A sunken plenum, two folded rails and raked blades catch grazing light.
	f.at=at.translated_local(-Y*.045)
	f.paint(SEAL,.72,.18)
	f.bevel(Vector3(0,-.024,0),Vector3(width,.205,length),Basis.IDENTITY,.061)
	for sign_x:float in [-1.,1.]:
		f.paint(TITANIUM,.37,.82)
		f.bevel(Vector3(sign_x*(width*.5-.062),.083,0),Vector3(.109,.14,length-.07),Basis.IDENTITY,.023)
		f.paint(LIP,.3,.77)
		for s:float in [-1.,1.]:
			var p:=Vector3(sign_x*(width*.5-.062),.154,s*(length*.5-.154))
			f.rod(p-Y*.006,p+Y*.012,.04,-1.,6)
	var step:=(length-.31)/rows
	for i in rows:
		var z:=(i-(rows-1)*.5)*step
		var b:=Basis(X,-.51)
		f.paint(GRAPHITE,.48,.69)
		f.box(Vector3(0,.124,z),Vector3(width-.21,.045,.69*step),b)
		f.paint(TITANIUM,.34,.8)
		f.box(Vector3(0,.124,z)+b*Z*(.33*step),Vector3(width-.21,.048,.032),b)

static func _service(f:F,at:Transform3D,width:float,length:float):
	# Captive hinges, flush fasteners and a raised latch on the removable lid.
	f.at=at.translated_local(-Y*.038)
	f.paint(SEAL,.62,.19)
	f.bevel(-Y*.035,Vector3(width,.192,length),Basis.IDENTITY,.077)
	f.paint(COATING,.45,.16)
	f.bevel(Y*.073,Vector3(width-.099,.104,length-.099),Basis.IDENTITY,.041)
	for side:float in [-1.,1.]:
		f.paint(GRAPHITE,.39,.67)
		for end:float in [-1.,1.]:
			var p:=Vector3(side*(width*.5-.164),.122,end*(length*.5-.169))
			f.rod(p,p+Y*.014,.045,-1.,6)
		var hinge:=Vector3(side*(width*.5-.25),.13,-length*.5+.078)
		f.paint(TITANIUM,.32,.84)
		f.rod(hinge-X*.123,hinge+X*.123,.041,-1.,8)
	f.paint(GRAPHITE,.46,.57)
	f.bevel(Vector3(0,.13,length*.5-.253),Vector3(.384,.052,.168),Basis.IDENTITY,.021)
	f.paint(AMBER,.38,.39)
	f.box(Vector3(0,.16,length*.5-.253),Vector3(.228,.019,.074))

static func _canopy_rail(f:F,a:Vector3,b:Vector3,width:float):
	var run:=b-a
	if run.length()<.065:return
	var p:=(a+b)*.5
	var tangent:=run.normalized()
	var up:=Vector3(p.x*.74,p.y-5.1,-1.7).slide(tangent).normalized()
	f.at=Transform3D(Basis(tangent,up,tangent.cross(up)),p)
	f.paint(SEAL,.49,.19)
	f.box(Y*.012,Vector3(run.length()+.058,.088,width))
	f.paint(GRAPHITE,.33,.71)
	f.box(Y*.064,Vector3(run.length()+.032,.054,width*.68))
	f.paint(LIP,.32,.8)
	f.box(Y*.093-Z*width*.22,Vector3(run.length()+.026,.012,width*.104))
	if run.length()>.36:
		f.rod(Y*.091,Y*.11,.043,-1.,6)

static func _canopy(f:F,skin:Mesh):
	# Follow the exported glazing stations. A straight beam between either
	# end of this curved visor would disappear under the glass.
	for surface in skin.get_surface_count():
		if skin.surface_get_material(surface).resource_name!="R7_Window":continue
		var points:PackedVector3Array=skin.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		var sections:Dictionary={}
		for p in points:
			if p.x<-.001:continue
			var key:=roundi(p.z*10.)
			if not sections.has(key):sections[key]=[]
			sections[key].append(p)
		var keys:=sections.keys()
		keys.sort()
		var prior:Vector3
		for z:int in keys:
			var row:Array=sections[z]
			row.sort_custom(func(a:Vector3,b:Vector3):return a.y>b.y)
			var lower:Vector3=row.back()
			if z!=keys.front():_canopy_rail(f,prior,lower,.213)
			prior=lower
			if z not in [-410,-350,-290,-212,-144]:continue
			var last:Vector3=row[0]
			for point:Vector3 in row:
				if last.distance_to(point)<.18:continue
				_canopy_rail(f,last,point,.192)
				last=point

static func _nozzle() -> ArrayMesh:
	# The GLB scales each shroud in X/Y only. These radii are in the
	# Nacelle mesh's own coordinates, aft along +Z, with 20 overlapping
	# exit leaves. Keep the hot aperture clear for the production plume.
	var f:=F.new()
	f.paint(GRAPHITE,.62,.69)
	f.ring(Z*48.52,Z,1.128,.046,40,4)
	f.ring(Z*52.78,Z,1.016,.051,40,4)
	f.paint(TITANIUM,.39,.83)
	f.ring(Z*51.38,Z,1.026,.037,60,5)
	f.ring(Z*55.31,Z,1.011,.044,60,5)
	# Inner flame-holder ring sits ahead of the luminous disk, with an
	# unobstructed centre. It remains visible when the main drive is off.
	f.paint(Color("725745"),.5,.76)
	f.ring(Z*53.86,Z,.716,.024,40,4)
	for i in 20:
		f.at=Transform3D(Basis(Z,i*TAU/20.),Vector3.ZERO)
		var start:=53.15+.062*(i%2)
		# Rolled aft lip, thin gap between adjacent plates, captive pivot.
		f.paint(Color("83828a") if i%3 else Color("736964"),.39+.024*(i%4),.83)
		f.bevel(Vector3(1.047,0,start+1.144),Vector3(.069,.306,2.288),Basis(Y,.017),.024)
		f.paint(Color("494954"),.55,.73)
		f.box(Vector3(1.084,0,54.24),Vector3(.028,.046,1.622),Basis(Y,.018))
		f.paint(LIP,.41,.79)
		var pin:=Vector3(1.061,0,start+.183)
		f.rod(pin-Y*.084,pin+Y*.084,.041,-1.,7)
		if i%2==1:continue
		f.rod(Vector3(.71,0,53.86),Vector3(.91,.056,53.69),.018,-1.,5,false)
		# Paired clevis ends and a stay between the cooler shroud bands.
		f.paint(TITANIUM,.38,.81)
		f.rod(Vector3(1.176,0,48.54),Vector3(1.082,0,51.38),.029,-1.,7,false)
		f.paint(GRAPHITE,.45,.66)
		for end in [Vector3(1.159,0,48.61),Vector3(1.065,0,51.31)]:
			f.box(end,Vector3(.088,.093,.236))
	return f.mesh()

const PLATING = preload("res://assets/exterior/hull.png")
const OXIDE = preload("res://assets/exterior/heat.png")
const FINISH = preload("res://shaders/kestrel_fairings.gdshader")

static func _finish(hot:bool) -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=FINISH
	m.set_shader_parameter("heated",hot)
	m.set_shader_parameter("skin_stock",OXIDE if hot else PLATING)
	return m

static var _panels: ArrayMesh
static var _rails: ArrayMesh
static var _skirt: ArrayMesh

static func _build(skin: Mesh) -> void:
	# Build only the starboard assemblies. Both sides and all six engines
	# reuse three mesh buffers, with no per-frame mesh work.
	var f:=F.new()
	var glazing:=F.new()
	_canopy(glazing,skin)
	_rails=glazing.mesh()
	_service(f,_mount(Vector3(2.14,11.981,-28.),Vector3(.09,.99,-.08)),1.37,2.06)
	_vent(f,_mount(Vector3(5.,12.093,-16.),Vector3(.25,.97,-.01)),1.45,3.36,10)
	_service(f,_mount(Vector3(5.,12.069,-11.),Vector3(.24,.97,.03)),1.48,2.83)
	_vent(f,_mount(Vector3(2.45,12.276,-6.5),Vector3(.09,.99,.05)),1.53,3.42,8)
	_service(f,_mount(Vector3(3.2,11.63,4.),Vector3(.13,.99,.04)),2.17,3.22)
	_vent(f,_mount(Vector3(3.3,11.608,30.8),Vector3(.13,.99,-.06)),1.71,3.79,11)
	_vent(f,_mount(Vector3(3.3,11.726,34.9),Vector3(.14,.99,0.)),1.71,3.79,11)
	# Fixed wing roots. These mount clear of the folding collar and vents.
	_service(f,_mount(Vector3(11.2,6.999,6.),Vector3(.24,.97,-.01)),1.02,1.81)
	_vent(f,_mount(Vector3(13.6,6.696,10.35),Vector3(.06,1.,0.)),1.55,2.63,8)
	_service(f,_mount(Vector3(15.45,6.612,12.3),Vector3(.04,1.,.01)),1.16,1.85)
	_panels=f.mesh()
	_skirt=_nozzle()

static func mount(model:Node3D,skin:Mesh):
	if not _panels: _build(skin)
	var surface:=_finish(false)
	for side:float in [-1.,1.]:
		var caps:=Kit.mi(model,_rails,surface,Vector3.ZERO,Vector3.ZERO,Vector3(side,1.,1.),false)
		caps.layers=2
		caps.visibility_range_end=145.
		caps.visibility_range_end_margin=12.
		var plate:=Kit.mi(model,_panels,surface,Vector3.ZERO,Vector3.ZERO,Vector3(side,1.,1.))
		plate.name="SkinAccessL" if side<0. else "SkinAccessR"
		plate.layers=2
		plate.visibility_range_end=242.
		plate.visibility_range_end_margin=24.
	var hot:=_finish(true)
	for nozzle:Node3D in model.find_children("ENGINE_*","Node3D",true,false):
		var size:=float(nozzle.get_meta("extras").r)/.845
		# The shell directly under each sleeve already casts into every
		# cascade. Keep only the high-frequency silhouette in the colour pass.
		var sleeve:=Kit.mi(model,_skirt,hot,Vector3(nozzle.position.x,nozzle.position.y,0.),Vector3.ZERO,Vector3(size,size,1.),false)
		sleeve.name="ExitLeaves_"+str(nozzle.name)
		sleeve.visibility_range_end=245.
		sleeve.visibility_range_end_margin=24.
