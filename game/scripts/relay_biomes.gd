extends Node3D
## The upper garden decks. Geometry is authored in each street's own gravity frame.
const L=preload("res://scripts/relay_levels.gd")
const G=preload("res://scripts/relay_garden.gd")
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const Y:=Vector3.UP
const Z:=Vector3.BACK
const X:=Vector3.RIGHT
const DARK:=Color("192837")
const PALE:=Color("c7d5dc")
const GOLD:=Color("ffbf72")
const STONE:=[Color("457e82"),Color("945239"),Color("7d92ad")]
const PATH:=[Color("94b9b5"),Color("aa7753"),Color("8293ad")]
const WALL:=[Color("376376"),Color("613e33"),Color("303656")]
const GAMES:=["Tide keeper","Wind run","Aurora echo"]
const NAMES:=["Nori","Tala","Eira"]
const SITES:=[["Pearl Locks","Coral Pier","Kelp Gardens"],["Sunwheel","Copper Arcade","Dune Steps"],["Ice Chimes","Polar Lodge","Glass Pines"]]
const LINES:=[
	"Each pearl is a pressure valve. Tap F when the moving line crosses the turquoise band. Seal all three before the tide turns.",
	"Run through the four copper hoops before the gust dies. Follow the lit hoop west and hold Shift on the straight.",
	"Watch the four prisms. Then repeat the pattern with the keys underneath. The last flash always catches me out."]
var city:RingCity
var shore
var hosts:Dictionary={}
var locals:Dictionary={}
var reward:Dictionary={}
var active:Dictionary={}
var board:Control
var phase:=0.
var visible_deck:=-1
var gates:Array=[]
var fixtures:Dictionary={}
var surface:Shader
var sky:Shader

func build(ring:RingCity, loading = null):
	city=ring
	hosts[2]=city.canyon
	hosts[3]=city.terrace
	surface=load("res://shaders/relay_waterway.gdshader")
	sky=load("res://shaders/relay_canopy.gdshader")
	for deck in range(4,7):
		var host:=Node3D.new()
		host.name=L.TITLES[deck].to_pascal_case()
		add_child(host)
		hosts[deck]=host
		host.hide()
		var base := 0.28 + 0.03 * (deck - 4)
		if loading: await loading.step(base)
		await _street(deck,host,loading)
		if loading: await loading.step(base + 0.01)
		await _venues(deck,host,loading)
		if loading: await loading.step(base + 0.02)
		preload("res://scripts/relay_landscapes.gd").build(deck,host,host.get_node("Street"))

func sun(deck:int)->Color:
	if deck==3:return Color(1.,.84,.644)
	if deck<3:return Color(1.,.8,.56)
	return [Color(.85,.95,1.),Color(1.,.76,.53),Color(.63,.78,1.)][deck-4]

func energy(deck:int)->float:
	if deck<3:return 1.18
	return [2.38,1.83,1.9,1.16][deck-3]

func view(deck:int):
	if deck==visible_deck:return
	visible_deck=deck
	for i in range(4,7):hosts[i].visible=i==deck

static func at(deck:int,x:float,z:float,up:=0.)->Transform3D:
	var tr:=G.spot(x,z,0.,up)
	tr.origin+=L.shift(deck)
	return tr

