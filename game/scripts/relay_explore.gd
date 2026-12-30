extends Node3D
## Free-roam venues and optional activities. Progress belongs to this shore visit.
const Walks=preload("res://scripts/relay_walks.gd")
const Passenger=preload("res://scripts/relay_passenger.gd")
const Lift=preload("res://scripts/relay_lift.gd")
const T=preload("res://scripts/relay_transit.gd")
const G=preload("res://scripts/relay_garden.gd")
const D=preload("res://scripts/relay_district.gd")
const Y:=Vector3.UP
var shore
var line:=Passenger.new()
var anchors:={}
var rotors:={}
var flights:={}
var airborne:={}
var racers:=[]
var score:Label3D
var leaves:Node3D
var blossom:Node3D
var time:=0.
var race:=0.
var boosts:=0
var last_lap:=0
var growth:=0.
var items:={}
var speed:={}
var boarding_point := {}
var places:=[[],[],[],[],[],[],[]]
var target:Dictionary={}
var pin={}
var old_marker

func prepare(s, loading):
	shore=s
	name="OpenRelay"
	await Walks.new().build(self, loading)
	add_child(line)
	await line.build(s, loading)

func open():
	_catalogue()
	_animate(0.)

func action(id:String,venue:Node3D,point:Vector3,r:float):
	var at:=venue.to_global(point)
	anchors[id]=to_local(at)
	shore.ch.add_use(at,func():return _prompt(id),func():_use(id),r)

func _prompt(id:String)->String:
	match id:
		"Echo":return "Tune the orbital receiver"
		"Wing":return "Switch wind tunnel speed"
		"Vela":return "Launch the racers" if race==0. else ("BOOST NOW" if _boost_window() else "Watch the start gate")
		"SeedVault":return "Collect a moon seed" if not items.has(id) else "Inspect the seed bank"
		"Foundry":return "Collect sun glass" if not items.has(id) else "Inspect the furnace"
		"Moonwell":return "Grow the moon flower" if not items.has(id) else "Toggle the crown lights"
		"Kites":return "Launch the gliders"
		_:return "Release the lanterns"

func _use(id:String):
	match id:
		"Echo","Wing":
			speed[id]=(int(speed.get(id,0))+1)%3
			_hint((["Orin   /   A supply run, six minutes out.","Orin   /   Garden Gate is shipping moon seeds.","Orin   /   Foundry glass lets them flower under the dome."] if id=="Echo" else ["WIND   /   Idle","WIND   /   Cruise","WIND   /   Sprint"])[speed[id]])
		"Vela":
			if race<=0.:
				race=.01
				boost=0.
				boosts=0
				last_lap=0
				_hint("VELA    Tap F at each BOOST signal to win three laps.")
			elif _boost_window():
				last_lap=_lap()
				boosts+=1
				_hint("Clean pass   /   Boost applied")
		"Foundry","SeedVault","Moonwell":
			if items.has("Moonwell"):
				if id=="Moonwell":blossom.visible=not blossom.visible
				_hint("Moonwell   /   The first flower in seven seasons.")
				return
			if id!="Moonwell":items[id]=true
			var missing:=[]
			if not items.has("Foundry"):missing.append("sun glass at Foundry")
			if not items.has("SeedVault"):missing.append("seed at Garden Gate")
			if missing.is_empty() and id=="Moonwell":
				items[id]=true
				blossom.show()
				shore._job_done("moon","Moonwell   /   First bloom")
				shore._earn(250)
				return
			var msg:="M2   /   Find "+" and ".join(missing) if missing else "R3   /   Plant the seed at Moonwell"
			shore._job("moon",msg)
			_hint(msg+"    [N]  Map")
		_:
			airborne[id]=.01
			_hint("Wish Garden   /   Lantern release" if id=="Lanterns" else "Kite House   /   Flight display")

func _hint(msg:String):
	shore.hud.show_hint(msg,4.)
	shore.game.sfx.play("select",-10.,1.1)

var boost:=0.

func _lap()->int:
	return int(race/3.+boost/TAU)

func _boost_window()->bool:
	return _lap()>last_lap and _lap()<3 and fmod(race/3.+boost/TAU,1.)<.20

