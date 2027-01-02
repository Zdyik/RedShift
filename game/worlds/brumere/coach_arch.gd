extends RefCounted
## Carriage passage between two party walls. Local +Z faces the street.
## Only the span and run vary. Keep the spring, crown and floor above
## level with the adjoining buildings, including in the far meshes.
const Batch := preload("batch.gd")
const Forge := preload("res://scripts/relay_forge.gd")
const Mason := preload("street_elevations.gd")
const Gothic := preload("gothic_fronts.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SPRING := 3.28
const RISE := 1.92
const HEAD := 5.8
const R := 3.
const RUN := 7.

static func build(b:Batch, origin:Vector3, frame:Basis, width:float, depth:float, lod:int) -> void:
	Gothic._material(b)
	var tier := clampi(lod,0,3)
	# Give deep arcades their own casting so the street relief does not
	# stretch to four times its depth. All piers share the barrel's draw.
	var long_gallery := depth>18. and tier<2
	var run := 25.5 if long_gallery else RUN
	var key := "coach_arch_"+str(tier)+("_long" if long_gallery else "")
	if not b.palette.meshes.has(key):
		b.palette.meshes[key] = _passage(tier,run)
	b.part(key,origin,Vector3(width/(2.*R),1.,depth/run),Color.WHITE,"coped",frame)

# A blind arcade at the spring of the rooms above. The lane has simpler
# stone panels. Street panels have recessed trefoils or quatrefoils,
# alternating with fluted knots instead of a full-height end pier.
static func frieze(b:Batch,p:Vector3,n:Vector3,width:float,seed:int,yard:bool)->void:
	var frame:=Basis(Y.cross(n),Y,n)
	var count:=2*maxi(1,roundi(width/3.15))+(1 if seed&1 else 0)
	var pitch:=width/count
	for i in count:
		var lobes:=0 if yard else (3 if ((seed>>8)+i)%3==0 else 4)
		var key:="blind_arcade"+str(lobes)
		if not b.palette.meshes.has(key):
			b.palette.meshes[key]=_panel(lobes)
		var at:=p+frame.x*(i-(count-1)*.5)*pitch
		b.part(key,at,Vector3(pitch/1.54,1.,1.),Color.WHITE,"coped",frame)

static func _panel(lobes:int)->ArrayMesh:
	var f:=Forge.new()
	f.pivot=Gothic.DARK
	f.box(Vector3.ZERO,Vector3(1.53,1.72,.064))
	for s:float in [-1.,1.]:
		f.pivot=Gothic.ASHLAR
		f.box(Y*s*.826+Z*.048,Vector3(1.538,.149,.196))
		f.box(X*s*.728+Z*.034,Vector3(.08,1.532,.143))
		f.pivot=Gothic.TRIM
		f.box(Y*s*.748+Z*.094,Vector3(1.373,.046,.089))
		f.box(X*s*.661+Z*.064,Vector3(.062,1.45,.077))
	if lobes==0:
		Gothic._lancet(f,-Y*.654+Z*.057,.357,1.204,false,true)
		return Mason._seal(f)
	# Two moulded arrises follow the lobes of the cast stone inset.
	for j in 36:
		var a:=j*TAU/36.
		var c:=(j+1)*TAU/36.
		var u:=Vector3(sin(a),cos(a),0.)
		var v:=Vector3(sin(c),cos(c),0.)
		var r:=.418+.105*cos(a*lobes)
		var t:=.418+.105*cos(c*lobes)
		f.pivot=Gothic.ASHLAR
		Gothic._band(f,u*r+Z*.195,v*t+Z*.195,v*(t+.084)+Z*.195,u*(r+.084)+Z*.195,.167)
		f.pivot=Gothic.TRIM
		Gothic._band(f,u*(r-.031)+Z*.128,v*(t-.031)+Z*.128,v*t+Z*.128,u*r+Z*.128,.101)
	f.pivot=Gothic.BRONZE
	f.rod(Z*.03,Z*.137,.127,.092,8,false)
	f.ring(Z*.102,Z,.146,.024,10,4)
	return Mason._seal(f)

# Divide the crown block into two halves to put a vertex exactly at 5.20 m.
static func _arc(step:int, count:int) -> Vector3:
	var n := step-count*.5
	var angle := signf(n)*(absf(n)-.5)*PI/(count-1.)
	return Vector3(sin(angle),cos(angle),0.)

static func _passage(tier:int, run:=RUN) -> ArrayMesh:
	var f := Forge.new()
	var count:int = [26,16,10,6][tier]
	var back := -Z*run
	var radius := Vector3(R,RISE,0.)
	for i in count:
		var u := _arc(i,count)
		var v := _arc(i+1,count)
		var a := Y*SPRING+radius*u
		var b := Y*SPRING+radius*v
		var c := X*b.x+Y*HEAD
		var d := X*a.x+Y*HEAD
		# Single continuous brick barrel. No backing wall across the opening.
		f.pivot = Gothic.DARK
		Mason._face(f,a,b,b+back,a+back,-u-v)
		Mason._face(f,a,b,c,d,Z)
		Mason._face(f,a+back,b+back,c+back,d+back,-Z)
		if tier>=3: continue
		var rise_a := u*Vector3(.72,1.,0.)
		var rise_b := v*Vector3(.72,1.,0.)
		f.pivot = Gothic.ASHLAR
		if tier==0:
			_voussoir(f,a,b,rise_a,rise_b,i,count)
			# A shallow weather mould wraps the outside of the ring.
			Gothic._band(f,a+rise_a*.238+Z*.128,b+rise_b*.238+Z*.128,
				b+rise_b*.281+Z*.128,a+rise_a*.281+Z*.128,.128)
			# Plain dressed edge on the yard side.
			var foot := a+back-Z*.065
			var heel := b+back-Z*.065
			var shoulder := heel+rise_b*.182
			var haunch := foot+rise_a*.182
			Mason._face(f,foot,heel,shoulder,haunch,-Z)
			Mason._face(f,foot,heel,b+back,a+back,-u-v)
			Mason._face(f,haunch,shoulder,shoulder+Z*.065,haunch+Z*.065,u+v)
		elif tier==1:
			Gothic._band(f,a+Z*.104,b+Z*.104,b+rise_b*.272+Z*.104,a+rise_a*.272+Z*.104,.104)
		else:
			Mason._face(f,a+Z*.038,b+Z*.038,b+rise_b*.256+Z*.038,a+rise_a*.256+Z*.038,Z)
	if tier<=1:
		_imposts(f,tier==0,run)
		_key(f,tier==0)
		_gallery(f,tier==0,run,count)
	return Mason._seal(f)

# Divide each pool of lamplight into three bays. Pendants fall in the
# middle of a vault panel, clear of the transverse ribs on either side.
static func _gallery(f:Forge, fine:bool, run:float, count:int) -> void:
	var bays := 9 if run>18. else 3
	for side:float in [-1.,1.]:
		var inward := -X*side
		var line := X*(R*side)-Z*(run*.5)
		f.pivot = Gothic.ASHLAR
		f.box(line+Y*.518,Vector3(.058,.798,run-.056))
		f.pivot = Gothic.DARK
		f.box(line+Y*2.918,Vector3(.043,.634,run-.052))
		if fine:
			f.pivot = Gothic.LEAD
			f.box(line+Y*.246,Vector3(.081,.251,run-.061))
			f.box(line+Y*.953,Vector3(.091,.084,run-.055))
			f.box(line+Y*2.577,Vector3(.089,.091,run-.067))
			f.pivot = Gothic.BRONZE
			f.box(line+Y*.896,Vector3(.073,.028,run-.06))
		for j in range(1,bays):
			var seat := X*(R*side)-Z*(run*j/bays)
			f.pivot = Gothic.ASHLAR
			f.box(seat+Y*1.691,Vector3(.081,3.143,.316))
			if not fine: continue
			f.box(seat+Y*.586,Vector3(.116,.931,.382))
			f.box(seat+Y*3.191,Vector3(.126,.183,.471))
			f.pivot = Gothic.LEAD
			f.box(seat+Y*2.963,Vector3(.114,.286,.365))
			f.box(seat+Y*1.932,Vector3(.096,1.797,.272))
			# Raised cast flutes and tarnished collars on the impost.
			for offset:float in [-.081,0.,.081]:
				var base := seat+Z*offset+inward*.042
				f.rod(base+Y*1.052,base+Y*2.836,.022,.017,6,false)
			f.pivot = Gothic.BRONZE
			f.box(seat+Y*1.069,Vector3(.129,.054,.334))
			f.box(seat+Y*2.836,Vector3(.128,.064,.351))
			f.box(seat+Y*3.088,Vector3(.129,.055,.417))
	for j in range(1,bays):
		var spring := Y*SPRING-Z*(run*j/bays)
		var offset := Z*.126
		for i in count:
			var u := _arc(i,count)
			var v := _arc(i+1,count)
			var a := spring+u*Vector3(R,RISE,0.)
			var b := spring+v*Vector3(R,RISE,0.)
			var c := b-v*Vector3(.059,.128,0.)
			var d := a-u*Vector3(.059,.128,0.)
			f.pivot = Gothic.ASHLAR
			Mason._face(f,a+offset,b+offset,c+offset,d+offset,Z)
			Mason._face(f,a-offset,b-offset,c-offset,d-offset,-Z)
			f.pivot = Gothic.LEAD
			Mason._face(f,d+offset,c+offset,c-offset,d-offset,-u-v)

# A drafted stone. Ease both bed joints as the face projects so the dark
# joints open toward the street. Interpolate on the same chord as the vault.
static func _voussoir(f:Forge, a:Vector3, b:Vector3, u:Vector3, v:Vector3, i:int, count:int) -> void:
	var left := i*2!=count
	var right := (i+1)*2!=count
	var projection := .098+.011*sin(5.73*i+1.13)
	var top := .222+.006*cos(2.9*i)
	var front := Z*projection
	var c := b+v*top
	var d := a+u*top
	var start := .028 if left else 0.
	var end := .028 if right else 0.
	var p := a.lerp(b,start)+front+u*.009
	var q := b.lerp(a,end)+front+v*.009
	var r := c.lerp(d,end)+front-v*.012
	var s := d.lerp(c,start)+front-u*.012
	Mason._face(f,p,q,r,s,Z)
	Mason._face(f,a,b,q,p,-u-v)
	Mason._face(f,d,c,r,s,u+v)
	if left: Mason._face(f,a,p,s,d,a-b)
	if right: Mason._face(f,b,q,r,c,b-a)

static func _key(f:Forge, fine:bool) -> void:
	# Widen the keystone toward the load, tied into the string course.
	var foot := Y*(SPRING+RISE)+Z*.177
	var shoulder := Y*5.637+Z*.189
	f.pivot = Gothic.ASHLAR
	var a := foot-X*.132
	var b := foot+X*.132
	var c := shoulder+X*.209
	var d := shoulder-X*.209
	var bed := Z*foot.z
	Gothic._band(f,a,b,c,d,bed.z)
	Mason._face(f,a,d,d-bed,a-bed,-X)
	Mason._face(f,b,c,c-bed,b-bed,X)
	f.box(Y*5.67+Z*.092,Vector3(.502,.086,.244))
	f.box(Y*5.754+Z*.058,Vector3(2.*R,.092,.148))
	if fine:
		f.pivot = Gothic.LEAD
		f.box(Y*5.698+Z*.041,Vector3(2.*R,.025,.114))
		f.pivot = Gothic.ASHLAR
		f.box(Y*5.605+Z*.109,Vector3(.456,.042,.196))
		# Four chisel cuts around a slightly raised boss.
		var peak := Y*5.429+Z*.247
		var points := [Y*5.565+Z*.182,X*.117+Y*5.428+Z*.178,
			Y*5.266+Z*.174,-X*.117+Y*5.428+Z*.178]
		for i in 4:
			var p:Vector3 = points[i]
			var q:Vector3 = points[(i+1)%4]
			Gothic._tri(f,p,q,peak,(q-peak).cross(p-peak).normalized())

static func _imposts(f:Forge, fine:bool, run:float) -> void:
	f.pivot = Gothic.ASHLAR
	for side:float in [-1.,1.]:
		var wall := X*(side*R)
		var jamb := wall+X*(side*.064)
		# Even at the widest span the impost projects less than 11 cm
		# into the lane. The adjoining party walls form the actual reveals.
		f.box(jamb+Y*3.224+Z*.034,Vector3(.256,.112,.232))
		if not fine:
			f.box(jamb+Y*1.644+Z*.009,Vector3(.204,3.048,.151))
			continue
		f.box(wall-X*(.018*side)+Y*3.224-Z*(run*.5),Vector3(.066,.106,run))
		f.box(jamb+Y*3.131+Z*.017,Vector3(.224,.074,.203))
		f.box(jamb+Y*.291+Z*.008,Vector3(.247,.342,.231))
		f.box(jamb+Y*.494+Z*.011,Vector3(.233,.064,.193))
		for j in 7:
			var course := (3.094-.526)/7.
			var h := .526+(j+.5)*course
			var width := .203+.014*sin(3.42*j+side)
			f.box(jamb+Y*h-Z*.023,Vector3(width,course-.009,.2+.018*cos(1.74*j)))
