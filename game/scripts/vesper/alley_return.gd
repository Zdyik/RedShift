extends RefCounted
## Factory wet riser, branch box and inspection light at an alley mouth.
## +Z faces into the lane. Six stock fittings are shared between blocks.
const F = preload("res://scripts/relay_forge.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const Avenue = preload("res://scripts/vesper/avenue.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const IRON := Color("7e8583")
const INK := Color("242124")
const NICKEL := Color("b5b3a5")
const BRASS := Color("b6854e")
const OXIDE := Color("744128")
const PALE := Color("c5bd9e")
const BULB := [Color("ffd098"),Color("ffcc84"),Color("d6f5ff")]
const FINISH := [Color("586f76"),Color("8a2d34"),Color("86602e")]
const LENS:=1
const RISER:=2
const ZINC:=3
const RUBBER:=4
const FLEX:=5
const CLOTH:=6
const CAP:=7
var parts := {}
var finish: ShaderMaterial

func install(b: Batch, cell: Vector2i) -> void:
	if not finish:
		finish = ShaderMaterial.new()
		finish.shader = preload("res://shaders/vesper/alley_return.gdshader")
		Avenue.bind_wear(finish)
	var lamps:Image=b.root.get_meta("yard_lights") if b.root.has_meta("yard_lights") else null
	for face in 4:
		var axes := Basis(Y,face*PI*.5)
		for hand: int in [-1,1]:
			var choice := (hash(Vector3i(cell.x,cell.y,face*3+hand))>>3)%3
			var at := Plan.CENTRE+axes*Vector3(-hand*(Plan.MID-14.),.12,-5.)
			# Omit the cabinet where the pressure station reaches the
			# corner. Leave its pipes visible and its valve unobstructed.
			var slot := 4*face+(0 if hand>0 else 3)
			var tight := lamps!=null and absf(lamps.get_pixel(slot,2).a)>Plan.MID-14.-2.8
			# Mirroring the casting is cheaper than loading another set
			# of fasteners. Build the two envelope sizes from the same die.
			var id := Vector2i(choice,int(tight))
			if not parts.has(id): parts[Vector2i(choice,0)] = _assembly(choice)
			var mi := Kit.mi(b.root,parts[id][0],finish,at)
			mi.basis=axes.scaled_local(Vector3(hand,1.,1.))
			mi.visibility_range_end = 45.
			mi.visibility_range_end_margin = 5.
			# Keep the bolt heads, crimp ferrules and chain out of shadows
			# rendered for the next block. No extra material per variant.
			var trim := Kit.mi(mi,parts[id][1],finish)
			trim.visibility_range_end=13.
			trim.visibility_range_end_margin=2.
			trim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var size := Vector3(.49,2.4,.388)
			if b.ground:
				b.ground.disc(at+axes*Vector3(hand*.217,0.,.167),.145)
			b.solid(at+axes*Vector3(hand*.26,1.2,.194),size if face%2==0 else Vector3(size.z,size.y,size.x))
			if tight: continue
			# Existing inspection spot now aims along the door, behind
			# the rain visor. Clear its lip by keeping the source forward.
			var lamp := SpotLight3D.new()
			lamp.position = Vector3(.64,2.292,.446)
			lamp.rotation.x = -1.299
			lamp.scale.x=hand
			lamp.spot_range = 2.89
			lamp.spot_angle = 66.
			lamp.spot_angle_attenuation=1.92
			lamp.light_color = BULB[choice]
			lamp.light_energy = 2.94
			lamp.light_specular=.23
			lamp.light_size=.086
			lamp.light_volumetric_fog_energy = .06
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 9.
			lamp.distance_fade_length = 7.
			mi.add_child(lamp)

# A continuous tube, with the previous radial vector transported through
# each bend. U measures distance along the wire, including curved sections.
func _hose(f:F,path:Array,r:float,steps:=9) -> void:
	# Park the unwrapped enamel seam on the inaccessible wall side.
	var radial:=-Z
	var length:=0.
	for i in path.size():
		var a:Vector3=path[i]
		var direction:Vector3=(path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		if absf(radial.dot(direction))>.993:radial=X
		var binormal:=direction.cross(radial).normalized()
		radial=binormal.cross(direction)
		if i:length+=a.distance_to(path[i-1])
		var start:=f._pos.size()
		for j in steps:
			var t:=j*TAU/steps
			var n:=radial*cos(t)+binormal*sin(t)
			f._v(a+r*n,n,Vector2(length,t*r),Vector2(999.,999.))
		if not i:continue
		for j in steps:
			var u:=start+j
			var v:=start+(j+1)%steps
			f._idx.append_array([u-steps,u,v-steps,v-steps,u,v])

func _curve(path:Array,p:Vector3,q:Vector3,end:Vector3,n:=9):
	var a:Vector3=path.back()
	for i in range(1,n+1):path.append(a.bezier_interpolate(p,q,end,float(i)/n))

func _bolt(f:F,p:Vector3,r:=.014,turn:=Z):
	f.paint(INK,.53,.39)
	f.rod(p-turn*.004,p+turn*r*.23,r*1.42,-1.,12)
	f.paint(NICKEL,.33,.76)
	f.rod(p+turn*r*.23,p+turn*r*.42,r*1.31,-1.,12)
	f.paint(OXIDE,.48,.51)
	f.rod(p+turn*r*.42,p+turn*r*1.14,r,-1.,6)
	f.rod(p+turn*r*1.14,p+turn*r*1.29,r,r*.81,6)
	f.paint(IRON,.44,.64)
	f.rod(p+turn*r*1.29,p+turn*r*1.55,r*.51,r*.445,8)

func _assembly(version:int)->Array:
	var f:=F.new()
	var trim:=F.new()
	var d:=X
	# Repair plate wraps the corner. Separate sacrificial skid strips at
	# barrow height, each fixed through the folded channel.
	f.paint(INK,.53,.43)
	f.bevel(d*.199+Y*.86+Z*.016,Vector3(.398,1.68,.051))
	f.paint(IRON,.41,.58)
	f.bevel(-d*.02-Z*.126+Y*.865,Vector3(.047,1.68,.31))
	for y:float in [.39,.97,1.48]:
		f.paint(INK,.63,.09,0.,RUBBER)
		f.bevel(-d*.052-Z*.122+Y*y,Vector3(.03,.071,.306),Basis.IDENTITY,.008)
		f.paint(PALE,.56,.17)
		f.bevel(-d*.068-Z*.117+Y*(y+.008),Vector3(.007,.029,.21),Basis.IDENTITY,.002)
	for y:float in [.13,.52,1.42,1.62]:
		_bolt(trim,-d*.04-Z*.202+Y*y,.014,-d)
	var foot:=d*.217+Z*.167
	var color:Color=FINISH[version]
	_riser(f,trim,foot,color)
	_cleanout(f,trim,foot+Y*(1.14+.077*version),d,color)
	parts[Vector2i(version,1)] = [Batch.near_mesh(f),Batch.near_mesh(trim)]
	var box:=d*(.678+version*.031)+Y*(1.41-.063*version)
	_inspection(f,trim,d,box,version)
	_flexes(f,trim,d,box,version)
	return [Batch.near_mesh(f),Batch.near_mesh(trim)]

func _riser(f:F,trim:F,foot:Vector3,color:Color):
	# Bend the rain pipe into its wall sleeve with no open mitres.
	var spine:=[foot,foot+Y*5.36]
	for i in range(1,10):
		var a:=i*PI/18.
		spine.append(foot+Y*5.36+.155*(Y*sin(a)-Z*(1.-cos(a))))
	spine.append(foot+Y*5.515-Z*.204)
	f.paint(color,.46,.34,0.,RISER)
	_hose(f,spine,.083,32)
	f.paint(INK,.61,.15,0.,RUBBER)
	f.rod(foot-Y*.004,foot+Y*.011,.145,.144,32)
	f.paint(IRON,.52,.53)
	f.turned(foot,[Vector2(.142,.009),Vector2(.142,.024),Vector2(.136,.032),
			Vector2(.108,.032),Vector2(.102,.045),Vector2(.099,.086),
			Vector2(.106,.092),Vector2(.106,.113),Vector2(.101,.119),Vector2(.081,.119)],36)
	for j in 5:
		_bolt(trim,foot+Y*.03+Basis(Y,j*TAU/5.)*Z*.122,.01,Y)
	for h:float in [.23,.87,1.57,2.78,4.31,5.24]:
		var p:=foot+Y*h
		f.paint(INK,.47,.33,0.,RUBBER)
		f.rod(p-Y*.034,p+Y*.034,.088,-1.,28)
		f.paint(NICKEL,.31,.72)
		f.turned(p,[Vector2(.087,-.028),Vector2(.092,-.028),Vector2(.094,-.025),
			Vector2(.094,.025),Vector2(.092,.028),Vector2(.087,.028)],32)
		for s:float in [-1.,1.]:
			var side:=X*s
			f.paint(OXIDE,.53,.44)
			f.bevel(p+side*.131-Z*.119,Vector3(.068,.102,.097),Basis.IDENTITY,.008)
			f.paint(IRON,.34,.53)
			f.bevel(p+side*.124-Z*.033,Vector3(.081,.053,.089),Basis.IDENTITY,.007)
			_bolt(trim,p+side*.133+Z*.01,.018)
	for y:float in [1.81,1.93,3.9]:
		f.paint(PALE,.54,.18)
		f.rod(foot+Y*y,foot+Y*(y+.059),.084,-1.,32,false)
	f.paint(IRON,.42,.53)
	f.rod(foot+Y*5.515-Z*.175,foot+Y*5.515-Z*.134,.119,.115,20)

func _cleanout(f:F,trim:F,centre:Vector3,d:Vector3,color:Color):
	# Stepped socket, backing flange, gasket, die-cast lid and machined
	# flats. The collar tapers into the full diameter of the vertical pipe.
	var turn:=Basis(X,PI*.5)
	f.paint(color,.45,.46,0.,CAP)
	f.turned(centre,[Vector2(.078,0.),Vector2(.083,.062),Vector2(.089,.078),
			Vector2(.101,.094),Vector2(.124,.095),Vector2(.13,.099),
			Vector2(.13,.117),Vector2(.125,.12),Vector2(.081,.12)],36,turn)
	f.paint(INK,.57,.07,0.,RUBBER)
	f.rod(centre+Z*.119,centre+Z*.13,.124,-1.,32)
	f.paint(IRON,.39,.58,0.,CAP)
	f.turned(centre,[Vector2(.126,.128),Vector2(.13,.131),Vector2(.13,.143),
			Vector2(.127,.149),Vector2(.096,.149),Vector2(.092,.147),Vector2(.081,.141)],40,turn)
	f.paint(BRASS,.38,.63,0.,CAP)
	f.turned(centre,[Vector2(.089,.134),Vector2(.089,.152),Vector2(.085,.158),
			Vector2(.079,.164),Vector2(.078,.166),Vector2(.066,.168),Vector2(.043,.168),
			Vector2(.034,.176)],40,turn)
	f.paint(INK,.48,.48)
	f.ring(centre+Z*.153,Z,.089,.003,40,5)
	f.paint(BRASS,.34,.67)
	f.ring(centre+Z*.168,Z,.068,.003,40,6)
	var head:=centre+Z*.167
	f.rod(head,head+Z*.01,.051,.047,6)
	# Use individual bevelled hex flats. The stamped ridges catch a
	# sliver of light but the front face remains flat and scratched.
	var face:=head+Z*.01
	for j in 6:
		var frame:=Basis(Z,(j+.5)*PI/3.)
		f.bevel(face+frame*Vector3(.0375,0.,.009),Vector3(.007,.046,.021),frame,.002)
	f.rod(face-Z*.002,face+Z*.02,.042,.041,6)
	f.rod(face+Z*.02,face+Z*.023,.041,.037,6)
	for j in 8:
		var angle:float=(j+.5)*TAU/8.
		var bolt:=centre+Z*.149+.11*(X*cos(angle)+Y*sin(angle))
		_bolt(trim,bolt,.0126)
		trim.paint(OXIDE,.46,.69)
		trim.rod(bolt-Z*.04,bolt-Z*.065,.013,-1.,6)
	# Interlocking chain hung on two eyelets outside the hexagonal flats.
	for side:float in [-1.,1.]:
		var p:=centre+d*.089*side-Y*.061+Z*.155
		trim.paint(BRASS,.39,.62)
		trim.rod(p-Z*.012,p+Z*.018,.011,.007,10)
		trim.ring(p+Z*.024,X,.012,.003,12,5)
	trim.paint(IRON,.37,.71)
	for i in 15:
		var a:float=(i/14.-.5)*PI
		var p:=centre+Z*.18+d*(.089*sin(a))-Y*(.071+.089*cos(a))
		var tangent:Vector3=(d*cos(a)+Y*sin(a))
		trim.ring(p,Z if i%2==0 else Z.cross(tangent),.014,.0029,12,5)

func _inspection(f:F,trim:F,d:Vector3,box:Vector3,version:int):
	# The door closes onto a recessed gasket. The upper cover is hinged
	# to the galvanized backplate and projects forward to shed rain.
	f.paint(INK,.43,.42)
	f.bevel(box+Z*.023,Vector3(.482,.796,.058),Basis.IDENTITY,.014)
	f.paint(IRON,.46,.51,0.,ZINC)
	f.bevel(box+Z*.094,Vector3(.428,.666,.146),Basis.IDENTITY,.013)
	f.paint(INK,.6,.08,0.,RUBBER)
	f.bevel(box+Z*.172,Vector3(.422,.652,.016),Basis.IDENTITY,.007)
	f.paint(Color("81969b"),.48,.47,0.,ZINC)
	f.bevel(box+Z*.186,Vector3(.433,.649,.027),Basis.IDENTITY,.012)
	for s:float in [-1.,1.]:
		for edge:float in [-1.,1.]:
			_bolt(trim,box+X*.179*s+Y*.281*edge+Z*.198,.012)
			_bolt(trim,box+X*.204*s+Y*.365*edge+Z*.051,.011)
		var p:=box+X*.126*s+Y*.378+Z*.08
		trim.paint(OXIDE,.46,.39)
		trim.bevel(p-Z*.019,Vector3(.09,.069,.022),Basis.IDENTITY,.005)
		trim.rod(p-X*.051,p+X*.051,.013,-1.,12)
		trim.paint(NICKEL,.36,.74)
		trim.rod(p-X*.017,p+X*.017,.015,-1.,12)
		trim.rod(p-X*.056,p-X*.051,.016,-1.,9)
		for j:float in [-1.,1.]:
			_bolt(trim,p+Y*.018+X*j*.027-Z*.01,.007)
	f.paint(Color("8e9694"),.38,.63,0.,ZINC)
	var visor:=box+Z*.081+Y*.374
	var tilt:=Basis(X,.221)
	f.bevel(visor+tilt.z*.119,Vector3(.503,.015,.247),tilt,.005)
	f.rod(visor+tilt.z*.239-X*.251,visor+tilt.z*.239+X*.251,.009,-1.,9)
	# Punched vent returns with shaded cavities. Turned tumbler below.
	f.paint(INK,.47,.38)
	var grille:=box+Z*.202+Y*.081
	f.bevel(grille,Vector3(.284,.211,.014),Basis.IDENTITY,.006)
	f.paint(IRON,.46,.49,0.,ZINC)
	for j in 6:
		var blade:=grille+Y*(.083-.032*j)
		f.bevel(blade+Z*.013,Vector3(.276,.012,.037),Basis(X,.59),.005)
	var key:=box+Z*.195-Y*.164
	f.paint(INK,.42,.49)
	f.rod(key,key+Z*.01,.043,-1.,24)
	f.paint(BRASS,.38,.59)
	f.rod(key+Z*.01,key+Z*.025,.039,.035,24)
	f.rod(key+Z*.025,key+Z*.03,.023,-1.,20)
	trim.paint(INK,.55,.3)
	trim.bevel(key+Z*.03,Vector3(.006,.033,.003),Basis(Z,.104),.001)
	# A small gooseneck carries the porch light above the wiring.
	var lamp:=d*.64+Y*2.43+Z*.204
	f.paint(INK,.43,.46)
	f.bevel(lamp-Z*.166,Vector3(.171,.201,.078))
	f.rod(lamp-Z*.143,lamp,.037,-1.,16)
	f.paint(IRON,.39,.63)
	f.turned(lamp,[Vector2(.17,.012),Vector2(.169,.021),Vector2(.127,.068),
			Vector2(.083,.099),Vector2(.068,.107),Vector2(.026,.11)],32)
	f.paint(PALE,.49,.2)
	f.turned(lamp,[Vector2(.165,.012),Vector2(.123,.06),Vector2(.078,.09),
			Vector2(.063,.1)],28,Basis.IDENTITY,true)
	f.paint(BRASS,.37,.54)
	f.rod(lamp+Y*.098,lamp+Y*.128,.044,.038,14)
	f.rod(lamp+Y*.128,lamp+Y*.139,.022,.021,6)
	f.paint(OXIDE,.47,.46)
	f.ring(lamp+Y*.015,Y,.17,.008,28,6)
	f.paint(PALE,.36,.11)
	f.rod(lamp-Y*.024,lamp+Y*.068,.072,-1.,20)
	f.paint(IRON,.38,.48)
	f.rod(lamp+Y*.004,lamp+Y*.036,.093,.081,24)
	f.paint(BULB[version],.26,.03,1.46,LENS)
	f.turned(lamp,[Vector2(.019,-.119),Vector2(.051,-.113),Vector2(.068,-.093),
			Vector2(.069,-.02),Vector2(.066,.008)],24)
	f.rod(lamp-Y*.119,lamp-Y*.113,.02,-1.,12)
	f.paint(INK,.41,.53)
	for j in 7:
		var pin:=Basis(Y,TAU*j/7.)*Z
		_hose(f,[lamp+pin*.086+Y*.011,lamp+pin*.086-Y*.094,
			lamp+pin*.073-Y*.122,lamp+pin*.043-Y*.135],.005,6)
	for h:float in [.03,.096]:f.ring(lamp-Y*h,Y,.086,.005,22,6)
	f.ring(lamp-Y*.135,Y,.044,.005,16,6)
	var start:=box-d*.16+Z*.061+Y*.401
	var lead:=[start]
	_curve(lead,start+Y*.23,lamp-Z*.15-Y*.242,lamp-Z*.15,14)
	f.paint(INK,.42,.08,0.,RUBBER)
	_hose(f,lead,.016)
	f.paint(BRASS,.41,.58)
	f.rod(start-Y*.031,start+Y*.043,.031,-1.,6)

func _flexes(f:F,trim:F,d:Vector3,box:Vector3,version:int):
	# Two flexible hoses, with supported sockets at paving level.
	for side:float in [-1.,1.]:
		var a:=box+d*side*.102-Y*.33+Z*.105
		var b:=d*(.666+side*.081)+Z*.091
		var hose:=[a]
		_curve(hose,a-Y*.45,b+Y*.381+d*(.155+side*.051),b+Y*.066,18)
		f.paint(Color("655f54"),.38,.44,0.,FLEX)
		_hose(f,hose,.026,10)
		f.paint(INK,.5,.23)
		f.rod(b,b+Y*.033,.069,.064,18)
		f.rod(b+Y*.025,b+Y*.109,.046,.04,16)
		f.paint(NICKEL,.34,.58)
		f.rod(a-Y*.063,a,.041,-1.,16)
		f.rod(a-Y*.094,a-Y*.063,.034,-1.,16)
		f.rod(b+Y*.09,b+Y*.12,.044,-1.,12)
		f.paint(BRASS,.37,.55)
		f.rod(a-Y*.041,a-Y*.014,.048,-1.,8)
	# Slack left for re-terminating each branch. The loops share a
	# fabric retaining strap and return to three different knock-outs.
	for j in 3:
		var end:=box+d*.196+Z*(.075+.034*j)+Y*(.194-.118*j)
		var hitch:=d*(1.+.037*j)+Z*(.118+.016*j)+Y*(1.076+.029*version)
		var bottom:=hitch-Y*(.205+.073*j+.023*version)-d*.046+Z*.041
		var loop:=[end]
		_curve(loop,end+d*.211,hitch+Y*.234,hitch)
		_curve(loop,hitch-Y*.12,bottom+d*.17,bottom,18)
		_curve(loop,bottom-d*(.174+.023*j),hitch-Y*.142+Z*.024,hitch+Z*.042,18)
		var top:=d*(.79+.073*j)+Z*.059+Y*2.746
		_curve(loop,hitch+Z*.019+Y*.37,top+d*.284-Y*.397,top,15)
		f.paint(Color("282624") if j!=2 else Color("1b1d24"),.41,.09,0.,RUBBER)
		_hose(f,loop,.014 if j!=1 else .017,8)
		trim.paint(BRASS,.48,.46)
		trim.rod(end,end+d*.051,.026,-1.,8)
		trim.rod(top-Y*.044,top+Y*.034,.029,-1.,10)
	var strap:=d*1.037+Y*(1.076+.029*version)+Z*.154
	var axis:=Basis(Z,.224*d.x)
	f.paint(Color("957652"),.67,.02,0.,CLOTH)
	f.soft_box(strap,Vector3(.147,.044,.128),.019,axis)
	trim.paint(BRASS,.32,.72)
	for side:float in [-1.,1.]:
		trim.bevel(strap+Z*.068+axis.x*side*.024,Vector3(.009,.058,.009),axis,.003)
		trim.bevel(strap+Z*.068+axis.y*side*.026,Vector3(.047,.008,.009),axis,.003)
	trim.paint(Color("9f8362"),.61,.06,0.,CLOTH)
	trim.bevel(strap+Z*.052-d*.062-Y*.04,Vector3(.035,.087,.012),Basis(Z,-.26*d.x),.005)
	for j in 7:
		var p:=strap+Z*.052-d*(.077-.004*j)-Y*.078
		trim.rod(p,p-d*.007-Y*(.008+.003*(j*7%4)),.0014,.0008,5,false)
	# A bolted saddle supports the vertical run well above the slack.
	var saddle:=d*1.056+Y*2.096+Z*.136
	trim.paint(IRON,.46,.52)
	trim.bevel(saddle,Vector3(.201,.05,.023),Basis.IDENTITY,.011)
	for s:float in [-1.,1.]:
		trim.bevel(saddle+d*s*.093-Z*.064,Vector3(.018,.044,.148),Basis.IDENTITY,.006)
		_bolt(trim,saddle+d*s*.082+Z*.009,.009)
	f.paint(INK,.45,.46)
	f.bevel(d*.869+Y*2.794+Z*.044,Vector3(.316,.126,.121),Basis.IDENTITY,.016)
	f.paint(IRON,.44,.55,0.,ZINC)
	f.bevel(d*.869+Y*2.794+Z*.103,Vector3(.33,.119,.028),Basis.IDENTITY,.009)
