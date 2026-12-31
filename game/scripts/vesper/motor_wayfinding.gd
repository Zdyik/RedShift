extends RefCounted
## Sign faces and the hardware behind them share a local metric chart.
## Panels face +Z. On the reverse side the whole installation rotates,
## including the decision arrow for the driver's right-hand outside lane.
const F=preload("res://scripts/relay_forge.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const Type=preload("res://scripts/vesper/typecase.gd")
const Plan=preload("res://scripts/vesper/plan.gd")
const Trunk=preload("res://scripts/vesper/motor_trunk.gd")
const Link=preload("res://scripts/vesper/motor_link.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("202e36")
const ALLOY:=Color("8697a2")
const ZINC:=Color("b7c0bd")
const POST:=Color("485861")
const WHITE:=Color("ebf2e4")
const AMBER:=Color("ffb541")
const GREEN:=Color("10675e")
const BLUE:=Color("165482")
const S:=[-1.,1.]
static var _mat:ShaderMaterial
static var _kits:Dictionary={}
static var _type:Dictionary={}
var f:=F.new()
var size:Vector2

static func build(b:Batch,c:Vector2i,style:int,access:int):
	if not _mat:
		_mat=ShaderMaterial.new()
		_mat.shader=preload("res://shaders/vesper/motor_wayfinding.gdshader")
		_mat.set_shader_parameter("metal_stock",preload("res://assets/surfaces/metal_plate_02_diff_1k.jpg"))
		_mat.set_shader_parameter("scratches",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		_mat.set_shader_parameter("oxide",preload("res://assets/vesper/wear/rusty_metal_03_diff_2k.jpg"))
	var ns:=Plan.express_x(c.x)
	var ew:=Plan.express_z(c.y)
	if ew and (c.x==-Plan.LIMIT or c.x==Plan.LIMIT-1):_quay(b,0 if c.x>0 else 2)
	if ns and (c.y==-Plan.LIMIT or c.y==Plan.LIMIT-1):_quay(b,1 if c.y>0 else 3)
	if ns:
		if Plan.refuge(c):_refuge(b)
		_place(b,Vector3(0.,36.6,67.),0.,0,0)
		if ew:
			_place(b,Vector3(0.,46.65,143.),0.,2,0)
			_place(b,Vector3(12.5,36.6,119. if style==1 else 55.),0.,4,style)
		# Show the turn before the nose. Once a driver has passed the
		# fork the same corridor carries a plain through-route marker.
		if Plan.braid(c+Vector2i.UP):_place(b,Vector3(0.,46.65,68.),0.,2,20)
		if Plan.braid(c+2*Vector2i.DOWN):_place(b,Vector3(0.,46.65,124.),0.,2,19)
	if ew:
		var next:=c+Vector2i.RIGHT
		var branch:=18 if Plan.transfer(next)==18 else (4 if Plan.feeder(next)==4 else 0)
		_place(b,Vector3(136. if style==4 else 36.,22.6,0.),-PI*.5,1,branch)
		if Plan.exchange(c+Vector2i.LEFT):_place(b,Vector3(78.,29.45,0.),PI*.5,3,15)
		elif Plan.flyover(next)==16:_place(b,Vector3(114.,29.45,0.),PI*.5,3,16)
		elif Plan.transfer(next)==17:_place(b,Vector3(105.,29.45,0.),PI*.5,3,17)
	if style>=3:
		_place(b,Vector3(12.5 if style==3 else 179.5,4.636,55.),0. if style==3 else PI,4,style)

# Both signs mount on the barrier at the end of the level-width bay.
# The face starts above the height of vans and does not take floor space.
static func _refuge(b:Batch):
	var key:=Vector2i(6,0)
	if not _kits.has(key):
		var forge=new()
		forge._emergency()
		_kits[key]=Batch.near_mesh(forge.f)
	for s:float in S:
		var at:=Vector3(s*(Trunk.N_WIDTH+Trunk.BAY_EXTRA-.14),Trunk.HIGH-.076,96.-s*17.)
		var item:=Kit.mi(b.root,_kits[key],_mat)
		item.name="Emergency bay"
		item.transform=Transform3D(Basis(Y,(.0 if s>0. else PI)-.19),at)
		item.visibility_range_end=247.

func _emergency():
	f.paint(POST,.41,.52)
	f.rod(Y*.61,Y*4.27,.094,.076,10)
	f.bevel(Y*.95,Vector3(.26,.53,.36),Basis.IDENTITY,.032)
	f.paint(ZINC,.36,.63)
	for h:float in [1.22,2.98,4.09]:
		f.rod(Y*h,Y*(h+.13),.113,.113,10)
		if h>2.:f.box(Y*h-X*.41+Z*.077,Vector3(1.32,.105,.124))
	f.at.origin=Vector3(-.44,3.58,.216)
	size=Vector2(.765,.827)
	f.paint(ALLOY,.44,.52)
	f.bevel(-Z*.072,Vector3(1.59,1.717,.117),Basis.IDENTITY,.052)
	_rect(Vector2.ZERO,size*2.,BLUE,.0)
	_rect(Vector2(.0,.324),Vector2(1.223,.635),AMBER,.004)
	_word("SOS",Type.BOLD,Vector2(.0,.324),Vector2(1.036,.46),INK)
	_word("EMERGENCY",Type.BOLD,Vector2(.0,-.223),Vector2(1.24,.237),WHITE)
	_word("ONLY",Type.BOLD,Vector2(.0,-.51),Vector2(.8,.211),WHITE)
	f.paint(INK,.52,.4)
	f.box(Y*.854+Z*.096,Vector3(1.41,.109,.303))
	f.paint(WHITE,.25,.12,1.63,5)
	f.box(Y*.796+Z*.096,Vector3(1.289,.023,.173))

# The outer parapet follows a different radius on each level. Keep the
# posts on that parapet, angling each face back towards approaching cars.
static func _quay(b:Batch,heading:int):
	var key:=Vector2i(5,heading)
	if not _kits.has(key):
		var forge=new()
		var ns:=heading%2==1
		for upper in [false,true]:
			var d:int=[5,10,7,13][heading] if upper else heading
			var curve:Trunk=Trunk.path(21+d)
			var edge:=Trunk.half_deck(ns)+Trunk.deck_shift(ns)+(.0 if ns else Trunk.E_PITCH*.5) if upper else Link.LIP
			for i in [10,38,50,57,64,71,78,85,92,99,106,112]:
				var side:=curve.rights[i]
				var base:=curve.points[i]+side*(edge-.139)
				forge.f.at=Transform3D(Basis(side,Y,side.cross(Y))*Basis(Y,-.27),base)
				forge._bend_marker(i<50)
		_kits[key]=Batch.near_mesh(forge.f)
	var item:=Kit.mi(b.root,_kits[key],_mat)
	item.name="Quay delineators"
	item.visibility_range_end=384.

func _bend_marker(warning:bool):
	size=Vector2(.62,1.04) if warning else Vector2(.43,.57)
	var h:=2.51 if warning else 1.96
	f.paint(POST,.51,.54)
	f.rod(Y*.62-Z*.145,Y*(h+size.y-.16)-Z*.145,.071,.058,8)
	f.paint(ALLOY,.38,.47)
	f.box(Y*.91-Z*.07,Vector3(.22,.42,.31))
	f.at.origin+=Y*h
	f.bevel(-Z*.043,Vector3(size.x*2.+.044,size.y*2.+.044,.066),Basis.IDENTITY,.021)
	for s:float in S:
		var mount:=Y*(size.y-.18)*s
		f.box(mount-Z*.105,Vector3(size.x*1.67,.089,.085))
		f.rod(mount,mount+Z*.025,.023,.019,6)
	_rect(Vector2.ZERO,size*2.,INK,0.)
	if warning:
		# Two narrow rails and a segmented crown form the hairpin symbol.
		_rect(Vector2(.28,.34),Vector2(.129,.56),AMBER,.008)
		_rect(Vector2(-.28,.52),Vector2(.129,.20),AMBER,.008)
		for j in 14:
			var angle:=(j+.5)*PI/14.
			_rect(Vector2(.0,.62)+Vector2(.28,0.).rotated(angle),Vector2(.129,.081),AMBER,.008,angle)
		for s:float in S:
			_rect(Vector2(-.28+s*.098,.433),Vector2(.104,.341),AMBER,.008,-s*.78)
		_rect(Vector2(0.,-.125),Vector2(.958,.027),WHITE,.006)
		_word("40",Type.BOLD,Vector2(0.,-.506),Vector2(.836,.563),WHITE)
	else:
		for s:float in S:
			_rect(Vector2(-.002,s*.147),Vector2(.182,.583),AMBER,.008,-s*.845)

static func _place(b:Batch,point:Vector3,yaw:float,kind:int,branch:int):
	var key:=Vector2i(kind,branch)
	if not _kits.has(key):
		var forge=new()
		forge._build(kind,branch)
		_kits[key]=Batch.near_mesh(forge.f)
	var item:=Kit.mi(b.root,_kits[key],_mat)
	item.name="Route gantry"
	item.transform=Transform3D(Basis(Y,yaw),point)
	item.visibility_range_end=292.

func _build(kind:int,branch:int):
	var half:float=[Link.WIDTH-.17,Link.WIDTH-.17,Trunk.N_WIDTH-.17,Trunk.E_WIDTH-.17,Link.LIP-.17][kind]
	var elevation:float=[6.04,4.384,6.16,6.12,6.12][kind]
	var compact:=kind==1
	var height:=1.226 if compact else 1.994
	_frame(half,elevation,compact)
	for s:float in S:
		var face:=Basis(Y,PI if s<0. else 0.)
		var root:=Vector3(0.,elevation,.54*s)
		f.at=Transform3D(face,root)
		if kind==4:
			var label:String=["HELIX","BYPASS","COIL","EXPRESS","LOCAL"][branch]
			_panel(.0,4.22,1.72,"E22" if branch!=4 else "S00",label,false,1 if s>0. else -1)
			continue
		if kind==0 or kind==1:
			var code:=("N36" if s>0. else "S36") if kind==0 else ("E22" if s>0. else "W22")
			var name:="ORBITAL" if kind==0 else "CROSSTOWN"
			if branch and s>0.:
				_panel(-1.87,4.80,height,code,"EAST",false,1)
				_panel(2.53,3.57,height,"E29" if branch==18 else "S00","UPPER" if branch==18 else "LOCAL",true,1)
			else:
				_panel(.0,8.22,height,code,name,false,2)
			continue
		var ns:=kind==2
		var lead:=Trunk.middle_lane(ns)
		var w:=10.26 if ns else 6.84
		var code:=("N46" if s>0. else "S46") if ns else ("W29" if s>0. else "E29")
		var heading:=("NORTH" if s>0. else "SOUTH") if ns else ("WEST" if s>0. else "EAST")
		var exit_side:=(s>0. and branch in [15,20]) or (s<0. and branch in [16,17,19])
		if not exit_side:
			_panel(lead,w,height,code,"MERIDIAN" if ns else "AXIAL",false,3 if ns else 2)
		else:
			_panel(lead-1.78,w-3.56,height,code,heading,false,2 if ns else 1)
			var target:String={15:"N46",16:"S46",17:"E22",19:"E29",20:"W29"}[branch]
			var label:String={15:"NORTH",16:"SOUTH",17:"LOCAL",19:"EAST",20:"WEST"}[branch]
			_panel(lead+w*.5-1.656,3.312,height,target,label,true,1)
	f.at=Transform3D.IDENTITY

func _frame(half:float,h:float,short:bool):
	var rise:=.36 if short else .55
	var at:=Y*h
	for s:float in S:
		var base:=X*s*half
		f.paint(POST,.42,.55)
		f.rod(base+Y*.46,base+Y*(h+rise+.18),.182,.139,12)
		f.bevel(base+Y*.838,Vector3(.422,1.08,.565),Basis.IDENTITY,.072)
		f.paint(ALLOY,.39,.57)
		for lift:float in [1.33,h-rise,h+rise]:
			f.rod(base+Y*lift,base+Y*(lift+.112),.223,.222,12)
		f.paint(AMBER,.42,.24)
		f.box(base+Y*.916,Vector3(.431,.153,.57))
		f.paint(INK,.47,.51)
		f.bevel(base+at,Vector3(.418,rise*2.42,.868),Basis.IDENTITY,.055)
		for face:float in S:
			var z:=Z*(face*.321)
			f.paint(ALLOY,.48,.46)
			f.rod(at+z-X*half+Y*rise*s,at+z+X*half+Y*rise*s,.087,.087,10)
			f.rod(base+z*.56+at-Y*(rise+1.14),base+z+at-X*s*1.29-Y*rise,.086,.084,8)
			f.paint(POST,.54,.46)
			f.box(base+at+z*1.37,Vector3(.461,rise*2.18,.052))
			f.paint(ZINC,.35,.62)
			for dy:float in S:
				for dx:float in S:
					var p:=base+at+z*1.46+Y*rise*.72*dy+X*.141*dx
					f.rod(p,p+Z*face*.061,.043,.04,6)
		f.paint(INK,.5,.31)
		f.rod(base+at+Y*(rise+.1),base+at+Y*(rise+.195),.19,.18,10)
		f.paint(AMBER,.21,.1,1.85,5)
		f.rod(base+at+Y*(rise+.19),base+at+Y*(rise+.288),.106,.084,10)
	var bays:=ceili(half/.82)*2
	for i in bays:
		var node:=at+X*(half*(i*2./bays-1.))
		var end:=node+X*(half*2./bays)
		var y:=Y*rise*(1. if i%2 else -1.)
		f.paint(POST,.47,.55)
		for s:float in S:
			f.rod(node+y+Z*.321*s,end-y+Z*.321*s,.064,.064,7,false)
		f.rod(node+y-Z*.321,node+y+Z*.321,.063,.063,8)
		if i%2==0:
			f.paint(INK,.48,.23)
			f.box(node-Y*rise+X*half*2./bays,Vector3(4.*half/bays,.121,.287))
	f.paint(INK,.36,.26)
	f.rod(at-X*half-Y*(rise+.08),at+X*half-Y*(rise+.08),.058,.058,7)

# Letter contours come from the same type used on the platforms. They
# are screen-printed on the film, without 3D extrusion or extra draw calls.
func _word(words:String,font:Font,at:Vector2,bounds:Vector2,color:Color):
	var key:=words+font.resource_path
	if not _type.has(key):
		var die:=TextMesh.new()
		die.font=font
		die.text=words
		die.font_size=72
		die.pixel_size=1./72.
		die.depth=0.
		die.curve_step=3.
		_type[key]=[die.get_mesh_arrays(),die.get_aabb()]
	var data:Array=_type[key][0]
	var rect:AABB=_type[key][1]
	var metric:=minf(bounds.x/rect.size.x,bounds.y/rect.size.y)
	var base:=f._pos.size()
	f.paint(color,.38,.08,0.,4)
	for p:Vector3 in data[Mesh.ARRAY_VERTEX]:
		var q:=p-rect.get_center()
		var spot:=at+Vector2(q.x,q.y)*metric
		f._v(Vector3(spot.x,spot.y,.008),Z,spot,size)
	for i in data[Mesh.ARRAY_INDEX]:f._idx.append(base+i)

func _rect(at:Vector2,wh:Vector2,col:Color,layer:float,rotation:=.0):
	var k:=f._pos.size()
	f.paint(col,.51,.08,0.,3 if layer==0. else 4)
	for s:Vector2 in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1)]:
		var q:=at+(wh*s*.5).rotated(rotation)
		f._v(Vector3(q.x,q.y,layer),Z,q,size)
	f._idx.append_array([k,k+1,k+2,k,k+2,k+3])

func _arrow(at:Vector2,r:float,angle:float,col:Color):
	_rect(at+Vector2(0.,-.05*r).rotated(angle),Vector2(.185,.91)*r,col,.008,angle)
	for s:float in S:
		_rect(at+Vector2(s*.163,.255).rotated(angle)*r,Vector2(.18,.556)*r,col,.008,angle+s*.771)

func _panel(x:float,w:float,h:float,code:String,dest:String,exit_lane:bool,lanes:int):
	var old:=f.at
	f.at=old*Transform3D(Basis.IDENTITY,X*x)
	size=Vector2(w,h)*.5
	var narrow:=w<4.9
	var stop:=lanes<0
	var backing:=Color("9b342e") if stop else (BLUE if exit_lane else GREEN)
	f.paint(ALLOY,.43,.61)
	f.bevel(-Z*.065,Vector3(w+.056,h+.056,.112),Basis.IDENTITY,.036)
	f.paint(INK,.43,.51)
	for side:float in S:
		f.box(X*(w*.5+.026)*side-Z*.041,Vector3(.045,h+.11,.149))
		f.box(Y*(h*.5+.028)*side-Z*.071,Vector3(w+.084,.053,.203))
	var lamps:=maxi(1,roundi(w/1.72))
	for i in lamps:
		var q:=X*((i+.5)/lamps-.5)*w
		f.paint(POST,.54,.47)
		f.box(q-Z*.156,Vector3(.103,h-.103,.129))
		f.box(q+Y*(size.y+.035)+Z*.116,Vector3(.076,.091,.618))
		f.paint(INK,.41,.51)
		f.bevel(q+Y*(size.y+.042)+Z*.39,Vector3(.812,.157,.289),Basis.IDENTITY,.039)
		f.paint(WHITE,.22,.14,2.2,5)
		f.box(q+Y*(size.y-.038)+Z*.392,Vector3(.674,.027,.184))
		for s:float in S:
			f.paint(ZINC,.36,.53)
			var stud:=q+Y*(size.y-.122)*s
			f.rod(stud,stud+Z*.023,.022,.021,6)
	_rect(Vector2.ZERO,size*2.,backing,0.)
	if stop:
		_word("NO ENTRY",Type.BOLD,Vector2.ZERO,Vector2(w-.61,h*.43),WHITE)
	elif narrow:
		var accent:=AMBER if exit_lane else WHITE
		_rect(Vector2(-w*.236,h*.221),Vector2(w*.38,h*.30),accent,.003)
		_word(code,Type.SERIAL,Vector2(-w*.236,h*.221),Vector2(w*.32,h*.244),INK)
		_arrow(Vector2(w*.222,h*.212),h*.342,-.78 if exit_lane else 0.,accent)
		_word(dest,Type.BOLD,Vector2(.0,-h*.18),Vector2(w-.47,h*.345),WHITE)
	else:
		var left:=-w*.36
		_rect(Vector2(left,.0),Vector2(w*.203,h*.55),WHITE,.003)
		_rect(Vector2(left,.0),Vector2(w*.19,h*.497),Color("164479"),.005)
		_word(code,Type.SERIAL,Vector2(left,0.),Vector2(w*.164,h*.367),WHITE)
		_word(dest,Type.BOLD,Vector2(w*.056,h*.038),Vector2(w*.53,h*.46),WHITE)
		_arrow(Vector2(w*.399,0.),h*.568,0.,WHITE)
	if h>1.6 and not stop:
		for i in lanes:
			var q:=X*((i+.5)/lanes-.5)*w-Y*(size.y+.346)
			f.paint(INK,.48,.32)
			f.bevel(q,Vector3(1.05,.59,.201),Basis.IDENTITY,.046)
			f.box(q+Y*.292+Z*.061,Vector3(1.086,.052,.45))
			f.box(q-Z*.075+Y*.298,Vector3(.351,.34,.132))
			# Louvered lane indicators are discrete emitters recessed in a hood.
			f.paint(AMBER if exit_lane else Color("85ffc1"),.28,.12,2.27,5)
			for u in range(-4,5):
				for v in range(-3,4):
					var show:=(u==0 and v>=-3) or v==absi(u)-3 and absi(u)<=3
					if exit_lane:show=(u==v or (u==3 and v>=-1) or (v==3 and u>=-1))
					if show:
						var dot:=q+Vector3(u*.065,v*.065,.103)
						f.rod(dot,dot+Z*.015,.028,.023,6)
	f.at=old