func _animate(dt:float):
	time+=dt
	for id in rotors:
		var obj:Node3D=rotors[id]
		obj.rotation.y+=dt*[.26,.86,1.92][speed.get(id,0)]
		if id=="Wing":obj.rotation.z=sin(time*1.4)*(.17+.2*speed.get(id,0))
	if race>0.:
		race+=dt
		boost=move_toward(boost,boosts*.4,dt*.82)
		score.text="[ F ]   BOOST" if _boost_window() else "LAP   %d / 3"%mini(3,1+_lap())
		if _lap()>=3 or race*1.035>=9.:
			score.text="AMBER WINS" if boosts==2 else "ROSE WINS"
			if boosts==2 and not items.has("Vela"):
				items.Vela=true
				shore._earn(80)
			race=0.
			boost=0.
	for j in racers.size():
		var angle:float=race*TAU/3.*[1.,1.035,.971][j]+(boost if j==0 else 0.)
		var r:Node3D=racers[j]
		r.position=Basis(Y,angle)*Vector3(2.32+j*.82,1.55+.12*sin(time*2.+j),0)
		r.rotation=Vector3(0,angle,.39 if race>0. else 0.)
	for id in flights:
		var age:float=airborne.get(id,0.)
		if age>0.:
			age+=dt
			airborne[id]=age if age<25. else 0.
		var group:Node3D=flights[id]
		for j in group.get_child_count():
			var a:=time*.36+j*TAU/12.
			var u:=age-j*.35
			var h:=smoothstep(0.,8.,u)*(1.-smoothstep(13.,20.,u))
			var radius:=1.02+smoothstep(.35,.88,h)*11.
			var unit:=group.get_child(j) as Node3D
			unit.position=Vector3(radius*cos(a),3.27+j*.16+sin(time+a)*.21+h*14.,-radius*sin(a))
			unit.rotation=Vector3(0,a,.36*h)
	if items.has("Moonwell") and growth<1.:
		growth=minf(growth+dt*.2,1.)
		leaves.scale=Vector3.ONE*lerpf(.28,1.,smoothstep(0.,1.,growth))
		blossom.scale=leaves.scale

func floor_id(lp:Vector3)->int:
	match shore.cy.zone_of(lp):
		"canyon":return 2
		"terrace":return shore.cy.residential_deck(lp)
		"transfer":return Lift.L.nearest(lp.y)
		"west":return Lift.L.west(lp)
	return 1 if lp.y>-157. and lp.y< -140. and lp.z<216. else 0

func tick(dt:float,p:PlayerTP,lp:Vector3):
	_animate(dt)
	if not line.ride.is_empty() or shore.lift_busy:return
	line.tick(p,lp)
	if not target.is_empty():_route(lp)

func _place(deck:int,title:String,p:Vector3,desc:String,via:=""):
	places[deck].append({"deck":deck,"title":title,"at":p,"desc":desc,"via":via})

