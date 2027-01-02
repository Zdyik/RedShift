extends RefCounted
## A complete precinct fits the existing block opposite the station. The
## processional axis points north to the passenger hall. All heights are
## relative to the city's surveyed street, including the high observatory.
const Batch=preload("batch.gd")
const Stone=preload("minster_carvings.gd")
const Lights=preload("minster_lights.gd")
const Rails=preload("road_iron.gd")
const Vigil=preload("minster_vigil.gd")
const Gate=preload("minster_gate.gd")
const Roof=preload("roof_works.gd")
const Gothic=preload("gothic_fronts.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const FRONT:=Basis(-X,Y,-Z)
const BOTH:=[-1.,1.]
const COPING:=Color("9b9280")
const COURSE:=Color("675f59")
const IRON:=Color("393434")
const LEAD:=Color("475752")
const GOLD:=Color("b7894b")
const INK:=Color("272725")
const QUARRY:=[Color("817870"),Color("695852"),Color("838371"),Color("737381"),Color("776f65")]
const TOWERS:=[Vector2(1.,1.),Vector2(.74,.91),Vector2(.81,.81),Vector2(1.24,1.24),Vector2(1.,.72)]
var b:Batch
var city:int
var lod:int
var stone:Color
var suffix:String

func _stock() -> void:
	Gothic._material(b)
	Roof.install(b,b.palette.facade)
	if b.palette.meshes.has("bellhouse"+suffix): return
	var bird:="corbel_bird"+str(lod)
	if lod<2 and not b.palette.meshes.has(bird): b.palette.meshes[bird]=Gothic._raven(lod==0)
	if not b.palette.has("abbey"):
		b.palette.abbey=b.palette.masonry.duplicate()
		b.palette.abbey.set_shader_parameter("minster",true)
	b.palette.meshes["bellhouse"+suffix]=Stone.new().belfry(lod)
	b.palette.meshes["shoulder"+suffix]=Stone.new().shoulder(lod)
	b.palette.meshes["spire"+suffix]=Stone.new().steeple(lod)
	b.palette.meshes["crocket"+suffix]=Stone.new().needle(lod)
	b.palette.meshes["flyer"+suffix]=Stone.new().flyer(lod)
	if not b.palette.meshes.has("tympanum"): b.palette.meshes.tympanum=Stone.new().gable()

func _ash(p:Vector3,sz:Vector3,col:Color,face:=Basis.IDENTITY) -> void:
	b.part("formed" if lod==0 else "box",p,sz,Color(col,p.y),"abbey",face)

func _pier(p:Vector3,w:float,h:float,d:float,col:Color) -> void:
	_ash(p+Y*h*.5,Vector3(w,h,d),col)
	b.solid(p+Y*h*.5,Vector3(w,h,d))

func _pinnacle(p:Vector3,s:float) -> void:
	b.part("crocket"+suffix,p,Vector3.ONE*s,Color.WHITE,"coped")

func _slope(a:Vector3,c:Vector3,depth:float) -> void:
	var up:=a.direction_to(c)
	var across:=up.cross(Y).normalized()
	var face:=Basis(across,up,across.cross(up))
	b.part("box",(a+c)*.5-face.z*.109,Vector3(depth,a.distance_to(c),.22),IRON,"slate",face)
	if lod<2: Roof.pans(b,a,c,depth,city+4)

func _gable(p:Vector3,face:Basis,half:float,rise:float,windows:bool) -> void:
	var apex:=p+Y*rise
	b.part("tympanum",p,Vector3(half*2.,rise,1.),Color.WHITE,"coped",face)
	_ash(p+face.z*.061,Vector3(half*2.+.67,.41,.57),COPING,face)
	for s:float in BOTH:
		var foot:=p+face.x*half*s
		var rake:=foot.direction_to(apex)
		var normal:=rake.cross(face.z)*s
		var trim:=Basis(normal*s,rake,face.z)
		_ash((foot+apex)*.5,Vector3(.57,foot.distance_to(apex)+.19,.88),stone,trim)
		if lod<2:
			b.rod(foot+face.z*.465,apex+face.z*.465,.121,COPING,"stone")
			b.rod(foot+normal*.252+face.z*.36,apex+normal*.252+face.z*.36,.135,LEAD,"iron")
			for j in 9:
				var bud:=foot.lerp(apex,(float(j)+.67)/9.)
				b.part("shaft",bud+normal*.373,Vector3(.251,.488,.251),COPING,"stone",Basis(-rake,normal*s,face.z))
				if lod==0: b.part("stud",bud+normal*.55+Y*.142,Vector3(.286,.426,.291),stone,"stone")
	if windows:
		for j in range(-2,3):
			var w:=half*.217
			var h:=rise*(.77-.154*absi(j))
			Lights.lancet(b,p+face.x*j*half*.249+Y*.55,face,w,h,lod)
	if lod<3:_pinnacle(apex-Y*.29,.68)

# Compound shafts pass the sill, throw a shadow down the stone and take
# the thrust of each arch. The lead weatherings widen towards the base.
func _buttress(foot:Vector3,face:Basis,h:float,scale:float=1.) -> void:
	var out:=face.z
	var w:=1.39*scale
	var length:=1.62*scale
	_ash(foot+Y*h*.5,Vector3(w,h,length),stone,face)
	b.solid_basis(foot+Y*h*.5,Vector3(w,h,length),face)
	for a:float in [.058,.435,.838,.987]:
		var at:=foot+Y*h*a
		_ash(at,Vector3(w+.36,.387,length+.365),COURSE,face)
		if lod<=1:
			_ash(at+Y*.206,Vector3(w+.42,.127,length+.43),COPING,face)
			_ash(at+Y*.32+out*(length*.5+.048),Vector3(w+.27,.114,.376),LEAD,face*Basis(X,.36))
	if lod<2:
		for s:float in BOTH:
			var axis:=foot+out*(length*.5-.011)+face.x*s*(w*.5-.076)
			b.part("shaft",axis+Y*h*.493,Vector3(.319,h*.973,.319),COPING,"stone")
			if lod==0:
				for a:float in [.08,.428,.83]:
					b.part("turned",axis+Y*h*a,Vector3(.49,.27,.49),stone,"stone")
		var up:=h*.27
		Lights.lancet(b,foot+out*(length*.5+.009)+Y*h*.524,face,w*.564,up,mini(2,lod+1))
		if scale>.7:
			var beak:=foot+out*length*.5+Y*(h*.838-.39)
			b.part("corbel_bird"+str(lod),beak,Vector3.ONE*scale,Color.WHITE,"coped",face)
	_pinnacle(foot+Y*(h-.04),scale*1.12)

func _tower(s:float) -> void:
	var centre:=Vector3(s*14.38,0.,-14.44)
	var wall:=36.86
	var width:=9.16
	var variation:float=TOWERS[city].x if s<0. else TOWERS[city].y
	_pier(centre,width,wall,width,stone)
	for h:float in [.93,2.04,14.33,15.27,26.7,27.94,36.44]:
		_ash(centre+Y*h,Vector3(width+.57,.41,width+.57),stone)
		if lod<2:
			_ash(centre+Y*(h+.242),Vector3(width+.79,.101,width+.79),COPING)
			_ash(centre+Y*(h-.239),Vector3(width+.21,.135,width+.21),COURSE)
	for turn in [FRONT,Basis(Z*-s,Y,X*s),Basis.IDENTITY]:
		var edge:Vector3=centre+turn.z*(width*.5)
		if turn==FRONT:Vigil.gallery(b,edge+Y*11.353,FRONT,lod,6.98,6)
		for side:float in BOTH:
			var bottom:Vector3=edge+turn.x*(1.674*side)
			Lights.lancet(b,bottom+Y*16.,turn,2.94,10.16,lod)
			Lights.lancet(b,bottom+Y*28.67,turn,2.81,7.39,lod)
			if turn!=Basis.IDENTITY:
				Lights.lancet(b,bottom+Y*3.46,turn,2.91,7.81 if turn==FRONT else 9.83,lod)
			if lod==0 and turn!=FRONT:
				b.part("shaft",bottom+Y*14.57+turn.z*.22,Vector3(.39,1.39,.39),COPING,"stone")
	for dx:float in BOTH:
		for dz:float in BOTH:
			var q:=centre+Vector3(dx*4.258,0,dz*4.258)
			_buttress(q,FRONT if dz<0. else Basis.IDENTITY,wall+.64,.93)
			_pinnacle(q+Y*48.49,1.54 if city!=1 else 1.17)
			if lod<2:
				for v in [Vector3(dx,0,0),Vector3(0,0,dz)]:
					b.part("shaft",q+Y*42.56+v*.62,Vector3(.349,11.18,.349),COPING,"stone")
	# Corner piers project in the diagonal only on the free corners.
	# The inner pair at the porch has its own vertical entrance shafts.
	for side:float in BOTH:
		var out:=Vector3(s,0.,side).normalized()
		var foot:=centre+out*6.167
		var frame:=Basis(Y.cross(out),Y,out)
		b.part("shoulder"+suffix,foot,Vector3.ONE,Color.WHITE,"coped",frame)
		b.solid_basis(foot+Y*1.72+out*.824,Vector3(2.43,3.44,2.38),frame)
		_pinnacle(foot+out*.46+Y*43.19,.966)
		if lod<2:
			var dog:=foot+out*1.45+Y*14.061
			b.part("corbel_bird"+str(lod),dog,Vector3.ONE*1.16,Color.WHITE,"coped",frame)
	var belfry:=centre+Y*wall
	b.part("bellhouse"+suffix,belfry,Vector3.ONE,Color.WHITE,"coped")
	var top:=belfry+Y*11.64
	var alternate:=(city==1 and s<0.) or city==2 or (city==4 and s>0.)
	if alternate:
		var key:="crown_"+str(city)+suffix
		if not b.palette.meshes.has(key):b.palette.meshes[key]=Stone.new().crown(city,lod)
		b.part(key,top,Vector3.ONE,Color.WHITE,"coped")
	else:
		b.part("spire"+suffix,top,Vector3(1.,variation,1.),Color.WHITE,"coped")
	if city==3:
		var key:="armillary"+suffix
		if not b.palette.meshes.has(key):b.palette.meshes[key]=Stone.new().armillary(lod)
		b.part(key,top+Y*30.55,Vector3.ONE,Color.WHITE,"coped")
	if lod<2:
		for j in 4:
			var out:=Z.rotated(Y,j*PI*.5)
			var at:=belfry+Y*11.86+out*4.646
			Roof.crest(b,at,out.cross(Y),7.47,city+j)

func _porch() -> void:
	var face:=Vector3(0,0,-19.)
	if lod==0:
		# The central portal retains its stone archivolts and transom.
		# Only the leaves and the 5.4 m clear span move.
		for s:float in BOTH:
			_pier(Vector3(s*6.31,0,-18.42),7.22,30.94,1.16,stone)
			b.solid(Vector3(s*6.31,4.,-19.26),7.22*X+Y*8.+Z*.52)
		_pier(Vector3(0,6.61,-18.42),5.4,24.33,1.16,stone)
		# Stop the weathered substrate below the dry inset floor. The
		# walking plane stays flush with the outside landing.
		_ash(Vector3(0,.924,-18.36),Vector3(5.4,1.848,1.28),COURSE)
		b.solid(Vector3(0,.96,-18.36),Vector3(5.4,1.92,1.28))
	else:
		_pier(face+Z*3.38,19.84,30.94,6.76,stone)
		b.solid(face+Vector3(0.,5.,-.234),Vector3(19.7,10.,.5))
	for h:float in [1.36,14.33,30.827]:
		_ash(face+Y*h,Vector3(19.86,.298,.83),COPING)
		if lod<2:
			_ash(face+Y*(h-.324),Vector3(19.83,.258,.576),COURSE)
			_ash(face+Y*(h+.208),Vector3(19.89,.104,.974),LEAD)
	_gable(face+Y*30.94,FRONT,9.78,12.24,true)
	Lights.rose(b,face+Y*21.9,FRONT,14.07,lod)
	Lights.portal(b,face+Y*1.92,FRONT,10.14,12.,lod,lod==0)
	for s:float in BOTH:
		Lights.portal(b,face+Vector3(s*7.52,1.92,0.),FRONT,4.51,9.36,lod)
		for a:float in [5.14,9.86]:
			var jamb:=face+Vector3(a*s,0,-.52)
			_buttress(jamb,FRONT,13.75 if a<7. else 31.37,.583 if a<7. else .945)
		if lod<2:
			Vigil.place_stone(b,face+Vector3(s*5.14,3.554,-1.497),FRONT,lod,s)
			Vigil.gallery(b,face+Vector3(s*6.272,11.353,0.),FRONT,lod,5.914,5)
			_ash(face+Vector3(s*5.14,2.583,-1.183),Vector3(1.083,1.327,.911),stone)
			_ash(face+Vector3(s*5.14,3.152,-1.273),Vector3(1.218,.159,1.048),COPING)
			b.solid(face+Vector3(s*5.14,3.41,-1.204),Vector3(1.11,2.98,1.139))
			for j in 4:
				var niche:=face+Vector3(s*8.545,14.98+j*3.5,-.035)
				Lights.lancet(b,niche,FRONT,1.12,3.25,mini(lod+1,2))
	# The visible steps have one continuous inclined collision surface.
	# Keep the upper landing wide enough to walk the three doorways.
	_ash(Vector3(0,1.008,-20.72),Vector3(21.,1.824,3.48),COURSE)
	b.solid(Vector3(0,1.008,-20.72),Vector3(21.,1.824,3.48))
	if lod==0:
		b.footprint(Vector3(0,.12,-26.8675),21.58,1.23,.74,0.,0.,Vector2(20.86,.4))
	for i in 12:
		var top:=.12+(i+1)*.15
		var run:=-27.06+(i+.5)*.385
		_ash(Vector3(0.,top-.095,run),Vector3(20.86,.19,.4),COPING if i%4==0 else stone)
		if lod==0:
			_ash(Vector3(0.,top-.029,run-.185),Vector3(20.83,.062,.082),COURSE)
	var rise:=Vector3(0.,1.8,4.62)
	var pitch:=Basis(X,-atan2(rise.y,rise.z))
	b.solid_basis(Vector3(0,.12,-27.06)+rise*.5-pitch.y*.119,Vector3(20.88,.246,rise.length()),pitch)
	for s:float in BOTH:
		_ash(Vector3(s*10.376,1.23,-24.78),Vector3(.57,.76,5.056),stone,pitch)
		b.solid_basis(Vector3(s*10.376,1.23,-24.78),Vector3(.57,.76,5.056),pitch)
		for j in 2:
			var p:=Vector3(s*10.39,.12,-27.+j*4.53)
			_pier(p,.859,1.04+j*1.81,.859,COURSE)
			if lod==0 and j==0:
				# Bring the stair newel to grade on a double bed. The
				# first lip sits below a tread and clears the ramp.
				_ash(p+Y*.047,Vector3(.983,.128,.983),COURSE)
				_ash(p+Y*.188,Vector3(.928,.156,.928),stone)
				_ash(p+Y*.284,Vector3(.953,.048,.953),COPING)
				b.footprint(p,1.69,1.69,.79,.025,0.,Vector2.ONE*.983)
			_ash(p+Y*(1.03+j*1.81),Vector3(.98,.185,.98),COPING)
			if lod<2:b.part("sphere",p+Y*(1.39+j*1.81),Vector3.ONE*.534,stone,"stone")

# A continuous walkable cross, measured from the existing landing.
# Keep the street mesh underneath the floor, also under the aisles.
func _shell()->void:
	var roofs:Array[AABB]=[]
	for volume:AABB in [AABB(Vector3(-9.82,0,-17.84),Vector3(19.64,27.6,8.04)),
			AABB(Vector3(-13.64,0,-10.24),Vector3(27.28,11.34,31.96)),
			AABB(Vector3(-20.34,0,-.56),Vector3(40.68,11.34,12.98))]:
		var m:=volume.get_center()
		b.solid(Vector3(m.x,.95,m.z),Vector3(volume.size.x,1.94,volume.size.z))
		roofs.append(volume)
	roofs.push_front(AABB(Vector3(-7.64,0,-19.),Vector3(15.28,29.31,40.65)))
	b.root.set_meta(&"room_cover",roofs)
	_pier(Vector3(0,0,21.12),27.28,12.,1.2,stone)
	_pier(Vector3(0,12.,21.093),15.28,17.31,1.145,stone)
	_ash(Vector3(0,28.48,1.31),Vector3(15.28,1.66,39.23),stone)
	_ash(Vector3(0,29.39,-15.54),Vector3(19.84,3.1,6.76),stone)
	for s:float in BOTH:
		# Keep the original outline above the public room, including the
		# short length of thick masonry between the two western towers.
		_pier(Vector3(8.34*s,11.34,-15.32),3.16,19.6,6.16,stone)
		_pier(Vector3(s*7.21,11.34,4.64),.86,17.97,33.95,stone)
		_pier(Vector3(s*11.56,0,-9.97),4.16,11.9,.54,stone)
		_pier(Vector3(s*13.31,0,-5.04),.66,11.9,10.4,stone)
		_pier(Vector3(s*13.31,0,16.71),.66,11.9,10.02,stone)
		_ash(Vector3(s*10.1,11.67,5.74),Vector3(7.08,.66,31.96),stone)
		_ash(Vector3(s*8.25,11.62,-13.88),Vector3(3.24,.56,8.1),stone)

func _nave() -> void:
	# Lower aisles at either side leave a clerestory above the lean-to.
	if lod==0:
		_shell()
	else:
		_pier(Vector3(0,0,4.69),15.28,29.31,33.95,stone)
		_pier(Vector3(0,0,5.74),27.28,12.,31.96,stone)
	var crown:=Vector3(0,42.86,1.35)
	for s:float in BOTH:
		var turn:=Basis(-Z*s,Y,X*s)
		_slope(Vector3(s*8.22,29.06,1.35),crown,40.43)
		_slope(Vector3(s*14.17,11.9,5.63),Vector3(7.51*s,16.72,5.63),32.03)
		for y:float in [1.16,11.7,17.23,28.92]:
			var x:=13.62 if y<12. else 7.628
			_ash(Vector3(s*x,y,5.69),Vector3(.91,.437,32.226),COPING)
			if lod<2:
				_ash(Vector3(s*x,y-.34,5.72),Vector3(.56,.236,32.13),COURSE)
				b.rod(Vector3(s*(x+.453),y+.176,-10.36),Vector3(s*(x+.453),y+.176,21.81),.106,LEAD,"iron")
		for z:float in [-6.78,-.736,12.55,18.625]:
			# Two shorter spans are bounded by the crossing returns.
			# Full-width tracery would project into the transept.
			var short:=z==-.736 or z==12.55
			var centre:=(-1.969 if z<0. else 13.747) if short else z
			Lights.lancet(b,Vector3(s*13.64,1.62,centre),turn,2.284 if short else 4.17,9.7,lod)
			Lights.lancet(b,Vector3(s*7.64,17.59,z),turn,4.01,10.87,lod)
		for z:float in [-9.52,-3.71,15.51,21.37]:
			_buttress(Vector3(s*13.61,0,z),turn,12.16,.81)
			_buttress(Vector3(s*18.56,0,z),turn,19.16,1.075)
			for h:float in [5.31,15.87]:
				b.part("flyer"+suffix,Vector3(s*18.58,h,z),Vector3(1.,1.,1.),Color.WHITE,"coped",turn)
			_ash(Vector3(s*7.688,22.9,z),Vector3(.74,12.67,.936),COPING)
			_pinnacle(Vector3(s*7.672,29.13,z),.85)
			if lod==0:
				b.part("turned",Vector3(s*14.299,6.17,z+.67),Vector3(.168,11.88,.168),LEAD,"iron")
				for h:float in [.92,3.72,6.86,10.32]:
					b.part("turned",Vector3(s*14.296,h,z+.67),Vector3(.21,.162,.21),GOLD,"brass")
		# Transept and crossing. The two rose windows can be seen from
		# the adjoining roads between the two rows of flying buttresses.
		var end:=Vector3(s*20.34,0,5.93)
		if lod==0:
			_pier(end-X*s*6.465+Y*11.34,12.93,16.06,12.98,stone)
			_pier(end-X*s*.36,.72,11.34,12.98,stone)
			for side:float in BOTH:
				_pier(end-X*s*3.48+Z*6.13*side,6.96,11.34,.72,stone)
		else:
			_pier(end-X*s*6.465,12.93,27.4,12.98,stone)
		_gable(end+Y*27.4,turn,6.54,10.88,true)
		Lights.rose(b,end+Y*20.41,turn,10.7,lod)
		for h:float in [1.14,14.38,26.975]:
			_ash(end+Y*h,Vector3(.857,.438,13.15),COPING)
		for j in range(-1,2):
			Lights.lancet(b,end+Z*j*3.61+Y*2.17,turn,3.05,11.66,lod)
		for side:float in BOTH:
			var edge:=end+Z*6.256*side
			_buttress(edge,turn,27.75,1.102)
			Lights.lancet(b,Vector3(s*16.363,3.033,end.z+6.49*side),Basis(X*side,Y,Z*side),3.45,9.93,lod)
			Lights.lancet(b,Vector3(s*13.385,16.38,end.z+6.49*side),Basis(X*side,Y,Z*side),4.26,10.63,lod)
			var ridge:=Vector3(s*10.16,38.236,end.z)
			_slope(Vector3(s*10.16,27.36,end.z+6.64*side),ridge,20.26)
		if lod<2:
			Roof.crest(b,end+Y*38.24-X*s*6.4,X,12.7,city)
			Roof.crest(b,crown+Z*s*10.16,Z,19.73,city)
	# The apse leaves a lane between the rear chapels and the perimeter.
	var choir:=Vector3(0,0,21.328)
	_gable(choir+Y*29.29+Z*.35,Basis.IDENTITY,7.97,13.56,true)
	Lights.rose(b,choir+Y*22.35+Z*.337,Basis.IDENTITY,10.71,lod)
	for j in range(-2,3):
		var face:=Basis(Y,j*PI/5.)
		# The old solid wedges extended through the choir and obscured
		# the lower glass. Keep the perimeter face at the same radius.
		var depth:=2.18 if lod==0 else 6.08
		var p:=choir+face.z*(6.18-depth*.5)
		_ash(p+Y*6.66,Vector3(4.04,13.3,depth),stone,face)
		b.solid_basis(p+Y*6.66,Vector3(4.04,13.3,depth),face)
		var end:=choir+face.z*6.18
		Lights.lancet(b,end+Y*2.07,face,3.14,10.25,lod)
		_ash(end+Y*13.215,Vector3(4.19,.435,.58),COPING,face)
	for j in 6:
		var face:=Basis(Y,(float(j)-2.5)*PI/5.)
		_buttress(choir+face.z*6.57,face,13.68,.68)
	if not lod:
		# Only the exposed half of the apse projects past the end wall.
		# A complete cone would cross the inside of the rose window.
		if not b.palette.meshes.has("apse_cap"):
			var cap:=Gothic.Forge.new()
			cap.pivot=Gothic.SLATE
			for j in 24:
				var a:Vector3=X.rotated(Y,-PI*j/24.)
				var c:Vector3=X.rotated(Y,-PI*(j+1)/24.)
				Gothic._tri(cap,a*7.215,c*7.215,Y*6.157,((a+c)*.5+Y*1.172).normalized())
				Gothic._tri(cap,a*7.215,c*7.215,Vector3.ZERO,-Y)
			b.palette.meshes.apse_cap=Gothic.Relief._seal(cap)
		b.part("apse_cap",choir+Y*13.2015,Vector3.ONE,Color.WHITE,"coped")
	else:b.part("cone",choir+Y*16.28,Vector3(14.43,6.157,14.43),LEAD,"slate")
	if city in [2,3,4]:
		var lantern:=Vector3(0.,42.12,5.93)
		b.part("bellhouse"+suffix,lantern-Y*4.09,Vector3(.82,.78,.82),Color.WHITE,"coped")
		b.part("spire"+suffix,lantern+Y*4.976,Vector3(.74,.77 if city!=2 else 1.12,.74),Color.WHITE,"coped")

func _bed(p:Vector3,w:float,d:float,turn:=Basis.IDENTITY) -> void:
	var key:="loam_"+str(roundi(w))
	if not b.palette.has(key):
		var mat:=StandardMaterial3D.new()
		mat.albedo_texture=preload("nature/ground/forrest_ground_03_diff_2k.jpg")
		mat.albedo_color=Color("85796a")
		mat.normal_enabled=true
		mat.normal_texture=preload("nature/ground/forrest_ground_03_nor_gl_2k.jpg")
		mat.uv1_scale=Vector3(w/1.92,d/1.92,1.)
		mat.roughness=.93
		b.palette[key]=mat
	b.part("box",p,Vector3(w,.094,d),Color.WHITE,key,turn)
	for s:float in BOTH:
		_ash(p+turn.z*(d*.5*s),Vector3(w,.193,.147),COURSE,turn)
		_ash(p+turn.x*(w*.5*s),Vector3(.16,.193,d+.152),COURSE,turn)

func _gas(streets,centre:Vector3,scale:float,col:Color,energy:float)->void:
	streets._lantern(b,centre,scale)
	if lod>0:return
	const Gas=preload("gas_pool.gd")
	var light:=Gas.Burner.new()
	light.position=b.shift+centre
	light.omni_range=13.6
	light.omni_attenuation=1.27
	light.light_color=col
	light.light_energy=energy
	light.light_size=.218
	light.light_specular=.77
	light.light_volumetric_fog_energy=.27
	light.distance_fade_enabled=true
	light.distance_fade_begin=54.
	light.distance_fade_length=28.
	var shade:=Gas.downlight(b,centre-Y*(scale*.496)-Z*.231,col,energy*1.23)
	if shade:light.light_energy*=.72
	Gas.install(b,light,b.gas_line(centre),shade)

func _entrance(streets,s:float)->void:
	if lod==0:
		# Mount twin smaller gas brackets on the inner order, level
		# with the stile. The turning leaves clear them on the inside.
		var stud:=Vector3(s*3.026,4.361,-19.53)
		b.part("formed",stud,Vector3(.216,.481,.233),IRON,"iron")
		b.rod(stud-Y*.149,stud-Z*.623+Y*.068,.052,IRON,"iron")
		b.rod(stud+Y*.096,stud-Z*.623+Y*.068,.041,GOLD,"brass")
		_gas(streets,stud-Z*.623+Y*.47,.829,Color("ffbc76"),3.78)
	var pier:=Vector3(5.7*s,.12,-31.)
	_pier(pier,1.12,3.61,1.12,stone)
	for c:Vector3 in [Vector3(.136,1.502,.272),Vector3(.468,1.346,.392),Vector3(.746,1.312,.162),
		Vector3(.874,1.226,.149),Vector3(3.07,1.173,.142),Vector3(3.171,1.263,.099)]:
		_ash(pier+Y*c.x,Vector3(c.y,c.z,c.y),COURSE if c.x<.7 else COPING)
	Vigil.place_stone(b,pier,FRONT,lod)
	Gate.install(b,lod,s)
	b.footprint(pier,2.66,2.48,.93,.15,0.,Vector2(1.494,1.494))
	b.part("turned",pier+Y*3.966,Vector3(.73,.216,.73),IRON,"iron")
	_gas(streets,pier+Y*4.679,1.33,Color("ffc387"),7.2)
	# The wall sconce hangs from the arch pier rather than rising through
	# the steps. A swan neck bears on the lower fixing.
	var p:=Vector3(s*9.87,5.788,-20.435)
	b.part("formed",p-Y*.318,Vector3(.269,.991,.16),IRON,"iron")
	# Two deep wall sockets bridge the stand-off behind the iron plate.
	for h:float in [.063,-.698]:
		var seat:=p+Y*h
		b.part("formed",seat+Z*.138,Vector3(.331,.227,.211),COURSE,"stone")
		for dx:float in BOTH:
			var stud:=seat+X*.084*dx
			b.rod(stud-Z*.113,stud+Z*.167,.034,GOLD,"brass")
			b.rod(stud-Z*.109,stud-Z*.079,.049,IRON,"iron")
	b.rod(p,p-Z*1.19,.058,IRON,"iron")
	b.rod(p-Y*.697,p-Z*.827,.046,IRON,"iron")
	b.part("turned",p-Z*1.126,Vector3(.491,.13,.491),GOLD,"brass")
	for j in 3:
		var r:=.124-j*.021
		var at:=p-Z*(.21+j*.208)-Y*(r+.036)
		for k in 10:
			var a:=Vector3(0.,r,0.).rotated(X,k*TAU/10.)
			b.rod(at+a,at+a.rotated(X,TAU/10.),.018,IRON,"iron")
	_gas(streets,p-Z*1.126+Y*.528,1.026,Color("ffbd79"),6.5)

func _grounds(streets) -> void:
	if lod>1:return
	for s:float in BOTH:
		var side:=X*30.96*s+Y*.12
		var head:=side-Z*31.
		var foot:=side+Z*31.
		# Preserve a straight view to the doors and real returns at the
		# corners. Each of the four streets has an opening to the close.
		Rails.run(b,Vector3(s*5.732,.12,-31.),head+X*.315*s,lod,city+1)
		_entrance(streets,s)
		Rails.run(b,head-Z*.315,side+Z*1.45,lod,city+3)
		Rails.run(b,side+Z*10.46,foot+Z*.315,lod,city+1)
		Rails.run(b,foot+X*.315*s,Vector3(s*6.16,.12,31.),lod,city+2)
		for q:Vector3 in [Vector3(29.87,0,2.3),Vector3(29.87,0,9.74),Vector3(27.48,0,-26.19),Vector3(26.21,0,26.98)]:
			streets._lamp(b,Vector3(q.x*s,0,q.z),lod)
		if lod==0:
			streets._lamp(b,Vector3(16.9*s,0,-21.76),lod)
	# Vegetation follows the pavements, leaving the stairs and openings
	# unobstructed. Existing blade and leaf shaders share the weather clock.
	b.palette.garden=streets.gardens.materials
	var hedge:="close_shrub"+suffix
	var tree:="close_tree"+suffix
	b.palette.meshes[hedge]=streets.gardens.mesh("shrub",2,lod)
	b.palette.meshes[tree]=streets.gardens.mesh("maple",city,lod+1)
	for s:float in BOTH:
		_bed(Vector3(s*29.45,.12,-14.43),27.,2.12,Basis(Y,PI*.5))
		_bed(Vector3(s*29.45,.12,19.72),16.57,2.12,Basis(Y,PI*.5))
		for front:bool in [true,false]:
			var dir:=-1. if front else 1.
			_bed(Vector3(s*19.25,.12,dir*29.84),20.96,1.66)
			for i in 12:
				var a:=s*.94+float(i)*4.76+dir*city
				var p:=Vector3(s*(10.01+i*1.69),.15,dir*(29.88+.18*sin(a)))
				b.part(hedge,p,Vector3(.89,.93,.97)*(.97+.245*cos(a)),Color.WHITE,"garden",Basis(Y,a))
		for i in 21:
			var z:=-27.62+i*2.69
			if z>-.45 and z<11.64:continue
			var a:=float(i)*1.352+city+s
			b.part(hedge,Vector3(s*(29.38+.41*sin(a)),.156,z),Vector3(1.,1.14,1.43)*(.84+.27*cos(a)),Color.WHITE,"garden",Basis(Y,a))
		for at:Vector3 in [Vector3(24.81,.12,-21.09),Vector3(26.43,.12,-7.24),Vector3(24.75,.12,19.91)]:
			var p:=Vector3(at.x*s,at.y,at.z)
			var yaw:=p.z+.297*city
			_bed(p,2.41,2.41)
			b.part(tree,p,Vector3.ONE*(.93+.174*cos(yaw)),Color.WHITE,"garden",Basis(Y,yaw))
			b.solid(p+Y*2.,Vector3(.51,4.,.51))
			b.footprint(p,2.66,2.88,.83,.95,0.,Vector2(.59,.57))

func build(batch:Batch,place:int,level:int,streets) -> void:
	b=batch
	city=place
	lod=level
	suffix="_close_"+str(lod)
	stone=QUARRY[city]
	_stock()
	if lod<2:
		streets._pavement(b,false,lod,PackedVector4Array([Vector4(0,1.28,13.62,20.26),Vector4(0,5.93,20.34,6.49),
			Vector4(-14.38,-14.44,4.58,4.58),Vector4(14.38,-14.44,4.58,4.58)]),true)
	_porch()
	for s:float in BOTH: _tower(s)
	_nave()
	if not lod:
		var doors:Node3D=preload("threshold.gd").install(b,Vector3(0,1.92,-19.),-Z,5.4,4.69,true)
		preload("sanctuary.gd").install(b,city,doors)
	_grounds(streets)
