extends Node3D
const Cargo=preload("res://scripts/cargo_list.gd")
## The six annexes use the same local axes as their deck. Z=0 at the
## corridor, negative Z into the room. Thresholds share the walking surface.
const F=preload("res://scripts/relay_forge.gd")
const Impeller=preload("res://scripts/relay_impeller.gd")
const W=preload("res://scripts/relay_works.gd")
const Bay=preload("res://scripts/bay_dressing.gd")
const Atlas=preload("res://scripts/atlas_space.gd")
const Optics=preload("res://scripts/relay_lighting.gd")
const Detail=preload("res://scripts/annex_fittings.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("101b27")
const NAVY:=Color("233646")
const ALLOY:=Color("758993")
const BONE:=Color("e2e4da")
const COPPER:=Color("b0753c")
const OAK:=Color("81452f")
const GOLD:=Color("ffb45f")
const ICE:=Color("77dbff")
const MINT:=Color("60f2ac")
const RED:=Color("ff5946")
const NAMES:=["CANOPY","DRY DOCK","AQUA CLUB","VITALS","DYNAMO","PARALLAX"]
const TYPES:=["HYDROPONICS","PIPIT WORKSHOP","REEF LOUNGE","MEDICAL LAB","POWER CONTROL","OBSERVATORY"]
const ACC:=[MINT,GOLD,Color("57d8fb"),Color("78f9ee"),RED,Color("c3adff")]
const AT:=[Vector3(-32.5,-205,118),Vector3(46.5,-205,118),Vector3(-48,-155,192),
	Vector3(-17,-155,192),Vector3(17,-155,192),Vector3(48,-155,192)]
const GOALS:=["Harvest the luminous pods","Choose a finish for Pipit","Release the feeder","Analyse the seed sample","Match the three frequencies","Browse the survey worlds"]
var shore
var rooms:Array[Node3D]=[]
var actions:=[]
var room_id:=-1
var planted:=false
var sample:=false
var analysed:=false
var watering:=0.
var petals:Node3D
var spray:Node3D
var paint:=0
var finishes:={}
var model:Node3D
var press:Node3D
var fish:=[]
var flakes:Node3D
var feeding:=0.
var scanner:Node3D
var scanning:=0.
var scan_held:=false
var meters:=[]
var grid:=[0,0,0]
const WANTED:=[2,1,3]
var linked:=false
var turbine:Node3D
var speed:=0.
var planets:=[]
var world:=0
var readout:Label3D
var clock:=0.
var rng:=RandomNumberGenerator.new()
var accent_lights:=[]
var instruments:=preload("res://scripts/annex_instruments.gd").new()

static func wall(parent:Node3D,upper:bool,mat:Material):
	var y:float=-155. if upper else -205.
	var h:=13. if upper else 24.
	var z:=192. if upper else 118.
	var width:=100. if upper else 64.
	var depth:=1. if upper else 2.
	var last:=-width
	for i in range(2 if upper else 0,6 if upper else 2):
		var x:float=AT[i].x
		var gap:=x-2.48-last
		Kit.solid(parent,Vector3(gap,h,depth),mat,Vector3(last+gap*.5,y+h*.5,z-depth*.5))
		Kit.solid(parent,Vector3(4.96,h-4.52,depth),mat,Vector3(x,y+2.26+h*.5,z-depth*.5))
		last=x+2.48
	Kit.solid(parent,Vector3(width-last,h,depth),mat,Vector3((width+last)*.5,y+h*.5,z-depth*.5))

func _label(parent:Node3D,t:String,at:Vector3,scale_:float,col:Color,yaw:=0.,far:=78.,
		finish:="",width:=INF) -> Label3D:
	if finish.is_empty():finish="glass" if far>=100. else "paint"
	var face:Font=Kit.Type.DATA if finish=="led" else Kit.Type.DIN
	var l:=Kit.label(parent,t,at,88,col,1.05,Vector3(0,yaw,0),face,finish)
	l.pixel_size=minf(scale_/88.,width/maxf(1.,face.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1.,88).x))
	l.visibility_range_end=far
	l.visibility_range_end_margin=far*.14
	l.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	return l

# The outer datum is the face of the dark insert. Mounts, gaskets and
# corner screws share the host's existing geometry and lamp batch.
func _plate(f:F,face:Vector3,w:float,h:float,c:Color,yaw:=0.):
	var saved:=f.at
	f.at=saved*Transform3D(Basis(Y,yaw),face)
	var r:=minf(.028,h*.047)
	f.paint(ALLOY,.31,.67)
	f.bevel(-Z*r*2.61,Vector3(w,h,r*4.7),Basis.IDENTITY,r)
	f.paint(INK,.37,.21)
	f.bevel(-Z*r*.5,Vector3(w-2.*r,h-1.8*r,r),Basis.IDENTITY,r*.17)
	for side:float in [-1.,1.]:
		Detail.bolt(f,X*side*(w*.5-r*2.48),r*.62)
		f.paint(c,.36,.15,.58)
		f.box(Vector3((w*.5-4.17*r)*side,0,.001),Vector3(r*.63,h*.42,.003))
	f.at=saved

func _light(n:Node3D,at:Vector3,col:Color,amount:float,r:float) -> OmniLight3D:
	var l:=Kit.omni(n,at,col,amount,r)
	l.light_cull_mask=0xfffff & ~4
	l.light_volumetric_fog_energy=.09
	l.light_indirect_energy=0.
	l.light_specular=.16
	return l

func _node(n:Node3D,t:String,at:=Vector3.ZERO)->Node3D:
	var child:=Node3D.new()
	child.name=t
	child.position=at
	n.add_child(child)
	return child

func build(ri, loading = null):
	name="StationAnnexes"
	instruments.attach(self)
	rng.seed=10837
	for i in 6:
		if loading: await loading.step()
		var n:=_node(self,NAMES[i],AT[i])
		rooms.append(n)
		_portal(ri,i)
		_shell(n,i)
		match i:
			0:_garden(n)
			1:_workshop(n)
			2:_reef(n)
			3:_clinic(n)
			4:_plant(n)
			5:_sky(n)
		n.visible=false
	_promenade()
	_gallery_details()

