extends "res://scripts/relay_forge.gd"
## Minster fenestration. Each stream ring uses the same wall datum. The
## background is opaque stained glass seated behind real stone and lead.
const Batch := preload("batch.gd")
const Mason := preload("street_elevations.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const ASHLAR := 0
const MOULD := 1
const COVE := 2
const BRASS := 3
const IRON := 4
const OAK := 5
const SASH := 6
const ROSE := 7
const LIGHTS := 8
const RAISED := 9

static func _install(b:Batch) -> void:
	if b.palette.has("minster_lights"): return
	var mat := ShaderMaterial.new()
	mat.shader=preload("minster_lights.gdshader")
	mat.set_shader_parameter("stone",preload("res://assets/botanical/sandstone_blocks_05_diff_1k.jpg"))
	mat.set_shader_parameter("grisaille",preload("prints/br_grisaille.png"))
	for k in ["stone_n","grit","scraped","oxide_n","deposits","wood","wood_n","scratches"]:
		mat.set_shader_parameter(k,b.palette.surface.get_shader_parameter(k))
	b.palette.minster_lights=mat

static func rose(b:Batch,p:Vector3,face:Basis,diameter:float,lod:int) -> void:
	_install(b)
	var key := "minster_rose_"+str(lod)
	if not b.palette.meshes.has(key): b.palette.meshes[key]=new()._wheel(lod)
	b.part(key,p,Vector3(diameter/11.5,diameter/11.5,1.),Color.WHITE,"minster_lights",face)

static func lancet(b:Batch,p:Vector3,face:Basis,width:float,height:float,lod:int) -> void:
	_install(b)
	var key := "minster_pair_"+str(lod)
	if not b.palette.meshes.has(key): b.palette.meshes[key]=new()._pair(lod)
	b.part(key,p,Vector3(width/3.45,height/9.8,1.),Color.WHITE,"minster_lights",face)

static func portal(b:Batch,p:Vector3,face:Basis,width:float,height:float,lod:int,moving:=false) -> void:
	_install(b)
	var key := "minster_frame" if moving else "minster_gate_"+str(lod)
	if not b.palette.meshes.has(key): b.palette.meshes[key]=new()._porch(lod,moving)
	b.part(key,p,Vector3(width/11.,height/14.,1.),Color.WHITE,"minster_lights",face)

func _triangle(a:Vector3,b:Vector3,c:Vector3) -> void:
	var k := _pos.size()
	for v:Vector3 in [a,b,c]: _v(v,Z,Vector2(v.x,v.y),pivot)
	if (b-a).cross(c-a).z>0.: _idx.append_array([k,k+2,k+1])
	else: _idx.append_array([k,k+1,k+2])

# Columns in a section are radius, projection and material of the
# following surface. Same stone returns wrap from jamb to crown.
func _loft(a:PackedVector3Array,b:PackedVector3Array,section:Array,block:float) -> void:
	# Measure along the voussoir at both radii. The joints line up
	# around the drip and the soffit, including the wedge at the crown.
	var ashlar:=section.size()>=6
	var divisions:=maxi(1,roundi(a[0].distance_to(b[0])/.62))
	for k in section.size()-1:
		var code:float=section[k].z
		pivot=Vector2(code,block+(128. if ashlar else 0.))
		var n:=(b[k]-a[k]).cross(b[k+1]-b[k])
		Mason._face(self,a[k],b[k],b[k+1],a[k+1],n)
		if ashlar:
			var inner:=a[k].distance_to(b[k])/divisions
			var outer:=a[k+1].distance_to(b[k+1])/divisions
			_uv[-4]=Vector2(0.,inner)
			_uv[-3]=Vector2(divisions,inner)
			_uv[-2]=Vector2(divisions,outer)
			_uv[-1]=Vector2(0.,outer)

func _arch(foot:Vector3,spring:float,ratio:float,steps:int,section:Array) -> void:
	var base:=foot+Y*spring
	for s:float in BOTH:
		var prev:=PackedVector3Array()
		for i in range(-1,steps+1):
			var a:=maxi(0,i)*PI/(3.*steps)
			var v:=Vector3(s*(2.*cos(a)-1.),sin(a)*ratio/.8660254,0.)
			var row:=PackedVector3Array()
			for cut:Vector3 in section:
				row.append((foot if i<0 else base)+v*cut.x+Z*cut.y)
			if i>0 or (i==0 and spring>.0):
				var face:=float(i+2)+15.*s
				if s>0.: _loft(row,prev,section,face)
				else: _loft(prev,row,section,face)
			prev=row

func _inset(foot:Vector3,spring:float,r:float,ratio:float,steps:int) -> void:
	var base:=foot+spring*Y
	if spring>0.: Mason._face(self,foot-X*r,foot+X*r,base+X*r,base-X*r,Z)
	for s:float in BOTH:
		var last:=base+X*r*s
		for i in range(1,steps+1):
			var a:=i*PI/(3.*steps)
			var point:=base+r*Vector3(s*(2.*cos(a)-1.),sin(a)*ratio/.8660254,0.)
			_triangle(base,last,point)
			last=point

func _rim(p:Vector3,steps:int,section:Array) -> void:
	var prev:=PackedVector3Array()
	for i in steps+1:
		var v:=Y.rotated(Z,-TAU*i/steps)
		var row:=PackedVector3Array()
		for cut:Vector3 in section:
			row.append(p+v*cut.x+Z*cut.y)
		if i>0: _loft(prev,row,section,float(i))
		prev=row

# The oculi of a paired light and the wheel share an inset cheek,
# chalky raised moulding and a shaded return.
func _fillet(d:float,r:float,w:float,full:bool) -> Array:
	if not full: return [Vector3(r-w,d,COVE),Vector3(r+w,d,COVE)]
	var seat:=clampf(d-w*1.96,.02,.041)
	return [Vector3(r-w,seat,COVE),Vector3(r-w,d-.33*w,MOULD),
		Vector3(r-.57*w,d,ASHLAR),Vector3(r+w,d-.39*w,COVE),Vector3(r+w,seat,COVE)]

func _pair(lod:int) -> ArrayMesh:
	var n:int=[8,5,3,2][lod]
	pivot=Vector2(SASH,0.)
	_inset(Y*.12+Z*.047,6.785,1.304,1.67,n)
	if lod>=3: return Mason._seal(self)
	# Two-centred head. The outer drip ends at the spring blocks.
	var section:=[Vector3(1.281,.031,COVE),Vector3(1.42,.223,ASHLAR),
		Vector3(1.607,.263,ASHLAR),Vector3(1.607,-.024,COVE)]
	if lod==0:
		section=[Vector3(1.278,.03,COVE),Vector3(1.278,.121,ASHLAR),
			Vector3(1.348,.206,COVE),Vector3(1.399,.16,COVE),Vector3(1.47,.224,MOULD),
			Vector3(1.473,.319,ASHLAR),Vector3(1.538,.35,MOULD),Vector3(1.625,.312,ASHLAR),
			Vector3(1.625,-.034,COVE)]
	elif lod==2:
		section=[Vector3(1.28,.168,ASHLAR),Vector3(1.622,.168,ASHLAR)]
	_arch(Y*.12,6.785,1.67,n,section)
	pivot=Vector2(MOULD,0.)
	if lod==2:
		Mason._face(self,Vector3(-.12,.12,.13),Vector3(.12,.12,.13),Vector3(.12,7.38,.13),Vector3(-.12,7.38,.13),Z)
		return Mason._seal(self)
	box(Vector3(0,.133,.191),Vector3(3.445,.243,.455))
	pivot=Vector2(ASHLAR,0.)
	box(Vector3(0,3.891,.136),Vector3(.172,7.358,.199))
	for s:float in BOTH:
		_arch(X*s*.646+Y*6.904,0.,1.186,5 if lod==0 else 3,_fillet(.235,.641,.061,lod==0))
		if lod==0:
			pivot=Vector2(MOULD,0.)
			box(X*s*1.454+Y*6.9+Z*.183,Vector3(.495,.148,.437))
			pivot=Vector2(BRASS,0.)
			rod(X*s*1.447+Y*.235+Z*.311,X*s*1.447+Y*6.907+Z*.311,.039,.039,6,false)
	_rim(Y*8.052,18 if lod==0 else 10,_fillet(.215,.474,.078,lod==0))
	if lod==0:
		pivot=Vector2(IRON,0.)
		for i in range(1,7):
			box(Y*(.231+i*1.104)+Z*.078,Vector3(2.603,.063 if i==3 else .037,.057))
		pivot=Vector2(ASHLAR,0.)
		for i in 4:
			var c:=Y*8.052+Y.rotated(Z,i*PI*.5)*.201
			_rim(c,9,_fillet(.169,.161,.034,false))
		pivot=Vector2(MOULD,0.)
		box(Y*.265+Z*.201,Vector3(3.36,.064,.481))
		box(Y*6.904+Z*.163,Vector3(.262,.121,.253))
		turned(Y*9.435+Z*.272,[Vector2(.115,0.),Vector2(.146,.124),Vector2(.077,.215),Vector2(.013,.355)],6)
	return Mason._seal(self)

# Parallel ribs swept over the tracery. The edge of the V lies behind
# the crest. The same centreline remains as a square fillet at distance.
func _rib(path:PackedVector3Array,w:float,depth:float,full:bool) -> void:
	var prev:=PackedVector3Array()
	for i in path.size():
		var v:=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		var across:=v.cross(Z)*w
		var centre:=path[i]
		var row:=PackedVector3Array([centre-across,centre+Z*depth,centre+across])
		if i>0:
			if full:
				Mason._face(self,prev[0],prev[1],row[1],row[0],Z)
				Mason._face(self,prev[1],prev[2],row[2],row[1],Z)
			else:
				Mason._face(self,prev[0],prev[2],row[2],row[0],Z)
		prev=row

# A crocketed leaf cut in relief. The two lobes turn away from the
# raised midrib. The root and the hooked tip bed back into the stone.
func _frond(p:Vector3,along:Vector3,out:Vector3,half_width:float,relief:float) -> void:
	var across:=along.cross(out).normalized()*half_width
	var last:=PackedVector3Array()
	for step:Vector3 in [Vector3(.0,.19,-.27),Vector3(.28,.63,.22),Vector3(.49,1.,.41),
			Vector3(.57,.53,.62),Vector3(.74,.82,.71),Vector3(.93,.43,.39),Vector3(1.,.06,-.05)]:
		var mid:=p+along*step.x+out*relief*step.z
		var side:=across*step.y
		var row:=PackedVector3Array([mid-side,mid+out*relief*.36,mid+side])
		if not last.is_empty():
			Mason._face(self,last[0],last[1],row[1],row[0],out)
			Mason._face(self,last[1],last[2],row[2],row[1],out)
		last=row

# Dog-tooth ornament nested between two orders of archivolts. Fit its
# rise to the radius of the same pointed moulding on either side.
func _foliate_arch(s:float,order:int,count:int) -> void:
	var r:=2.95+order*.518+.432
	var d:=.258+order*.237+.094
	var prev:=X*s*r+Y*5.62+Z*d
	for i in count:
		var a:=(i+1)*PI/(3.*count)
		var next:=Vector3(s*(2.*cos(a)-1.)*r,5.62+r*1.51*sin(a)/.8660254,d)
		var length:=next-prev
		var cross:=length.cross(Z).normalized()*s
		pivot=Vector2(MOULD,float(i)+order*19.)
		for side:float in BOTH:
			_frond(prev+length*.024,length*.937+cross*side*.111,Z,.081,.168)
		prev=next

# Stone blind quatrefoil with four cusps. Set the shadow plate back from
# the crest and retain an actual reveal when seen obliquely from below.
func _quatrefoil(p:Vector3,r:float,full:bool) -> void:
	pivot=Vector2(COVE,0.)
	rod(p-Z*.084,p+Z*.026,r,r,16)
	_rim(p,16,_fillet(.134,r,.064,full))
	if not full:return
	for j in 4:
		var out:=Y.rotated(Z,(j+.5)*PI*.5)
		_rim(p+out*r*.459,10,_fillet(.117,r*.367,.048,false))
		pivot=Vector2(ASHLAR,0.)
		_frond(p+out*.032+Z*.056,out*r*.62,Z,r*.196,.143)

func _great_arch(lod:int) -> void:
	var path:=[Vector3(5.803,.017,COVE),Vector3(5.97,.606,ASHLAR),
		Vector3(6.226,.887,MOULD),Vector3(6.42,.74,COVE),Vector3(6.42,-.016,COVE)]
	if lod==0:
		path=[Vector3(5.803,.017,COVE),Vector3(5.803,.331,ASHLAR),
			Vector3(5.887,.483,MOULD),Vector3(5.967,.436,COVE),
			Vector3(6.024,.676,ASHLAR),Vector3(6.101,.773,MOULD),
			Vector3(6.173,.633,COVE),Vector3(6.273,.937,ASHLAR),
			Vector3(6.384,.911,MOULD),Vector3(6.42,.74,COVE),Vector3(6.42,-.016,COVE)]
	_arch(-Y*5.78,5.78,1.211,18 if lod==0 else 8,path)
	if lod>=2:return
	for s:float in BOTH:
		var seat:=X*s*6.127+Z*.694
		pivot=Vector2(MOULD,0.)
		box(seat,Vector3(.811,.206,.711))
		box(seat-Y*5.73,Vector3(.803,.329,.691))
		for t:float in BOTH:
			var p:=seat+X*t*.18+Z*.136
			rod(p-Y*5.61,p-Y*.254,.114,.114,8,false)
			rod(p-Y*.462,p-Y*.089,.117,.21,8,false)
		_quatrefoil(Vector3(s*5.688,4.962,.139),.611,lod==0)
		_quatrefoil(Vector3(s*4.867,-4.799,.123),.671,lod==0)
		if lod!=0: continue
		for k in 19:
			var t:=(k+.5)*PI/57.
			var p:=Vector3(s*(2.*cos(t)-1.)*6.335,sin(t)*8.86,.927)
			var along:=Vector3(-s*sin(t),cos(t)*.699,0.).normalized()
			_frond(p-along*.194,along*.442,Z,.116,.192)

func _wheel(lod:int) -> ArrayMesh:
	if lod<3:_great_arch(lod)
	var n:int=[80,48,32,16][lod]
	pivot=Vector2(ROSE,0.)
	var glass:=Z*.046
	for i in n:
		_triangle(glass,glass+Y.rotated(Z,TAU*i/n)*5.075,glass+Y.rotated(Z,TAU*(i+1)/n)*5.075)
	if lod>=3: return Mason._seal(self)
	if lod==0:
		_rim(Vector3.ZERO,n,[Vector3(5.,0.,COVE),Vector3(5.,.166,ASHLAR),
			Vector3(5.16,.313,COVE),Vector3(5.22,.219,COVE),Vector3(5.385,.338,MOULD),
			Vector3(5.411,.457,ASHLAR),Vector3(5.53,.514,MOULD),Vector3(5.645,.426,COVE),
			Vector3(5.673,.209,ASHLAR),Vector3(5.75,.143,ASHLAR),Vector3(5.75,-.042,ASHLAR)])
		_rim(Vector3.ZERO,64,_fillet(.188,4.893,.052,true))
	else: _rim(Vector3.ZERO,n,_fillet(.348,5.344,.373,lod==1))
	var prof:=[Vector2(.84,.012),Vector2(1.49,.161),Vector2(2.67,.471),
		Vector2(3.1,.533),Vector2(3.34,.411),Vector2(3.47,.48),Vector2(3.596,.454),
		Vector2(3.78,.28),Vector2(4.019,.241),Vector2(4.17,.294),Vector2(4.413,.216),
		Vector2(4.618,.0)]
	if lod>0: prof=[prof[0],prof[2],prof[3],prof[8],prof[-1]]
	if lod==2: prof=[prof[0],prof[2],prof[-1]]
	for i in 16:
		var a:=i*TAU/16.
		var turn:=Basis(Z,a)
		var between:=Basis(Z,a+PI/16.)
		for s:float in BOTH:
			pivot=Vector2(MOULD if i%2==0 else ASHLAR,float(i))
			var path:=PackedVector3Array()
			for pt:Vector2 in prof:
				path.append(turn*Vector3(pt.y*s,pt.x,.061))
			_rib(path,.077 if lod<2 else .117,.18,lod==0)
			if lod>0: continue
			pivot=Vector2(ASHLAR,21.)
			_rib(PackedVector3Array([between*Vector3(.0,4.89,.061),
				between*Vector3(s*.41,4.813,.061),between*Vector3(s*.598,4.583,.061),
				between*Vector3(s*.677,4.427,.061),between*Vector3(s*.582,4.15,.061),
				between*Vector3(s*.309,3.91,.061),between*Vector3(0.,3.718,.061)]),.052,.135,true)
		if lod<2:
			_rim(between.y*4.327,14 if lod==0 else 8,_fillet(.199,.482,.06,lod==0))
			pivot=Vector2(COVE,8.)
			rod(turn.y*4.613+Z*.109,turn.y*5.038+Z*.109,.054,.113,6,false)
		if lod==0:
			pivot=Vector2(BRASS,0.)
			rod(turn.y*.862+Z*.115,turn.y*3.762+Z*.115,.027,.016,5,false)
			# A second order of smaller lobes climbs the main ray.
			pivot=Vector2(MOULD,float(i))
			for s:float in BOTH:
				_frond(turn.y*2.726+Z*.107,turn.y*.637+turn.x*s*.223,Z,.117,.109)
				_frond(turn.y*4.542+Z*.123,turn.y*.331+turn.x*s*.143,Z,.142,.171)
			_frond(between.y*5.239+Z*.409,between.y*.363,Z,.116,.154)
			pivot=Vector2(ASHLAR,0.)
			turned(turn.y*2.941+Z*.125,[Vector2(.021,0.),Vector2(.086,.197),
				Vector2(.061,.235),Vector2(.026,.329)],5,turn)
			for j in 3:
				var axis:=between*Basis(Z,j*TAU/3.)
				_rim(between.y*4.327+axis.y*.216,8,_fillet(.116,.189,.041,false))
			if i%2==0:
				_rim(turn.y*.509,12,_fillet(.201,.237,.047,true))
	_rim(Vector3.ZERO,n/2,_fillet(.326,.88,.123,lod==0))
	_rim(Vector3.ZERO,n/2,_fillet(.205,1.112,.059,lod==0))
	if lod==0:
		_rim(Vector3.ZERO,16,_fillet(.244,.199,.043,true))
		pivot=Vector2(BRASS,0.)
		ring(Z*.434,Z,5.373,.057,64,6)
	return Mason._seal(self)

func _shaft(p:Vector3,lod:int) -> void:
	pivot=Vector2(ASHLAR,0.)
	turned(p,[Vector2(.279,.016),Vector2(.279,.593),Vector2(.295,.628),
		Vector2(.184,.818),Vector2(.155,.862),Vector2(.155,5.101),
		Vector2(.21,5.165),Vector2(.24,5.366),Vector2(.284,5.525)],
		10 if lod==0 else 6)
	pivot=Vector2(MOULD,0.)
	box(p+Y*5.572,Vector3(.595,.133,.59))
	box(p+Y*.103,Vector3(.599,.206,.599))
	if lod>0: return
	turned(p,[Vector2(.268,.592),Vector2(.292,.631),Vector2(.225,.726),
		Vector2(.26,.781),Vector2(.186,.846),Vector2(.155,.93)],12)
	for y:float in [1.07,4.983]:
		ring(p+Y*y,Y,.162,.028,10,5)
	# Overlapping ranks of acanthus curl out of the necking and
	# disappear into the bell below the square abacus.
	pivot=Vector2(COVE,0.)
	turned(p,[Vector2(.184,5.04),Vector2(.214,5.084),Vector2(.19,5.125),
		Vector2(.278,5.433),Vector2(.314,5.487),Vector2(.29,5.538)],10)
	for j in 7:
		var axis:=Z.rotated(Y,(j-3)*.532)
		pivot=Vector2(MOULD,float(j))
		_frond(p+Y*5.107+axis*.183,Y*.364+axis*.124,axis,.101,.082)
		if j==6: continue
		var next:=axis.rotated(Y,.266)
		pivot=Vector2(ASHLAR,float(j+8))
		_frond(p+Y*5.076+next*.209,Y*.218+next*.055,next,.071,.074)

func _leaf(s:float,lod:int) -> void:
	var centre:=X*s*1.477
	pivot=Vector2(OAK,s)
	box(centre+Y*2.813+Z*.053,Vector3(2.924,5.62,.098))
	if lod>1: return
	for dx:float in [-1.312,.0,1.312]:
		var u:=centre+X*dx
		pivot=Vector2(RAISED,s)
		box(u+Y*2.818+Z*.147,Vector3(.238,5.614,.148))
		if lod==0:
			pivot=Vector2(IRON,s)
			rod(u+Z*.221+Y*.136,u+Z*.221+Y*5.51,.035,.035,7,false)
			for j in 13:
				var nail:=u+Y*(.326+j*.392)+Z*.24
				rod(nail,nail+Z*.039,.053,.034,5)
	for y:float in [.165,1.76,3.496,5.452]:
		pivot=Vector2(RAISED,s)
		box(centre+Y*y+Z*.165,Vector3(2.947,.238,.164))
	if lod>0: return
	for dx:float in BOTH:
		for y:float in [.964,2.62,4.469]:
			var h:=1.19 if y<2. else (1.366 if y<4. else 1.55)
			var pt:=centre+X*dx*.658+Y*y+Z*.108
			pivot=Vector2(OAK,s)
			bevel(pt,Vector3(.929,h,.12),Basis.IDENTITY,.046)
			pivot=Vector2(RAISED,s)
			for k:float in BOTH:
				box(pt+Y*k*(h*.5+.031),Vector3(1.079,.077,.143))
				box(pt+X*k*.506,Vector3(.068,h,.148))
			# Blind lancets in the oak repeat the arc above the door.
			# Leave the iron strap clear of the crown at every tier.
			var foot:=pt-Y*(h*.5-.064)-Z*.108
			var spring:=h-.66
			_arch(foot,spring,1.261,5,[Vector3(.325,.156,RAISED),Vector3(.354,.214,RAISED),
				Vector3(.415,.162,RAISED)])
			pivot=Vector2(RAISED,dx)
			box(foot+Z*.179,Vector3(.823,.071,.053))
			for k:float in BOTH:
				_frond(foot+Y*(spring+.317)+X*k*.151+Z*.17,
					Y*.143+X*k*.214,Z,.079,.049)
	for y:float in [.607,2.367,4.967]:
		var hinge:=X*s*2.792+Y*y+Z*.25
		pivot=Vector2(IRON,s)
		box(hinge-X*s*1.071,Vector3(2.207,.135,.066))
		rod(hinge-Y*.214,hinge+Y*.214,.09,.09,8)
		for j in 3:
			var knuckle:=hinge+Y*(j-1)*.162
			rod(knuckle-Y*.053,knuckle+Y*.053,.118,.118,9)
		for side:float in BOTH:
			var heel:=hinge-X*s*.772+Z*.037
			var tip:=heel+Vector3(-s*.438,side*.27,0.)
			rod(heel,tip,.057,.022,6)
			ring(tip+X*s*.038+Y*side*.084,Z,.096,.025,11,5)
			# The smith has split the strap into a pair of passing
			# leaves. Each ends over the last rail with a turned tip.
			var stem:=PackedVector3Array()
			var room:=minf(.98,minf(y,5.54-y)*1.12)
			for pt:Vector2 in [Vector2(.038,.031),Vector2(.326,.104),Vector2(.63,.266),
					Vector2(.825,.447),Vector2(1.1,.577),Vector2(1.282,.626),
					Vector2(1.494,.577),Vector2(1.641,.482),Vector2(1.803,.409),
					Vector2(1.95,.422),Vector2(2.042,.529),Vector2(2.005,.604),
					Vector2(1.916,.586)]:
				stem.append(hinge+Vector3(-s*pt.x,pt.y*side*room,.038))
			_rib(stem,.033*room,.034,true)
			_frond(stem[4],Vector3(-s*.221,side*.137*room,0.),Z,.057,.051)
			_frond(stem[6],Vector3(-s*.192,-side*.235,0.),Z,.069,.052)
			var curl:=PackedVector3Array()
			for i in 13:
				var u:=i/12.
				var t:=u*4.84
				var r:=.312-.241*u
				curl.append(hinge+Vector3(-s*(1.876+sin(t)*r),side*(.312-cos(t)*r)*room,.039))
			_rib(curl,.042*room,.037,true)
		pivot=Vector2(BRASS,s)
		for i in 6:
			var stud:=hinge-X*s*(.174+i*.37)+Z*.026
			rod(stud,stud+Z*.036,.045,.031,6)
	pivot=Vector2(IRON,s)
	var grip:=X*s*.312+Y*1.61+Z*.204
	bevel(grip,Vector3(.374,.669,.129),Basis.IDENTITY,.034)
	for j in 8:
		var spoke:=Y.rotated(Z,j*PI*.25)
		rod(grip+Z*.067+spoke*.105,grip+Z*.067+spoke*.21,.064,.026,5)
	pivot=Vector2(BRASS,s)
	ring(grip+Z*.102,Z,.132,.024,18,6)
	for j:float in BOTH:
		var rivet:=grip+Z*.062+Y*j*.267
		rod(rivet,rivet+Z*.027,.035,.024,7)
	rod(grip+Z*.051,grip+Z*.196,.112,.077,12)
	ring(grip+Z*.187-Y*.175,Z,.176,.044,24,8)
	rod(grip-Y*.23+Z*.064,grip-Y*.23+Z*.117,.081,.068,10)

# A projecting gable grows out of the outermost order of the door
# rather than intersecting the opening with a solid triangular panel.
func _wimperg(lod:int) -> void:
	var apex:=Vector3(0.,16.56,1.372)
	for s:float in BOTH:
		var start:=Vector3(s*5.458,9.38,apex.z)
		var along:=start.direction_to(apex)
		var out:=along.cross(Z)*s
		var frame:=Basis(out*s,along,Z)
		var prev:=Vector3(s*5.33,5.62,1.119)
		var prev_top:=start-Z*.253
		pivot=Vector2(COVE,0.)
		Mason._face(self,prev,prev_top,prev_top-Z*1.14,prev-Z*1.14,X*s)
		var n:=14 if lod==0 else 9
		for i in range(1,n+1):
			var a:=i*PI/(3.*n)
			var edge:=Vector3(s*(2.*cos(a)-1.)*5.33,5.62+9.293*sin(a),1.119)
			var top:=start.lerp(apex,1.-absf(edge.x)/5.458)-Z*.253
			pivot=Vector2(ASHLAR,float(i))
			Mason._face(self,prev,edge,top,prev_top,Z)
			Mason._face(self,prev_top,top,top-Z*1.14,prev_top-Z*1.14,out)
			prev=edge
			prev_top=top
		var span:=start.distance_to(apex)
		var centre:=(start+apex)*.5
		pivot=Vector2(MOULD,0.)
		box(centre-Z*.223,Vector3(.329,span+.164,.663),frame)
		if lod==0:
			pivot=Vector2(COVE,0.)
			box(centre+Z*.105,Vector3(.217,span,.075),frame)
			pivot=Vector2(ASHLAR,0.)
			rod(start+Z*.174,apex+Z*.174,.073,.073,6,false)
			for j in 11:
				var p:=start.lerp(apex,(j+.44)/11.)+out*.085
				_frond(p,out*.37+along*.256,Z,.155,.236)
			# The leaves on the inner bevel follow the raking sill.
			for j in 16:
				var cut:=start.lerp(apex,(j+.059)/16.)-out*.367-Z*.223
				_frond(cut,along*.541+out*.094,Z,.181,.149)
				_frond(cut,along*.288-out*.143,Z,.132,.171)
	_quatrefoil(Vector3(0.,14.594,1.214),.673,lod==0)
	pivot=Vector2(MOULD,0.)
	turned(apex,[Vector2(.256,-.213),Vector2(.172,.186),Vector2(.229,.325),
		Vector2(.107,.432),Vector2(.041,.827)],8)

func _porch(lod:int,moving:=false) -> ArrayMesh:
	if lod<2:_wimperg(lod)
	var n:int=[14,9,5,3][lod]
	pivot=Vector2(LIGHTS,0.)
	_inset(Y*5.597+Z*.048,0.,3.018,1.51,n)
	if not moving:
		for s:float in BOTH: _leaf(s,lod)
	if lod==3: return Mason._seal(self)
	var path:=[Vector3(2.95,.022,COVE),Vector3(2.95,.258,ASHLAR)]
	if lod<2:
		for i in 4:
			var r:=2.95+.518*i
			var d:=.258+i*.237
			path.append_array([Vector3(r+.164,d+.068,MOULD),Vector3(r+.235,d+.179,ASHLAR),
				Vector3(r+.353,d+.185,COVE),Vector3(r+.47,d+.056,COVE),
				Vector3(r+.518,d+.237,ASHLAR)])
		path.append_array([Vector3(5.21,1.31,MOULD),Vector3(5.33,1.143,COVE),Vector3(5.33,-.02,COVE)])
	else:
		path.append_array([Vector3(4.62,.783,ASHLAR),Vector3(5.33,1.044,COVE),Vector3(5.33,-.02,COVE)])
	_arch(Vector3.ZERO,5.62,1.51,n,path)
	if lod==2: return Mason._seal(self)
	pivot=Vector2(MOULD,0.)
	box(Y*5.635+Z*.21,Vector3(6.14,.304,.478))
	if lod==0:
		pivot=Vector2(COVE,0.)
		box(Y*5.636+Z*.451,Vector3(6.13,.217,.034))
		pivot=Vector2(MOULD,0.)
		box(Y*5.508+Z*.441,Vector3(6.1,.061,.129))
		box(Y*5.778+Z*.422,Vector3(6.16,.097,.194))
		for j in 12:
			var root:=Vector3((j-5.5)*.498,5.542,.469)
			for s:float in BOTH:
				_frond(root,X*s*.231+Y*.171,Z,.085,.072)
	for s:float in BOTH:
		for j in 4: _shaft(X*s*(3.232+j*.514)+Z*(.361+j*.246),lod)
		_arch(X*s*1.441+Y*5.751,0.,1.581,7,_fillet(.257,1.433,.091,lod==0))
		pivot=Vector2(ASHLAR,0.)
		for i in 3:
			var pos:=X*s*(.72+i*.712)+Y*5.776
			var rise:float=[1.71,1.642,.883][i]
			rod(pos+Z*.16,pos+Z*.16+Y*rise,.082,.078,7,false)
			if lod==0:
				_arch(pos-X*s*.356,0.,1.41,4,_fillet(.137,.337,.051,false))
	_rim(Y*8.368,24,_fillet(.226,.887,.114,lod==0))
	if lod==0:
		for i in 6:
			_rim(Y*8.368+Y.rotated(Z,TAU*i/6.)*.501,12,_fillet(.143,.263,.063,true))
		for s:float in BOTH:
			_foliate_arch(s,0,14)
			_foliate_arch(s,2,18)
			for j in range(1,11):
				var t:=PI*j/33.
				var axis:=X*s*cos(t)+Y*sin(t)
				var pos:=Vector3(s*(2.*cos(t)-1.)*5.265,5.62+sin(t)*9.18,1.146)
				pivot=Vector2(MOULD,0.)
				rod(pos,pos+axis*.182,.107,.068,7,false)
				rod(pos+axis*.182,pos+axis*.218+Y*.102,.103,.026,6)
	pivot=Vector2(MOULD,0.)
	turned(Y*13.42+Z*1.114,[Vector2(.17,0.),Vector2(.173,.197),Vector2(.128,.251),
		Vector2(.152,.321),Vector2(.026,.579)],8)
	return Mason._seal(self)
