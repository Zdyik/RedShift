extends RefCounted
## Grand Avenue. The central 16 metres are always kept clear for the
## playable facade, docking ramp and ladder.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BLACK:=Color("26323a")
const PEARL:=Color("e7dfce")
const BRONZE:=Color("c68e55")
const TITANIUM:=Color("8396a2")
var f:=F.new()
var body:=StaticBody3D.new()
var light:Color
var height:float

func stone(c:Color,p:Vector3,dims:Vector3,kind:=4,solid:=true):
	f.paint(c,.41,.37,0.,kind)
	if kind==32 and dims[dims.min_axis_index()]>.2:f.bevel(p,dims,Basis.IDENTITY,.044)
	else:f.box(p,dims)
	if solid:Kit.box_part(body,p,dims)

func line(p:Vector3,dims:Vector3):
	f.paint(light,.38,.31,.079,1)
	f.box(p,dims)

func rib(a:Vector3,b:Vector3,r:float,c:Color):
	f.paint(c,.38,.62,0.,32)
	f.rod(a,b,r,-1.,14)
	var segment:=b-a
	var orient:=Basis(Quaternion(Y,segment.normalized()))
	Kit.box_part(body,(a+b)*.5,Vector3(1.86*r,segment.length(),1.86*r),orient)

func build(b,d:Dictionary,title:String):
	body.name=title.to_pascal_case()
	body.transform=d.frame
	b.city.districts.hosts[d.deck].add_child(body)
	height=d.n*3.8
	light=[Color("ffd39b"),Color("ffc99c"),Color("9ee7ea"),Color("ffae68"),Color("b6dafa")][d.deck-2]
	for s in [-1.,1.]:
		for j in 4:
			var at:=Vector3((12.+j*8.6)*s,0,2.82)
			stone(BLACK,at+Y*4.02,Vector3(.96,8.04,1.06),32)
			line(at+Y*3.25+Z*.55,Vector3(.126,5.64,.058))
			# Base shoe, vertical fluting and collar within the pier footprint.
			for y in [.15,.37,4.67,7.42]:
				stone(BRONZE,at+Y*y,Vector3(.989,.073,1.103),32,false)
			for m in [-3.,-2.,2.,3.]:
				stone(TITANIUM,at+Vector3(.123*m,2.49,.541),Vector3(.047,4.28,.049),32,false)
			f.paint(PEARL,.41,0.,0.,4)
			f.bevel(at+Y*.211,Vector3(.98,.412,1.083))
		# Deep coffered soffit, visible both from street level and the rail.
		for j in 13:
			var pt:=Vector3(s*(9.41+2.428*j),7.62,2.17)
			stone(BLACK,pt,Vector3(2.31,.17,3.84),32,false)
			for strip in [-1.,1.]:
				stone(BRONZE,pt+X*strip*1.094-Y*.107,Vector3(.044,.062,3.78),32,false)
			for row in [-1.,1.]:
				var centre:Vector3=pt+Z*row*.971
				f.paint(BRONZE,.28,.72,0.,32)
				f.rod(centre-Y*.156,centre-Y*.076,.169,.194,12)
				f.paint(light,.4,.08,.136,1)
				f.rod(centre-Y*.164,centre-Y*.157,.13,-1.,12)
		for y in [4.904,6.758]:
			stone(BRONZE,Vector3(23.*s,y,3.44),Vector3(20.92,.045,.053),32,false)
		stone(TITANIUM,Vector3(s*24.,7.91,2.27),Vector3(31.65,.41,4.29),32)
		line(Vector3(s*24.,7.69,3.66),Vector3(30.84,.058,.13))
		stone(BLACK,Vector3(23.*s,5.83,3.32),Vector3(21.,2.01,.21),32)
		Kit.label(body," ".join(title.to_upper().split("")),Vector3(23.*s,5.91,3.47),145,light,1.,Vector3.ZERO,Ui.head).visibility_range_end=164.
		match d.deck:
			2:_exchange(s)
			3:_orchard(s)
			4:_tide(s)
			5:_sun(s)
			6:_polar(s)
	if d.deck==6:
		var centre:=Vector3(0,height+11.1,-20.)
		stone(BLACK,centre-Y*7.8,Vector3(16.,6.6,14.),32)
		f.paint(TITANIUM,.28,.64,0.,32)
		f.ball(centre,Vector3(8.2,8.2,8.2),48,24)
		var sh:=SphereShape3D.new()
		sh.radius=8.2
		var owner_id:=body.create_shape_owner(body)
		body.shape_owner_set_transform(owner_id,Transform3D(Basis.IDENTITY,centre))
		body.shape_owner_add_shape(owner_id,sh)
		for j in 3:
			var axis:=Vector3(.38,j*.31,1.).normalized()
			var r:=8.7+.88*j
			f.paint(light,.23,.57,.052,1)
			f.ring(centre,axis,r,.19,64,8)
			var orient:=Basis(Quaternion(Z,axis))
			for n in 24:
				var a:=TAU*(n+.5)/24.
				var pos:=centre+orient*Vector3(cos(a),sin(a),0)*r
				Kit.box_part(body,pos,Vector3(.33,r*.263,.33),orient*Basis(Z,a))
	f.place(body,title,b.cladding[d.deck],0.,true)