func _portal(ri,i:int):
	var n:=_node(self,"Entry"+str(i),AT[i])
	var c:Color=ACC[i]
	var f:=F.new()
	ri._door(AT[i]-Z*(.98 if i<2 else .5),2.48,4.52,Mats.solid(NAVY,.31,.51),ri._emit(c,1.22,Vector3(.12,4.52*.8,.44)))
	var gate:Dictionary=ri.doors.back()
	gate.r=7.7
	for j in 2:
		var leaf:Node3D=gate.leaves[j][0]
		var plate:=F.new()
		for s in [-1.,1.]:
			plate.paint(ALLOY,.38,.59)
			for k in 6:plate.box(Vector3(0,-1.92+k*.094,s*.219),Vector3(1.81,.047,.045))
			plate.paint(INK,.31,.38)
			plate.bevel(Vector3(0,.12,s*.221),Vector3(1.61,2.15,.046),Basis.IDENTITY,.016)
			plate.at=Transform3D(Basis(Y,PI if s<0. else 0.),Vector3.ZERO)
			for x:float in [-.737,.737]:
				for y:float in [-.852,1.099]:
					Detail.bolt(plate,Vector3(x,y,.244),.027)
			plate.at=Transform3D.IDENTITY
		# A fixed enamel insert travels with each leaf. Deck on the left,
		# room number on the right, with a rolled frame and corner fixings.
		var centre:=Vector3(0,.18,.284)
		plate.paint(ALLOY,.39,.56)
		plate.bevel(centre-Z*.022,Vector3(1.13,.711,.05),Basis.IDENTITY,.016)
		plate.paint(NAVY,.48,.18)
		plate.bevel(centre,Vector3(1.074,.657,.019),Basis.IDENTITY,.007)
		for x:float in [-.469,.469]:
			for y:float in [-.261,.261]:
				Detail.bolt(plate,centre+Vector3(x,y,.01),.019)
		var code:=("D0" if i<2 else "D1") if j==0 else "%02d"%(i+1)
		preload("res://scripts/vesper/typecase.gd").raised(leaf,code,Kit.Type.ADDRESS,
			centre+Z*.0095,0.,Vector2(.78,.379),.022,Kit.Type.NICKEL,.16,false,64.)
		plate.place(leaf,"Lock",W.lit([]),87.)
	for s in [-1.,1.]:
		f.paint(INK,.35,.48)
		f.box(Vector3(2.71*s,2.44,.22),Vector3(.62,4.88,.48))
		f.paint(ALLOY,.35,.58)
		for j in 6:
			var jamb:=Vector3(s*2.755,.462+j*.748,.52)
			f.paint(ALLOY,.35,.58)
			f.bevel(jamb,Vector3(.428,.69,.277),Basis.IDENTITY,.026)
			if j in [1,2]:Detail.access(f,jamb+Z*.139,.39,.573,NAVY,Basis.IDENTITY,58 if j==1 else -1)
			else:
				for end in [-1.,1.]:Detail.bolt(f,jamb+Vector3(.118*end,0,.139),.023)
		f.paint(c,.29,.15,1.85)
		f.box(Vector3(s*2.48,2.33,.56),Vector3(.075,4.18,.151))
		f.box(Vector3(s*2.206,.023,3.13),Vector3(.063,.021,6.03))
		f.paint(COPPER,.31,.48)
		f.pipe([Vector3(s*3.113,.12,.24),Vector3(s*3.113,4.82,.24),Vector3(s*2.65,5.42,.24)],.071)
		Kit.col_box(n,Vector3(.77,4.78,.75),Vector3(2.81*s,2.39,.31))
	f.paint(INK,.31,.46)
	f.box(Vector3(0,5.374,.546),Vector3(6.48,1.72,.68))
	f.paint(c,.32,.14,1.36)
	f.box(Vector3(0,6.209,.88),Vector3(6.41,.062,.069))
	f.box(Vector3(0,4.56,.532),Vector3(4.36,.091,.151))
	_label(n,NAMES[i],Vector3(0,5.57,.8866),.686,Kit.Type.PORCELAIN,0,130.)
	_label(n,TYPES[i],Vector3(0,4.944,.8866),.26,BONE,0,100.)
	var exit_face:=Vector3(0,5.,-2.119 if i<2 else -1.119)
	_plate(f,exit_face,4.85,.704,c,PI)
	_label(n,"EXIT   /   "+("CONCOURSE" if i<2 else "DOCK CONTROL"),exit_face-Z*.0005,.378,Kit.Type.PORCELAIN,180.,78.,"glass",4.42)
	f.place(n,"Jamb",W.lit([[Vector3(0,3.,2.),9.,c,2.2]]),132.)
	_light(n,Vector3(0,3.8,1.37),c,.85,6.)

func _shell(n:Node3D,i:int):
	var c:Color=ACC[i]
	var f:=F.new()
	var wall:=NAVY.lerp(ACC[i],.056)
	if i==3:wall=Color("8fa6ac")
	if i==2:wall=Color("3d2928")
	if i==5:wall=Color("0d1227")
	var deck:=Mats.sm("hull",{"base_col":wall.lerp(ALLOY,.15),"alt_col":wall,"metal":.48,"scale":.54,"rough":.34,"wear":.35,"groove":1.})
	Kit.solid(n,Vector3(21.,.71,16.22),deck,Vector3(0,-.355,-8.11))
	Kit.col_box(n,Vector3(21.,.56,16.4),Vector3(0,8.79,-8.11))
	Kit.col_box(n,Vector3(21.,8.6,.48),Vector3(0,4.3,-16.26))
	f.paint(INK,.4,.25)
	f.box(Vector3(0,8.75,-8.2),Vector3(21.,.5,16.4))
	f.box(Vector3(0,4.3,-16.29),Vector3(21.,8.6,.54))
	for j in 14:
		f.paint(wall,.44,.31)
		f.box(Vector3(-9.75+j*1.5,4.18,-15.975),Vector3(1.462,8.34,.117))
	for s in [-1.,1.]:
		var ribs:=Kit.col_box(n,Vector3(.61,8.6,16.4),Vector3(s*10.205,4.3,-8.2))
		Kit.box_part(ribs,Vector3(-s*.445,-3.86,-.42),Vector3(.36,.868,14.67))
		f.paint(INK,.46,.59)
		f.box(Vector3(s*10.26,4.3,-8.11),Vector3(.52,8.6,16.22))
		for k in 7:
			f.paint(wall,.42,.29)
			f.paint(wall,.42,.29)
			f.bevel(Vector3(s*9.974,4.14,-2.343-k*2.08),Vector3(.14,8.17,2.04),Basis.IDENTITY,.025)
			if k%2==1:
				Detail.access(f,Vector3(s*9.902,1.73,-2.343-k*2.08),1.16,1.41,wall.darkened(.28),Basis(Y,-s*PI*.5),63)
		f.paint(INK,.41,.48)
		f.box(Vector3(s*9.76,.44,-8.62),Vector3(.36,.868,14.67))
		f.paint(c,.32,.09,1.7)
		f.box(Vector3(s*9.54,.29,-8.62),Vector3(.047,.063,14.71))
		for z in [-2.15,-6.48,-10.89,-15.41]:
			Kit.box_part(ribs,Vector3(-s*.731,-.2,z+8.2),Vector3(.47,7.889,.356))
			f.paint(COPPER if i==2 else ALLOY,.37,.49)
			f.box(Vector3(s*9.474,4.1,z),Vector3(.47,7.889,.356))
			f.box(Vector3(s*8.5,7.181,z),Vector3(.422,2.94,.39),Basis(Z,s*.772))
			f.paint(c,.27,.13,1.18)
			f.box(Vector3(s*8.297,7.024,z),Vector3(.057,2.57,.089),Basis(Z,s*.772))
		f.paint(ALLOY,.31,.47)
		f.rod(Vector3(s*7.32,8.09,-1.),Vector3(s*7.32,8.09,-15.85),.192)
		for j in 4:Detail.pipe_joint(f,Vector3(s*7.32,8.09,-2.15-4.375*j),.192,Z)
		f.paint(c,.34,.13,1.18)
		for z in [-3.4,-7.7,-12.]:
			f.box(Vector3(s*7.25,7.9,z),Vector3(.104,.125,3.73))
		f.paint(COPPER,.32,.54)
		f.box(Vector3(s*2.498,.014,-8.01),Vector3(.078,.025,15.61))
		for k in 5:
			f.paint(c,.25,.12,1.34)
			f.box(Vector3(s*2.36,.021,-1.68-k*2.88),Vector3(.037,.026,1.27))
	f.place(n,"Liner",W.lit([[Vector3(0,6.,-9.),16.,c,1.06]]))
	var goods:int=[Cargo.SEED,Cargo.TOOL,Cargo.REEF,Cargo.GEL,Cargo.CELL,Cargo.TAPE][i]
	Cargo.display(n,[[goods,Vector3(3.86,.01,-1.05)],[Cargo.BOX,Vector3(4.53,.01,-1.08),.26]])
	var dim:=i==2 or i==5
	# A low broad return keeps the threshold legible. The fittings
	# inside each room provide the dominant direction and colour.
	_light(n,Vector3(0,5.97,-4.51),c.lerp(BONE,.54),1.21 if dim else 2.21,12.5)
	_light(n,Vector3(0,6.1,-12.),c,1.24 if dim else 1.87,11.8).light_specular=.056

