extends RefCounted
## Four-lane grade separation assembled from two opposite, streamable halves.
## Each half belongs to the block whose X interval contains that approach.
## The longitudinal knots drive road mesh, collision deck and vehicle paths.
const Plan = preload("res://scripts/vesper/plan.gd")
const Roses = preload("res://scripts/vesper/bridge_roses.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const F = preload("res://scripts/relay_forge.gd")
const Type = preload("res://scripts/vesper/typecase.gd")
const Avenue = preload("res://scripts/vesper/avenue.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const RUN := 128.
const CROWN := 6.4
const STEP := 2.
const BAY := 4.
const HALF_WIDTH := 7.75
# The cantilevered parapet seat remains inside the 8 m sidewalk datum.
# The asphalt mesh ends underneath the seat. All three rail LODs use
# its actual 365 mm toe, including the approach and the collision hull.
const SEAT := HALF_WIDTH+.15
const TOE := .365
const RAIL := SEAT-TOE*.5
const ANCHOR := SEAT-.145
const WALL := HALF_WIDTH-.27
const INNER := 1.9
const OUTER := 5.55
const MID_LANE := (INNER+OUTER)*.5
const DECK_DIVIDER := 3.58
const EDGE_LINE := 6.89
const INNER_INSET := INNER-(DECK_DIVIDER+.144)*.5
const OUTER_INSET := OUTER-(DECK_DIVIDER+EDGE_LINE)*.5
const TAPER_FROM := 24.
const TAPER_TO := 60.
const SLAB := .52
const GRID := Plan.BLOCK*4
const PANEL := Color("35434c")
const TRIM := Color("87979a")
const DARK := Color("15202a")
const STEEL := Color("617781")
const CONCRETE := Color("797d79")
const AMBER := Color("ffb04d")
const WHITE := Color("d3ecf3")
const TEAL := Color("5ce9d6")
const OXIDE := Color("b64d32")
const CREAM := Color("c4b393")
const FLOOD := Color("ffdc9e")
const WEB := Color("733b2f")
const STAY := Color("788389")
const RIB := SEAT+.235
# Surface roles packed into CUSTOM0.w by Forge. Kept in lockstep with
# motor_bridge_shell so a single draw can contain all the plate work.
const SOFFIT := 3
const GIRDER := 4
const FLANGE := 5
const SPLICE := 6
const PARAPET := 7
const CEMENT := 8
const FASCIA := 9
const SHEETING := 10
# Keep the housing, its lower seal and raised lettering on one datum
# while preserving 5 m clearance at the uphill edge of the approach.
const GANTRY_PANEL:=Vector3(.364,5.895,-MID_LANE)
static var _decks := {}
static var _frames := {}
static var _spans := {}
static var _surface: ShaderMaterial
static var _works: ShaderMaterial
static var _rib_paint: ShaderMaterial
static var _underside: ShaderMaterial
static var _patch: QuadMesh
static var _shapes := {}

# Alternate east and west approaches on adjacent arterial corridors.
# Local link just beyond each of the six district gateways.
static func _phase(row: int) -> int:
	match row:
		1, 145: return 1
		81, -115: return 0
		61: return 2
		-95: return 0
	return posmod((row-1)/4,4)

static func crossing(cell: Vector2i) -> bool:
	return posmod(cell.y,4)==1 and absi(cell.x)<Plan.LIMIT-1 and absi(cell.y)<Plan.LIMIT-1 and posmod(cell.x,4)==_phase(cell.y)

static func bind_pavement(deck:ShaderMaterial) -> void:
	# One phase per arterial row. Ground paint and wheel marks ease into
	# the deck before the first piece of rail, also at district gateways.
	var phases:=PackedInt32Array()
	for row in range(1-Plan.LIMIT,Plan.LIMIT,4):phases.append(_phase(row))
	deck.set_shader_parameter("bridge_phase",phases)
	deck.set_shader_parameter("bridge_lines",Vector4(DECK_DIVIDER,EDGE_LINE,TAPER_FROM,TAPER_TO))

static func _distance(x: float,row: int) -> float:
	if posmod(row,4)!=1 or absi(row)>=Plan.LIMIT-1: return INF
	var phase:=_phase(row)
	var col:=phase+4*roundi((x-phase*Plan.BLOCK)/GRID)
	if absi(col)>=Plan.LIMIT-1: return INF
	return x-col*Plan.BLOCK

# 32 m vertical transitions at both ends of the 8% straight grade. Flat
# over the lower junction and tangent to the existing pavement at 128 m.
static func _knot(s: float) -> float:
	if s<=16.: return CROWN
	if s<48.: return CROWN-.00125*(s-16.)*(s-16.)
	if s<=96.: return 1.28+.08*(96.-s)
	return .00125*maxf(0.,RUN-s)*maxf(0.,RUN-s)

static func height(x: float,row: int) -> float:
	var s:=absf(_distance(x,row))
	if s>=RUN: return 0.
	var t:=floorf(s/STEP)*STEP
	return lerpf(_knot(t),_knot(t+STEP),(s-t)/STEP)

static func slope(x: float,row: int) -> float:
	var dx:=_distance(x,row)
	var s:=absf(dx)
	if s>=RUN or s<=16.: return 0.
	# Smooth the chassis rotation across the two-metre road chords.
	return -signf(dx)*.0025*minf(32.,minf(s-16.,RUN-s))

# Measured from the last level junction. The shift finishes four metres
# before the parapet. The reverse direction drives the same curve back.
static func lane_offset(s:float,towards:bool,outer:bool)->Vector2:
	var u:=clampf(((s if towards else Plan.BLOCK-s)-TAPER_FROM)/(TAPER_TO-TAPER_FROM),0.,1.)
	var inset:=OUTER_INSET if outer else INNER_INSET
	return Vector2(u*u*(3.-2.*u),u*(1.-u)*6.*(1. if towards else -1.)/(TAPER_TO-TAPER_FROM))*inset

static func build(b: Batch,cell: Vector2i,district: int,lod: int) -> void:
	if posmod(cell.y,4)!=1: return
	var west:=crossing(cell+Vector2i.RIGHT)
	if not west and not crossing(cell): return
	_prepare(lod)
	var frame:=Transform3D(Basis(Y,PI),X*Plan.BLOCK) if west else Transform3D.IDENTITY
	var shell:=Kit.mi(b.root,_frames[lod],_works)
	shell.name="West abutment" if west else "East abutment"
	shell.transform=frame
	var deck:=Kit.mi(b.root,_decks[lod],_surface)
	deck.name="Arterial road"
	deck.transform=frame
	var node:=cell+Vector2i.RIGHT if west else cell
	shell.set_instance_shader_parameter("overhaul",float(posmod(hash(node),10007))/10007.)
	var style:=_style(node)
	if style!=0:
		var key:=Vector2i(style,lod)
		if not _spans.has(key): _spans[key]=_span(style,lod)
		var span:=Kit.mi(b.root,_spans[key],_rib_paint)
		span.set_instance_shader_parameter("stayed",style==2)
		span.name="Bowstring arch" if style==1 else "Cable stays"
		span.transform=frame
		if lod!=0: span.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if lod!=0:
		deck.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	_collider(b,frame)
	Roses.new(node).arterial(b.root,frame,style,_knot)
	_wayfinding(b.root,frame,district)
	var patch:=Kit.mi(b.root,_patch,_underside)
	patch.name="Shade beneath viaduct"
	patch.transform=frame*Transform3D(Basis(X,-.5*PI),Vector3(34.,.003,0.))
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _style(node: Vector2i) -> int:
	# Both streamed halves must select the same silhouette even at a
	# district boundary or where their mesh detail levels differ.
	var gate:=Plan.STOPS.find(node-Vector2i.ONE)
	if gate>=0: return 1+(gate%2)
	var id:=posmod(hash(node),7)
	return 1+id if id<2 else 0

# Both main chords run into the bearing over the 18 m crosshead. The
# variable-depth web leaves room for the service deck of the express above.
static func _bow(x: float,z: float,upper:=false) -> Vector3:
	var crown:=17.61 if upper else 14.78
	return Vector3(x,lerpf(crown,7.39,x*x/324.),z)

static func _chord(f:F,z:float,upper:bool,steps:int,lift:float,depth:float,width:float) -> void:
	# Roll the plate as continuous strips. Keeping the cuts vertical makes
	# the paired sections exactly tangent at the streamed centre joint.
	var corners:=[Vector2(-.5,-.5),Vector2(-.5,.5),Vector2(.5,.5),Vector2(.5,-.5)]
	for face in 4:
		f._rectangle()
		for i in steps+1:
			var x:=i*18./steps
			var p:=_bow(x,z,upper)
			var m:=(17.61-7.39 if upper else 14.78-7.39)*x/162.
			var scale_y:=sqrt(1.+m*m)
			var n:=Vector3(m,1.,0.)/scale_y if face==2 else (Vector3(-m,-1.,0.)/scale_y if face==0 else (Z if face==1 else -Z))
			var half:=Vector2(9.,.5*(width if face%2==0 else depth))
			var k:=f._pos.size()
			for e in 2:
				var uv:Vector2=corners[(face+e)%4]
				f._v(p+Vector3(0.,(lift+uv.x*depth)*scale_y,uv.y*width),n,Vector2(x-9.,half.y*(2*e-1)),half)
			if i>0:f._idx.append_array([k-2,k-1,k,k,k-1,k+1])
		f._tag=0.

static func _plate(f:F,a:Vector3,b:Vector3,w:float,depth:float) -> void:
	var angle:=Basis(Z,atan2(b.y-a.y,b.x-a.x))
	f.box((a+b)*.5,Vector3(a.distance_to(b)+.04,w,depth),angle)

static func _arched(f:F,side:float,lod:int) -> void:
	var z:=side*RIB
	var out:=Z*side
	var steps:int=[30,16,8][lod]
	# A weathered vermilion box over a darker return; the flanges catch
	# small floodlights at the hanger sockets instead of an emissive outline.
	for upper:bool in [true,false]:
		var depth:=.837 if upper else .613
		f.paint(OXIDE if upper else WEB,.46,.31)
		_chord(f,z,upper,steps,0.,depth,.782)
		if lod==2:continue
		f.paint(Color("b85e3b") if upper else Color("92523e"),.38,.43)
		for edge:float in [-1.,1.]:
			_chord(f,z,upper,steps,edge*depth*.5,.107,.977)
	for j in 10:
		var x:=1.5*j
		var a:=_bow(x,z,j%2==0)
		var b:=_bow(x+1.5,z,j%2!=0)
		f.paint(WEB,.48,.49)
		_plate(f,a,b,.294,.524)
		if lod==2:continue
		f.paint(Color("98523f"),.39,.36)
		_plate(f,a+out*.26,b+out*.26,.34,.088)
		# Web stiffener, doubler plate and headed bolts at splice positions.
		var mid:=_bow(x,z,true)
		var tilt:=Basis(Z,-atan(x*.06308642))
		f.paint(WEB,.36,.53)
		f.box(mid+out*.421,Vector3(.147,.827,.147),tilt)
		if j%2==0 and lod==0 and j>0:
			f.paint(Color("693529"),.38,.46)
			f.box(mid+out*.446,Vector3(.726,.751,.094),tilt)
			f.paint(TRIM,.33,.57)
			for dx:float in [-.222,.222]:
				for dy:float in [-.215,.0,.215]:
					f.box(mid+tilt*Vector3(dx,dy,0.)+out*.502,Vector3(.083,.083,.065),tilt)
	if lod==2:return
	# Stagger the cable planes so the two networks pass one another.
	for j in 5:
		var x:=1.5+j*3.
		var socket:=Vector3(x,7.204,z)
		f.paint(PANEL,.4,.47)
		f.bevel(socket,Vector3(1.064,1.072,.72),Basis.IDENTITY,.058)
		if lod==0:
			f.paint(STEEL,.46,.37)
			f.box(socket-Y*.492,Vector3(1.165,.152,.823))
			# Inboard face of the hanger shoe is at eye level from a car.
			f.paint(WEB,.47,.42)
			f.bevel(socket-out*.363,Vector3(.859,.77,.091),Basis.IDENTITY,.036)
			for dx:float in [-.313,.313]:
				for dy:float in [-.26,.26]:
					var nut:=socket+Vector3(dx,dy,0.)-out*.405
					f.paint(DARK,.46,.62)
					f.rod(nut,nut-out*.017,.064,-1.,10)
					f.paint(TRIM,.37,.71)
					f.rod(nut-out*.014,nut-out*.049,.047,-1.,6)
			f.paint(Color("965432"),.39,.41)
			for edge:float in [-.476,.476]:
				f.box(socket+X*edge+out*.236,Vector3(.112,.976,.403))
			f.paint(WEB,.36,.55)
			f.rod(socket-Y*.186+out*.344,socket-Y*.186+out*.451,.197,-1.,9)
		for shift:float in [-1.,1.]:
			var a:=socket+out*shift*.15+X*shift*.245+Y*.534
			var b:=_bow(clampf(x+shift*3.,.027,15.),a.z)
			f.paint(STAY,.32,.5)
			f.rod(a,b,.061,-1.,6,false)
			if lod==0:
				var d:=(b-a).normalized()
				f.paint(WEB,.39,.54)
				f.rod(a-Y*.008,a+Y*.039,.177,.163,12)
				f.paint(PANEL,.38,.47)
				f.rod(a,a+d*.57,.152,.097,10)
				f.rod(b-d*.66,b,.088,.155,8)
				f.paint(STEEL,.32,.69)
				f.rod(a+d*.553,a+d*.614,.114,.099,10)
				f.paint(CREAM,.33,.49)
				f.rod(a+d*.415,a+d*.515,.114,.104,10,false)
		if lod==0 and j%2==0:
			var flood:=socket+out*.509+Y*.047
			f.paint(STEEL,.41,.45)
			f.box(flood-out*.194,Vector3(.258,.198,.59))
			f.paint(DARK,.4,.52)
			f.box(flood,Vector3(.736,.307,.399),Basis(X,-side*.29))
			f.paint(FLOOD,.26,.07,2.89)
			f.box(flood+Y*.153-out*.04,Vector3(.612,.072,.32),Basis(X,-side*.29))

static func _stayed(f:F,side:float,lod:int) -> void:
	var z:=RIB*side
	var out:=Z*side
	var foot:=Vector3(18.,7.05,z)
	var tip:=Vector3(20.53,18.21,z)
	var head:=tip.lerp(foot,.31)
	f.paint(CREAM,.41,.34)
	_plate(f,foot,tip,1.34,.924)
	f.paint(PANEL,.4,.56)
	_plate(f,foot+out*.471,tip+out*.471,.763,.124)
	_plate(f,foot-X*.096,head-X*2.74,.535,.702)
	_plate(f,head-X*2.74,head,.548,.686)
	f.paint(OXIDE,.43,.32)
	_plate(f,tip-Y*3.46-X*.781,tip,1.437,.985)
	if lod<2:
		for i in 5:
			var p:=tip.lerp(foot,float(i)*.066)
			f.paint(DARK,.35,.52)
			f.box(p,Vector3(1.724,.288,1.094))
			f.paint(CREAM,.36,.38)
			f.box(p+out*.562,Vector3(1.523,.124,.073))
		f.paint(Color("ff5223"),.23,.11,2.7,F.BLINK)
		f.rod(tip+Y*.177,tip+Y*.431,.181,.14,8)
	for k:float in [2.,5.5,9.,12.5,24.,29.5,35.,40.5]:
		var i:=roundf((k-2.)/3.5) if k<18. else roundf((40.5-k)/5.5)
		var high:=tip.lerp(foot,.066*i)
		var low:=Vector3(k,_knot(k)+.691,z)
		f.paint(STAY,.35,.5)
		f.rod(low,high,.096,-1.,7,false)
		if lod==0:
			f.paint(OXIDE,.43,.39)
			f.bevel(low,Vector3(1.041,1.036,.817),Basis.IDENTITY,.071)
			f.paint(WEB,.42,.47)
			f.bevel(low-out*.399,Vector3(.832,.812,.112),Basis.IDENTITY,.038)
			f.paint(PANEL,.37,.46)
			f.rod(low,low.lerp(high,.123),.223,.134,8)
			f.rod(high.lerp(low,.105),high,.128,.26,8)
			f.paint(FLOOD,.22,.19,2.03)
			f.box(low+out*.415,Vector3(.508,.164,.055))

static func _span(style: int,lod: int) -> ArrayMesh:
	var f:=F.new()
	for side:float in [-1.,1.]:
		var shoe:=Vector3(18.,7.096,RIB*side)
		f.paint(PANEL,.36,.5)
		f.box(shoe,Vector3(3.19,1.757,1.152))
		f.paint(WEB,.46,.42)
		f.box(shoe+Y*.762,Vector3(3.226,.407,1.189))
		if lod==0:
			f.paint(OXIDE,.43,.35)
			for x:float in [-1.377,-.815,.815,1.377]:
				f.box(shoe+X*x+Z*side*.1,Vector3(.137,1.894,1.327))
			f.paint(CREAM,.36,.45)
			f.rod(shoe,shoe+Z*side*.691,.456,-1.,12)
			f.paint(DARK,.37,.56)
			f.rod(shoe,shoe+Z*side*.742,.292,-1.,12)
		if style==1:_arched(f,side,lod)
		else:_stayed(f,side,lod)
	# Deep cross-bracing holds the two arch planes together. Paired
	# casings above the lanes have a dark break between lamp cells.
	for x:float in ([3.,10.5] if style==1 else [19.79]):
		var y:=_bow(x,0.,true).y if style==1 else 15.137
		f.paint(PANEL,.43,.47)
		f.box(Vector3(x,y,0.),Vector3(.708,.748,RIB*2.))
		if lod==2:continue
		f.paint(OXIDE,.44,.35)
		for s:float in [-1.,1.]:
			f.box(Vector3(x,y+s*.36,0.),Vector3(.867,.127,RIB*2.))
			if x==3.:
				f.paint(STEEL,.39,.59)
				f.rod(_bow(3.,s*RIB,true),_bow(10.5,-s*RIB,true),.147,-1.,8,false)
			if style==2:
				f.paint(CREAM,.39,.42)
				f.rod(Vector3(20.4,17.96,s*RIB),Vector3(x,y,s*1.283),.259,-1.,8,false)
			if lod>0:continue
			for lane:float in [INNER,OUTER]:
				var p:=Vector3(x,y-.477,s*lane)
				f.paint(DARK,.43,.47)
				f.box(p,Vector3(.417,.195,2.053))
				f.paint(FLOOD,.26,.12,1.84)
				for offset:float in [-.54,.54]:
					f.box(p+Z*offset-Y*.113,Vector3(.31,.069,.815))
	return Batch.near_mesh(f)

static func _prepare(lod: int) -> void:
	if not _surface:
		_surface=ShaderMaterial.new()
		_surface.shader=preload("res://shaders/vesper/motor_bridge.gdshader")
		_surface.set_shader_parameter("section",Vector4(DECK_DIVIDER,EDGE_LINE,SEAT-TOE,SEAT-.346))
		preload("res://scripts/finish_detail.gd").bind(_surface)
		_surface.set_shader_parameter("tar",preload("res://assets/vesper/paving/asphalt_04_diff_2k.jpg"))
		_surface.set_shader_parameter("grit",preload("res://assets/vesper/paving/asphalt_04_nor_gl_2k.jpg"))
		_surface.set_shader_parameter("binder",preload("res://assets/vesper/paving/asphalt_04_rough_2k.jpg"))
		_surface.set_shader_parameter("worn",preload("res://assets/surfaces/worn_asphalt_diff_1k.jpg"))
		_underside=ShaderMaterial.new()
		_underside.shader=preload("res://shaders/vesper/motor_bridge_shade.gdshader")
		_patch=QuadMesh.new()
		_patch.size=Vector2(68.,19.6)
		_rib_paint=ShaderMaterial.new()
		_rib_paint.shader=preload("res://shaders/vesper/motor_ribs.gdshader")
		_rib_paint.set_shader_parameter("anchor_plane",RIB)
		preload("res://scripts/finish_detail.gd").bind(_rib_paint)
		Avenue.bind_wear(_rib_paint)
		_works=ShaderMaterial.new()
		_works.shader=preload("res://shaders/vesper/motor_bridge_shell.gdshader")
		Avenue.bind_wear(_works)
		Avenue.bind_plinth(_works)
		_works.set_shader_parameter("brush",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		_works.set_shader_parameter("micro",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
	if not _decks.has(lod):
		_decks[lod]=_deck(lod)
		_frames[lod]=_frame(lod)

static func _deck(lod: int) -> ArrayMesh:
	var pos:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	var stride:=STEP if lod==0 else (BAY if lod==1 else BAY*2.)
	for i in range(roundi(RUN/stride)+1):
		var s:=i*stride
		var rise:=(_knot(s+stride)-_knot(s-stride))/(2.*stride)
		var normal:=Vector3(-rise,1.,0.).normalized()
		for sign_z: float in [-1.,1.]:
			pos.append(Vector3(s,_knot(s),sign_z*HALF_WIDTH))
			normals.append(normal)
		if i>0:
			var k:=i*2
			indices.append_array([k-2,k,k-1,k-1,k,k+1])
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=pos
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_INDEX]=indices
	var out:=ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return out

static func _box(body: StaticBody3D,pose: Transform3D,size: Vector3) -> void:
	var shape:BoxShape3D=_shapes.get(size)
	if not shape:
		shape=BoxShape3D.new()
		shape.size=size
		_shapes[size]=shape
	var index:=body.create_shape_owner(body)
	body.shape_owner_set_transform(index,pose)
	body.shape_owner_add_shape(index,shape)

static func _collider(b: Batch,frame: Transform3D) -> void:
	var body:=StaticBody3D.new()
	body.name="Road surface"
	body.transform=frame
	b.root.add_child(body)
	var x:=0.
	while x<RUN:
		# Limit the long 8% run to twelve-metre contact patches. A single
		# 48 m box gives inaccurate capsule floor snaps near its ends.
		var end:=16. if x==0. else (x+12. if x>=48. and x<96. else x+STEP)
		var a:=Vector3(x,_knot(x),0.)
		var b1:=Vector3(end,_knot(end),0.)
		var span:=a.distance_to(b1)
		var pitch:=Basis(Z,atan2(b1.y-a.y,end-x))
		var mid:=(a+b1)*.5
		_box(body,Transform3D(pitch,mid-pitch.y*(SLAB*.5)),Vector3(span,SLAB,2.*HALF_WIDTH))
		for side: float in [-1.,1.]:
			_box(body,Transform3D(pitch,mid+pitch.y*.507+Z*side*RAIL),Vector3(span,1.03,TOE))
		x=end
	# Lower street stays unrestricted across the full junction. Close
	# the space under the ramp where headroom becomes insufficient.
	for s: float in [18.,44.]:
		_box(body,Transform3D(Basis.IDENTITY,Vector3(s,(_knot(s)-.46)*.5,0)),Vector3(2.24,_knot(s)-.46,3.04))
	for j in range(16,28):
		var s:=j*BAY
		var height_m:=_knot(s+BAY)
		_box(body,Transform3D(Basis.IDENTITY,Vector3(s+BAY*.5,height_m*.5,0)),Vector3(BAY,height_m,2.*WALL))

# Longitudinal pieces meet on vertical cuts at each knot. Extruding only
# exposed faces avoids hidden end caps and z-fighting where the slope turns.
const SIDES := [0,1]
const LOWER := [0,1,5]
const BOTH := [0,1,4,5]
const WEBS := [0,1,2,3]
const TOPLESS := [0,1,2,3,5]
const BASELESS := [0,1,2,3,4]
const TO_POSITIVE_Z := [0,2,3,4,5]
const TO_NEGATIVE_Z := [1,2,3,4,5]
static func _stock(f:F,c:Vector3,size:Vector3,faces:Array,square_cut:=false) -> void:
	var half:=size*.5
	var vertical:=Y if square_cut else f.at.basis.inverse()*Y
	f._rectangle()
	for id:int in faces:
		var face:Array=F.FACES[id]
		var normal:Vector3=face[0]
		var u:Vector3=face[1]
		var v:Vector3=face[2]
		var h:=Vector2(absf(u.dot(half)),absf(v.dot(half)))
		var k:=f._pos.size()
		for corner:Vector2 in F.CORNERS:
			var uv:=corner*h
			var p:=c+normal*half+uv.x*u+uv.y*v
			f._v(p+(vertical-Y)*p.y,normal,uv,h)
		f._idx.append_array([k,k+2,k+1,k+1,k+2,k+3])
	f._tag=0.

static func _frame(lod: int) -> ArrayMesh:
	var f:=F.new()
	var stride:=BAY if lod<2 else BAY*2.
	for j in roundi(RUN/stride):
		var start:=j*stride
		var a:=Vector3(start,_knot(start),0)
		var b:=Vector3(start+stride,_knot(start+stride),0)
		var turn:=Basis(Z,atan2(b.y-a.y,stride))
		var span:=a.distance_to(b)
		f.at=Transform3D(turn,(a+b)*.5)
		f.paint(Color("888783"),.69,.02,0.,SOFFIT)
		_stock(f,-Y*(SLAB*.5+.008),Vector3(span,SLAB,2.*SEAT),LOWER)
		for side: float in [-1.,1.]:
			if lod==0:
				_rail(f,span,side,j)
			else:
				f.paint(CONCRETE,.65,.05,0.,PARAPET)
				f.box(Vector3(0,.345,side*RAIL),Vector3(span-.015,.71,TOE))
				f.paint(STEEL,.33,.58)
				f.box(Vector3(0,.928,side*(RAIL+.04)),Vector3(span-.005,.154,.117))
		if start>=64.:
			var depth:=a.y+.34
			f.paint(CONCRETE,.63,.08,0.,CEMENT)
			_stock(f,-Y*(depth*.5+.38),Vector3(span,depth,2.*WALL),SIDES)
			if start==64.:
				# Keep the vertical return behind the shutter faces, even at
				# the foot of the wall where following the ramp tilts it out.
				var back:=X*(-span*.5+.053)-turn.inverse()*Y*(.38+depth*.5)
				f.box(back,Vector3(.106,depth,2.*WALL-.002),turn.inverse())
			if lod==0 and start<=112.:
				f.paint(STEEL,.55,.37)
				for side: float in [-1.,1.]:
					f.box(Vector3(-.5*span,-.34-depth*.5,(WALL+.002)*side),Vector3(.105,depth,.078))
					_revetment(f,side,depth,j)
		elif lod==0:
			_girders(f,span,j)
			_services(f,span,j)
		elif lod==1:
			f.paint(DARK,.43,.54)
			for s: float in [-6.15,-3.69,-1.23,1.23,3.69,6.15]:
				f.box(Vector3(0,-.835,s),Vector3(span-.004,.615,.68))
	f.at=Transform3D.IDENTITY
	for x: float in [18.,44.]:
		_pier(f,x,lod)
	if lod==0:
		_gantry(f)
		_underpass(f)
	return Batch.near_mesh(f)

static func _revetment(f: F,side: float,depth: float,j: int) -> void:
	# Modular service access panels sit in the bay between two expansion
	# joints. Keep lamps and handles inside the curb-side clearance.
	if depth<1.: return
	var p:=Vector3(0,-.76,side*(WALL+.012))
	f.paint(DARK,.41,.24)
	f.box(p,Vector3(3.76,.314,.053))
	f.paint(TRIM,.32,.64)
	f.box(p+Y*.142,Vector3(3.764,.037,.117))
	f.paint(PANEL,.49,.51)
	for dx: float in [-1.523,1.523]:
		f.box(p+X*dx+Z*side*.043,Vector3(.496,.252,.082))
		for k in 4:
			f.box(p+X*(dx-.1575+k*.105)+Z*side*.109,Vector3(.047,.202,.058),Basis(Z,.264))
	f.paint(STEEL,.39,.54)
	for x: float in [-1.043,1.043]:
		f.box(p+X*x+Z*side*.053,Vector3(.086,.253,.144))
	if j%2==0:
		f.paint(WHITE,.31,.12,1.372)
		f.box(p+Z*side*.047,Vector3(1.702,.079,.076))
	else:
		f.paint(Color("865135"),.39,.63)
		for i in [-1.,1.]:
			f.box(p+Y*i*.047+Z*side*.057,Vector3(2.605,.052,.078))
	if depth<1.91: return
	for x: float in [1.27 if j%2 else -1.27]:
		var hatch:=p+X*x-Y*.729
		f.paint(PANEL,.47,.49)
		f.bevel(hatch,Vector3(.513,.754,.129),Basis.IDENTITY,.039)
		f.paint(TRIM,.38,.62)
		f.box(hatch+Z*side*.062,Vector3(.438,.668,.034))
		f.paint(DARK,.46,.33)
		f.box(hatch+Z*side*.084+Y*.096,Vector3(.282,.096,.032))
	f.paint(Color("b17938"),.44,.31)
	f.box(p-Y*.261+Z*side*.02,Vector3(3.838,.042,.053))

# Cast crash barrier, measured from the deck edge toward the traffic lane.
# The lower deflector recedes more quickly than the near-vertical shoulder.
const SECTION:=[Vector2(-TOE,-.01),Vector2(0.,-.01),Vector2(0.,.626),
	Vector2(-.035,.677),Vector2(-.221,.686),Vector2(-.253,.65),
	Vector2(-.28,.284),Vector2(-TOE,.105)]
static func _parapet(f:F,span:float,side:float,j:int) -> void:
	# Adjacent casts share a weather seal. Close the end by the sidewalk.
	var run:=span*.5
	var vertical:=f.at.basis.inverse()*Y
	f.paint(Color("93938b"),.67,.01,0.,PARAPET)
	f._rectangle()
	for i in range(1,SECTION.size()):
		var a:Vector2=SECTION[i]
		var b:Vector2=SECTION[(i+1)%SECTION.size()]
		var n:=Vector3(0.,a.x-b.x,side*(b.y-a.y)).normalized()
		var h:=Vector2(run,a.distance_to(b)*.5)
		var k:=f._pos.size()
		for t:Vector2 in [a,b]:
			for s:float in [-1.,1.]:
				f._v(Vector3(s*run,0.,side*(SEAT+t.x))+vertical*t.y,n,Vector2(s*h.x,h.y if t==b else -h.y),h)
		if side>0.:f._idx.append_array([k,k+2,k+1,k+1,k+2,k+3])
		else:f._idx.append_array([k,k+1,k+2,k+1,k+3,k+2])
	if j==31:
		var s:=1.
		var c:=f._pos.size()
		var half:=Vector2(.183,.348)
		f._v(Vector3(s*run,.338,side*RAIL),X*s,Vector2.ZERO,half)
		for t:Vector2 in SECTION:
			f._v(Vector3(s*run,t.y,side*(SEAT+t.x)),X*s,t+Vector2(.183,-.338),half)
		for i in SECTION.size():
			var k:=c+1+i
			var end:=c+1+(i+1)%SECTION.size()
			if s*side>0.:f._idx.append_array([c,k,end])
			else:f._idx.append_array([c,end,k])
	f._tag=0.

static func _rail(f: F,span: float,side: float,j: int) -> void:
	var out:=Z*side
	var edge:=out*SEAT
	_parapet(f,span,side,j)
	# Retain a slot for the rolled flower-box lip behind the handrail.
	var tube:=edge-out*.223+Y*.957
	f.paint(Color("9baba9"),.29,.71)
	f.rod(tube-X*(span*.5+.006),tube+X*(span*.5+.006),.077,-1.,8,j==31)
	if j%3==1:
		f.paint(PANEL,.43,.6)
		f.rod(tube+X*(.5*span-.122),tube+X*(.5*span+.062),.096,-1.,8)
	for s:float in [-1.,1.]:
		var foot:=edge+X*(span*.25*s)-out*.189+Y*.705
		f.paint(STEEL,.41,.67)
		_stock(f,foot,Vector3(.303,.062,.213),BASELESS,true)
		f.paint(PANEL,.36,.52)
		var old:=f.at
		f.at=old*Transform3D(Basis(X,-side*.15),foot+Y*.124-out*.018)
		_stock(f,Vector3.ZERO,Vector3(.115,.218,.108),WEBS,true)
		f.at=old
		f.paint(TRIM,.31,.66)
		var at:=tube+X*(span*.25*s)
		_stock(f,at-Y*.054,Vector3(.177,.083,.167),TOPLESS,true)
	# Recessed fittings share their back planes with the concrete. Do
	# not draw the buried side or end caps of continuous weather strips.
	var outer:=TO_POSITIVE_Z if side>0. else TO_NEGATIVE_Z
	var inner:=TO_NEGATIVE_Z if side>0. else TO_POSITIVE_Z
	var strip:=[0,4,5] if side>0. else [1,4,5]
	f.paint(DARK,.35,.58)
	var inset:=edge+Y*.403-out*.294
	_stock(f,inset,Vector3(.91,.149,.079),inner,true)
	f.paint(FLOOD if j%4==0 else TEAL,.22,.21,1.49)
	_stock(f,inset-out*.042,Vector3(.729,.066,.019),inner,true)
	f.paint(STEEL,.38,.54)
	_stock(f,edge-Y*.396+out*.025,Vector3(span,.091,.125),outer if j==31 else strip)
	f.paint(DARK,.42,.53)
	_stock(f,edge-Y*.184+out*.012,Vector3(span-.09,.235,.057),outer,true)
	if j%2==0:
		f.paint(AMBER,.31,.22,1.39)
		_stock(f,edge-Y*.188+out*.052,Vector3(.57 if j%4==0 else .107,.081,.03),outer,true)
	var clamp_at:=edge+X*(span*.5-.146)+Y*.279+out*.009
	f.paint(PANEL,.39,.67)
	_stock(f,clamp_at,Vector3(.167,.565,.049),outer,true)
	if j%4==0:
		f.paint(TRIM,.28,.61)
		for level: float in [-.165,.165]:
			var bolt:=clamp_at+Y*level+out*.044
			f.box(bolt,Vector3(.049,.049,.035),Basis(Z,.785))
	f.paint(STEEL,.37,.64)
	_stock(f,edge+Y*.026+out*.012,Vector3(span,.052,.056),outer if j==31 else strip)
	if j%4==1:
		for s: float in [-1.,1.]:
			f.paint(Color("d78e32"),.37,.4)
			f.box(edge+X*(s*.258)+Y*.3+out*.009,Vector3(.198,.493,.021),Basis(Z,side*.425))
	elif j%8==7:
		# Backlit chevron cassettes follow the lane next to this parapet.
		var cassette:=edge+Y*.344+out*.035
		f.paint(DARK,.37,.4)
		_stock(f,cassette,Vector3(2.23,.48,.08),outer,true)
		f.paint(TEAL,.24,.17,1.87)
		for dx: float in [-.671,0.,.671]:
			for sign_y: float in [-1.,1.]:
				f.box(cassette+Vector3(dx,.091*sign_y,side*.047),Vector3(.408,.067,.025),Basis(Z,-.48*side*sign_y))
	if j%2==1:
		var eye:=edge+X*1.63+Y*.562-out*.273
		f.paint(PANEL,.38,.47)
		_stock(f,eye,Vector3(.183,.122,.069),inner,true)
		f.paint(WHITE,.29,.1,.61)
		_stock(f,eye-out*.039,Vector3(.112,.052,.021),inner,true)

static func _girders(f:F,span:float,j:int) -> void:
	# Rolled plate girders. Each fourth bay has a recessed field splice
	# with an underside doubler. The crown keeps its 5.23 m clearance.
	for s:float in [-6.15,-3.69,-1.23,1.23,3.69,6.15]:
		f.paint(Color("52616a"),.49,.51,0.,GIRDER)
		_stock(f,Vector3(0,-.801,s),Vector3(span,.498,.117),SIDES)
		f.paint(PANEL,.48,.51)
		_stock(f,Vector3(0,-.557,s),Vector3(span,.064,.482),LOWER)
		f.paint(Color("67767c"),.39,.61,0.,FLANGE)
		_stock(f,Vector3(0,-1.084,s),Vector3(span,.102,.741),BOTH)
		f.paint(Color("605b54"),.45,.43)
		_stock(f,Vector3(-1.455,-.812,s),Vector3(.073,.464,.617),WEBS,true)
		if j%4==1:
			f.paint(Color("79675b"),.46,.42,0.,SPLICE)
			_stock(f,Vector3(.613,-1.149,s),Vector3(1.163,.034,.667),TOPLESS,true)
	# Paired transverse channels brace the centre girder bay. Trapeze
	# hangers leave a clear path for the cable runs above them.
	var rail:=Vector3(-1.455,-1.036,0.)
	f.paint(STEEL,.42,.57)
	f.box(rail,Vector3(.155,.071,2.392))
	f.paint(PANEL,.48,.61)
	for s:float in [-1.,1.]:
		f.rod(rail+Z*s*.795,rail+Z*s*.795+Y*.51,.029,-1.,4,false)
	for i in 3:
		var cable:=Vector3(0,-.93,(i-1)*.152)
		f.paint(Color("b2783e") if i==2 else PANEL,.49,.23)
		f.rod(cable-X*span*.5,cable+X*span*.5,.071,-1.,5,false)
	f.paint(TRIM,.43,.67)
	f.box(rail+Y*.115,Vector3(.092,.173,.486))
	if j%3==2:
		f.paint(Color("8b5138"),.46,.41)
		f.box(Vector3(1.19,-.808,0.),Vector3(.098,.455,2.354))
		f.box(Vector3(1.19,-1.035,0.),Vector3(.228,.046,2.358))
		f.paint(DARK,.46,.34)
		f.box(Vector3(1.19,-.934,0.),Vector3(.172,.193,.572))

static func _services(f: F,span: float,j: int) -> void:
	# Recessed under-deck luminaires and two cable trays sit between,
	# rather than below, the flanges of the plate girders.
	for side: float in [-1.,1.]:
		var socket:=Vector3(0,-.762,side*2.46)
		f.paint(Color("986441"),.49,.42)
		f.box(socket-X*1.455-Y*.038,Vector3(.105,.428,2.354))
		f.paint(STEEL,.41,.62)
		f.box(socket-X*1.455-Y*.253,Vector3(.226,.067,2.343))
		var blank:=j%4==(1 if side<0. else 3)
		if not blank:
			f.paint(PANEL,.46,.55)
			for a:float in [-.785,.785]:
				f.box(socket+Y*.181+X*a,Vector3(.103,.141,.663))
			f.bevel(socket,Vector3(2.192,.255,.584),Basis.IDENTITY,.063)
			f.paint(DARK,.43,.37)
			f.box(socket-Y*.129,Vector3(2.054,.068,.47))
			f.paint(FLOOD if j%3 else WHITE,.21,.13,2.11)
			f.box(socket-Y*.17,Vector3(1.847,.033,.287))
			f.paint(TRIM,.31,.61)
			for detent in [-.65,0.,.65]:
				f.box(socket-Y*.188+X*detent,Vector3(.032,.039,.394))
		else:
			# Maintenance junction box beside the uninterrupted conduit.
			f.paint(Color("65564a"),.49,.4)
			f.bevel(socket+Y*.086+X*.346,Vector3(.93,.319,.65),Basis.IDENTITY,.052)
			f.paint(STEEL,.42,.65)
			f.box(socket-Y*.083+X*.346,Vector3(.829,.049,.573))
		f.paint(PANEL,.38,.4)
		f.rod(socket-X*span*.5+Y*.165,socket+X*span*.5+Y*.165,.046,-1.,4,false)
		f.paint(STEEL,.26,.57)
		f.box(Vector3(-1.26,-.722,side*7.064),Vector3(.073,.408,.362))
		f.paint(Color("765242"),.38,.61)
		var duct:=Vector3(0,-.784,side*7.06)
		f.rod(duct-X*.5*span,duct+X*.5*span,.089,-1.,6,false)
		f.paint(DARK,.32,.39)
		f.rod(duct-X*1.46,duct-X*1.27,.119,-1.,6)
		# Supply and return in the two new girder bays. The recessed
		# couplings and hangers stop above the 5.24 m clearance line.
		for k in [-1.,1.]:
			var feed:=Vector3(0,-.855,side*(4.92+k*.258))
			f.paint(Color("966044") if k>0. else Color("37607a"),.37,.48)
			f.rod(feed-X*.5*span,feed+X*.5*span,.151,-1.,8,false)
			if j%2==0:
				f.paint(TRIM,.35,.69)
				f.rod(feed+X*.87,feed+X*1.064,.173,-1.,8)
		f.paint(STEEL,.37,.59)
		f.box(Vector3(-1.455,-1.031,side*4.92),Vector3(.14,.054,2.09))
		for s:float in [-.707,.707]:
			var hanger:=Vector3(-1.455,-1.041,side*4.92+s)
			f.rod(hanger,hanger+Y*.526,.027,-1.,4,false)
		if j%2==0:
			f.paint(AMBER,.24,.17,1.46)
			f.box(Vector3(-1.455,-1.067,side*4.92),Vector3(.089,.038,.537))
	# Outer fascia is a deep plate girder. Occasional inspection lights
	# cut through the rust-coloured web, with empty dark bays between.
	for side:float in [-1.,1.]:
		var web:=Vector3(0,-.783,side*7.556)
		f.paint(WEB,.46,.41,0.,FASCIA)
		_stock(f,web,Vector3(span,.642,.245),SIDES)
		f.paint(Color("5d6465"),.35,.51,0.,FASCIA)
		_stock(f,web-Y*.324,Vector3(span,.107,.546),BOTH)
		if j>11:continue
		f.paint(OXIDE,.44,.42)
		for x:float in [-1.9,.0]:
			f.box(web+X*x,Vector3(.087,.541,.417))
		if j%3==1:
			var plate:=web+X*.944+Z*side*.138
			f.paint(Color("9e5840"),.48,.56,0.,SPLICE)
			f.box(plate,Vector3(.615,.463,.034))
		elif j%2==0:
			var clip:=web+Z*side*.18+X*.89
			f.paint(DARK,.42,.45)
			f.box(clip,Vector3(1.253,.353,.272))
			f.paint(FLOOD,.21,.14,2.63)
			f.box(clip+Z*side*.137-Y*.072,Vector3(.891,.15,.061),Basis(X,.461*side))

static func _pier(f: F,x: float,lod: int) -> void:
	var h:=_knot(x)-1.13
	f.paint(CONCRETE,.63,.08,0.,CEMENT)
	f.bevel(Vector3(x,h*.5,0.),Vector3(2.12,h,2.91),Basis.IDENTITY,.221)
	f.paint(PANEL,.37,.42)
	f.box(Vector3(x,h-.402,0.),Vector3(2.624,.826,15.391))
	f.box(Vector3(x,.47,0.),Vector3(2.24,.94,3.04))
	if lod>0: return
	f.paint(DARK,.48,.26)
	f.bevel(Vector3(x,.172,0.),Vector3(2.32,.344,3.13),Basis.IDENTITY,.071)
	for side: float in [-1.,1.]:
		f.paint(Color("737973"),.53,.12,0.,CEMENT)
		var left:=Vector3(x,maxf(2.69,h-2.18),side*1.11)
		var right:=Vector3(x,h-.392,side*6.62)
		var angle:=Basis(X,-side*atan2(right.y-left.y,absf(right.z-left.z)))
		var reach:=left.distance_to(right)
		f.bevel((left+right)*.5,Vector3(2.107,.992,reach+.12),angle,.111)
		f.paint(WEB,.42,.35)
		for edge: float in [-1.,1.]:
			f.box((left+right)*.5+X*edge*1.056,Vector3(.122,.251,reach-.11),angle)
			f.paint(OXIDE,.44,.25)
			f.box(Vector3(x+edge*1.307,h-.271,side*3.685),Vector3(.113,.248,7.242))
			f.paint(WEB,.42,.35)
		f.paint(DARK,.39,.43)
		f.bevel(Vector3(x,(h+.606)*.5,side*1.453),Vector3(1.13,h-1.091,.108),Basis.IDENTITY,.043)
		for facing: float in [-1.,1.]:
			var post:=Vector3(x+facing*.737,(h+.426)*.5,side*1.45)
			f.paint(PANEL,.38,.58)
			f.box(post,Vector3(.136,h-1.21,.205))
			f.paint(FLOOD,.24,.19,1.64)
			f.box(post+Z*side*.112,Vector3(.084,.369,.021))
			for y: float in [.593,.823]:
				f.paint(Color("db973a"),.36,.18)
				f.box(Vector3(x+facing*1.126,y,side*.74),Vector3(.03,.096,1.48))
		f.paint(AMBER,.28,.16,1.54)
		f.box(Vector3(x,.799,side*1.527),Vector3(2.24,.078,.042))
		for k in 7:
			f.paint(STEEL,.38,.68)
			f.box(Vector3(x,1.235+.166*k,side*1.524),Vector3(.93,.075,.103),Basis(X,side*.401))

static func _gantry(f: F) -> void:
	const LEG:=Color("476372")
	var pole:=X*118.+Y*_knot(118.)
	for side: float in [-1.,1.]:
		var at:=pole+Z*side*ANCHOR
		f.paint(PANEL,.47,.46)
		f.box(at+Y*.624,Vector3(.62,1.205,.44))
		f.paint(LEG,.31,.61)
		f.rod(at+Y*1.12,at+Y*6.11,.212,.146,12)
		f.paint(TRIM,.35,.71)
		f.rod(at+Y*4.85,at+Y*5.64-Z*side*.84,.071,.061,10)
		for y: float in [1.27,1.53,3.93,5.19,5.84]:
			f.rod(at+Y*y,at+Y*(y+.102),.22,.22,12)
		f.paint(AMBER,.38,.16,1.22)
		f.box(at+Y*1.74+X*.13,Vector3(.043,.298,.087))
	f.paint(LEG,.36,.62)
	f.truss(pole+Y*5.734-Z*ANCHOR,pole+Y*5.734+Z*ANCHOR,.412,.787,.087,13)
	var sign_center:=pole+GANTRY_PANEL
	var face:=Basis(Y,PI*.5)
	f.paint(TRIM,.364,.644)
	f.bevel(sign_center,Vector3(.247,1.628,7.096),Basis.IDENTITY,.067)
	f.paint(Color("135659"),.36,.18,.0,SHEETING)
	f.box(sign_center+X*.132,Vector3(.031,1.527,6.974))
	f.paint(Color("132e39"),.41,.19,.0,SHEETING)
	f.box(sign_center+Vector3(.15,-.416,0),Vector3(.028,.581,6.91))
	_sign_rim(f,sign_center+X*.173,face,Vector2(6.878,1.447))
	f.paint(CREAM,.385,.27,.0,SHEETING)
	f.box(sign_center+Vector3(.161,-.117,0.),Vector3(.019,.028,6.855))
	f.paint(AMBER,.353,.18,.0,SHEETING)
	f.box(sign_center+Vector3(.17,-.413,2.786),Vector3(.023,.467,1.076))
	# Each lane's physical arrow is centred on its approach path. The
	# legend stays readable without a full width light strip in the rain.
	for lane:float in [-INNER,-OUTER]:
		var tip:=sign_center+Vector3(.186,-.215,MID_LANE+lane)
		f.paint(Color("e5e9db"),.358,.101,.0,SHEETING)
		for i:float in [-1.,1.]:
			f.box(tip+Vector3(.0,-.101,.11*i),Vector3(.032,.066,.323),Basis(X,.746*i))
		f.box(tip-Y*.21,Vector3(.031,.392,.069))
	# Amber approach markers sit inside black rubber surrounds with
	# individual lenses, not painted arrows or full-height luminous strips.
	for side:float in [-1.,1.]:
		var pod:=sign_center+Vector3(.173,.293,side*3.08)
		f.paint(PANEL,.41,.57)
		f.bevel(pod,Vector3(.093,.342,.373),Basis.IDENTITY,.049)
		f.paint(DARK,.32,.28)
		f.rod(pod+X*.034,pod+X*.068,.143,.131,12)
		f.paint(TRIM,.378,.58)
		f.rod(pod+X*.068,pod+X*.086,.114,.105,12)
		f.paint(AMBER,.22,.14,1.462)
		f.rod(pod+X*.087,pod+X*.103,.083,.071,12)
		f.paint(DARK,.47,.36)
		f.box(pod+Vector3(.108,.139,0.),Vector3(.149,.026,.291),Basis(Z,-.121))
	# Rolled backing channels, clamp plates and armoured service loops.
	for y:float in [-.491,.49]:
		f.paint(STEEL,.44,.62)
		f.box(sign_center+Vector3(-.151,y,0.),Vector3(.068,.157,6.938))
		f.paint(TRIM,.35,.71)
		f.box(sign_center+Vector3(-.189,y+.069,0.),Vector3(.073,.025,6.95))
	for s:float in [-2.27,0.,2.27]:
		var bracket:=sign_center+Z*s
		f.paint(PANEL,.396,.537)
		f.box(bracket+Vector3(.273,.774,0.),Vector3(.612,.077,.097))
		f.bevel(bracket+Vector3(.553,.746,0.),Vector3(.228,.135,1.184),Basis(Z,-.132),.027)
		f.paint(TRIM,.373,.54)
		f.box(bracket+Vector3(.59,.804,0.),Vector3(.214,.048,1.195))
		f.paint(WHITE,.32,.24,1.381)
		f.box(bracket+Vector3(.533,.678,0.),Vector3(.148,.032,1.031),Basis(Z,-.132))
		f.paint(STEEL,.397,.642)
		f.box(bracket+Vector3(-.216,0.,0.),Vector3(.099,1.537,.168))
		for y:float in [-.468,.386]:
			var clip:=bracket+Vector3(-.339,y,.0)
			f.paint(PANEL,.37,.48)
			f.box(clip,Vector3(.331,.271,.284))
			f.paint(TRIM,.36,.63)
			f.box(clip-X*.184,Vector3(.057,.307,.338))
			for k:float in [-1.,1.]:
				var stud:=clip-X*.211+Z*k*.106
				f.rod(stud,stud-X*.047,.039,-1.,6)
		f.paint(DARK,.59,.12)
		f.pipe([bracket+Vector3(.452,.735,-.115),bracket+Vector3(.123,.846,-.162),
				bracket+Vector3(-.253,.821,-.17),bracket+Vector3(-.294,.714,-.176),
				bracket+Vector3(-.354,.544,-.116)],.023,7)

static func _sign_rim(f:F,p:Vector3,r:Basis,span:Vector2):
	# Reflective border, folded corner shoes and recessed stainless screws.
	f.paint(Color("cbd6c9"),.398,.179,.0,SHEETING)
	for s:float in [-1.,1.]:
		f.box(p+r.y*s*span.y*.5,Vector3(span.x,.032,.015),r)
		f.box(p+r.x*s*span.x*.5,Vector3(.032,span.y,.015),r)
	for sx:float in [-1.,1.]:
		for sy:float in [-1.,1.]:
			var shoe:=p+r.x*sx*(span.x*.5-.041)+r.y*sy*(span.y*.5-.04)
			f.paint(PANEL,.456,.41)
			f.box(shoe,Vector3(.147,.128,.031),r)
			f.paint(TRIM,.364,.678)
			f.rod(shoe+r.z*.012,shoe+r.z*.036,.032,.027,8)

static func _underpass(f: F) -> void:
	# This plate faces traffic moving on the lower, north-south road.
	var marker:=Vector3(MID_LANE,5.922,HALF_WIDTH+.094)
	f.paint(PANEL,.37,.58)
	f.bevel(marker,Vector3(4.57,1.033,.242),Basis.IDENTITY,.064)
	f.paint(Color("172730"),.38,.24,.0,SHEETING)
	f.box(marker+Z*.119,Vector3(4.441,.911,.046))
	_sign_rim(f,marker+Z*.155,Basis.IDENTITY,Vector2(4.354,.856))
	for s: float in [-1.,1.]:
		f.paint(AMBER,.28,.21,.0,SHEETING)
		for k in 3:
			f.box(marker+Vector3(s*(1.368+.266*k),0.,.152),Vector3(.135,.698,.027),Basis(Z,s*.242))
		f.paint(STEEL,.422,.522)
		f.bevel(marker+Vector3(1.167*s,.517,.18),Vector3(.867,.104,.277),Basis.IDENTITY,.019)
		f.paint(FLOOD,.312,.148,1.07)
		f.box(marker+Vector3(1.167*s,.454,.226),Vector3(.747,.026,.114),Basis(X,.27))
	# On the other face, a slung district panel clears the opposing
	# carriageway. The rotated half supplies the matching southbound sign.
	var sign_at:=Vector3(MID_LANE,6.219,-HALF_WIDTH-.218)
	f.paint(PANEL,.41,.48)
	f.bevel(sign_at,Vector3(6.781,1.668,.325),Basis.IDENTITY,.08)
	f.paint(Color("145555"),.39,.13,.0,SHEETING)
	f.box(sign_at-Z*.164,Vector3(6.575,1.468,.041))
	_sign_rim(f,sign_at-Z*.197,Basis(Y,PI),Vector2(6.438,1.371))
	f.paint(Color("ffb34f"),.41,.15,.0,SHEETING)
	f.box(sign_at+X*2.426-Z*.193,Vector3(1.327,1.192,.021))
	for s:float in [-2.382,0.,2.382]:
		var clamp_at:=sign_at+X*s
		f.paint(DARK,.46,.59)
		f.box(clamp_at+Z*.197,Vector3(.138,1.712,.207))
		f.box(clamp_at+Y*.864-Z*.138,Vector3(.116,.118,.793))
		f.box(clamp_at+Y*.841-Z*.488,Vector3(1.183,.159,.264))
		f.paint(FLOOD,.31,.14,1.61)
		f.box(clamp_at+Y*.757-Z*.488,Vector3(1.013,.034,.183),Basis(X,.293))
	for i in 10:
		var z:=(i-4.5)*1.48
		f.paint(DARK,.36,.57)
		f.box(Vector3(64.,1.683,z),Vector3(.217,3.38,1.46))
		f.paint(STEEL,.34,.57)
		f.box(Vector3(63.89,1.683,z),Vector3(.126,3.284,1.358))
		f.paint(AMBER,.25,.08,.71)
		f.box(Vector3(63.82,.671,z),Vector3(.063,.115,1.21))

static func _wayfinding(parent: Node3D,frame: Transform3D,district: int) -> void:
	var host:=Node3D.new()
	host.name="Flyover signs"
	host.transform=frame
	parent.add_child(host)
	var mid:=X*118.+Y*_knot(118.)+GANTRY_PANEL
	Type.transfer(host,Plan.NAMES[district].to_upper(),Type.BOLD,mid+Vector3(.153,.291,0.),PI*.5,5.161,.746,WHITE,"glass",152.)
	Type.transfer(host,"CROSSTOWN",Type.SERIAL,mid+Vector3(.17,-.413,0.),PI*.5,2.78,.393,Type.NICKEL,"glass",116.)
	Type.transfer(host,"E-%02d"%(district+1),Type.BOLD,mid+Vector3(.185,-.413,2.786),PI*.5,.965,.389,DARK,"paint",111.)
	Type.transfer(host,"5.0 m",Type.BOLD,Vector3(MID_LANE,5.931,HALF_WIDTH+.25),0.,2.321,.893,AMBER,"glass",126.)
	var route:=Vector3(MID_LANE,6.219,-HALF_WIDTH-.415)
	Type.transfer(host,"%02d"%(district+1),Type.BOLD,route+X*2.426-Z*.01,PI,1.121,1.097,DARK,"paint",133.)
	Type.transfer(host,Plan.NAMES[district].to_upper(),Type.BOLD,route-X*.706,PI,4.443,.978,WHITE,"glass",135.)
