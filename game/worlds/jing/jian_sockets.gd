extends RefCounted
## Two courses of ashlar, a cast shoe and four separate keys clamping each
## blade. Dimensions are in tenths of the corresponding monument's height.
const Forge=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BRONZE:=1
const GRANITE:=10
const IRON:=Color("45494b")
const RIM:=Color("bb935a")
const HIGH:=Color("e0bf79")
const SITES:=[
	[Vector3(-90,22.3,-7),5.2,.17], [Vector3(92,4.3,-27),4.6,-.32],
	[Vector3(-20,31,-91),6.3,0.],
	[Vector3(-10.7,-15,115),1.2,.22], [Vector3(10.7,-15,115),1.2,-.22],
	[Vector3(-15,0,28),1.8,.26], [Vector3(15,0,28),1.8,-.26]
]

static func mount(site:Node3D,steel:ShaderMaterial,fine:bool)->void:
	var body:=StaticBody3D.new()
	body.name="SwordFoundations"
	site.add_child(body)
	var spots:Array[Transform3D]=[]
	for entry in SITES:
		var base:=Transform3D(Basis(Y,entry[2]),entry[0])
		var scale_factor:float=entry[1]
		spots.append(base.scaled_local(Vector3.ONE*scale_factor))
		# Avoid a square collision box across the clipped corners. Bake the
		# scale into the convex shell so physics only sees rigid transforms.
		var shell:=PackedVector3Array()
		for i in 8:
			var axis:=Basis(Y,i*PI/4.).z
			var corner:=Basis(Y,i*PI/4.+PI/8.).z
			for q:Vector3 in [corner*.99-Y*.15,corner*.99+Y*.129,axis*.834+Y*.339,corner*.596+Y*.445]:
				shell.append(q*scale_factor)
		for x:float in [-.442,.442]:
			for z:float in [-.197,.197]:
				shell.append(Vector3(x,.635,z)*scale_factor)
		var shape:=ConvexPolygonShape3D.new()
		shape.margin=.005
		shape.points=shell
		var solid:=CollisionShape3D.new()
		solid.shape=shape
		solid.transform=base
		body.add_child(solid)
	var f:=Forge.new()
	_foot(f,fine)
	_lock(f,fine)
	Forge.many(site,"JianSockets",f.mesh(),steel,spots,[],0.,true)

static func _foot(f:Forge,fine:bool)->void:
	# The lower sill starts below the shelf, including the two outer peaks
	# where the sword origin stands 30 cm above the paving.
	f.paint(Color("30383b"),.87,0.,0.,GRANITE)
	f.rod(Y*.14,Y*.35,.783,.778,8)
	for i in 8:
		f.at=Transform3D(Basis(Y,i*PI/4.),Vector3.ZERO)
		var wear:=sin(9.7*i+.4)
		f.paint(Color("636665").lightened(.047*wear),.84,0.,0.,GRANITE)
		_course(f,[Vector2(.989,-.15),Vector2(.989,.129+.006*wear),
			Vector2(.954+.007*wear,.165),Vector2(.742,.165)])
		if fine:
			# Paired meander carved proud of the stone face.
			f.paint(Color("74756d"),.85,0.,0.,GRANITE)
			_fret(f,.918,.068,.86)
		# Stagger the joints by half a block. The bronze corner straps
		# bridge the seams, while the iron shoe seats over the crown.
		f.at=Transform3D(Basis(Y,i*PI/4.+PI/8.),Vector3.ZERO)
		f.paint(Color("595e5f").darkened(.061*wear),.85,0.,0.,GRANITE)
		_course(f,[Vector2(.818,.136),Vector2(.818,.174),
			Vector2(.839,.193),Vector2(.839,.336),Vector2(.811,.366+.004*wear),
			Vector2(.552,.366)])
		if fine:
			f.paint(Color("ac8953"),.54,.68,0.,BRONZE)
			_fret(f,.780,.278,.73)
		f.at=Transform3D(Basis(Y,i*PI/4.),Vector3.ZERO)
		f.paint(IRON,.53,.72,0.,BRONZE)
		f.bevel(Vector3(0,.292,.808),Vector3(.117,.151,.069),Basis.IDENTITY,.011)
		f.paint(RIM,.47,.75,0.,BRONZE)
		f.bevel(Vector3(0,.368,.766),Vector3(.114,.031,.143),Basis.IDENTITY,.006)
		if fine:
			f.rod(Vector3(0,.285,.840),Vector3(0,.285,.859),.032,.023,8)
			f.paint(HIGH,.41,.8,0.,BRONZE)
			f.rod(Vector3(0,.285,.858),Vector3(0,.285,.862),.015,.012,6)
		f.paint(IRON,.52,.71,0.,BRONZE)
		_course(f,[Vector2(.649,.353),Vector2(.649,.388),Vector2(.607,.405)])
		f.paint(RIM,.43,.8,0.,BRONZE)
		_course(f,[Vector2(.607,.405),Vector2(.611,.417),Vector2(.595,.423)])
		f.paint(Color("353b3c"),.61,.72,0.,BRONZE)
		_course(f,[Vector2(.595,.423),Vector2(.57,.451),Vector2(.014,.451)])

