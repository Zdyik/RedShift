extends RefCounted
## Jinglan's ridge drake. Distances below are in shoulder space, looking
## towards -Z. UV2 holds the surface family and the axial joint in metres.
## Rigged appendages share a single joint. The long spine bends continuously.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const CROW:=Color("142b31")
const DEEP:=Color("1c4245")
const SEA:=Color("467a76")
const COBALT:=Color("315964")
const BONE:=Color("d8c59d")
const LICHEN:=Color("87a399")
const OCHRE:=Color("ad8051")
const TEA:=Color("73543b")
const INK:=Color("171612")
const HEAD:=-.45
const HIP:=2.32
enum { TRUNK, SCALE, HIDE, ORBIT, ANTLER, LOCK, BARBEL, FANG, SNOUT, PAW, TOOTH, MOUTH }
var _hi:=false
var _p:=PackedVector3Array()
var _n:=PackedVector3Array()
var _st:=PackedVector2Array()
var _dye:=PackedColorArray()
var _bones:=PackedVector2Array()
var _ids:=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
var _rng:=RandomNumberGenerator.new()

static func build(photo:bool)->ArrayMesh:
	var builder:=new()
	return builder._build(photo)

func _build(photo:bool)->ArrayMesh:
	_hi=photo
	_rng.seed=170113
	_trunk()
	_crest()
	_head()
	for s:float in [-1.,1.]:
		_face(s)
		_horn(s)
		_whiskers(s)
		_limb(s,false)
		_limb(s,true)
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=_p
	a[Mesh.ARRAY_NORMAL]=_n
	a[Mesh.ARRAY_TEX_UV]=_st
	a[Mesh.ARRAY_TEX_UV2]=_bones
	a[Mesh.ARRAY_COLOR]=_dye
	a[Mesh.ARRAY_INDEX]=_ids[0]
	var model:=ArrayMesh.new()
	model.resource_name="Jing_AzureDrake"
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{.018:_ids[1],.058:_ids[2]})
	var mat:=ShaderMaterial.new()
	mat.shader=preload("azure_drake.gdshader")
	mat.set_shader_parameter("fine",photo)
	mat.set_shader_parameter("pores",preload("res://assets/surfaces/fabric_leather_01_nor_gl_1k.jpg"))
	model.surface_set_material(0,mat)
	return model

func _v(p:Vector3,n:Vector3,uv:Vector2,dye:Color,tag:int,hinge:float,flex:=0.)->void:
	if tag==MOUTH:
		p=_chin(p)
	elif tag==ANTLER:
		p.z+=maxf(.0,p.z+.523)*.713
		p.y-=maxf(.0,p.y-.28)*.15
	_p.append(p)
	_n.append(n.normalized())
	_st.append(uv)
	dye.a=flex
	_dye.append(dye)
	_bones.append(Vector2(tag,hinge))

# Index reductions leave the skeleton, horns, claws and individual
# whiskers intact. Distant scales retain the underlying pigment chart.
func _grid(base:int,rows:int,sides:int,tier:=2,flip:=false)->void:
	for level in tier+1:
		var indices:PackedInt32Array=_ids[level]
		var dr:=mini(1<<level,maxi(1,rows/4))
		var dc:=mini(1<<level,maxi(1,sides/4))
		for i in range(0,rows,dr):
			var stride:=mini(rows-i,dr)*(sides+1)
			for j in range(0,sides,dc):
				var a:=base+i*(sides+1)+j
				var b:=a+mini(sides-j,dc)
				if flip:
					indices.append_array(PackedInt32Array([a,a+stride,b,b,a+stride,b+stride]))
				else:
					indices.append_array(PackedInt32Array([a,b,a+stride,b,b+stride,a+stride]))

func _noise()->float:return _rng.randf_range(-1.,1.)

