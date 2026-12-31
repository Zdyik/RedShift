extends RefCounted
## Vesper only. Build inside the same door and window apertures used by
## the exterior die. The centre aisle and both doorways remain open.
const F=preload("res://scripts/relay_forge.gd")
const Wires=preload("res://scripts/vesper/rail_wires.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SIDE:=[-1.,1.]
# Local finish slots in rail_stock.gdshader.
const LINING:=16
const FABRIC:=17
const DIFFUSER:=18
const FLOOR:=19
const STEEL:=Color("b1bcc1")
const DARK:=Color("273038")
const COMPOSITE:=Color("677177")
const TRIM:=Color("c1bfb5")
const BAYS:=[Vector3(-5.79,2.02,4.),Vector3(0.,4.99,9.),Vector3(5.79,2.02,4.)]
static var _glass:ShaderMaterial

static func glazing()->ShaderMaterial:
	if not _glass:
		_glass=ShaderMaterial.new()
		_glass.shader=preload("res://shaders/vesper/rail_glass.gdshader")
		_glass.set_shader_parameter("patina",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		_glass.set_shader_parameter("frontage",preload("res://assets/vesper/facades/ribbons.png"))
	return _glass

static func fit(f:F,panes:F,high:bool,end:float):
	var span:=2.*end-.16
	f.paint(Color("465158"),.54,.09,0.,FLOOR)
	f.box(Y*.064,Vector3(span,.068,2.785))
	f.paint(TRIM,.59,.09,0.,LINING)
	f.box(Y*2.563,Vector3(span,.153,2.724))
	for i in range(-5,6):
		f.paint(COMPOSITE,.37,.37,0.,LINING)
		f.box(Vector3(i*1.242,2.482,0.),Vector3(.023,.029,2.46))
	_reveals(f,panes)
	for yaw:float in [0.,PI]:
		f.at=Transform3D(Basis(Y,yaw),Vector3.ZERO)
		_ceiling(f,span,high)
		for bay:Vector3 in BAYS:_bench(f,bay,high)
		for d:float in [-3.66,3.66]:_vestibule(f,d,high)
	f.at=Transform3D.IDENTITY

# The exposed rubber rebate, inner reveal and return are concentric
# with every corner on the stamped exterior, including the door leaves.
static func _reveals(f:F,panes:F):
	for start in range(0,panes._pos.size(),16):
		var centre:=Vector3.ZERO
		for j in 16:centre+=panes._pos[start+j]/16.
		var inward:=panes._nor[start]*-1.
		for band in 2:
			f.paint(DARK if band==0 else TRIM,.43,.21,0.,LINING)
			var first:=f._pos.size()
			for j in 16:
				var p:=panes._pos[start+j]
				var dir:=(p-centre).normalized()
				var lip:=p+inward*(.063 if absf(centre.z)>1.49 else .088)
				if band==0:
					f._v(p,-dir,Vector2.ZERO,Vector2.ONE)
					f._v(lip,-dir,Vector2.ONE,Vector2.ONE)
				else:
					f._v(lip,inward,Vector2.ZERO,Vector2.ONE)
					f._v(lip+Vector3(.091*signf(dir.x),.087*signf(dir.y),0.),inward,Vector2.ONE,Vector2.ONE)
				var a:=first+2*j
				var b:=first+2*((j+1)%16)
				f._idx.append_array([a,b,a+1,b,b+1,a+1])

static func _ceiling(f:F,span:float,high:bool):
	var warm:=Color("ffdbad") if high else Color("d7f2f5")
	f.paint(COMPOSITE,.42,.19,0.,LINING)
	f.box(Vector3(0.,2.356,1.218),Vector3(span,.117,.394),Basis(X,.58))
	f.paint(DARK,.35,.24,0.,LINING)
	f.box(Vector3(0.,2.442,.926),Vector3(span,.092,.318))
	f.paint(STEEL,.26,.68,0.,LINING)
	f.rod(Vector3(-6.827,2.113,.643),Vector3(6.827,2.113,.643),.019,-1.,10)
	for j in range(-5,6):
		var x:=j*1.242
		f.paint(warm,.29,.07,2.14,DIFFUSER)
		f.bevel(Vector3(x,2.396,.926),Vector3(1.162,.043,.211),Basis.IDENTITY,.016)
		f.paint(STEEL,.31,.63,0.,LINING)
		f.rod(Vector3(x,2.114,.643),Vector3(x,2.491,.643),.015,-1.,7)
		f.rod(Vector3(x,2.448,.643),Vector3(x,2.496,.643),.039,-1.,8)
		# Narrow webbing, a rubber-covered loop and its chrome ferrule.
		var p:=Vector3(x+.37,2.113,.643)
		f.paint(DARK,.57,.08,0.,LINING)
		f.box(p-Y*.087,Vector3(.039,.188,.012))
		f.paint(STEEL,.24,.66,0.,LINING)
		f.rod(p-X*.031,p+X*.031,.032,-1.,8)
		f.paint(Color("c98140") if high else Color("7e9eaa"),.47,.13,0.,LINING)
		var a:=p-Y*.174
		# A single swept grip shares its vertices at each rounded bend.
		Wires._cable(f,[a,a-X*.014-Y*.006,a-X*.069-Y*.105,a-X*.063-Y*.126,
			a-X*.045-Y*.13,a+X*.045-Y*.13,a+X*.063-Y*.126,a+X*.069-Y*.105,
			a+X*.014-Y*.006,a],.013,Z,6)

static func _bench(f:F,bay:Vector3,high:bool):
	var count:=int(bay.z)
	var pitch:=bay.y/count
	var centre:=Vector3(bay.x,.0,.0)
	f.paint(DARK,.43,.32,0.,LINING)
	f.box(centre+Vector3(0.,.296,1.129),Vector3(bay.y,.386,.425))
	f.paint(COMPOSITE,.34,.41,0.,LINING)
	f.bevel(centre+Vector3(0.,.436,1.017),Vector3(bay.y+.018,.093,.581),Basis.IDENTITY,.022)
	f.paint(Color("f9ce93") if high else Color("9bdae9"),.28,.15,.59,DIFFUSER)
	f.box(centre+Vector3(0.,.217,.912),Vector3(bay.y-.128,.021,.019))
	var lean:=Basis(X,.128)
	for i in count:
		var x:=bay.x+pitch*(i+.5-count*.5)
		var tint:=Color("c27039") if high else Color("416079")
		var p:=Vector3(x,.834,1.225)
		f.paint(COMPOSITE,.413,.31,0.,LINING)
		f.bevel(p+Z*.054-Y*.024,Vector3(pitch-.018,.548,.082),lean,.034)
		# Keep the outer shoulder clear of the sill and show the fabric
		# over the back of the seat when looking down from the platform.
		f.paint(tint.darkened(.038*float(i%3)),.763,.024,0.,FABRIC)
		f.soft_box(p-Y*.005-Z*.042,Vector3(pitch-.031,.653,.146),.064,lean)
		f.soft_box(Vector3(x,.525,.976),Vector3(pitch-.028,.128,.486),.052,Basis(X,.045))
		f.paint(DARK,.47,.27,0.,LINING)
		f.box(p+Z*.111,Vector3(pitch*.62,.035,.029),lean)
		f.paint(STEEL,.29,.55,0.,LINING)
		f.box(p+Z*.124,Vector3(pitch*.49,.013,.012),lean)
		if i>0 and i%3==0:
			var arm:=Vector3(x-pitch*.5,.49,.83)
			f.rod(arm,arm+Y*.203,.016,-1.,7)
			f.bevel(arm+Y*.196+Z*.109,Vector3(.043,.045,.291),Basis.IDENTITY,.017)
	for s:float in SIDE:
		var p:=centre+X*(s*bay.y*.5)
		f.paint(STEEL,.25,.67,0.,LINING)
		f.rod(p+Y*.114+Z*.643,p+Y*2.126+Z*.643,.024,-1.,10)
		f.rod(p+Y*.092+Z*.643,p+Y*.195+Z*.643,.047,-1.,9)
		Wires._cable(f,[p+Z*.643+Y*.755,p+Z*1.088+Y*.755,p+Z*1.154+Y*.768,
				p+Z*1.171+Y*.837,p+Z*1.171+Y*1.109],.023,X,8)
		f.paint(Color("d8944f") if high else Color("3c7a93"),.35,.08,0.,LINING)
		f.rod(p+Y*.889+Z*.643,p+Y*1.48+Z*.643,.026,-1.,10)

static func _vestibule(f:F,d:float,high:bool):
	f.paint(COMPOSITE,.42,.33,0.,LINING)
	f.box(Vector3(d,2.191,1.318),Vector3(2.047,.251,.111))
	f.paint(DARK,.54,.13,0.,LINING)
	f.box(Vector3(d,2.192,1.252),Vector3(1.491,.183,.056))
	f.paint(Color("e6ae68"),.54,.16,0.,LINING)
	f.box(Vector3(d,.101,1.184),Vector3(1.894,.009,.084))
	f.paint(TRIM,.48,.11,0.,LINING)
	f.box(Vector3(d,1.414,1.473),Vector3(.102,1.286,.063))
	for s:float in SIDE:
		f.box(Vector3(d+s*.94,1.187,1.398),Vector3(.121,2.17,.168))
		f.box(Vector3(d+s*.465,.449,1.446),Vector3(.891,.689,.093))
	# Small lit route diagram above each vestibule.
	f.paint(Color("c0925f") if high else Color("789196"),.42,.38,.44,DIFFUSER)
	f.box(Vector3(d,2.191,1.218),Vector3(1.237,.012,.013))
	for j in 9:
		var p:=Vector3(d+(j-4)*.151,2.191,1.207)
		f.paint(Color("ffb14f") if j==4 else Color("c8ded2"),.3,.1,1.71 if j==4 else .75,DIFFUSER)
		f.rod(p,p-Z*.018,.023 if j==4 else .014,-1.,7)