func _street(deck:int,host:Node3D,loading = null):
	var idx:=deck-4
	var tint:Color=L.HUE[deck]
	var ground:=F.new(loading,"habitat_ground_%d"%deck)
	var under:=F.new(loading,"habitat_under_%d"%deck)
	var water:=F.new(loading,"habitat_water_%d"%deck)
	var ceiling:=F.new(loading,"habitat_ceiling_%d"%deck)
	var finish:=F.new(loading,"habitat_finish_%d"%deck)
	var body:=StaticBody3D.new()
	body.name="Street"
	host.add_child(body)
	var canopy:=_piece(deck,0)
	var garden:=_piece(deck,1)
	var stand:=_piece(deck,2)
	var spots:=[[],[],[],[]]
	var rng:=RandomNumberGenerator.new()
	rng.seed=1289+deck
	var w:=G.FACET+.65
	for k in range(-23,24):
		if loading: await loading.step()
		var tr:=at(deck,k*G.FACET,430.)
		ground.at=tr
		under.at=tr
		water.at=tr
		finish.at=tr
		ceiling.at=tr
		# A shell, promenade and habitat window span each facet.
		ground.paint(STONE[idx],.81,.07)
		ground.box(Vector3(0,-2.96,0),Vector3(w,6.,260.))
		Kit.box_part(body,tr*Vector3(0,-.96,0),Vector3(w,2.,260.),tr.basis).set_meta(&"impact_surface",["stone","sand","snow"][idx])
		for z in [-67.,0.,67.]:
			ground.paint(PATH[idx],.52,.21)
			ground.box(Vector3(0,.07,z),Vector3(w,.06,10.))
			Kit.box_part(body,tr*Vector3(0,.05,z),Vector3(w,.1,10.),tr.basis)
			for side in [-1.,1.]:
				ground.paint(DARK)
				ground.box(Vector3(0,.11,z+side*4.56),Vector3(w,.02,.43))
				ground.paint(tint,.42,.26,.53)
				ground.box(Vector3(0,.124,z+side*4.56),Vector3(w,.014,.065))
		var extra:=RingCity.LZ1-560.
		ground.paint(STONE[idx],.81,.07)
		ground.box(Vector3(0,-2.96,130.+extra*.5),Vector3(w,6.,extra))
		Kit.box_part(body,tr*Vector3(0,-.96,130.+extra*.5),Vector3(w,2.,extra+.04),tr.basis).set_meta(&"impact_surface",["stone","sand","snow"][idx])
		ceiling.box(Vector3(0,158.,extra*.5),Vector3(w,.3,263.+extra))
		for side in [-1.,1.]:
			var pz:float=side*134.+(extra if side>0. else 0.)
			var parts:=[Vector2(0,w)]
			if side<0 and k==1:parts=RingCity.gate_parts(w,RingCity.LF)
			for part in parts:
				var pos:=Vector3(part.x,78.,pz)
				var size:=Vector3(part.y,161.,8.)
				under.paint(WALL[idx],.64,.28)
				under.box(pos,size)
				Kit.box_part(body,tr*pos,size,tr.basis)
			# Frames and continuous horizontal observation bands.
			for j in 7:
				var h:float=13.+j*21.
				under.paint(DARK)
				under.box(Vector3(0,h,pz-side*4.),Vector3(w,3.7,1.27))
				under.paint(tint,.32,.48,.32)
				under.box(Vector3(0,h,pz-side*4.71),Vector3(w,.23,.21))
				under.paint(PATH[idx])
				for col in 6:
					under.box(Vector3(-39.+col*15.5,h+9.,pz-side*4.23),Vector3(1.64,18.,1.3))
		for z in [-82.,-31.,36.,92.,146.,194.,242.,290.,338.,386.,434.,482.,530.,578.,626.,674.,722.,770.,818.,866.,914.,962.,1010.]:
			under.paint(DARK)
			under.box(Vector3(0,155.,z),Vector3(w,3.1,1.62))
		under.box(Vector3(44.,155.,extra*.5),Vector3(2.35,2.,260.+extra))
		if absi(k)==23:
			var cap:=Vector3(signi(k)*46.52,78.,extra*.5)
			under.box(cap,Vector3(1.,161.,260.+extra))
			Kit.box_part(body,tr*cap,Vector3(1.,161.,260.+extra),tr.basis)
		# A shallow runnel in the deck with dry crossings every half block.
		for side in [-1.,1.]:
			var z:float=side*(31. if deck!=5 else 36.)
			water.box(Vector3(0,.055,z),Vector3(w,.014,12.))
			for s in [-1.,1.]:
				ground.paint(DARK)
				ground.box(Vector3(0,.082,z+s*6.04),Vector3(w,.078,.25))
			for x in [-29.,0.,29.]:
				var pos:=Vector3(x,.111,z)
				var size:=Vector3(5.84,.141,13.6)
				ground.paint(PATH[idx])
				ground.box(pos,size)
				Kit.box_part(body,tr*pos,size,tr.basis).set_meta(&"impact_surface","metal")
				for s in [-1.,1.]:
					ground.paint(tint,.42,.27,.48)
					ground.box(pos+Vector3(s*2.64,.078,0),Vector3(.077,.02,13.25))
				for j in 12:
					ground.paint(DARK)
					ground.box(pos+Vector3(0,.072,j-5.5),Vector3(5.25,.012,.029))
			for x in [-40.,-19.,17.,39.]:
				var xp:float=x+rng.randf_range(-2.,2.)
				var zp:float=side*(49.+rng.randf_range(-3.,3.))
				var q:=tr.translated_local(Vector3(xp,.04,zp))
				q.basis=q.basis.rotated(tr.basis.y,rng.randf_range(0.,TAU))
				spots[1].append(q)
				Kit.cylinder_part(body,q.origin+q.basis.y*2.2,.49,4.4,q.basis)
			for x in [-34.,-11.,11.,34.]:
				var xp:float=x
				if absi(k)<2 and side<0.:continue
				var pos:=Vector3(xp,.045,side*18.)
				spots[2].append(tr.translated_local(pos))
				Kit.cylinder_part(body,tr*(pos+Y*.56),1.46,1.12,tr.basis)
		for x in [-25.,21.]:
			var q:=tr.translated_local(Vector3(x,.04,8.7))
			spots[3].append(q)
			Kit.box_part(body,q*Vector3(0,.31,0),Vector3(3.26,.62,1.18),tr.basis)
		for x in [-37.,0.,37.]:
			if absi(k)<2:continue
			spots[0].append(tr.translated_local(Vector3(x,.1,0)))
			for side in [-1.,1.]:
				Kit.box_part(body,tr*Vector3(x,3.5,side*5.65),Vector3(.61,7.,.65),tr.basis)
		if k%2==0:
			for z in [-6.41,6.41]:
				for x in [-29.,0.,29.]:
					var pos:=Vector3(x,.04,z)
					finish.paint(DARK)
					finish.rod(pos,pos+Y*3.36,.139,.086,8)
					finish.paint(tint,.22,.36,.97)
					finish.rod(pos+Y*2.74,pos+Y*3.48,.186,.163,8)
					city.lamps.mount(deck,tr,pos+Vector3(0,2.98,-signf(z)*.228),
						Vector3(x+1.02,.08,z*.65),tint.lerp(Color.WHITE,.58),3.75,7.,55.,.11,.043)
					Kit.cylinder_part(body,tr*(pos+Y*1.78),.146,3.48,tr.basis).set_meta(&"impact_surface","metal")
	var mat:=Mats.sm("relay_prop")
	var paving:=preload("res://scripts/relay_finish.gd").material("relay_habitat",deck,{"region":idx})
	ground.place(host,"Paving",paving,0.,false,loading)
	for piece in [under,finish]:piece.place(host,"StreetDetails",mat,0.,false,loading)
	for group in [[water,surface],[ceiling,sky]]:
		var material:=ShaderMaterial.new()
		material.shader=group[1]
		material.set_shader_parameter("region",idx)
		group[0].place(host,"StreetFinish",material,0.,false,loading)
	for i in [0,2,3]:
		var item=[canopy,null,garden,stand][i]
		F.many(host,"District"+str(i),item.mesh(),mat,spots[i],[],640.,true)
	plant_trees(host,deck,spots[1],"District1",410.)
	# The express boarding floor stays clear all the way to the first bridge.
	var desk:=at(deck,0.,360.)
	var fascia:=F.new()
	fascia.at=desk
	fascia.paint(DARK)
	fascia.box(Vector3(0,2.75,1.),Vector3(9.4,5.5,1.84))
	Kit.box_part(body,desk*Vector3(0,2.75,1.),Vector3(9.4,5.5,1.84),desk.basis)
	fascia.paint(tint,.33,.23,.62)
	fascia.box(Vector3(0,5.5,1.93),Vector3(9.37,.13,.21))
	Kit.mi(host,fascia.mesh(),mat)
	Kit.label(host,L.label(deck),desk*Vector3(0,4.96,1.924),108,tint,1.,Vector3.ZERO,Kit.Type.DIN,"glass").basis=desk.basis
	Kit.label(host,"ATRIUM     110 m    >     /     ESCALATORS    +    FLIGHT",desk*Vector3(0,4.54,1.924),48,PALE,1.,Vector3.ZERO,Kit.Type.DIN).basis=desk.basis