# Cubic interpolation of the centre line and its local radius. Parallel
# transport of the section keeps claws and mane from twisting at inflections.
func _knot(path:Array,x:float)->Vector4:
	var last:=path.size()-1
	var i:=clampi(floori(x),0,last-1)
	var a:Vector4=path[maxi(0,i-1)]
	var b:Vector4=path[i]
	var c:Vector4=path[i+1]
	var d:Vector4=path[mini(last,i+2)]
	var t:=x-i
	return b.lerp(c,t*t*(3.-2.*t))+.5*t*(1.-t)*((c-a)*(1.-t)-(d-b)*t)

func _tube(path:Array,tag:int,joint:float,root:Color,tip:Color,sides:int,segments:int,tier:=2,squash:=1.)->void:
	var start:=_p.size()
	var count:=(path.size()-1)*segments
	var u:=Vector3.ZERO
	for i in count+1:
		var t:=float(i)/count
		var k:=float(i)/segments
		var node:=_knot(path,k)
		var d:=_knot(path,minf(path.size()-1,k+.08))-_knot(path,maxf(.0,k-.08))
		var p:=Vector3(node.x,node.y,node.z)
		var delta:=Vector3(d.x,d.y,d.z)
		var axis:=delta.normalized()
		if i==0:u=Y if absf(axis.y)<.92 else X
		var v:=u.cross(axis).normalized()
		u=axis.cross(v)
		var taper:=d.w/maxf(.000001,delta.length())
		var color:=root.lerp(tip,smoothstep(.1,1.,t))
		var r:=maxf(.00035,node.w)
		for j in sides+1:
			var a:=TAU*j/sides
			var n:=u*cos(a)+v*sin(a)
			var offset:=r*(u*cos(a)*squash+v*sin(a))
			if tag==ANTLER:
				offset*=1.+.053*sin(5.*a+t*7.)+.026*sin(8.*a-3.*t)+.052*sin(83.*t)*(1.-t)
			var dir:=n+u*cos(a)*(1./squash-1.)-axis*taper
			_v(p+offset,dir,Vector2(j/float(sides),t),color,tag,joint,t)
	_grid(start,count,sides,tier)

func _node(v:Vector3,r:float)->Vector4:return Vector4(v.x,v.y,v.z,r)

func _mid(z:float)->float:
	return .146*(1.-smoothstep(-.6,.05,z))-.046*sin(2.17*z)+.027*sin(3.26*z-.1)

func _radius(z:float)->float:
	var shoulder:=exp(-pow(absf(z+.018)*4.3,2.))
	var haunch:=exp(-pow(absf(z-HIP)*3.5,2.))
	var neck:=1.-smoothstep(-.53,-.16,z)
	var mass:=.147+.023*shoulder+.019*haunch-.031*neck-.013*smoothstep(.5,1.6,z)
	return mass*(1.-.91*pow(clampf((z-1.5)/3.19,0.,1.),1.63))

func _skin(z:float,a:float,extra:=0.)->Vector3:
	var r:=_radius(z)
	var side:=sin(a)
	var up:=cos(a)
	var f:=1.+.033*cos(a*5.)+.009*sin(z*17.+a*3.)
	var ventral:=smoothstep(2.21,2.67,absf(a))
	var ridge:=.009*ventral*(.5-.5*cos(78.*z+.28*cos(4.*a)))
	return Vector3((r*.934*f+extra)*side,_mid(z)+(r*1.087+extra+ridge)*up,z)