func _catalogue():
	var d:Dictionary=shore.ri.pt
	var city:Dictionary=shore.cy.pt
	for i in Lift.IDS.size():_place(i,"Ring Express",shore.lift.stops[i]+Vector3.BACK*2.4,"All seven decks")
	_place(0,shore.vessel.spec.name,to_local(shore.vessel.to_global(shore.vessel.spawn_ramp)),"Board at the ramp")
	boarding_point = places[0].back()
	_place(0,"Customs",d.door_conc,"Access to Dock 3")
	_place(0,"Last Light",d.cantina,"Meet the locals")
	_place(0,"Market Row",d.stall_front_0,"Merchants and parts")
	for j in 6:
		var w=shore.ri.wing
		_place(0 if j<2 else 1,w.NAMES[j].capitalize(),w.AT[j]+Vector3.BACK,w.TYPES[j].capitalize())
	_place(0,"Pipit",shore.ops.PADS[shore.ops.berth],"Pilot the bay shuttle")
	_place(1,"Echo",anchors.Echo,"Upper walk · receiver","upper")
	_place(1,"Wing",anchors.Wing,"Upper walk · wind tunnel","upper")
	_place(1,"Control",d.controller,"Flight operations")
	_place(2,"Kessari Leaf",D.street(-19.2,367.).origin,"Tea counter")
	_place(2,"Vela Circuit",anchors.Vela,"Race the amber glider")
	_place(2,"Garden Gate",anchors.SeedVault,"Seed vault · Line 3 west")
	_place(2,"Foundry",anchors.Foundry,"Sun glass · Line 3 east")
	_place(2,"Kessari Cross",D.street(44,430).origin,"Line 3 · central station")
	_place(2,"Pell’s Seeds",city.seed_stall,"Garden supplies")
	_place(2,"Skewers",city.food_stall,"Street kitchen")
	_place(2,"Prism Court",D.street(24.1,468.).origin,"29 floors · skywalk on 12")
	_place(2,"East Exchange",D.street(622.6,468.).origin,"Retail towers past Foundry")
	_place(3,"Moonwell",anchors.Moonwell,"Plant a moon seed")
	_place(3,"Wish Garden",anchors.Lanterns,"Release sky lanterns")
	_place(3,"Kite House",anchors.Kites,"Launch gliders")
	_place(3,"Telescope",city.telescope,"Look beyond the glass")
	_place(3,"Café",G.spot(74.8,378.).origin,"Terrace tables")
	_place(3,"Ines",city.garden,"Residential gardens")
	_place(3,"Cedar Tower",G.spot(-1.1,339.).origin,"11 floors · skywalk on 10")
	_place(3,"North Gardens",G.spot(30.1,521.).origin,"Homes · climb the brass rails")
	_place(3,"Outer Court",G.spot(-655.3,339.).origin,"West arcade · intercom access")

	var districts=shore.cy.districts
	for deck in range(4,7):
		for j in 3:
			_place(deck,districts.SITES[deck-4][j],districts.fixtures[Vector2i(deck,j)].at,districts.GAMES[deck-4] if j==0 else "Kinetic sculpture")
		_place(deck,"Skywalk",G.spot(-1.1,339.).origin+Lift.L.shift(deck),"Tower access · floor 10")
		_place(deck,"East Row",G.spot(281.5,495.).origin+Lift.L.shift(deck),"Homes · visitor access")
		_place(deck,"Outer Gardens",G.spot(-747.6,430.).origin+Lift.L.shift(deck),"West promenade")
	for deck in Lift.IDS.size():
		var b=shore.cy.blocks
		var q=b.neighbourhoods
		var address:Dictionary=q.hubs[deck]
		var title:String=(b.Storey.APARTMENTS if address.home else b.Storey.SHOPS)[address.theme]
		if deck>=2:
			var tower:Dictionary=q.landmarks[deck]
			_place(deck,q.LANDMARKS[deck-2],tower.frame*Vector3(b.ENTRY,0.,2.4),q.COLLECTIONS[deck-2]+" · "+str(tower.n)+" floors","quarter")
		_place(deck,"City flight",address.frame*Vector3(5.11,0,7.81),"Fly to windows · hold F to seize a cab","quarter")
		_place(deck,q.NAMES[deck],address.frame*Vector3(b.ENTRY,0.,1.96),title+" · "+address.address,"quarter")
		_place(deck,"Transfer Atrium",Lift.L.entrance(deck),"Escalators · pilot an air taxi","atrium")

func clear_pin():
	if is_same(shore.hud.marker,pin):shore.hud.marker=old_marker
	target={}
	pin={}
	old_marker=null

func track(place:Dictionary):
	clear_pin()
	old_marker=shore.hud.marker
	target=place
	pin={"pos":to_global(place.at),"label":place.title,"dist":true}
	shore.hud.marker=pin
	_route(to_local(shore.ch.pl.global_position))

