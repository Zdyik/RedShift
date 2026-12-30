extends Node3D
## Persistent, individually authored actors. Distant crowd meshes remain scenery.
const Story=preload("res://scripts/relay_stories.gd")
const Shifts=preload("res://scripts/relay_shifts.gd")
const G=preload("res://scripts/relay_garden.gd")
const D=preload("res://scripts/relay_district.gd")
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const Y:=Vector3.UP
const INK:=Color("132132")
const STEEL:=Color("728392")
const MINT:=Color("68f0c2")
const GOLD:=Color("ffae55")
const SKY:=Color("79deff")
const RED:=Color("ed504f")
const ROSTER:=[
	["rook","nell","vasquez","juno","mech1","mech2","customs","kid"],
	["sena","ivo","nima","orla","asan"],
	["teahand","teaporter","cass","pell","hawker","grp3_1","grp2_0"],
	["jogger","ada","ines","tamsin","bram","seat_c"]
]
const LEGACY:={
	"vasquez":["Vasquez","Dock chief"],"juno":["Juno","Bartender"],"customs":["Customs","Officer"],
	"kid":["Perry","Ship spotter"],"asan":["Asan","Dock controller"],"pell":["Pell","Seed merchant"],
	"hawker":["Tess","Skewer vendor"],"ines":["Ines","Florist"],"tamsin":["Tamsin","Café owner"],"bram":["Bram","Retired courier"]
}
const WORK:={
	"rook":"radio","nell":"read","ivo":"read","sena":"radio","nima":"read","orla":"radio",
	"cass":"read","teahand":"serve","teaporter":"read","ada":"serve","jogger":"stretch",
	"mech1":"crouch","mech2":"read","juno":"serve","cook":"serve","gido":"read","hawker":"serve",
	"pell":"serve","ines":"serve","tamsin":"serve","customs":"radio","asan":"read","vasquez":"radio"
}
var s
var shift:=Shifts.new()
var club:=preload("res://scripts/arcade/club.gd").new()
var visits:={}
var wins:={}
var mail:=0
var shared:=false
var current:=""
var pending:=""
var cache:={}
var routines:={}
var roster:=[[],[],[],[]]
var elapsed:=0.
var next_bark:=0.
var nearby:=""
var listener:=""
var exchange_line:=""
var next_check:=0.
var heard:={}
var pear_given:=false
var letter:Node3D
var keepsake:Node3D
var manifest:Label3D

func build(shore):
	s=shore
	name="Residents"
	var cast:=[
		["rook",Vector3(19,-205,177),"cd7330","short",false,1.86,"9b6554"],
		["nell",Vector3(23,-205,123),"365d93","bun",true,1.70,"dba486"],
		["ivo",Vector3(-24,-155,194.4),"5f6681","short",false,1.81,"8f5741"],
		["sena",Vector3(-84.7,-149.9,204.4),"237790","ponytail",true,1.69,"b67c58"],
		["nima",Vector3(6,-155,201),"a6dbca","bun",true,1.76,"8d5944"],
		["orla",Vector3(85,-149.9,197.3),"a24839","short",true,1.82,"db997a"],
		["cass",D.street(35.7,368).origin,"933458","short",false,1.72,"be8d75"],
		["ada",G.spot(-199.,401.).origin,"b45040","white_long",true,1.64,"bb896c"]]
	for info in cast:
		var id:String=info[0]
		var point:Vector3=info[1]
		var spec:={"top":Color(info[2]),"pants":INK,"hair":info[3],"female":info[4],"height":info[5],"skin":Color(info[6]),
			"hair_col":Color("dad1bd") if id in ["ada","ivo"] else Color("361f1a"),
			"coat":id in ["nima","ivo","ada"],"rolled":id in ["cass","rook"],"backpack":id=="nell"}
		var roaming:=id in ["rook","nima","cass"]
		var face:=Vector3.BACK
		if id=="sena":face=Vector3.FORWARD
		if id=="cass":face=Vector3.LEFT
		s._npc(id,spec,s.S(point),s.S(point+face),"walk" if roaming else "idle")
		if roaming:
			var step:Vector3={"rook":Vector3(3.2,0,0),"nima":Vector3(6.8,0,0),"cass":Vector3(0,0,4.4)}[id]
			var n:Dictionary=s.npcs[id]
			n.route=[s.S(point),s.S(point+step)]
			n.spd=1.03
			n.wait=2.4
	# Warm up beside the actual timing gate, well off the central footpath.
	var runner:Dictionary=s.npcs.jogger
	runner.route=[s.S(G.spot(12,428.45,0.,.1).origin),s.S(G.spot(16,428.45,0.,.1).origin)]
	runner.a.global_position=runner.route[0]
	runner.spd=1.65
	runner.wait=3.
	for id in Story.PEOPLE:_introduce(id)
	for id in Story.NEIGHBOURS:
		s.npcs[id].bark=[]
		s.npcs[Story.NEIGHBOURS[id][0]].bark=[]
	for id in s.npcs:
		var n:Dictionary=s.npcs[id]
		var a:Actor=n.a
		var info:={"pose":a.state,"yaw":a.global_rotation.y,"work":WORK.get(id,""),"near":false,"wave":0.,"tool":null,"tag":null}
		routines[id]=info
		if id in WORK:_equipment(id,a,info)
	for deck in 4:
		for id in ROSTER[deck]:
			var data:Array=Story.PEOPLE.get(id,LEGACY.get(id))
			var at:=to_local(s.npcs[id].a.global_position)
			var place:={"deck":deck,"title":data[0],"at":at,"desc":data[1],"person":id,"via":"upper" if id in ["sena","orla"] else ""}
			roster[deck].append(place)
			if id in Story.LETTER or id in Story.DUTIES:
				_badge(s.npcs[id].a,id)
	_cargo_bay()
	_letter_props()
	var layer:=CanvasLayer.new()
	layer.layer=10
	add_child(layer)
	layer.add_child(shift)
	shift.build(self)
	layer.add_child(club)
	club.build(self)
	refresh()

