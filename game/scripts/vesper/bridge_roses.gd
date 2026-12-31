extends RefCounted
## Paired railing troughs. Local +Z faces the city, +X follows the rail.
## All positions come from the alignment in metres, not the camera origin.
const F=preload("res://scripts/relay_forge.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const Link=preload("res://scripts/vesper/motor_link.gd")
const Plan=preload("res://scripts/vesper/plan.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const DENSITY:=[.97,.47,.89,.81,1.,.62]
const SHELL=Color("515c5c")
const EDGE=Color("918979")
const LOOP=Color("828987")
const CLIP=Color("29343b")
const TERRAIN=Color("564132")
const TROUGH:=0
const TRIM:=1
const MULCH:=2
const CANE:=3
const SPRIG:=4
const FLOWER:=5
const BULB:=6
const LEAF:=7
const OUTER_PETAL:=8
static var _coarse:ArrayMesh
static var _detail:ArrayMesh
static var _lamp:ArrayMesh
static var _paint:ShaderMaterial
var _panels:Array[Transform3D]=[]
var _varieties:PackedColorArray
var _poles:Array[Transform3D]=[]
var _patches:Dictionary={}
var _district:int
var _seed:int

func _init(c:Vector2i):
	_district=Plan.district(c)
	_seed=hash(c)

# One repeatable planting plan per express alignment. Keep taper cuts,
# signs, utility poles, chevron plates and the cable anchorages exposed.
func express(root:Node,ns:bool,ew:bool,style:int,access:=-1):
	for axis in 2:
		if not (ns if axis==0 else ew):continue
		var lateral:=X if axis==0 else Z
		for s:float in [-1.,1.]:
			for j in 96:
				var u:=2.*j+1.
				var t:=192.-u if axis==0 else u
				var gap:=u if axis==0 or style==4 else 192.-u
				if s>0. and style>=0 and gap<(44. if style==1 else 80.):continue
				if s>0. and access>=17 and (u if access==18 else 192.-u)<26.:continue
				var sign_at:=67. if axis==0 else (136. if style==4 else 36.)
				if absf(t-sign_at)<1.6:continue
				var d:=absf(fposmod(u-10.+12.,24.)-12.)
				if s<0. and d<1.2:continue
				var p:=Vector3(0.,Link.HIGH,t) if axis==0 else Vector3(t,Link.LOW,0.)
				var exposure:=exp(-.069*d*d)*(.09 if s>0. else 1.)
				_place(p+lateral*(Link.WIDTH*s),lateral*s,Y,1.,exposure,j,axis*11+int(s))
	if style>=0:_curve(Link.path(style))
	_flush(root)

func _curve(link:Link):
	# Ramp lamps attach at the midpoint of every fourteenth chord on
	# the exposed, uphill rail. Track the fixtures by actual station.
	var lamps:=PackedFloat32Array()
	for i in range(3,link.points.size(),14):
		var h:float=(link.points[i].y+link.points[i-1].y)*.5
		if link.style<3 and (link.turns==0 or h>Link.LOW+(8. if link.turns==2 else 3.)):
			lamps.append(.5*(link.arc[i]+link.arc[i-1]))
	for j in floori(link.length*.5):
		var u:=2.*j+1.
		if u<8. or u>link.length-8.:continue
		var i:=clampi(link.arc.bsearch(u),1,link.arc.size()-1)
		var a:=link.sample(u-.99)
		var b:=link.sample(u+.99)
		var p:=link.sample(u)
		var forward:=(b-a).normalized()
		var n:=forward.cross(Y).normalized()
		var up:=n.cross(forward).normalized()
		var light_gap:=99.
		var near:=lamps.bsearch(u)
		if near<lamps.size():light_gap=lamps[near]-u
		if near>0:light_gap=minf(light_gap,u-lamps[near-1])
		for s:float in [-1.,1.]:
			if s<0. and (link.inside(i-1)>-Link.LIP+.001 or link.inside(i)>-Link.LIP+.001):continue
			if link.style>=3 and p.z>(139. if s>0. else 109.):continue
			if s>0. and light_gap<1.58:continue
			if s<0. and absf(fposmod(u-6.+10.,20.)-10.)<1.93:continue
			if absf(p.z-(119. if link.style==1 else 55.))<2. and absf(p.x-(179.5 if link.style==4 else 12.5))<2.:continue
			# Keep clear of the vertical frame between spiral windings.
			var core:=Vector3(137. if link.style==4 else 55.,p.y,55.)
			var radius:=p-core
			if link.turns and absf(radius.length()-Link.RADIUS)<1.:
				var turn:=fposmod(atan2(-radius.z,-radius.x)/TAU,1.)
				var outer:=n.dot(radius)*s>0.
				if outer and absf(fposmod(turn-.04+.0625,.125)-.0625)<.008:continue
				if not outer and link.style<3 and absf(fposmod(turn-.43/16.+.03125,.0625)-.03125)<.007:continue
			# Shorten each rigid box on the inside of the turn.
			var scale:=clampf(1.+s*Link.LIP*(link.rights[i]-link.rights[i-1]).dot(forward)/(link.arc[i]-link.arc[i-1]),.89,1.09)
			_place(p+n*(s*Link.LIP),n*s,up,scale,exp(-.092*light_gap*light_gap)*(.18 if s<0. else 1.),j,45+int(s))

func arterial(root:Node,frame:Transform3D,style:int,knot:Callable):
	for s:float in [-1.,1.]:
		var first:=46. if s>0. else 54.
		for k in 3:
			var station:=first+24.*k
			var centre:=Vector3(station,knot.call(station),s*7.75)
			_poles.append(frame*Transform3D(Basis(X*s,Y,Z*s),centre))
		var spacing:=PackedFloat32Array()
		if style==1:
			for i in 5:spacing.append(3.*i)
		elif style==2:
			spacing.append_array(PackedFloat32Array([3.75,7.25,10.75,15.,21.,26.75,32.25,37.75,43.]))
		for i in range(10 if style==1 else (22 if style==2 else 0),58):
			spacing.append(2.*i+1.)
		for u in spacing:
			if u<.5:continue
			var gap:=absf(u-(first+24.*clampf(roundf((u-first)/24.),0.,2.)))
			if gap<1.22:continue
			var c:=Vector3(u,knot.call(u),s*7.75)
			var up:=Vector3(float(knot.call(u-1.))-float(knot.call(u+1.)),2.,0.).normalized()
			var short:=style!=0 and u<(15. if style==1 else 44.)
			_place(frame*c,frame.basis*Z*s,frame.basis*up,.78 if short else 1.,exp(-.073*gap*gap),floori(u*.5),77+int(s))
	_flush(root)

func _place(p:Vector3,n:Vector3,up:Vector3,scale:float,pool:float,j:int,row:int):
	var bed:=hash(Vector3i(_seed,row,j/5))
	if posmod(bed,1000)>=DENSITY[_district]*1000.:return
	var seed:=posmod(hash(Vector3i(j,_seed,row)),32749)/32749.
	var variety:=posmod(hash(Vector3i(_seed,row,j/12)),1000)/1000.
	var hue:float=[.08,.71,.36,.04,.57,.86][_district]
	var batch:=Color(seed,clampf(hue*.68+variety*.32,0.,1.),pool,float(_district)/5.)
	var pose:=Transform3D(Basis(up.cross(n)*scale,up,n),p)
	var key:=Vector2i(floori(p.x/26.),floori(p.z/26.))
	if not _patches.has(key):_patches[key]=PackedInt32Array()
	_patches[key].append(_panels.size())
	_panels.append(pose)
	_varieties.append(batch)

func _flush(root:Node):
	if _panels.is_empty():return
	if not _paint:
		_paint=ShaderMaterial.new()
		_paint.shader=preload("res://shaders/vesper/bridge_roses.gdshader")
		_paint.set_shader_parameter("clusters",preload("res://assets/vesper/floribunda.png"))
		_paint.set_shader_parameter("petals",preload("res://assets/vesper/corollas.png"))
		_paint.set_shader_parameter("leaf",preload("res://worlds/jing/materials/forest/island_tree_02_leaves_diff_1k.jpg"))
		_paint.set_shader_parameter("leaf_masks",preload("res://worlds/jing/materials/forest/island_tree_02_leaves_alpha_1k.jpg"))
		_paint.set_shader_parameter("plate",preload("res://assets/surfaces/metal_plate_02_diff_1k.jpg"))
		_paint.set_shader_parameter("soil",preload("res://worlds/jing/materials/scans/mud_forest_diff_2k.jpg"))
		_coarse=_basket()
		_detail=_bloom()
		_lamp=_fixture()
	# Only the little corollas, irrigation hoses and hardware use the
	# short visibility range. Group by location to cull opposite turns.
	_instances(root,_coarse,_panels,_varieties,323.,"Floribunda")
	if not _poles.is_empty():_instances(root,_lamp,_poles,[],306.,"Arterial lanterns")
	for key in _patches:
		var local:Array[Transform3D]=[]
		var data:=PackedColorArray()
		for i in _patches[key]:
			local.append(_panels[i])
			data.append(_varieties[i])
		_instances(root,_detail,local,data,33.,"Bud clusters and drip line")

static func _instances(root:Node,source:ArrayMesh,poses:Array[Transform3D],data:PackedColorArray,distance_m:float,label:String):
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=not data.is_empty()
	mm.mesh=source
	mm.instance_count=poses.size()
	for i in poses.size():
		mm.set_instance_transform(i,poses[i])
		if not data.is_empty():mm.set_instance_custom_data(i,data[i])
	var node:=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.material_override=_paint
	node.set_instance_shader_parameter("close_detail",source==_detail)
	node.name=label
	node.visibility_range_end=distance_m
	node.visibility_range_end_margin=4.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)

static func _basket()->ArrayMesh:
	var f:=F.new()
	# Shallow pressed zinc trough, rolled lip, back plate and two
	# L-shaped shoes through-bolted above the outboard marker lamp.
	f.paint(SHELL,.51,.52,0.,TROUGH)
	f.bevel(Vector3(0.,.783,.241),Vector3(1.875,.283,.391),Basis.IDENTITY,.051)
	f.paint(EDGE,.45,.52,0.,TRIM)
	f.box(Vector3(0.,.916,.241),Vector3(1.895,.048,.423))
	f.paint(TERRAIN,.87,.03,0.,MULCH)
	f.box(Vector3(0.,.938,.241),Vector3(1.817,.023,.352))
	f.paint(CLIP,.44,.46,0.,TRIM)
	for s:float in [-.601,.601]:
		f.box(Vector3(s,.623,.191),Vector3(.103,.074,.516))
		f.box(Vector3(s,.679,.009),Vector3(.116,.188,.173))
		f.box(Vector3(s,.747,.437),Vector3(.088,.301,.033))
	for j in 6:
		var base:=Vector3((j-2.5)*.313,.891,.23)
		_spray(f,base+X*.043,Vector3(.14,.461,.126),.512,1.1+.19*sin(j),2,j)
		var side:=1. if j%2 else -1.
		_spray(f,base,Vector3(.075*side,.474+.061*sin(j*3.),-.187),.485,.45*side,0,j+6)
		_spray(f,base+Z*.094,Vector3(-.066*side,.456+.072*cos(j),.215),.469,PI-.47*side,1,j+12)
		if j%2==0:
			# This variety roots at the lower-left of its own chart.
			_spray(f,base+Z*.14-X*.038,Vector3(.036,.274,.209),.473,.06,3,j+18)
	return Batch.near_mesh(f)

# A spray has a raised central vein and two angled wings. It is anchored
# in soil and retains its volume from both carriageway and street.
static func _spray(f:F,root:Vector3,stem:Vector3,w:float,yaw:float,chart:int,seed:int):
	var right:=X.rotated(Y,yaw)
	var k:=f._pos.size()
	var bend:=.095 if seed%2 else -.088
	f.paint(Color.WHITE,.63,.0,.0,SPRIG)
	for j in 3:
		var t:=j*.5
		var fold:=1.-absf(2.*t-1.)
		var off:=right*(w*(t-(.13 if chart==3 else .5)))+Z*(bend*fold)
		var normal:=(right.cross(stem).normalized()+right*(t-.5)+Y*.71).normalized()
		for row in 2:
			var growth:=float(row)
			var p:=root+off+stem*growth
			f._v(p,normal,Vector2(t,1.-growth),Vector2(chart+seed*.01,growth))
		if j:
			var a:=k+(j-1)*2
			f._idx.append_array([a,a+1,a+2,a+2,a+1,a+3])

static func _bloom()->ArrayMesh:
	var f:=F.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=479203
	# Near-only hardware. The irrigation line takes a dog-leg down to
	# the inter-box connector and a smaller feeder at each root crown.
	f.paint(CLIP,.42,.21,0.,TRIM)
	f.rod(Vector3(-1.011,.796,.072),Vector3(1.011,.796,.072),.026,.026,7,false)
	f.rod(Vector3(-.939,.966,.359),Vector3(.939,.966,.359),.016,.016,6,false)
	for s:float in [-.601,.601]:
		f.paint(LOOP,.42,.63,0.,TRIM)
		for h:float in [.688,.856]:
			f.rod(Vector3(s,h,.449),Vector3(s,h,.478),.022,.02,6)
		f.box(Vector3(s,.72,-.056),Vector3(.125,.037,.173))
		f.rod(Vector3(s,.729,-.091),Vector3(s,.761,-.091),.024,.024,6)
		f.paint(Color("977858"),.48,.45,0.,TRIM)
		f.rod(Vector3(s-.047,.966,.359),Vector3(s+.047,.966,.359),.025,.025,7)
	f.paint(Color("455227"),.63,0.,0.,CANE)
	for i in 16:
		var x:=(i-7.5)*.115
		var side:float=1. if i%2 else -1.
		var root:=Vector3(x,.951,.21)
		var drift:=rng.randf_range(-.066,.066)
		var end:=root+Vector3(drift,rng.randf_range(.271,.451),side*rng.randf_range(.049,.183))
		var normal:=Vector3(drift*10.,rng.randf_range(.32,1.19),side).normalized()
		var bend:=root.lerp(end,.61)-X*drift*.5-Z*(.037*side)
		f.paint(Color("647341"),.65,0.,0.,CANE)
		f.rod(root,bend,.005,.0037,4,false)
		f.rod(bend,end,.0037,.0026,4,false)
		_leaflets(f,bend,side,drift*14.)
		_leaflets(f,bend.lerp(end,.51),-side,i*.76)
		_floret(f,end,normal,rng.randf_range(.039,.059),i)
		if i%3==1:
			var bud:=end-normal*.08+X*.09+Y*.045
			f.paint(Color("626131"),.6,.0,.0,CANE)
			f.rod(bend,bud,.004,.002,4,false)
			_floret(f,bud,(normal+Y).normalized(),.026,i+12)
		if i%2==1:
			_spray(f,root,Vector3(.11,.29+drift,.184*side),.319,i*2.399,2,i+20)
	return Batch.near_mesh(f)

# Two folded leaflets branch off below each calyx. Texture coordinates
# isolate a single lamina from the existing scanned canopy.
static func _leaflets(f:F,point:Vector3,side:float,phase:float):
	f.paint(Color("65915d"),.45,.0,.0,LEAF)
	for h:float in [-1.,1.]:
		var bearing:=Vector3(h*.091,.055,.066*side).rotated(Y,phase)
		var wing:=bearing.cross(Y).normalized()*.029
		var k:=f._pos.size()
		for j in 3:
			var t:=float(j)*.5
			var axis:=point+bearing*t+Y*.028*sin(PI*t)
			for s:float in [-1.,1.]:
				f._v(axis+wing*s,(Y+wing*s*14.-bearing*(1.-t)*7.).normalized(),Vector2(.255+s*.095,.398-t*.386),Vector2.ZERO)
			if j>0:
				var a:=k+(j-1)*2
				f._idx.append_array([a,a+1,a+2,a+2,a+1,a+3])

# Ring-shaped calyx, flared outer petals and a rumpled, slightly recessed
# centre. No camera-facing transforms. Normals follow the local flower.
static func _floret(f:F,root:Vector3,n:Vector3,r:float,i:int):
	var a:=n.cross(X).normalized().rotated(n,i*2.39)
	var b:=n.cross(a)
	var k:=f._pos.size()
	var cell:=Vector2(i%4,i)
	f.paint(Color.WHITE,.57,0.,0.,FLOWER)
	f._v(root+n*.86*r,n,Vector2(.5,.5),cell)
	for j in 9:
		var turn:=TAU*j/9.
		var uv:=Vector2(cos(turn),sin(turn))
		var ray:=a*uv.x+b*uv.y
		var curl:=.14*sin(j*2.63+i*1.57)
		var rim:=root+r*(ray*(.83+curl*.37)+n*(.91+curl))
		f._v(rim,(n+ray*.35).normalized(),Vector2(.5,.5)+uv*.49,cell)
		f._v(root+r*(ray*.338+n*.09),(ray-n*.61).normalized(),Vector2(.5,.5)+uv*.317,cell)
		var u:=k+1+j*2
		var v:=k+1+((j+1)%9)*2
		f._idx.append_array([k,v,u,u,v,u+1,u+1,v,v+1])
	# Each of the six overlapping guard petals turns out towards the
	# edge. Sample only a patch of the rose surface on the reverse.
	f.paint(Color.WHITE,.55,.0,.0,OUTER_PETAL)
	for j in 6:
		var start:=f._pos.size()
		for col in 3:
			var off:=float(col-1)
			var phi:=TAU*j/6.+off*.754
			var crest:=1.-absf(off)
			for row in 3:
				var t:=row*.5
				var twist:=phi-.33*t+.22*sin(j+i)
				var ray:=a*cos(twist)+b*sin(twist)
				var w:=.21+.79*t+.16*sin(PI*t)+crest*.086
				var h:=t*(.653+crest*.36+.16*sin(i+j))-.03
				var uv:=Vector2(.485+off*.114,.232+.06*t)
				f._v(root+r*(ray*w+n*h),(ray+n*(t-.74)*1.3).normalized(),uv,cell)
				if col and row:
					var q:=start+col*3+row
					f._idx.append_array([q-4,q-3,q-1,q-1,q-3,q])
	f.paint(Color("657537"),.67,.0,.0,CANE)
	f.rod(root-n*r*.22,root+n*r*.127,r*.12,r*.42,6,false)
	for j in 5:
		var ray:=a*cos(TAU*j/5.)+b*sin(TAU*j/5.)
		var edge:=ray.cross(n)*r*.32
		var idx:=f._pos.size()
		for pos in [root+ray*r*.14-edge,root+ray*r*.14+edge,root+(ray*.912+n*.337)*r]:
			f._v(pos,(ray-n).normalized(),Vector2.ZERO,Vector2.ZERO)
		f._idx.append_array([idx,idx+1,idx+2])

static func _fixture()->ArrayMesh:
	var f:=F.new()
	f.paint(CLIP,.46,.58,0.,TRIM)
	f.bevel(Vector3(0.,.94,0.),Vector3(.306,.69,.281),Basis.IDENTITY,.048)
	f.paint(LOOP,.42,.59,0.,TRIM)
	f.rod(Y*1.01,Y*3.53,.116,.073,10)
	for y:float in [1.22,1.51,3.34]:f.rod(Y*y,Y*(y+.082),.123,.119,10)
	f.pipe([Y*3.46,Y*3.74-Z*.035,Y*3.968-Z*.117,Y*4.16-Z*.302,Y*4.26-Z*.552,Y*4.3-Z*1.01],.072,8)
	var head:=Y*4.303-Z*1.311
	f.paint(SHELL,.43,.51,0.,TRIM)
	f.bevel(head,Vector3(.43,.177,1.263),Basis.IDENTITY,.078)
	f.paint(EDGE,.37,.49,0.,TRIM)
	f.bevel(head-Y*.061,Vector3(.419,.102,1.124),Basis.IDENTITY,.034)
	for j in 3:
		var optic:=head-Y*.116+Z*(j-1)*.329
		f.paint(Color("ffd899"),.28,.11,1.29,BULB)
		f.bevel(optic,Vector3(.327,.045,.308),Basis.IDENTITY,.02)
		f.paint(Color("fff1d7"),.22,.12,2.39,BULB)
		f.box(optic-Y*.024,Vector3(.267,.016,.273))
	return Batch.near_mesh(f)