func _trunk()->void:
	var count:=152 if _hi else 92
	var around:=36 if _hi else 24
	for i in count+1:
		var z:=lerpf(-.57,4.67,float(i)/count)
		var slope:=(_mid(z+.01)-_mid(z-.01))*50.
		for j in around+1:
			var a:=TAU*(float(j)/around-.5)
			var p:=_skin(z,a)
			var n:=Vector3(sin(a),.86*cos(a),-.86*cos(a)*slope+.026)
			var tint:=COBALT.lerp(SEA,smoothstep(.04,2.4,absf(a)))
			tint=tint.lerp(BONE,smoothstep(2.01,2.37,absf(a)+.062*sin(11.*z)))
			_v(p,n,Vector2(a,z),tint,TRUNK,maxf(HEAD,z))
	_grid(0,count,around)
	# Riveted contours of the large side scales. The trailing rim of
	# each shield floats above the leading edge of the next row.
	var length:=61 if _hi else 41
	var bands:=6 if _hi else 4
	for row in length:
		var t:=(row+.5)/length
		var z:=-.36+4.65*(t+.059*sin(PI*t))
		var pitch:=(4.65/length)*(1.+.185*cos(PI*t))
		for j in range(-bands,bands):
			var a:=(j+.5+.21*float(row%2)+.044*_noise())*(2.14/bands)
			var w:=1.34/bands
			var c:=DEEP.lerp(SEA,.37+.32*_noise()+.18*absf(a))
			if abs(a)>1.87:c=c.lerp(OCHRE,.27)
			var base:=_p.size()
			for step in 3:
				var v:=step*.5
				for x in [-1.,0.,1.]:
					var b:float=a+x*w*(1.-.72*v*v)
					var q:float=z+pitch*(1.46*v-.15-.33*x*x)
					var lift:float=_radius(z)*(.035+.069*v-.054*x*x)-.003*(1.-v)
					var n:=Vector3(sin(b),.856*cos(b),.28*v-.13*x*x)
					_v(_skin(q,b,lift),n,Vector2(x,v),c,SCALE,q)
			_grid(base,2,2,0)

# Cheek, lips and brows are sculpted against the same longitudinal
# sections. Each knot is (depth, centre height, half width, half height).
func _skull(profile:Array,tag:int,tint:Color,underside:Color)->void:
	var start:=_p.size()
	var rows:=(profile.size()-1)*(4 if _hi else 2)
	var sides:=32 if _hi else 20
	for i in rows+1:
		var t:=float(i)/rows
		var k:=t*(profile.size()-1)
		var section:=_knot(profile,k)
		var d:=_knot(profile,minf(profile.size()-1,k+.05))-_knot(profile,maxf(0.,k-.05))
		for j in sides+1:
			var a:=TAU*(float(j)/sides-.5)
			var nx:=sin(a)
			var ny:=cos(a)
			var p:=Vector3(nx*section.z,section.y+ny*section.w,section.x)
			var tangent:=Vector3(nx*d.z,d.y+ny*d.w,d.x)
			var n:=tangent.cross(Vector3(ny*section.z,-nx*section.w,0.))
			var color:=tint.lerp(underside,1.-smoothstep(-.66,-.21,ny))
			_v(p,n,Vector2(a,t),color,tag,HEAD,t)
	_grid(start,rows,sides)

func _chin(p:Vector3)->Vector3:
	return p+Vector3(.0,-.136,.048)*smoothstep(.572,.991,-p.z)

