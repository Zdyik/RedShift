extends RefCounted
## Secular Gothic Revival. Build each casting once per city palette. The
## masonry goes on the original 4 m storey and window grid, above the shops.
const Batch:=preload("batch.gd")
const Forge:=preload("res://scripts/relay_forge.gd")
const Relief:=preload("street_elevations.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BOTH:=[-1.,1.]
const DARK:=Vector2(0.,0.)
const ASHLAR:=Vector2(1.,0.)
const TRIM:=Vector2(2.,0.)
const LEAD:=Vector2(3.,0.)
const BRONZE:=Vector2(4.,0.)
const SHADE:=Vector2(6.,0.)
const ROOF:=Vector2(7.,0.)
const SLATE:=Vector2(10.,0.)
const COPPER:=Vector2(11.,0.)
const CORNER:=2
const STREET:=1

static func _material(b:Batch) -> void:
	if b.palette.has("coped"): return
	var mat:=ShaderMaterial.new()
	mat.shader=preload("gothic_masonry.gdshader")
	for key in ["ashlar","ashlar_n","brick","brick_n","grime","town_rooms"]:
		mat.set_shader_parameter(key,b.palette.facade.get_shader_parameter(key))
	for key in ["oxide_n","deposits","scraped"]:
		mat.set_shader_parameter(key,b.palette.surface.get_shader_parameter(key))
	b.palette.coped=mat

static func _face(f:Forge,a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3) -> void:
	Relief._face(f,f.at*a,f.at*b,f.at*c,f.at*d,f.at.basis*n)

static func _tri(f:Forge,a:Vector3,b:Vector3,c:Vector3,n:Vector3) -> void:
	var k:=f._pos.size()
	for v:Vector3 in [a,b,c]:
		f._v(v,n,Vector2(v.x,v.y),f.pivot)
	if (b-a).cross(c-a).dot(n)>0.: f._idx.append_array([k,k+2,k+1])
	else: f._idx.append_array([k,k+1,k+2])

# Mouldings have flat weather faces and deep returns. Leave the buried
# back of each voussoir open. Both arcs meet at a true, pointed apex.
static func _band(f:Forge,a:Vector3,b:Vector3,c:Vector3,d:Vector3,depth:float) -> void:
	var back:=Z*depth
	_face(f,a,b,c,d,Z)
	_face(f,a-back,b-back,b,a,a-d)
	_face(f,d,c,c-back,d-back,d-a)

static func _lancet(f:Forge,p:Vector3,r:float,height:float,fine:bool,blind:=false) -> void:
	var spring:=p+Y*(height-r*1.55)
	var w:=.155 if r>.65 else .108
	var face:=Z*.245
	var steps:=6 if fine else 3
	var glazing:=SHADE if blind else Vector2(5.,r)
	f.pivot=glazing
	_face(f,p-X*r,p+X*r,spring+X*r,spring-X*r,Z)
	for s:float in BOTH:
		var heel:=X*s*r
		var offset:=X*w*s
		f.pivot=ASHLAR
		_band(f,p+heel+face,spring+heel+face,spring+heel+face+offset,p+heel+face+offset,.3)
		if fine:
			f.pivot=TRIM
			f.rod(p+heel+face,spring+heel+face,.049,.049,6,false)
			f.box(spring+heel+offset*.5+Z*.14,Vector3(w+.14,.143,.34))
		var last:=spring+heel
		var outer:=last+offset
		for i in range(1,steps+1):
			var a:=PI*i/(3.*steps)
			var t:=Vector3((cos(a)*2.-1.)*s,1.79*sin(a),0.)
			var next:=spring+t*r
			var outside:=next+Vector3(t.x,1.36*sin(a),0.)*w
			f.pivot=glazing
			_tri(f,spring,last,next,Z)
			f.pivot=TRIM if i==steps or i==1 else ASHLAR
			_band(f,last+face,next+face,outside+face,outer+face,.29)
			if fine:
				f.pivot=TRIM
				f.rod(last+face,next+face,.052,.052,6,false)
			last=next
			outer=outside
	f.pivot=TRIM
	f.box(p+Z*.149,Vector3(2.*r+2.*w+.18,.173,.446))
	f.pivot=LEAD
	f.box(p+Y*(height*.5)+Z*.041,Vector3(.086,height,.138))
	if fine:
		for i in range(1,4):
			f.box(p+Y*((height-.92*r)*i*.25)+Z*.028,Vector3(r*2.,.049,.085))
		f.pivot=BRONZE
		f.box(spring+Z*.058,Vector3(2.*r,.068,.097))

static func _finial(f:Forge,p:Vector3,h:float) -> void:
	f.pivot=LEAD
	f.turned(p,[Vector2(.26,0.),Vector2(.16,.22*h),Vector2(.06,.39*h),
		Vector2(.06,.61*h),Vector2(.111,.64*h),Vector2(.036,.67*h),Vector2(.013,h)],8)
	f.pivot=BRONZE
	f.turned(p,[Vector2(.071,.39*h),Vector2(.155,.44*h),Vector2(.143,.49*h),
		Vector2(.063,.52*h)],8)

# Two storeys of slate rising above the original eave. The sloping
# faces run back into the roof, even on the mansards with a low spring.
static func _gable(lod:int,stepped:=false) -> ArrayMesh:
	var f:=Forge.new()
	var apex:=Y*8.42
	var back:=Z*5.75
	var haunch:=Y*2.65
	var foot:=-Y*.27
	f.pivot=DARK
	_face(f,foot-X*3.25,foot+X*3.25,haunch+X*3.25,haunch-X*3.25,Z)
	_tri(f,haunch-X*3.25,haunch+X*3.25,apex,Z)
	_tri(f,haunch-X*3.25-back,haunch+X*3.25-back,apex-back,-Z)
	_face(f,foot-X*3.25-back,foot+X*3.25-back,haunch+X*3.25-back,haunch-X*3.25-back,-Z)
	for s:float in BOTH:
		var toe:=foot+X*s*3.25
		var start:=haunch+X*s*3.25
		f.pivot=DARK
		_face(f,toe,start,start-back,toe-back,X*s)
		f.pivot=SLATE
		_face(f,start,apex,apex-back,start-back,Y)
		if stepped:
			# The cross-gable rises behind a party wall. Each stair has
			# a brick riser, sloped metal cap and a sandstone drip.
			const RUN:=3.38/6.
			const RISE:=6.13/6.
			for i in 6:
				var lip:=haunch+X*s*RUN*(5.5-i)+Y*RISE*(i+1)
				f.pivot=DARK
				f.box(lip-Y*(RISE*.5)-Z*.209,Vector3(RUN+.004,RISE+.013,.682))
				if lod>=2: continue
				f.pivot=ASHLAR
				f.box(lip-Z*.187,Vector3(RUN+.174,.167,.883))
				f.pivot=COPPER
				f.box(lip+Y*.104-Z*.195,Vector3(RUN+.221,.057,.921),Basis(X,.047))
				if lod==0:
					f.pivot=TRIM
					f.box(lip-Y*.154-Z*.192,Vector3(RUN+.065,.118,.768))
		if lod>=2: continue
		var out:=Z*.246
		var shoulder:=start+X*(s*.32)
		var end:=apex+Y*.568
		f.pivot=ASHLAR
		if not stepped: _band(f,start+out,apex+out,end+out,shoulder+out,.899)
		f.box(start-Y*1.4+Z*.012,Vector3(.54,2.97,.756))
		f.pivot=TRIM
		f.box(start+Y*.027+Z*.053,Vector3(.921,.26,.928))
		if not stepped:f.rod(start+out,apex+out,.092,.092,6,false)
		f.pivot=COPPER
		if not stepped:f.rod(shoulder,end,.126,.126,6,false)
		f.rod(start+Y*.15,start+Y*1.9,.338,.038,5,false)
		_lancet(f,X*s*.977+Y*.424+Z*.014,.724,3.997,lod==0)
		if lod==0 and not stepped:
			for i in range(1,7):
				var root:=shoulder.lerp(end,i/7.)
				f.pivot=ASHLAR
				f.rod(root,root+Vector3(.094*s,.326,0.),.126,.065,5)
		if lod==0:
			_finial(f,start+Y*1.431,1.275)
			f.pivot=TRIM
			f.rod(toe+Z*.391,start+Z*.391,.099,.099,6,false)
			f.pivot=COPPER
			f.rod(start,start-back,.104,.104,6,false)
			f.rod(start-Z*.428,apex-Z*.428,.094,.094,6,false)
	if lod<2:
		f.pivot=COPPER
		f.rod(apex,apex-back,.134,.134,6,false)
		var eye:=Y*5.39
		f.pivot=SHADE
		f.rod(eye,eye+Z*.054,.829,.829,16)
		f.pivot=ASHLAR
		f.ring(eye+Z*.128,Z,.889,.159,16,6)
		if lod==0:
			f.pivot=TRIM
			for i in 4:
				var offset:=Basis(Z,i*PI*.5)*Y*.435
				f.ring(eye+offset+Z*.13,Z,.303,.052,10,5)
			f.pivot=BRONZE
			f.ring(eye+Z*.277,Z,.855,.033,18,5)
		f.pivot=SHADE
		f.box(-Y*.239-Z*.584,Vector3(6.76,.264,1.863))
		f.pivot=TRIM
		f.box(-Y*.044-Z*.448,Vector3(7.056,.228,1.886))
		_finial(f,apex+Y*.312,2.24)
	return Relief._seal(f)

# Octagonal flats rather than a smoothed cone. The dimensions here are
# measured to a flat, so a window can sit exactly on its bearing wall.
static func _octave(f:Forge,wall:Array) -> void:
	for i in 8:
		var turn:=Basis(Y,i*PI*.25)
		for j in range(1,wall.size()):
			var a:Vector2=wall[j-1]
			var b:Vector2=wall[j]
			var first:=Z*a.x+Y*a.y
			var last:=Z*b.x+Y*b.y
			var across:=X*.41421356
			var n:=Z*(b.y-a.y)+Y*(a.x-b.x)
			_face(f,turn*(first-across*a.x),turn*(first+across*a.x),
				turn*(last+across*b.x),turn*(last-across*b.x),turn*n)

static func _storey(lod:int) -> ArrayMesh:
	var f:=Forge.new()
	f.pivot=DARK
	if lod>=2:
		# Beyond the shadow ring a single shaft includes the corbel.
		_octave(f,[Vector2(.96,0.),Vector2(2.21,.177),Vector2(2.21,4.)])
		return Relief._seal(f)
	_octave(f,[Vector2(2.21,0.),Vector2(2.21,4.)])
	f.pivot=ASHLAR
	_octave(f,[Vector2(2.21,-.26),Vector2(2.42,-.089),Vector2(2.42,.118),Vector2(2.21,.188)])
	for i in range(-2,3):
		f.at=Transform3D(Basis(Y,i*PI*.25),Vector3.ZERO)
		var base:=Z*2.223
		_lancet(f,base+Y*.447,.557,3.022,lod==0)
		f.pivot=ASHLAR
		var pier:=base-X*.91
		f.rod(pier,pier+Y*4.,.153,.153,7,false)
		if lod==0:
			f.pivot=BRONZE
			f.rod(pier+Y*2.61,pier+Y*2.75,.205,.205,8)
			f.pivot=TRIM
			f.rod(pier+Y*.16,pier+Y*.451,.224,.145,8)
	return Relief._seal(f)

static func _spire(lod:int) -> ArrayMesh:
	var f:=Forge.new()
	f.pivot=ASHLAR
	_octave(f,[Vector2(2.21,-.035),Vector2(2.21,4.86),Vector2(2.57,5.35)])
	f.pivot=COPPER
	_octave(f,[Vector2(2.57,5.35),Vector2(2.79,5.35),Vector2(2.79,5.67),
		Vector2(1.92,6.95),Vector2(.592,11.77),Vector2(.102,14.9)])
	if lod>=2: return Relief._seal(f)
	f.pivot=TRIM
	_octave(f,[Vector2(2.21,4.57),Vector2(2.53,4.72),Vector2(2.53,4.91),Vector2(2.26,4.96)])
	f.pivot=BRONZE
	_octave(f,[Vector2(1.92,6.95),Vector2(1.986,7.06),Vector2(1.864,7.21)])
	_octave(f,[Vector2(2.79,5.372),Vector2(2.86,5.406),Vector2(2.86,5.505),Vector2(2.786,5.524)])
	_octave(f,[Vector2(.61,11.694),Vector2(.671,11.819),Vector2(.557,11.972)])
	for i in 8:
		f.at=Transform3D(Basis(Y,i*PI*.25),Vector3.ZERO)
		_lancet(f,Y*.582+Z*2.223,.601,3.624,lod==0,true)
		var buttress:=Z*2.21-X*.916
		f.pivot=TRIM
		f.rod(buttress,buttress+Y*4.86,.193,.157,7,false)
		var edge:=Z-X*.41421356
		f.pivot=BRONZE
		f.rod(edge*2.79+Y*5.664,edge*1.92+Y*6.95,.067,.059,5,false)
		f.rod(edge*1.92+Y*6.95,edge*.592+Y*11.77,.059,.041,5,false)
		if lod==0:
			f.pivot=LEAD
			for j in 7:
				f.box(Z*2.31+Y*(.855+j*.34),Vector3(1.121,.164,.121),Basis(X,.36))
			f.pivot=ASHLAR
			f.box(buttress+Y*4.963,Vector3(.456,.588,.518))
			f.pivot=BRONZE
			f.rod(buttress+Y*4.325,buttress+Y*4.53,.231,.266,8)
	_finial(f,Y*14.58,2.33)
	return Relief._seal(f)

# Small corner pavilions keep their square footprint at the eaves. Four
# slate skirts lead into an eight-sided lead lantern. The latter starts
# just wide enough to swallow the square hip, with a bronze cover joint.
static func _lantern(tier:int) -> ArrayMesh:
	var f:=Forge.new()
	f.pivot=ROOF
	_octave(f,[Vector2(2.4,.74),Vector2(2.76,.962),Vector2(2.47,1.253),Vector2(1.934,1.69),
		Vector2(.586,3.655),Vector2(.116,4.765)])
	f.pivot=BRONZE
	_octave(f,[Vector2(1.932,1.689),Vector2(2.009,1.71),Vector2(1.902,1.819)])
	for i in 4:
		f.at=Transform3D(Basis(Y,i*PI*.5),Vector3.ZERO)
		var base:=Z*3.463+Y*.282
		var corner:=X*3.463
		var middle:=Z*1.327+Y*1.535
		f.pivot=ROOF
		_face(f,base-corner,base+corner,middle+X*1.327,middle-X*1.327,Y)
		_face(f,base-corner-Y*.21,base+corner-Y*.21,base+corner,base-corner,Z)
		_face(f,base-corner-Y*.21,base+corner-Y*.21,(Z+X)*3.17,(Z-X)*3.17,-Y)
		if tier>0: continue
		f.pivot=SHADE
		f.box(Vector3(0.,-.365,3.057),Vector3(6.36,.243,.39))
		f.pivot=TRIM
		for s:float in BOTH:
			f.box(Vector3(s*2.795,-.808,3.13),Vector3(.341,.871,.324),Basis(X,.25))
		var vent:=Y*.749+Z*3.358
		f.pivot=LEAD
		f.rod(vent-Z*.91,vent+Z*.06,.419,.424,12,false)
		f.pivot=SHADE
		f.rod(vent,vent+Z*.061,.413,.413,12)
		f.pivot=BRONZE
		f.ring(vent+Z*.072,Z,.413,.058,12,5)
		for bar in range(-2,3):
			f.box(vent+Z*.082+Y*bar*.12,Vector3(.741-.051*bar*bar,.046,.096),Basis(X,.29))
	if tier==0:
		f.pivot=BRONZE
		for i in 8:
			f.at=Transform3D(Basis(Y,i*PI*.25),Vector3.ZERO)
			var seam:=Z+X*.41421356
			f.rod(seam*2.76+Y*.962,seam*1.93+Y*1.715,.064,.05,5,false)
			f.rod(seam*1.93+Y*1.715,seam*.586+Y*3.655,.05,.032,5,false)
	return Relief._seal(f)

static func pavilion(b:Batch,top:Vector3,rise:float,lod:int) -> void:
	var name:="pavilion"+str(lod)
	if not b.palette.meshes.has(name):
		_material(b)
		b.palette.meshes[name]=_lantern(lod)
	b.part(name,top,Vector3(1.,rise/4.765,1.),Color.WHITE,"coped")

static func _springer() -> ArrayMesh:
	var f:=Forge.new()
	# A broad sill encloses the old casement and its iron Juliet rail.
	# The ribs of the cantilever follow the changes of pitch in the stone.
	f.pivot=ASHLAR
	_octave(f,[Vector2(.99,.012),Vector2(1.639,.189),Vector2(1.973,.278),
		Vector2(2.046,.494),Vector2(2.072,.834),Vector2(2.278,1.472),Vector2(2.362,1.61)])
	f.pivot=TRIM
	_octave(f,[Vector2(2.022,.472),Vector2(2.146,.529),Vector2(2.146,.662),Vector2(2.063,.711)])
	_octave(f,[Vector2(2.362,1.61),Vector2(2.438,1.692),Vector2(2.438,1.851),Vector2(2.21,2.)])
	f.pivot=BRONZE
	_octave(f,[Vector2(2.251,1.459),Vector2(2.357,1.473),Vector2(2.37,1.565),Vector2(2.338,1.579)])
	for i in 8:
		var radial:=Basis(Y,i*PI*.25)*(Z-X*.41421356)
		var elbow:=radial*2.051+Y*.516
		f.pivot=TRIM
		f.rod(radial*1.333+Y*.122,elbow,.082,.114,6,false)
		f.rod(elbow,radial*2.327+Y*1.657,.114,.156,6,false)
		f.pivot=BRONZE
		f.rod(radial*2.285+Y*1.391,radial*2.337+Y*1.579,.191,.210,7)
	return Relief._seal(f)

# Piers run from string to string. A broached plinth and the moulded
# capital hold the line of shadow under the next course.
static func _pier(fine:bool) -> ArrayMesh:
	var f:=Forge.new()
	f.pivot=ASHLAR
	f.box(Vector3(0.,2.,.214),Vector3(.474,4.,.559))
	f.pivot=TRIM
	f.box(Vector3(0.,3.884,.274),Vector3(.815,.232,.816))
	if fine:
		f.pivot=SHADE
		f.box(Vector3(0.,2.,.497),Vector3(.235,3.639,.076))
		f.pivot=ASHLAR
		for s:float in BOTH:
			var foot:=X*s*.155+Z*.498
			f.rod(foot,foot+Y*3.8,.094,.094,6,false)
		f.box(Vector3(0.,3.601,.336),Vector3(.55,.431,.581),Basis(X,.328))
		f.pivot=BRONZE
		f.box(Vector3(0.,3.292,.418),Vector3(.52,.121,.391))
		f.pivot=TRIM
		f.box(Vector3(0.,.193,.229),Vector3(.634,.381,.724))
	return Relief._seal(f)

# The heads of the rain spouts are carved from the projecting course
# below the corner windows. Each profile is depth, height, half span
# and half height. The beak bends down over a separate copper scupper.
static func _carving(f:Forge,rings:Array,steps:int) -> void:
	var last:=PackedVector3Array()
	for profile:Vector4 in rings:
		var row:=PackedVector3Array()
		for i in steps+1:
			var a:=TAU*i/steps
			row.append(Vector3(profile.z*cos(a),profile.y+profile.w*sin(a),profile.x))
			if last.is_empty() or i==0: continue
			var normal:=Vector3(cos(a-PI/steps),sin(a-PI/steps),0.)
			_face(f,last[i-1],last[i],row[i],row[i-1],normal)
		last=row
	for i in range(1,steps-1):
		_tri(f,last[0],last[i],last[i+1],Z)

static func _raven(fine:bool) -> ArrayMesh:
	var f:=Forge.new()
	f.pivot=ASHLAR
	_carving(f,[
		Vector4(-.28,-.103,.518,.52), Vector4(.15,-.085,.452,.514),
		Vector4(.395,-.019,.399,.419), Vector4(.539,.129,.317,.329),
		Vector4(.727,.198,.328,.324), Vector4(.894,.225,.285,.289),
		Vector4(1.043,.198,.203,.198), Vector4(1.085,.176,.139,.125)],20 if fine else 8)
	f.pivot=TRIM
	_carving(f,[
		Vector4(.918,.237,.242,.129), Vector4(1.149,.209,.18,.131),
		Vector4(1.321,.152,.131,.114), Vector4(1.464,.049,.072,.085),
		Vector4(1.501,-.012,.046,.057),Vector4(1.525,-.071,.011,.012)],16 if fine else 8)
	_carving(f,[
		Vector4(.938,.042,.187,.056), Vector4(1.14,.028,.14,.061),
		Vector4(1.325,-.036,.091,.047), Vector4(1.412,-.087,.026,.017)],14 if fine else 8)
	f.pivot=SHADE
	f.rod(Vector3(.0,.127,.966),Vector3(.0,.055,1.395),.117,.026,8)
	f.pivot=BRONZE
	var drain:=Vector3(0.,-.034,.873)
	var bore:=16 if fine else 8
	var axis:=(Z-Y*.208).normalized()
	f.rod(drain-Z*.313,drain+Z*.294-Y*.126,.089,.079,bore,false)
	f.ring(drain+Z*.294-Y*.126,axis,.081,.015,bore,4)
	if fine:
		f.ring(drain+Z*.22-Y*.111,axis,.082,.008,bore,4)
	f.pivot=SHADE
	f.rod(drain+Z*.239-Y*.109,drain+Z*.272-Y*.123,.074,.074,bore)
	for s:float in BOTH:
		var side:=X*s
		var eye:=Vector3(s*.278,.303,.876)
		f.pivot=SHADE
		f.rod(eye-side*.091,eye+side*.019,.109,.086,9)
		f.pivot=ASHLAR
		f.rod(eye+side*.013,eye+side*.043,.043,.028,8)
		# Deep brows and overlapping pennons. The thick ends disappear
		# into the shoulders of the stone rather than abutting the wall.
		f.pivot=TRIM
		f.rod(Vector3(s*.294,.435,.589),Vector3(s*.247,.344,.991),.101,.045,10)
		f.rod(Vector3(s*.337,.312,.653),Vector3(s*.475,.424,.139),.105,.069,10)
		if not fine: continue
		f.ring(eye,side,.109,.028,12,5)
		for i in 6:
			var root:=Vector3(s*(.421-.045*maxf(i-2.,0.)),.263-.134*i,.048)
			var tip:=Vector3(s*(.301-.033*maxf(i-2.,0.)),.143-.083*i,.665-.039*i)
			var spine:=(tip-root).normalized()
			var across:=Y.cross(spine).normalized()
			var length:=tip.distance_to(root)
			f.at=Transform3D(Basis(across,spine.cross(across),spine),root)
			f.pivot=ASHLAR
			_carving(f,[Vector4(-.092,-.065,.088,.088),Vector4(.0,.0,.112,.101),
				Vector4(length*.41,.018,.123,.096),Vector4(length*.8,.012,.084,.069),
				Vector4(length,.0,.018,.013)],10)
			f.pivot=TRIM
			var bend:=side*.12+Z*length*.41+Y*.013
			f.rod(side*.107,bend,.018,.022,5,false)
			f.rod(bend,side*.04+Z*length*.91,.022,.009,5,false)
			f.at=Transform3D.IDENTITY
		f.pivot=SHADE
		f.rod(Vector3(s*.144,.236,1.142),Vector3(s*.184,.241,1.127),.033,.028,7)
	# The load returns through three angled ribs into the masonry cone.
	for i in [-1,0,1]:
		f.pivot=ASHLAR
		var heel:=Vector3(i*.173,-.767,-.254)
		var upper:=Vector3(i*.197,-.204,.566)
		f.rod(heel,upper,.098,.116,10 if fine else 6)
		if fine:
			f.pivot=TRIM
			f.rod(heel-Y*.064+Z*.06,upper-Y*.103+Z*.085,.033,.044,7)
	return Relief._seal(f)

static func turret(b:Batch,at:Vector3,out:Vector3,h:float,lod:int,seed:int) -> void:
	var frame:=Basis(Y.cross(out),Y,out)
	var tier:=mini(lod,2)
	var apex:="spire"+str(tier)
	var flats:="lancet"+str(tier)
	if not b.palette.meshes.has(apex):
		_material(b)
		b.palette.meshes[apex]=_spire(tier)
		b.palette.meshes[flats]=_storey(tier)
		if tier<2: b.palette.meshes["corbel_bird"+str(tier)]=_raven(tier==0)
		if tier<2 and not b.palette.meshes.has("springer"): b.palette.meshes.springer=_springer()
	var rise:=1.141+float((seed>>9)%6)*.051
	b.part(apex,at+Y*h,Vector3(1.,rise,1.),Color.WHITE,"coped",frame)
	if tier>=2:
		b.part(flats,at+Y*4.,Vector3(1.,(h-4.)*.25,1.),Color.WHITE,"coped",frame)
		return
	b.part("springer",at+Y*4.,Vector3.ONE,Color.WHITE,"coped",frame)
	b.part("corbel_bird"+str(tier),at+Y*4.991+out*2.075,Vector3.ONE,Color.WHITE,"coped",frame)
	# Keep all the stone string courses aligned with the parent building.
	# The first level alone is a half-height course over the shop.
	b.part(flats,at+Y*6.,Vector3(1.,.5,1.),Color.WHITE,"coped",frame)
	for row in range(8,int(h),4):
		b.part(flats,at+Y*row,Vector3.ONE,Color.WHITE,"coped",frame)

static func frontage(b:Batch,p:Vector3,frame:Basis,count:int,pitch:float,h:float,
		seed:int,lod:int,oriel:bool,rank:int) -> void:
	var tier:=mini(lod,2)
	var stepped:=rank==CORNER and absf(frame.z.z)>.5
	var name:=("stepped_gable" if stepped else "coped_gable")+str(tier)
	if not b.palette.meshes.has(name):
		_material(b)
		b.palette.meshes[name]=_gable(tier,stepped)
		if tier<2 and not b.palette.meshes.has("stone_pier"+str(tier)):
			b.palette.meshes["stone_pier"+str(tier)]=_pier(tier==0)
	var axis:=frame.x
	var n:=frame.z
	var middle:=p+axis*(floori(count*.5)-count*.5)*pitch
	var face:=1.575 if oriel else .578
	var rise:=1.015+float((seed>>7)%6)*.062+(.236 if rank==CORNER else 0.)
	var size:=Vector3(pitch/3.25,rise,1.)
	b.part(name,middle+Y*h+n*face,size,Color.WHITE,"coped",frame)
	if lod>=2: return
	var pier:="stone_pier"+str(tier)
	for s:float in BOTH:
		var base:=middle+axis*s*pitch+n*(face-.575)
		for row in range(4,int(h),4):
			b.part(pier,base+Y*row,Vector3.ONE,Color.WHITE,"coped",frame)