func _introduce(id:String):
	var d:Array=Story.PEOPLE[id]
	var n:Dictionary=s.npcs[id]
	var reach:=3.8 if id=="teahand" else (2.85 if id.begins_with("tea") else 3.12)
	var anchor:Vector3=n.a.global_position+Y*1.16
	if id=="teahand":anchor=s.S(D.street(-19.65,369.65,0.,1.46).origin)
	n.it=s.ch.add_use(anchor,func():return "Talk to "+d[0]+"   /   "+d[1],func():talk(id),reach)
	n.it.person=id

func _badge(a:Actor,id:String):
	var color:=GOLD if id in Story.DUTIES else SKY
	var label:=Kit.label(a,"",Y*(float(a.spec.height)+.41),64,color,1.12,Vector3.ZERO,null,"marker")
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size=14
	label.pixel_size=.0033
	label.visibility_range_end=16.
	label.visibility_range_end_margin=3.
	routines[id].tag=label

func refresh():
	Kit.Type.update(manifest,"03   /   IN TRANSIT" if wins.has("rook") else "03   /   STANDBY")
	manifest.modulate=MINT if wins.has("rook") else GOLD
	for deck in roster:
		for d in deck:
			var id:String=d.person
			var role:String=Story.PEOPLE.get(id,LEGACY.get(id))[1]
			if id in Story.DUTIES:
				d.desc=role+"  /  "+("Cleared" if wins.has(id) else Story.DUTIES[id][0])
				routines[id].tag.text=("◆ " if not wins.has(id) else "✓ ")+d.title.to_upper()+"   /   "+Story.DUTIES[id][0].to_upper()
			elif id in Story.LETTER:
				d.desc=role
				if Story.LETTER.find(id)==mail:
					d.desc+="  /  Red letter"
					routines[id].tag.text="◆ "+d.title.to_upper()+"   /   RED LETTER"
				else:routines[id].tag.text=""
			elif id=="grp2_0":
				d.desc=role+("  /  Rook's pear" if wins.has("rook") and not pear_given else "")