# Streets and the residential avenues must draw the same two layers at the same distance.
var climate_trees:Dictionary={}
func plant_trees(host:Node3D,deck:int,poses:Array,label:String,distance:float):
	if not climate_trees.has(deck):
		var crown:=G.Canopy.new()
		var timber:=F.new()
		preload("res://scripts/relay_botany.gd").tree(timber,deck,crown)
		var tint_leaf:Color=[Color("d8ffe4"),Color("ffa45d"),Color("b7dbe0")][deck-4]
		climate_trees[deck]=[timber.mesh(),crown.mesh(),G.Canopy.material({"tint":tint_leaf})]
	var tree:Array=climate_trees[deck]
	F.many(host,label,tree[0],G.bark_material(),poses,[],distance,true)
	F.many(host,label+"Foliage",tree[1],tree[2],poses,[],distance,true,1.,86.)

func _piece(deck:int,style:int)->F:
	var f:=F.new()
	var c:Color=L.HUE[deck]
	var base:Color=PATH[deck-4]
	match style:
		0:
			for s in [-1.,1.]:
				f.paint(DARK)
				f.box(Vector3(0,3.5,s*5.65),Vector3(.61,7.,.65))
				f.paint(c,.4,.1,.68)
				f.box(Vector3(0,5.,s*5.33),Vector3(.31,3.1,.04))
			f.paint(base)
			if deck==4:
				for j in 10:
					f.box(Vector3(j*.57-2.51,7.31+.28*cos(j*.6),0),Vector3(.42,.17,12.31))
			elif deck==5:
				for s in [-1.,1.]:f.box(Vector3(0,8.,s*3.15),Vector3(1.25,.65,6.94),Basis(X,s*.32))
			else:
				f.ring(Y*6.,X,5.62,.235,32,6,PI,TAU)
				f.paint(c,.21,.42,.66)
				f.box(Y*7.,Vector3(.26,.17,11.43))
		1:
			f.paint(base.darkened(.39))
			f.rod(Vector3.ZERO,Y*.72,1.67,1.43,12)
			if deck==5:
				for i in 8:
					f.paint(Color(.64-.033*i,.27+.014*i,.13))
					f.rod(Y*(.68+i*.55),Y*(1.25+i*.55),1.48-i*.102,1.55-i*.126,8)
			else:
				for i in 11:
					f.paint(Color("26797c") if deck==4 else Color("83b3cd"),.27,.3,.19)
					var v:=Vector3(cos(i*2.4),0,sin(i*2.4))
					f.rod(Y*.63+v*.54,Y*(2.+i%4*.61)+v*1.21,.26,.02,5)
		2:
			f.paint(DARK)
			f.box(Y*.235,Vector3(3.22,.47,1.16))
			f.paint(base)
			for j in 7:f.box(Vector3(j*.451-1.353,.54,0),Vector3(.409,.16,1.15))
			f.paint(c,.42,.41,.64)
			f.box(Vector3(0,.33,-.58),Vector3(3.11,.045,.036))
	return f

