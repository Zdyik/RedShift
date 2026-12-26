extends RefCounted
## Brass, dark enamel and opaline glass in the Last Light. All fittings
## follow the joinery frame and stay off the playable floor.
const F = preload("res://scripts/relay_forge.gd")
const W = preload("res://scripts/relay_works.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BRASS := Color("d49955")
const INK := Color("102133")
const JADE := Color("195454")
const OPAL := Color("ffe3ac")
const HONEY := Color("ffad52")
const MINT := Color("77dfc9")
const WALNUT := Color("572e20")

func build(inside:Node3D,frame:Transform3D):
	var room:=Node3D.new()
	room.name="LastLightFittings"
	room.transform=frame
	inside.add_child(room)
	_cellar_wall(room)
	_backbar(room)
	_chandelier(room)
	_planets(room)
	_runner(room)

# The concourse light band projects 35 cm from the bulkhead. A continuous
# dark backing behind the cooperage masks it even in the bartender's aisle.
func _cellar_wall(room:Node3D):
	var f:=F.new()
	f.paint(Color("231919"),.71,.0,0.,F.TIMBER)
	f.box(Vector3(-7.73,3.45,0),Vector3(.37,6.90,50.47))
	for y in [.18,1.02,5.56,6.34]:
		f.paint(WALNUT,.46,0.,0.,F.TIMBER)
		f.box(Vector3(-7.49,y,0),Vector3(.14,.27,50.43))
		f.paint(BRASS,.354,.63)
		f.box(Vector3(-7.416,y+.062,0),Vector3(.023,.033,50.43))
	for side:float in [-1.,1.]:
		for k in 5:
			var z:=side*(15.62+k*2.36)
			f.paint(WALNUT,.449,0.,0.,F.TIMBER)
			f.bevel(Vector3(-7.47,3.45,z),Vector3(.25,6.88,.28))
			f.paint(BRASS,.35,.61)
			f.box(Vector3(-7.338,3.18,z),Vector3(.043,4.46,.038))
			for y in [1.13,5.51]:
				f.box(Vector3(-7.459,y,z),Vector3(.32,.19,.425))
			if k==4:continue
			var centre:=z+side*1.18
			# Keep the archive reader at (-6.8, -23) clear at hand level.
			for h in [2.226,4.302]:
				if centre< -22. and h<3.:continue
				var o:=Vector3(-7.5,h,centre)
				f.paint(Color("341d17"),.49,.0,0.,F.TIMBER)
				f.rod(o-X*.09,o+X*.145,.983,.946,28)
				f.paint(Color("9b5434") if k%2 else Color("754430"),.464,0.,0.,F.TIMBER)
				f.rod(o+X*.14,o+X*.177,.87,.859,28)
				f.paint(BRASS,.325,.68)
				f.ring(o+X*.151,X,.914,.043,28,5)
				f.ring(o+X*.187,X,.793,.016,28,4)
				for j in 8:
					var u:=Basis(X,j*PI*.25).y
					f.rod(o+X*.15+u*.912,o+X*.23+u*.912,.038,-1.,6)
				for j in [-1.,1.]:
					f.paint(INK,.43,.29)
					f.box(o+Vector3(.187,.48*j,0),Vector3(.041,.068,1.269))
				_gauge(f,o+Vector3(.194,.115,0),k+int(h))
				f.paint(BRASS,.343,.65)
				f.rod(o+Vector3(.164,-.37,0),o+Vector3(.363,-.37,0),.052,-1.,9)
				f.rod(o+Vector3(.324,-.35,0),o+Vector3(.324,-.542,0),.03,-1.,8)
			f.paint(HONEY,.45,.05,.65)
			f.box(Vector3(-7.37,5.354,centre),Vector3(.11,.049,1.92))
		# Tie the long acoustic slats into a staggered perimeter cove.
		f.paint(WALNUT,.41,.0,0.,F.TIMBER)
		f.box(Vector3(9.45,6.496,side*24.55),Vector3(35.32,.417,1.302))
		f.paint(BRASS,.323,.72)
		f.box(Vector3(9.45,6.263,side*24.04),Vector3(35.32,.11,.216))
		f.paint(HONEY,.48,.09,.49)
		f.box(Vector3(9.45,6.214,side*24.17),Vector3(35.32,.041,.075))
	f.place(room,"Cooperage",W.lit([[Vector3(-5.,4.9,-20.),8.,HONEY,2.23],
		[Vector3(-5.,4.9,20.),8.,HONEY,2.23]]),76.)

func _gauge(f:F,p:Vector3,number:int):
	f.paint(BRASS,.32,.65)
	f.rod(p-X*.028,p+X*.066,.241,-1.,20)
	f.paint(OPAL,.593,0.)
	f.rod(p+X*.064,p+X*.07,.197,-1.,20)
	f.paint(INK,.559)
	for i in 9:
		var turn:=Basis(X,(i-4)*.502)
		f.box(p+X*.075+turn.y*.16,Vector3(.014,.042,.016),turn)
	var axis:=Basis(X,sin(number*2.4))
	f.paint(Color("802f1e"),.53)
	f.box(p+X*.083+axis.y*.058,Vector3(.02,.19,.022),axis)

func _runner(room:Node3D):
	# The two fixed handrails and deck lights border the old inlay.
	# Leave the existing brass selvedges and stool sockets exposed.
	var f:=F.new()
	f.box(Vector3(15.1,.006,0),Vector3(24.96,.013,5.74))
	var mat:=Mats.sm("last_light_runner",{
		"pile":preload("res://assets/botanical/wool_boucle_diff_1k.jpg"),
		"threads":preload("res://assets/surfaces/wool_boucle_nor_gl_1k.jpg")})
	f.place(room,"MeridianRunner",mat,72.)

func _backbar(room:Node3D):
	var f:=F.new()
	# The two illuminated names at z +/-12 stay in front of the fascia.
	f.paint(INK,.51,.12)
	f.box(Vector3(-3.83,5.43,0),Vector3(.38,2.48,31.))
	f.paint(BRASS,.28,.71)
	for y in [4.23,5.64,6.38]:
		f.box(Vector3(-3.594,y,0),Vector3(.1,.074,30.98))
	for j in 63:
		var z:float=(j-31)*.485
		f.box(Vector3(-3.604,6.01,z),Vector3(.075,.72,.054))
	for j in 10:
		var o:=Vector3(-3.083,2.52,-12.6+j*2.8)
		f.paint(BRASS,.29,.69)
		f.ring(o,X,1.34,.088,21,6,PI,TAU)
		f.paint(HONEY,.34,.11,.72)
		f.ring(o+X*.054,X,1.237,.026,21,5,PI,TAU)
		for side in [-1.,1.]:
			f.box(o+Vector3(.054,-.78,1.237*side),Vector3(.047,1.58,.05))
		f.paint(JADE,.31,.15)
		f.box(o+Y*1.496,Vector3(.24,.36,.243),Basis(X,PI*.25))
		f.paint(OPAL,.32,.13,1.56)
		f.box(o+Y*1.496+X*.13,Vector3(.046,.123,.123),Basis(X,PI*.25))
	# Crown the existing 4.14 m walnut rack. Keep the original hanging
	# stemware visible underneath and the two name panels clear at the ends.
	for j in 6:
		var z:float=(j-2.5)*2.8
		var p:=Vector3(.133,4.143,z)
		f.paint(BRASS,.34,.68)
		for side in [-1.,1.]:
			f.rod(p+Z*side*1.108,p+Z*side*1.108+Y*.85,.029,-1.,7)
		f.box(p+Y*.83,Vector3(.58,.048,2.28))
		f.paint(OPAL,.33,.07,1.33)
		f.box(p+Y*.796+X*.183,Vector3(.129,.025,2.18))
		for k in 8:
			var a:=p+Z*(k-3.5)*.223
			var h:float=.39+.08*((k*7+j)%3)
			preload("res://scripts/prop_cellar.gd").bottle(f,a,(k/2+j)%8,.079,h,true,PI*.5+.14*sin(k+j))
	for z in [-8.53,-5.6,0.,5.6,8.53]:
		_ivy(f,Vector3(.386,4.14,z))
	f.place(room,"Arcade",W.lit([[Vector3(1.,3.8,0),17.,OPAL,1.8]]),85.)

func _ivy(f:F,p:Vector3):
	f.paint(JADE,.32,.24)
	f.bevel(p+Y*.172,Vector3(.634,.343,1.216),Basis.IDENTITY,.062)
	f.paint(BRASS,.28,.72)
	f.box(p+Y*.335,Vector3(.65,.069,1.244))
	for j in 7:
		var a:=p+Vector3(.084,.343,(j-3)*.164)
		var n:int=4+(j*5+int(absf(p.z)*3.))%6
		for i in n:
			var wind:float=sin(j*3.2+i*.8+p.z)
			var b:=p+Vector3(.435+.074*wind,.511-i*.171,(j-3)*.175+.111*wind)
			f.paint(Color("476339"),.69)
			f.rod(a,b,.014,.009,4,false)
			var hand:float=1. if i%2 else -1.
			var leaf:=b+Vector3(.067,-.09,.092*hand)
			f.paint(Color("32845b").lightened(.088*(wind+1.)),.55)
			f.ball(leaf,Vector3(.034,.19,.088),5,3,Basis(X,-hand*.835)*Basis(Z,.53+wind*.3))
			a=b

func _chandelier(room:Node3D):
	# A suspended rank of brass pipes above the central runner. The
	# stepped rows leave the sightline from the entrance to the bar open.
	var f:=F.new()
	var o:=Vector3(10.8,5.99,0)
	for j in 3:
		var r:float=3.58-j*.967
		var centre:=o-Y*(j*.24)
		f.paint(BRASS,.27,.74)
		f.ring(centre,Y,r,.092,64,6)
		f.paint(HONEY,.31,.16,1.37)
		f.ring(centre+Y*.088,Y,r,.027,64,5)
		var count:int=72-16*j
		for k in count:
			var a:float=TAU*k/count
			var p:=centre+Vector3(cos(a),0,sin(a))*r
			var h:float=.37+.233*j+.274*cos(3.*a+j*.8)+.07*sin(7.*a)
			var tip:=p-Y*h
			f.paint(BRASS,.26,.67)
			if (4*k)%count==0:f.rod(p,Vector3(p.x,6.94,p.z),.044,-1.,7)
			f.rod(p,tip,.076,-1.,8,false)
			f.paint(OPAL if k%4 else HONEY,.31,.11,1.94)
			f.rod(tip,tip-Y*.168,.074,.067,8)
	f.paint(BRASS,.28,.69)
	f.rod(o+Y*.944,o-Y*1.38,.09,-1.,12)
	f.turned(o,[Vector2(.576,-1.56),Vector2(.573,-1.49),Vector2(.225,-1.23),Vector2(.133,-.91)],24)
	f.paint(OPAL,.29,.07,2.4)
	f.ball(o-Y*1.57,Vector3(.508,.454,.508),24,12)
	f.place(room,"OrganPipes",W.lit([[o-Y*1.682,7.,OPAL,3.35]]),87.)

func _planets(room:Node3D):
	# A set of six orrery reliefs mounted to the existing timber fins.
	# Reliefs are mirrored by rotation so both walls use a single mesh.
	var f:=F.new()
	for j in 3:
		var o:=Vector3((j-1)*10.46,0.,0.)
		f.paint(INK,.47,.14)
		f.bevel(o,Vector3(9.5,4.86,.182),Basis.IDENTITY,.048)
		for y in [-1.64,1.64]:
			f.box(o+Vector3(0,y,-.15),Vector3(8.82,.21,.158))
		f.paint(BRASS,.31,.62)
		for side in [-1.,1.]:
			f.box(o+Vector3(0,side*2.339,.113),Vector3(9.316,.042,.06))
			f.box(o+Vector3(side*4.628,0,.113),Vector3(.042,4.696,.06))
		var c:=o+Z*.129+X*(j-1)*.94
		var r:float=1.244+.138*j
		# The convex enamel globe projects furthest above head height.
		# Seat its perimeter on a brass gimbal with an indexed limb.
		f.paint(BRASS,.32,.66)
		f.rod(c-Z*.052,c+Z*.028,r+.072,-1.,40)
		f.ring(c+Z*.04,Z,r+.173,.029,48,5)
		for k in 48:
			var turn:=Basis(Z,k*TAU/48.)
			f.box(c+Z*.039+turn.y*(r+.139),Vector3(.022,.079 if k%4 else .146,.045),turn)
		var glaze:Color=[JADE,Color("9e4430"),Color("305884")][j]
		var tilt:=Basis(Z,-.33 if j%2==0 else .28)
		var globe:=c+Z*.039
		f.paint(glaze,.351,.195)
		f.ball(globe,Vector3(r,r,.443),38,20,tilt)
		for k in range(-3,4):
			var lat:float=.24*k
			var radius:=sqrt(1.-lat*lat)
			var last:=Vector3.ZERO
			f.paint(BRASS if not k else glaze.lightened(.278),.316,.38)
			for i in 21:
				var a:=PI*i/20.
				var point:=globe+tilt*Vector3(r*radius*cos(a),lat*r,.449*radius*sin(a))
				if i>0:f.rod(last,point,.034 if not k else .016,-1.,5,false)
				last=point
		f.paint(MINT if j!=1 else HONEY,.3,.09,.68)
		f.ring(globe,Z,r+.061,.018,48,5)
		# Gilt orbital paths cross the equator in front and disappear behind.
		for k in 2:
			var orbit:=Basis(Z,.31 if j%2==0 else -.29)
			var last:=Vector3.ZERO
			f.paint(OPAL,.34,.2,.71 if k==0 else .38)
			for i in 53:
				var a:float=TAU*i/52
				var point:=c+orbit*Vector3((3.21+.31*k)*cos(a),(.44+.235*k)*sin(a),.086+.56*maxf(0.,sin(a)))
				if i>0:f.rod(last,point,.022 if k==0 else .012,-1.,5,false)
				if i==7+k*14:
					f.paint(BRASS,.28,.76)
					f.ball(point,Vector3.ONE*(.18-.061*k),16,8)
					f.paint(OPAL,.34,.2,.71 if k==0 else .38)
				if i==0 or i==26:
					f.rod(point-Z*.14,point,.054,-1.,8)
				last=point
		for i in 21:
			var p:=o+Vector3(4.36*sin(i*23.12+j),2.087*cos(i*4.17+j),.118)
			if p.distance_to(c)<r+.13:continue
			f.paint(OPAL,.33,.14,1.7)
			f.rod(p-Z*.033,p+Z*.014,.025 if i%4 else .071,-1.,8)
			if i%4==0:
				f.box(p,Vector3(.032,.461,.026))
				f.box(p,Vector3(.316,.032,.026))
	var spots:=[Transform3D(Basis.IDENTITY,Vector3(9.79,3.32,-25.026)),
		Transform3D(Basis(Y,PI),Vector3(9.79,3.32,25.026))]
	F.many(room,"Orrery",f.mesh(),W.lit([[Vector3(-12.,2.41,2.35),7.,OPAL,2.8],
		[Vector3(-1.43,2.41,2.35),7.,OPAL,2.8],[Vector3(9.48,2.41,2.35),7.,OPAL,2.8]]),spots,[],86.,false,0.,92.)
