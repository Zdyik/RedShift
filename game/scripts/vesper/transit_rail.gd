extends RefCounted
## City guideway, electric gantries and rolling stock.
const F = preload("res://scripts/relay_forge.gd")
const Stock=preload("res://scripts/vesper/rail_stock.gd")
const Span = preload("res://scripts/vesper/skyrail_span.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const GUN := Color("45566b")
const DARK := Color("192332")
const IRON := Color("a6b2b9")
const BRASS := Color("bc8952")
const HOT := Color("ffad56")
const COOL := Color("86efff")
var arch: Mesh
var rail: Mesh

func coach(length:float,high:=false) -> Mesh:
	return Stock.coach(length,high)

func cab(high:=false,distant:=false) -> Mesh:
	return Stock.cab(high,distant)


func structure(parent: Node3D, supports: Array, length: float, cell:=Vector2i.ZERO) -> void:
	Span.Wires.local_line(parent,cell)
	if not arch:
		arch = _pier()
		rail = _span()
	var sockets := []
	for x: float in supports:
		for yaw: float in [0.,PI]:
			sockets.append(Transform3D(Basis(Y,yaw),X*x))
	var sections := []
	for i in int(length/8.):
		sections.append(Transform3D(Basis.IDENTITY,X*(i*8.+4.)))
	# One call for every pier in the block and one for the guideway.
	for pair in [[arch,sockets],[rail,sections]]:
		var group := Kit.multi(parent,pair[0],Span.coat(),pair[1],false)
		group.visibility_range_end = 248.
		group.visibility_range_end_margin = 12.


func _pier() -> Mesh:
	var f := F.new()
	var p := Z*8.95
	# Make a flanged cap over the original structural core. The two mirrored
	# half-caps meet at the centreline without covering the wheel track.
	f.paint(Color("839397"),.47,.41,0.,Span.METRO)
	f.bevel(Vector3(0.,10.605,4.78),Vector3(1.681,.157,9.535),Basis.IDENTITY,.032)
	f.paint(DARK,.45,.52)
	f.bevel(Vector3(0.,11.363,1.127),Vector3(1.78,.261,1.181),Basis.IDENTITY,.052)
	f.bevel(Vector3(0.,10.453,8.93),Vector3(1.652,.213,1.527),Basis.IDENTITY,.038)
	f.paint(BRASS,.44,.53)
	f.box(Vector3(0.,10.284,8.93),Vector3(1.306,.136,1.242))
	for x:float in [-.735,.735]:
		f.paint(GUN,.48,.54)
		f.rod(Vector3(x,10.997,.0),Vector3(x,10.997,9.446),.076,-1.,8)
		for z:float in [.891,3.806,6.55,8.973]:
			f.paint(IRON,.36,.61)
			f.box(Vector3(x,10.943,z),Vector3(.242,.66,.165))
			f.rod(Vector3(x,10.533,z),Vector3(x,10.476,z),.066,-1.,6)
	for z:float in [2.43,5.72]:
		var socket:=Vector3(.0,10.501,z)
		f.paint(DARK,.39,.47)
		f.bevel(socket,Vector3(1.234,.181,.477),Basis.IDENTITY,.037)
		f.paint(IRON,.33,.53)
		f.box(socket-Y*.091,Vector3(1.077,.042,.358))
		f.paint(COOL if z<3. else HOT,.23,.12,2.14)
		for lamp in 3:
			f.box(socket+Vector3((lamp-1)*.319,-.125,.0),Vector3(.254,.058,.224))
	# Sleeve, inspection hatch and the two drain risers. The original
	# load-bearing core and stone foot own all pedestrian collisions.
	f.paint(DARK,.42,.52)
	f.bevel(p+Y*.86,Vector3(1.65,1.17,1.51),Basis.IDENTITY,.098)
	for side: float in [-1.,1.]:
		var panel := p+Vector3(.828*side,.814,0)
		f.paint(IRON,.33,.71)
		f.bevel(panel,Vector3(.038,.781,1.121))
		f.paint(DARK,.4,.46)
		f.bevel(panel+X*.022*side,Vector3(.022,.727,1.061))
		for j in 9:
			f.paint(GUN,.3,.55)
			f.box(panel+Vector3(.048*side,-.27+j*.066,0),Vector3(.037,.038,.821),Basis(Z,-side*.52))
		for edge: float in [-1.,1.]:
			for h: float in [-.34,.34]:
				var bolt := panel+Vector3(.033*side,h,.476*edge)
				f.paint(IRON,.26,.69)
				f.rod(bolt,bolt+X*.018*side,.029,-1.,6)
		var pipe := p+Vector3(side*.433,0,-.582)
		f.paint(BRASS,.29,.72)
		f.rod(pipe+Y*1.52,pipe+Y*6.64,.064,-1.,12)
		for j in 5:
			f.paint(DARK,.34,.34)
			f.rod(pipe+Y*(1.56+j*1.18),pipe+Y*(1.648+j*1.18),.086,-1.,12)
		# Rail girder cheek with cutouts, an articulated return and a light.
		var elbow := Vector3(side*.497,6.63,8.86)
		var top := Vector3(side*.497,10.76,4.1)
		f.paint(GUN,.33,.64)
		f.rod(elbow,top,.136,-1.,8)
		f.paint(BRASS,.3,.74)
		f.rod(elbow+Z*.32,top+Z*.32,.056,-1.,8)
		f.paint(IRON,.37,.54)
		f.rod(elbow.lerp(top,.169)-Z*.26,elbow.lerp(top,.887)-Z*.26,.051,-1.,7)
		for j in 6:
			var foot := elbow.lerp(top,.16+j*.141)
			f.paint(DARK,.36,.48)
			f.rod(foot,foot+X*.181*side,.137,-1.,10)
			f.paint(IRON,.31,.76)
			f.rod(foot+X*.181*side,foot+X*.217*side,.091,-1.,6)
		f.paint(IRON,.28,.68)
		f.rod(p+Vector3(side*.369,1.55,.556),p+Vector3(side*.369,6.67,.556),.043,-1.,8)
	f.paint(GUN,.36,.62)
	f.bevel(p+Vector3(0,3.02,.651),Vector3(.56,1.86,.153),Basis.IDENTITY,.052)
	f.paint(DARK,.32,.22)
	f.bevel(p+Vector3(0,3.02,.747),Vector3(.51,1.711,.07))
	for j in 7:
		f.paint(COOL if j==0 else BRASS,.3,.53,1.59 if j==0 else 0.)
		f.box(p+Vector3(0,2.39+j*.209,.796),Vector3(.429,.073,.036),Basis(Z,-.33))
	return f.mesh()


func _span() -> Mesh:
	var f := F.new()
	f.paint(Color("7f8c93"),.53,.38,0.,Span.METRO)
	f.bevel(Vector3(0.,11.297,.0),Vector3(7.98,.123,2.947),Basis.IDENTITY,.025)
	for s: float in [-1.,1.]:
		# The wheel housings run at 12.47 m. The upper cover hides the
		# induction bars, leaving the polished strips and brackets exposed.
		f.paint(DARK,.36,.53)
		f.box(Vector3(0,12.343,.87*s),Vector3(7.962,.048,.612))
		f.paint(IRON,.24,.81)
		f.box(Vector3(0,12.38,1.071*s),Vector3(8.,.053,.102))
		f.paint(BRASS,.29,.72)
		f.box(Vector3(0,12.37,.641*s),Vector3(7.949,.031,.057))
		for clip in 6:
			f.paint(GUN,.37,.51)
			f.box(Vector3((clip-2.5)*1.323,12.379,.844*s),Vector3(.173,.045,.31))
			f.paint(BRASS,.36,.51)
			f.box(Vector3((clip-2.5)*1.323,12.406,.844*s),Vector3(.035,.011,.255))
		f.paint(DARK,.43,.51)
		f.bevel(Vector3(0,11.79,1.504*s),Vector3(7.902,.397,.102))
		f.paint(GUN,.34,.63)
		f.bevel(Vector3(0,11.66,1.583*s),Vector3(7.65,.128,.063))
		f.paint(IRON,.29,.68)
		f.rod(Vector3(-4,11.987,s*1.601),Vector3(4,11.987,s*1.601),.052,-1.,8,false)
		for line in 2:
			var track := Vector3(0,11.219,s*(.493+line*.184))
			f.paint(BRASS if line else IRON,.31,.69)
			f.rod(track-X*4.,track+X*4.,.058,-1.,8,false)
		for i in 3:
			var at := Vector3(-2.778+i*2.778,11.792,1.586*s)
			f.paint(IRON,.39,.61)
			f.box(at,Vector3(.137,.493,.123))
			var collar:=at+Vector3(0.,.195,.015*s)
			f.rod(collar-X*.108,collar+X*.108,.077,-1.,8,false)
			f.paint(DARK,.39,.42)
			f.rod(at,at+Z*.089*s,.053,-1.,6)
			if i==1:
				f.paint(HOT,.26,.15,1.69)
				f.box(at+Z*.068*s-Y*.134,Vector3(.102,.054,.043))
		for x: float in [-2.4,2.4]:
			f.paint(GUN,.33,.57)
			f.box(Vector3(x,11.23,s*.634),Vector3(.156,.266,.646))
			f.paint(IRON,.33,.57)
			f.box(Vector3(x,11.092,s*.634),Vector3(.108,.039,.647))
		f.paint(DARK,.42,.56)
		f.bevel(Vector3(0,11.168,s*1.258),Vector3(1.55,.221,.416),Basis.IDENTITY,.046)
		if s>0.:
			f.paint(IRON,.38,.53)
			f.box(Vector3(0.,11.043,s*1.258),Vector3(1.363,.052,.356))
			f.paint(HOT,.21,.16,2.19)
			for j in 3:
				f.box(Vector3((j-1)*.411,11.009,s*1.258),Vector3(.343,.048,.246))
		else:
			f.paint(GUN,.45,.43)
			for j in 5:
				f.box(Vector3((j-2)*.217,11.033,s*1.258),Vector3(.144,.067,.317),Basis(Z,.42))
	f.paint(DARK,.43,.46)
	f.box(Vector3(0,11.206,0),Vector3(7.98,.112,.728))
	f.paint(Color("8c958e"),.48,.47,0.,Span.METRO)
	f.bevel(Vector3(-.585,11.142,0),Vector3(5.804,.114,.65),Basis.IDENTITY,.023)
	f.paint(GUN,.39,.57)
	f.bevel(Vector3(2.973,11.069,0),Vector3(1.226,.234,.717),Basis.IDENTITY,.044)
	f.paint(BRASS,.47,.43)
	for x:float in [2.514,3.432]:
		for z:float in [-.218,.218]:
			f.rod(Vector3(x,10.968,z),Vector3(x,10.916,z),.048,-1.,6)
	return f.mesh()