func _venues(deck:int,host:Node3D,loading = null):
	var i:=deck-4
	var tint:Color=L.HUE[deck]
	var mat:=Mats.sm("relay_prop")
	var frames:=[]
	for j in 3:
		if loading: await loading.step()
		var root:=StaticBody3D.new()
		host.add_child(root)
		root.transform=at(deck,[0.,-93.46,93.46][j],409.)
		frames.append(root)
		var f:=F.new(loading,"venue_%d_%d"%[deck,j])
		f.paint(DARK)
		f.rod(Vector3.ZERO,Y*.19,8.6,8.2,40)
		Kit.cylinder_part(root,Y*.095,8.35,.19)
		f.paint(PATH[i])
		f.rod(Y*.185,Y*.205,7.83,7.83,40)
		f.paint(tint,.39,.27,.61)
		f.ring(Y*.21,Y,7.67,.052,52,6)
		for side in [-1.,1.]:
			f.paint(DARK)
			f.box(Vector3(side*6.,2.63,0),Vector3(.69,5.26,.79))
			Kit.box_part(root,Vector3(side*6.,2.63,0),Vector3(.69,5.26,.79))
			f.paint(tint,.32,.2,.67)
			f.box(Vector3(side*6.,2.88,-.42),Vector3(.2,4.15,.08))
		f.paint(DARK)
		f.box(Y*5.39,Vector3(12.84,.96,1.11))
		Kit.label(root,SITES[i][j].to_upper(),Vector3(0,5.43,-.559),121,tint,1.,Y*180.,Kit.Type.ROMAN,"glass")
		Kit.label(root,SITES[i][j].to_upper(),Vector3(0,5.43,.559),121,tint,1.,Vector3.ZERO,Kit.Type.ROMAN,"glass")
		# Inset console on the approach. Both sides of the plaza stay open.
		f.paint(PATH[i])
		f.box(Vector3(0,.68,-4.64),Vector3(2.18,1.,.88))
		Kit.box_part(root,Vector3(0,.7,-4.64),Vector3(2.18,1.,.88))
		f.paint(tint,.23,.43,.72)
		f.box(Vector3(0,1.21,-4.64),Vector3(1.97,.061,.79))
		Kit.label(root,GAMES[i] if not j else "ROTATE   /   0"+str(j),Vector3(0,.93,-5.083),57,DARK,1.,Y*180.,Kit.Type.DIN,"ink")
		f.place(root,"Venue",W.lit([[Vector3(0,4.96,0),11.,tint,1.4]]),0.,true,loading)
		var m:=F.new()
		if deck==4:
			for q in 5:
				m.paint(PALE if q%2 else tint,.22,.4,.36)
				m.ring(Vector3.ZERO,Vector3(.48*q,.7,1.),1.4+q*.51,.079,40)
			m.paint(tint,.17,.43,.49)
			m.ball(Vector3.ZERO,Vector3.ONE*1.2,20,12)
		elif deck==5:
			for q in 12:
				m.at=Transform3D(Basis(Z,q*PI/6.),Vector3.ZERO)
				m.paint(Color("bc6331") if q%2 else GOLD,.39,.52,.16)
				m.box(Y*1.93,Vector3(.54,3.58,.21),Basis(Y,.54))
			m.at=Transform3D.IDENTITY
			m.paint(GOLD,.27,.48,.68)
			m.ring(Vector3.ZERO,Z,3.78,.113,48)
		else:
			for q in 13:
				var v:=Vector3(cos(q*TAU/13.),0,sin(q*TAU/13.))*2.92
				m.paint(tint.lerp(Color("3be7ce"),q/13.),.17,.51,.33)
				m.rod(v-Y*1.7,v+Y*(2.3+sin(q*1.5)*2.1),.61,.01,6)
		var orbit:=Kit.mi(root,m.mesh(),mat,Vector3(0,8.98+j*.32,0))
		var key:=Vector2i(deck,j)
		fixtures[key]={"mesh":orbit,"root":root,"speed":.18+.07*j,"at":root.transform*Vector3(0,.2,-5.94)}
	locals[deck]=frames
	if deck!=5:return
	for j in 4:
		var gate:=F.new()
		gate.paint(GOLD,.25,.41,.78)
		gate.ring(Y*2.35,X,2.41,.119,40,6)
		gate.paint(DARK)
		for s in [-1.,1.]:gate.box(Vector3(0,.74,s*2.44),Vector3(.64,1.48,.39))
		var pos:=at(5,-22.-j*23.,430.,.1)
		var g:=Kit.mi(host,gate.mesh(),mat)
		g.transform=pos
		g.hide()
		gates.append(g)

