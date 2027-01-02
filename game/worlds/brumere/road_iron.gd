extends "res://scripts/relay_forge.gd"
## Street boundary on a low ashlar wall. X follows the pavement, +Z is
## the street face. The fence is open and finished on both sides.
const Batch = preload("batch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const BAY := 1.92
const PITCH := BAY/12.
const PIER := .63
const SHAFT := .48
const CAP := .519
const SILL_FOOT := .372
const PIER_FOOT := .572
const BANDS := [.651,1.414]
const WEB := 1.0325
const BRACE := Color(.47,.17,.34)
const SCALE := Color(.47,.22,.09)
const LEAF := Color(.585,.28,.15)
const ARRIS := Color(.47,.68,.11)
const CLIP := Color(.47,.32,.74)
const BRAZE := Color(.77,.68,.37)
const BEAD := Color(.96,.62,.37)
enum Form { PANEL, STILE, PIER_CAP, BALL_CAP, PAIRED }
const TYPES := ["road_bay","road_stile","road_pier","road_ball","road_pair"]
var tier := 0

# A sheared flat can be read edge-on as well as face-on. Break the
# regularity of its section without disconnecting the tang at either end.
func _roll(path:PackedVector3Array,r:float,d:float,closed:=false,twist:=0.) -> void:
	var first := _pos.size()
	var along := 0.
	var count := path.size()
	for i in count:
		var prev := (i+count-1)%count if closed else maxi(0,i-1)
		var next := (i+1)%count if closed else mini(count-1,i+1)
		var side := Z.cross(path[next]-path[prev]).normalized()
		var radius := r*(1.+.045*cos(13.*i+path[0].x*35.))
		var facing := Z
		if twist!=0.:
			var t := clampf((path[i].y-WEB+.183)/.366,0.,1.)
			var relief := sin(PI*t)
			var angle := twist*relief
			facing=Z.rotated(Y,angle)
			side=side.rotated(Y,angle)
			radius*=1.+.45*relief
		elif _c==LEAF:
			# Draw out the tail and upset the end before peening.
			radius*=.83+.56*smoothstep(.56,.96,float(i)/count)
		if i: along+=path[i].distance_to(path[i-1])
		for k in 4:
			var s := 1. if k in [0,3] else -1.
			var f := 1. if k<2 else -1.
			var normal := (side*s*.61+facing*f).normalized()
			_v(path[i]+side*radius*s+facing*d*f,normal,Vector2(along,k*d),Vector2.ONE*1e3)
		if i==0 and not closed: continue
		for k in 4:
			var a := first+prev*4+k
			var b := first+prev*4+(k+1)%4
			var c := first+i*4+k
			var e := first+i*4+(k+1)%4
			_idx.append_array([a,c,b,b,c,e])

# Two stacked rolls share a ferrule on the central upright. The free
# ends turn inwards round the mandrel and are peened on both faces.
func _volute(x:float,s:float,t:float) -> void:
	var p := Vector3(x,WEB,0.)
	var line := PackedVector3Array()
	var knots := PackedVector2Array([Vector2(.005,.248),Vector2(.031,.214),
		Vector2(.112,.151),Vector2(.137,.097),Vector2(.124,.052),
		Vector2(.088,.038),Vector2(.052,.056),Vector2(.046,.089),
		Vector2(.071,.108),Vector2(.092,.097),Vector2(.088,.081)])
	for j in knots.size()-1:
		var steps := 2 if tier==0 and j>=2 and j<=7 else 1
		for k in steps:
			var v := knots[j].cubic_interpolate(knots[j+1],knots[maxi(0,j-1)],
				knots[mini(knots.size()-1,j+2)],float(k)/steps)
			line.append(p+Vector3(v.x*s,v.y*t,.0018*sin(j*1.81+x+t)))
	line.append(p+Vector3(knots[-1].x*s,knots[-1].y*t,0.))
	paint(LEAF)
	_roll(line,.0079,.0137)
	if tier==0:
		paint(Color(.585,.68,.11))
		rod(line[-1]-Z*.0156,line[-1]+Z*.0156,.012,-1.,6)

func _eye(q:Vector3) -> void:
	# The close band has an elliptical forged section. For a distant
	# eye keep the opening and both faces, omit the narrow inner wall.
	var segments := 14 if tier==0 else 8
	var points := PackedVector3Array()
	for j in segments:
		var a := TAU*j/segments
		points.append(q+Vector3(.069*cos(a),.061*sin(a),0.))
	paint(SCALE)
	if tier==0:
		_roll(points,.007,.012,true)
		return
	for face:float in BOTH:
		var first := _pos.size()
		for j in segments:
			var radial := (points[j]-q).normalized()
			for side:float in BOTH:
				var point := points[j]+radial*.009*side+Z*.008*face
				_v(point,(Z*face+radial*.54*side).normalized(),Vector2(point.x,point.y),Vector2.ONE*1e3)
			var a := first+j*2
			var b := first+((j+1)%segments)*2
			if face>0.: _idx.append_array([a,b,a+1,b,b+1,a+1])
			else: _idx.append_array([a,a+1,b,b,a+1,b+1])

# Diamond-section spear with a raised arris and two small outward leaves.
func _point(x:float,scale:float) -> void:
	var p := Vector3(x,1.501,0.)
	var profile := [Vector2(.012,.0),Vector2(.021,.027),Vector2(.015,.043),
		Vector2(.015,.071),Vector2(.029,.099),Vector2(.017,.133),Vector2(.001,.195)]
	if tier>0: profile=[Vector2(.013,.0),Vector2(.028,.087),Vector2(.001,.195)]
	paint(BRACE)
	turned(p,profile,6 if tier==0 else 4,Basis.IDENTITY.scaled(Vector3(1.,scale,.69)))
	if tier: return
	paint(ARRIS)
	for s:float in BOTH:
		var path := PackedVector3Array([p+Y*.049*scale,p+Vector3(.014*s,.079*scale,0.),
			p+Vector3(.023*s,.092*scale,0.),p+Vector3(.031*s,.097*scale,0.),
			p+Vector3(.039*s,.096*scale,0.),p+Vector3(.045*s,.090*scale,0.)])
		_roll(path,.0059,.0078)
	paint(CLIP)
	turned(p,[Vector2(.015,.009),Vector2(.024,.016),Vector2(.025,.026),Vector2(.014,.038)],7)

func _bar(x:float,flower:bool) -> void:
	paint(SCALE)
	var p := X*x
	var r := .015 if flower else .012
	if tier>=2:
		box(p+Y*1.066,Vector3(.031,1.112,.032))
		return
	var bend := sin(x*41.76)*.005
	if tier==0 and not flower:
		var stock := PackedVector3Array([p+Y*.511])
		for i in 7:
			var at_height := WEB+(i-3)*.061
			stock.append(p+Vector3(bend*(1.-.08*absf(i-3)),at_height,-bend*.56))
		stock.append(p+Y*1.524)
		paint(Color(.47,.46,.14))
		_roll(stock,.011,.012,false,1.26 if x>0. else -1.26)
	else:
		_roll(PackedVector3Array([p+Y*.511,p+Vector3(bend,1.04,-bend),p+Y*1.524]),r,.014)
	_point(x,1.055 if flower else .926+.041*cos(x*46.))
	if flower:
		for s:float in BOTH:
			for t:float in BOTH: _volute(x,s,t)
	if tier: return
	paint(CLIP)
	# The upset foot flares into the lead rather than stopping on the coping.
	turned(p,[Vector2(.038,CAP-.01),Vector2(.034,CAP+.008),Vector2(.015,.554)],6)
	for band:float in BANDS:
		box(p+Y*band,Vector3(.041,.017,.039))
	for t:float in BOTH:
		var q := p+Y*(WEB+.237*t)
		paint(CLIP)
		var collar := .027 if flower else .021
		turned(q,[Vector2(.015,-.021),Vector2(collar,-.012),
			Vector2(collar,.013),Vector2(.015,.021)],5)
		if flower:
			paint(ARRIS)
			rod(q-Z*.032,q+Z*.032,.011,-1.,6)

# The coppery line on the seat is the toe of the weld. A raised,
# uneven bead follows the cast socket around the shaft.
func _weld(height:float,r:float) -> void:
	paint(BEAD)
	var start := _pos.size()
	ring(Y*height,Y,r,.0058,40,5)
	for i in range(start,_pos.size()):
		var p := _pos[i]
		var a := atan2(p.x,p.z)
		var wave := sin(17.*a+p.y*144.)
		_pos[i]+=Y*.0019*sin(4.*a)+Vector3(p.x,0.,p.z).normalized()*(.0013*wave)
		_nor[i]=(_nor[i]+Vector3(p.z*3.,.14,-p.x*3.)*wave).normalized()

# A double lancet relief stands proud of the flutes, with a rolled edge
# returning towards the head and a folded leaf over the fixing.
func _escutcheon(s:float) -> void:
	var p := Y*WEB+Z*s*.045
	paint(BRACE)
	bevel(p,Vector3(.091,.534,.019),Basis.IDENTITY,.007)
	for t:float in BOTH:
		paint(ARRIS)
		_roll(PackedVector3Array([p+Vector3(.038*t,-.239,.012*s),
			p+Vector3(.038*t,.145,.012*s),p+Vector3(.032*t,.188,.012*s),
			p+Vector3(.017*t,.216,.012*s),p+Vector3(0.,.242,.012*s)]),.005,.006)
		paint(Color(.47,.51,.18))
		for h:float in [-.096,.054]:
			var root := p+Y*h+Z*.013*s
			_roll(PackedVector3Array([root,root+X*.007*t+Y*.037,root+X*.018*t+Y*.054,
				root+X*.026*t+Y*.052,root+X*.029*t+Y*.042]),.004,.005)
	paint(BRAZE)
	rod(p+Z*.006*s,p+Z*.022*s,.012,.007,7)
	paint(ARRIS)
	rod(p-Y*.182+Z*.012*s,p+Y*.167+Z*.012*s,.005,.004,5,false)

func _stile() -> void:
	paint(BRACE)
	if tier>=2:
		box(Y*1.121,Vector3(.102,1.215,.102))
		return
	var profile := [Vector2(.072,.513),Vector2(.069,.636),Vector2(.046,.734),
		Vector2(.041,1.348),Vector2(.062,1.478),Vector2(.065,1.528),
		Vector2(.034,1.56),Vector2(.062,1.585),Vector2(.067,1.613),
		Vector2(.065,1.641),Vector2(.047,1.669),Vector2(.012,1.701),
		Vector2(.019,1.72),Vector2(.001,1.741)]
	turned(Vector3.ZERO,profile,14 if tier==0 else 7)
	paint(CLIP)
	if tier:
		box(Y*.532,Vector3(.19,.041,.224))
		return
	# A bed of lead spans the coping joint beneath each cast base. The
	# bolt heads clear the weld and land on the flats, inside the bevel.
	paint(SCALE)
	bevel(Y*CAP,Vector3(.205,.017,.242),Basis.IDENTITY,.003)
	paint(CLIP)
	bevel(Y*.538,Vector3(.19,.029,.224),Basis.IDENTITY,.007)
	for s:float in BOTH:
		for t:float in BOTH:
			var pin := X*.066*s+Z*.082*t
			paint(SCALE)
			rod(pin+Y*.551,pin+Y*.556,.018,-1.,8)
			paint(ARRIS)
			rod(pin+Y*.555,pin+Y*.57,.013,.012,6)
	_weld(.555,.071)
	for i in 8:
		var v := X.rotated(Y,i*PI*.25)
		paint(ARRIS)
		rod(Y*.728+v*.044,Y*1.349+v*.039,.0065,-1.,5,false)
	# The cast relief on each face tucks under two continuous clamping
	# bands. Leave the raised apex and bottom ends just inside the lips.
	paint(Color(.47,.47,.29))
	for h:float in BOTH:
		bevel(Y*(WEB+h*.263),Vector3(.118,.027,.123),Basis.IDENTITY,.005)
	for y:float in [.594,.713,1.344,1.486,1.542]:
		paint(BRAZE if y>1.5 else ARRIS)
		var radius := .047 if y==.713 or y==1.344 else .065
		ring(Y*y,Y,radius,.007,12,4)
	for side:float in BOTH:
		_escutcheon(side)
		for h:float in BANDS:
			paint(CLIP)
			var q := Y*h+Z*side*.061
			rod(q-Z*side*.018,q+Z*side*.008,.017,-1.,6)
			paint(ARRIS)
			rod(q+Z*side*.007,q+Z*side*.013,.012,.01,6)

func _stone(p:Vector3,size:Vector3,light:float,r:=.009) -> void:
	var cut := float(hash(p)&255)/255.
	# Reserve the picket runoff treatment for the wall, never the pier.
	paint(Color(.06 if size.x>PIER else .10,light,cut))
	if tier==0: bevel(p,size,Basis.IDENTITY,r)
	else: box(p,size)

# Broken pointing and loose chips at pavement level. Sink both edges
# into their receivers so the slivers survive a low grazing view.
func _bedding(face:Vector3,half_run:float,depth:float,steps:int,phase:float) -> void:
	var along := Y.cross(face)
	paint(Color(.13,.49,.31))
	for i in steps+1:
		var x := half_run*(2.*i/steps-1.)
		var patch := .5+.5*sin(i*2.86+phase+sin(i*3.31))
		var rise := .007+.021*patch
		var toe := along*x+face*depth
		var k := _pos.size()
		_v(toe+face*(.019+.032*patch)-Y*.007,face+Y*.53,Vector2(x,0.),Vector2.ONE*1e3)
		_v(toe+face*(.003+.011*patch)+Y*rise*.55,face+Y,Vector2(x,rise*.55),Vector2.ONE*1e3)
		_v(toe-face*.016+Y*rise,face*.57+Y,Vector2(x,rise),Vector2.ONE*1e3)
		if i:
			_idx.append_array([k-3,k-2,k,k,k-2,k+1,k-2,k-1,k+1,k+1,k-1,k+2])
	for i in 3:
		var a := phase+i*4.83
		var coarse := .5+.5*cos(a*5.37)
		var p := along*(half_run*.85*sin(a))+face*(depth+.029+.017*cos(a))
		paint(Color(.13,.47+.31*coarse,.22+.27*sin(a*2.)))
		var turn := Basis(Y,a)*Basis(X,.67+.32*cos(a))*Basis(Z,sin(a)*.86)
		box(p,Vector3(.038,.021,.027)*(.61+.68*coarse),turn)

func _panel(paired:bool) -> void:
	if tier==0:
		# A recessed bed of mortar closes the joints on backlit walks.
		paint(Color(.21,.16,.14))
		box(Y*.248,Vector3(BAY,.508,.307))
		_stone(Y*.029,Vector3(BAY-.003,.086,SILL_FOOT),.52)
		for i in 2:
			var split := -.143 if i else .173
			for side:float in BOTH:
				var width := BAY*.5-side*split
				_stone(Vector3(split+side*width*.5,.158+.172*i,0.),
					Vector3(width-.003,.17,.335+.004*sin(i*3.+side)),.45+.16*sin(i*2.+side))
		# A joint through the centre picket would leave its socket unsupported.
		var joint := PITCH*(.5 if paired else -.5)
		for side:float in BOTH:
			var width := BAY*.5-side*joint
			_stone(Vector3(joint+side*width*.5,.46,0.),Vector3(width-.003,.118,.396),.68,.022)
			_bedding(Z*side,BAY*.5,SILL_FOOT*.5,13,side*2.36+(1. if paired else 0.))
	else:
		_stone(Y*.251,Vector3(BAY,.532,.363),.5)
		if tier==1: _stone(Y*.467,Vector3(BAY,.105,.392),.68)
	for h:float in BANDS:
		paint(BRACE)
		for s:float in BOTH:
			var centre := Y*(h+.074*s)
			if tier==0:
				# Intermediate sections let each rolled rail follow the set
				# of the forged band instead of spanning it as a rigid line.
				var rail := PackedVector3Array()
				for k in 9:
					rail.append(centre+X*((k-4)*BAY/8.))
				_roll(rail,.0124,.024)
			elif tier<3 or s>0.: box(centre,Vector3(BAY,.035,.05))
		if tier<2:
			for j in 12: _eye(X*(j-5.5)*PITCH+Y*h)
	for j in range(-5,6):
		if tier==3 and absi(j)%2: continue
		_bar(j*PITCH,absi(j)==2 if paired else j%3==0)

# Keys bedded in the masonry. Only the faces that meet a run carry
# sockets, including both engaged faces of the shared corner piers.
func _socket() -> ArrayMesh:
	for h:float in BANDS:
		paint(CLIP)
		bevel(Y*h,Vector3(.026,.216,.118),Basis.IDENTITY,.006)
		for s:float in BOTH:
			var q := Y*(h+s*.074)
			paint(BRACE)
			bevel(q+X*.028,Vector3(.062,.049,.069),Basis.IDENTITY,.005)
			paint(ARRIS)
			rod(q+X*.036-Z*.041,q+X*.036+Z*.041,.01,-1.,6)
	return mesh()

func _pier(ball_top:bool) -> void:
	if tier<2:
		paint(Color(.21,.19,.15))
		box(Y*.78,Vector3(.45,1.58,.45))
		_stone(Y*.079,Vector3(PIER_FOOT,.19,PIER_FOOT),.44,.017)
		if tier==0:
			for face:Vector3 in [Z,X,-Z,-X]:
				_bedding(face,PIER_FOOT*.5-.012,PIER_FOOT*.5,5,face.dot(Vector3(2.4,0.,5.1)))
		_stone(Y*.313,Vector3(.538,.275,.538),.51)
		_stone(Y*.49,Vector3(.564,.084,.564),.63,.019)
		for i in 4:
			_stone(Y*(.652+.243*i),Vector3(SHAFT,.24,SHAFT),.49+.14*cos(1.38*i),.008)
		_stone(Y*1.527,Vector3(.535,.053,.535),.41)
		_stone(Y*1.588,Vector3(PIER,.089,PIER),.65,.015)
		var first := _pos.size()
		_stone(Y*1.675,Vector3(.577,.111,.577),.57,.012)
		for i in range(first,_pos.size()):
			var v := _pos[i]
			var slope := 1.-.35*clampf((v.y-1.6195)/.111,0.,1.)
			_pos[i]=v*Vector3(slope,1.,slope)
			var n := _nor[i]
			_nor[i]=(n+Y*.91*(absf(n.x)+absf(n.z))).normalized()
	else:
		_stone(Y*.758,Vector3(.51,1.539,.51),.48)
		_stone(Y*1.619,Vector3(PIER,.205,PIER),.64)
	if ball_top:
		# Seamless turned knob, small radii at the poles avoid flat faces.
		paint(Color(.06,.42,.21))
		var crown := [Vector2(.142,1.665),Vector2(.14,1.732),Vector2(.079,1.754)]
		var levels := 10 if tier==0 else 5
		for j in levels+1:
			var angle := lerpf(-1.001,1.56,float(j)/levels)
			crown.append(Vector2(cos(angle)*.123,1.861+sin(angle)*.123))
		turned(Vector3.ZERO,crown,18 if tier==0 else 8)
	else:
		_stone(Y*1.73,Vector3(.383,.028,.383),.62)

# Retain open gaps even at the cheapest level. Explicit reductions
# remove the peened ends, then the curls, then every second picket.
func assemble(form:int,lod:int) -> ArrayMesh:
	var levels := {}
	var full := PackedInt32Array()
	for level in range(lod,4):
		if level==3 and form not in [Form.PANEL,Form.PAIRED]: break
		tier=level
		_idx=PackedInt32Array()
		match form:
			Form.PANEL,Form.PAIRED: _panel(form==Form.PAIRED)
			Form.STILE: _stile()
			_: _pier(form==Form.BALL_CAP)
		if level==lod: full=_idx
		else: levels[[0.,.018,.061,.153][level]]=_idx
	_idx=full
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_arrays(),[],levels,FORM)
	return result