func _exchange(s:float):
	for j in 6:
		var h:=height+15.-j*2.74
		var at:=Vector3(s*(10.4+j*5.49),h*.5,.97)
		stone(BRONZE,at,Vector3(1.14,h,1.56),32)
		stone(BLACK,at+Z*.83,Vector3(.67,h,.211),32,false)
		line(at+Z*.97,Vector3(.17,h-.75,.066))
		stone(PEARL,at+Y*(h*.5-1.),Vector3(3.43,2.18,1.72))
	for j in 5:
		stone(BLACK,Vector3(24.*s,height-4.-j*4.,1.2),Vector3(31.,.72,1.94),32)

func _orchard(s:float):
	# Branching portico of glulam pairs on a stepped stone plinth.
	for j in 3:
		var x:=s*(14.+j*10.)
		for n in range(8,int(height)-4,19):
			var base:=Vector3(x,n,1.51)
			rib(base,base+Y*8.,.64,BRONZE)
			for q in [-1.,1.]:
				var fork:=base+Vector3(q*4.62,15.1,0.)
				rib(base+Y*7.,fork,.49,BRONZE)
				rib(fork,base+Y*19.,.34,PEARL)
		for i in 6:
			var v:=Vector3(x+(i-2.5)*1.68,height+1.7+2.89*sin(PI*i*.2),-7.)
			stone(BRONZE,v,Vector3(.68,.8,19.2),23)
			stone(PEARL,Vector3(v.x,(height+v.y)*.5,-14.),Vector3(.47,v.y-height,.64))
	for j in 5:
		stone(PEARL,Vector3(24.*s,8.+j*19.,1.58),Vector3(31.4,.55,3.27))
		line(Vector3(24.*s,8.1+j*19.,3.24),Vector3(30.96,.06,.054))

func _tide(s:float):
	for j in range(2,33,2):
		var width:=1.8+1.28*sin(j*.42+s)
		var p:=Vector3(s*24.,3.8*j,width*.5)
		stone(PEARL,p,Vector3(31.,.78,width),25)
		line(p+Z*(width*.5+.04),Vector3(30.57,.08,.081))
	for j in 4:
		var x:=s*(11.8+8.*j)
		for i in 16:
			var a:=Vector3(x+sin(i*.56)*2.32,i*7.6,3.34)
			var v:=Vector3(x+sin((i+1)*.56)*2.32,(i+1)*7.6,3.34)
			rib(a,v,.328,TITANIUM)

func _sun(s:float):
	for j in 3:
		var v:=Vector3(s*(12.+j*10.),0,.93)
		var h:=height+3.+6.*j
		stone(Color("943f2b"),v+Y*h*.5,Vector3(3.28,h,1.61),3)
		for i in [-1.,1.]:line(v+Y*h*.5+Z*.824+X*i,Vector3(.14,h,.066))
	var centre:=Vector3(24.*s,height*.634,2.83)
	for j in 32:
		var a:=TAU*j/32.
		var b:=TAU*(j+1)/32.
		rib(centre+Vector3(cos(a),sin(a),0)*13.86,centre+Vector3(cos(b),sin(b),0)*13.86,.85,BRONZE)
		rib(centre+Vector3(cos(a),sin(a),0)*10.1,centre+Vector3(cos(a),sin(a),0)*12.2,.27,PEARL)

func _polar(s:float):
	for j in 5:
		var p:=Vector3(s*(10.56+j*6.52),0,1.63)
		stone(TITANIUM,p+Y*height*.5,Vector3(.51,height,.68),32)
		rib(p+Y*height,p+Vector3(3.06*s,13.-j*1.58+height,-9.),.47,PEARL)
	for i in 6:
		var start:=Vector3(24.*s,8.+20.*i,2.4)
		rib(start-X*14.,start+X*14.+Y*20.,.395,PEARL)
		rib(start+X*14.,start-X*14.+Y*20.,.395,PEARL)