func _head()->void:
	_skull([Vector4(-1.005,.108,.00019,.0002),Vector4(-.997,.112,.071,.043),
		Vector4(-.947,.127,.111,.075),Vector4(-.898,.126,.105,.071),
		Vector4(-.809,.134,.087,.058),Vector4(-.738,.173,.106,.096),
		Vector4(-.65,.193,.142,.129),Vector4(-.552,.196,.161,.147),
		Vector4(-.489,.184,.151,.136),Vector4(-.395,.151,.126,.119),
		Vector4(-.347,.153,.042,.04)],SNOUT,COBALT,Color("665546"))
	_skull([Vector4(-.981,.014,.0002,.00018),Vector4(-.965,.018,.067,.024),
		Vector4(-.922,.019,.085,.027),Vector4(-.793,.038,.084,.033),
		Vector4(-.688,.052,.12,.051),Vector4(-.583,.098,.161,.078),
		Vector4(-.517,.137,.152,.094),Vector4(-.448,.15,.061,.046)],MOUTH,Color("513434"),BONE)
	# Curled tongue seated in the lower jaw.
	_tube([Vector4(0.,.025,-.93,.003),Vector4(0.,.051,-.891,.051),
		Vector4(0.,.059,-.812,.064),Vector4(0.,.083,-.751,.063),
		Vector4(0.,.084,-.695,.049)],MOUTH,HEAD,Color("86493e"),Color("351915"),14,3,1,.24)
	_tube([Vector4(0.,.165,-.95,.021),Vector4(0.,.186,-.876,.026),
		Vector4(0.,.184,-.804,.031),Vector4(0.,.271,-.724,.039),
		Vector4(0.,.308,-.637,.046),Vector4(0.,.306,-.496,.009)],
		HIDE,HEAD,DEEP,COBALT,10,3)
	# A shadowed palate is visible between the upper and lower teeth.
	_tube([Vector4(0.,.017,-.766,.038),Vector4(0.,.044,-.739,.081),
		Vector4(0.,.072,-.695,.088),Vector4(0.,.086,-.674,.111),
		Vector4(0.,.117,-.601,.13)],HIDE,HEAD,Color("391e1b"),INK,12,3,1,.28)

func _disk(center:Vector3,n:Vector3,w:float,h:float,depth:float,kind:int,c:Color)->void:
	var u:=Y.cross(n).normalized()
	var v:=n.cross(u)
	var start:=_p.size()
	var around:=24 if _hi else 16
	var rings:=9 if _hi else 5
	for i in rings+1:
		var t:=lerpf(.003,1.,float(i)/rings)
		for j in around+1:
			var a:=TAU*j/around
			var uv:=Vector2(cos(a),sin(a))*t
			var pivot:=u*(w*uv.x)+v*(h*uv.y)
			var lift:=depth*(1.-t*t)
			var norm:=n+u*(2.*depth*uv.x/w)+v*(2.*depth*uv.y/h)
			_v(center+pivot+n*lift,norm,uv,c,kind,HEAD)
	_grid(start,rings,around,1)