func prepare_people(s, loading):
	shore=s
	var overlay:=CanvasLayer.new()
	overlay.layer=9
	add_child(overlay)
	board=Control.new()
	overlay.add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter=Control.MOUSE_FILTER_IGNORE
	board.hide()
	board.draw.connect(_draw)
	for deck in range(4,7):
		var idx:=deck-4
		if loading: await loading.step()
		var guide:=Actor.make(NAMES[idx],{"resident":true,"top":L.HUE[deck],"female":deck!=5,"pants":DARK})
		shore.stage_branch(guide)
		locals[deck][0].add_child(guide)
		guide.position=Vector3(3.,.21,-4.)
		guide.add_collider(.24)
		var talk:Dictionary=shore.ch.add_use(guide.global_position+Y,func():return "Talk to "+NAMES[idx],func():_guide(deck),2.38)
		talk.guide=guide
		for j in 3:
			var entry:Dictionary=fixtures[Vector2i(deck,j)]
			shore.ch.add_use(city.to_global(entry.at+Y*.78),func():return GAMES[idx] if not j else "Change rotation   /   "+SITES[idx][j],func():_use(deck,j),2.34)
		# Residents share the avenue with the player, outside the race line.
		for n in 10:
			var actor:=Actor.make("Walker%d_%d"%[deck,n],{"resident":true,"female":n%2==0,"top":L.HUE[deck].darkened(.19+.11*(n%4))})
			shore.stage_branch(actor)
			hosts[deck].add_child(actor)
			actor.state="walk"
			actor.speed=1.09
			actor.add_collider(.225)
			locals[deck].append(actor)
	_walkers(4)
	_walkers(5)
	_walkers(6)