func _equipment(id:String,a:Actor,info:Dictionary):
	if a.model:return
	var accent:=GOLD if id in ["rook","mech1","mech2","vasquez","cass"] else (MINT if id in ["nima","ines","pell","jogger"] else SKY)
	var f:=F.new()
	var k:=float(a.spec.height)/1.75
	f.paint(INK,.41,.43)
	f.box(Vector3(.095,.156,-.114),Vector3(.111,.07,.016))
	f.paint(accent,.33,.36,1.19)
	f.box(Vector3(.095,.173,-.125),Vector3(.086,.012,.008))
	for i in 4:f.box(Vector3(.068+i*.017,.143,-.125),Vector3(.009,.021,.008))
	f.paint(STEEL,.27,.62)
	f.rod(Vector3(0,.005,-.108),Vector3(0,.232,-.108),.006)
	if id in ["teahand","nell","ada","teaporter","cass"]:
		f.paint(INK,.64,.14)
		for j in [-1.,1.]:
			f.box(Vector3(.135*j,.14,-.104),Vector3(.03,.265,.021),Basis(Vector3.BACK,j*.17))
	f.place(a.J.chest,"Insignia",W.lit([]),32.).scale=Vector3.ONE*k
	f=F.new()
	if id in ["jogger","rook","sena","orla","asan","customs","vasquez"]:
		f.paint(INK,.24,.54)
		f.ring(Y*.114,Vector3.BACK,.104,.011,19,6,0.,PI)
		for j in [-1.,1.]:
			f.rod(Vector3(.085*j,.098,0),Vector3(.119*j,.098,0),.048)
			f.paint(accent,.29,.12,.92)
			f.ring(Vector3(.121*j,.098,0),Vector3.RIGHT,.03,.006,14,5)
		f.paint(INK,.29,.51)
		f.pipe([Vector3(.11,.1,0),Vector3(.112,.048,-.086),Vector3(.041,.042,-.124)],.005,5)
	if id in ["ivo","nell","ada","nima","teahand","sena","cass"]:
		f.paint(BRASS,.24,.63)
		for side in [-1.,1.]:
			f.ring(Vector3(side*.038,.114,-.105),Vector3.BACK,.031,.003,16,5)
			f.rod(Vector3(side*.07,.114,-.105),Vector3(side*.095,.11,.031),.003)
		f.rod(Vector3(-.01,.114,-.107),Vector3(.01,.114,-.107),.003)
	if not f.empty():f.place(a.J.head,"Headset",W.lit([]),24.).scale=Vector3.ONE*k
	if info.work=="read":
		f=F.new()
		f.paint(INK,.34,.53)
		f.box(Vector3(.084,-.06,0),Vector3(.24,.17,.027))
		f.paint(accent,.17,.23,1.63,F.SCREEN)
		f.box(Vector3(.084,-.06,-.016),Vector3(.212,.139,.006),Basis(Vector3.RIGHT,0.))
		info.tool=f.place(a.J.wr_l,"Reader",W.lit([]),28.)
		info.tool.rotation.x=-1.18
	if info.work=="serve":
		f=F.new()
		f.paint(Color("d2c8b4"),.34,.17)
		f.rod(Vector3(0,-.032,.05),Vector3(0,-.032,-.065),.041,.053)
		f.paint(accent,.25,.16,.7)
		f.ring(Vector3(0,-.032,-.061),Vector3.FORWARD,.053,.006)
		info.tool=f.place(a.J.wr_r,"Cup",W.lit([]),24.)

func _cargo_bay():
	# Rook's dispatch trolley sits behind his patrol, parallel to the concourse.
	var cart:=Node3D.new()
	add_child(cart)
	cart.position=Vector3(20.6,-205,175.25)
	var f:=F.new()
	f.paint(INK,.34,.61)
	f.box(Y*.33,Vector3(4.52,.42,1.22))
	f.paint(STEEL,.31,.76)
	f.box(Y*.54,Vector3(4.58,.08,1.25))
	for x in [-1.88,1.88]:
		for z in [-.47,.47]:
			var axle:=Vector3(x,.18,z)
			f.paint(INK,.64,.29)
			f.rod(axle-Vector3.BACK*.12,axle+Vector3.BACK*.12,.18)
			f.paint(STEEL,.28,.75)
			f.rod(axle-Vector3.BACK*.13,axle+Vector3.BACK*.13,.105)
	for j in 3:
		var mid:=Vector3((j-1)*1.47,.99,0)
		f.paint([Color("ae5631"),Color("387187"),Color("c98b37")][j],.45,.36)
		f.box(mid,Vector3(1.34,.8,1.04))
		for y in [-.37,.37]:
			f.paint(INK,.35,.67)
			f.box(mid+Y*y,Vector3(1.38,.085,1.1))
		for side in [-1.,1.]:
			f.paint(STEEL,.28,.7)
			f.box(mid+Vector3.RIGHT*side*.451,Vector3(.067,.86,1.108))
		for row in 4:
			f.paint(INK,.58,.29)
			f.box(mid+Vector3(.19,.15-row*.072,.523),Vector3(.29,.035,.024))
		f.paint(INK,.27,.59)
		f.box(mid+Vector3(-.196,0,.536),Vector3(.358,.247,.05))
		f.paint(GOLD,.25,.1,1.6)
		for bar in 6:
			f.box(mid+Vector3(-.322+bar*.05,0,.566),Vector3(.013+(bar%3)*.009,.151,.01))
	f.paint(SKY,.33,.24,1.5)
	for side in [-1.,1.]:
		f.box(Vector3(side*1.64,.369,.615),Vector3(1.02,.034,.02))
	f.place(cart,"Dispatch",W.lit([]),92.)
	Kit.col_box(cart,Vector3(4.58,.58,1.25),Y*.29)
	Kit.col_box(cart,Vector3(4.32,.84,1.11),Y)
	manifest=Kit.label(cart,"",Vector3(0,.342,.628),48,GOLD,1.,Vector3.ZERO,Kit.Type.DATA,"led")
	manifest.visibility_range_end=32.