func _pad(n:Node3D,at:Vector3,title:String,col:Color,action:Callable,custom:=Callable()):
	var f:=F.new()
	f.paint(INK,.4,.5)
	f.bevel(Vector3(0,.16,0),Vector3(1.35,.32,.96),Basis.IDENTITY,.036)
	f.bevel(Vector3(0,.69,-.079),Vector3(.82,.86,.51),Basis.IDENTITY,.027)
	f.bevel(Vector3(0,1.261,-.174),Vector3(.62,.48,.242))
	f.bevel(Vector3(0,1.466,0),Vector3(1.827,.864,.19),Basis(X,-.18),.033)
	f.paint(ALLOY,.33,.63)
	f.box(Vector3(0,1.09,.25),Vector3(1.724,.072,.512))
	var screen:=Basis(X,-.18)
	var room:=rooms.find(n)
	var channel:=room
	if room==4 and not meters.is_empty():channel=5+meters.size()
	preload("res://scripts/prop_print.gd").display(f,channel,Vector3(0,1.466,0)+screen.z*.0955,1.63,.681,screen)
	f.paint(col,.29,.19,1.66)
	for s in [-1.,1.]:
		f.box(Vector3(s*.384,.625,.223),Vector3(.039,.63,.037))
	Detail.station(f,col)
	var legend:=Vector3(0,2.069,-.012)
	var has_meter:=room==4 or room==5
	f.paint(NAVY,.39,.54)
	for side:float in [-1.,1.]:
		var mount:=Vector3(.622*side,1.83,-.066)
		f.box(mount+Y*(.338 if has_meter else .114),Vector3(.068,.69 if has_meter else .24,.069))
	_plate(f,legend,1.872,.328,col)
	_label(n,title,at+legend+Z*.00038,.232,col,0.,78.,"glass",1.59)
	if has_meter:_plate(f,Vector3(0,2.512,-.007),1.876 if room==4 else 3.95,.524,col)
	f.paint(col,.29,.19,1.29)
	f.ring(Y*.033,Y,1.042,.023,36,5)
	var face:=W.lit([[Vector3(0,2.,2.),4.,col,1.]],{"panel_faces":instruments.target.get_texture(),"annex_panel":true})
	f.place(n,"Control",face).position=at
	var stand:=Kit.collision_body(n,at)
	Kit.box_part(stand,Y*.16,Vector3(1.35,.32,.96))
	Kit.box_part(stand,Vector3(0,.832,-.079),Vector3(.82,1.23,.51))
	Kit.box_part(stand,Vector3(0,1.09,.25),Vector3(1.724,.085,.512))
	Kit.box_part(stand,Vector3(0,1.466,0),Vector3(1.827,.864,.23),Basis(X,-.18))
	actions.append({"node":n,"spot":at+Y*1.28+Z*.33,"label":custom if custom.is_valid() else func():return title.capitalize(),"use":action})

const Equipment=preload("res://scripts/bay_equipment.gd")
const PAINTS:=[Equipment.ORANGE,Color("13bba0"),Color("e3264a"),Color("6752df"),Color("e4d8b7")]
const FINISH:=["Amber","Lagoon","Coral","Iris","Porcelain"]

func _garden(n:Node3D):
	var f:=F.new()
	var buds:=F.new()
	var rain:=F.new()
	var o:=Vector3(0,0,-10.6)
	f.paint(BONE,.33,.32)
	f.rod(o,o+Y*.85,2.41,2.87,56)
	f.paint(INK,.34,.48)
	f.rod(o+Y*.85,o+Y*.93,2.72,2.72,56)
	f.paint(MINT,.34,.1,1.18)
	for h in [.28,.72,7.16,7.44]:f.ring(o+Y*h,Y,2.46+h*.33 if h<1. else 3.52,.043,64)
	f.paint(ALLOY,.31,.4)
	f.ring(o+Y*7.3,Y,3.53,.123,64)
	var tree:=Kit.collision_body(n,o)
	Kit.tapered_part(tree,Vector3.ZERO,2.41,2.87,.85)
	Kit.cylinder_part(tree,Y*.89,2.72,.08)
	Kit.tapered_part(tree,Y*.91,.5,.88,2.43)
	for s in [-1.,1.]:
		for j in 3:
			var p:=Vector3(s*7.38,0,-4.15-4.25*j)
			f.paint(BONE,.28,.27)
			f.bevel(p+Y*.58,Vector3(2.64,1.16,3.95),Basis.IDENTITY,.056)
			for dz in [-.942,.942]:
				Detail.access(f,p+Vector3(-s*1.32,.596,dz),1.736,.875,ALLOY,Basis(Y,-s*PI*.5),37)
			f.paint(COPPER,.36,.69)
			for edge in [-1.,1.]:
				var pipe:=p+Vector3(edge*1.102,1.245,0)
				f.rod(pipe-Z*1.716,pipe+Z*1.716,.038,-1.,8)
				for m in 6:
					var feed:=pipe+Z*(m-2.5)*.613
					f.rod(feed,feed-X*edge*.209,.018,-1.,6)
					f.rod(feed-X*edge*.209,feed-X*edge*.209-Y*.066,.013,-1.,6)
			f.paint(INK,.42,.2)
			f.box(p+Y*1.17,Vector3(2.38,.09,3.64))
			f.box(p+Y*5.34,Vector3(2.9,.29,3.88))
			f.paint(Color("ffda8e"),.35,.17,2.29)
			for dx in [-.99,0.,.99]:f.box(p+X*dx+Y*5.167,Vector3(.167,.058,3.25))
			f.paint(COPPER,.3,.51)
			for dz in [-1.68,1.68]:f.rod(p+Vector3(s,1,dz),p+Vector3(s,8.49,dz),.077)
			for k in 8:
				var base:=p+Vector3(rng.randf_range(-.91,.91),1.21,rng.randf_range(-1.53,1.53))
				_sprout(f,base,rng.randf_range(.71,2.2),j)
			var bed:=Kit.collision_body(n,p)
			Kit.box_part(bed,Y*.603,Vector3(2.64,1.206,3.95))
			Kit.box_part(bed,Y*5.34,Vector3(2.9,.29,3.88))
			for dz in [-1.68,1.68]:Kit.cylinder_part(bed,Vector3(s,4.25,dz),.077,8.5)
	for k in 14:
		var dir:=X.rotated(Y,k*2.4)
		var a:=o+Y*.91+dir*.29
		var b:=o+Y*(1.48+k*.164)+dir*.74
		var tip:=o+Y*(3.15+k*.213)+dir*(2.06+.81*sin(k))
		f.paint(Color("634233"),.63)
		f.rod(a,b,.225,.131)
		f.rod(b,tip,.135,.048)
		for j in 5:
			var leaf:=tip+Vector3(rng.randf_range(-.82,.82),rng.randf_range(-.31,.53),rng.randf_range(-.82,.82))
			_sprout(f,leaf,.84,k%3)
		var fruit:=tip-Y*.437
		buds.paint(Color("ffaf4f"),.28,.17,1.84)
		buds.ball(fruit,Vector3(.17,.39,.17))
		buds.paint(GOLD,.36,.11,.53)
		buds.rod(tip,fruit,.028)
	for k in 120:
		var a:=X.rotated(Y,k*2.4)*rng.randf_range(1.67,3.42)+Y*rng.randf_range(1.42,7.12)
		rain.paint(ICE,.34,.16,2.1)
		rain.rod(a,a-Y*.21,.013,.004,4)
	petals=buds.place(n,"LanternFruit",W.lit([]))
	petals.visible=false
	spray=rain.place(n,"Irrigation",W.lit([]))
	spray.position=o
	spray.visible=false
	f.place(n,"Orchard",W.lit([[o+Y*5.97,8.,GOLD,3.5],[o+Z*4.+Y*2.,11.,MINT,2.5]]),0.,true)
	# The canopy catches the suspended ring. The two growing beds
	# receive their own continuous light from the existing trays.
	Optics.beam(n,o+Vector3(2.4,7.04,2.52),o+Vector3(-.92,2.61,-.82),
			Color("ffe1a5"),4.95,11.,45.,.64,15.)
	for side: float in [-1.,1.]:
		for z: float in [-4.15,-8.4,-12.65]:
			var grow:=Vector3(side*7.38,5.06,z)
			Optics.strip(n,grow,grow-Y*3.4,Vector2(1.78,3.02),Color("fff1bf"),1.82,6.)

	_pad(n,-Z*5.7,"SEED BANK",MINT,_water,func():return "Harvest a sample" if planted and not sample else "Irrigate the seed bank")