func _walkers(deck:int):
	for j in 10:
		var person:Actor=locals[deck][j+3]
		if person.incapacitated():continue
		var f:=fposmod(phase*1.09+j*31.,136.)
		var x:float=(j-4.5)*36.+absf(f-68.)-34.
		var tr:=at(deck,x,427. if j%2 else 433.,.1)
		person.transform=tr.rotated_local(Y,PI*.5 if f<68. else -PI*.5)

func _guide(deck:int):
	var play:=[false]
	shore._say([{"s":"local","voice":NAMES[deck-4].to_lower(),"spoken":LINES[deck-4],"k":NAMES[deck-4]+"   /   "+LINES[deck-4]},
		{"choice":["Play "+GAMES[deck-4],"Where are the sky routes?","See you around."],"then":[
			[{"call":func():play[0]=true}],[{"who":NAMES[deck-4],"voice":NAMES[deck-4].to_lower(),"k":"Take the street east past the lifts. The white arrows lead to the open escalators and the flight dock."}],[]]}],func():
		if play[0]:_start(deck))

func _use(deck:int,j:int):
	if not j:_start(deck)
	else:
		var entry:Dictionary=fixtures[Vector2i(deck,j)]
		entry.speed=0. if entry.speed>.65 else float(entry.speed)+.36
		shore.hud.show_hint(SITES[deck-4][j]+"    /    "+("paused" if entry.speed==0. else "rotating"),2.2)

func _start(deck:int):
	if not active.is_empty():return
	active={"deck":deck,"t":0.,"n":0,"order":[randi()%4,randi()%4,randi()%4,randi()%4],"mark":0.}
	if deck==5:
		for g in gates:g.show()
	else:
		shore.ch.busy=true
		shore.ch.pl.control=false
		shore.ch.pl.velocity=Vector3.ZERO
		shore.hud.prompt_txt=""
	board.show()
	board.queue_redraw()

