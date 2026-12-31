extends RefCounted
## The ferry and moving boat share one batched set of fittings. The rider
## stands at local Z 1.93. Keep the catch forward of the lantern bench.
const Forge = preload("res://scripts/relay_forge.gd")
const Goods = preload("street_wares.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const HEMP := Color("977a50")
const TAR := Color("513e2e")
const CANE := Color("b49566")
# The pin is seated on the starboard rail at hull station -3.2. All points
# of the sweep share this axis, including the parked ferry and the water hit.
const PIVOT := Vector3(.704,.93,-3.2)
const SHAFT := Vector3(.7,-.485,-.355)
const HANDLE := PIVOT-SHAFT
const TIP := PIVOT+SHAFT*2.46
const BLADE_START := .73

static func finish(f: Forge) -> ArrayMesh:
	var mesh := f.mesh()
	var mat := ShaderMaterial.new()
	preload("street_photo.gd").configure(mat,true)
	mesh.surface_set_material(0,mat)
	return mesh

static func lash(f: Forge,center: Vector3,axis: Vector3,r: float,size: float,count: int) -> void:
	f.paint(HEMP,.84,0.,0.,19)
	for i in count:
		f.ring(center+axis*(i-(count-1)*.5)*size*1.92,axis,r,size,10,4)

static func _socket(f: Forge) -> void:
	var bed := Vector3(.678,.714,-3.2)
	var seat := Basis(Y,.423)
	var bronze := Color("ac7840")
	var axis := SHAFT.normalized()
	# The plank bears directly on the rubbing strake, with two through bolts.
	f.paint(TAR,.72,0.,0.,1)
	f.bevel(bed,Vector3(.222,.078,.49),seat,.014)
	f.paint(bronze,.39,.7)
	f.bevel(bed+Y*.046,Vector3(.17,.027,.355),seat,.009)
	for s: float in [-1.,1.]:
		var bolt := bed+seat.z*s*.13
		f.rod(bolt+Y*.057,bolt+Y*.075,.024,.018,6)
	f.rod(PIVOT-Y*.17,PIVOT-Y*.14,.075,.052,16)
	f.rod(PIVOT-Y*.14,PIVOT-Y*.059,.037,.027,12)
	f.ring(PIVOT-Y*.127,Y,.039,.008,16,5)
	# An open bore clears the leather sleeve even at the extremes of yaw.
	var foot := (Vector3.DOWN+axis.y*axis).normalized()*.078
	f.rod(PIVOT-Y*.092,PIVOT+foot,.028,.027,12)
	f.ring(PIVOT,axis,.076,.018,24,8)

static func sweep(f: Forge,handle: Vector3,tip: Vector3) -> void:
	var d := (tip-handle).normalized()
	var q := d.cross(Y).normalized()
	var b := Basis(q,d.cross(q),d)
	var blade := handle.lerp(tip,BLADE_START)
	f.paint(Color("876141"),.68,0.,0.,19)
	f.rod(handle,blade+d*.32,.042,.032,10)
	f.paint(TAR,.8,0.,0.,19)
	f.rod(handle,handle+d*.45,.048,.048,10)
	lash(f,handle+d*.041,d,.049,.008,3)
	lash(f,handle+d*.415,d,.049,.008,3)
	var pin := handle+SHAFT
	f.paint(Color("4d2b1b"),.61,0.,0.,19)
	f.rod(pin-d*.169,pin+d*.136,.046,.046,14)
	lash(f,pin+d*.123,d,.047,.006,2)
	f.paint(Color("92603a"),.62,0.,0.,19)
	f.rod(pin-d*.116,pin-d*.087,.073,.073,16)
	f.ring(pin-d*.105,d,.07,.007,16,5)
	lash(f,blade-d*.068,d,.036,.009,5)
	f.paint(Color("795039"),.62,0.,0.,19)
	f.bevel((tip+blade)*.5,Vector3(.19,.042,tip.distance_to(blade)),b,.015)
	f.paint(TAR,.49,0.,0.,19)
	f.bevel(tip-d*.064,Vector3(.196,.047,.094),b,.011)

static func deck(moving: bool) -> ArrayMesh:
	var f := Forge.new()
	f.at = Transform3D(Basis(Y,-.38).scaled(Vector3.ONE*.55),Vector3(.244,.672,3.025))
	Goods.basket(f,Vector3.ZERO)
	f.at = Transform3D(Basis(Y,.27).scaled(Vector3.ONE*.494),Vector3(-.337,.672,3.042))
	Goods.hawser(f,Vector3.ZERO)
	f.at = Transform3D.IDENTITY
	for s in [-1.,1.]:
		# Straps over the oiled rain hoods, belayed to each gunwale.
		var z: float = -.27+s*1.43
		var prev := Vector3(1.131,.503,z)
		f.paint(HEMP,.81,0.,0.,19)
		for i in range(1,25):
			var a := i*PI/24.
			var q := Vector3(1.119*cos(a),.506+1.475*sin(a),z)
			f.rod(prev,q,.017,.017,6,false)
			prev = q
		for side in [-1.,1.]:
			var p := Vector3(1.066*side,.548,z)
			lash(f,p,Z,.076,.01,3)
			f.rod(p+X*.07*side,p+Vector3(.116*side,-.078,.112*s),.013,.009,5)
		# A tied reed fender rides just above the waterline.
		var at := Vector3(1.327*s,.265,-.24)
		f.paint(Color("846341"),.88,0.,0.,14)
		f.turned(at,[Vector2(0,-.423),Vector2(.095,-.349),Vector2(.139,-.21),
			Vector2(.139,.21),Vector2(.095,.349),Vector2(0,.423)],12,Basis(X,PI*.5))
		for end in [-1.,1.]:
			var centre: Vector3 = at+Z*.226*end
			lash(f,centre,Z,.135,.015,2)
			f.rod(centre+Y*.135,centre+Vector3(-.144*s,.252,.056*end),.018,.016,6)
			var point := Vector3(1.19*s,.47,centre.z+.056*end)
			lash(f,point,Z,.064,.011,2)
		var pole := Vector3(.67*s,1.829,2.42*s)
		lash(f,pole,Y,.052,.008,4)
		# Slim vertical bamboo ribs and hoops under the paper lantern.
		var lamp: Vector3 = pole-X*.45*s-Y*.589
		f.paint(TAR,.64,0.,0.,19)
		for i in 12:
			var dir := X.rotated(Y,TAU*i/12.)
			var crown := lamp+dir*.207+Y*.207
			f.rod(lamp+dir*.196+Y*.102,crown,.004,.004,4,false)
			f.rod(crown,lamp+dir*.196+Y*.308,.004,.004,4,false)
		for h in [.102,.308]:
			f.ring(lamp+Y*h,Y,.195,.006,12,4)
		# Thread the cane ribs down to the rail, offset from the lashings
		# holding the two straps. Keep both sides clear of the seating.
		for seat in [-1.,1.]:
			for near_z in [.629,1.612]:
				var heel := Vector3(1.069*seat,.575,-.27+s*near_z)
				lash(f,heel,Y,.063,.007,4)
				f.paint(Color("504234"),.57,.48)
				f.rod(heel-X*seat*.054,heel+X*seat*.079,.019,.014,7)
			for peg in [1.58,2.46]:
				var p := Vector3(.773*seat,.514,s*peg)
				f.paint(CANE.darkened(.36),.72,0.,0.,1)
				f.rod(p-Y*.009,p+Y*.005,.021,.019,8)
	_socket(f)
	if not moving:
		sweep(f,HANDLE,TIP)
	return finish(f)
