extends "res://scripts/relay_forge.gd"
## Belford iron patterns. A bay runs along local X between socket centres.
## All dimensions and the wear map are in metres. The stone bed uses the
## same fittings with a pointed crest instead of the passengers' handrail.
const Batch = preload("batch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const WIDTH := 1.8
const CAP := .949
const SILL := .207
const COPING := .958
const INFILL := ["rolled_scrolls","strap_repair","square_pales"]
# The special finish uses INSTANCE_CUSTOM.w for the fitting orientation.
const REVERSED_INSERT := Batch.Wear.HAND
# Vertex channels give the smith's finish, exposure to rust, and metal type.
const SCALE := Color(.075,.221,0.)
const LIP := Color(.61,.132,0.)
const TRAP := Color(.054,.704,0.)
const GOLD := Color(.43,.317,.31)
const FUSED := Color(.459,.316,.64)
const GRIP := Color(.79,.118,.95)
const PATCH := Color(.193,.074,.162)

# Sweep a flat bar or a rounded section. Keep a continuous bevel on the
# rolls. A little variation in thickness follows the length of the stock.
func _bar(path: PackedVector3Array, w: float, depth: float, phase: float, round_bar:=false) -> void:
	var first := _pos.size()
	var sides := 20 if round_bar else 8
	var length := 0.
	var tone := _c
	for i in path.size():
		var d := (path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		var side := Z.cross(d).normalized()
		var across := d.cross(side)
		if i>0: length+=path[i-1].distance_to(path[i])
		var stretch := 1.+.024*sin(length*17.+phase)+.016*cos(length*49.-phase)
		for j in sides:
			var a := TAU*(j+.5)/sides
			var u := cos(a)
			var v := sin(a)
			var n := (side*u*depth+across*v*w).normalized()
			if not round_bar:
				var horizontal := absf(u)>absf(v)
				n=(side*u*(1. if horizontal else .32)+across*v*(.32 if horizontal else 1.)).normalized()
				u=signf(u)*(1. if horizontal else .73)
				v=signf(v)*(.74 if horizontal else 1.)
			var offset := (side*w*u+across*depth*v)*stretch
			paint(Color(tone.r+(.092 if j%3==1 else 0.),tone.g,tone.b))
			_v(path[i]+offset,n,Vector2(length,a*w),Vector2.ONE*1000.)
			if not i: continue
			var k := first+(i-1)*sides+j
			var m := first+(i-1)*sides+(j+1)%sides
			_idx.append_array([k,k+sides,m,m,k+sides,m+sides])
	paint(tone)

# The crown of the weld is raised, with a ragged toe on both shoulders.
# The ripples curve across the fillet and stop at the lap.
func _weld(p:Vector3, radius:float, axis:Vector3, phase:float) -> void:
	const STEPS := 88
	var start := _pos.size()
	var rise := [.0,.57,1.,.74,.0]
	for i in STEPS+1:
		var a := TAU*i/STEPS
		var out := Z.rotated(axis,a)
		var travel := axis.cross(out)
		var drift := .00145*sin(3.*a+phase)+.00091*cos(7.*a)
		for j in 5:
			var t := (j-2)*.5
			var angle := 22.*a+sin(a*3.)*.81+phase+2.98*t*t+cos(phase+a*5.)*.37
			var ripple := .00153*sin(angle)+.00043*cos(7.*a)
			var height := float(rise[j])*(.0057+ripple)
			var q := p+axis*(.0081*t+drift)+out*(radius+height-.00055)
			var n := (out+axis*(1.17*t)-travel*(.68*cos(angle)*float(rise[j]))).normalized()
			paint(FUSED if j in [1,2,3] else Color(.08,.93,.64))
			_v(q,n,Vector2(a*radius,t*.0081),Vector2.ONE*1000.)
			if not i or not j: continue
			var k := start+5*(i-1)+j-1
			_idx.append_array([k,k+1,k+5,k+5,k+1,k+6])

func _stud(p:Vector3,axis:Vector3,r:float) -> void:
	paint(TRAP)
	rod(p-axis*.004,p+axis*.004,r*1.38,-1.,10)
	paint(LIP)
	rod(p+axis*.003,p+axis*.017,r,r*.96,6)
	rod(p+axis*.017,p+axis*.02,r*.96,r*.76,6)

func _spear(p:Vector3, scale:float) -> void:
	paint(SCALE)
	turned(p,[Vector2(.021,0.),Vector2(.024,.013),Vector2(.017,.024),
		Vector2(.014,.035),Vector2(.053,.064),Vector2(.056,.077),Vector2(.036,.116),
		Vector2(.015,.161),Vector2(.0015,.217)],12,Basis.IDENTITY.scaled(Vector3(1.,1.,.47)*scale))
	for side: float in BOTH:
		paint(LIP)
		rod(p+Z*side*.014*scale+Y*.034*scale,p+Y*.178*scale+Z*side*.008*scale,.012*scale,.002*scale,6,false)
	paint(GOLD)
	rod(p+Y*.009*scale,p+Y*.021*scale,.027*scale,-1.,10)

func _post() -> ArrayMesh:
	paint(TRAP)
	bevel(Y*.022,Vector3(.264,.051,.235),Basis.IDENTITY,.009)
	paint(SCALE)
	bevel(Y*.055,Vector3(.207,.031,.176),Basis.IDENTITY,.012)
	for s:float in BOTH:
		for t:float in BOTH:
			_stud(Vector3(s*.103,.047,t*.089),Y,.014)
	paint(SCALE)
	turned(Vector3.ZERO,[Vector2(.091,.051),Vector2(.093,.097),Vector2(.073,.137),
		Vector2(.062,.155),Vector2(.065,.181),Vector2(.066,.24),Vector2(.061,.254),
		Vector2(.056,.311),Vector2(.049,.355),Vector2(.046,.58),Vector2(.047,.784),
		Vector2(.058,.836),Vector2(.058,.861),Vector2(.069,.913),Vector2(.069,.994),
		Vector2(.058,1.011),Vector2(.076,1.034),Vector2(.075,1.059),
		Vector2(.051,1.088),Vector2(.033,1.099),Vector2(.032,1.121),Vector2(.006,1.13)],28)
	for i in 10:
		var r := X.rotated(Y,i*TAU*.1)
		rod(Y*.311+r*.046,Y*.783+r*.042,.01,.007,6,false)
	paint(GOLD)
	for y:float in [.143,.281,.849,1.042]:
		var radius := .071 if y<.166 else (.062 if y<1. else .075)
		ring(Y*y,Y,radius,.009,30,8)
	paint(LIP)
	for s:float in BOTH:
		_stud(Y*CAP+Z*s*.067,Z*s,.024)
		_stud(Y*SILL+Z*s*.064,Z*s,.018)
	_weld(Y*.07,.092,Y,.21)
	_spear(Y*1.106,1.15)
	# Two open returns are drawn out of the neck below the central leaf.
	for s:float in BOTH:
		var path:=PackedVector3Array()
		var p:=Y*1.094
		for i in 14:
			path.append(p+(X*s*.029).bezier_interpolate(X*s*.124+Y*.073,
				X*s*.097+Y*.122,X*s*.065+Y*.131,i/13.))
		paint(SCALE)
		_bar(path,.009,.013,s)
		paint(LIP)
		rod(path[-1]-Z*.014,path[-1]+Z*.014,.015,-1.,9)
	return mesh()

# A single flat S in its own bay. The two tips turn back on themselves,
# ending in a peened button. The belly bears against a vertical picket.
func _scroll(origin:Vector3, hand:float, phase:float) -> void:
	var path := PackedVector3Array()
	var curl := .099+.004*cos(phase)
	for j in 19:
		var t := j/18.
		var a := (1.-t)*TAU*.975
		path.append(origin+Vector3((.088+cos(a)*lerpf(.024,curl,t))*hand,
			.171+sin(a)*lerpf(.024,curl,t),.003*cos(a*2.+phase)))
	var top := path[-1]
	var low := origin+Vector3(-(.088+curl)*hand,-.17,0.)
	for j in range(1,10):
		path.append(top.bezier_interpolate(top-Y*.165,low+Y*.159,low,j*.1))
	for j in 19:
		var t := j/18.
		var a := PI+TAU*t*.956
		path.append(origin+Vector3((-.088+cos(a)*lerpf(curl,.024,t))*hand,
			-.17+sin(a)*lerpf(curl,.024,t),.003*sin(a+phase)))
	paint(SCALE)
	_bar(path,.0117,.0174,phase)
	for point:Vector3 in [path[0],path[-1]]:
		paint(LIP)
		rod(point-Z*.0186,point+Z*.0186,.017,-1.,9)
		paint(GOLD)
		rod(point-Z*.02,point+Z*.02,.009,-1.,7)

func _rail(y:float,phase:float,handrail:bool) -> void:
	var path := PackedVector3Array()
	for j in 19:
		var t := j/18.
		var sag := sin(PI*t)
		var dy := sag*(-.011+.005*cos(phase)+.0021*sin(phase+t*11.))
		var dz := sag*(.0058*cos(phase*3.)+.0012*sin(t*15.+phase))
		path.append(Vector3(WIDTH*(t-.5),y+dy,dz))
	paint(GRIP if handrail else SCALE)
	_bar(path,.039 if handrail else .028,.039 if handrail else .033,phase,handrail)
	for s:float in BOTH:
		var d := X*s
		var p := d*.9+Y*y
		if handrail:
			# Flanged ferrules with a local weld on the exposed lip.
			paint(TRAP)
			rod(p-d*.045,p-d*.162,.049,.043,24)
			paint(SCALE)
			rod(p-d*.06,p-d*.091,.055,.052,24)
			paint(LIP)
			ring(p-d*.095,X,.047,.0045,16,6)
			_weld(p-d*.157,.042,X,phase*s)
			_stud(p-d*.121+Y*.044,Y,.011)
		else:
			paint(TRAP)
			bevel(p-d*.086,Vector3(.081,.084,.087),Basis.IDENTITY,.008)
			for side:float in BOTH: _stud(p-d*.093+Z*side*.043,Z*side,.011)

func _bay(die:int) -> ArrayMesh:
	var crest := die==2
	var phase := 2.842*die+.57
	_rail(SILL,phase,false)
	_rail(CAP,phase+.19,not crest)
	paint(SCALE)
	_bar(PackedVector3Array([Vector3(-.868,.85,0.),Vector3(-.453,.844,.002),
		Vector3(0.,.838,.004),Vector3(.397,.842,-.002),Vector3(.868,.85,0.)]),.013,.021,phase)
	for i in range(-1,2):
		var x := .408*i
		var path := PackedVector3Array()
		var bend := .0056*sin(phase+i*14.)
		for j in 10:
			var t := j/9.
			var drift := sin(t*PI)*bend
			path.append(Vector3(x+drift,lerpf(.212,.948,t),drift*.66+.002*cos(t*12.)))
		paint(SCALE)
		_bar(path,.018 if i else .021,.021,phase+i)
		if crest:
			_spear(X*x+Y*.965,1. if i else 1.19)
		for high:float in [.249,.828]:
			paint(TRAP)
			bevel(X*x+Y*high,Vector3(.061,.042,.061),Basis.IDENTITY,.006)
			paint(LIP)
			rod(X*x+Y*high-Z*.035,X*x+Y*high+Z*.035,.011,-1.,8)
	for s:float in BOTH:
		for j in 2:
			var mid := X*s*(.204+.408*j)+Y*.566
			paint(SCALE)
			for t:float in BOTH:
				var eye := mid+X*t*.098+Y*.314
				ring(eye,Z,.037,.0093,11,5)
				if crest:
					var spike := X*eye.x
					rod(spike+Y*.94,spike+Y*1.022,.012,-1.,7,false)
					_spear(spike+Y*1.005,.67)
		# The repeating barbs pin to the shaft and close the outer turn.
		var p := X*s*.813
		paint(SCALE)
		rod(p+Y*.216,p+Y*.932,.016,-1.,8,false)
		for h:float in [.395,.736]:
			rod(p+Y*h,p+Y*h+X*s*.047,.013,-1.,7,false)
	return mesh()

# A short length of square stock repairs a missing pair of scrolls.
# The straps span three original pickets; the old tenons stay put.
func _repair(side:float,full:bool) -> void:
	for i in 4:
		var x := (.102+.204*i)*side
		var a := X*x+Y*.203
		paint(PATCH)
		_bar(PackedVector3Array([a, X*(x+.004*sin(i+side))+Y*.565+Z*.003,
			X*x+Y*.847]),.012,.014,side+i)
		for h:float in [.24,.817]:
			paint(TRAP)
			bevel(X*x+Y*h,Vector3(.04,.027,.041),Basis.IDENTITY,.005)
	for front:float in BOTH:
		var y := .395 if front<0. else .736
		if side>0.:
			paint(PATCH)
			var x0 := .0 if full else .408
			bevel(Vector3(x0,y,.023*front),Vector3(1.681 if full else .865,.036,.021),Basis.IDENTITY,.004)
		for x:float in [0.,.102,.306,.408,.51,.714,.813]:
			if side<0. and x==0.: continue
			if x in [0.,.408,.813]:
				paint(TRAP)
				rod(Vector3(side*x,y,.031*front),Vector3(side*x,y,.037*front),.015,.014,8)
			paint(LIP)
			rod(Vector3(side*x,y,.009*front),Vector3(side*x,y,.043*front),.011,.008,7)

# Centres match the parent casting so both pieces get the same sag,
# surface coordinates and weather, even across floating-origin shifts.
func _infill(die:int) -> ArrayMesh:
	for s:float in BOTH:
		if die==2 or (die==1 and s>0.):
			_repair(s,die==2)
			continue
		for j in 2:
			var mid := X*s*(.204+.408*j)+Y*.566
			var hand := s*(1. if (j+die)%2==0 else -1.)
			_scroll(mid,hand,.57+die*2.842+s*7.+j)
			for d:float in BOTH:
				var q := mid+X*d*hand*.193+Y*d*.17
				paint(TRAP)
				bevel(q,Vector3(.081,.046,.054),Basis.IDENTITY,.005)
				paint(LIP)
				rod(q-Z*.031,q+Z*.031,.009,-1.,8)
	if die==2: return mesh()
	# A rosette and its riveted backing strap, readable on either side.
	var centre := Y*.563
	paint(SCALE)
	ring(centre,Z,.119,.016,24,6)
	for i in 4:
		var d := Y.rotated(Z,i*PI*.5)
		ring(centre+d*.058,Z,.043,.009,12,5)
	paint(GOLD)
	for front:float in BOTH:
		var q := centre+Z*.029*front
		rod(centre,q,.046,.04,12)
		rod(q,q+Z*front*.011,.033,.021,10)
	return mesh()

# Outer stone courses use the original 16 x 3.7 m bed as a mortar core.
# The long copings cover the corners; the side runs butt up inside them.
# Joints are offset between courses and kept away from the anchor bolts.
func _course(origin:Vector3,axis:Vector3,half:float,depth:float,h:float,
		count:int,wind:float,cap:bool) -> void:
	var turn := Basis(axis,Y,axis.cross(Y))
	var start := -half
	for i in count:
		var wobble := sin(i*4.41+wind)
		var end := start
		if i+1==count: end=half
		elif cap:
			# Break the long bays twice to leave a solid bed for each foot.
			end=(-7.833+(i+.5)*(7.833/9.) if axis.x else (i-1.5)*.848)+wobble*.064
		else: end=half*(2.*(i+1)/count-1.)+.115*wobble
		var proud := .0035*cos(i*2.7+wind)
		var anchor := origin+axis*((start+end)*.5)+turn.z*proud
		paint(Color(.79+.16*wobble,.8 if cap else .3,.14))
		bevel(anchor,Vector3(end-start-.005,h,depth),turn,(.021 if cap else .009)+proud)
		start=end

func _parapet() -> ArrayMesh:
	# The top is above the soil. Keep the exposed bevel outside the plates.
	for side:float in BOTH:
		_course(Z*side*1.706+Y*(COPING-.078),X*side,8.049,.402,.156,19,side*4.,true)
		_course(X*side*7.848+Y*(COPING-.078),-Z*side,1.502,.402,.156,4,side*7.,true)
		for j in 2:
			var centre := Y*(.37+.276*j)
			_course(centre+Z*side*1.826,X*side,8.019,.086,.271,14+j,side*9.+j,false)
			_course(centre+X*side*7.976,-Z*side,1.78,.086,.271,3+j,side*6.+j,false)
		_course(Z*side*1.838+Y*.164,X*side,8.048,.12,.132,11,side,false)
		_course(X*side*7.988+Y*.164,-Z*side,1.775,.12,.132,3,side*3.,false)
		paint(Color(.54,.23,.15))
		bevel(Z*side*1.835+Y*.793,Vector3(16.056,.049,.11),Basis.IDENTITY,.009)
		bevel(X*side*7.985+Y*.793,Vector3(.11,.049,3.557),Basis.IDENTITY,.009)
	# Leave the soil heaped around the roots but settle the edge below
	# the coping. Share one indexed surface with the stone courses.
	paint(Color(.48,.21,.94))
	const COLUMNS := 51
	const ROWS := 11
	for row in ROWS:
		var z := lerpf(-1.59,1.59,float(row)/(ROWS-1))
		for col in COLUMNS:
			var x := lerpf(-7.73,7.73,float(col)/(COLUMNS-1))
			var k := _pos.size()
			var normal := Vector3(_soil(x-.105,z)-_soil(x+.105,z),.21,
				_soil(x,z-.105)-_soil(x,z+.105)).normalized()
			_v(Vector3(x,_soil(x,z),z),normal,Vector2(x,z),Vector2(7.73,1.59))
			if row and col:
				_idx.append_array([k-COLUMNS-1,k-COLUMNS,k-1,k-1,k-COLUMNS,k])
	return mesh()

static func _soil(x:float,z:float) -> float:
	var grade := smoothstep(.03,.59,minf(7.73-absf(x),1.59-absf(z)))
	var mound := .037+.022*sin(x*4.74+z*7.6)+.012*cos(x*22.-z)+.012*sin(x*3.9-z*9.4)
	return .929+grade*mound+.005*cos(z*23.1+x*7.9)

static func _undergrowth(b:Batch,p:Vector3,front:float) -> void:
	# Reuse the woodland material, including the same wind as the hedge.
	if not b.palette.meshes.has("hedge_0"): return
	if not b.palette.meshes.has("park_fern"):
		var woodland := preload("woodland.gd").new()
		woodland.materials=b.palette.garden
		b.palette.meshes.park_fern=woodland.mesh("bracken",1,0)
		b.palette.meshes.park_litter=woodland.mesh("litter",2,0)
	var seed_angle := float(hash(p)&255)*.067
	for i in 6:
		var a := i*3.71+seed_angle
		var x := (i-2.5)*2.64+.87*sin(a*4.)
		var root := p+Vector3(x,.92,front*(1.41+.07*cos(a)))
		var turn := Basis(X,front*(.53+.46*cos(a)))*Basis(Y,a)
		b.part("hedge_0",root,Vector3.ONE*(.33+.126*sin(a)),Color.WHITE,"garden",turn)
	# Ferns and windfall collect against the sheltered side of the rail.
	for i in 21:
		var a := i*2.39996+seed_angle
		var x := (i-10)*.706+.293*cos(a*5.)
		var z := 1.266+.174*sin(a*3.)
		var point := p+Vector3(x*front,_soil(x,z)-.008,z*front)
		var twig := i%3==2
		var size := .63+.157*cos(a) if twig else .48+.193*cos(a)
		b.part("park_litter" if twig else "park_fern",point,Vector3.ONE*size,Color.WHITE,"garden",Basis(Y,a))

static func _stock(b:Batch, garden:bool) -> void:
	var lib := b.palette
	if not lib.has("wrought"):
		var mat := ShaderMaterial.new()
		mat.shader=preload("wrought.gdshader")
		for name in ["flaking","flaking_n","flaking_arm","oxide_n","rust","scratches","deposits","scraped"]:
			mat.set_shader_parameter(name,lib.surface.get_shader_parameter(name))
		lib.wrought=mat
		lib.meshes.wrought_post=new()._post()
		for i in INFILL.size():
			lib.meshes[INFILL[i]]=new()._infill(i)
	if garden:
		if not lib.meshes.has("park_iron"):
			lib.meshes.park_iron=new()._bay(2)
			lib.meshes.parapet=new()._parapet()
			var stone := ShaderMaterial.new()
			stone.shader=preload("coping.gdshader")
			for name in ["grit","bump","freestone","rust","deposits"]:
				stone.set_shader_parameter(name,lib.surface.get_shader_parameter(name))
			stone.set_shader_parameter("soil",preload("nature/ground/forrest_ground_03_diff_2k.jpg"))
			stone.set_shader_parameter("soil_n",preload("nature/ground/forrest_ground_03_nor_gl_2k.jpg"))
			stone.set_shader_parameter("leaf_mat",preload("nature/ground/forest_leaves_02_diffuse_2k.jpg"))
			stone.set_shader_parameter("leaf_n",preload("nature/ground/forest_leaves_02_nor_gl_2k.jpg"))
			lib.coping=stone
	elif not lib.meshes.has("queue_iron"):
		lib.meshes.queue_iron=new()._bay(0)
		lib.meshes.queue_scroll=new()._bay(1)

static func _length(b:Batch,p:Vector3,along:Vector3,bays:int,pitch:float,garden:bool,close:=true) -> void:
	var basis := Basis(along,Y,along.cross(Y))
	var salt := hash(p)
	var mend := salt%bays
	var scale := Vector3(pitch/WIDTH,1.,1.)
	for i in bays+1:
		var post := p+along*i*pitch
		if i<bays or close:
			b.part("wrought_post",post,Vector3.ONE,Color.WHITE,"wrought",basis,Batch.Wear.SEAT)
			if b.collision and not garden: b.footprint(post,.671,.636,.82,.27,0.,Vector2(.235,.264))
		if i==bays: break
		var kind := "park_iron" if garden else ("queue_iron" if (salt+i)%3==0 else "queue_scroll")
		var centre := post+along*pitch*.5
		# Repairs come in short runs; on a return only replace one side
		# of a single panel. Keep the original socket pattern throughout.
		var die := 0
		if bays>5:
			# Maintenance carts catch the exposed ends. Short patches
			# out there, a pair of replacement panels further inside.
			var inset := (salt>>3)&1
			var pair := 2+salt%(bays-5)
			if i==inset or i==bays-2+inset: die=1
			if i==pair or i==pair+1: die=2
		elif bays>2:
			if i==mend: die=1 if salt&4 else 2
		elif i==1 and salt&1: die=1
		var turn := Basis(-along,Y,-basis.z) if salt&(1<<i) else basis
		var fit := REVERSED_INSERT if die==0 and (salt>>(i+7))&1 else Batch.Wear.GENERAL
		b.part(kind,centre,scale,Color.WHITE,"wrought",turn)
		b.part(INFILL[die],centre,scale,Color.WHITE,"wrought",turn,fit)

static func queue(b:Batch,p:Vector3) -> void:
	_stock(b,false)
	_length(b,p,Z,4,WIDTH,false)
	b.solid(p+Y*.51+Z*3.6,Vector3(.14,1.02,7.36))

static func bed(b:Batch,p:Vector3,front:float) -> void:
	# Keep the existing stone bed as the footprint. Leave the inner path
	# open to the gardeners. The two short returns share their corner posts.
	_stock(b,true)
	var edge := p+Z*front*1.696+Y*COPING
	b.part("parapet",p,Vector3.ONE,Color.WHITE,"coping",Basis(X*front,Y,Z*front))
	if b.collision:
		b.footprint(p+Y*.12,17.39,4.84,.83,.0,.0,Vector2(16.08,3.80))
	_undergrowth(b,p,front)
	_length(b,edge-X*7.833,X,9,15.666/9.,true)
	# The stone is low enough to vault. Block a climb through the spikes
	# without taking pavement space or closing the back of the planter.
	b.solid(p+Z*front*1.696+Y*1.473,Vector3(15.81,1.184,.152))
	for s:float in BOTH:
		_length(b,edge+X*s*7.833-Z*front*3.392,Z*front,2,1.696,true,false)
		b.solid(p+X*s*7.833+Y*1.473,Vector3(.152,1.184,3.524))