func _finish(success:bool):
	shore.game.sfx.play("objective" if success else "denied",-6.)
	var deck:int=active.deck
	if deck==5:
		for g in gates:g.hide()
	else:
		shore.ch.busy=false
		shore.ch.pl.control=true
	board.hide()
	active={}
	if success and not reward.has(deck):
		reward[deck]=true
		shore._earn(45)
	else:shore.hud.show_hint("Course complete" if success else "Trial ended   /   return to the console to retry",2.45)

func tick(dt:float,p:PlayerTP,lp:Vector3):
	phase+=dt
	var deck:=city.residential_deck(lp)
	if deck>3:
		_walkers(deck)
		for j in 3:
			var m:Dictionary=fixtures[Vector2i(deck,j)]
			if deck==5:m.mesh.rotate_z(dt*m.speed)
			else:m.mesh.rotate_y(dt*m.speed)
	if active.is_empty():return
	active.t+=dt
	var t:float=active.t
	var previous:int=active.n
	if deck!=active.deck or t>22. or (t>.24 and Input.is_action_just_pressed("jump") and deck!=5):
		_finish(false)
		return
	match deck:
		4:
			active.mark=.5+.49*sin(t*(2.28+active.n*.39))
			if t>.33 and Input.is_action_just_pressed("interact"):
				if absf(active.mark-.5)<.134:active.n+=1
				else:active.n=maxi(0,active.n-1)
		5:
			if not p.control or p.passenger:
				_finish(false)
				return
			var g:Node3D=gates[active.n]
			var local:=g.transform.affine_inverse()*lp
			if absf(local.x)<1.31 and absf(local.z)<2.09 and absf(local.y)<2.:
				g.hide()
				active.n+=1
		6:
			if t>3.6:
				for i in 4:
					if Input.is_action_just_pressed(["l","f","b","r"][i]):
						if i!=active.order[active.n]:
							_finish(false)
							return
						active.n+=1
						break
	if active.n>previous:shore.game.sfx.play("lock",-5.)
	elif active.n<previous:shore.game.sfx.play("denied",-11.)
	if active.n>=(3 if deck==4 else 4):_finish(true)
	else:board.queue_redraw()

func _draw():
	if active.is_empty():return
	var deck:int=active.deck
	var k:=minf(board.size.x/1600.,board.size.y/900.)
	board.draw_set_transform((board.size-Vector2(1600,900)*k)*.5,0,k*Vector2.ONE)
	var c:Color=L.HUE[deck]
	var t:float=active.t
	Ui.soft(board,Rect2(487,92,626,158),Color("081826ed"),16.,16.,16.,16.)
	Ui.text(board,Vector2(518,128),GAMES[deck-4].to_upper()+"    /    "+str(active.n)+" OF "+("3" if deck==4 else "4")+"        %02d s"%ceili(22.-t),21,c,Ui.mono)
	if deck==4:
		board.draw_rect(Rect2(523,155,550,12),Color(DARK))
		board.draw_rect(Rect2(724,155,148,12),c)
		board.draw_rect(Rect2(520+active.mark*550,142,6,38),PALE)
	elif deck==6:
		for i in 4:
			var on:bool=t<3.6 and active.order[int(t/.9)]==i and fmod(t,.9)<.64
			board.draw_rect(Rect2(523+i*141,142,122,47),c if on else DARK)
			Ui.text(board,Vector2(575+i*141,175),["A","W","S","D"][i],23,DARK if on else PALE,Ui.head)
	else:
		board.draw_rect(Rect2(523,155,550*active.n*.25,12),c)
	Ui.text(board,Vector2(518,223),["F   Hit the turquoise zone      Space   Leave","Shift   Sprint through the gold hoops to the west","Watch four flashes, then repeat    Space   Leave"][deck-4],18,Ui.TXT,Ui.body)