const BRASS:=Color("f1b164")
func _letter_props():
	var f:=F.new()
	f.paint(RED,.51,.18)
	f.box(Vector3.ZERO,Vector3(.2,.127,.013))
	f.paint(GOLD,.34,.32,.76)
	f.rod(Vector3(0,0,-.007),Vector3(0,0,-.012),.017)
	for x in [-.09,.09]:f.rod(Vector3(x,.054,-.008),Vector3(0,0,-.008),.002)
	letter=f.place(s.npcs.nell.a.J.wr_r,"Envelope",W.lit([]),33.)
	letter.position=Vector3(0,-.084,-.056)
	keepsake=Node3D.new()
	s.cy.terrace.add_child(keepsake)
	keepsake.transform=G.spot(-203.,404.)
	keepsake.hide()
	f=F.new()
	for i in 8:
		var q:=Basis(Y,i*TAU/8.)*Vector3(0,5.3,6.6)
		f.paint(BRASS,.33,.47)
		f.rod(q,q+Y*1.9,.016)
		f.paint(RED,.24,.22,1.62,F.PULSE)
		f.ball(q,Vector3(.32,.47,.32))
		f.paint(GOLD,.23,.23,1.74)
		f.ring(q,Y,.329,.018)
		f.rod(q-Y*.39,q-Y*.83,.027)
	f.place(keepsake,"Memory",W.lit([]),136.)

func mark_next():
	if mail>=4:return
	pin_person(Story.LETTER[mail])

func pin_person(person:String):
	for deck in roster:
		for d in deck:
			if d.person==person:
				s.explore.track(d)
				return

func give_pear():
	if pear_given or not wins.has("rook"):return
	pear_given=true
	if s.explore.target.get("person","")=="grp2_0":s.explore.clear_pin()
	var f:=F.new()
	f.paint(Color("eab44d"),.55,.05)
	f.ball(Vector3.ZERO,Vector3(.052,.062,.052))
	f.ball(Y*.05,Vector3(.035,.049,.035))
	f.paint(Color("63432a"),.76)
	f.rod(Y*.08,Vector3(.015,.119,0),.005)
	f.paint(Color("799850"),.71)
	f.ball(Vector3(.028,.106,0),Vector3(.031,.005,.013))
	var hand:Node3D=s.npcs.grp2_0.a.J.wr_l
	f.place(hand,"Winter pear",W.lit([]),26.).position=Vector3(0,-.076,-.045)
	refresh()

func deliver(id:String,public_:bool):
	if mail>=4 or Story.LETTER[mail]!=id:return
	mail+=1
	if mail==4:
		shared=public_
		s._job_done("red_letter","Red letter   /   "+("A garden of lights" if shared else "In safe hands"))
		s._earn(180)
		if shared:
			s.explore.airborne.Lanterns=.01
			keepsake.show()
		else:
			letter.reparent(s.npcs.ada.a.J.wr_l,false)
			letter.show()
		if s.explore.target.get("person","") in Story.LETTER:s.explore.clear_pin()
	else:
		letter.hide()
		s._job("red_letter","Red letter   /   "+Story.STAGES[mail])
		mark_next()
	refresh()

func guide(dest:Array):
	for point in s.explore.places[dest[0]]:
		if point.title==dest[1]:s.explore.track(point)

