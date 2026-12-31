extends RefCounted
## Meridian. The web, flanges, walkways and rails share rings so there are
## no daylight cracks on the outside of a bend. All dimensions in metres.
const F=preload("res://scripts/relay_forge.gd")
const Wires=preload("res://scripts/vesper/rail_wires.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const Type=preload("res://scripts/vesper/typecase.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("212938")
const CONCRETE:=Color("b3b0a5")
const PEARL:=Color("afbabc")
const WEB:=Color("4b6570")
const EBONY:=Color("293a47")
const ORANGE:=Color("d06c36")
const HOT:=Color("ffbf72")
const ARC:=Color("bdf7ff")
const RED:=Color("ff3514")
const H:=58.
const FOOT:=Vector3(5.3,6.,5.3)
const LEG:=Vector3(3.25,50.,1.94)
const LEG_OFFSET:=9.16
# On a shared alignment the upper carriageway and the descending
# crossover leave a slot for a steel web between their outer parapets.
const SLOT_OFFSET:=9.285
const SLOT_TOP:=40.6
const SLOT_BASE:=24.2
const WEB_LEG:=Vector3(3.25,SLOT_TOP-SLOT_BASE,.37)
const PORTALS:=[46.,146.]
const COURT_EXTENSION:=6.
const STATION_FEET:=[Vector3(49.,.12,173.),Vector3(106.,.12,91.),Vector3(145.,.12,19.)]
const RETURN_FEET:=[Vector3(19.,.12,16.),Vector3(161.,.12,172.)]
const SIDE:=[-1.,1.]
# Sweeps carry distance, transverse coordinate and level in metres. The
# relay room and the local line use the forge's ordinary plate charts.
# Reuse forge payload slots 3..11, interpreted by skyrail.gdshader only.
const SLAB:=F.SCREEN
const WEB_FACE:=F.WELD
const KEEL:=F.CHASE
const FLANGE:=F.GLASS
const WALK:=F.SPIN_Y
const RELAY:=F.SPIN_Z
const METRO:=F.SPIN_X
const TUBE:=F.SWAY
const TRACK:=F.PULSE
static var _stock:={}
static var _coat:ShaderMaterial

static func roof_and_trucks(f:F):
	Wires.collector(f)
	# The striker plates ride at rail height (0.296 m above the slab).
	for s:float in SIDE:
		f.paint(INK,.43,.58)
		f.bevel(Vector3(s*3.72,2.986,0.),Vector3(3.79,.267,2.39),Basis.IDENTITY,.088)
		f.paint(WEB,.33,.48)
		f.box(Vector3(s*3.72,3.128,0.),Vector3(3.41,.028,2.03))
		for i in 7:
			f.paint(INK,.39,.62)
			f.box(Vector3(s*3.72+(i-3)*.44,3.168,0.),Vector3(.236,.068,1.74))
		for z:float in SIDE:
			f.paint(EBONY,.47,.51)
			f.box(Vector3(s*4.9,-.782,z*1.016),Vector3(2.23,.148,.397))
			f.paint(PEARL,.28,.65)
			f.box(Vector3(s*4.9,-.527,z*1.43),Vector3(2.18,.113,.083))
			f.box(Vector3(s*6.74,1.28,z*1.51),Vector3(.088,2.47,.085))
			f.paint(ORANGE,.31,.44)
			f.box(Vector3(s*5.91,2.66,z*1.442),Vector3(1.7,.223,.081))
			f.paint(INK,.39,.55)
			f.box(Vector3(s*3.377,2.68,z*1.457),Vector3(2.92,.293,.063))
			f.paint(HOT,.24,.15,2.28)
			for i in 6:
				f.box(Vector3(s*3.377+(i-2.5)*.39,2.68,z*1.494),Vector3(.26,.113,.034))
	f.paint(WEB,.3,.55)
	f.box(Vector3(0.,2.94,0.),Vector3(3.61,.11,1.28))
	for z:float in SIDE:
		f.paint(PEARL,.21,.66)
		f.rod(Vector3(-6.59,2.86,z*1.27),Vector3(6.59,2.86,z*1.27),.073,.073,6)

static func coat()->ShaderMaterial:
	if not _coat:
		_coat=ShaderMaterial.new()
		_coat.shader=preload("res://shaders/vesper/skyrail.gdshader")
		_coat.set_shader_parameter("concrete",preload("res://assets/vesper/wear/concrete_layers_02_diff_2k.jpg"))
		_coat.set_shader_parameter("alloy",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		_coat.set_shader_parameter("oxidation",preload("res://assets/vesper/wear/rusty_metal_03_diff_2k.jpg"))
		_coat.set_shader_parameter("grain",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
		_coat.set_shader_parameter("pores",preload("res://assets/vesper/wear/concrete_layers_02_nor_gl_2k.jpg"))
	return _coat

static func build(b:Batch,k:int,lod:int,sample:Callable,turn:float,court:=false):
	var key:=Vector3i(k,lod,int(court))
	var bend:=k>=2
	var far_z:=192. if k==1 else 0.
	# Feet outside the market shop rows, perimeter roads and charging
	# court. On the return bend the bow truss spans the whole plaza.
	var feet:Array=[]
	if k==3:
		feet=STATION_FEET
	elif k==2:
		feet=RETURN_FEET
	if not _stock.has(key):
		var f:=F.new()
		var path:Array[Transform3D]=[]
		var length:=turn if bend else 192.
		# Keep every curve sample and truss junction at the same station
		# along the track when crossing a streaming boundary.
		var steps:int=72 if bend else [48,24,12][lod]
		for i in steps+1:path.append(sample.call(k,length*i/steps))
		_girder(f,path,lod,k)
		if bend:
			for i in feet.size():
				var share:float=([.196,.535,.82] if k==3 else [.072,.88])[i]
				_mast(f,feet[i],sample.call(k,length*share),lod)
			if k==2:_bow(f,path,lod)
			if k==3:_service_deck(f,sample.call(k,105.),lod)
		else:
			for x:float in PORTALS:_portal(f,Vector3(x,0.,far_z),lod,_extension(court,x))
		_stock[key]=Batch.near_mesh(f)
	var frame:=Kit.mi(b.root,_stock[key],coat())
	frame.name="Meridian"
	Wires.meridian(b.root,k,lod,sample,turn if bend else 192.)
	if lod!=0:
		frame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	if k==3:
		var room:Transform3D=sample.call(k,105.)
		for s:float in SIDE:
			var axes:=room.basis*Basis(Y,PI if s<0. else 0.)
			var yaw:=atan2(axes.z.x,axes.z.z)
			var panel:=room.origin+axes*Vector3(3.8,-6.43,6.412)
			Type.raised(b.root,"MERIDIAN",Type.BOLD,panel,yaw,Vector2(12.82,1.93),.079,Color("e9e3c9"),1.29,true,275.)
			Type.raised(b.root,"R   05",Type.SERIAL,panel+axes.x*9.84,yaw,Vector2(4.1,1.42),.083,HOT,1.87,true,220.)
	for foot in feet:
		b.solid(foot+Y*3.,FOOT)
		b.solid(foot+Y*16.,Vector3(4.45,32.,4.45))
		if b.ground:b.ground.put(foot,FOOT)
	if not bend:
		for x:float in PORTALS:
			for sign_z:float in SIDE:
				var p:=Vector3(x,.12,far_z+sign_z*LEG_OFFSET+(_extension(court,x) if sign_z>0. else 0.))
				if k==0 and absf(p.z)<10.:
					b.solid(p+Y*(SLOT_BASE*.5),Vector3(LEG.x,SLOT_BASE,LEG.z))
					b.solid(Vector3(p.x,(SLOT_BASE+SLOT_TOP)*.5,sign_z*SLOT_OFFSET),WEB_LEG)
					b.solid(p+Y*((SLOT_TOP+50.)*.5),Vector3(LEG.x,50.-SLOT_TOP,LEG.z))
				else:b.solid(p+Y*25.,LEG)
				if b.ground:b.ground.put(p,LEG)

static func _beam(f:F,a:Vector3,b:Vector3,width:float,depth:float,ref:=Y):
	var dir:=(b-a).normalized()
	var side:=dir.cross(ref).normalized()
	f.box((a+b)*.5,Vector3(a.distance_to(b)+.033,depth,width),Basis(dir,side.cross(dir),side))

static func _ribbon(f:F,path:Array[Transform3D],a:Vector2,b:Vector2,axis:=Vector2.INF,ring:=-1):
	var base:=f._pos.size()
	var across:=b-a
	# The section coordinates are (lateral Z, height Y), not (Y,Z).
	# Clockwise winding gives tangent X crossed with the section edge.
	var normal:=Vector3(0.,-across.x,across.y).normalized()
	var other:=normal
	if axis!=Vector2.INF:
		# Rolled tubing shares radial normals, with a hint of the die facets.
		other=normal.slerp(Vector3(.0,b.y-axis.y,b.x-axis.x).normalized(),.88)
		normal=normal.slerp(Vector3(.0,a.y-axis.y,a.x-axis.x).normalized(),.88)
	var step:=path[0].origin.distance_to(path[1].origin)
	var width:=across.length()
	# Unwrap cylindrical stock once round its circumference. Keep the
	# longitudinal and transverse coordinates in UV2 for the joint masks.
	var start:=ring*.125 if ring>=0 else 0.
	if ring>=0:width=.125
	for i in path.size():
		var t:=path[i]
		f._v(t*Vector3(0.,a.y,a.x),t.basis*normal,Vector2(i*step,start),a)
		f._v(t*Vector3(0.,b.y,b.x),t.basis*other,Vector2(i*step,width+start),b)
		if i>0:
			var k:=base+i*2-2
			f._idx.append_array([k,k+1,k+2,k+1,k+3,k+2])

static func _strip(f:F,path:Array[Transform3D],a:float,b:float,width:float,depth:float,r:=0.):
	var x:=a-width*.5
	var z:=a+width*.5
	var y:=b-depth*.5
	var w:=b+depth*.5
	var coord:=[Vector2(x,w),Vector2(x,y),Vector2(z,y),Vector2(z,w)] if r==0. else [
		Vector2(x,w-r),Vector2(x,y+r),Vector2(x+r,y),Vector2(z-r,y),
		Vector2(z,y+r),Vector2(z,w-r),Vector2(z-r,w),Vector2(x+r,w)]
	for i in coord.size():_ribbon(f,path,coord[i],coord[(i+1)%coord.size()])

static func _pipe(f:F,path:Array[Transform3D],p:Vector2,r:float):
	var prev:=p+Vector2.RIGHT*r
	for j in 8:
		var next:=p+Vector2.from_angle((j+1)*TAU/8.)*r
		_ribbon(f,path,prev,next,p,j)
		prev=next

static func _girder(f:F,stations:Array[Transform3D],lod:int,k:int):
	# Longitudinal steel box with inclined webs and sheltering slab.
	var near:=lod==0
	# Keep all curve rings. Straight runs only need four panels, regardless
	# of the spacing of the rail posts and utility hangers below.
	var path:=stations
	if k<2:
		path=[]
		for j in 5:path.append(stations[j*(stations.size()-1)/4])
	f.paint(CONCRETE,.73,.06,0.,SLAB)
	_strip(f,path,0.,-.56,12.8,.91,.095 if near else 0.)
	f.paint(Color("546473"),.46,.48,0.,WEB_FACE)
	_ribbon(f,path,Vector2(-5.67,-1.),Vector2(-3.76,-3.86))
	_ribbon(f,path,Vector2(3.76,-3.86),Vector2(5.67,-1.))
	f.paint(Color("69828a"),.55,.42,0.,KEEL)
	_strip(f,path,0.,-3.84,7.95,.32,.068 if near else 0.)
	for s:float in SIDE:
		f.paint(WEB,.47,.39,0.,FLANGE)
		_strip(f,path,s*5.86,-1.51,.74,1.62)
		f.paint(ORANGE,.43,.44,0.,FLANGE)
		_strip(f,path,s*5.97,-2.29,1.12,.31,.055 if near else 0.)
		f.paint(INK,.51,.47,0.,FLANGE)
		_strip(f,path,s*3.13,-4.04,.61,.31)
		if lod==2:continue
		f.paint(WEB,.49,.44,0.,WALK)
		_strip(f,path,s*6.22,.21,.32,.71,.044 if near else 0.)
		f.paint(PEARL,.32,.55,0.,TUBE if near else WALK)
		if near:_pipe(f,path,Vector2(s*6.22,1.09),.072)
		else:_strip(f,path,s*6.22,1.09,.14,.14)
		f.paint(Color("859193"),.55,.34,0.,TRACK)
		_strip(f,path,s*2.96,-.06,3.68,.29)
		for r:float in SIDE:
			f.paint(INK,.38,.47,0.,TRACK)
			_strip(f,path,s*2.96+r*1.18,.14,.44,.21)
			f.paint(PEARL,.22,.72,0.,TRACK)
			_strip(f,path,s*2.96+r*1.18,.25,.19,.092)
		if lod==0:
			f.paint(Color("8b8173"),.4,.62,0.,TUBE)
			_pipe(f,path,Vector2(s*5.64,-2.62),.124)
			f.paint(PEARL,.39,.59,0.,TUBE)
			_pipe(f,path,Vector2(s*6.22,.82),.035)
			f.paint(INK,.54,.38,0.,WALK)
			_strip(f,path,s*5.38,-.046,1.08,.127)
			f.paint(Color("c88b45"),.43,.41,0.,WALK)
			_strip(f,path,s*6.03,.094,.069,.181)
			f.paint(Color("738188"),.42,.6,0.,TRACK)
			_strip(f,path,s*.23,.17,.28,.49)
	if near:
		f.paint(INK,.47,.53,0.,FLANGE)
		_strip(f,path,-.15,-4.063,1.63,.17)
		for wire:float in [-.72,-.41,.18]:
			f.paint(Color("978374") if wire>0. else WEB,.48,.53,0.,TUBE)
			_pipe(f,path,Vector2(wire,-4.285),.128 if wire>0. else .104)
		f.paint(PEARL,.42,.61,0.,FLANGE)
		_strip(f,path,-1.94,-4.056,.19,.18)
		_strip(f,path,1.81,-4.035,.16,.16)
	var freq:=1<<lod
	for i in stations.size()-1:
		var t:=stations[i]
		var u:=stations[i+1]
		var n:=i*freq
		if lod==2:continue
		f.at=t
		for s:float in SIDE:
			f.paint(PEARL,.38,.71)
			f.box(Vector3(0.,.79,s*6.22),Vector3(.112,.61,.132))
			if n%4==0:
				f.paint(INK,.43,.66)
				f.box(Vector3(0.,-1.04,s*6.31),Vector3(.46,2.86,.61))
				f.paint(WEB,.37,.62)
				f.bevel(Vector3(0.,-1.52,s*6.64),Vector3(.526,.78,.166),Basis.IDENTITY,.033)
				f.paint(HOT if n%12 else ARC,.22,.16,2.38)
				for j in 3:
					f.box(Vector3(0.,-1.52+(j-1)*.196,s*6.725),Vector3(.325,.134,.064))
			if lod>0:continue
			# Retaining dogs sit below the running head (+296 mm).
			for r:float in SIDE:
				var guide:=s*2.96+r*1.18
				f.paint(WEB,.54,.51)
				f.box(Vector3(0.,.121,guide),Vector3(.264,.106,.624))
				if n%2==0:
					f.paint(ORANGE,.53,.36)
					f.box(Vector3(.0,.196,guide+r*.218),Vector3(.144,.066,.172))
			var lip:=Vector3(0.,1.09,s*6.22)
			f.paint(WEB,.44,.56)
			f.rod(lip-X*.089,lip+X*.089,.089,-1.,8,false)
			f.box(Vector3(0.,.582,s*6.22),Vector3(.244,.082,.232))
			var drain:=Vector3(.0,-2.62,s*5.64)
			f.paint(PEARL,.47,.54)
			f.rod(drain-X*.103,drain+X*.103,.158,-1.,8,false)
			f.box(drain+Y*.143,Vector3(.151,.228,.193))
			f.paint(INK,.59,.66)
			f.box(Vector3(.0,-1.48,6.23*s),Vector3(.17,1.43,.23))
			f.paint(WEB,.5,.51)
			_beam(f,Vector3(0.,-.91,s*5.63),Vector3(0.,-3.96,s*3.62),.31,.26,X)
			if n%6==2:
				f.paint(INK,.42,.66)
				f.bevel(Vector3(0.,-4.16,s*2.73),Vector3(2.84,.32,1.14),Basis.IDENTITY,.064)
				f.paint(PEARL,.37,.59)
				f.box(Vector3(.0,-4.328,s*2.73),Vector3(2.57,.076,.655))
				f.paint(HOT if n%18==2 else ARC,.21,.13,2.38)
				for j in 3:
					f.box(Vector3((j-1)*.792,-4.38,s*2.73),Vector3(.646,.078,.35))
		if near and n%2==0:
			f.paint(PEARL,.47,.57)
			f.box(Vector3(0.,-4.433,-.15),Vector3(.187,.083,1.787))
			for z:float in [-.985,.685]:
				f.box(Vector3(0.,-4.182,z),Vector3(.152,.496,.087))
		if n%4==0:
			f.paint(INK,.51,.52)
			f.box(Vector3(0.,-4.,0.),Vector3(.386,.52,8.12))
		if n%12==0:
			f.paint(EBONY,.32,.48)
			for s:float in SIDE:
				_beam(f,Vector3(0.,-.6,s*6.04),Vector3(0.,6.84,s*5.58),.33,.44,X)
				f.paint(PEARL,.32,.58)
				_beam(f,Vector3(0.,5.28,s*5.69),Vector3(0.,6.69,s*3.93),.3,.38,X)
				f.paint(EBONY,.32,.48)
			f.box(Y*6.82,Vector3(.47,.47,11.67))
			f.paint(INK,.47,.55)
			f.rod(Y*7.002,Y*7.151,.247,.204,10)
			f.paint(RED,.26,.1,3.2,F.BLINK)
			f.rod(Y*7.147,Y*7.328,.172,.151,10)
			f.paint(WEB,.44,.51)
			f.rod(Y*7.321,Y*7.369,.179,.119,10)
			f.box(Y*6.562,Vector3(.424,.118,3.31))
			if near:
				for s:float in SIDE:
					var joint:=Vector3(.0,6.812,5.481*s)
					f.paint(WEB,.53,.46)
					f.bevel(joint,Vector3(.573,.591,.808),Basis.IDENTITY,.046)
					for side:float in SIDE:
						var head:=joint+Z*side*.258
						f.paint(PEARL,.37,.55)
						f.rod(head-X*.327,head+X*.327,.063,.063,6)
						f.paint(ORANGE,.41,.41)
						f.box(joint-Y*(.461+side*.147)+Z*.159*s,Vector3(.457,.084,.421))
			f.paint(HOT,.27,.07,2.44)
			for j in 4:f.box(Y*6.488+Z*(j-1.5)*.791,Vector3(.307,.058,.717))
		if lod==0 and k>=2:
			f.at=Transform3D.IDENTITY
			for s:float in SIDE:
				f.paint(PEARL,.4,.64)
				_beam(f,t*Vector3(0.,-1.84,s*6.32),u*Vector3(0.,-1.84,s*6.32),.14,.096)
	f.at=Transform3D.IDENTITY

# A straight crossing over the transfer plaza needs a wider eastern
# portal. The south leg must clear the single-turn collector taper.
static func _extension(court:bool,x:float)->float:
	return COURT_EXTENSION if court and x==PORTALS[1] else 0.

static func _slotted_leg(f:F,p:Vector3,s:float,lod:int):
	var center:=Z*s*SLOT_OFFSET+Y*((SLOT_BASE+SLOT_TOP)*.5)
	f.paint(CONCRETE,.68,.04)
	f.bevel(p+Y*(.12+SLOT_BASE*.5),Vector3(LEG.x,SLOT_BASE,LEG.z),Basis.IDENTITY,.28)
	f.bevel(p+Y*((SLOT_TOP+50.1)*.5),Vector3(LEG.x,50.1-SLOT_TOP,LEG.z),Basis.IDENTITY,.28)
	f.paint(WEB,.41,.51)
	f.box(center,Vector3(3.19,WEB_LEG.y+.22,.238))
	if lod==2:return
	# Edge flanges, load spreaders and recessed stiffeners stay inside
	# the steel section even where the two decks pass at the same level.
	for side:float in SIDE:
		f.paint(EBONY,.39,.63)
		f.box(center+X*side*1.537,Vector3(.175,WEB_LEG.y,WEB_LEG.z))
		var cap:=p+Y*(SLOT_TOP+.36 if side>0. else SLOT_BASE-.36)
		f.box(cap,Vector3(3.41,.88,2.03))
		f.paint(ORANGE,.43,.48)
		f.box(cap-Y*side*.266,Vector3(3.45,.164,2.08))
		if lod!=0:continue
		var face:=center+Z*side*.139
		f.paint(PEARL,.43,.51)
		for j in range(-1,2):
			f.box(face+X*j*.737,Vector3(.063,WEB_LEG.y,.076))
		for j in range(-3,4):
			f.paint(WEB,.37,.57)
			var lap:=face+Y*(j*2.38)
			f.box(lap,Vector3(2.98,.23,.056))
			f.paint(PEARL,.4,.56)
			for i in 8:
				var bolt:=lap+X*(i-3.5)*.366+Z*side*.029
				f.rod(bolt,bolt+Z*side*.016,.027,-1.,6)

static func _portal(f:F,at:Vector3,lod:int,extension:float):
	# The street keeps a pedestrian strip behind each foot; the aperture
	# over the road remains clear up to the beam under the train.
	f.at=Transform3D(Basis.IDENTITY,at)
	for s:float in SIDE:
		var p:=Z*(LEG_OFFSET*s+(extension if s>0. else 0.))
		var slotted:=at.z==0. and absf(p.z)<10.
		if slotted:_slotted_leg(f,p,s,lod)
		else:
			f.paint(CONCRETE,.68,.04)
			f.bevel(p+Y*25.13,LEG,Basis.IDENTITY,.28)
		f.paint(CONCRETE,.68,.04)
		f.box(p+Y*48.,Vector3(3.22,6.,1.9))
		# The descending westbound carriageway passes between the knees.
		_beam(f,p+Y*(46.8 if slotted else 41.4),Y*51.93+s*Z*3.81,2.92,1.69)
		if lod==2:continue
		f.paint(INK,.46,.57)
		f.box(p+Y*42.,Vector3(3.44,1.58,2.33))
		f.box(p+Y*1.83,Vector3(3.48,3.42,2.11))
		f.paint(ORANGE,.36,.51)
		f.box(p+Y*2.34,Vector3(3.51,.47,2.19))
		f.paint(EBONY,.49,.67)
		var end:=21. if slotted else 45.
		f.box(p+Y*((end+3.)*.5)+Z*s*.968,Vector3(.82,end-3.,.29))
		f.paint(PEARL,.37,.69)
		f.rod(p+Y*.24+Z*s*1.16,p+Y*(end-1.9)+Z*s*1.16,.172,.16,7)
		if lod!=0:continue
		for i in (5 if slotted else 12):
			f.paint(WEB,.48,.62)
			f.box(p+Y*(4.3+i*3.45)+Z*s*1.19,Vector3(1.31,.22,.44))
			if i%3==1:
				f.paint(HOT,.31,.24,1.92)
				f.box(p+Y*(4.72+i*3.45)+Z*s*1.34,Vector3(.31,.56,.21))
	_cap(f,lod,extension)
	f.at=Transform3D.IDENTITY

static func _cap(f:F,lod:int,extension:=0.):
	f.paint(CONCRETE,.74,.05)
	f.bevel(Y*51.6+Z*(extension*.5),Vector3(3.39,2.48,20.91+extension),Basis.IDENTITY,.27)
	for s:float in SIDE:
		f.paint(INK,.44,.56)
		f.box(Y*53.14+Z*s*2.84,Vector3(2.22,1.36,1.68))
		if lod==2:continue
		f.paint(ORANGE,.34,.42)
		f.box(Y*53.28+Z*s*2.84,Vector3(2.49,.24,1.91))
		f.paint(WEB,.42,.54)
		f.bevel(Y*53.84+Z*s*2.84,Vector3(2.69,.39,2.12),Basis.IDENTITY,.073)
		f.bevel(Y*52.89+Z*s*2.84,Vector3(2.96,.24,2.32),Basis.IDENTITY,.043)
		if lod==0:
			for x:float in SIDE:
				for z:float in SIDE:
					var stud:=Vector3(x*1.253,53.,s*2.84+z*.933)
					f.paint(PEARL,.35,.61)
					f.rod(stud,stud+Y*.17,.094,-1.,6)
		f.paint(HOT,.24,.11,3.2)
		f.box(Y*51.2+Z*(s*10.46+(extension if s>0. else 0.)),Vector3(1.43,.19,.076))

static func _mast(f:F,p:Vector3,t:Transform3D,lod:int):
	var hat:=t.origin-Y*H
	var spin:=t.basis
	var base:=p+Y*31.
	f.paint(CONCRETE,.74,.06)
	f.bevel(p+Y*16.,Vector3(4.45,32.,4.45),Basis.IDENTITY,.33)
	f.bevel(p+Y*3.,FOOT,Basis.IDENTITY,.36)
	if p==RETURN_FEET[0]:
		# Keep the lower casting and track bearings. The two arms now
		# branch over the descending road instead of through its shoulder.
		var neck:=p+Y*44.47+Z*1.74
		_beam(f,base,neck,2.91,4.09,X)
		for face:float in SIDE:
			f.paint(WEB,.4,.57)
			_beam(f,base+X*face*2.04,neck+X*face*2.04,2.41,.18,X)
			f.paint(ORANGE,.45,.46)
			_beam(f,base+X*face*2.14,neck+X*face*2.14,.59,.063,X)
		f.paint(INK,.36,.58)
		f.bevel(neck,Vector3(4.73,1.96,5.52),Basis.IDENTITY,.22)
		f.paint(ORANGE,.4,.52)
		f.box(neck-Y*.33,Vector3(4.79,.29,5.59))
		base=neck
	for s:float in SIDE:
		var b:=hat+Y*51.76+spin.z*s*7.53
		f.paint(CONCRETE,.66,.06)
		_beam(f,base+spin.z*s*.88,b,3.3,2.64,spin.x)
		f.paint(WEB,.38,.54)
		_beam(f,base+spin.z*s*.88+spin.x*1.52,b+spin.x*1.52,.28,1.69,spin.x)
		if lod==2:continue
		f.paint(ORANGE,.41,.54)
		_beam(f,base+spin.z*s*.88+spin.x*1.73,b+spin.x*1.73,.14,.49,spin.x)
		for side:float in SIDE:
			f.paint(INK,.42,.52)
			var tube:=p+X*s*1.29+Z*side*2.38
			f.rod(tube+Y*5.71,tube+Y*32.41,.226,.186,8)
			if lod==0:
				for j in 7:
					f.paint(PEARL,.37,.51)
					f.box(tube+Y*(6.48+3.89*j),Vector3(.61,.21,.57))
	for h:float in [1.8,5.81,30.41]:
		f.paint(INK,.4,.62)
		f.box(p+Y*h,Vector3(5.55,1.02,5.55))
		f.paint(ORANGE,.53,.33)
		f.box(p+Y*(h+.21),Vector3(5.66,.25,5.66))
	if lod==0:
		for j in 4:
			f.at=Transform3D(Basis(Y,j*PI*.5),p)
			f.paint(INK,.5,.43)
			f.bevel(Vector3(0.,3.92,2.64),Vector3(3.26,1.88,.31),Basis.IDENTITY,.11)
			for i in 5:
				f.paint(ORANGE,.42,.46)
				f.box(Vector3((i-2)*.55,3.85,2.804),Vector3(.28,1.06,.05),Basis(Z,.43))
			f.paint(HOT,.24,.12,2.52)
			f.box(Vector3(0.,4.61,2.83),Vector3(2.77,.112,.08))
	f.at=Transform3D(spin,hat)
	_cap(f,lod)
	f.at=Transform3D.IDENTITY

static func _service_deck(f:F,pivot:Transform3D,lod:int):
	# Suspended inspection walk and glazed relay room on the straight
	# tangent. Its floor stays well above the highest signal gantry.
	f.at=pivot
	f.paint(EBONY,.41,.45)
	f.bevel(-Y*5.97,Vector3(33.,4.31,11.91),Basis.IDENTITY,.32)
	f.paint(Color("819195"),.51,.34,0.,RELAY)
	f.bevel(-Y*8.07,Vector3(34.7,.45,13.7),Basis.IDENTITY,.083)
	if lod<2:
		f.paint(INK,.47,.57)
		f.box(Vector3(0.,-8.557,.0),Vector3(33.36,.472,1.24))
		for z:float in [-.353,.0,.353]:
			f.paint(PEARL if z==0. else WEB,.47,.59)
			f.rod(Vector3(-16.71,-8.867,z),Vector3(16.71,-8.867,z),.149,-1.,8)
		for j in 7:
			var x:=(j-3)*5.283
			f.paint(WEB,.45,.53)
			f.box(Vector3(x,-9.02,.0),Vector3(.21,.148,1.48))
			for r:float in SIDE:
				f.box(Vector3(x,-8.66,r*.678),Vector3(.21,.736,.128))
	for s:float in SIDE:
		f.at=pivot*Transform3D(Basis(Y,PI if s<0. else 0.),Vector3.ZERO)
		f.paint(ORANGE,.32,.39)
		f.box(Vector3(0.,-4.22,6.27),Vector3(34.2,.62,1.47))
		f.paint(INK,.44,.43)
		f.box(Vector3(6.52,-6.39,6.022),Vector3(19.46,2.94,.766))
		for i in 7:
			var x:=-14.85+1.71*i
			f.paint(ARC if i in [1,2,6] else HOT,.25,.42,.33 if i%3 else .68)
			f.box(Vector3(x,-6.066,6.),Vector3(1.59,1.74,.23))
			f.paint(INK,.43,.36)
			f.box(Vector3(x,-5.67,6.19),Vector3(1.74,.126,.17))
		if lod==2:continue
		for x:float in [-16.25,-3.39,10.98,16.32]:
			f.paint(WEB,.38,.58)
			f.box(Vector3(x,-5.25,6.31),Vector3(.51,6.15,.94))
			f.paint(ORANGE,.36,.41)
			f.box(Vector3(x,-6.61,6.84),Vector3(.39,2.85,.18))
		f.paint(WEB,.43,.55)
		f.bevel(Vector3(.0,-8.49,5.71),Vector3(34.04,.54,.57),Basis.IDENTITY,.083)
		f.paint(INK,.47,.61)
		f.box(Vector3(.0,-8.759,5.71),Vector3(34.23,.122,.844))
		f.paint(PEARL,.44,.58)
		f.rod(Vector3(-17.,-8.428,6.31),Vector3(17.,-8.428,6.31),.182,-1.,9)
		for x:float in [-13.5,-8.,-2.,4.,9.,14.]:
			f.paint(INK,.45,.56)
			f.box(Vector3(x,-8.42,2.94),Vector3(.23,.51,5.61))
			f.paint(WEB,.49,.52)
			f.box(Vector3(x,-8.66,2.94),Vector3(.49,.104,5.61))
			if x in [-13.5,-2.,9.]:
				f.paint(PEARL,.44,.61)
				f.bevel(Vector3(x,-8.813,3.83),Vector3(.661,.218,2.75),Basis.IDENTITY,.044)
				f.paint(HOT,.21,.17,2.24)
				for j in 3:
					f.box(Vector3(x,-8.946,3.83+(j-1)*.78),Vector3(.342,.092,.647))
			elif lod==0:
				f.paint(EBONY,.48,.47)
				f.bevel(Vector3(x+1.39,-8.452,2.9),Vector3(1.926,.439,2.42),Basis.IDENTITY,.087)
				f.paint(PEARL,.51,.46)
				for j in 7:
					f.box(Vector3(x+1.39,-8.703,2.9+(j-3)*.269),Vector3(1.55,.083,.173),Basis(X,.367))
		if lod==0:
			for j in 15:
				f.paint(PEARL,.33,.54)
				f.box(Vector3(-16.52+2.36*j,-4.024,6.941),Vector3(.087,1.64,.08))
			for h:float in [-3.27,-3.69]:
				f.rod(Vector3(-16.57,h,6.941),Vector3(16.57,h,6.941),.059,-1.,8)
	f.at=Transform3D.IDENTITY

static func _bow(f:F,path:Array[Transform3D],lod:int):
	# Twin parabolic ribs over the unsupported centre of the return.
	var bays:=path.size()-1
	for s:float in SIDE:
		var last:=Vector3.ZERO
		var bottom:=Vector3.ZERO
		for i in range(bays/9,8*bays/9+1):
			var u:=float(i*9-bays)/(7.*bays)
			var rail:=path[i]*Vector3(.0,-1.9,s*7.68)
			var point:=rail+Y*(1.41+4.*32.*u*(1.-u))
			var low:=point-Y*(1.9+10.*u*(1.-u))
			if last!=Vector3.ZERO:
				f.paint(ORANGE,.4,.44)
				_beam(f,last,point,1.73,2.47)
				f.paint(PEARL,.37,.58)
				_beam(f,last+Y*1.23,point+Y*1.23,1.79,.16)
				f.paint(EBONY,.42,.59)
				_beam(f,last-Y*1.23,point-Y*1.23,1.86,.19)
				_beam(f,bottom,low,1.04,.72)
				if lod<2:
					f.paint(ORANGE,.42,.46)
					_beam(f,low,last,.53,.5)
					f.paint(INK,.33,.62)
					_beam(f,low,point,.31,.39,path[i].basis.z)
					f.paint(WEB,.37,.52)
					f.box(point,Vector3(.41,2.69,1.99),path[i].basis)
			bottom=low
			last=point
			if i%maxi(1,bays/18)!=0:continue
			f.paint(EBONY,.44,.53)
			_beam(f,rail,rail-path[i].basis.z*s*3.,.72,1.16)
			f.paint(PEARL,.26,.62)
			for x:float in SIDE:
				var toe:=rail+path[i].basis.x*x*.275
				var tip:=point+path[i].basis.x*x*.275
				f.rod(toe,tip,.112,.101,7)
				if lod==0:
					f.paint(INK,.42,.58)
					f.rod(toe-Y*.17,toe+Y*1.83,.231,.158,7)
					f.paint(HOT,.23,.12,2.12)
					f.rod(toe+Y*1.43,toe+Y*1.61,.19,.19,7)
					f.paint(PEARL,.26,.62)
			if point.y>H+11. and i%(bays/9)==0:
				f.paint(EBONY,.4,.51)
				_beam(f,point,point-path[i].basis.z*s*7.7,.92,1.32)
				f.paint(INK,.4,.42)
				f.rod(point+Y*1.3,point+Y*1.73,.31,.15,8)
				f.paint(RED,.2,.16,4.8,F.BLINK)
				f.rod(point+Y*1.73,point+Y*2.04,.128,.115,8)

static func end_shed(b:Batch,west:bool,lod:int):
	var p:=Vector3(21. if west else 171.,H,0.)
	for s:float in SIDE:
		b.box(p+Z*s*6.74+Y*3.8,Vector3(42.,7.6,.42),INK)
	b.box(p+Y*7.91,Vector3(42.,.74,14.5),WEB)
	b.box(p+X*(-20. if west else 20.)+Y*3.8,Vector3(.93,7.6,13.2),INK)
	if lod==0:
		b.box(p+Y*7.36,Vector3(42.,.16,4.2),HOT,b.glow)