func _face(s:float)->void:
	var n:=Vector3(.836*s,.061,-.545).normalized()
	var eye:=Vector3(.13*s,.206,-.679)
	_disk(eye,n,.045,.033,.012,HIDE,Color("182223"))
	_disk(eye+n*.011,n,.027,.024,.014,ORBIT,Color("dc8d30"))
	# Lid ridge and separate upper/lower folds sweep past the eye.
	_tube([Vector4(.063*s,.198,-.765,.007),Vector4(.084*s,.224,-.752,.017),Vector4(.118*s,.238,-.717,.028),
		Vector4(.159*s,.248,-.665,.024),Vector4(.169*s,.269,-.602,.031),
		Vector4(.171*s,.305,-.536,.018),Vector4(.195*s,.355,-.446,.001)],
		HIDE,HEAD,SEA,LICHEN,10,4)
	_tube([Vector4(.104*s,.192,-.73,.013),Vector4(.131*s,.18,-.695,.012),
		Vector4(.154*s,.181,-.661,.012),Vector4(.161*s,.209,-.617,.011),
		Vector4(.165*s,.226,-.555,.015)],HIDE,HEAD,OCHRE,DEEP,8,3,1)
	_tube([Vector4(.079*s,.112,-.943,.025),Vector4(.084*s,.101,-.868,.021),
		Vector4(.083*s,.107,-.802,.017),Vector4(.124*s,.116,-.71,.028),
		Vector4(.166*s,.152,-.616,.036),Vector4(.186*s,.186,-.506,.028),
		Vector4(.224*s,.211,-.411,.002)],HIDE,HEAD,Color("87998a"),DEEP,10,3)
	_tube([Vector4(.019*s,.026,-.967,.002),Vector4(.054*s,.032,-.962,.011),Vector4(.08*s,.049,-.88,.013),
		Vector4(.084*s,.065,-.784,.009),Vector4(.124*s,.08,-.68,.015),
		Vector4(.145*s,.088,-.599,.018)],MOUTH,HEAD,TEA,BONE,8,3)
	var nasal:=Vector3(.601*s,.585,-.541).normalized()
	var nostril:=Vector3(.063*s,.167,-.983)
	_disk(nostril,nasal,.031,.02,.012,HIDE,Color("445654"))
	_disk(nostril+nasal*.009,nasal,.022,.012,.006,HIDE,INK)
	_tube([Vector4(.013*s,.125,-.983,.007),Vector4(.022*s,.16,-.978,.012),Vector4(.046*s,.185,-.985,.015),
		Vector4(.08*s,.188,-.966,.014),Vector4(.087*s,.171,-.93,.005)],
		HIDE,HEAD,Color("5a7367"),SEA,8,3,1)
	# Narrow scales and split supraorbital ridges break the brow silhouette.
	for j in 9:
		var t:=j*.114
		var root:=Vector3((.09+.06*t+.022*sin(PI*t))*s,.226+.05*t,-.746+.166*t)
		var tip:=root+Vector3(.033*s,.047+.017*sin(31.*t),.048+.057*t)
		_tube([_node(root,.015),_node(root.lerp(tip,.42),.011),_node(tip,.0007)],
			HIDE,HEAD,DEEP,LICHEN,6,2,1)
	for i in 7:
		var z:=-.937+.029*i
		var gap:=.072+.0023*i
		var height:=.061+i*.004
		var len:=.061 if i==1 else .027+.003*_noise()
		_tube([Vector4(gap*s,height+.014,z,len*.26),Vector4((gap+.006)*s,height-len*.38,z+.003,len*.171),
			Vector4((gap+.003)*s,height-len,z+.013,.0008)],TOOTH,HEAD,TEA,BONE,7,2,1)
	for i in 5:
		var root:=_chin(Vector3((.059+.003*i)*s,.034+.005*i,-.948+.041*i))
		var d:=.054 if i==0 else .027
		_tube([_node(root,.01),_node(root+Y*.014-Z*.003,.008),
			_node(root+Y*d+Z*.009,.0007)],TOOTH,HEAD,TEA,BONE,6,2,1)
	# Backward folded pinnae and sweeping cheek spurs.
	_tube([Vector4(.109*s,.217,-.559,.025),Vector4(.197*s,.23,-.478,.051),
		Vector4(.251*s,.257,-.379,.041),Vector4(.267*s,.302,-.279,.001)],
		HIDE,HEAD,CROW,LICHEN,10,4,2,.52)
	for i in 3:
		var a:=i*.045
		_tube([Vector4(.136*s,.082+a,-.631,.012),Vector4(.171*s,.089+a,-.561,.022),
			Vector4(.193*s,.116+a,-.509,.017),Vector4((.245-.011*i)*s,.117+a,-.418+i*.016,.001)],
			FANG,HEAD,DEEP,Color("967e59"),7,2)
	for i in (13 if _hi else 6):
		var angle:=.4+2.17*i/13.
		var p:=Vector3(.119*s,.148,-.557)+.052*Vector3(s*sin(angle),cos(angle),_noise())
		var length:=.474+.194*_noise()
		var dir:=Vector3(.13*s+.068*_noise(),.21*cos(angle),length)
		_lock(p,dir,.021+.007*_noise(),HEAD,.19)