func can_reach(id:String,pp:Vector3)->bool:
	if not s.ch.pl or not s.ch.pl.control or s.ch.pl.mantle_t>=0.:return false
	var n:Dictionary=s.npcs[id]
	var actor:Actor=n.a
	if actor.incapacitated():return false
	# Shops have a solid shell enclosing the staff area. Aim at the
	# serving hatch from the public side, and at the person everywhere else.
	var target:Vector3=actor.J.head.global_position+Y*.08
	if id in ["teahand","pell","hawker","juno","ines"]:
		target=n.it.pos+Y*.16
	var ray:=PhysicsRayQueryParameters3D.create(pp+Y*1.53,target,1,[s.ch.pl.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or actor.is_ancestor_of(hit.collider)

func bark(id:String,n:Dictionary,lines:Array)->bool:
	if elapsed<next_bark or s.hud.hint_t>0. or not can_reach(id,s.ch.pl.global_position):return false
	var name_:String=Story.PEOPLE[id][0] if Story.PEOPLE.has(id) else Loc.speaker(n.spk)
	var words:String=lines[randi()%lines.size()]
	var length:float=s.game.sfx.remark(id,words,n.a.global_position+Y*1.45)
	s.hud.show_hint(name_+"   /   "+words,maxf(4.,length+.22))
	next_bark=elapsed+8.
	return true

func _quiet():
	if nearby!="":s.game.sfx.nearby.stop()
	if nearby!="" and s.hud.hint==exchange_line:s.hud.hint_t=0.
	nearby=""
	listener=""
	exchange_line=""

func _remark(id:String,other:String,words:String):
	nearby=id
	listener=other
	var person:Array=Story.PEOPLE.get(id,LEGACY.get(id))
	exchange_line=person[0]+"   /   "+words
	var length:float=s.game.sfx.remark(id,words,s.npcs[id].a.global_position+Y*1.45)
	s.hud.show_hint(exchange_line,maxf(3.45,length+.18))

func _overhear(p:PlayerTP):
	if current!="" or s.ch.busy or s.lift_busy or not p.control or s.hud.dialogue_active():
		_quiet()
		return
	var pos:=p.global_position
	if nearby!="":
		# Release the hint immediately for navigation, pickups or an interruption.
		if s.hud.hint!=exchange_line or pos.distance_squared_to(s.npcs[nearby].a.global_position)>64.:
			_quiet()
		elif s.hud.hint_t<=0.:
			if Story.NEIGHBOURS.has(nearby) and can_reach(listener,pos):
				_remark(listener,nearby,Story.exchange(self,nearby)[1])
			else:_quiet()
		return
	if elapsed<next_check or elapsed<next_bark or s.hud.hint_t>0.:return
	next_check=elapsed+.24
	for id in Story.NEIGHBOURS:
		var n:Dictionary=s.npcs[id]
		if n.a.state=="walk" or pos.distance_squared_to(n.a.global_position)>22.:continue
		var other:String=Story.NEIGHBOURS[id][0]
		if pos.distance_squared_to(s.npcs[other].a.global_position)>49.:continue
		var lines:=Story.exchange(self,id)
		if heard.get(id)==lines[0] or not can_reach(id,pos) or not can_reach(other,pos):continue
		if id=="nima" and n.a.global_position.distance_to(s.npcs.asan.a.global_position)>6.4:continue
		heard[id]=lines[0]
		next_bark=elapsed+13.
		_remark(id,other,lines[0])
		return

func talk(id:String):
	if s.talk_cd>0. or s.ch.busy or not current.is_empty():return
	s.talk_cd=.45
	var data:Array=Story.PEOPLE[id]
	focus(id,data[0]+"   /   "+data[1])
	s._say(Story.conversation(self,id))

func focus(id:String,title:String):
	var p:PlayerTP=s.ch.pl
	if s.explore.target.has("arcade") and s.explore.target.person==id:s.explore.clear_pin()
	_quiet()
	current=id
	cache={"distance":p.cam_dist,"side":p.shoulder,"control":p.control}
	p.control=false
	s.hud.partner=title
	s.hud.hint_t=0.
	s.game.take_mouse()

func _release(p:PlayerTP):
	# Recover the follow distance with the normal wall-safe boom damping.
	p._boom*=minf(p.cam_dist/maxf(cache.distance,.01),1.)
	p.cam_dist=cache.distance
	p.shoulder=cache.side
	p.control=cache.control
	s.hud.partner=""
	current=""
	s.game.take_mouse()
	if pending!="":
		var next:=pending
		pending=""
		if club.BOOK.has(next):club.start(next)
		else:shift.start(next)

func occupied(id:String)->bool:
	return current==id or shift.duty==id or club.host==id or nearby==id or listener==id

func racing()->bool:return shift.duty=="jogger"

func handle(e:InputEvent)->bool:
	if club.host!="":return club.handle(e)
	return shift.handle(e)

func _attend(dt:float,p:PlayerTP):
	if current=="":return
	if not s.hud.dialogue_active():
		_release(p)
		return
	var actor:Actor=s.npcs[current].a
	var target:=actor.global_position-p.global_position
	var k:=1.-exp(-dt*6.)
	var angle:=atan2(-target.x,-target.z)
	p._facing=lerp_angle(p._facing,angle,k)
	p.yaw=rad_to_deg(lerp_angle(deg_to_rad(p.yaw),angle,k))
	p.cam_dist=lerpf(p.cam_dist,1.16,k)
	p.shoulder=lerpf(p.shoulder,.72,k)
	var head:Vector3=actor.J.head.global_position
	p.pitch=lerpf(p.pitch,clampf(rad_to_deg(atan2(head.y-p.global_position.y-1.73,target.length()+1.2)),-25.,9.),k)

func tick(dt:float,p:PlayerTP,lp:Vector3):
	elapsed+=dt
	_attend(dt,p)
	shift.tick(dt,p,lp)
	club.tick(dt)
	_overhear(p)
	for deck in roster:
		for d in deck:
			if not s.npcs[d.person].route.is_empty():d.at=to_local(s.npcs[d.person].a.global_position)
	for id in routines:
		var n:Dictionary=s.npcs[id]
		var a:Actor=n.a
		var r:Dictionary=routines[id]
		var delta:=p.global_position-a.global_position
		if a.incapacitated():
			if r.tag:r.tag.visible=false
			if r.tool:r.tool.visible=false
			continue
		var dist:=delta.length_squared()
		if r.tag:r.tag.visible=current=="" and shift.duty=="" and club.host=="" and not s.lift_busy
		if dist>48.*48. and not occupied(id):
			a.speaking=false
			continue
		var seated:bool=r.pose in ["sit","lean_table","sit_ledge"]
		var mobile:bool=not n.route.is_empty()
		var focus_player:bool=current==id or club.host==id
		var state:String=a.state if mobile else r.pose
		var cycle:=fmod(elapsed+a.seed*2.,9.)
		var paired:bool=id==nearby or id==listener
		if paired:
			var other:String=listener if id==nearby else nearby
			delta=s.npcs[other].a.global_position-a.global_position
		if not r.near and dist<3.7*3.7:
			r.near=true
			if id in ["rook","nima","jogger","ada","cass","orla"]:r.wave=1.4
		if dist>6.*6.:r.near=false
		r.wave=maxf(0.,r.wave-dt)
		if shift.duty==id and racing():continue
		var speaking:bool=current!="" and s.hud.sub_txt!="" and s.hud.sub_spk==s.hud.partner and focus_player
		if current!="" and id in Story.PEOPLE and s.hud.sub_txt!="":
			speaking=s.hud.sub_spk.begins_with(Story.PEOPLE[id][0]+"   /")
		if paired:speaking=id==nearby
		a.speaking=speaking
		if club.host==id and club.result and club.win:
			state="wave"
		elif speaking:
			state="talk"
		elif focus_player or paired:
			state="listen"
		elif r.wave>0. and state!="walk":state="wave"
		elif r.work!="" and state!="walk":state=r.work if cycle<6.4 else "idle"
		elif mobile and state=="idle" and cycle<4.:state="listen"
		if r.tool:r.tool.visible=state==r.work
		if not seated:a.state=state
		if focus_player:a.speed=0.
		if state=="walk":
			a.head_yaw=0.
			continue
		var desired:float=a.global_rotation.y if mobile else r.yaw
		var look:=atan2(-delta.x,-delta.z)
		if (focus_player or speaking or paired or r.wave>0.) and not seated:desired=look
		elif id in ["rook","cass","nima","jogger"]:desired=r.yaw
		a.global_rotation.y=lerp_angle(a.global_rotation.y,desired,1.-exp(-dt*6.))
		var glance:=clampf(rad_to_deg(angle_difference(a.global_rotation.y,look)),-51.,51.) if dist<10. or focus_player or paired else 0.
		a.head_yaw=lerpf(a.head_yaw,glance,1.-exp(-dt*6.))