# One side of an octagon. Flat normals preserve the dressed facets, and UV2
# gives the stone shader the real distances to the edges of each block.
static func _course(f:Forge,profile:Array)->void:
	var axis:=Basis(Y,PI/8.).z
	for j in profile.size()-1:
		var a:Vector3=axis*profile[j].x+Y*profile[j].y
		var b:Vector3=axis*profile[j+1].x+Y*profile[j+1].y
		var u:=Vector3(-1,1,1)
		_face(f,a*u,a,b,b*u)

static func _face(f:Forge,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	var n:=(c-a).cross(d-b).normalized()
	var k:=f._pos.size()
	var half_size:=Vector2((a.distance_to(b)+d.distance_to(c))*.25,((a+b)-(c+d)).length()*.25)
	f._v(a,n,-half_size,half_size)
	f._v(b,n,Vector2(1,-1)*half_size,half_size)
	f._v(c,n,half_size,half_size)
	f._v(d,n,Vector2(-1,1)*half_size,half_size)
	f._idx.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+2]))

# A shallow chased line with mitred corners and two differently lit flanks.
static func _fret(f:Forge,z:float,y:float,s:float)->void:
	var path:=[Vector2(0,.061),Vector2(.067,-.028),Vector2(.124,.037),
		Vector2(.259,.037),Vector2(.259,-.041),Vector2(.181,-.041),
		Vector2(.181,-.003),Vector2(.221,-.003)]
	for side:float in [-1.,1.]:
		var prev:=Vector3.ZERO
		var tangent:=Vector3.ZERO
		for j in path.size():
			var p:Vector3=Vector3(path[j].x*side*s,y+path[j].y*s,z)
			var delta:Vector2=path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)]
			var offset:=Vector3(-delta.y,delta.x*side,0.).normalized()*.014*s
			if j>0:
				var depth:=Z*.012
				_face(f,prev-tangent-depth,p-offset-depth,p,prev)
				_face(f,prev,p,p+offset-depth,prev+tangent-depth)
			prev=p
			tangent=offset

static func _lock(f:Forge,fine:bool)->void:
	for side:float in [-1.,1.]:
		f.at=Transform3D(Basis(Y,PI if side<0. else 0.),Vector3.ZERO)
		# Short keys bed against the narrow blade edges. Broad keys are
		# wedged from above and cinched by the two retaining bands.
		f.paint(Color("655846"),.55,.71,0.,BRONZE)
		f.bevel(Vector3(.408,.518,0),Vector3(.14,.158,.323),Basis.IDENTITY,.027)
		f.paint(IRON,.47,.78,0.,BRONZE)
		f.bevel(Vector3(0,.528,.201),Vector3(.699,.185,.202),Basis.IDENTITY,.032)
		f.paint(RIM,.43,.78,0.,BRONZE)
		f.bevel(Vector3(0,.618,.173),Vector3(.69,.033,.137),Basis.IDENTITY,.006)
		for dx:float in [-.242,.242]:
			f.paint(Color("766044"),.44,.75,0.,BRONZE)
			f.bevel(Vector3(dx,.54,.303),Vector3(.079,.173,.049),Basis.IDENTITY,.01)
			f.bevel(Vector3(dx,.633,.212),Vector3(.08,.033,.218),Basis.IDENTITY,.006)
			if fine:
				f.paint(HIGH,.41,.8,0.,BRONZE)
				f.rod(Vector3(dx,.554,.325),Vector3(dx,.554,.345),.024,.015,8)
		if fine:
			f.paint(HIGH,.47,.76,0.,BRONZE)
			_fret(f,.309,.539,.69)