static func _stock(lib:Dictionary,lod:int) -> Array:
	if not lib.has("road_iron"):
		var mat := ShaderMaterial.new()
		mat.shader=preload("road_iron.gdshader")
		for name in ["grit","bump","freestone","flaking","flaking_n","flaking_arm",
				"rust","scraped","scratches","deposits"]:
			mat.set_shader_parameter(name,lib.surface.get_shader_parameter(name))
		lib.road_iron=mat
	var names := []
	if lod==0 and not lib.meshes.has("road_socket"):
		lib.meshes.road_socket=new()._socket()
	for form in TYPES.size():
		if form==Form.PAIRED and lod>=2:
			names.append(names[Form.PANEL])
			continue
		var level := lod if form==Form.PANEL else mini(lod,2)
		var key := "%s_%d"%[TYPES[form],level]
		if not lib.meshes.has(key): lib.meshes[key]=new().assemble(form,level)
		names.append(key)
	return names

# Ends describe the outside faces of the caps. A return can reuse the
# terminal pier by sharing its centre, 315 mm in from the end of a run.
static func span_count(distance:float,seed:int)->int:
	return maxi(1,roundi((distance-PIER)/(8.52+.44*posmod(seed,6))))

static func run(b:Batch,a:Vector3,end:Vector3,lod:int,seed:int) -> void:
	var distance := a.distance_to(end)
	if distance<=PIER+SHAFT: return
	var axis := a.direction_to(end)
	var turn := Basis(axis,Y,axis.cross(Y))
	var yaw := atan2(-axis.z,axis.x)
	var names := _stock(b.palette,clampi(lod,0,3))
	var piers:Dictionary=b.root.get_meta(&"_road_iron_piers",{})
	b.root.set_meta(&"_road_iron_piers",piers)
	var spans := span_count(distance,seed)
	var span := (distance-PIER)/spans
	var clear := span-SHAFT
	var count := maxi(1,roundi(clear/BAY))
	var pitch := clear/count
	var size := Vector3(pitch/BAY,1.,1.)
	for k in spans+1:
		var q := a+axis*(PIER*.5+k*span)
		var key := Vector3i((q*1000.).round())
		if not piers.has(key):
			piers[key]=true
			var cap := Form.BALL_CAP if (k==0 or k==spans) and (seed&1) else Form.PIER_CAP
			b.part(names[cap],q,Vector3.ONE,Color.WHITE,"road_iron",turn)
			b.solid_basis(q+Y*.839,Vector3(PIER_FOOT,1.678,PIER_FOOT),turn)
			if lod==0 and b.collision:
				b.footprint(q,1.21,1.21,.92,.11,yaw,Vector2.ONE*PIER_FOOT)
		if k==spans: break
		var mid := q+axis*(span*.5)
		b.solid_basis(mid+Y*.814,Vector3(clear,1.628,.383),turn)
		if lod==0:
			for s:float in BOTH:
				var socket := mid-axis*(s*clear*.5)
				b.part("road_socket",socket,Vector3.ONE,Color.WHITE,"road_iron",Basis(axis*s,Y,turn.z*s),Batch.Wear.SEAT)
		if lod==0 and b.collision:
			b.footprint(mid,clear+.56,1.048,.88,.0,yaw,Vector2(clear,SILL_FOOT))
		for j in count:
			var start := q+axis*(SHAFT*.5+j*pitch)
			if j: b.part(names[Form.STILE],start,Vector3.ONE,Color.WHITE,"road_iron",turn,Batch.Wear.SEAT)
			var form := Form.PAIRED if posmod(j+seed+k,4)==0 else Form.PANEL
			b.part(names[form],start+axis*(pitch*.5),size,Color.WHITE,"road_iron",turn)

