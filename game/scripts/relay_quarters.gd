extends RefCounted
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
	box.size=Vector3.ONE
	mat=Mats.sm("relay_prop")
	facades=Mats.sm("relay_residence")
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
	Kit.label(body,NAMES[deck].to_upper()+"   /   WEST",Vector3(portal+.23,4.3,199.),88,c,1.,Y*90.,Ui.head)
	Kit.label(body,"RING EXPRESS    /    EAST",Vector3(portal-.15,4.3,199.),78,c,1.,Y*-90.,Ui.head)
	_west_detail(f,body,deck)
	for i in 10:
		var x:=-143.-i*36.
		for z in [139.,196.47]:_bay(f,Vector3(x,0,z),c)
		_arrows(f,Vector3(x,.038,193.),1.)
		_arrows(f,Vector3(x,.038,201.56),-1.)
	f.place(body,"Arcade",mat)
	floor_mesh.place(body,"Paving",Finish.material("relay_concourse",deck,{"upper":deck==1}))

func view(eye:Vector3,zone:String,tier:int):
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

func _boulevard(host:Node3D,deck:int,span:int,w:float,loading = null):
	if loading: await loading.step()
	_life(host,deck,span)
	var colour:Color=LIGHT[deck]
	var hood:Color=TONES[deck]
	var street:=F.new()
	var details:=F.new()
	var body:=StaticBody3D.new()
	body.name="Promenade"
	host.add_child(body)
	var trees:=[]
	var portals:=[]
	var beds:=[]
	var lines:=F.new()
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
	for k in range(-span,span+1):
		if loading: await loading.step()
		var tr:=frame(deck,k*w,640.)
		runs.append(tr)
		street.at=tr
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
			for i in 6:
				var x:float=w*(i/6.-.46)
				street.paint(DARK)
				street.box(Vector3(x,.023,edge),Vector3(1.569,.026,.624))
				for j in 13:
					street.paint(STEEL)
					street.box(Vector3(x-.68+j*.113,.041,edge),Vector3(.044,.013,.54))
				var center:=Vector3(x+4.,.015,side*19.)
				street.paint(DARK)
				street.rod(center,center+Y*.017,.432,-1.,24)
				street.paint(STEEL)
				street.ring(center+Y*.016,Y,.354,.017,24,4)
				for j in 5:street.box(center+Vector3(.0,.022,(j-2)*.083),Vector3(.398,.017,.026))
		# A central public walk and two arcades with uninterrupted crossing lanes.
		for z in [-91.,-57.,0.,71.,138.,213.,288.,363.,438.,526.,672.,802.]:
			var width:=17.4 if z==0. else 9.6
			street.paint(DARK.lerp(hood,.29),.56,.24)
			street.box(Z*z+Y*.011,Vector3(w+.22,.021,width))
			for j in 5:
				street.paint(Color("748089").lerp(hood,.11+.031*posmod(k+j,3)),.27,.12,0.,31)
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
				Kit.cylinder_part(body,tr*(q+Y*.44),3.34,.88,tr.basis)
				Kit.cylinder_part(body,tr*(q+Y*2.82),.54,4.4,tr.basis)
			for x in [-39.,-13.,17.,39.]:
				var pt:=Vector3(x,0,s*9.3)
				details.paint(DARK)
				details.box(pt+Y*2.67,Vector3(.29,5.34,.4))
				details.paint(hood)
				details.box(pt+Y*5.45,Vector3(.46,.52,2.84))
				details.paint(CREAM,.26,.24,1.2)
				details.box(pt+Y*5.17,Vector3(.29,.08,2.68))
				details.paint(colour,.23,.26,.65)
				details.box(pt+Y*1.6-Z*s*.21,Vector3(.07,2.4,.04))
				Kit.box_part(body,tr*(pt+Y*2.66),Vector3(.3,5.33,.41),tr.basis)
		# A pair of connected shade galleries on alternate bays.
		if k%2==0:
			var x:float=-23. if k%4==0 else 25.
			portals.append(tr.translated_local(X*x))
			for s in [-1.,1.]:
				Kit.box_part(body,tr*Vector3(x,4.31,s*7.9),Vector3(1.19,8.62,.72),tr.basis)
		if absi(k)<=4:
			for x in [-31.,33.]:
				var place:=tr*Vector3(x,4.,9.01)
				Kit.label(body,"0%d     /     "%deck+NAMES[deck].to_upper(),place,93,colour,1.,Vector3.ZERO,Ui.head).visibility_range_end=92.
				details.paint(DARK)
				details.box(Vector3(x,4.,8.79),Vector3(7.71,1.,.4))
				details.box(Vector3(x,2.,8.79),Vector3(.22,4.,.31))
				Kit.box_part(body,tr*Vector3(x,2.,8.79),Vector3(.22,4.,.31),tr.basis)
		if k==0:
			for z in [511. if deck==2 else 516.,549.,626.,704.,841.,991.,1135.,1187.]:
				details.at=frame(deck,0.,z)
				details.paint(DARK)
				details.box(Vector3(9.4,4.28,0.),Vector3(6.18,1.07,.32))
				details.paint(colour,.29,.24,.65)
				details.box(Vector3(9.4,3.71,0.),Vector3(6.18,.07,.28))
				var front:Vector3=details.at*Vector3(9.4,4.29,-.18)
				Kit.label(body,NAMES[deck].to_upper()+"   >" if z<640. else (LANDMARKS[deck-2].to_upper() if z>=991. else "SKYLINE   ROW"),front,87,colour,1.,Y*180.,Ui.head).visibility_range_end=80.
				Kit.label(body,"<   RING EXPRESS",front+Z*.36,82,colour,1.,Vector3.ZERO,Ui.head).visibility_range_end=80.
				# Suspended wayfinding blades leave the approach and all doors clear.
				for side in [-1.,1.]:
					details.paint(STEEL)
					details.box(Vector3(9.4+side*2.38,7.14,0.),Vector3(.064,5.1,.064))
				details.box(Vector3(9.4,9.61,0.),Vector3(15.4,.22,.23))
				for side in [-1.,1.]:
					var x0:float=9.4+7.54*side
					details.box(Vector3(x0,4.8,0.),Vector3(.22,9.62,.23))
					Kit.box_part(body,details.at*Vector3(x0,4.8,0.),Vector3(.22,9.62,.23),details.at.basis)
			for z in range(506,1198,3):
				details.at=frame(deck,0.,float(z))
				details.paint(colour,.37,.18,.46)
				details.box(Vector3(9.4,.039,0.),Vector3(.14,.028,2.24))
	if loading: await loading.step()
	street.place(host,"CourtStone",Finish.material("relay_clad",deck),0.,false,loading)
	if loading: await loading.step()
	F.many(host,"StreetLanes",lines.mesh(),mat,runs,[],290.,false,0.,195.)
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
	for k in range(-span,span+1):
		for z in AVENUES:
			var tr:=frame(deck,k*w,z)
			avenues.append(tr)
			for s in [-1.,1.]:
				var q:=Vector3(15.5*s,0,s*13.86)
				beds.append(tr.translated_local(q))
				trees.append(tr.translated_local(q+Y*.73).rotated_local(Y,k*.84+s*1.7))
				Kit.cylinder_part(body,tr*(q+Y*.44),3.36,.89,tr.basis)
				Kit.cylinder_part(body,tr*(q+Y*2.82),.55,4.4,tr.basis)
				for x in [-36.,-10.,19.,36.]:
					var stem:=Vector3(x,0.,s*8.48)
					poles.append(tr.translated_local(stem))
					Kit.box_part(body,tr*(stem+Y*2.81),Vector3(.31,5.62,.31),tr.basis)
	F.many(host,"OuterLanes",lines.mesh(),mat,avenues,[],360.,false,0.,144.)
	F.many(host,"AvenueLights",lamps.mesh(),mat,poles,[],288.,true)
	F.many(host,"CourtyardSeats",bed.mesh(),mat,beds,[],310.,true)
	if loading: await loading.step()
	if deck==3:G.spring_walk(host,body,runs,w,beds)
	if deck>=4:
		var mesh:Mesh=city.districts._piece(deck,1).mesh()
		F.many(host,"AvenueTrees",mesh,mat,trees,[],510.,true)
	else:
		var branch:=G.tree(0 if deck==2 else 2,48+deck)
		var leaf:=Mats.sm("relay_leaf",{"tint":Color("83a990") if deck==2 else Color("9eb653"),"petals":.77 if deck==3 else .023,"petal":Color("ffc8d6")})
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
	F.many(host,"FoldedPergola",arch.mesh(),mat,portals,[],680.,true)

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
		codes.append(Color(shade.r,shade.g,shade.b,d.n))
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
		F.many(host,"Cornices",belt.mesh(),frame_mat,belts,[],495.,false,0.,133.)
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
			if not caps[index].is_empty():F.many(host,"RoofPlant",cap.mesh(),mat,caps[index],[],662.,false,0.,142.)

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
		Kit.label(body,("CARGO   /   " if deck==0 else "LENS   /   ")+"%02d"%(j+1),Vector3(x,8.94,208.66),486,c,1.,Y*180.,Ui.head).visibility_range_end=112.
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