func _sprout(f,base:Vector3,h:float,kind:int):
	var tint:Color=[Color("72b655"),Color("17a683"),Color("a4ca56")][kind]
	f.paint(tint.darkened(.34),.59)
	f.rod(base,base+Y*h,.027,.012,5)
	for j in 6:
		var turn:=Basis(Y,j*2.4+base.z)*Basis(Z,.35+j*.093)
		f.paint(tint.lerp(MINT,.064*j),.44,.02,.22)
		var root:=base+Y*h*(.26+j*.131)
		var tip:=root+turn.x*.68
		f.rod(root,tip,.012,.002,5,false)
		for side in [-1.,1.]:
			var start:int=f._pos.size()
			for k in 8:
				var t:=k/7.
				var width:float=.145*pow(maxf(0.,sin(PI*t)),.82)
				for edge in [0.,1.]:
					var n:Vector3=(turn.y+turn.z*side*edge*.51+turn.x*(t-.45)*.79).normalized()
					var pt:=root+turn*Vector3(t*.681,sin(PI*t)*.064-width*edge*.21,side*edge*width)
					f.paint(tint.lerp(MINT,.034*j).darkened(.12*edge),.55,.02,0.,31)
					f._v(pt,n,Vector2(side*edge,t),Vector2.ONE)
				if k:
					var a:=start+2*k
					f._idx.append_array(PackedInt32Array([a-2,a,a-1,a,a+1,a-1,a-2,a-1,a,a,a-1,a+1]))

func _workshop(n:Node3D):
	var f:=F.new()
	var o:=Vector3(0,0,-10.34)
	var gantry:=F.new()
	for s in [-1.,1.]:
		var a:Vector3=o+s*X*5.46
		f.paint(INK,.33,.45)
		f.box(a+Y*4.22,Vector3(.74,8.44,1.21))
		f.box(a+X*s*2.22+Y*1.04,Vector3(2.93,2.08,9.16))
		f.paint(ALLOY,.28,.67)
		f.rod(a+Z*.74,a+Z*.74+Y*8.45,.133)
		f.truss(Vector3(s*4.,7.37,-2.),Vector3(s*4.,7.37,-15.9),.74,.86,.079,9)
		for j in 8:
			var p:Vector3=a+X*s*2.21+Z*(j-3.5)*1.13
			f.paint(COPPER if j%3 else ALLOY,.42,.34)
			f.bevel(p+Y*2.973,Vector3(2.59,1.72,1.06),Basis.IDENTITY,.039)
			Detail.access(f,p+Vector3(-1.471*s,1.135,0),.975,1.62,NAVY,Basis(Y,-s*PI*.5),58 if j%3==0 else -1)
			f.paint(INK,.36,.43)
			for k in 5:f.box(p+Vector3(-1.31*s,2.39+k*.31,0),Vector3(.13,.068,.83))
			f.paint(GOLD,.31,.16,1.54)
			f.box(p+Vector3(-1.42*s,3.596,0),Vector3(.05,.092,.64))
		gantry.paint(COPPER,.39,.58)
		gantry.box(X*s*5.27,Vector3(.96,.76,1.67))
		gantry.rod(X*s*5.25,X*s*4.14,.21)
		Kit.col_box(n,Vector3(2.93,3.83,9.16),a+X*s*2.22+Y*1.915)
		Kit.col_box(n,Vector3(.88,8.,1.58),a+Y*4.)
	f.paint(INK,.29,.49)
	f.rod(o,o+Y*.426,4.28,4.01,56)
	f.paint(GOLD,.31,.39,1.32)
	f.ring(o+Y*.431,Y,3.83,.038,64)
	for j in 32:
		var dir:=Basis(Y,TAU*j/32.)
		f.box(o+dir.z*4.57+Y*.03,Vector3(.29,.023,.41),dir*Basis(Y,.34))
	gantry.paint(ALLOY,.24,.47)
	gantry.ring(Vector3.ZERO,Y,4.12,.142,42,8,-1.77,1.77)
	gantry.paint(ICE,.24,.18,2.76)
	gantry.ring(Vector3.ZERO,Y,3.99,.034,42,6,-1.77,1.77)
	press=gantry.place(n,"SprayRail",W.lit([]))
	press.position=o+Y*1.11
	# Opposing throws from the trusses keep the white fairing separate
	# from the dark paint and give the hovering skiff a shadow on its pad.
	Optics.beam(n,Vector3(-4.,6.8,-5.62),o+Y*1.4,Color("ffe2b9"),6.55,13.6,38.,.84,15.)
	Optics.beam(n,Vector3(4.,6.8,-13.42),o+Y*1.67,ICE,5.4,12.7,36.).light_specular=.36
	# The paint bay's cold inspection arc picks up the tool drawers.
	_light(n,o+Vector3(2.25,2.61,.26),Color("89ccf8"),1.36,8.52).light_specular=.053
	model=Equipment.skiff(n,true)
	finishes[0]=model.get_node("DuctedLift").mesh
	model.position=o+Y*1.47
	model.scale=Vector3.ONE*.86
	var bay_face:=o+Y*5.95-Z*5.451
	_plate(f,bay_face,6.649,1.307,GOLD)
	f.place(n,"PaintShop",W.lit([[o+Y*6.3,10.,GOLD,3.5]]))
	Kit.tapered_part(Kit.collision_body(n,o),Vector3.ZERO,4.28,4.01,.426)
	Equipment.skiff_contacts(model)
	_label(n,"PIPIT    /    03",bay_face+Z*.00061,.878,GOLD)
	_pad(n,-Z*5.36,"LIVERY",GOLD,_paint,func():return "Paint Pipit   /   "+FINISH[(paint+1)%FINISH.size()])