func _horn(s:float)->void:
	# Bark-like ridges are continuous along a main beam and three tines.
	var count:=12 if _hi else 8
	var k:=.02*s
	var top:=Color("d8bb8c")
	_tube([Vector4(.091*s,.258,-.611,.053),Vector4(.131*s,.349,-.557,.047),
		Vector4(.16*s,.399,-.485,.042),Vector4(.173*s,.444,-.383,.03),
		Vector4(.199*s,.495,-.267,.025),Vector4(.214*s,.561,-.161+k,.013),
		Vector4(.23*s,.623,-.103+k,.001)],ANTLER,HEAD,TEA,top,count,4)
	_tube([Vector4(.147*s,.372,-.527,.029),Vector4(.197*s,.431,-.518,.019),
		Vector4(.222*s,.49,-.537,.01),Vector4(.224*s,.535,-.516,.001)],
		ANTLER,HEAD,TEA,top,count,3)
	_tube([Vector4(.164*s,.43,-.405,.029),Vector4(.148*s,.502,-.4,.021),
		Vector4(.139*s,.553,-.374,.017),Vector4(.154*s,.596,-.328,.011),
		Vector4(.161*s,.647+k,-.309,.001)],ANTLER,HEAD,TEA,top,count,3)
	_tube([Vector4(.208*s,.533,-.208,.014),Vector4(.257*s,.55,-.188,.011),
		Vector4(.301*s,.595,-.153,.001)],ANTLER,HEAD,OCHRE,top,count,3)
	for j in 3:
		var a:=.020*j
		_tube([Vector4((.116+a)*s,.311+a,-.589+a,.045),Vector4((.12+a)*s,.321+a,-.579+a,.053),
			Vector4((.124+a)*s,.331+a,-.572+a,.042)],ANTLER,HEAD,Color("543d2e"),TEA,count,2,1)

func _whiskers(s:float)->void:
	_tube([Vector4(.065*s,.127,-.943,.008),Vector4(.183*s,.124,-.914,.007),
		Vector4(.257*s,.068,-.863,.006),Vector4(.323*s,-.091,-.747,.005),
		Vector4(.41*s,-.139,-.612,.004),Vector4(.483*s,-.083,-.433,.0035),
		Vector4(.499*s,.018,-.191,.003),Vector4(.467*s,-.023,.003,.002),
		Vector4(.438*s,-.168,.198,.0007)],BARBEL,HEAD,Color("b2965e"),BONE,8,6)
	_tube([Vector4(.066*s,.127,-.941,.008),Vector4(.162*s,.098,-.916,.006),
		Vector4(.221*s,.05,-.855,.005),Vector4(.253*s,-.123,-.764,.004),
		Vector4(.244*s,-.181,-.626,.003),Vector4(.253*s,-.159,-.49,.001)],
		BARBEL,HEAD,TEA,BONE,6,4)
	for i in (12 if _hi else 6):
		var t:=float(i)/12.
		var p:=_chin(Vector3((.022+.04*_noise())*s,.024,-.94+.096*t))
		var dir:=Vector3(.123*s*(.67+.54*_noise()),-.172-.187*_noise(),.227+.145*_noise())
		_lock(p,dir,.012+.005*_noise(),HEAD,.117)

func _lock(p:Vector3,dir:Vector3,r:float,hinge:float,frost:float)->void:
	var bend:=Vector3(.045*_noise(),.057*_noise(),.012*_noise())
	var root:=CROW.lerp(COBALT,.27+.26*_noise())
	r*=.814
	var tip:=Color("143b4e").lerp(LICHEN,frost*.89+.163*_noise())
	var path:=[_node(p,r*.6),_node(p+dir*.24+bend*.38,r),
		_node(p+dir*.51-bend*.58,r*.71),_node(p+dir*.82+bend*.45,r*.28),
		_node(p+dir+.021*Y*_noise(),.0007)]
	_tube(path,LOCK,hinge,root,tip,5,3 if _hi else 2,2,.72)
	if _hi and r>.012:
		var drift:=Vector3(.04*sin(p.y*151.),.041*cos(dir.z*110.),.049*sin(p.x*118.))
		_tube([path[1],_node(p+dir*.39-bend*.28,r*.254),_node(p+dir*.60+drift,r*.186),
			_node(p+dir*.91+drift*.77-bend*.62,.0005)],LOCK,hinge,root,tip,4,3,1,.64)

