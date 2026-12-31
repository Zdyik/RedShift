extends RefCounted
## The 5.6 m bays are the railway company's standard. The loading plan
## belongs to the local trades. Keep the gap to the track centre clear.
const Batch=preload("batch.gd")
const Type=preload("rail_type.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BOTH:=[-1.,1.]
const BAYS:=[8.4,14.,19.6,25.2,30.8]
const OPEN:=[[-6,-5,-2,-1,0,1,2,5],[-5,-2,2,3,4,5],[-4,-3,-2,0,1,2,3,4],[-6,-5,-4,1,4,5],[-3,-2,-1,3,4,6]]
const GLOW:=[Color("ab7b4e"),Color("ad5735"),Color("a28b56"),Color("98705c"),Color("9c764c")]
const BOARDS:=[[14.,25.2,30.8],[19.6,25.2],[14.,19.6],[19.6,30.8],[14.,30.8]]
const ART:=[[2,0,3,4],[7,0,1,2],[6,1,2,4],[5,1,4,6],[4,3,0,1]]
# Each row reads north-east, north-west, south-east, south-west.
# Slot 1 on the north-east platform holds the local dispatch, except at
# Starminster where the portable refractor stays on its original cases.
const HOLD:=[[2,3,2,1],[3,0,1,3],[4,2,4,0],[1,4,0,2],[2,1,3,4]]
const SEATS:=[
	[[0,3,4],[0,1,4],[0,1,4],[0,2,3]],
	[[4],[1,3],[0,3,4],[0,1]],
	[[2,3],[0,3],[0,1,3],[1,2,4]],
	[[2,4],[0,1,2],[2,3],[0,1,4]],
	[[0,4],[2,4],[0,1,4],[0,2,3]]]
const DEPT:=["PARCELS  &  POST","WORKS   SIDING","GLASSHOUSE   NURSERY","NIGHT   OBSERVATORY","PACKET   WHARF"]
const PAINT:=[Color("762d2e"),Color("5c4532"),Color("31584b"),Color("343051"),Color("244457")]
const OAK:=Color("855638")
const HONEY:=Color("ca954e")
const BRASS:=Color("c39c60")
const DARK:=Color("34271e")
const IRON:=Color("293232")
const CREAM:=Color("ead2a4")
const COPPER:=Color("935439")
var b:Batch
var paint:Color

func build(batch:Batch,city:int):
	b=batch
	paint=PAINT[city]
	_transfer(city)
	# Two notices on opposite, differently occupied parts of the platforms.
	# North faces the track. The rear of the south wall has the tour posters.
	var advert:=Vector3(-BAYS[BOARDS[city].size()+city%2],3.14,-10.78)
	_panel(advert,ART[city][0],3.02,4.21)
	if city in [0,2,4]:
		_panel(advert-X*5.6,ART[city][1],1.95,2.81)
	var p:=Vector3(8.4 if city==3 else 14.,.2,-9.62)
	var height:float=[3.08,3.86,3.35,3.16,3.74][city]
	var width:float=[3.85,4.29,4.83,3.53,4.11][city]
	var top:=p+Y*height
	for s:float in BOTH:
		var foot:=p+X*s*width*.5-Z*.68
		b.footprint(foot,.58,.46,.64)
		b.part("formed",foot+Y*.17,Vector3(.29,.34,.29),IRON,"iron")
		b.rod(foot,foot+Y*height,.089,paint,"enamel")
		for h:float in [.35,height-.13]:
			b.rod(foot+Y*h,foot+Y*(h+.077),.123,BRASS,"brass")
		b.beam(foot+Y*(height-.72),foot+Y*height-X*s*.78,.098,.09,IRON,"iron")
		b.solid(foot+Y*1.2,Vector3(.24,2.4,.24))
	b.box(top-Z*.68,Vector3(width+.28,.22,.19),IRON,"iron")
	var board:=top-Z*.55
	b.part("formed",board,Vector3(width-.23,.506,.1),paint,"enamel")
	Type.border(b,board+Z*.05,Basis.IDENTITY,width-.23,.506)
	Type.cast(b,board+Z*.05,Basis.IDENTITY,DEPT[city],Type.ROMAN,width-.64,.26,.02)
	var lamps:=[-.29,.29] if city in [0,2] else [.28]
	for t:float in lamps:
		var root:=top-Z*.68+X*t*width
		var lamp:=root+Z*1.45
		b.rod(root,lamp,.039,IRON,"iron")
		b.rod(lamp,lamp-Y*.31,.058,BRASS,"brass")
		b.part("lamp_hood",lamp-Y*.34,Vector3(.47,.23,.47),paint,"enamel")
		b.part("sphere",lamp-Y*.479,Vector3(.22,.25,.22),Color("ffc886"),"glow")
	# The same small pool illuminates the paperwork and the nearest load.
	b.task(top+Z*.79-Y*.57,p+Y*.72,Color("ffd199"),3.9,5.4,56.,.24,Color("583920"),1.38)
	var opening:float=BAYS[SEATS[city][1][0]]
	var post:=Vector3(-opening,5.72,-10.44)
	b.rod(post-X*.83,post+X*.83,.052,BRASS,"brass")
	for s:float in BOTH:
		b.rod(post+X*s*.62,post+X*s*.62+Y*2.72,.022,IRON,"iron")
	b.part("pennant",post-Y*1.295,Vector3(1.45,2.59,1.),Color(paint,(city*3+1)/32.),"brocade")
	match city:
		0:_mail(p)
		1:_foundry(p,height)
		2:_greenhouse(p,width)
		3:_instrument(p)
		4:_shipyard(p,height)
	b=null

func _transfer(city:int):
	# Riders see this bay from across both tracks. It hangs from the
	# centre truss, keeping the passenger aisle clear underneath.
	var hub:=Vector3(0.,5.18,-10.72)
	for s:float in BOTH:
		var mount:=hub+X*s*1.1
		b.rod(mount+Y*.888,mount+Y*3.11-Z*.43,.056,IRON,"iron")
		b.rod(mount+Y*2.37-Z*.289,mount+Y*2.56-Z*.32,.101,BRASS,"brass")
	b.box(hub+Y*1.082-Z*.173,Vector3(3.21,.216,.243),paint,"enamel")
	var cant:=Basis(X,PI*.5)
	match city:
		0: # Backlit clock above the Royal Mail connection.
			b.part("dial",hub,Vector3(3.31,.325,3.31),BRASS,"brass",cant)
			b.part("dial",hub+Z*.16,Vector3(3.13,.108,3.13),IRON,"iron",cant)
			b.part("dial",hub+Z*.21,Vector3(2.936,.081,2.936),Color("ca9961"),"opal",cant)
			var pin:=hub+Z*.265
			for j in 12:
				var frame:=Basis(Z,TAU*j/12.)
				b.part("box",pin+frame.y*1.284,Vector3(.061,.243,.035),IRON,"iron",frame)
			b.beam(pin-X*.11,pin+X*.941+Y*.628,.081,.064,IRON,"iron")
			b.beam(pin+X*.12,pin-X*.734+Y*.21,.12,.068,IRON,"iron")
			b.rod(pin,pin+Z*.099,.118,BRASS,"brass")
		1: # Overhead travelling beam and a parked lifting block.
			for height:float in [.82,1.45]:
				var row:=hub+Y*height
				b.box(row,Vector3(11.2,.192,.352),COPPER,"iron")
				for j in 9:
					var brace:=row+X*(j-4)*1.186
					b.beam(brace-X*.43,brace+X*.43+Y*.62,.082,.091,IRON,"iron")
			b.part("formed",hub+Y*.68,Vector3(1.76,.62,.59),paint,"iron")
			for s:float in BOTH:
				b.rod(hub+Y*.87+X*s*.55,hub-Y*.956+X*s*.24,.032,BRASS,"brass")
			b.part("formed",hub-Y*1.03,Vector3(.692,.449,.462),HONEY,"iron")
			b.part("torus",hub-Y*1.497,Vector3(.68,.77,.68),BRASS,"brass",cant)
		2: # Hanging fern troughs, fed by the copper header.
			b.rod(hub-X*5.61+Y*1.51,hub+X*5.61+Y*1.51,.112,COPPER,"brass")
			for k in 3:
				var drop:=hub+X*(k-1)*2.714-Y*(.41 if k==1 else -.321)
				for s:float in BOTH:b.rod(drop+X*s*.823,drop+X*s*.934+Y*(6.72-drop.y),.028,BRASS,"brass")
				b.part("formed",drop,Vector3(2.12,.432,.744),paint,"enamel")
				b.box(drop+Y*.191,Vector3(2.19,.082,.816),BRASS,"brass")
				for j in 15:
					var turn:=Basis(Z,.79*cos(3.7*j+k)*.9)*Basis(X,.74*sin(j*3.+k))
					var stem:=drop+X*(j-7)*.127+Z*.253
					var leaf:=stem+turn.y*.518
					b.part("sphere",leaf,Vector3(.288,1.042,.163),Color("719044").darkened(.12*(j%4)),"cloth",turn)
					if j%3==1:b.part("sphere",leaf+Y*.43,Vector3(.26,.309,.285),CREAM,"cloth")
					if j%4==0:b.part("sphere",stem+Z*.176-Y*.264,Vector3(.189,1.2,.231),Color("556936"),"cloth",turn)
		3: # A sun and a pair of planets on different inclined ecliptics.
			b.part("sphere",hub,Vector3.ONE*.817,HONEY,"glow")
			for j in 3:
				var rot:=Basis(Z,1.1*j)*Basis(X,.258+j*.442)
				b.part("torus",hub,Vector3(4.36,1.33,4.36),BRASS,"brass",rot)
				b.part("sphere",hub+rot.x*1.955,Vector3.ONE*(.34+.07*j),Color("a5ccc7"),"glow")
		4: # Propeller hub between a pair of mooring flags.
			for j in 4:
				var blade:=Basis(Z,j*PI*.5+.42)
				b.part("sphere",hub+blade.y*.925,Vector3(.743,1.73,.19),BRASS,"brass",blade*Basis(Y,.411))
			b.rod(hub-Z*.46,hub+Z*.388,.398,paint,"enamel")
			b.rod(hub+Z*.388,hub+Z*.514,.306,BRASS,"brass")
			for s:float in BOTH:
				var q:=hub+X*s*3.01
				b.rod(q+Y*1.56,q+Y*3.11-Z*.43,.034,IRON,"iron")
				b.rod(q+Y*1.56-X*.92,q+Y*1.56+X*.92,.042,BRASS,"brass")
				b.part("pennant",q,Vector3(1.68,3.1,1.),Color(paint,(13.+s)/32.),"brocade")
	# A shaded gas fitting gives the exposed brass and loading chain
	# their own reading light without increasing the shadow-map budget.
	var bar:=hub+Y*2.27
	b.rod(bar-Z*.263,bar+Z*1.667,.063,IRON,"iron")
	b.part("lamp_hood",bar+Z*1.61-Y*.136,Vector3(.71,.292,.71),paint,"enamel")
	b.part("sphere",bar+Z*1.61-Y*.272,Vector3(.342,.318,.342),CREAM,"glow")
	var key:=OmniLight3D.new()
	key.position=bar+Z*1.61-Y*.53+b.shift
	key.light_color=Color("ffdaac") if city!=3 else Color("aacfff")
	key.light_energy=4.74
	key.light_size=.26
	key.omni_range=6.7
	key.light_volumetric_fog_energy=.21
	key.distance_fade_enabled=true
	key.distance_fade_begin=38.
	key.distance_fade_length=26.
	b.root.add_child(key)

func _panel(p:Vector3,art:int,w:float,h:float):
	b.box(p,Vector3(w+.21,h+.21,.13),IRON,"iron")
	b.part("travel",p+Z*.07,Vector3(w,h,1.),Color(1.,1.,1.,art/8.),"enamel_ad")
	for side:float in BOTH:
		b.box(p+Z*.081+X*side*w*.5,Vector3(.043,h,.053),BRASS,"brass")
		b.box(p+Z*.081+Y*side*h*.5,Vector3(w,.043,.053),BRASS,"brass")
		b.box(p+X*side*w*.36-Y*p.y*.5,Vector3(.12,p.y,.115),IRON,"iron")

func _trolley(p:Vector3,length:float):
	b.footprint(p,length+.39,1.69,.52,.31)
	b.solid(p+Y*.61,Vector3(length,1.22,1.12))
	b.part("formed",p+Y*.487,Vector3(length,.147,1.15),paint,"enamel")
	for i in 6:
		b.box(p+Y*.58+Z*(i-2.5)*.18,Vector3(length-.03,.052,.174),OAK.lightened(.036*(i%3)),"wood")
	for side:float in BOTH:
		var axle:=p+X*side*(length*.5-.43)+Y*.239
		b.rod(axle-Z*.63,axle+Z*.63,.055,IRON,"iron")
		for end:float in BOTH:
			var hub:=axle+Z*end*.503
			b.rod(hub-Z*.065,hub+Z*.065,.237,DARK,"iron")
			b.rod(hub+Z*.067*end,hub+Z*.079*end,.192,paint,"enamel")
			b.rod(hub+Z*.08*end,hub+Z*.112*end,.062,BRASS,"brass")
			b.footprint(hub-Y*.239,.49,.251,.69)
			for j in 5:
				var offset:=Basis(Z,j*PI*.2).x*.173
				b.rod(hub+offset+Z*end*.079,hub-offset+Z*end*.079,.017,IRON,"iron")

func _mail(p:Vector3):
	_trolley(p,3.19)
	var back:=p+Vector3(-.48,.612,-.232)
	b.box(back+Y*.58,Vector3(1.92,1.16,.69),DARK,"wood")
	for row in 4:
		for col in 5:
			var q:=back+Vector3(.367*(col-2),.172+.271*row,.33)
			b.box(q,Vector3(.336,.239,.052),IRON,"iron")
			if (col+row*3)%7==0:continue
			var stack:=.046+.028*posmod(col*5+row*7,6)
			var offset:=q+Z*.137-Y*(.113-stack*.5)
			b.box(offset,Vector3(.298,stack,.214),CREAM.darkened(.08*(row%3)),"paper")
			b.box(offset,Vector3(.039,stack+.008,.221),COPPER,"cloth")
	for j in 3:
		var sack:=p+Vector3(1.07,.607,.346-j*.344)
		var h:=.71-.08*j
		b.part("sphere",sack+Y*h*.5,Vector3(.69,h,.423),CREAM.darkened(.1*j),"cloth")
		b.rod(sack+Y*(h-.11),sack+Y*(h+.05),.098,DARK,"rope")
		b.part("sphere",sack+Y*(h+.07),Vector3(.26,.147,.19),CREAM,"cloth")
		b.box(sack+Y*h*.49+Z*.203,Vector3(.241,.108,.021),paint,"enamel")

func _foundry(p:Vector3,height:float):
	_trolley(p,3.36)
	for i in 3:
		for j in 3-i:
			var q:=p+Y*(.761+i*.262)+Z*(j-1.+.5*i)*.312
			var end:=q+X*(1.21-.047*i+.026*j)
			b.rod(q-X*1.27,end,.154,COPPER if i==2 else IRON,"iron",Batch.Wear.FOUNDRY)
			b.rod(end,end+X*.04,.16,BRASS,"brass")
			b.rod(end+X*.04,end+X*.043,.115,Color("100e0c"),"iron")
	for side:float in BOTH:
		var brace:=p+X*.91*side
		for edge:float in BOTH:
			b.beam(brace+Y*.6+Z*edge*.498,brace+Y*1.46+Z*edge*.15,.078,.039,HONEY,"cloth")
		b.box(brace+Y*1.46,Vector3(.075,.042,.3),HONEY,"cloth")
		var rail:=p+Y*(height-.33)+X*.46*side
		b.beam(rail-Z*.66,rail+Z*.482,.095,.121,IRON,"iron")
		b.rod(rail-Y*.05,rail-Y*.252,.133,BRASS,"brass")
		b.rod(rail-Y*.252,p+Y*1.48+X*.91*side,.038,IRON,"iron")
		b.rod(rail-Z*.65,rail-Z*.65+Y*.34,.058,IRON,"iron")

func _greenhouse(p:Vector3,width:float):
	_trolley(p,3.94)
	for side:float in BOTH:
		var base:=p+X*(width*.5-.55)*side+Y*.611
		for z:float in BOTH:
			b.rod(base+Z*z*.475,base+Y*1.46+Z*z*.475,.042,paint,"enamel")
			b.beam(base+Z*z*.475+Y*1.46,base+Y*1.952,.073,.058,paint,"enamel")
		b.box(base,Vector3(.133,.101,1.05),OAK,"wood")
	for z:float in BOTH:
		b.part("box",p+Y*2.317+Z*z*.237,Vector3(width-.97,.04,.691),Color("7aaca3"),"roof_glass",Basis(X,.80*z))
		b.box(p+Y*2.072+Z*z*.475,Vector3(width-1.,.065,.066),paint,"enamel")
	b.box(p+Y*2.56,Vector3(width-1.,.08,.081),BRASS,"brass")
	for j in 7:
		var foot:=p+Y*.608+X*(j-3)*.503+Z*(.14 if j%2 else -.08)
		b.rod(foot,foot+Y*.314,.186,COPPER,"ceramic")
		b.rod(foot+Y*.282,foot+Y*.355,.218,Color("aa754f"),"ceramic")
		b.rod(foot+Y*.35,foot+Y*.362,.196,DARK,"wood")
		var crown:=foot+Y*(.81+.13*((j*5)%4))
		b.rod(foot+Y*.35,crown,.022,OAK,"wood")
		for i in 8:
			var rot:=Basis(Y,i*2.4+j)*Basis(Z,.27+.132*i)
			var leaf:=crown-Y*i*.054+rot.y*.203
			b.part("sphere",leaf,Vector3(.165,.49,.077),Color("608247").darkened(.091*(i%5)),"cloth",rot)
			if i<2:b.part("sphere",leaf+rot.y*.23,Vector3(.151,.134,.142),CREAM if j%2 else HONEY,"cloth")

func _instrument(p:Vector3):
	# The expedition refractor is unpacked on the adjoining luggage stack.
	b.footprint(p,2.29,1.48,.56)
	b.solid(p+Y*.84,Vector3(1.61,1.68,1.16))
	for s:float in BOTH:
		b.beam(p+X*.75*s+Z*.48,p+Y*.88,.135,.126,OAK,"wood")
		b.beam(p+X*.75*s-Z*.48,p+Y*.88,.135,.126,OAK,"wood")
	var hub:=p+Y*1.671
	b.rod(p+Y*.81,hub,.109,BRASS,"brass")
	b.part("sphere",hub,Vector3.ONE*.316,HONEY,"brass")
	for band in 3:
		var rot:Basis=[Basis.IDENTITY,Basis(X,1.12),Basis(Y,1.32)*Basis(Z,.56)][band]
		var radius:=.82-.113*band
		for j in 32:
			var a:=rot*Basis(Z,TAU*j/32.).x*radius
			var d:=rot*Basis(Z,TAU*(j+1)/32.).x*radius
			b.beam(hub+a,hub+d,.057,.046,BRASS if band!=1 else paint,"brass")
			if band==0 and j%4==0:b.rod(hub+a,hub+a*.76,.017,BRASS,"brass")
	b.rod(hub-X*.48-Y*.82,hub+X*.48+Y*.82,.03,HONEY,"brass")

func _shipyard(p:Vector3,height:float):
	_trolley(p,3.44)
	for j in 3:
		var q:=p+Y*.61+X*.988*(j-1)
		var h:=1.06-.144*j
		b.rod(q,q+Y*h,.439,OAK,"wood")
		for t:float in [.055,.22,.79,.951]:
			b.rod(q+Y*(t*h-.033),q+Y*(t*h+.033),.453,IRON,"iron")
		b.rod(q+Y*h,q+Y*(h+.023),.39,HONEY,"wood")
		b.box(q+Y*h*.51+Z*.435,Vector3(.245,.158,.026),CREAM,"paper")
	# Lower the cable drum into its wooden cradles.
	var spindle:=p+Y*2.19
	b.rod(spindle-X*.86,spindle+X*.86,.37,Color("b78d54"),"rope")
	for side:float in BOTH:
		var tip:=spindle+X*side*.849
		b.rod(tip-X*.065,tip+X*.065,.538,paint,"enamel")
		b.rod(tip-X*.18,tip+X*.18,.123,BRASS,"brass")
		var crown:=p+Y*height+X*side*.382
		b.rod(crown-Z*.68,crown+Z*.216,.056,IRON,"iron")
		b.rod(crown,tip+X*.124*side,.033,CREAM,"rope")
	for j in 19:
		var turn:=spindle+X*(j-9)*.079
		b.rod(turn-X*.032,turn+X*.032,.389,CREAM.darkened(.17+j%3*.047),"rope")