func _reef(n:Node3D):
	var f:=F.new()
	var o:=Vector3(0,0,-11.37)
	f.paint(Color("063b53"),.41,.21,.49)
	f.box(o-Z*4.22+Y*4.12,Vector3(19.24,8.12,.49))
	f.paint(COPPER,.29,.47)
	for h in [.57,7.91]:
		f.box(o+Y*h,Vector3(19.65,1.15,.62))
		f.paint(GOLD,.32,.18,1.7)
		f.box(o+Y*h+Z*.322,Vector3(19.73,.037,.062))
		f.paint(COPPER,.29,.47)
	for j in 7:
		var x:float=3.14*(j-3)
		f.rod(o+X*x,o+X*x+Y*8.21,.081)
		for y in [1.18,3.14,5.63,7.28]:Detail.pipe_joint(f,o+X*x+Y*y,.081,Y)
		if j in [1,3,5]:Detail.access(f,o+Vector3(x,.587,.316),1.626,.76,NAVY,Basis.IDENTITY,38)
		f.paint(ICE,.34,.12,1.8)
		f.box(o+X*x+Vector3(0,7.54,-1.95),Vector3(2.11,.055,2.17))
		f.paint(COPPER,.29,.47)
	for j in 67:
		var a:=o+Vector3(rng.randf_range(-9.5,9.5),.41,rng.randf_range(-3.69,-.56))
		f.paint(Color("155463"),.62)
		f.ball(a,Vector3(.89,rng.randf_range(.51,1.11),.72),10,6)
		var coral:Color=[Color("ff655b"),Color("53c3b6"),Color("de94ed"),GOLD][j%4]
		f.paint(coral,.45,.18,.55)
		var fork:=a+Y*rng.randf_range(.97,1.94)
		f.rod(a,fork,.177,.109,6)
		for i in 5:
			var tip:=fork+X*(i-2)*.27+Y*rng.randf_range(.31,1.21)
			f.rod(fork,tip,.087,.038,6)
			f.ball(tip,Vector3(.086,.21,.091),7,4)
	f.paint(ICE,.28,.1,1.23)
	for k in 164:
		var p:=o+Vector3(rng.randf_range(-9.1,9.1),rng.randf_range(1.51,7.18),rng.randf_range(-3.9,-.26))
		f.ball(p,Vector3.ONE*rng.randf_range(.009,.051),6,4)
	var facing:=[]
	for s:float in [-1.,1.]:
		for j in 2:
			var a:=Vector3(7.36*s,0,-4.33-j*4.03)
			f.paint(OAK,.43,.19)
			f.box(a+Y*.39,Vector3(3.78,.78,3.63))
			f.paint(Color("932e2b"),.44)
			for k in 6:
				var seat:=a+Vector3(.69*s,.816,k*.585-1.47)
				var start:=a+Z*(k*.585-1.47)
				facing.append(Transform3D(Basis(Y,PI if s<0 else 0.),start))
				f.paint(Color("62272b"),.54)
				f.bevel(a+Vector3(s*1.47,1.086,k*.585-1.47),Vector3(.446,1.88,.561),Basis(Z,-s*.16),.088)
				f.bevel(seat,Vector3(1.389,.26,.561),Basis.IDENTITY,.046)
				f.paint(Color("b55c3b"),.51)
				f.rod(seat-X*.694*s-Z*.23,seat-X*.694*s+Z*.23,.009,-1.,6)
				for side:float in [-1.,1.]:
					var edge:=start+Z*side*.269
					f.paint(Color("a25442"),.61)
					f.rod(edge+Vector3(s*1.207,.946,0),edge+Vector3(s*1.378,1.963,0),.009,-1.,7)
					f.rod(edge+Vector3(s*.048,.927,0),edge+Vector3(s*1.199,.927,0),.009,-1.,7)
				for y:float in [1.249,1.731]:
					var button:=start+Vector3(s*(1.205+.16*(y-1.086)),y,0)
					f.paint(Color("48191b"),.56)
					f.ball(button,Vector3(.023,.038,.038),10,6)
					f.paint(COPPER,.29,.58)
					f.ring(button-X*s*.011,X,.026,.004,12,5)
			var table:Vector3=a-X*s*.97+Y*1.441
			f.paint(OAK,.46,0.,0.,F.TIMBER)
			f.rod(table,table+Y*.018,1.007,-1.,32)
			f.paint(COPPER,.31,.68)
			f.ring(table-Y*.026,Y,1.022,.016,32,5)
			Cargo.display(n,[[Cargo.TEA,table+Vector3(.33*s,.018,.4)],[Cargo.PLATE,table+Vector3(.31*s,.018,-.38)]])
			f.paint(COPPER,.28,.54)
			f.rod(a-X*s*.97,a-X*s*.97+Y*1.34,.132)
			f.rod(a-X*s*.97+Y*1.34,a-X*s*.97+Y*1.44,1.02,1.02,28)
			f.rod(a-X*s*.97+Y*5.29,a-X*s*.97+Y*8.5,.035)
			f.rod(a-X*s*.97+Y*4.52,a-X*s*.97+Y*5.29,.78,.12,28)
			f.paint(GOLD,.33,.14,2.21)
			f.ball(a-X*s*.97+Y*4.57,Vector3(.51,.29,.51))
			Optics.beam(n,a-X*s*.97+Y*4.17,table+X*s*.48,Color("ffc887"),3.34,5.97,41.)
			var booth:=Kit.collision_body(n,a)
			Kit.box_part(booth,Y*.39,Vector3(3.78,.78,3.63))
			Kit.box_part(booth,Vector3(.69*s,.816,0),Vector3(1.389,.26,3.49))
			Kit.box_part(booth,Vector3(s*1.47,1.086,0),Vector3(.446,1.88,3.49),Basis(Z,-s*.16))
			Kit.cylinder_part(booth,-X*s*.97+Y*.67,.132,1.34)
			Kit.cylinder_part(booth,-X*s*.97+Y*1.39,1.02,.1)
	var glass:StandardMaterial3D=get_parent().glass_mat.duplicate()
	glass.roughness=.24
	glass.metallic=.04
	glass.metallic_specular=.07
	Kit.solid(n,Vector3(19.91,8.,.059),glass,o+Y*4.,Vector3.ZERO,0.)
	preload("res://scripts/relay_upholstery.gd").install(n,facing)
	Optics.strip(n,o+Y*4.12+Z*.55,o+Y*.86+Z*5.6,Vector2(13.2,4.),Color("69dbff"),3.43,10.)
	f.place(n,"Seabed",W.lit([[o+Y*6.,10.,ICE,3.67]]))
	var shoal:=[]
	for k in 3:
		var g:=F.new()
		var c:Color=[GOLD,Color("ff7e60"),MINT][k]
		g.paint(c,.27,.26,.92)
		g.ball(Vector3.ZERO,Vector3(.45,.207,.088),14,8)
		g.rod(-X*.69,-X*.32,.195,.033,3)
		g.paint(BONE,.32,.27,.85)
		g.ball(-X*.16,Vector3(.066,.213,.095),8,6)
		g.paint(INK,.38)
		g.ball(X*.27+Y*.045,Vector3(.046,.046,.083),8,5)
		shoal.append(g.place(n,"ButterflyFish",W.lit([])))
		fish.append(shoal[k])
	for k in 21:
		var child:Node3D=shoal[k%3].duplicate()
		n.add_child(child)
		fish.append(child)
	var feed:=F.new()
	feed.paint(GOLD,.37,.04,1.44)
	for k in 58:feed.ball(Vector3(rng.randf_range(-1.61,1.61),rng.randf_range(-.66,.66),rng.randf_range(-.67,.67)),Vector3.ONE*.035,5,3)
	flakes=feed.place(n,"Plankton",W.lit([]))
	flakes.visible=false
	_pad(n,-Z*7.43,"REEF FEEDER",ICE,_feed)

func _clinic(n:Node3D):
	var f:=F.new()
	var o:=Vector3(0,0,-10.68)
	f.paint(BONE,.34,.1)
	f.bevel(o+Y*.56,Vector3(3.25,1.12,6.57),Basis.IDENTITY,.073)
	for side in [-1.,1.]:
		for k in 4:
			Detail.access(f,o+Vector3(side*1.625,.607,(k-1.5)*1.566),1.445,.797,ALLOY,Basis(Y,-side*PI*.5),55 if k==1 else -1)
	Detail.access(f,o+Vector3(0,.562,3.285),2.91,.846,NAVY,Basis.IDENTITY,55)
	f.paint(NAVY,.29,.54)
	f.box(o+Y*1.15,Vector3(2.16,.25,5.71))
	f.paint(Color("24aeab"),.54)
	for j in 10:
		var pad:=o+Vector3(0,1.39,j*.49-2.2)
		f.paint(Color("23877f"),.56)
		f.bevel(pad,Vector3(1.54,.23,.47),Basis.IDENTITY,.047)
		f.paint(Color("94c2ba"),.64)
		for s in [-1.,1.]:f.rod(pad+X*s*.765-Z*.19,pad+X*s*.765+Z*.19,.008,-1.,6)
	f.paint(BONE,.47)
	f.ball(o+Y*1.573-Z*1.82,Vector3(.59,.168,.46))
	var couch:=Kit.collision_body(n,o)
	Kit.box_part(couch,Y*.56,Vector3(3.25,1.12,6.57))
	Kit.box_part(couch,Y*1.15,Vector3(2.16,.25,5.71))
	Kit.box_part(couch,Y*1.39,Vector3(1.54,.23,4.88))
	for s in [-1.,1.]:
		var a:Vector3=o+X*s*1.53
		f.paint(ICE,.24,.12,1.87)
		f.rod(a+Y*1.15-Z*3.12,a+Y*1.15+Z*3.12,.042)
		for k in 4:
			var p:=Vector3(s*7.41,0,-4.22-k*2.81)
			f.paint(BONE,.33,.12)
			f.rod(p,p+Y*1.07,1.24,1.13,24)
			f.rod(p+Y*5.24,p+Y*6.4,1.16,1.21,24)
			f.paint(NAVY,.38,.47)
			f.rod(p+Y*1.07,p+Y*5.24,1.01,1.01,24)
			f.rod(p+Y*6.31,p+Y*8.5,.384)
			f.paint(MINT,.28,.08,1.29)
			for j in 3:f.ring(p+Y*(1.21+j*1.934),Y,1.049,.036)
			f.paint(ICE,.22,.13,.84,F.SCREEN)
			f.panel(p-X*s*1.021+Y*2.7,Vector2(1.08,1.98),Basis(Y,-s*PI*.5))
			Detail.tank(f,p,s)
			var tank:=Kit.collision_body(n,p)
			Kit.tapered_part(tank,Vector3.ZERO,1.24,1.13,1.07)
			Kit.cylinder_part(tank,Y*3.155,1.04,4.17)
			Kit.cylinder_part(tank,Y*5.82,1.2,1.16)
		f.paint(INK,.4,.19)
		f.box(Vector3(s*4.36,3.91,-15.7),Vector3(3.78,4.63,.34))
		for row in 3:
			preload("res://scripts/prop_print.gd").display(f,[12,3,10][row],Vector3(s*4.36,3.88+(row-1)*1.46,-15.5),3.45,1.376)
	f.paint(RED,.34,.2,1.46)
	for size_ in [Vector3(.57,2.05,.19),Vector3(2.05,.57,.19)]:f.box(Vector3(0,5.83,-15.71),size_)
	# Light the patient from the port ceiling rail and carry a narrow
	# teal return along the instrument bed.
	Optics.beam(n,Vector3(-7.17,7.69,-7.7),o+Y*1.42,Color("e8faff"),7.16,15.,35.,.86,15.)
	Optics.strip(n,o+Vector3(1.61,1.12,0.),o+Vector3(2.47,.04,0.),Vector2(5.9,.071),ICE,.65,2.9)
	f.place(n,"Isolation",W.lit([[o+Y*5.,10.,BONE,2.5]]),0.,true)
	var g:=F.new()
	g.paint(BONE,.3,.15)
	g.ring(Vector3.ZERO,Z,1.89,.39,52,10)
	g.paint(INK,.24,.37)
	g.ring(Z*.29,Z,1.83,.137,52)
	g.paint(MINT,.32,.18,2.75)
	g.ring(Z*.37,Z,1.79,.067,52)
	for j in 40:
		var turn:=Basis(Z,j*PI*.05)
		g.box(turn.y*1.544+Z*.189,Vector3(.061,.153,.155),turn)
	scanner=g.place(n,"Tomograph",W.lit([]))
	scanner.position=o+Y*2.57-Z*2.59
	var gantry:=AnimatableBody3D.new()
	gantry.sync_to_physics=false
	scanner.add_child(gantry)
	# Tangent sections leave the bore open, even while the ring is moving.
	for j in 24:
		var turn:=Basis(Z,TAU*j/24.)
		Kit.box_part(gantry,turn.y*1.89,Vector3(.55,.77,.793),turn)
	_pad(n,-Z*5.78,"DIAGNOSTICS",MINT,_scan,func():return "Sequence seed sample" if sample and not analysed else "Run diagnostics")

