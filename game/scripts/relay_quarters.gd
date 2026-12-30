extends RefCounted
const DetailGrid=preload("res://scripts/relay_detail_grid.gd")
const Finish=preload("res://scripts/relay_finish.gd")
const Cargo=preload("res://scripts/cargo_list.gd")
## The outer promenade shares the gravity facets of each inhabited street.
## West arcade plots sit on the flat gravity decks of dock control and arrivals.
const L=preload("res://scripts/relay_levels.gd")
const F=preload("res://scripts/relay_forge.gd")
const G=preload("res://scripts/relay_garden.gd")
const D=preload("res://scripts/relay_district.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const DARK:=Color("1e2d3a")
const STEEL:=Color("516675")
const CREAM:=Color("eadfc8")
const BRASS:=Color("bf874e")
# Retain the original address order. Each tall row now occupies two
# opposite frontages with a separate street on each side of its block.
const ROW:=[576.,882.,610.,670.,1032.,732.]
const AVENUES:=[711.,853.,1003.,1166.,1312.,1442.]
const ROAD_SCAN:={
	"sweep_colour":preload("res://assets/surfaces/worn_asphalt_diff_1k.jpg"),
	"sweep_normal":preload("res://assets/surfaces/worn_asphalt_nor_gl_1k.jpg"),
	"sweep_rough":preload("res://assets/surfaces/worn_asphalt_rough_1k.jpg"),
}
const LANDMARKS:=["Meridian Exchange","Sakura Hall","Pelagic Institute","Solstice Foundry","Polar Observatory"]
const COLLECTIONS:=["Freight exchange","Indoor orchard","Tidal archive","Casting floor","Orbital gallery"]
var landmarks:={}
const NAMES:=["Freight Row","Beacon Yard","Meridian Market","Orchard Walk","Lagoon Court","Kiln Square","Frostlight"]
const TONES:=[Color("9b7351"),Color("5c8798"),Color("664459"),Color("967655"),Color("40978e"),Color("ac563a"),Color("627eaa")]
const LIGHT:=[Color("ffbd73"),Color("81cff7"),Color("ffaa83"),Color("ffc783"),Color("7adccc"),Color("ffa866"),Color("adc7fd")]
const WALL:=[Color("425164"),Color("527382"),Color("423346"),Color("746055"),Color("85b8be"),Color("b76440"),Color("677b9a")]
const SKINS:=[Color("363b42"),Color("c9cbc9"),Color("c4bcae"),Color("22344c"),Color("aeb8c0"),Color("3c5148")]

static func enamel(d:Dictionary)->Color:
	var base:Color=WALL[d.deck].lerp(TONES[d.deck],.13+.15*(d.id%5))
	return base.lerp(SKINS[d.style],.89) if d.style>=0 else base

const WEST_MID:=-315.
const CAB_STOPS:=[-36.,-14.,13.,36.]

# Traffic and street paint share the same bay centres. Keep the
# landing footprint away from the trees and the suspended signs.
static func cab_stop(deck:int,x:float)->float:
	if deck<2:return -143.-roundf((-143.-x)/36.)*36.
	var w:=D.FACET if deck==2 else G.FACET
	var mid:=roundf(x/w)*w
	var target:float=mid+CAB_STOPS[0]
	for offset in CAB_STOPS:
		if absf(mid+offset-x)<absf(target-x):target=mid+offset
	return target

static func _bay(f:F,centre:Vector3,colour:Color):
	for ox in [-1.,1.]:
		for oz in [-1.,1.]:
			f.paint(CREAM,.43,.11)
			f.box(centre+Vector3(ox*2.39,.037,oz*1.69),Vector3(1.42,.014,.106))
			f.box(centre+Vector3(ox*3.05,.037,oz*1.29),Vector3(.097,.014,.74))
			f.paint(colour,.27,.31,.6)
			f.box(centre+Vector3(ox*3.05,.037,oz*.51),Vector3(.096,.014,.56))
	f.paint(BRASS,.5,.16)
	for n in [-.6,.6]:f.box(centre+X*n+Y*.036,Vector3(.152,.014,1.61))
	f.box(centre+Y*.036,Vector3(1.06,.014,.151))

static func _arrows(f:F,at:Vector3,direction:float):
	f.paint(CREAM,.46,.09)
	f.box(at,Vector3(1.5,.012,.109))
	for s in [-1.,1.]:
		f.box(at+Vector3(.53*direction,0,s*.25),Vector3(.764,.012,.125),Basis(Y,s*direction*.647))

const WEST_FAR:=-506.
var west:=[]
var groups:={}
var street_props:={}
var last_sector:=Vector3i(-999,-999,-999)
var labels:={}
var hubs:={}
var facades:Material
var mat:Material
var city
var box:=BoxMesh.new()

static func frame(deck:int,x:float,z:float,yaw:=0.)->Transform3D:
	if deck<2:return Transform3D(Basis(Y,yaw),Vector3(x,L.LANDINGS[deck],z))
	if deck==2:return D.street(x,z,yaw)
	var v:=G.spot(x,z,yaw,.04 if deck>3 else 0.)
	v.origin+=L.shift(deck)
	return v

func build(b, loading = null):
	city=b.city
	for channel in ROAD_SCAN:
		city.M["floor"].set_shader_parameter(channel,ROAD_SCAN[channel])
		city.M["deckway"].set_shader_parameter(channel,ROAD_SCAN[channel])
	box.size=Vector3.ONE
	mat=Mats.sm("relay_prop")
	facades=Mats.sm("relay_residence",{"office_bays":preload("res://assets/exterior/city.png")})
	for deck in 2:
		if loading: await loading.step()
		var host:=Node3D.new()
		host.name=NAMES[deck].to_pascal_case()
		city.add_child(host)
		city.districts.hosts[deck]=host
		west.append(host)
		_west(host,deck)
		for row in 3:
			for i in 16:
				var x:float=-150.-i*22.
				var z:float=[117.,149.,182.][row]
				var floors:=3+posmod(3*i+row*2+deck*3,7)
				var t:=9+posmod(i+row+deck,4) if i%3==0 else posmod(i+row*2+deck,9)
				b._plot(false,roundi(x/96.),x,z,PI if row==1 else 0.,floors,0.,b.FULL,t,deck)
				if i==0 and row==2:hubs[deck]=b.plots.back()
	for deck in range(2,7):
		if loading: await loading.step(0.425 + 0.007 * (deck - 2))
		var home:=deck>2
		var w:=G.FACET if home else D.FACET
		var span:=23 if home else 26
		for k in range(-span,span+1):
			for row in ROW.size():
				# Rows on either side of the public square have a lower cornice.
				# A staggered rear skyline leaves the roofline against the hull.
				for j in 4:
					var a:=posmod(k*71+row*13+j*17+deck*5,29)
					var tower:=row in [1,4,5]
					var offset:float=[-35.2,-13.6,20.,37.6][j] if k==0 else (j-1.5)*22.75
					if tower:offset=[-19.8,28.4][j%2] if k==0 else (j%2-.5)*w*.5
					var x:float=k*w+offset
					var hi:int=[4+a%3,12+a%10,3+a%4,5+a%5,14+a%12,23+a%13][row]
					var setback:=0. if row in [1,4,5] else (a%4)*.52
					var z:float=ROW[row]+(92.*(j/2) if tower else (setback if row%2==0 else -setback))
					var theme:=posmod(a+k+j*3,10 if home else 13)
					if k==0 and row==2:theme=(6+posmod(deck-3+j-2,4)) if home else (9+posmod(j-2,4))
					b._plot(home,k,x,z,PI if (j<2 if tower else row%2==1) else 0.,hi,.04 if deck>3 else 0.,b.FULL,theme,deck)
					if k==0 and row==2 and j==2:hubs[deck]=b.plots.back()
		await _boulevard(city.districts.hosts[deck],deck,span,w,loading)

	# Append after every existing district so persistent addresses and stock
	# IDs keep referring to the same premises across the expansion.
	for deck in range(2,7):
		var span:=26 if deck==2 else 23
		var w:=D.FACET if deck==2 else G.FACET
		for k in range(-span,span+1):
			for row in 2:
				var signature:=k==0 and row==0
				var n:int=[34,25,32,29,35][deck-2] if signature else 11+posmod(k*7+row*11+deck,21)
				b._plot(deck>2,k,k*w,1208. if row==0 else 1416.,PI if row==0 else 0.,n,.04 if deck>3 else 0.,b.FULL,deck+1,deck)
				if signature:
					if loading: await loading.step()
					landmarks[deck]=b.plots.back()
					preload("res://scripts/relay_landmarks.gd").new().build(b,landmarks[deck],LANDMARKS[deck-2])

func _west(host:Node3D,deck:int):
	var c:Color=LIGHT[deck]
	var origin:=Vector3(0.,L.LANDINGS[deck],0.)
	var body:=StaticBody3D.new()
	body.position=origin
	host.add_child(body)
	var f:=F.new()
	var floor_mesh:=F.new()
	var portal:float=-64. if not deck else -100.
	var run:=124.+portal
	var mid:=portal-run*.5
	var parts:=[
		[Vector3(WEST_MID,-.62,156.),Vector3(382.,1.24,108.)],
		[Vector3(mid,-.62,199.),Vector3(run+.2,1.24,8.)],
		[Vector3(WEST_MID,44.,156.),Vector3(382.,1.,108.)],
		[Vector3(mid,7.91,199.),Vector3(run,.38,8.4)],
		[Vector3(-506.,22.,156.),Vector3(1.,44.,108.)],
		[Vector3(-124.,22.,148.5),Vector3(.92,44.,93.)],
		[Vector3(-124.,22.,206.5),Vector3(.92,44.,7.)],
		[Vector3(-124.,25.9,199.),Vector3(.92,36.2,8.)]]
	for z in [101.91,210.09]:parts.append([Vector3(WEST_MID,22.,z),Vector3(382.,44.,1.)])
	for z in [194.81,203.19]:parts.append([Vector3(mid,3.94,z),Vector3(run,7.91,.38)])
	for j in parts.size():
		var mesh:=floor_mesh if j<2 else f
		mesh.paint(STEEL if j<2 else DARK)
		mesh.box(parts[j][0],parts[j][1])
		Kit.box_part(body,parts[j][0],parts[j][1])
	for j in 32:
		var x:=-131.-j*12.
		for z in [102.55,209.45]:
			f.paint(STEEL)
			f.box(Vector3(x,21.,z),Vector3(.83,42.,.67))
			for n in 6:
				f.paint(TONES[deck])
				f.box(Vector3(x+5.,4.+n*6.,z),Vector3(9.6,4.81,.21))
				f.paint(c,.24,.29,.74)
				f.box(Vector3(x+5.,6.7+n*6.,z),Vector3(8.7,.13,.28))
		f.paint(STEEL)
		f.box(Vector3(x,42.53,156.),Vector3(.8,2.1,108.))
		f.paint(CREAM,.44,.3,1.18)
		f.box(Vector3(x,42.02,156.),Vector3(6.72,.15,104.))
		for z in [130.,136.,194.,202.]:
			f.paint(c,.27,.2,.65)
			f.box(Vector3(x,.023,z),Vector3(11.74,.039,.13))
	for s in [-1.,1.]:
		for h in [1.08,6.03]:
			f.paint(c,.36,.24,.65)
			f.box(Vector3(mid,h,199.+s*3.93),Vector3(run,.12,.26))
	for i in int(run/7.):
		f.paint(CREAM,.36,.21,1.6)
		f.box(Vector3(portal-3.5-i*7.,7.61,199.),Vector3(.5,.18,6.84))
	f.paint(DARK)
	f.box(Vector3(portal+.04,4.25,199.),Vector3(.34,1.39,7.9))
	Kit.label(body,NAMES[deck].to_upper()+"   /   WEST",Vector3(portal+.214,4.3,199.),88,c,1.,Y*90.,Kit.Type.DIN,"glass")
	Kit.label(body,"RING EXPRESS    /    EAST",Vector3(portal-.134,4.3,199.),78,c,1.,Y*-90.,Kit.Type.DIN,"glass")
	_west_detail(f,body,deck)
	for i in 10:
		var x:=-143.-i*36.
		for z in [139.,196.47]:_bay(f,Vector3(x,0,z),c)
		_arrows(f,Vector3(x,.038,193.),1.)
		_arrows(f,Vector3(x,.038,201.56),-1.)
	f.place(body,"Arcade",mat)
	floor_mesh.place(body,"Paving",Finish.material("relay_concourse",deck,{"upper":deck==1}))

func view(eye:Vector3,zone:String,tier:int):
	# The first outer street begins at z=697, the first side shops at
	# z=732. Allow 176 m and 219 m respectively including range margins.
	for level in street_props:
		var props:Node3D=street_props[level]
		if not props.get_parent().visible:continue
		var radius:=Vector2(eye.x,eye.y-Station.AY-L.shift(level).y).length()
		var floor_r:=RingCity.TF if level==2 else RingCity.LF
		var near_streets:=eye.z>(461. if props.visible else 483.) and absf(radius-floor_r)<(265. if props.visible else 245.)
		if near_streets!=props.visible:props.visible=near_streets
	var deck:=L.west(eye)
	for d in 2:
		var approach:=absf(eye.y-L.LANDINGS[d])<13. and eye.x<42. and absf(eye.z-199.)<96.
		west[d].visible=deck==d or approach
	if zone=="canyon":deck=2
	elif zone=="terrace":deck=tier
	if deck<2:return
	var k:=roundi(rad_to_deg(atan2(eye.x,Station.AY+L.shift(deck).y-eye.y))/RingCity.STEP)
	var sector:=Vector3i(deck-2,k,roundi(eye.z/48.))
	if sector==last_sector:return
	last_sector=sector
	for key in groups:
		if key.x!=sector.x:continue
		var pair:Array=groups[key]
		var span:=absf((key.z+.5)*298.-sector.z*48.)
		var near:bool=absi(key.y-sector.y)<=5 and span< (646. if pair[0].visible else 588.)
		pair[0].visible=near
		pair[1].visible=not near

# Short-range details share a mesh. The two faces read from either
# direction and the number of inlaid bars identifies the inhabited deck.
static func _avenue_detail(deck:int)->Mesh:
	var f:=F.new()
	f.paint(Color("252c2e"),.8)
	f.rod(Y*.009,Y*.046,.328,.321,12)
	f.paint(STEEL,.38,.52)
	f.rod(Y*.042,Y*.078,.307,.29,12)
	f.rod(Y*.077,Y*.178,.225,.174,12)
	f.paint(BRASS,.36,.67)
	for j in 6:
		var p:=Vector3(cos(j*TAU/6.),0,sin(j*TAU/6.))*.251
		f.rod(p+Y*.078,p+Y*.112,.026,-1.,6)
	for s in [-1.,1.]:
		f.paint(STEEL,.34,.44)
		f.box(Vector3(.144*s,1.14,0),Vector3(.04,.59,.154))
		f.paint(DARK)
		f.box(Vector3(.167*s,1.14,0),Vector3(.01,.53,.133))
		f.paint(LIGHT[deck],.33,.2,.8)
		f.box(Vector3(.175*s,1.32,0),Vector3(.01,.031,.093))
	for y in [2.78,4.72]:
		f.paint(BRASS,.33,.61)
		f.rod(Y*y+Z*.08,Y*y+Z*1.21,.035,-1.,6)
		f.rod(Y*(y-.064),Y*(y+.064),.155,-1.,8)
	# Metal ferrules thread the rolled selvedge onto both bars.
	f.paint(BRASS,.32,.72)
	for y in [2.78,4.72]:
		for z in [.272,.7,1.126]:
			var p:=Vector3(0,y,z)
			f.rod(p-Z*.044,p+Z*.044,.045,-1.,8)
	return f.mesh()

static func _banners(host:Node3D,deck:int,poles:Array):
	var f:=F.new()
	# A single curved sheet, printed on both sides. UV measures the
	# continuous cloth from the centre, including the stitched margin.
	var cells:=Vector2i(8,10)
	var piece:=Vector2(.862/cells.x,1.94/cells.y)
	for j in cells.y:
		for i in cells.x:
			var mid:=(Vector2(i+.5,j+.5)-Vector2(cells)*.5)*piece
			var first:=f._pos.size()
			f.panel(Vector3(0.,3.75+mid.y,.699-mid.x),piece,Basis(Y,PI*.5))
			for v in range(first,first+4):f._uv[v]+=mid
	var prints:=[]
	var collection:int=[1,0,1,2,1][deck-2]
	for i in poles.size():
		var page:int=collection if i%4!=1 else (collection+1)%3
		prints.append(Color(page,0,0,0))
	var textile:=Mats.sm("relay_banner",{"artwork":preload("res://assets/ui/signs/festival.png")})
	DetailGrid.many(host,"FestivalTextiles",f.mesh(),textile,poles,prints,146.,false,0.,151.)

# The planted benches share the line of the lamp posts. The path through
# the middle, the two taxi lanes and the shop entrances remain continuous.
static func _planter(deck:int)->Mesh:
	var f:=F.new()
	var botanical:=preload("res://scripts/relay_botany.gd")
	for i in 8:
		var p:=Vector3((i-3.5)*.561,.797,.28+.077*sin(i*2.4))
		botanical.tuft(f,p,.58+.54*absf(cos(i*1.13)),(deck+i)%4,13)
		botanical.tuft(f,p+Vector3(.171,0.,-.14),.398+.155*cos(i*2.41),deck%4,11)
		if i%3==1:continue
		for j in 3:
			var stem:=p+Vector3((j-1)*.128,0.,-.22)
			var angle:=i*2.4+j*1.823
			var tip:=stem+Vector3(cos(angle)*.123,.39+.218*sin(angle*2.)+.062*j,.058*sin(angle))
			f.paint(Color("425334"))
			f.rod(stem,tip,.012,-1.,4,false)
			G.flower(f,tip,.078+.014*sin(angle),Color("ff9b55") if i%2 else Color("ffe1ba"),angle)
	return f.mesh()

# A small rental stand on the furniture strip. The rack, commuter,
# cable, rear carrier and pannier are one instanced mesh per colour.
static func _commuter(finish:Color,parcel:bool)->Mesh:
	var f:=F.new()
	var tyre:=Color("1f2328")
	var steel:=Color("a2afb1")
	var leather:=Color("8b452c")
	var rear:=Vector3(.535,.348,0.)
	var front:=Vector3(-.565,.348,0.)
	var bb:=Vector3(.087,.297,0.)
	var saddle:=Vector3(.228,.939,0.)
	var head:=Vector3(-.447,.717,0.)
	var top:=Vector3(-.404,.869,0.)
	var grip:=Vector3(-.431,1.026,0.)
	var joint:=Vector3(.179,.715,0.)
	# Bolted inverted U, with a charging lock around the seat tube.
	f.paint(STEEL,.38,.87)
	for s in [-1.,1.]:
		var foot:=Vector3(.34*s,0.,.228)
		f.rod(foot,foot+Y*.048,.089,.068,8)
		f.rod(foot,foot+Y*.708,.028,-1.,8,false)
	f.ring(Vector3(0,.708,.228),Z,.34,.028,14,6,PI,TAU)
	f.paint(tyre,.71)
	f.ring(joint+Z*.102,X,.153,.016,15,5)
	f.bevel(joint+Z*.248,Vector3(.113,.077,.057))
	for wheel:Vector3 in [rear,front]:
		f.paint(tyre,.86)
		f.ring(wheel,Z,.315,.033,40,8)
		# Embedded reflective bead on the *outer* tyre cheeks.
		for s:float in [-1.,1.]:
			f.paint(Color("baa681"),.60)
			f.ring(wheel+Z*.028*s,Z,.301,.004,40,4)
			f.paint(steel,.41,.82)
			f.rod(wheel+Z*.074*s,wheel+Z*.084*s,.022,.018,6)
		f.paint(steel,.32,.87)
		f.ring(wheel,Z,.281,.012,36,4)
		f.rod(wheel-Z*.076,wheel+Z*.076,.037,-1.,8)
		for spoke in 20:
			var t:=spoke*TAU/20.
			var end:=wheel+Vector3(cos(t),sin(t),0.)*.281
			var hub:=wheel+Z*(.036 if spoke%2 else -.036)
			var weave:=t+(.65 if spoke%4<2 else -.65)
			f.rod(hub+Vector3(cos(weave),sin(weave),0.)*.033,end,.0026,-1.,3,false)
		var valve:=Vector3(-.866,-.5,0.) if wheel==front else Vector3(.477,-.879,0.)
		f.rod(wheel+valve*.281,wheel+valve*.24,.006,-1.,6)
		f.paint(DARK,.41,.74)
		f.ring(wheel,Z,.376,.019,24,6,PI+.29,TAU-.28)
		f.paint(Color("ffad3f"),.44,.03,.21)
		f.box(wheel+Vector3(.12,.137,0.),Vector3(.031,.084,.014),Basis(Z,-.717))
	f.paint(finish,.31,.03)
	f.rod(bb,saddle-Y*.103,.04,.027,10)
	f.rod(head,top,.048,.036,9)
	f.rod(head,bb,.042,.059,9)
	f.rod(joint,top-Y*.036,.027,-1.,8)
	# Inset battery and registration bands follow the down tube.
	f.paint(DARK,.45,.36)
	f.rod(head.lerp(bb,.24),head.lerp(bb,.86),.055,.061,8)
	f.paint(CREAM,.4)
	for t in [.286,.336,.386]:
		f.rod(head.lerp(bb,t),head.lerp(bb,t+.018),.057,-1.,8,false)
	for s in [-1.,1.]:
		var axle:Vector3=Z*s*.055
		f.rod(bb,rear+axle,.019,-1.,6)
		f.rod(rear+axle,joint,.015,-1.,6)
		f.rod(front+axle,head,.018,.026,7)
	f.paint(STEEL,.31,.78)
	f.rod(saddle-Y*.156,saddle,.024,-1.,8)
	f.rod(top,grip,.021,-1.,8)
	f.rod(grip-Z*.253,grip+Z*.253,.019,-1.,8)
	f.rod(bb-Z*.081,bb+Z*.081,.074,-1.,12)
	f.ring(bb-Z*.083,Z,.096,.012,14,4)
	f.paint(Color("373943"),.57,.63)
	for s in [-1.,1.]:
		f.rod(bb+Vector3(0.,s*.095,-.083),rear+Vector3(0.,s*.042,-.083),.006,-1.,4,false)
	for s in [-1.,1.]:
		var crank:Vector3=bb+Z*.086*s
		var pedal:Vector3=crank+Vector3(.107,.119,0.)*s
		f.paint(STEEL,.42,.78)
		f.rod(crank,pedal,.021,-1.,6)
		f.paint(tyre,.65)
		f.bevel(pedal+Z*.052*s,Vector3(.076,.025,.123),Basis.IDENTITY,.005)
		f.paint(Color("de8437"),.39,.11)
		f.box(pedal+Z*.052*s-X*.038,Vector3(.004,.012,.08))
		f.paint(Color("575351"),.43,.57)
		for t in [-.023,0.,.023]:
			f.box(pedal+Z*.052*s+Y*.013+X*t,Vector3(.007,.006,.091))
		f.paint(leather,.54)
		var heel:Vector3=grip+Z*.22*s
		var tip:Vector3=grip+Z*.33*s+X*.067
		f.rod(heel,tip,.025,.028,12)
		f.paint(Color("a78357"),.37,.69)
		f.rod(heel,heel.lerp(tip,.08),.027,-1.,10)
		f.rod(heel.lerp(tip,.92),tip,.029,-1.,10)
		f.paint(tyre,.63)
		f.rod(tip,tip.lerp(heel,-.031),.024,.019,10)
		var pivot:Vector3=grip+Z*.19*s
		f.paint(DARK,.5,.32)
		f.rod(pivot-Z*.023,pivot+Z*.023,.027,-1.,9)
		f.rod(pivot,pivot-X*.066,.013,-1.,7)
		f.paint(steel,.38,.77)
		f.rod(pivot-X*.066,pivot-X*.052+Z*.124*s,.012,.008,7)
		f.paint(tyre,.71)
		var cable:Vector3=pivot-X*.051
		for j in 6:
			var fraction:float=(j+1)/6.
			var next:= (pivot-X*.051).lerp(head,fraction)-X*.122*sin(fraction*PI)
			f.rod(cable,next,.0045,-1.,5,false)
			cable=next
	f.paint(BRASS,.35,.67)
	f.rod(grip+Z*.125,grip+Z*.125+Y*.044,.014,-1.,8)
	f.ball(grip+Z*.125+Y*.046,Vector3(.041,.021,.041),12,6)
	f.paint(Color("573b31"),.68)
	f.ball(saddle-Y*.009,Vector3(.12,.039,.089),16,6)
	f.paint(leather,.43)
	f.ball(saddle,Vector3(.118,.042,.088),16,8)
	f.ball(saddle-X*.084,Vector3(.091,.03,.042),12,6)
	for side:float in [-1.,1.]:
		f.paint(steel,.38,.81)
		var clamp_pt:=saddle+Vector3(.001,-.057,side*.024)
		f.rod(clamp_pt,saddle+Vector3(.079,-.017,side*.058),.006,-1.,6)
		f.rod(clamp_pt,saddle+Vector3(-.099,-.017,side*.03),.006,-1.,6)
		f.paint(Color("c79260"),.42,.62)
		for a in [.31,.81,1.29]:
			var pt:=saddle+Vector3(.106*cos(a),.017,.079*side*sin(a))
			f.rod(pt-Y*.006,pt+Y*.004,.007,.005,8)
	f.paint(DARK,.44,.67)
	f.rod(head-X*.062,head+Y*.034-X*.091,.048,-1.,10)
	f.rod(top,top-X*.12,.014,-1.,7)
	f.paint(CREAM,.26,.0,.41)
	f.rod(head+Y*.034-X*.09,head+Y*.042-X*.1,.039,-1.,10)
	f.paint(STEEL,.39,.73)
	for s in [-1.,1.]:
		var end:=rear+Vector3(.174,.435,s*.063)
		f.rod(rear+Z*.064*s,end,.009,-1.,6)
		f.rod(joint+Y*.038,end,.012,-1.,6)
		f.rod(end-Z*.063,end+Z*.063,.012,-1.,6)
	f.paint(Color("c83720"),.33,0.,.28)
	f.box(rear+Vector3(.194,.42,0.),Vector3(.034,.057,.11))
	if parcel:
		var bag:=rear+Vector3(.025,.287,-.164)
		f.paint(Color("ab602d"),.71)
		f.soft_box(bag,Vector3(.32,.334,.176),.032)
		f.paint(Color("693528"),.51)
		f.soft_box(bag+Y*.129,Vector3(.34,.103,.196),.023)
		# Double turned flap, kick guard and a reflective strip above the heel.
		f.paint(Color("c18454"),.62)
		f.rod(bag+Vector3(-.15,.089,-.096),bag+Vector3(.15,.089,-.096),.005,-1.,6)
		f.paint(Color("53342b"),.62)
		f.soft_box(bag-Y*.139,Vector3(.326,.063,.181),.021)
		f.paint(Color("ccb47e"),.43,.14)
		f.box(bag+Vector3(0.,-.087,-.089),Vector3(.246,.014,.005))
		f.paint(DARK,.74)
		for x in [-.099,.099]:
			f.box(bag+Vector3(x,.044,-.103),Vector3(.034,.217,.019))
			f.paint(BRASS,.37,.69)
			var lock:=bag+Vector3(x,-.024,-.114)
			for side:float in [-1.,1.]:
				f.box(lock+X*.02*side,Vector3(.006,.042,.007))
				f.box(lock+Y*.018*side,Vector3(.044,.006,.007))
			f.box(lock-Z*.003,Vector3(.004,.029,.006))
			var stud:=bag+Vector3(x,.109,-.11)
			f.rod(stud,stud-Z*.006,.006,-1.,7)
			f.paint(DARK,.74)
	return f.mesh()

static func _seat(deck:int)->Mesh:
	var f:=F.new()
	# A recessed stone plinth, an actual return around the soil, timber
	# seat and back slats hung on the same cast frames.
	f.paint(DARK,.34,.49,0.,32)
	f.bevel(Vector3(0,.114,.263),Vector3(4.57,.227,.681),Basis.IDENTITY,.032)
	f.paint(Color("bcae97"),.7,.08,0.,4)
	f.bevel(Vector3(0,.429,.273),Vector3(4.82,.561,.898),Basis.IDENTITY,.087)
	for side in [-1.,1.]:
		f.bevel(Vector3(0,.705,.273+.386*side),Vector3(4.86,.147,.135),Basis.IDENTITY,.032)
		f.bevel(Vector3(side*2.363,.705,.273),Vector3(.133,.147,.776),Basis.IDENTITY,.032)
	f.paint(Color("34251e"),.81,.04,0.,3)
	f.box(Vector3(0,.719,.273),Vector3(4.59,.042,.637))
	for x in [-2.193,-.612,.612,2.193]:
		f.paint(DARK,.32,.5,0.,32)
		var foot:=Vector3(x,.079,-.571)
		f.rod(foot-Y*.053,foot+Y*.037,.111,.082,12)
		f.rod(foot,foot+Vector3(0,.361,.197),.071,.048,12)
		f.rod(foot+Vector3(0,.351,-.123),foot+Vector3(0,.351,.489),.048,-1.,8)
		f.rod(foot+Vector3(0,.344,.361),foot+Vector3(0,.922,.464),.041,-1.,8)
		if absf(x)>1.:
			# Follow the rolled hand rest to the rear brace. The front
			# foot lands on a bolted escutcheon flush with the first slat.
			var start:=foot+Vector3(0,.47,-.004)
			f.rod(start,start+Y*.011,.049,.044,16)
			f.pipe([start+Y*.01,foot+Vector3(0,.618,.062),foot+Vector3(0,.645,.091),foot+Vector3(0,.647,.119),foot+Vector3(0,.647,.442)],.026,8)
			f.paint(Color("b58353"),.46,.03,0.,23)
			f.soft_box(foot+Vector3(0,.679,.218),Vector3(.113,.05,.305),.017)
			f.paint(BRASS,.35,.66,0.,32)
			for offset in [.1,.312]:
				var bolt:=foot+Vector3(0,.701,offset)
				f.rod(bolt,bolt+Y*.005,.008,-1.,7)
		f.paint(BRASS,.36,.58,0.,32)
		# A sleeve has to be coaxial with its raked leg.
		var leg:=Vector3(0,.361,.197).normalized()
		f.rod(foot+leg*.058,foot+leg*.114,.078,.073,12)
		f.paint(Color("584632"),.52,.49,0.,32)
		f.rod(foot+leg*.106,foot+leg*.116,.074,-1.,12)
	# Recess the five serviceable footlights inside a rolled sill. The gaps
	# line up with their cover clips, leaving clear space at the end shoes.
	f.paint(Color("343d41"),.5,.66,0.,32)
	f.bevel(Vector3(0,.406,-.687),Vector3(4.391,.057,.052),Basis.IDENTITY,.008)
	for i in 5:
		var diffuser:=Vector3((i-2)*.849,.404,-.712)
		f.paint(LIGHT[deck].darkened(.26),.57,.11,.27,1)
		f.bevel(diffuser,Vector3(.807,.015,.013),Basis.IDENTITY,.003)
		f.paint(Color("867258"),.53,.61,0.,32)
		for side:float in [-1.,1.]:
			f.box(diffuser+X*.405*side,Vector3(.011,.034,.017))
	return f.mesh()

# A low-poly continuation of the street beyond the detailed tree LOD.
# The stepped canopy breaks up the long unshadowed run under the skylight.
static func _avenue_distance(w:float)->Mesh:
	var f:=F.new()
	f.paint(Color("3b4347"),.87,.02)
	f.box(Vector3(0,.078,0),Vector3(w,.061,8.81))
	f.paint(Color("746458"),.88,.06)
	f.box(Vector3(1.7,.118,0),Vector3(5.39,.048,17.86))
	for s in [-1.,1.]:
		f.paint(Color("21373a"),.9,.01)
		f.box(Vector3(0,.036,10.92*s),Vector3(w,.04,3.88))
		f.paint(Color("54504a"),.81,.02)
		f.box(Vector3(0,.025,6.98*s),Vector3(w,.045,3.624))
		var t:=Vector3(15.5*s,0,13.86*s)
		f.paint(DARK)
		f.rod(t,t+Y*4.8,.492,.31,6)
		f.rod(t,t+Y*.89,3.06,3.26,9)
		for j in 3:
			f.paint(Color("885053").lightened(j*.07))
			var p:=t+Vector3((j-1)*1.98,3.85+(j%2)*1.12,sin(j)*1.33)
			f.rod(p-Y*.762,p+Y*.87,1.84,2.19,6,false)
			f.rod(p+Y*.87,p+Y*1.74,2.19,.51,6)
	return f.mesh()

# A folded timber shade marks each district crossing. Suspended signs sit
# below the arch but well above the footpath. Express cars fly above 17 m.
static func _crossing(deck:int)->Mesh:
	var f:=F.new()
	for s in [-1.,1.]:
		var foot:=Vector3(0,0,s*7.81)
		f.paint(DARK)
		f.box(foot+Y*3.53,Vector3(.86,7.06,.52))
		f.paint(BRASS)
		f.box(foot+Y*.48,Vector3(1.01,.96,.664))
		for u in [-1.,1.]:
			f.paint(Color("934d32"))
			f.box(Vector3(u*1.02,6.04,s*6.38),Vector3(.212,4.31,.356),Basis(X,-s*.75))
			f.box(Vector3(u*1.02,2.37,s*7.806),Vector3(.226,4.74,.34))
			f.paint(LIGHT[deck],.34,.21,.54)
			f.box(Vector3(u*1.142,2.53,s*7.809),Vector3(.037,3.68,.074))
		f.paint(STEEL)
		f.box(foot+Y*6.956,Vector3(4.72,.55,.72))
		f.box(foot+Y*4.587,Vector3(2.43,.31,.462))
	for j in range(-8,9):
		var v:=absf(j*.125)
		var p:=Vector3(0,8.74-v*v*1.59,j*1.014)
		f.paint(Color("ac6944") if j%3 else Color("cd974f"))
		f.box(p,Vector3(5.85,.245,.83),Basis(X,j*.047))
		f.paint(DARK)
		f.box(p-Y*.207,Vector3(4.13,.207,.495),Basis(X,j*.047))
	for s in [-1.,1.]:
		f.paint(STEEL)
		f.box(Vector3(0,7.869,s*2.61),Vector3(.081,1.27,.087))
		f.paint(BRASS)
		f.box(Vector3(0,6.76+s*.624,0),Vector3(.345,.091,7.61))
	f.paint(Color("1b3434"))
	f.box(Y*6.76,Vector3(.327,1.24,7.47))
	f.paint(CREAM,.4,.18,.87)
	f.box(Y*6.066,Vector3(.29,.091,6.62))
	return f.mesh()

static func _walk_markings(w:float)->Mesh:
	var f:=F.new()
	for side in [-1.,1.]:
		var z:float=side*8.33
		f.paint(Color("293233"),.55,.27)
		f.box(Vector3(0,.047,z),Vector3(w,.032,.67))
		f.paint(Color("978976"))
		f.box(Vector3(0,.059,z-side*.373),Vector3(w,.032,.128))
		for i in 8:
			var x:=w*((i+.5)/8.-.5)
			f.paint(Color("111e27"))
			f.box(Vector3(x,.069,z),Vector3(1.76,.019,.499))
			f.paint(Color("647172"))
			for j in 12:f.box(Vector3(x+(j-5.5)*.144,.083,z),Vector3(.079,.017,.455))
		for j in 9:
			f.paint(Color("c8bda4"),.69,.06)
			f.box(Vector3(1.7,.071,side*(8.89+j*.552)),Vector3(4.42,.019,.284))
	for i in 3:
		var x:=(i-1)*w/3.+1.7
		f.paint(Color("5f6666"),.58,.19)
		f.box(Vector3(x,.042,0),Vector3(.59,.047,15.96))
		f.paint(BRASS)
		f.box(Vector3(x+.262,.069,0),Vector3(.041,.018,15.96))
	return f.mesh()

# Street furniture is fixed to its gravity facet. Keep one shape resource
# per size and only a transform per placement on the existing Promenade
# body. As with the floorplates, the body owns these for its whole life.
var _boxes:={}
var _cylinders:={}

static func _attach(body:StaticBody3D,at:Vector3,turn:Basis,shape:Shape3D,alloy:=false):
	# Shared box meshes and the soil beds sit on one body. Ray hits use
	# the owner of the individual shape, not the player's current floor.
	var owner_node:Node=body.get_node("StreetHardware") if alloy else body
	var part:=body.create_shape_owner(owner_node)
	body.shape_owner_set_transform(part,Transform3D(turn,at))
	body.shape_owner_add_shape(part,shape)

func _fixed_box(body:StaticBody3D,at:Vector3,size:Vector3,turn:Basis,alloy:=false):
	if not _boxes.has(size):
		var box_shape:=BoxShape3D.new()
		box_shape.size=size
		_boxes[size]=box_shape
	_attach(body,at,turn,_boxes[size],alloy)

func _fixed_cylinder(body:StaticBody3D,at:Vector3,r:float,h:float,turn:Basis):
	var dims:=Vector2(r,h)
	if not _cylinders.has(dims):
		var cylinder:=CylinderShape3D.new()
		cylinder.radius=r
		cylinder.height=h
		_cylinders[dims]=cylinder
	_attach(body,at,turn,_cylinders[dims])

func _boulevard(host:Node3D,deck:int,span:int,w:float,loading = null):
	if loading: await loading.step()
	_life(host,deck,span)
	var nearby:=Node3D.new()
	nearby.name="OuterStreetDetails"
	nearby.visible=false
	host.add_child(nearby)
	street_props[deck]=nearby
	var colour:Color=LIGHT[deck]
	var lamp_tint := Color("ffe6ce").lerp(colour,.39)
	var power := 10.9 if deck==2 else (9.1 if deck==6 else 7.2)
	var hood:Color=TONES[deck]
	var street:=F.new(loading,"boulevard_street_%d"%deck)
	var paving:=F.new(loading,"boulevard_paving_%d"%deck)
	var details:=F.new(loading,"boulevard_details_%d"%deck)
	var body:=StaticBody3D.new()
	body.name="Promenade"
	var fittings:=Node.new()
	fittings.name="StreetHardware"
	fittings.set_meta(&"impact_surface","metal")
	body.add_child(fittings)
	host.add_child(body)
	var trees:=[]
	var portals:=[]
	var beds:=[]
	var lines:=F.new(loading,"boulevard_lines_%d"%deck)
	var runs:=[]
	for s in [-1.,1.]:
		for x in CAB_STOPS:_bay(lines,Vector3(x,0,s*19.2),colour)
		for x in [-30.,0.,30.]:_arrows(lines,Vector3(x,.046,s*11.05),-s)
		lines.paint(Color("37424a"),.43,.16)
		lines.box(Vector3(0,.017,s*11.05),Vector3(w,.026,3.08))
		lines.paint(Color("b1b3ac"),.43,.17)
		lines.box(Vector3(0,.04,s*9.57),Vector3(w,.013,.078))
		for j in 16:
			lines.box(Vector3(((j+.5)/16.-.5)*w,.039,s*12.52),Vector3(2.46,.014,.098))
	# Both rows of drains repeat at exactly the same offsets on each facet.
	# Keep their original local coordinates and share the road transforms.
	var grates:=F.new(loading,"boulevard_grates_%d"%deck)
	for side in [-1.,1.]:
		var edge:float=side*21.75
		for i in 6:
			var x:float=w*(i/6.-.46)
			grates.paint(DARK)
			grates.box(Vector3(x,.023,edge),Vector3(1.569,.026,.624))
			for j in 13:
				grates.paint(STEEL)
				grates.box(Vector3(x-.68+j*.113,.041,edge),Vector3(.044,.013,.54))
			var center:=Vector3(x+4.,.015,side*19.)
			grates.paint(DARK)
			grates.rod(center,center+Y*.017,.432,-1.,24)
			grates.paint(STEEL)
			grates.ring(center+Y*.016,Y,.354,.017,24,4)
			for j in 5:grates.box(center+Vector3(.0,.022,(j-2)*.083),Vector3(.398,.017,.026))
	for k in range(-span,span+1):
		if loading: await loading.step()
		var tr:=frame(deck,k*w,640.)
		runs.append(tr)
		street.at=tr
		paving.at=tr
		details.at=tr
		# Flush stone sidewalks with a darker granite kerb, inspection
		# hatches and storm slots. Keep the whole width walkable.
		for side in [-1.,1.]:
			var edge:float=side*21.75
			street.paint(Color("323a43"),.39,.14,0.,31)
			street.box(Vector3(0.,.009,edge),Vector3(w,.017,1.19))
			for j in [-1.,1.]:
				street.paint(Color("92928e"),.39,.17,0.,4)
				street.box(Vector3(0.,.021,edge+j*.571),Vector3(w,.03,.174))
			street.paint(Color("4f5256"),.56,.12,0.,4)
			street.box(Vector3(0.,.009,side*18.891),Vector3(w,.016,4.45))
		# A central public walk and two arcades with uninterrupted crossing lanes.
		for z in [-91.,-57.,0.,71.,138.,213.,288.,363.,438.,526.,672.,802.]:
			var width:=17.4 if z==0. else 9.6
			# The through paths on the six outer streets have their own
			# stone verge and cycle paint. Preserve the arcade thresholds.
			if AVENUES.has(z+640.):
				paving.paint(hood)
				paving.panel(Vector3(0,.036,z),Vector2(w+.008,width),Basis(X,-PI*.5))
				continue
			street.paint(DARK.lerp(hood,.29),.56,.24)
			street.box(Z*z+Y*.011,Vector3(w+.22,.021,width))
			for j in 5:
				var stone:=Color("748089") if z<71. else (Color("454f55") if j in [0,4] else Color("646260"))
				street.paint(stone.lerp(hood,.09+.031*posmod(k+j,3)),.48,.12,0.,31)
				street.box(Vector3(0,.026,z+(j-2)*width*.18),Vector3(w,.02,width*.177))
			for s in [-1.,1.]:
				var r:float=z+s*width*.466
				street.paint(colour,.26,.18,.41)
				street.box(Vector3(0.,.032,r),Vector3(w,.024,.13))
			street.paint(DARK)
			for j in 12:
				var x:=((j+.5)/12.-.5)*w
				street.box(Vector3(x,.041,z),Vector3(.036,.016,width*.9))
			for n in 6:
				street.paint(CREAM)
				street.box(Vector3(4.,.051,z+(n-2.5)*.84),Vector3(6.14,.018,.34))
		for s in [-1.,1.]:
			for x in [-26.,28.]:
				var q:=Vector3(x,0,s*15.6)
				beds.append(tr.translated_local(q))
				if k%3==0:
					var gift:int=[Cargo.FRUIT,Cargo.REEF,Cargo.JAR,Cargo.QUARTZ][maxi(0,deck-3)]
					Cargo.stand(host,tr.translated_local(q+Y*.967-Z*s*3.1),[[gift,X*.32],[Cargo.COFFEE+posmod(k+deck*7+int(x+s),18),Vector3.ZERO],[Cargo.TEA if x<0. else Cargo.MAP,-X*.32]])
				trees.append(tr.translated_local(q+Y*.73).rotated_local(Y,k*.8+s*1.82))
				_fixed_cylinder(body,tr*(q+Y*.44),3.34,.88,tr.basis)
				_fixed_cylinder(body,tr*(q+Y*2.82),.54,4.4,tr.basis)
			for x in [-39.,-13.,17.,39.]:
				var pt:=Vector3(x,0,s*9.3)
				details.paint(DARK)
				details.box(pt+Y*2.67,Vector3(.29,5.34,.4))
				details.paint(hood)
				details.box(pt+Y*5.45,Vector3(.46,.52,2.84))
				details.paint(CREAM,.26,.24,1.2)
				details.box(pt+Y*5.17,Vector3(.29,.08,2.68))
				city.lamps.mount(deck,tr,pt+Vector3(0,5.04,-s*.94),pt+Vector3(-1.46,0,-s*2.16),
					lamp_tint,power,11.5,53.,.135,.07 if deck==2 else .012)
				details.paint(colour,.23,.26,.65)
				details.box(pt+Y*1.6-Z*s*.21,Vector3(.07,2.4,.04))
				_fixed_box(body,tr*(pt+Y*2.66),Vector3(.3,5.33,.41),tr.basis,true)
		# A pair of connected shade galleries on alternate bays.
		if k%2==0:
			var x:float=-23. if k%4==0 else 25.
			portals.append(tr.translated_local(X*x))
			for side in [-1.,1.]:
				city.lamps.mount(deck,tr,Vector3(x,8.06,side*5.3),Vector3(x+1.3,0,side*3.1),
					colour.lerp(Color.WHITE,.26),power*1.12,14.,50.,.2,.061)
			for s in [-1.,1.]:
				_fixed_box(body,tr*Vector3(x,4.31,s*7.9),Vector3(1.19,8.62,.72),tr.basis,true)
		if absi(k)<=4:
			for x in [-31.,33.]:
				var place:=tr*Vector3(x,4.,8.995)
				var route:=Kit.label(body,"0%d     /     "%deck+NAMES[deck].to_upper(),place,93,colour,1.,Vector3.ZERO,Kit.Type.DIN,"glass")
				route.visibility_range_end=92.
				route.basis=tr.basis
				details.paint(DARK)
				details.box(Vector3(x,4.,8.79),Vector3(7.71,1.,.4))
				details.box(Vector3(x,2.,8.79),Vector3(.22,4.,.31))
				_fixed_box(body,tr*Vector3(x,2.,8.79),Vector3(.22,4.,.31),tr.basis,true)
		if k==0:
			for z in [511. if deck==2 else 516.,549.,626.,704.,841.,991.,1135.,1187.]:
				details.at=frame(deck,0.,z)
				details.paint(DARK)
				details.box(Vector3(9.4,4.28,0.),Vector3(6.18,1.07,.32))
				details.paint(colour,.29,.24,.65)
				details.box(Vector3(9.4,3.71,0.),Vector3(6.18,.07,.28))
				var front:Vector3=details.at*Vector3(9.4,4.29,-.164)
				var toward:=Kit.label(body,NAMES[deck].to_upper()+"   >" if z<640. else (LANDMARKS[deck-2].to_upper() if z>=991. else "SKYLINE   ROW"),front,87,colour,1.,Vector3.ZERO,Kit.Type.DIN,"glass")
				var back:=Kit.label(body,"<   RING EXPRESS",front+details.at.basis.z*.328,82,colour,1.,Vector3.ZERO,Kit.Type.DIN,"glass")
				toward.basis=details.at.basis*Basis(Y,PI)
				back.basis=details.at.basis
				toward.visibility_range_end=80.
				back.visibility_range_end=80.
				# Suspended wayfinding blades leave the approach and all doors clear.
				for side in [-1.,1.]:
					details.paint(STEEL)
					details.box(Vector3(9.4+side*2.38,7.14,0.),Vector3(.064,5.1,.064))
				details.box(Vector3(9.4,9.61,0.),Vector3(15.4,.22,.23))
				for side in [-1.,1.]:
					var x0:float=9.4+7.54*side
					details.box(Vector3(x0,4.8,0.),Vector3(.22,9.62,.23))
					_fixed_box(body,details.at*Vector3(x0,4.8,0.),Vector3(.22,9.62,.23),details.at.basis,true)
			for z in range(506,1198,3):
				details.at=frame(deck,0.,float(z))
				details.paint(colour,.37,.18,.46)
				details.box(Vector3(9.4,.039,0.),Vector3(.14,.028,2.24))
	var stone_mat:=Finish.material("relay_clad",deck)
	if loading: await loading.step()
	street.place(host,"CourtStone",stone_mat,0.,false,loading)
	F.many(host,"CourtGrates",grates.mesh(),stone_mat,runs,[],0.,false,0.,240.)
	paving.place(host,"Cycleway",Mats.sm("relay_cycleway",ROAD_SCAN.merged({"rain_street":deck==2})),0.,false)
	var lane_mesh:=lines.mesh()
	DetailGrid.many(host,"StreetLanes",lane_mesh,mat,runs,[],290.,false,0.,195.)
	if loading: await loading.step()
	details.place(host,"StreetLighting",mat,0.,false,loading)
	if loading: await loading.step()
	var bed:=F.new()
	bed.paint(STEEL)
	bed.rod(Vector3.ZERO,Y*.84,2.94,3.38,18)
	bed.paint(BRASS if deck<5 else colour)
	bed.ring(Y*.74,Y,3.31,.097,18,5)
	bed.paint(hood)
	bed.rod(Y*.81,Y*.9,2.66,2.61,18)
	for j in 16:
		bed.paint(CREAM if j%4==0 else hood)
		bed.box(Vector3(3.1*cos(j*PI/8.),.88,3.1*sin(j*PI/8.)),Vector3(.73,.16,1.16),Basis(Y,-j*PI/8.))
	# Tree islands and paired light standards frame the new traffic streets.
	# The through route on x=9.4 and the cross-block lanes stay unobstructed.
	var lamps:=F.new()
	lamps.paint(DARK)
	lamps.rod(Vector3.ZERO,Y*5.62,.156,.101)
	lamps.paint(STEEL)
	lamps.bevel(Y*5.61,Vector3(.31,.17,2.37))
	for side in [-1.,1.]:
		lamps.rod(Y*4.91,Y*5.52+Z*side*.79,.043,.026,6)
		lamps.bevel(Vector3(0,5.555,side*.918),Vector3(.294,.19,.44))
	for y in [.16,.55,.61,4.88]:
		lamps.rod(Y*y,Y*(y+.07),.154 if y>1. else .192,-1.,8)
	lamps.paint(BRASS,.29,.61)
	lamps.rod(Y*.23,Y*.55,.165,-1.,8)
	lamps.paint(CREAM,.44,.21,1.12)
	lamps.box(Y*5.49,Vector3(.21,.08,2.24))
	var poles:=[]
	var avenues:=[]
	var islands:=[]
	var parked:=[[],[]]
	var prints:=[]
	var shadows:=[]
	var crossings:=[]
	var spans:=[]
	var winter_gardens:=[]
	for k in range(-span,span+1):
		for z in AVENUES:
			var tr:=frame(deck,k*w,z)
			avenues.append(tr)
			# The decorated pair alternates with an open stretch around
			# the express crossing. Leave the centre clear for wayfinding.
			var festival:=posmod(AVENUES.find(z)+deck,3)
			var garden:bool=z in [853.,1003.,1312.] and posmod(k+AVENUES.find(z),4)==2
			if garden:winter_gardens.append(tr.translated_local(X*(-36.)))
			else:spans.append(tr.translated_local(X*(-36. if festival!=2 else -10.)))
			if festival!=0:spans.append(tr.translated_local(X*19.))
			if not garden:
				var x0:= -36. if festival!=2 else -10.
				city.lamps.mount(deck,tr,Vector3(x0,6.68,0),Vector3(x0,0,0),colour.lerp(Color("ffcd91"),.54),
					power*.76,13.,58.,0.,.088)
			if posmod(k+AVENUES.find(z),3)==2:
				var gate:=tr.translated_local(X*1.7)
				crossings.append(gate)
				for s in [-1.,1.]:
					_fixed_box(body,gate*Vector3(0,3.52,s*7.81),Vector3(2.31,7.04,.55),gate.basis,true)
					if absi(k)<=4:
						var title:="0%d    /    %s"%[deck,NAMES[deck].to_upper()]
						var board:=Kit.label(body,title,gate*Vector3(.18*s,6.76,0),146,CREAM,1.12,Vector3.ZERO,Ui.head)
						board.basis=gate.basis*Basis(Y,s*PI*.5)
						board.visibility_range_end=197.
				_fixed_box(body,gate*(Y*6.76),Vector3(.345,1.39,7.61),gate.basis,true)
			for s in [-1.,1.]:
				for x in [-24.,29.,42.]:
					if (x==42. and s<0.) or (x<42. and x*s>0.):continue
					var planter:=tr.translated_local(Vector3(x,0.,s*7.364))
					if s<0.:planter=planter.rotated_local(Y,PI)
					islands.append(planter)
					# Dock at the short end of a planter. Never extend the
					# collision onto the pavement, car lane, or crossing.
					var code:=posmod(k*11+deck*3+int(x)+AVENUES.find(z)*7,9)
					if code<4 or (k==0 and x==42. and z==853.):
						var rack:=planter.translated_local(Vector3(-3.76,0.,-.165))
						parked[code%2].append(rack)
						_fixed_box(body,rack*Vector3(0.,.51,.02),Vector3(1.76,1.02,.52),rack.basis,true)
						for hub in [-.565,.535]:
							shadows.append(rack.translated_local(Vector3(hub,.009,0.)).scaled_local(Vector3(.86,1.,.63)))
							prints.append(Color(.097,.046,.041,.89))
						shadows.append(rack.translated_local(Vector3(0.,.008,.119)).scaled_local(Vector3(1.54,1.,.94)))
						prints.append(Color(.557,.138,.091,.41))
					for end in [-1.86,1.86]:
						shadows.append(planter.translated_local(Vector3(end,.018,-.13)).scaled_local(Vector3(1.41,1.,1.99)))
						prints.append(Color(.232,.462,.104,.71))
					shadows.append(planter.translated_local(Vector3(0,.017,.15)).scaled_local(Vector3(6.36,1.,2.72)))
					prints.append(Color(2.26,.5,.21,.43))
					_fixed_box(body,planter*Vector3(0,.392,.273),Vector3(4.856,.784,.904),planter.basis)
					_fixed_box(body,planter*Vector3(0,.278,-.458),Vector3(4.81,.556,.566),planter.basis)
				var q:=Vector3(15.5*s,0,s*13.86)
				beds.append(tr.translated_local(q))
				trees.append(tr.translated_local(q+Y*.73).rotated_local(Y,k*.84+s*1.7))
				_fixed_cylinder(body,tr*(q+Y*.44),3.36,.89,tr.basis)
				_fixed_cylinder(body,tr*(q+Y*2.82),.55,4.4,tr.basis)
				for x in [-36.,-10.,19.,36.]:
					var stem:=Vector3(x,0.,s*8.48)
					var post:=tr.translated_local(stem)
					if s<0.:post=post.rotated_local(Y,PI)
					poles.append(post)
					shadows.append(post.translated_local(Y*.018).scaled_local(Vector3(1.49,1.,1.49)))
					prints.append(Color(.185,.185,.185,.73))
					# The twin diffusers straddle the pole. Offset the key
					# towards the seating, clear of the centre shaft.
					city.lamps.mount(deck,post,Vector3(0,5.37,-.89),Vector3(-1.84,.3,-1.48),
						lamp_tint,power,11.6,56.,.14,.067 if deck==2 else .014)
					if not garden or x!=-36.:
						_fixed_box(body,tr*(stem+Y*2.81),Vector3(.31,5.62,.31),tr.basis,true)
	DetailGrid.many(host,"OuterLanes",lane_mesh,mat,avenues,[],360.,false,0.,144.)
	DetailGrid.many(nearby,"AvenueGrates",_walk_markings(w),mat,avenues,[],139.,false,0.,110.)
	DetailGrid.many(nearby,"BenchFrames",_seat(deck),Finish.material("relay_clad",deck),islands,[],163.,true,0.,92.,&"street_reflector")
	preload("res://scripts/relay_bench.gd").install(nearby,islands,deck)
	DetailGrid.many(nearby,"PlantedBenches",_planter(deck),mat,islands,[],101.,true,0.,69.)
	var rubber:=PlaneMesh.new()
	rubber.size=Vector2(2.,2.)
	DetailGrid.many(nearby,"RackContact",rubber,Mats.sm("relay_street_contact"),shadows,prints,47.,false,0.,136.)
	for kind in 2:
		var enamel_tint:=Color("62b8b1") if kind==0 else Color("df9639")
		DetailGrid.many(nearby,"RackBikes",_commuter(enamel_tint,kind==0),mat,parked[kind],[],84.,true,0.,136.)
	if deck==3:
		# Fallen cherry petals catch in the lee of the low bench plinth.
		# Only the windrows extend onto the pedestrian paving.
		var petals:=F.new()
		var rng:=RandomNumberGenerator.new()
		rng.seed=3227
		for j in 107:
			var v:=rng.randf()
			var x:=rng.randf_range(-2.97,3.39)+v*v*1.64
			var z:=-.25-v*v*rng.randf_range(.59,3.05)
			if absf(x)<2.39:z=minf(z,-.846)
			petals.paint(Color(1.,rng.randf(),1.))
			var tilt:=Basis(Y,rng.randf()*TAU)*Basis(X,-1.57)
			petals.panel(Vector3(x,rng.randf_range(.006,.013),z),Vector2(.034,.049)*rng.randf_range(.55,1.23),tilt)
		DetailGrid.many(nearby,"PetalDrifts",petals.mesh(),Mats.sm("relay_blossom"),islands,[],36.,false,0.,89.)
	F.many(host,"MarketCrossings",_crossing(deck),mat,crossings,[],1710.,true,0.,280.)
	if deck==3:
		var first:=host.get_child_count()
		F.many(host,"DistantAvenues",_avenue_distance(w),mat,avenues,[],2680.,false,0.,225.)
		for index in range(first,host.get_child_count()):
			var distant:=host.get_child(index) as MultiMeshInstance3D
			distant.visibility_range_begin=427.
			distant.visibility_range_begin_margin=25.
	DetailGrid.many(host,"AvenueLights",lamps.mesh(),mat,poles,[],288.,true,0.,96.,&"street_reflector")
	DetailGrid.many(nearby,"AvenueMarkers",_avenue_detail(deck),mat,poles,[],146.,true,0.,114.)
	_banners(nearby,deck,poles)
	var broadsides:=[]
	preload("res://scripts/relay_orangery.gd").build(host,body,deck,winter_gardens,broadsides)
	_banners(nearby,deck,broadsides)
	var garland:=preload("res://scripts/relay_promenade.gd").festoon(deck)
	DetailGrid.many(nearby,"MarketLanterns",garland,mat,spans,[],175.,false,0.,128.,&"street_reflector")
	DetailGrid.many(host,"CourtyardSeats",bed.mesh(),mat,beds,[],310.,true)
	if loading: await loading.step()
	if deck==3:G.spring_walk(host,body,runs,w,beds)
	if deck>=4:
		city.districts.plant_trees(host,deck,trees,"AvenueTrees",510.)
	else:
		var branch:=G.tree(0 if deck==2 else 2,48+deck)
		var leaf:=G.Canopy.material({"tint":Color("83a990") if deck==2 else Color("9eb653"),"petals":.77 if deck==3 else .023,"petal":Color("ffc8d6")})
		F.many(host,"AvenueTrunks",branch[0],G.bark_material(),trees,[],445.,true)
		F.many(host,"AvenueCanopy",branch[1],leaf,trees,[],445.,true)
	var arch:=F.new()
	for s in [-1.,1.]:
		arch.paint(DARK)
		arch.box(Vector3(0.,4.3,7.9*s),Vector3(1.19,8.6,.72))
		arch.paint(hood)
		arch.box(Vector3(0.,6.7,7.9*s),Vector3(3.4,2.47,.94))
		arch.paint(colour,.27,.37,.7)
		arch.box(Vector3(0.,4.,7.51*s),Vector3(.18,7.97,.06))
		arch.paint(CREAM)
		arch.rod(Vector3(0,6.6,7.9*s),Vector3(0,9.04,4.7*s),.27,.21,9)
	for j in 11:
		var x:float=(j-5)*1.02
		var h:=9.05+sin(x*.49+deck)*.69
		arch.paint(hood if j%2==0 else WALL[deck])
		arch.box(Vector3(x,h,0),Vector3(.91,.37,17.81),Basis(Z,cos(x*.49+deck)*.31))
		if j%2==0:
			arch.paint(colour,.37,.21,.46)
			arch.box(Vector3(x,h-.21,0),Vector3(.17,.054,15.92))
	for side in [-1.,1.]:
		arch.paint(STEEL)
		arch.box(Vector3(0,8.48,side*7.9),Vector3(11.33,.83,.69))
	DetailGrid.many(host,"FoldedPergola",arch.mesh(),mat,portals,[],680.,true,0.,146.,&"street_reflector")

# Distant buildings retain their real footprint and floor count. Only the
# timber, vents, individual shades and room lighting swap to a cheaper skin.
func silhouette(key:Vector3i,row:Array,near_node:Node3D):
	if key.x<0:return
	var deck:=key.x+2
	var poses:=[]
	var codes:=[]
	for d in row:
		var h:float=d.n*3.8
		poses.append(d.frame.translated_local(Vector3(0,h*.5,-d.size.y*.5)).scaled_local(Vector3(d.size.x,h,d.size.y)))
		var shade:Color=enamel(d)
		# Keep the same style index when a whole street switches to boxes.
		codes.append(Color(shade.r,shade.g,shade.b,d.n*32+(d.id%4)*8+d.style+1))
	var far:=F.many(near_node.get_parent(),"Skyline",box,facades,poses,codes,0.,false,0.,8000.)
	near_node.visible=absi(key.y)<=5
	far.visible=not near_node.visible
	groups[key]=[near_node,far]

# The rain screen is independent of interior streaming. It remains in place
# while glass, hall doors and the actual stairwell replace the distant skin.
func dress(plots:Array, loading = null):
	for deck in 7:
		if loading: await loading.step()
		var host:Node3D=city.districts.hosts[deck]
		var frame_mat:=Finish.material("relay_clad",deck)
		var belts:=[]
		var caps:=[[],[],[]]
		var colour:Color=LIGHT[deck]
		for d in plots:
			if d.deck!=deck or d.n<2:continue
			var t:Transform3D=d.frame
			if deck>=2:
				# Key the entry and door hardware from the transom strip.
				city.lamps.mount(deck,t,Vector3(-1.16,3.14,.53),Vector3(.32,.23,1.97),
					colour.lerp(Color("fff2d9"),.55),4.33,6.85,51.,.086)
			var h:float=d.n*3.8
			for i in range(d.n,0,-(3+d.id%4)):
				belts.append(t.translated_local(Y*i*3.8).scaled_local(Vector3(d.size.x/15.2,1.,d.size.y/11.4)))
			caps[d.id%3].append(t.translated_local(Y*h))
		var belt:=F.new()
		var trim:Color=STEEL.lerp(TONES[deck],.22)
		belt.paint(trim,.37,.38)
		for side in [-1.,1.]:
			belt.box(Vector3(side*7.672,-.254,-5.64),Vector3(.27,.238,11.56))
		belt.box(Vector3(0.,-.254,-11.41),Vector3(15.56,.238,.24))
		belt.paint(Color("4a5051"))
		belt.box(Vector3(0.,-.31,.065),Vector3(15.4,.153,.145))
		belt.paint(colour,.31,.29,.14)
		belt.box(Vector3(0.,-.36,-11.53),Vector3(15.24,.064,.05))
		DetailGrid.many(host,"Cornices",belt.mesh(),frame_mat,belts,[],495.,false,0.,133.)
		for index in 3:
			var cap:=F.new()
			# Antenna plinths sit on the two existing roof fan housings.
			for s in [-1.,1.]:
				var v:=Vector3(s*2.7,.38,-7.752)
				cap.paint(DARK)
				cap.box(v+Y*.23,Vector3(2.83,.46,1.71))
				cap.paint(trim)
				cap.box(v+Y*.51,Vector3(2.94,.14,1.82))
				match index:
					0:
						cap.paint(TONES[deck])
						cap.rod(v+Y*.55,v+Y*2.7,.75,.69,9)
						cap.paint(colour,.3,.21,.53)
						for y in [.73,2.47]:cap.ring(v+Y*y,Y,.752,.059,9,4)
					1:
						cap.paint(STEEL)
						cap.box(v+Y*1.48,Vector3(2.77,1.82,1.51))
						cap.paint(trim)
						for j in 4:cap.box(v+Y*(.74+j*.57),Vector3(2.84,.096,1.6))
						cap.paint(colour,.31,.27,.66)
						cap.box(v+Y*2.56,Vector3(2.43,.12,1.39))
					2:
						cap.paint(DARK)
						cap.rod(v+Y*.51,v+Y*2.61,.38,.24,8)
						cap.paint(trim)
						cap.rod(v+Y*2.1,v+Y*5.32,.16,.062,7)
						cap.paint(colour,.23,.33,1.2)
						cap.rod(v+Y*5.32,v+Y*5.86,.084,.084,7)
			if not caps[index].is_empty():DetailGrid.many(host,"RoofPlant",cap.mesh(),mat,caps[index],[],662.,false,0.,142.)

static func roof_collision(root:StaticBody3D,d:Dictionary):
	var form:int=d.id%3
	for s in [-1.,1.]:
		var pt:=Vector3(s*2.7,4.18,-7.752)
		Kit.box_part(root,pt+Y*.29,Vector3(2.92,.58,1.79))
		if form==1:Kit.box_part(root,pt+Y*1.56,Vector3(2.78,2.06,1.54))
		elif form==0:Kit.cylinder_part(root,pt+Y*1.62,.736,2.14)
		else:
			Kit.cylinder_part(root,pt+Y*1.56,.346,2.13)
			Kit.cylinder_part(root,pt+Y*4.17,.127,3.35)

func _life(host:Node3D,deck:int,span:int):
	var crowd=preload("res://scripts/relay_crowd.gd")
	var radius:=RingCity.TF-RingCity.PAVING if deck==2 else RingCity.LF
	var limit:float=span*RingCity.STEP
	var traffic:=[]
	var carts:=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=905+deck
	for i in int(248*city.st.detail):
		var angle:=rng.randf_range(-limit,limit)
		var z:float=[635.3,637.1,642.4,644.7,549.,583.,711.,853.,1003.,1166.,1312.,1442.][i%12]+rng.randf_range(-.71,.71)
		var pace:=rng.randf_range(.67,1.42)*(1. if i%2==0 else -1.)
		traffic.append([angle,z,pace,rng.randf()])
	for j in int(23*city.st.detail):
		carts.append([rng.randf_range(-limit,limit),640.,2.86,rng.randf()])
	var config:={"floor_r":radius-.059,"span":limit,"hide":1.31,"air":.44 if deck==2 else 0.}
	var people:Node3D=crowd.fill(host,"ArcadeTraffic",traffic,config,.24 if deck==2 else 0.,false)
	people.position=L.shift(deck)
	crowd.place(people,"Couriers",crowd.cart(),carts,config.merged({"bob":0.,"hide":1.7},true))
	for mi in people.get_children():mi.custom_aabb=AABB(Vector3(-2690.,-70.,536.),Vector3(5380.,1050.,RingCity.LZ1-536.))

func _west_detail(f,body,deck:int):
	var c:Color=LIGHT[deck]
	for j in 8:
		var x:=-151.-j*44.
		var p:=Vector3(x,0,206.)
		Cargo.stand(body,Transform3D(Basis.IDENTITY,p-Z*2.18+Y*.666),[
			[Cargo.ROTOR+posmod(j*3+deck,24),X*.68],[Cargo.ARRAY+posmod(j+deck,6),-X*.65],[Cargo.LETTER+posmod(j+deck*6,12),Vector3.ZERO],
			[Cargo.BOX,X*2.8],[Cargo.TOOL if deck==0 else Cargo.CAMERA,-X*2.6],[Cargo.COIL,X*1.42],[Cargo.LENS if deck==1 else Cargo.CELL,-X*1.3]])
		f.paint(STEEL)
		f.box(p+Y*.33,Vector3(13.,.66,4.84))
		Kit.box_part(body,p+Y*.33,Vector3(13.,.66,4.84))
		f.paint(c,.34,.23,.58)
		f.box(p+Vector3(0,.49,-2.47),Vector3(12.9,.064,.11))
		if deck==0:
			for n in 3:
				var count:=1+posmod(j+n,3)
				var off:=p+X*(n-1)*4.
				for m in count:
					var q:=off+Y*(1.59+m*1.87)
					if m==0:Cargo.locker(body,q+Vector3(0.,-.21,-1.825),Basis(Y,PI),j+n)
					f.paint([BRASS,STEEL,Color("8b4831")][(n+m+j)%3])
					f.box(q,Vector3(3.72,1.8,3.61))
					f.paint(DARK)
					for t in [-1.,1.]:
						f.box(q+X*t*1.49,Vector3(.19,1.85,3.72))
						f.box(q+Vector3(0,t*.74,-1.82),Vector3(3.71,.14,.14))
					f.paint(CREAM)
					f.box(q+Vector3(.71,0,-1.83),Vector3(.93,.38,.05))
				Kit.box_part(body,off+Y*(.66+count*.935),Vector3(3.72,count*1.87,3.72))
		else:
			f.paint(DARK)
			f.rod(p+Y*.64,p+Y*1.44,2.21,1.82,20)
			Kit.cylinder_part(body,p+Y*1.01,2.17,.86)
			f.paint(c,.24,.33,.41)
			f.ball(p+Y*4.51,Vector3.ONE*1.43,22,14)
			Kit.cylinder_part(body,p+Y*4.51,1.41,2.87)
			for n in 4:
				f.paint(CREAM if n%2 else c,.32,.2,.42)
				f.ring(p+Y*4.51,Vector3(.21*j,1.,.43*n),2.24+n*.48,.054,38,6)
		f.paint(DARK)
		f.box(Vector3(x,8.94,209.),Vector3(22.,3.23,.58))
		Kit.label(body,("CARGO   /   " if deck==0 else "LENS   /   ")+"%02d"%(j+1),Vector3(x,8.94,208.702),486,c,1.,Y*180.,Kit.Type.DIN,"glass").visibility_range_end=112.
		for z in [189.,139.]:
			var pos:=Vector3(x,0,z)
			f.paint(DARK)
			f.box(pos+Y*.26,Vector3(5.6,.52,1.46))
			f.paint(BRASS)
			for m in 5:f.box(pos+Y*.545+Z*(m-2)*.28,Vector3(5.58,.08,.245))
			Kit.box_part(body,pos+Y*.29,Vector3(5.6,.58,1.46))
		# Lit rails above the freight route.
		f.paint(DARK)
		f.box(Vector3(x,12.,197.6),Vector3(1.51,1.33,22.6))
		for z in [191.,203.]:
			f.box(Vector3(x,27.,z),Vector3(.36,30.,.36))
			f.paint(STEEL)
			f.box(Vector3(x-2.,12.,z),Vector3(44.,1.8,1.25))
			f.paint(c,.26,.18,.81)
			f.box(Vector3(x-2.,11.04,z),Vector3(42.,.12,.46))
			f.paint(DARK)
