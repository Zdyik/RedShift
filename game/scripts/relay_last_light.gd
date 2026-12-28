extends RefCounted
## Brass, dark enamel and opaline glass in the Last Light. All fittings
## follow the joinery frame and stay off the playable floor.
const F = preload("res://scripts/relay_forge.gd")
const W = preload("res://scripts/relay_works.gd")
const Dials = preload("res://scripts/relay_bar_dials.gd")
const Pelargonium = preload("res://scripts/relay_houseplants.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BRASS := Color("d49955")
const INK := Color("102133")
const JADE := Color("195454")
const OPAL := Color("ffe3ac")
const HONEY := Color("ffad52")
const WALNUT := Color("572e20")

func build(inside:Node3D,frame:Transform3D):
	var room:=Node3D.new()
	room.name="LastLightFittings"
	room.transform=frame
	inside.add_child(room)
	var dials:=Dials.new()
	_cellar_wall(room,dials)
	_backbar(room)
	preload("res://scripts/relay_last_orders.gd").new().build(room,dials)
	dials.place(room)
	_chandelier(room)
	_planets(room)
	_runner(room)

# The concourse light band projects 35 cm from the bulkhead. A continuous
# dark backing behind the cooperage masks it even in the bartender's aisle.
func _cellar_wall(room:Node3D,dials:Dials):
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
				var style:=(k+int(h)+int(side<0.))%3+1
				dials.add(f,o+Vector3(.265,.115,0),Basis(Y,PI*.5),.197,style,sin((k+h)*2.4+side))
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
	# One two-sided draw for the five baskets. The stems remain in the
	# opaque arcade batch, so their shadows and outlines stay continuous.
	var greens:SurfaceTool
	if Pelargonium.ready():
		greens=SurfaceTool.new()
		greens.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertex_offset:=0
	for z in [-8.53,-5.6,0.,5.6,8.53]:
		vertex_offset=_ivy(f,Vector3(.386,4.14,z),greens,vertex_offset)
	if greens:
		greens.generate_tangents()
		greens.set_material(Pelargonium.foliage(true))
		var canopy:=MeshInstance3D.new()
		canopy.name="TrailingGeraniums"
		canopy.mesh=greens.commit()
		canopy.visibility_range_end=85.
		canopy.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		room.add_child(canopy)
	f.place(room,"Arcade",W.lit([[Vector3(1.,3.8,0),17.,OPAL,1.8]]),85.)

func _ivy(f:F,p:Vector3,greens:SurfaceTool,vertex_offset:int)->int:
	f.paint(JADE,.32,.24)
	f.bevel(p+Y*.172,Vector3(.634,.343,1.216),Basis.IDENTITY,.062)
	f.paint(BRASS,.28,.72)
	f.box(p+Y*.335,Vector3(.65,.069,1.244))
	f.paint(Color("37271b"),.9)
	f.bevel(p+Y*.371,Vector3(.557,.024,1.149),Basis.IDENTITY,.01)
	var rng:=RandomNumberGenerator.new()
	rng.seed=1467+roundi(p.z*79.)
	for j in 9:
		var lane:=(j-4)*.129+rng.randf_range(-.021,.021)
		var a:=p+Vector3(rng.randf_range(-.19,.091),.376,lane)
		var n:=rng.randi_range(5,11)
		var phase:=rng.randf_range(0.,TAU)
		var drop:=rng.randf_range(.112,.141)
		for i in n:
			var wave:=sin(phase+i*.85)
			var age:=float(i)/n
			var b:=p+Vector3(.41+.055*wave,.526-maxi(0,i-1)*drop,lane+.082*cos(phase+i*.71))
			if i==0:b.x=p.x+.134
			f.paint(Color("616632").darkened(.17*age),.73)
			f.rod(a,b,.0085-.004*age,.008-.004*age,5,false)
			var hand:float=1. if i%2 else -1.
			var foot:=b+Vector3(.046,.052+.028*wave,.073*hand)
			f.rod(b,foot,.0047,.0025,4,false)
			var span:=rng.randf_range(.167,.239)*(1.-.34*age*age)
			var outwards:=Vector3(1.,0.,hand*.87+.53*wave).normalized()
			var reach:=(outwards*(.68+.41*wave)-Y+Z*.47*hand).normalized()
			if i==0:reach=(Z*hand+Y*.31-X*.56).normalized()
			if greens:
				_basket_leaf(greens,foot,reach,outwards,span,rng.randi_range(0,2),age,vertex_offset)
				vertex_offset+=LEAF_ROWS.size()*3
			else:
				preload("res://scripts/relay_botany.gd").blade(f,Color("48824a"),foot,foot+reach*span,outwards.cross(reach)*span*.39,Y*.04)
			a=b
	return vertex_offset

# Pixel-space centres at the three petiole junctions in the CC0 atlas.
# Cup the blade across its width and let the tip turn down under gravity.
const LEAF_UV := [Vector2(685,213),Vector2(635,651),Vector2(161,904)]
const LEAF_SIZE := [Vector2(158,203),Vector2(202,272),Vector2(145,187)]
const LEAF_ROWS := [-.46,0.,.25,.50,.75,1.]
func _basket_leaf(st:SurfaceTool,foot:Vector3,reach:Vector3,outwards:Vector3,span:float,chart:int,age:float,start:int):
	var edge:=outwards.cross(reach).normalized()
	var face:=reach.cross(edge).normalized()
	var tint:=Color(.57,.78,.65).lerp(Color(.91,1.,.89),age)
	for t:float in LEAF_ROWS:
		var along:=(reach-Y*(t*.49)).normalized()
		var north:=along.cross(edge).normalized()
		for col in 3:
			var x:=float(col-1)
			var width:=x*(1.-.11*t*t)
			var point:=reach*(.64*t)+edge*.5*width-Y*(.157*t*t)+face*(.079*x*x)
			st.set_color(tint)
			st.set_normal((north-edge*.30*x).normalized())
			st.set_uv((LEAF_UV[chart]+Vector2(width,-t)*LEAF_SIZE[chart])/1024.)
			st.add_vertex(foot+span*point)
	for row in LEAF_ROWS.size()-1:
		for col in 2:
			var k:=start+row*3+col
			for index in [k,k+1,k+3,k+3,k+1,k+4]:st.add_index(index)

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
	# A single frame batch and six different backlit photographic prints.
	# The artwork stays behind the brass lip on both banks of the lounge.
	var f:=F.new()
	var prints:=F.new()
	for j in 3:
		var o:=Vector3((j-1)*10.46,0.,0.)
		f.paint(INK,.47,.14)
		f.bevel(o,Vector3(9.5,4.86,.182),Basis.IDENTITY,.048)
		for h:float in [-1.64,1.64]:
			f.box(o+Vector3(0,h,-.15),Vector3(8.82,.21,.158))
		prints.paint(Color.WHITE,float(j)*.5)
		prints.panel(o+Z*.103,Vector2(9.238,4.65),Basis.IDENTITY,0)
		for side:float in [-1.,1.]:
			f.paint(BRASS,.31,.62)
			f.bevel(o+Vector3(0,side*2.339,.113),Vector3(9.316,.042,.06),Basis.IDENTITY,.008)
			f.bevel(o+Vector3(side*4.628,0,.113),Vector3(.042,4.696,.06),Basis.IDENTITY,.008)
			# The glass is retained by narrow black rubber along four edges.
			f.paint(Color("211b16"),.53,.12)
			f.box(o+Vector3(0,side*2.31,.107),Vector3(9.217,.017,.012))
			f.box(o+Vector3(side*4.599,0,.107),Vector3(.017,4.61,.012))
			# Small clamp plates and slotted pins occupy the outer reveal.
			for h:float in [-1.86,0.,1.86]:
				var clip:=o+Vector3(side*4.681,h,.095)
				f.paint(BRASS,.36,.74)
				f.bevel(clip,Vector3(.055,.134,.025),Basis.IDENTITY,.008)
				for dy:float in [-.037,.037]:
					var pin:=clip+Y*dy+Z*.013
					f.paint(WALNUT,.39,.65)
					f.rod(pin,pin+Z*.006,.011,.009,10)
					f.paint(INK,.49,.19)
					f.panel(pin+Z*.0063,Vector2(.012,.002),Basis(Z,side*h+j*1.27+dy*13.))
		# Shielded, low-power cove at the top of the print.
		f.paint(BRASS,.35,.67)
		f.bevel(o+Vector3(0,2.384,.146),Vector3(9.373,.066,.155),Basis.IDENTITY,.011)
		f.paint(OPAL,.37,.16,.51)
		f.box(o+Vector3(0,2.347,.194),Vector3(9.162,.012,.022))
	var spots:=[Transform3D(Basis.IDENTITY,Vector3(9.79,3.32,-25.026)),
		Transform3D(Basis(Y,PI),Vector3(9.79,3.32,25.026))]
	F.many(room,"Orrery",f.mesh(),W.lit([[Vector3(-12.,2.41,2.35),7.,OPAL,2.8],
		[Vector3(-1.43,2.41,2.35),7.,OPAL,2.8],[Vector3(9.48,2.41,2.35),7.,OPAL,2.8]]),spots,[],86.,false,0.,92.)
	var film:=preload("res://scripts/relay_finish.gd").material("relay_orbit_print",0,{
		"survey":preload("res://assets/ui/prints/orbit_survey.png"),
		"cinder":preload("res://assets/ui/prints/orbit_cinder.png"),
		"drift":preload("res://assets/ui/prints/orbit_drift.png")})
	F.many(room,"OrbitalSurvey",prints.mesh(),film,spots,[Color.BLACK,Color.WHITE],86.,false,0.,92.)