func _plant(n:Node3D):
	var f:=F.new()
	var o:=Vector3(0,4.06,-13.48)
	var axis:=Basis(X,PI*.5)
	f.paint(INK,.41,.39)
	f.rod(o-2.*Z,o-Z*.24,3.91,3.91,64)
	Impeller.blades(f,o+Z*.024,axis,3.12,27,-1.,true)
	f.paint(NAVY,.34,.57)
	f.turned(o,[Vector2(3.91,-.24),Vector2(3.9,.34),Vector2(3.78,.49),
		Vector2(3.66,.542),Vector2(3.23,.542),Vector2(3.12,.506),Vector2(3.09,.462)],72,axis)
	f.turned(o,[Vector2(3.09,-.24),Vector2(3.09,.462)],72,axis,true)
	f.paint(ALLOY,.29,.71)
	f.ring(o+Z*.51,Z,3.15,.055,72)
	f.ring(o+Z*.54,Z,3.74,.041,72)
	f.rod(o-Z*.22,o+Z*.29,.84,.81,48)
	for j in 18:
		var turn:=Basis(Z,j*TAU/18.)
		var p:=o+turn.y*3.45+Z*.542
		f.paint(COPPER,.39,.74)
		f.bevel(p,Vector3(1.13,.315,.063),turn,.024)
		f.paint(INK,.52,.43)
		f.box(p+Z*.037,Vector3(.672,.142,.026),turn)
		for s in [-1.,1.]:
			var bolt:Vector3=p+turn.x*s*.458
			f.rod(bolt+Z*.029,bolt+Z*.081,.057,.049,6)
		if j%3==0:
			f.paint(GOLD,.33,.09,1.06)
			f.box(p+Z*.052,Vector3(.579,.082,.012),turn)
		else:
			f.paint(ALLOY,.38,.68)
			for k in 7:
				f.box(p+Z*.052+turn.x*(k-3.)*.082,Vector3(.03,.117,.015),turn)
	for s in [-1.,1.]:
		for j in 5:
			var a:=Vector3(s*(8.68-j*.86),.7,-13.62)
			f.paint(COPPER if j%2 else ALLOY,.28,.59)
			f.pipe([a,a+Y*(6.16-j*.477),a+Vector3(0,6.87-j*.477,.72),Vector3(a.x,7.57-j*.477,-1.17)],.321,12)
			f.paint(INK,.41,.34)
			for h in [1.6,3.57,5.24]:
				if h<6.16-j*.477:Detail.pipe_joint(f,a+Y*h,.321,Y)
			f.paint(RED,.3,.16,1.99)
			f.ring(a+Y*1.57,Y,.419,.039)
		f.paint(INK,.34,.44)
		f.box(Vector3(s*6.83,.6,-13.71),Vector3(5.66,1.19,3.62))
	f.paint(ALLOY,.28,.56)
	for k in 13:
		var a:=Vector3((k-6)*1.56,0,-10.25)
		f.rod(a,a+Y*1.27,.064)
	for h in [.41,.77,1.21]:
		f.rod(Vector3(-9.71,h,-10.25),Vector3(9.71,h,-10.25),.063)
	Kit.col_box(n,Vector3(19.91,1.33,.16),Vector3(0,.66,-10.25))
	Kit.col_box(n,Vector3(19.91,8.,3.83),Vector3(0,4.,-13.94))
	Optics.beam(n,Vector3(7.16,7.68,-7.7),o+Z*1.2,Color("ffc699"),7.15,15.6,34.,.61,15.)
	Optics.beam(n,Vector3(-7.16,7.68,-7.7),Vector3(-3.4,1.,-7.),Color("bddfff"),3.55,11.27,41.)
	f.place(n,"PowerBus",W.lit([[o+Z*3.,12.,RED,3.6]]),0.,true)
	var g:=F.new()
	Impeller.blades(g,Vector3.ZERO,axis,3.035,19,1.)
	Impeller.hub(g,Vector3.ZERO,axis,3.035,COPPER)
	g.paint(BONE,.47,.19)
	# A single painted index on the hub makes acceleration legible.
	g.ring(Z*.704,Z,.182,.018,14,5,.2,2.3)
	g.box(Vector3(0,.37,.648),Vector3(.064,.184,.032),Basis(X,-.42))
	turbine=g.place(n,"Generator",W.lit([[Z*4.,7.,Color("ffd6a1"),1.18]],{"wear":.31,"grime":.23}))
	turbine.position=o+Z*.49
	for j in 3:
		var p:=Vector3((j-1)*4.,0,-6.54)
		_pad(n,p,"BUS   "+["A","B","C"][j],GOLD,_tune.bind(j),_meter.bind(j))
		meters.append(_label(n,"0  /  "+str(WANTED[j]),p+Y*2.512-Z*.00662,.391,GOLD,0.,78.,"led",1.544))
		accent_lights.append(_light(n,p+Vector3(0,2.7,.24),GOLD,1.2,5.5))

func _sky(n:Node3D):
	var f:=F.new()
	var o:=Vector3(0,0,-10.87)
	f.paint(Color("05091c"),.84)
	f.box(Vector3(0,4.23,-15.79),Vector3(19.36,8.37,.36))
	f.rod(o,o+Y*.61,4.18,3.67,64)
	f.paint(ACC[5],.34,.18,1.4)
	for k in 5:
		f.ring(o+Y*(.61-k*.128),Y,3.68+k*.13,.019,64,5)
		f.ring(o+Y*.624,Y,.88+k*.61,.015,64,5)
	for j in 510:
		var p:=Vector3(rng.randf_range(-9.38,9.38),rng.randf_range(.28,8.24),rng.randf_range(-15.57,-14.35))
		f.paint(ICE.lerp(GOLD,rng.randf()),.4,.07,2.67)
		f.ball(p,Vector3.ONE*rng.randf_range(.007,.039),5,3)
	for s in [-1.,1.]:
		var p:Vector3=o+X*s*6.65
		f.paint(COPPER,.28,.5)
		f.rod(p,p+Y*7.42,.088)
		f.ring(p+Y*4.82,Z,1.18,.051,40)
		f.ring(p+Y*4.82,X.rotated(Y,.65),1.167,.036,40)
		f.paint(ACC[5],.32,.17,1.64)
		f.ball(p+Y*4.82,Vector3.ONE*.31)
		f.rod(p,p+Y*.52,.79,.46,24)
		var spindle:=Kit.col_cylinder(n,.09,7.42,p+Y*3.71)
		Kit.tapered_part(spindle,-Y*3.71,.79,.46,.52)
	Detail.projector(f,o)
	# The planet is self-lit. Let the projection spill onto the brass
	# base without putting a second highlight across the globe.
	Optics.strip(n,o+Y*1.51,o,Vector2(3.6,3.6),Color("96bdff"),1.37,5.2)
	for s: float in [-1.,1.]:
		Optics.beam(n,Vector3(7.16*s,7.69,-7.7),o+X*s*6.65+Y*1.31,Color("d4bcff"),2.94,10.,31.)
	f.place(n,"Orrery",W.lit([[o+Y*2.,8.,ICE,1.51]]))
	Kit.tapered_part(Kit.collision_body(n,o),Vector3.ZERO,4.18,3.67,.61)
	for j in [1,2,3]:
		var globe:=_node(n,"Projection"+str(j),o+Y*4.39-X*.01)
		Atlas.planet(globe,j)
		globe.scale=Vector3.ONE*(2.37 if j==3 else 3.08)/Atlas.RADII[j]
		globe.visible=j==1
		planets.append(globe)
	readout=_label(n,"",Vector3(0,2.512,-5.67662),.249,ACC[5],0.,78.,"led")
	_project()
	_pad(n,-Z*5.67,"SURVEY",ACC[5],_next_planet)