func _route(lp:Vector3):
	if not is_same(shore.hud.marker,pin):
		clear_pin()
		return
	var deck:=floor_id(lp)
	if target.title=="Pipit":target.at=shore.ops.PADS[shore.ops.berth]
	if target.title=="City flight" and shore.traffic and shore.traffic.first_car.has(target.deck):
		var skiff=shore.traffic.first_car[target.deck]
		target.at=skiff.position
		if not skiff.dock.is_empty():target.at=skiff.dock.frame*Vector3(1.32,0.,-1.52)
	var dst:Vector3=target.at
	var text:String=target.title
	var in_hall:=Lift.L.atrium(lp)
	var stairs:=in_hall and lp.x>114. and lp.z>165. and lp.z<188.
	if target.via=="atrium" and (not in_hall or lp.z>=207. or lp.x<104.):
		dst=Lift.L.to_atrium(deck,lp)
	elif in_hall:
		if stairs or target.deck!=deck:
			dst=shore.cy.routes.stair_marker(lp,target.deck)
			text="Escalator   /   "+Lift.DECK[target.deck]
		elif target.via=="atrium":
			clear_pin()
			return
		else:
			dst=Lift.L.entrance(deck)
			if lp.z<194.:dst=Vector3(Lift.L.GATE_X,Lift.L.LANDINGS[deck],199.)
			text="Exit   /   "+text
	elif deck>=3 and lp.z<361. and dst.z>368. and lp.z>298. and absf(lp.x-Lift.L.GATE_X)<9. and absf(lp.y-Lift.L.LANDINGS[deck])<1.5:
		var y:float=Lift.L.LANDINGS[deck]
		if lp.z<341.:dst=Vector3(Lift.L.GATE_X,y,343.)
		elif absf(lp.x-102.46)>1.45:dst=Vector3(102.46,y,343.)
		else:dst=Vector3(102.46,y,370.)
		text="Promenade   /   "+text
	elif deck!=target.deck:
		dst=shore.lift.stops[deck]+Vector3.BACK*1.58
		text="Lift   /   "+Lift.DECK[target.deck]+"   "+text
	elif target.via=="quarter" and deck<2 and lp.x> -126.:
		dst=Vector3(-132. if absf(lp.z-199.)<3. else (-61. if deck==0 else -93.),Lift.L.LANDINGS[deck],199.)
		text="West gate   /   "+text
	elif target.via=="quarter" and deck>=2 and lp.z<608. and dst.z>608.:
		var z:=484. if lp.z<481. else 613.
		if lp.z<481. and deck==2 and lp.z<458.:
			dst=D.street(4.,463.).origin
		else:
			dst=shore.cy.blocks.Quarters.frame(deck,9.4,z).origin
		text="South arcade   /   "+text
	elif target.via=="quarter" and deck>=2 and dst.z>1180. and lp.z<1182.:
		dst=shore.cy.blocks.Quarters.frame(deck,9.4,1186.).origin
		text="Grand Avenue   /   "+text
	elif target.has("arcade") and lp.distance_to(dst)<3.25:
		# Keep targeting a host in a crowded group until addressed.
		dst+=Y*1.1
		text=shore.residents.Story.PEOPLE[target.person][0]
	elif lp.distance_to(dst)<(2.6 if target.has("person") else 3.75):
		clear_pin()
		return
	elif target.via=="upper" and lp.y< -154.1:
		var s:=signf(dst.x)
		dst=Vector3(33*s,-155,197.7) if s*lp.x<55 else Vector3(67.5*s,-155,206)
		text="Stairs   /   "+text
	if deck==2 and not in_hall:
		var start:=0 if lp.x< -210. else (2 if lp.x>250. else 1)
		var end:=0 if dst.x< -300. else (2 if dst.x>340. else 1)
		var way:=signi(end-start) if absf(dst.x-lp.x)>257. else 0
		var side:=1 if lp.z<430. else -1
		var shaft:Dictionary=line.lifts[str(start)+":"+str(side)]
		var local:Vector3=shaft.frame.affine_inverse()*lp
		if side!=way and local.y>11.9 and absf(local.z)<2.75 and local.x> -78. and local.x<0.:
			dst=shaft.deck
			text="Lift to street   /   "+text
		elif way!=0:
			var point:Vector3=line.points[str(start)+":"+str(way)].at
			var frame:=D.street(T.STOPS[start],430.,0. if way>0 else PI)
			var at:=frame.affine_inverse()*lp
			if at.y<1. or at.z> -4. or at.z< -10.:
				var access:Dictionary=line.lifts[str(start)+":"+str(way)]
				var use_lift:=at.x> -9.
				dst=access.street if use_lift else frame*Vector3(-61,0,-7.87)
				text=("Platform lift   /   " if use_lift else "Line 3 stairs   /   ")+T.NAMES[start+way]
			elif at.y<11.:
				dst=frame*Vector3(-37,T.DECK,-7.87)
				text="Upstairs   /   "+T.NAMES[start+way]
			else:
				dst=point
				text="Board   /   "+T.NAMES[start+way]
	pin.pos=to_global(dst+Y*1.56)
	pin.label=text
