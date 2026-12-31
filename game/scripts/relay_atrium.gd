extends Node3D
## Shared open transfer hall on the east side of the ring. Each flight
## has an inclined collision plane, two driven lanes and moving treads.
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const L=preload("res://scripts/relay_levels.gd")
const Boarding=preload("res://scripts/boarding_details.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const DARK:=Color("172432")
const STEEL:=Color("476074")
const PALE:=Color("adbfc5")
const GOLD:=Color("ffc17c")
const BLUE:=Color("74d4e7")
const LEFT:=114.
const OUT:=182.
const BACK:=171.
const BAY:=137.
const SHIP:=121.
const SPEED:=5.4
const Vista=preload("res://scripts/relay_vista.gd")
var vista:Vista
var city:RingCity
var shore
var body:=StaticBody3D.new()
var f:F
var lanes:Array=[]
var pads:Array=[]
var buttons:Array=[]
var flight:Dictionary={}
const Hull=preload("res://scripts/traffic_hull.gd")
var camera:Camera3D
var panel:Control
var last_landing:=-1
var belt_shader:Shader
var belt_bodies:=[]
var last_up:=Basis(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO)

func build(ring:RingCity, loading = null):
	city=ring
	f=F.new(loading,"transfer_atrium")
	name="TransferAtrium"
	belt_shader=load("res://shaders/relay_steps.gdshader")
	add_child(body)
	_hull()
	var craft:=Boarding.shuttle()
	var berths:=[]
	var mouths:=[]
	for deck in L.IDS.size():
		if loading: await loading.step()
		_landing(deck,craft)
		berths.append(Transform3D(Basis.IDENTITY,Vector3(SHIP,L.LANDINGS[deck],BAY)))
		if deck==6:continue
		var low:float=L.LANDINGS[deck]
		var high:float=L.LANDINGS[deck+1]
		var mid:=(low+high)*.5
		var run:=(high-low)*.81
		var turn:=LEFT+run
		_flight(Vector3(LEFT,low,OUT),Vector3(turn,mid,OUT),deck)
		_flight(Vector3(turn,mid,BACK),Vector3(LEFT,high,BACK),deck)
		mouths.append(Transform3D(Basis.IDENTITY,Vector3(LEFT,low,OUT)))
		mouths.append(Transform3D(Basis(Y,PI),Vector3(turn,mid,OUT)))
		mouths.append(Transform3D(Basis(Y,PI),Vector3(turn,mid,BACK)))
		mouths.append(Transform3D(Basis.IDENTITY,Vector3(LEFT,high,BACK)))
		_box(STEEL,Vector3(turn+5.,mid-.42,176.5),Vector3(10.,.84,20.8))
		_guard(Vector3(turn+10.,mid,166.1),Vector3(turn+10.,mid,186.9))
		for z in [166.1,186.9]:_guard(Vector3(turn,mid,z),Vector3(turn+10.,mid,z))
		_guard(Vector3(turn,mid,175.1),Vector3(turn,mid,177.9))
		_box(DARK,Vector3(turn+9.96,2.16+mid,176.5),Vector3(.18,.94,5.24),false)
		for z in [174.4,178.6]:_box(STEEL,Vector3(turn+9.98,1.5+mid,z),Vector3(.09,.84,.086),false)
		_sign("TURN    /    "+L.DECK[deck]+"   -   "+L.DECK[deck+1],Vector3(turn+9.866,2.16+mid,176.5),-90.,GOLD,104)
	# The 1,100 m atrium is one mesh. Keep small equipment in cullable
	# batches so the other six floors do not have to render their fittings.
	F.many(self,"TaxiApron",Boarding.berth(),W.lit([[Vector3(-3.2,3.7,.9),8.1,BLUE,1.52]]),berths,[],76.,false,0.,43.)
	F.many(self,"EscalatorEntry",Boarding.gate(),W.lit([[Vector3(-2.3,2.9,0),6.4,PALE,1.9]]),mouths,[],63.,false,0.,43.)
	f.place(self,"Atrium",Mats.sm("relay_prop"),0.,false,loading)
	f=null
	camera=Camera3D.new()
	camera.fov=70.
	camera.far=2500.
	camera.near=.075
	add_child(camera)
	hide()

func _box(col:Color,pt:Vector3,size:Vector3,solid:=true,glow:=0.,basis:=Basis.IDENTITY):
	f.paint(col,.37,.44,glow)
	f.box(pt,size,basis)
	if solid:Kit.box_part(body,pt,size,basis)

func _sign(text:String,pt:Vector3,rot:float,c:Color,size:int):
	var l:=Kit.label(self,text,pt,size,c,1.,Y*rot,Kit.Type.DATA if size==180 else Kit.Type.DIN,"paint" if size==180 else "glass")
	l.visibility_range_end=105.

func _guard(a:Vector3,b:Vector3):
	var length:=a.distance_to(b)
	var tr:=Basis(Y,-atan2(b.z-a.z,b.x-a.x))
	var mid:=(a+b)*.5
	# Glazed safety curb with a solid spine at hip height.
	_box(DARK,mid+Y*.49,Vector3(length,.98,.16),false,.0,tr)
	_box(STEEL,mid+Y*1.16,Vector3(length,.28,.24),false,0.,tr)
	_box(BLUE,mid+Y*1.32,Vector3(length,.04,.21),false,.64,tr)
	Kit.box_part(body,mid+Y*.79,Vector3(length,1.58,.19),tr)

func _hull():
	# A full-height sight line between the stacked landings.
	_box(STEEL,Vector3(102.7,-179.,134.),Vector3(.43,72.,54.),false)
	for x in [102.7,322.]:
		for z in [106.,133.,160.]:
			_box(STEEL,Vector3(x,346.,z),Vector3(.75,1118.,.96),false)
			_box(BLUE,Vector3(x,346.,z+.51),Vector3(.28,1118.,.065),false,.52)
		for n in 28:
			_box(STEEL,Vector3(x,-196.+n*40.,133.),Vector3(.78,.85,54.),false)
	_box(DARK,Vector3(212.,350.,206.68),Vector3(194.,1140.,.79),false)
	_box(DARK,Vector3(322.,350.,177.),Vector3(.43,1140.,53.),false)
	# Deep facade with open slots only at the two control hall exits.
	for span in [[-212.,-205.],[-193.,-155.],[-143.,905.]]:
		_box(STEEL,Vector3(102.7,(span[0]+span[1])*.5,183.5),Vector3(.48,span[1]-span[0],45.),false)
	for j in 53:
		var height:=-179.+j*20.
		if absf(height+151.)<9.:continue
		_box(DARK,Vector3(103.1,height,181.),Vector3(.72,3.4,44.),false)
		for n in 12:_box(GOLD if (j+n)%6 else BLUE,Vector3(103.51,height,162.+n*3.62),Vector3(.08,1.6,2.27),false,.39)
	_box(STEEL,Vector3(211.,-212.,156.),Vector3(222.,.65,102.),false)
	for i in 9:_box(STEEL,Vector3(119.+i*24.,905.,156.),Vector3(1.28,.82,102.),false)
	for z in [106.6,206.1]:
		for i in 9:
			var x:=121.+i*24.
			_box(STEEL,Vector3(x,349.,z),Vector3(.76 if z<150. else 3.42,1120.,1.25),false)
			_box(BLUE,Vector3(x,349.,z+signf(155.-z)*.68),Vector3(.17,1114.,.08),false,.56)
		for i in (28 if z<150. else 55):
			var y:=-201.+i*(40. if z<150. else 20.)
			_box(STEEL,Vector3(218.,y,z),Vector3(201.,.68 if z<150. else 1.65,1.64),false)
			for j in 9:
				_box(GOLD if i%4==0 else BLUE,Vector3(122.+j*24.,y+.13,z+signf(155.-z)*.89),Vector3(13.,.19,.13),false,.53)
	for i in 46:
		var y:=-205.+i*24.
		# Slender guide posts leave the observation glass clear.
		for z in [114.,157.]:
			for x in [129.,236.]:
				_box(STEEL,Vector3(x,y+12.,z),Vector3(.52,24.,.52),false)
				_box(BLUE,Vector3(x,y+.83,z),Vector3(.82,1.66,.82),false,.93)
		_box(DARK,Vector3(238.,y,135.5),Vector3(1.8,1.44,44.),false)

func _landing(deck:int,craft:Mesh):
	var y:float=L.LANDINGS[deck]
	var c:Color=L.HUE[deck]
	_box(STEEL,Vector3(109.,y-.56,158.),Vector3(10.,1.12,94.))
	_guard(Vector3(104.,y,111.),Vector3(104.,y,195. if deck<2 else 205.))
	_guard(Vector3(104.,y,111.),Vector3(114.,y,111.))
	for piece in [[111.,129.],[145.,166.9],[175.1,177.9],[186.1,205.]]:
		_guard(Vector3(114.,y,piece[0]),Vector3(114.,y,piece[1]))
	if deck==0:_guard(Vector3(114.,y,166.9),Vector3(114.,y,175.1))
	if deck==6:_guard(Vector3(114.,y,177.9),Vector3(114.,y,186.1))
	for x in [105.,113.]:
		_box(c,Vector3(x,y+.018,158.),Vector3(.1,.03,92.),false,.67)
	for j in 47:
		_box(DARK,Vector3(109.,y+.008,112.+j*2.),Vector3(9.88,.014,.044),false)
	for j in 5:
		var pt:=Vector3(115.,y+1.,132.+j*2.33)
		_box(c,pt-Y*.97,Vector3(.42,.052,1.21),false,.71)
	_box(DARK,Vector3(124.,y+1.42,129.22),Vector3(2.38,2.84,.38))
	_box(c,Vector3(124.,y+2.87,129.22),Vector3(2.45,.09,.39),false,.72)
	_sign(L.DECK[deck],Vector3(124.,y+1.68,129.414),0.,c,180)
	for z in [123.,154.,191.]:
		_box(DARK,Vector3(104.18,y+2.61,z),Vector3(.49,5.18,1.12))
		_box(STEEL,Vector3(109.,y+5.24,z),Vector3(10.,.65,1.2),false)
		_box(PALE,Vector3(109.,y+4.89,z),Vector3(9.6,.063,.77),false,1.3)
		if z==191.:
			_sign("AIR TAXI     /     OPEN ESCALATORS",Vector3(109.,y+5.25,z+.605),0.,c,77)
			_sign(L.label(deck),Vector3(109.,y+5.25,z-.605),180.,c,81)
	# Walk-out berth with a separate collision body for the parked vehicle.
	_box(DARK,Vector3(120.,y-.52,BAY),Vector3(12.,1.04,16.))
	_guard(Vector3(114.,y,129.),Vector3(126.,y,129.))
	_guard(Vector3(114.,y,145.),Vector3(126.,y,145.))
	_guard(Vector3(126.,y,129.),Vector3(126.,y,145.))
	for r in [3.74,4.32]:
		f.paint(c,.3,.38,.94)
		f.ring(Vector3(SHIP,y+.039,BAY),Y,r,.042,42,5)
	_box(STEEL,Vector3(125.85,y-3.11,BAY),Vector3(.81,5.9,15.94),false)
	_sign(L.label(deck),Vector3(126.262,y-2.73,BAY),90.,c,149)
	_box(DARK,Vector3(115.,y+3.96,BAY),Vector3(.154,.76,4.54),false)
	for side in [-1.,1.]:
		_box(STEEL,Vector3(115.,y+1.97,BAY+side*2.17),Vector3(.083,3.94,.082),false)
	_sign("PILOT     /     F",Vector3(114.919,y+3.96,BAY),-90.,GOLD,92)
	var n:=Kit.mi(self,craft,W.lit([[Y*3.,5.4,c,1.38]]),Vector3(SHIP,y+.26,BAY))
	var lamp:=Kit.omni(self,Vector3(118.,y+4.4,BAY+1.1),c,2.04,12.)
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=31.
	lamp.distance_fade_length=15.
	var col:=StaticBody3D.new()
	add_child(col)
	col.position=n.position
	Kit.box_part(col,Vector3(0,1.,0),Vector3(3.8,2.3,4.21))
	for x in [-2.36,2.36]:
		for z in [-1.63,1.63]:Kit.cylinder_part(col,Vector3(x,.62,z),1.1,.72)
	pads.append({"node":n,"body":col,"dock":n.position})
	if deck<2:
		var start:=64. if deck==0 else 100.
		_box(STEEL,Vector3((start+104.)*.5,y-.38,199.),Vector3(104.-start,.76,8.))
		for z in [195.,203.]:_guard(Vector3(start,y,z),Vector3(104.,y,z))
		_guard(Vector3(104.,y,205.),Vector3(114.,y,205.))
		_box(DARK,Vector3(start-.08,y+3.66,199.),Vector3(.26,1.03,8.),false)
		_sign("ATRIUM    /    ALL DECKS",Vector3(start-.214,y+3.66,199.),-90.,c,84)
	else:_link(deck)
	# The inner side of either flight ascends. The outer one returns.
	for j in 2:
		if (j==0 and deck==6) or (j==1 and deck==0):continue
		var z:=OUT if j==0 else BACK
		var dest:=deck+1 if not j else deck-1
		_box(DARK,Vector3(113.44,y+4.6,z),Vector3(.47,1.5,8.24),false)
		_sign(("UP     " if not j else "DOWN     ")+L.label(dest),Vector3(113.201,y+4.66,z),-90.,L.HUE[dest],87)
		_sign("EXIT       /       ENTER",Vector3(113.201,y+4.15,z),-90.,PALE,48)

func _link(deck:int):
	var c:Color=L.HUE[deck]
	var end:=330. if deck==2 else 300.
	var x:=L.GATE_X
	var y:float=L.LANDINGS[deck]
	_box(STEEL,Vector3(x,y-.32,(end+205.)*.5),Vector3(7.93,.64,end-205.+.14))
	for s in [-1.,1.]:
		var pos:=Vector3(x+s*3.82,y+3.82,(end+205.)*.5)
		_box(DARK,pos,Vector3(.28,7.64,end-205.))
		for h in [1.,6.84]:
			_box(c,pos+Y*(h-3.82)-X*s*.17,Vector3(.1,.087,end-205.),false,.73)
		_box(c,Vector3(x+s*2.98,y+.02,(end+205.)*.5),Vector3(.104,.035,end-205.),false,.59)
	_box(STEEL,Vector3(x,y+7.63,(end+205.)*.5),Vector3(8.,.26,end-205.))
	for j in int((end-206.)/10.)+1:
		var z:=207.+j*10.
		_box(STEEL,Vector3(x,y+6.64,z),Vector3(7.78,1.77,.77),false)
		_box(PALE,Vector3(x,y+5.72,z),Vector3(5.2,.08,.52),false,1.23)
		for s in [-1.,1.]:
			_box(STEEL,Vector3(x+s*3.59,y+3.,z),Vector3(.26,6.,.68),false)
			_box(c,Vector3(x+s*2.,y+.028,z),Vector3(.69,.04,.15),false,.64,Basis(Y,-s*.59))
	_box(DARK,Vector3(x,y+5.28,end),Vector3(8.1,1.27,.52),false)
	_sign("ATRIUM   /   FLIGHT + STAIRS",Vector3(x,y+5.32,end+.264),0.,c,79)
	_sign(L.label(deck),Vector3(x,y+5.32,end-.264),180.,c,84)
	# Guide the pedestrian through the staggered openings in the two rows.
	var street_z:=346. if deck==2 else 367.
	var street_x:=x if deck==2 else 102.46
	var t:=D.street(street_x,street_z) if deck==2 else G.spot(street_x,street_z,0.,.1)
	t.origin+=L.shift(deck)
	_box(DARK,t.origin+Y*3.34-Z*.071,Vector3(4.86,.624,.134),false)
	for side in [-1.,1.]:_box(STEEL,t.origin+Vector3(side*2.32,1.54,-.07),Vector3(.075,3.08,.08),false)
	_sign("ATRIUM   /   "+("NORTH" if deck==2 else "NORTH THEN RIGHT"),t.origin+Y*3.34,0.,c,65)
	for j in int(street_z-end):
		var z:=end+j+.5
		var xx:=lerpf(x,street_x,smoothstep(340.,349.,z))
		var m:=D.street(xx,z) if deck==2 else G.spot(xx,z,0.,.1 if z>=358. else .04)
		m.origin+=L.shift(deck)
		_box(c,m.origin+Y*.037,Vector3(.109,.03,.72),false,.71,m.basis)
const D=preload("res://scripts/relay_district.gd")
const G=preload("res://scripts/relay_garden.gd")

func _flight(a:Vector3,b:Vector3,deck:int):
	var d:=b-a
	var dir:=d.normalized()
	var angle:=atan(d.y/d.x)
	var rot:=Basis(Z,angle)
	var mid:=(a+b)*.5
	var length:=d.length()
	var count:=ceili(absf(d.x)/.48)
	var step:=d/count
	var lateral:=signf(d.x)
	var base:=f.at
	for s in [-1.,0.,1.]:
		var off:Vector3=Z*s*4.03
		_box(STEEL,mid+off+Y*.54,Vector3(length,1.35,.24),false,0.,rot)
		_box(BLUE,mid+off+Y*1.31,Vector3(length,.065,.29),false,.83,rot)
		Kit.box_part(body,mid+off+Y*.79,Vector3(length,1.63,.24),rot)
	_box(DARK,mid-Y*.96,Vector3(length,1.02,8.31),false,0.,rot)
	for sense in [1.,-1.]:
		var off:Vector3=Z*(2.*sense*lateral)
		var lane:=StaticBody3D.new()
		add_child(lane)
		Kit.box_part(lane,mid+off-rot.y*.123,Vector3(length,.246,3.89),rot)
		belt_bodies.append([lane,dir*SPEED*sense])
		lanes.append({"a":a+off,"b":b+off,"v":dir*SPEED*sense,"deck":deck,"up":sense>0})
		var stairs:=F.new()
		for j in count:
			var pt:=a+off+step*(j+.5)
			var centre:=pt+Y*(step.y*.5-.183)
			var first:=stairs._pos.size()
			stairs.box(centre,Vector3(absf(step.x)+.006,.366,3.83))
			# relay_steps reads U as distance to the yellow nosing. On
			# risers the box maps U across the lane, painting 90% of
			# every step yellow. Instead run U up, with V across the ribs.
			for k in range(first,stairs._pos.size()):
				var point:=stairs._pos[k]-centre
				if absf(stairs._nor[k].x)>.9:
					stairs._uv[k]=Vector2((point.y+.183)*.567,point.z)
				elif absf(stairs._nor[k].y)>.9:
					stairs._uv[k]=Vector2(point.x*.194/(absf(step.x)*.5-.021),point.z)
			if j%7==0:
				var q:=pt+rot.y*.04
				var c:=GOLD if sense>0. else BLUE
				_box(c,q+Z*1.85,Vector3(.87,.082,.123),false,.81,rot)
				_box(c,q-Z*1.85,Vector3(.87,.082,.123),false,.81,rot)
		var material:=ShaderMaterial.new()
		material.shader=belt_shader
		material.set_shader_parameter("travel",step*sense)
		material.set_shader_parameter("frequency",SPEED/step.length())
		Kit.mi(self,stairs.mesh(),material).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.at=base

func add_galleries(loading = null):
	vista=Vista.new()
	add_child(vista)
	await vista.build(city,pads[0].node.mesh,loading)

func bind(s):
	shore=s
	for i in pads.size():
		var point:=Vector3(116.25,L.LANDINGS[i]+1.,BAY)
		buttons.append(shore.ch.add_use(to_global(point),func():return "Pilot air taxi   /   all decks",func():_board(i),2.83))
	var overlay:=CanvasLayer.new()
	overlay.layer=9
	add_child(overlay)
	panel=Control.new()
	overlay.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.hide()
	panel.draw.connect(_draw)

func view(eye:Vector3,zone:String):
	vista.update(eye,zone=="transfer" or not flight.is_empty(),city.t)
	visible=zone=="transfer" or (eye.x>51. and eye.x<167. and eye.z>105. and eye.z<393.) or not flight.is_empty()

# Use the built lane endpoints so a route does not reverse when nearest()
# changes decks on the middle landing.
func stair_marker(lp:Vector3,target:int)->Vector3:
	var deck:=L.nearest(lp.y)
	if lp.x>LEFT and lp.z>165. and lp.z<188.:
		for i in L.IDS.size()-1:
			if lp.y<L.LANDINGS[i]-.16 or lp.y>L.LANDINGS[i+1]+.16:continue
			var up:=target>i
			var first:Dictionary=lanes[i*4+(0 if up else 3)]
			var second:Dictionary=lanes[i*4+(2 if up else 1)]
			var turn:Vector3=first.b if up else first.a
			var entry:Vector3=second.a if up else second.b
			if absf(lp.z-entry.z)<1.45:
				return (second.b if up else second.a)-X*4.
			if lp.x<turn.x+1.8:return turn+X*4.
			return entry+X*4.
	return Vector3(111.,L.LANDINGS[deck],OUT+2. if target>deck else BACK+2.)

func tick(dt:float,p:PlayerTP,lp:Vector3):
	if not global_basis.is_equal_approx(last_up):
		last_up=global_basis
		for pair in belt_bodies:pair[0].constant_linear_velocity=global_basis*pair[1]
	var hub:=L.atrium(lp)
	# Recover only a pedestrian who has gone over a rail. Do not interrupt
	# a jump, a moving belt or a piloted vehicle at the edge of the shaft.
	if flight.is_empty() and p.control and p.collision_mask and lp.y> -218. and lp.y<908. and lp.x>103. and lp.x<328. and lp.z>103. and lp.z<208.:
		var closest:=L.nearest(lp.y)
		if p.is_on_floor() and lp.x<114. and absf(lp.y-L.LANDINGS[closest])<.45:
			last_landing=closest
		elif lp.y< -207.5 or (not p.is_on_floor() and p.velocity.dot(global_basis.y)< -18.):
			var rescue:=closest if last_landing<0 else last_landing
			lp=Vector3(109.,L.LANDINGS[rescue]+.06,177.)
			p.global_position=to_global(lp)
			p.velocity=Vector3.ZERO
			p._reset_after_warp()
			hub=true
			shore.hud.show_hint("Safety tether   /   "+L.label(rescue),2.8)
	elif not hub:last_landing=-1
	if hub and p.platform_on_leave!=CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING:p.platform_on_leave=CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
	if not hub and p.platform_on_leave==CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING:p.platform_on_leave=CharacterBody3D.PLATFORM_ON_LEAVE_ADD_VELOCITY
	var deck:int=shore.explore.floor_id(lp)
	var zone:=city.zone_of(lp)
	var tag:=L.label(deck)
	if hub:
		tag=L.DECK[deck]+"   /   TRANSFER ATRIUM"
		if lp.x>LEFT and lp.z>=166. and lp.z<187.:
			for lane in lanes:
				var foot:=Geometry3D.get_closest_point_to_segment(lp,lane.a,lane.b)
				if foot.distance_squared_to(lp)<4.75:
					tag="ESCALATOR    /    "+L.DECK[lane.deck+(1 if lane.up else 0)]
					break
	elif deck>=2 and zone in ["terrace","canyon"] and lp.z>=1140.:
		var site:Dictionary=city.blocks.neighbourhoods.landmarks[deck]
		var local:Vector3=site.inv*lp
		var in_site:bool=absf(local.x)<site.size.x*.5 and local.z>=-site.size.y and local.z<9.
		var name_:String=city.blocks.Quarters.LANDMARKS[deck-2] if in_site else "Grand Avenue"
		if in_site and local.z<=0.:name_+="   /   %02d"%clampi(1+floori((local.y+.08)/city.blocks.H),1,site.n)
		tag=L.DECK[deck]+"   /   "+name_.to_upper()
	elif zone=="west" or (zone in ["terrace","canyon"] and lp.z>=536.):
		tag=L.DECK[deck]+"   /   "+city.blocks.neighbourhoods.NAMES[deck].to_upper()
	elif zone=="" and (absf(lp.x)>104. or lp.z>216. or lp.z<84.):tag=""
	shore.hud.location_text=tag
	shore.hud.location_tint=L.HUE[deck]

func _board(i:int):
	if not flight.is_empty():return
	var p:PlayerTP=shore.ch.pl
	var pad:Dictionary=pads[i]
	flight={"hull":Hull.new(),"phase":"launch","from":i,"to":i,"t":0.,"vel":Vector3.ZERO,"node":pad.node,
		"pos":pad.dock,"hud":shore.hud.mode,"mask":p.collision_mask,"yaw":p.yaw}
	pad.body.collision_layer=0
	shore.ch.busy=true
	p.passenger=self
	p.control=false
	p.collision_mask=0
	p.velocity=Vector3.ZERO
	p.mantle_t=-1.
	p.actor.hide()
	shore.hud.mode="cine"
	shore.hud.hint_t=0.
	shore.hud.prompt_txt=""
	panel.show()
	camera.make_current()
	advance(0.,p)

func advance(dt:float,p:PlayerTP):
	if flight.is_empty():return
	flight.t+=dt
	var t:float=flight.t
	var point:Vector3=flight.pos
	var speed:Vector3=flight.vel
	match flight.phase:
		"launch":
			var dock:Vector3=pads[flight.from].dock
			point=dock+Y*smoothstep(0.,.88,t)*4.1+X*smoothstep(.4,1.9,t)*28.
			if t>=1.91:flight.phase="pilot"
		"pilot":
			var cmd:=Vector3(Input.get_axis("l","r"),Input.get_axis("b","f"),float(Input.is_physical_key_pressed(KEY_E))-float(Input.is_physical_key_pressed(KEY_Q)))
			cmd=cmd.limit_length(1.)
			var hull:Hull=flight.hull
			hull.tick(dt)
			speed=speed.lerp(cmd*hull.thrust()*Vector3(28.,89. if Input.is_action_pressed("sprint") else 49.,14.),1.-exp(-dt*4.8))
			var next:=point+dt*speed
			# The pressurised lane is continuous. Soft stops keep the fans
			# away from the pad rails, steel ribs and crossover walkways.
			point=next.clamp(Vector3(139.,-201.,123.),Vector3(224.,886.,149.))
			for j in 3:
				if point[j]!=next[j]:
					if hull.strike(absf(speed[j])*.52)>0:shore.game.sfx.play("clunk",-6.,.9)
					speed[j]=0.
			flight.to=L.nearest(point.y-4.)
			if Input.is_action_just_pressed("interact"):
				flight.phase="return"
				flight.start=point
				flight.time=maxf(1.7,point.distance_to(pads[flight.to].dock)/37.)
				flight.t=0.
				pads[flight.to].node.hide()
		"return":
			var dock:Vector3=pads[flight.to].dock
			var dur:float=flight.time
			point=flight.start.lerp(dock+X*23.+Y*4.1,smoothstep(0.,dur,t))
			point-=X*23.*smoothstep(dur,dur+1.39,t)
			point-=Y*4.1*smoothstep(dur+1.,dur+2.14,t)
			speed=speed.lerp(Vector3.ZERO,1.-exp(-dt*3.))
			if t>dur+2.16:
				_exit(p)
				return
	flight.vel=speed
	flight.pos=point
	flight.node.position=point
	flight.node.rotation=Vector3(-speed.z*.014,0,-speed.x*.006)
	flight.node.visible=true
	p.global_position=to_global(point+Y)
	p.actor.hide()
	camera.position=point+Vector3(3.84,4.85,12.7)
	camera.look_at(to_global(point+X*.67-Z+Y*(2.65+speed.y*.046)),global_basis.y)
	panel.queue_redraw()

func _exit(p:PlayerTP):
	var deck:int=flight.to
	for i in [flight.from,deck]:
		var pad:Dictionary=pads[i]
		pad.node.position=pad.dock
		pad.node.rotation=Vector3.ZERO
		pad.node.show()
		pad.body.collision_layer=1
	p.global_position=to_global(Vector3(115.62,L.LANDINGS[deck]+.06,BAY))
	p.passenger=null
	p.collision_mask=flight.mask
	p.control=true
	p.velocity=Vector3.ZERO
	p.actor.show()
	p.face(rad_to_deg(global_basis.get_euler().y)+90.)
	p._reset_after_warp()
	p.cam.make_current()
	shore.hud.mode=flight.hud
	shore.ch.busy=false
	panel.hide()
	flight={}
	shore.hud.show_hint(L.label(deck)+"   /   Follow the promenade to the exit",3.1)

func _draw():
	if flight.is_empty():return
	var k:=minf(panel.size.x/1600.,panel.size.y/900.)
	panel.draw_set_transform((panel.size-Vector2(1600,900)*k)*.5,0,k*Vector2.ONE)
	var to:int=flight.to
	var hp:int=flight.hull.integrity
	Ui.soft(panel,Rect2(60,127,331,52),Color("061827eb"),8.,8.,8.,8.)
	Ui.text(panel,Vector2(86,161),"HULL  %03d%%   /   PAD SERVICE"%hp,17,GOLD if hp<65 else BLUE,Ui.mono)
	Ui.soft(panel,Rect2(60,194,331,421),Color("061827eb"),12.,12.,12.,12.)
	Ui.text(panel,Vector2(86,236),"AIR TAXI    /    "+flight.phase.to_upper(),20,BLUE,Ui.mono)
	for j in 7:
		var i:=6-j
		var y:=282.+j*50.
		if to==i:panel.draw_rect(Rect2(76,y-29,298,41),Color(L.HUE[i],.18))
		Ui.text(panel,Vector2(91,y),L.label(i),20,L.HUE[i] if to==i else PALE,Ui.head)
	var y:=lerpf(282.+6*50,282.,inverse_lerp(-205.,882.,flight.pos.y))
	for j in 6:
		if flight.pos.y>=L.LANDINGS[j] and flight.pos.y<L.LANDINGS[j+1]:
			y=582.-50.*(j+inverse_lerp(L.LANDINGS[j],L.LANDINGS[j+1],flight.pos.y))
	panel.draw_circle(Vector2(65,y),6.,GOLD)
	Ui.soft(panel,Rect2(226,762,1148,72),Color("061827ee"),12.,12.,12.,12.)
	Ui.text(panel,Vector2(264,806),"W S   Altitude     A D   Strafe     Q E   Depth     Shift   Boost     F   Land on "+L.DECK[to],21,PALE,Ui.mono)