func _promenade():
	# Read from both the lift and the walkway. Leave the central sight line clear.
	for upper in [true,false]:
		var n:=_node(self,"Wayfinding",Vector3(0,-155 if upper else -205,202 if upper else 132))
		var f:=F.new()
		for side in [-1.,1.]:
			var o:=Vector3(side*7.6,5.92,0)
			var j:int=(2 if side<0 else 4) if upper else (0 if side<0 else 1)
			f.paint(INK,.33,.48)
			f.box(o,Vector3(11.36,1.46,.38))
			f.paint(ALLOY,.32,.58)
			for dx in [-4.88,4.88]:
				f.rod(o+X*dx,o+X*dx+Y*(7.08 if upper else 18.08),.06)
			f.paint(ACC[j],.28,.17,1.48)
			f.box(o+Y*.72,Vector3(11.23,.071,.49))
			var text:String=(NAMES[j]+"     /     "+NAMES[j+1]) if upper else TYPES[j]
			for face in [-1.,1.]:
				var line:String=("LEFT TO " if side*face<0 else "RIGHT TO ")+text
				_label(n,line,o+Z*face*.1906,.49,ACC[j],180. if face<0 else 0.,92.,"glass",10.96)
		f.place(n,"Rails",W.lit([]),109.)

func _gallery_details():
	# Continuous cable racks and light strips run out from the transfer hall.
	var n:=_node(self,"DockControl",Vector3(0,-155,192))
	var bay:=0
	for s in [-1.,1.]:
		var f:=F.new()
		f.paint(NAVY,.33,.44)
		f.box(Vector3(s*37.,9.15,1.12),Vector3(68.,1.15,2.18))
		# a duct is lengths of folded sheet with a flange at each end and a crease to stiffen the middle
		for j in 36:f.box(Vector3(s*(3.06+1.886*j),9.15,1.12),Vector3(.052,1.23,2.26))
		for j in 5:
			f.paint(COPPER if j==1 else ALLOY,.29,.6)
			f.rod(Vector3(s*3.,8.91,2.56+j*.49),Vector3(s*71.,8.91,2.56+j*.49),.168)
		for j in 12:
			var x:float=s*(5.2+5.66*j)
			f.paint(INK,.33,.44)
			f.box(Vector3(x,8.74,3.41),Vector3(.24,.54,2.84))
			f.box(Vector3(x,11.3,4.52),Vector3(.19,3.27,.25))
			f.paint(ALLOY,.32,.47)
			f.truss(Vector3(x,11.5,.05),Vector3(x,11.5,16.8),.48,.74,.062,9)
			f.paint(ICE,.32,.17,1.19)
			f.box(Vector3(x,8.41,3.47),Vector3(.087,.162,2.26))
			f.box(Vector3(x,11.05,9.84),Vector3(.122,.128,6.23))
		for j in [6.5,11.,23.,27.5,32.,36.5,41.,54.,65.]:
			var x:float=s*j
			var o:=Vector3(x,4.25,.133)
			f.paint(NAVY,.39,.47)
			f.box(o,Vector3(4.38,8.39,.24))
			f.paint(INK,.32,.57)
			f.box(o+Z*.128,Vector3(3.83,2.43,.13))
			preload("res://scripts/prop_print.gd").display(f,13+int(j)%3,o+Z*.207,3.63,2.17)
			for h in [-1.,1.]:
				f.paint(ALLOY,.3,.56)
				for k in 8:
					f.box(o+Y*h*(1.64+k*.16)+Z*.141,Vector3(3.63,.083,.103))
				f.paint(COPPER,.28,.49)
				f.rod(o+X*h*2.073-Y*4.,o+X*h*2.073+Y*4.,.111)
				f.paint(ICE,.28,.14,1.42)
				f.box(o+Y*h*3.23+Z*.181,Vector3(2.28,.047,.051))
		for i in ([2,3] if s<0 else [4,5]):
			var x:float=AT[i].x
			var c:Color=ACC[i]
			for h in [-1.,1.]:
				f.paint(INK,.35,.47)
				f.box(Vector3(x+3.87*h,4.19,.18),Vector3(.72,8.38,.37))
				f.paint(c,.26,.19,1.24)
				f.box(Vector3(x+3.87*h,4.19,.399),Vector3(.127,7.62,.073))
				f.box(Vector3(x+2.21*h,.004,7.09),Vector3(.061,.006,2.19))
			f.paint(c,.3,.13,1.18)
			f.box(Vector3(x,.004,8.13),Vector3(4.47,.006,.049))
			for k in 16:
				var dist:=absf(x)-13.+k*1.81
				if dist<5. or dist>62.:continue
				f.box(Vector3(s*dist,.004,10.8),Vector3(1.7,.006,.061))
			_light(n,Vector3(x,6.37,4.72),c.lerp(BONE,.59),1.88,10.8).light_specular=.076
		# Dock, flight, access and cargo displays on the control desks.
		var faces := [[10,13,15],[4,6,9],[15,13,7],[10,6,4]]
		for i in 4:
			var x:float=s*(i+1)*16.
			f.paint(INK,.38,.58)
			var centre:=Vector3(x,1.41,12.44)
			var pitch:=Basis(X,-.33)
			f.box(centre,Vector3(5.87,.971,.291),pitch)
			Kit.col_box(n,Vector3(5.87,.971,.291),Vector3(x,1.41,12.44),Vector3(-18.91,0,0))
			# Offset the face in the housing's local frame. The old
			# world-space offset buried the prints in the tilted bezel.
			for k in 3:
				var face:=centre+pitch*Vector3((k-1)*1.86,.025,-.151)
				preload("res://scripts/prop_print.gd").display(f,faces[i][k],face,1.75,.72,pitch*Basis(Y,PI))
		f.place(n,"ControlRack",W.lit([[Vector3(s*16.,5.36,7.),23.,ICE,2.],[Vector3(s*48.,5.36,7.),23.,ICE,2.]]),116.)
	var chart:=F.new()
	chart.paint(NAVY,.32,.46)
	chart.bevel(Y*-.064,Vector3(4.87,.204,1.491),Basis.IDENTITY,.031)
	chart.paint(INK,.4,.21)
	chart.bevel(Y*.019,Vector3(4.74,.04,1.402),Basis.IDENTITY,.006)
	for side:float in [-1.,1.]:
		chart.paint(ALLOY,.34,.62)
		chart.bevel(Vector3(side*1.648,-.613,0),Vector3(.192,.994,1.135))
		chart.box(Vector3(side*1.064,.57,-.639),Vector3(.065,1.19,.077))
	var chart_title:=Vector3(0,1.255,-.554)
	_plate(chart,chart_title,2.644,.487,ICE)
	for j in 2:
		var z:float=j*.93-.41
		chart.paint(ICE,.28,.13,.51)
		chart.box(Vector3(0,.054,z),Vector3(3.68,.045,.042))
		for k in range(j*2,2+j*4):
			var x:float=AT[k].x*.029
			chart.paint(ACC[k],.36,.08,.54)
			chart.ring(Vector3(x,.087,z),Y,.155,.016,24)
			chart.rod(Vector3(x,.059,z),Vector3(x,.52,z),.018,.018,6)
			chart.paint(NAVY,.35,.5)
			chart.bevel(Vector3(x,.566,z),Vector3(.27,.192,.277),Basis.IDENTITY,.023)
			chart.paint(ACC[k],.36,.08,.69)
			chart.box(Vector3(x,.666,z),Vector3(.234,.022,.242))
			chart.box(Vector3(x,.575,z+.14),Vector3(.174,.022,.009))
		var legend:=Vector3(-2.116,.44-j*.242,z)
		chart.paint(ALLOY,.33,.58)
		chart.rod(legend-Z*.032-Y*(legend.y-.037),legend-Z*.032,.021,-1.,7)
		_plate(chart,legend,.48,.247,ICE)
		_label(n,"D"+str(j),Vector3(-30,1.11,5.)+legend+Z*.00038,.216,ICE)
	chart.place(n,"Map",W.lit([])).position=Vector3(-30,1.11,5.)
	_label(n,"DECK CHART",Vector3(-30,1.11,5.)+chart_title+Z*.00038,.31,ICE,0.,78.,"glass")