func _crest()->void:
	# Vary thorn rake and height in groups rather than spacing them in
	# an exact comb. Roots are buried just beneath the dorsal shield.
	var z:=.105
	while z<4.56:
		var h:=_radius(z)
		var root:=_skin(z,0.,-.14*h)
		var tip:=root+Vector3(.093*_noise(),.87+.24*_noise(),1.33+.311*_noise())*h
		_tube([_node(root,.39*h),_node(root+Vector3(.0,.37,.37)*h,.26*h),
			_node(root.lerp(tip,.71)+.094*h*Y,.118*h),_node(tip,.001)],FANG,z,
			TEA,Color("e2c697"),8 if _hi else 6,2,2,.44)
		z+=.048+h*(.402+.096*_noise())
	for i in (52 if _hi else 28):
		var theta:=_noise()*2.43
		var a:=-.395+.27*_noise()
		var p:=_skin(a,theta,-.02)
		var r:=.023+.01*_noise()
		var dir:=Vector3(sin(theta)*.179,.129*cos(theta)+.097+.058*_noise(),.597+.306*_noise())
		_lock(p,dir,r,maxf(HEAD,a),.124+.128*_noise())
	for i in (23 if _hi else 14):
		var a:=4.341+.211*_noise()
		var theta:=PI*_noise()
		var p:=_skin(a,theta,-.014)
		var dir:=Vector3(sin(theta)*(.102+.067*_noise()),.056+.187*cos(theta),.568+.168*_noise())
		_lock(p,dir,.027+.012*_noise(),a,.169)

func _limb(s:float,rear:bool)->void:
	var z:=HIP if rear else .0
	var reach:=Vector3(.395*s,-.228,z+(.156 if rear else -.167)+.114*s)
	var elbow:=Vector3(.243*s,-.134,z+(.182 if rear else .159)+.06*s)
	var palm:=reach+Vector3(.055*s,-.109,.154 if rear else -.092)
	var upper:=Vector3(.151*s,-.039,z-.059)
	var sides:=12 if _hi else 8
	_tube([Vector4(.076*s,.014,z,.073),_node(upper,.091 if rear else .072),
		_node(upper.lerp(elbow,.56),.082 if rear else .069),_node(elbow,.052),
		_node(elbow.lerp(reach,.41)+Y*.031,.05),_node(reach,.031),
		_node(reach.lerp(palm,.67),.032),_node(palm,.051),
		_node(palm-Y*.017,.037)],PAW,z,DEEP,SEA,sides,3)
	# Three knuckled fingers plus an opposable hooked dewclaw.
	for j in 4:
		var thumb:=j==3
		var spread:=(j-1.)*.057
		var end:=Vector3(s*spread,-.104+.024*absf(j-1.),.115 if rear else -.116)
		if thumb:end=Vector3(-s*.077,-.068,-.04 if rear else .062)
		var a:=palm+end*.32
		var b:=palm+end*.7+Y*.017
		var toe:=palm+end
		_tube([_node(palm,.026),_node(a,.02),_node(b,.023),_node(b.lerp(toe,.59),.014),
			_node(toe,.021)],PAW,z,SEA,CROW,sides-2,2)
		var tangent:=Vector3(end.x,.0,end.z).normalized()
		_tube([_node(toe,.016),_node(toe+tangent*.029-Y*.021,.014),
			_node(toe+tangent*.026-Y*.055,.01),_node(toe-tangent*.003-Y*.073,.005),
			_node(toe-tangent*.027-Y*.073,.00075)],FANG,z,TEA,BONE,sides-2,2)
	for j in (7 if _hi else 4):
		var p:=elbow+Vector3(.033*s*_noise(),.025*_noise(),.023*_noise())
		_lock(p,Vector3(.056*s*_noise(),-.084+.053*_noise(),.179+.113*_noise()),.016,z,.15)