func connect_rooms(s):
	shore=s
	for a in actions:shore.ch.add_use(a.node.to_global(a.spot),a.label,a.use,2.9)
	shore.ch.add_use(to_global(Vector3(-30,-153.5,197)),func():return "Deck chart  /  find a room",_open_chart,3.74)

func _open_chart():
	shore._say([directory()])

func directory()->Dictionary:
	var names:=[]
	var branches:=[]
	for j in 6:
		var deck:String="D0" if j<2 else "D1"
		var title:String=deck+"   /   "+NAMES[j]
		names.append(title+"    ·    "+TYPES[j].capitalize())
		branches.append([{"call":_guide.bind(j,title)}])
	return {"choice":names,"then":branches}

func _guide(j:int,title:String):
	shore.hud.marker={"pos":to_global(AT[j]+Y*2.9),"label":title,"dist":true}
	_notice("Concourse  /  "+GOALS[j] if j<2 else "Dock control gallery  /  "+GOALS[j])

func _notice(t:String):
	shore.hud.show_hint(t,4.)
	shore.game.sfx.play("select",-7.,1.12)

func _water():
	if watering>0.:return
	if planted and not sample:
		sample=true
		petals.visible=false
		shore._job("culture","Take the seed sample to Vitals  /  D1")
		_notice("Sample sealed. Take the lift to Dock Control and visit Vitals.")
		return
	watering=2.45
	spray.visible=true
	_notice("Irrigation started. Watch the canopy.")

func _paint():
	paint=(paint+1)%PAINTS.size()
	# Only the static hull changes. Keep the live flight rig and rotor state.
	if not finishes.has(paint):finishes[paint]=Equipment.skiff_hull(PAINTS[paint]).mesh()
	for rig in [model,shore.ops.shuttle]:rig.get_node("DuctedLift").mesh=finishes[paint]
	_notice("Pipit 03   /   "+FINISH[paint]+" finish applied in the hangar.")

func _feed():
	if feeding>0.:return
	feeding=8.
	flakes.visible=true
	_notice("Plankton released. The shoal is gathering at the feeder.")

func _scan():
	if scanning>0.:return
	scanning=3.6
	_notice("Sequencing sample..." if sample and not analysed else "Running a scanner self-test...")

func _meter(j:int)->String:
	if linked:return "Grid stabilised"
	return "Bus %s   /   %d Hz   ·   target %d Hz"%[["A","B","C"][j],grid[j],WANTED[j]]

func _tune(j:int):
	if linked:return
	grid[j]=(grid[j]+1)%4
	var c:Color=MINT if grid[j]==WANTED[j] else GOLD
	Kit.Type.update(meters[j],"%d  /  %d"%[grid[j],WANTED[j]])
	meters[j].modulate=c
	accent_lights[j].light_color=c
	if grid==WANTED:
		linked=true
		shore._earn(160)
		_notice("All three buses in phase. Generator online.   +160 cr")
	else:
		_notice("Match all three frequencies. Each switch cycles from 0 to 3 Hz.")

func _project():
	var data:Array=preload("res://scripts/star_chart.gd").BODIES[world+1]
	for i in 3:planets[i].visible=i==world
	Kit.Type.update(readout,data[0].to_upper()+"    /    "+data[1])

func _next_planet():
	world=(world+1)%3
	_project()
	var data:Array=preload("res://scripts/star_chart.gd").BODIES[world+1]
	_notice(data[0]+"   /   "+data[3]+"   ·   "+data[5])

func _school(dt:float):
	feeding=maxf(0.,feeding-dt)
	var blend:=smoothstep(0.,1.76,minf(feeding,8.-feeding))
	flakes.visible=feeding>0.
	flakes.position=Vector3(0,2.43+feeding*.55,-13.34)
	if not rooms[2].visible:return
	for j in fish.size():
		var t:=clock*(.21+.044*(j%4))+j*2.36
		var angle:=t*2.4
		var a:=Vector3(sin(t)*8.26,4.49+1.76*sin(j+t*1.74),-13.47+1.21*cos(t*1.6+j))
		var b:=flakes.position+Vector3(2.02*cos(angle),.81*sin(j+angle),1.03*sin(angle))
		var body:Node3D=fish[j]
		body.position=a.lerp(b,blend)
		body.rotation.y=lerp_angle(body.rotation.y,atan2(-.35*cos(t*1.6+j),lerpf(cos(t),-sin(angle),blend)),1.-exp(-dt*5.))
		body.rotation.z=.18*cos(j+t*1.74)
		body.scale=Vector3.ONE*(.73+.16*(j%4))

func tick(dt:float,at:Vector3):
	clock+=dt
	for i in rooms.size():
		var p:Vector3=at-AT[i]
		var nearby:=absf(p.y)<13. and p.length_squared()<36.*36.
		if rooms[i].visible!=nearby:rooms[i].visible=nearby
		if nearby and p.z< -2.1 and p.z> -16. and absf(p.x)<10.:
			if room_id!=i and shore!=null:
				room_id=i
				_notice(NAMES[i]+"    /    "+GOALS[i])
		elif room_id==i:room_id=-1
	if watering>0.:
		watering=maxf(0.,watering-dt)
		spray.rotation.y+=dt*1.45
		spray.position.y=-fmod(clock*3.1,.92)
		if watering==0.:
			planted=true
			petals.visible=true
			spray.visible=false
			if not sample and room_id==0:_notice("Pods ready. Use the seed bank again to collect a sample.")
	# Stop the revolving exhibit while someone is on the stand. Resume
	# from its last pose so the rotors never sweep through the player.
	var display_offset:=at-AT[1]-model.position
	if rooms[1].visible and Vector2(display_offset.x,display_offset.z).length_squared()>4.52*4.52:
		model.rotate_y(dt*.41)
		press.position.y=2.91+1.71*sin(clock*1.31)
	if feeding>0. or rooms[2].visible:_school(dt)
	if scanning>0.:
		var local:=at-AT[3]
		if absf(local.x)<2.74 and local.z< -6.86 and local.z> -14.63:
			if not scan_held:_notice("Scan paused. Step away from the scanner to resume.")
			scan_held=true
			instruments.refresh()
			return # Interlock until the player steps out of the travel path.
		scan_held=false
		scanning=maxf(0.,scanning-dt)
		scanner.position.z=-13.27+5.13*sin(PI*scanning/3.6)
		if scanning==0.:
			if sample and not analysed:
				analysed=true
				shore._job_done("culture","Seed sample sequenced")
				shore._earn(140)
				_notice("Viable culture confirmed. Sample archived.   +140 cr")
			elif room_id==3:_notice("Diagnostics complete. Scanner ready for a sample from Canopy on D0.")
	if rooms[4].visible:
		speed=move_toward(speed,2.41 if linked else .13+.077*(grid[0]+grid[1]+grid[2]),dt*.67)
		turbine.rotation.z+=dt*speed
	if rooms[5].visible:planets[world].get_child(0).rotation.y+=dt*.076
	instruments.refresh()
