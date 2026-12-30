extends RefCounted
## Blades and hammers. A swing is a turn in one plane: the hands travel on a small circle in front of
## the chest and the blade lags behind them on the way in and overtakes them on the way out.
const C=preload("res://scripts/cargo_list.gd")
const D=preload("res://scripts/arsenal_data.gd")
const Rig=preload("res://scripts/arsenal_rig.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const HUB:=Vector3(.03,1.19,-.04)

# roll: how the plane leans. 0 cuts from right to left, 90 straight down, 180 left to right, 270 upwards.
# keys: [time, angle of the hands, lead of the blade, reach of the arms]. hit: when the edge is live.
# mul: damage. go: metres per second forward. stop: seconds the blow hangs. spin: whole turns of the body.
const MOVES:={
	"tachi_1":{"t":.54,"roll":32.,"keys":[[0.,-84.,-28.,.36],[.30,-122.,-66.,.30],[.58,86.,34.,.44],[1.,98.,46.,.36]],"hit":[.36,.53],"mul":1.,"go":1.5,"stop":.055,"shake":.22,"snd":"blade"},
	"tachi_2":{"t":.54,"roll":204.,"keys":[[0.,-84.,-30.,.34],[.28,-112.,-62.,.30],[.58,92.,34.,.42],[1.,104.,48.,.34]],"hit":[.36,.53],"mul":1.,"go":1.5,"stop":.055,"shake":.22,"snd":"blade"},
	"tachi_3":{"t":.58,"roll":332.,"keys":[[0.,-78.,-30.,.34],[.30,-116.,-60.,.30],[.60,96.,30.,.44],[1.,110.,44.,.36]],"hit":[.38,.55],"mul":1.15,"go":1.7,"stop":.065,"shake":.28,"snd":"blade"},
	"tachi_4":{"t":.90,"roll":90.,"keys":[[0.,-96.,-20.,.34],[.36,-134.,-48.,.36],[.55,54.,12.,.46],[.72,58.,14.,.45],[1.,44.,6.,.38]],"hit":[.44,.56],"mul":1.85,"crit":true,"go":3.4,"stop":.12,"shake":.7,"snd":"heavy","crouch":.12,"ground":true},
	"spirit_1":{"t":.40,"roll":150.,"keys":[[0.,-90.,-30.,.34],[.24,-124.,-66.,.30],[.60,96.,34.,.46],[1.,108.,44.,.38]],"hit":[.32,.56],"mul":1.45,"go":3.4,"stop":.06,"shake":.34,"snd":"blade","spirit":true},
	"spirit_2":{"t":.40,"roll":28.,"keys":[[0.,-90.,-30.,.34],[.24,-126.,-66.,.30],[.60,96.,34.,.46],[1.,108.,44.,.38]],"hit":[.32,.56],"mul":1.45,"go":3.4,"stop":.06,"shake":.34,"snd":"blade","spirit":true},
	"spirit_3":{"t":.98,"roll":4.,"keys":[[0.,-90.,-24.,.32],[.26,-112.,-60.,.30],[.62,64.,24.,.48],[1.,88.,40.,.40]],"hit":[.28,.66],"mul":2.5,"crit":true,"go":2.6,"stop":.15,"shake":1.,"snd":"heavy","spin":1,"round":true,"spirit":true,"crouch":.10},
	"parry_cut":{"t":.52,"roll":18.,"keys":[[0.,-60.,-20.,.30],[.18,-100.,-60.,.30],[.50,98.,34.,.46],[1.,108.,44.,.38]],"hit":[.24,.46],"mul":1.7,"crit":true,"go":5.,"stop":.11,"shake":.6,"snd":"blade","spirit":true},
	"dagger_1":{"t":.295,"roll":20.,"keys":[[0.,-64.,-20.,.34],[.24,-88.,-52.,.30],[.56,66.,30.,.44],[1.,76.,40.,.36]],"hit":[.28,.46],"mul":1.,"go":1.8,"stop":.03,"shake":.10,"snd":"light"},
	"dagger_2":{"t":.27,"roll":196.,"keys":[[0.,-60.,-24.,.34],[.22,-82.,-52.,.32],[.58,70.,30.,.44],[1.,80.,40.,.36]],"hit":[.28,.48],"mul":1.,"go":1.8,"stop":.03,"shake":.10,"snd":"light"},
	"dagger_3":{"t":.28,"roll":328.,"keys":[[0.,-62.,-24.,.34],[.22,-84.,-50.,.32],[.58,74.,28.,.44],[1.,84.,40.,.36]],"hit":[.28,.48],"mul":1.1,"go":2.,"stop":.035,"shake":.12,"snd":"light"},
	"dagger_4":{"t":.46,"thrust":true,"hit":[.34,.50],"mul":1.7,"go":6.,"stop":.075,"shake":.34,"snd":"blade"},
	"dagger_dash":{"t":.52,"thrust":true,"hit":[.18,.56],"mul":2.1,"go":17.,"stop":.10,"shake":.5,"snd":"blade","safe":true,"reach":1.},
	"sword_1":{"t":.46,"roll":30.,"keys":[[0.,-80.,-24.,.34],[.28,-112.,-58.,.32],[.58,84.,30.,.44],[1.,94.,42.,.36]],"hit":[.34,.52],"mul":1.,"go":1.6,"stop":.05,"shake":.20,"snd":"blade","worn":true},
	"sword_2":{"t":.46,"roll":202.,"keys":[[0.,-80.,-26.,.32],[.28,-106.,-58.,.30],[.58,88.,30.,.42],[1.,98.,42.,.34]],"hit":[.34,.52],"mul":1.,"go":1.6,"stop":.05,"shake":.20,"snd":"blade","worn":true},
	"sword_3":{"t":.70,"roll":86.,"keys":[[0.,-90.,-20.,.34],[.36,-128.,-42.,.34],[.56,58.,10.,.45],[1.,52.,10.,.38]],"hit":[.44,.57],"mul":1.4,"go":2.4,"stop":.08,"shake":.40,"snd":"heavy","worn":true,"crouch":.08},
	"sword_c":{"t":.74,"roll":282.,"keys":[[0.,-70.,-30.,.32],[.10,-96.,-50.,.30],[.48,118.,16.,.46],[1.,128.,20.,.40]],"hit":[.18,.46],"mul":2.1,"go":3.4,"stop":.10,"shake":.6,"snd":"heavy","worn":true,"feed":2},
	"axe_1":{"t":.86,"roll":84.,"keys":[[0.,-90.,-16.,.34],[.40,-130.,-34.,.36],[.58,56.,6.,.46],[.74,60.,8.,.45],[1.,44.,4.,.38]],"hit":[.47,.59],"mul":1.7,"go":2.6,"stop":.12,"shake":.7,"snd":"heavy","axe":true,"crouch":.14,"ground":true},
	"axe_2":{"t":.80,"roll":194.,"keys":[[0.,-86.,-20.,.34],[.36,-118.,-44.,.32],[.66,96.,24.,.44],[1.,108.,34.,.38]],"hit":[.42,.62],"mul":1.5,"go":2.,"stop":.10,"shake":.55,"snd":"heavy","axe":true},
	"axe_3":{"t":.84,"roll":12.,"keys":[[0.,-90.,-20.,.34],[.36,-122.,-44.,.32],[.66,96.,24.,.44],[1.,108.,34.,.38]],"hit":[.42,.62],"mul":1.6,"go":2.,"stop":.10,"shake":.55,"snd":"heavy","axe":true},
	"axe_super":{"t":1.10,"roll":90.,"keys":[[0.,-136.,-30.,.38],[.18,-150.,-38.,.40],[.42,58.,6.,.47],[.78,62.,8.,.46],[1.,44.,4.,.38]],"hit":[.33,.43],"mul":2.4,"crit":true,"go":4.,"stop":.17,"shake":1.2,"snd":"heavy","axe":true,"crouch":.20,"ground":true,"discharge":true},
	"to_axe":{"t":.92,"roll":24.,"keys":[[0.,-46.,20.,.36],[.30,-12.,64.,.40],[.52,-110.,-44.,.32],[.76,92.,24.,.45],[1.,100.,34.,.38]],"hit":[.60,.74],"mul":1.35,"go":1.6,"stop":.09,"shake":.5,"snd":"heavy","axe":true,"morph":[.08,.56,1.]},
	"to_sword":{"t":.74,"roll":200.,"keys":[[0.,-60.,-10.,.34],[.34,-104.,-50.,.32],[.62,86.,28.,.43],[1.,96.,40.,.36]],"hit":[.42,.58],"mul":1.1,"go":1.6,"stop":.07,"shake":.32,"snd":"blade","morph":[.0,.44,0.]},
	"hammer_1":{"t":.82,"roll":14.,"keys":[[0.,-92.,-14.,.34],[.34,-126.,-34.,.34],[.60,98.,20.,.44],[1.,114.,34.,.38]],"hit":[.40,.57],"mul":1.,"go":1.7,"stop":.10,"shake":.55,"snd":"heavy","hold":true},
	"hammer_2":{"t":.82,"roll":196.,"keys":[[0.,-90.,-16.,.34],[.34,-118.,-36.,.32],[.60,100.,20.,.42],[1.,114.,34.,.36]],"hit":[.40,.57],"mul":1.1,"go":1.7,"stop":.10,"shake":.55,"snd":"heavy","hold":true},
	"hammer_3":{"t":1.08,"roll":90.,"keys":[[0.,-96.,-12.,.34],[.42,-138.,-26.,.38],[.57,62.,2.,.46],[.76,64.,3.,.46],[1.,46.,0.,.38]],"hit":[.50,.57],"mul":1.5,"go":2.4,"stop":.13,"shake":1.,"snd":"heavy","hold":true,"crouch":.18,"slam":[2.1,1]},
	"hammer_c1":{"t":.72,"roll":12.,"keys":[[0.,-130.,-34.,.34],[.10,-134.,-36.,.34],[.46,104.,22.,.45],[1.,120.,36.,.38]],"hit":[.22,.42],"mul":1.55,"go":3.4,"stop":.12,"shake":.8,"snd":"heavy"},
	"hammer_c2":{"t":.86,"roll":280.,"keys":[[0.,-116.,-30.,.34],[.10,-120.,-34.,.34],[.44,126.,14.,.46],[1.,136.,18.,.40]],"hit":[.20,.40],"mul":2.1,"crit":true,"go":4.2,"stop":.14,"shake":1.,"snd":"heavy"},
	"hammer_c3":{"t":1.24,"roll":90.,"keys":[[0.,-146.,-28.,.40],[.14,-152.,-32.,.42],[.38,64.,2.,.47],[.76,66.,3.,.46],[1.,46.,0.,.38]],"hit":[.31,.38],"mul":2.7,"crit":true,"go":5.,"stop":.18,"shake":1.6,"snd":"heavy","crouch":.24,"slam":[4.2,3]},
	"glaive_1":{"t":.46,"roll":12.,"keys":[[0.,-96.,-10.,.30],[.28,-128.,-30.,.28],[.62,112.,14.,.36],[1.,126.,22.,.32]],"hit":[.34,.56],"mul":1.,"go":1.5,"stop":.045,"shake":.20,"snd":"blade"},
	"glaive_2":{"t":.46,"roll":194.,"keys":[[0.,-96.,-10.,.30],[.28,-126.,-30.,.28],[.62,112.,14.,.36],[1.,126.,22.,.32]],"hit":[.34,.56],"mul":1.,"go":1.5,"stop":.045,"shake":.20,"snd":"blade"},
	"glaive_3":{"t":.80,"roll":2.,"keys":[[0.,-90.,-8.,.30],[.20,-108.,-24.,.28],[.60,34.,8.,.38],[1.,70.,18.,.32]],"hit":[.24,.68],"mul":1.2,"go":1.4,"stop":.05,"shake":.34,"snd":"heavy","spin":1,"round":true},
	"glaive_4":{"t":.86,"roll":90.,"keys":[[0.,-94.,-8.,.32],[.38,-134.,-20.,.34],[.56,58.,2.,.42],[.74,60.,3.,.42],[1.,42.,0.,.34]],"hit":[.46,.57],"mul":1.8,"crit":true,"go":3.,"stop":.11,"shake":.7,"snd":"heavy","crouch":.14,"ground":true},
	"glaive_throw":{"t":.62,"roll":188.,"keys":[[0.,-96.,-10.,.30],[.30,-132.,-34.,.28],[.60,108.,12.,.38],[1.,122.,20.,.32]],"hit":[.36,.56],"mul":1.,"go":-1.2,"stop":.04,"shake":.4,"snd":"heavy","throw":true}}
const CHAINS:={
	C.KATANA:["tachi_1","tachi_2","tachi_3","tachi_4"],C.KNIFE:["dagger_1","dagger_2","dagger_3","dagger_4"],
	C.HAMMER:["hammer_1","hammer_2","hammer_3"],C.GLAIVE:["glaive_1","glaive_2","glaive_3","glaive_4"],
	C.ECLIPSE:["sword_1","sword_2","sword_3"]}
const AXE:=["axe_1","axe_2","axe_3"]

# Standing, running and guarding: where the hand is, where the blade points, where the edge looks.
const STAND:={
	C.KATANA:{"idle":[Vector3(.10,1.00,-.30),Vector3(-.14,.56,-.82),Vector3(-.05,-.82,-.57)],"run":[Vector3(.25,.88,.02),Vector3(.10,-.10,.99),Vector3(.0,-.99,-.1)],"guard":[Vector3(.20,1.30,-.32),Vector3(-.92,.28,-.27),Vector3(-.20,-.25,-.95)],"two":true},
	C.KNIFE:{"idle":[Vector3(.19,1.10,-.30),Vector3(-.36,.30,-.88),Vector3(-.40,-.90,-.15)],"run":[Vector3(.22,1.02,-.16),Vector3(-.20,.10,-.97),Vector3(-.2,-.97,-.1)],"guard":[Vector3(.08,1.30,-.36),Vector3(-.62,.76,-.18),Vector3(-.35,-.10,-.93)],"two":false},
	C.ECLIPSE:{"idle":[Vector3(.27,.97,-.16),Vector3(.12,.44,-.89),Vector3(-.1,-.89,-.45)],"run":[Vector3(.27,.90,.0),Vector3(.12,-.02,.99),Vector3(0.,-1.,0.)],"guard":[Vector3(.28,1.05,.02),Vector3(.10,.62,-.78),Vector3(-.1,-.78,-.62)],"two":false},
	"axe":{"idle":[Vector3(.12,.96,-.24),Vector3(.02,.76,-.64),Vector3(-.1,-.64,-.76)],"run":[Vector3(.22,.90,-.06),Vector3(.24,.30,.92),Vector3(.0,-.95,.31)],"guard":[Vector3(.20,1.20,-.30),Vector3(-.80,.52,-.30),Vector3(-.3,-.3,-.9)],"two":true},
	C.HAMMER:{"idle":[Vector3(.16,.98,-.20),Vector3(.34,.72,.60),Vector3(.2,.58,-.79)],"run":[Vector3(.18,.96,-.16),Vector3(.30,.66,.69),Vector3(.2,.68,-.70)],"guard":[Vector3(.22,1.16,-.36),Vector3(-.80,.58,-.16),Vector3(-.1,-.1,-.99)],"two":true},
	C.GLAIVE:{"idle":[Vector3(.17,1.03,-.16),Vector3(-.20,.38,-.90),Vector3(-.1,-.91,-.38)],"run":[Vector3(.22,.94,-.02),Vector3(.12,.16,.98),Vector3(.0,-.98,.16)],"guard":[Vector3(.05,1.16,-.42),Vector3(-.70,.70,-.10),Vector3(-.7,-.7,0.)],"two":true}}

var c
var p:PlayerTP
var name_:=""
var move:={}
var t:=0.
var combo:=0
var chain:=0.
var again:=false
var hits:=[]
var freeze:=0.
var from:=Transform3D.IDENTITY
var pose:=Transform3D.IDENTITY
var arm:=Transform3D.IDENTITY
var body:={}
var cool:=0.
var charge:=0.          # seconds the button has been held at the top of a swing
var level:=0
var gauge:=0.
var phials:=0
var axe:=false
var morph:=0.
var guard_t:=9.         # seconds since the guard went up
var parry:=0.
var tired:=0.
var voice_done:=false
var landed:=false
var waves:=[]
var bursts:=[]
var script_:=[]         # moves queued by a technique
var next_wave:=0.
var two:=1.
var wheel:=0.
var stroke:=0
var sample_origin:=Vector3.ZERO
var sampled:=0.

func reset():
	name_=""
	move={}
	combo=0
	chain=0.
	again=false
	charge=0.
	level=0
	parry=0.
	cool=.16
	axe=false
	morph=0.
	phials=0
	gauge=0.
	guard_t=9.
	script_.clear()
	waves.clear()
	bursts.clear()
	body={}
	if is_instance_valid(p):p.shove=Vector3.ZERO

func busy()->bool:return not move.is_empty()
func key():return "axe" if axe else c.weapon

static func frame_of(q:Array)->Transform3D:
	var x:Vector3=q[1].normalized()
	var y:=-(Vector3(q[2])-x*x.dot(q[2])).normalized()
	var b:=Basis(x,y,x.cross(y))
	return Transform3D(b,q[0]-b*Vector3(0.,.113,0.))

func draw_weapon():
	# It comes up from the hip rather than appearing in the hand.
	pose=frame_of([Vector3(.10,.90,-.12),Vector3(.55,.10,.83),Vector3(0.,-1.,.1)])
	arm=_rest_arm(0.)

# ------------------------------------------------------------------ choosing a move
func begin(id:String):
	stroke+=1
	sampled=0.
	name_=id
	move=MOVES[id]
	t=0.
	from=pose
	hits=[]
	voice_done=false
	landed=false
	charge=0.
	level=0
	again=false
	if move.get("safe",false):c.invulnerable=maxf(c.invulnerable,.24)
	if move.has("morph"):
		axe=move.morph[2]>.5
		c.voice.say("morph_axe" if axe else "morph_sword",-3.)
	if id=="dagger_dash":c.voice.say("dash",-4.)
	if move.get("spirit",false):c.voice.say("spirit",-8. if id!="spirit_1" else -4.)

func attack():
	var list:Array=AXE if axe else CHAINS[c.weapon]
	combo=combo%list.size()+1 if chain>0. else 1
	if parry>0. and c.weapon==C.KATANA:
		parry=0.
		begin("parry_cut")
	else:begin(list[combo-1])

## R: what each weapon can do besides cutting.
func technique():
	if cool>0. or (busy() and t<.55):return
	match c.weapon:
		C.KATANA:
			if gauge<.30:
				c.bag.notify("Spirit gauge low    /    Land hits to fill it")
				return
			var full:=gauge>=.60
			gauge=maxf(0.,gauge-(.60 if full else .30))
			script_=["spirit_2","spirit_3"] if full else ["spirit_3"]
			begin("spirit_1")
			c.fx.flourish(c.weapon,_hand())
		C.KNIFE:
			if tired>0.:return
			tired=1.1
			begin("dagger_dash")
		C.ECLIPSE:begin("to_sword" if axe else "to_axe")
		C.HAMMER:
			script_.clear()
			begin("hammer_3")
		C.GLAIVE:
			if tired>0.:return
			tired=1.25
			begin("glaive_throw")

func _hand()->Vector3:return p.actor.J.wr_r.global_position

# ------------------------------------------------------------------ every frame
func tick(dt:float,held:bool,press:bool,guard:bool):
	cool=maxf(0.,cool-dt)
	chain=maxf(0.,chain-dt)
	parry=maxf(0.,parry-dt)
	tired=maxf(0.,tired-dt)
	guard_t=0. if guard and guard_t>8. else (guard_t+dt if guard else 9.)
	_waves(dt)
	_bursts(dt)
	if freeze>0.:
		freeze-=dt
		if press:again=true
		p.shove=Vector3.ZERO
		return
	if busy():
		var span:float=move.t
		var top:float=move.keys[1][0] if move.has("keys") else .3
		# A hammer waits at the top of its swing for as long as the button stays down.
		var holding:bool=held and hits.is_empty() and t>=top*.92 and t<move.hit[0] and (move.get("hold",false) or (c.weapon==C.ECLIPSE and move.has("keys") and not move.has("morph") and name_ in ["sword_1","sword_2","axe_1","axe_2","axe_3"]))
		if holding:
			charge+=dt
			_charging(dt)
			p.shove=Vector3.ZERO
			return
		if charge>0. and hits.is_empty() and t<move.hit[0]:
			var was:=level
			var heavy:String=["","hammer_c1","hammer_c2","hammer_c3"][was] if c.weapon==C.HAMMER else ("" if was<1 else ("axe_super" if axe else "sword_c"))
			charge=0.
			level=0
			if heavy!="":
				begin(heavy)
				span=move.t
		if press:again=true
		var last:=t
		t+=dt/span
		_strike(last,t)
		var fwd:=(-p.actor.global_basis.z)
		var h0:float=move.hit[0]
		var h1:float=move.hit[1]
		p.shove=fwd*float(move.go) if t>h0-.12 and t<h1 else Vector3.ZERO
		# Late in the recovery the next press takes over.
		var out:float=minf(.92,h1+.20)
		if t>=out and script_:
			begin(script_.pop_front())
		elif t>=out and (again or held) and move.get("chain",true):
			chain=1.
			attack()
		elif t>=1.:
			move={}
			name_=""
			chain=.55
			cool=0.
			p.shove=Vector3.ZERO
		return
	p.shove=Vector3.ZERO
	if (held or press or again) and not guard and cool<=0.:
		again=false
		attack()

func _charging(dt:float):
	var steps:=[.34,.95,1.65] if c.weapon==C.HAMMER else [.42]
	var was:=level
	while level<steps.size() and charge>steps[level]:level+=1
	c.voice.hum("charge_loop",.22+.18*level,.8+.28*level)
	if level>was:
		c.voice.say("charge_%d"%level,-5.)
		c.fx.flourish(c.weapon,_tip(),.8+.4*level)
		c.shake(.16*level)
	c.fx.gather(c.weapon,_tip(),dt,.5+.5*level)

func _tip()->Vector3:
	var r=c.visuals.body.rig
	if not is_instance_valid(r):return _hand()
	return r.global_transform*(r.mark("tip") if not axe else r.mark("axe_tip"))

# ------------------------------------------------------------------ hitting
func _strike(a:float,b:float):
	var h0:float=move.hit[0]
	var h1:float=move.hit[1]
	if not voice_done and b>h0-.11/maxf(.3,move.t):
		voice_done=true
		var spirit:bool=move.get("spirit",false)
		match move.snd:
			"light":c.voice.any("sw_light",3,-8.)
			"blade":c.voice.any("sw_blade",3,-6.,1. if not spirit else 1.12)
			"heavy":c.voice.any("sw_heavy",3,-4.,1. if c.weapon in [C.HAMMER,C.ECLIPSE] else 1.25)
		if c.weapon==C.HAMMER and level==0:c.voice.say("jets",-12.)
	if b<h0:return
	var u:=clampf((b-h0)/maxf(.01,h1-h0),0.,1.)
	if a<=h1:
		if move.has("slam"):
			if u>=1. and not landed:_land(move.slam[0],move.slam[1])
		else:_reach(u)
	if a<=h1 and b>h1 and not landed:
		landed=true
		if move.get("discharge",false):_discharge()
		if move.get("throw",false):_throw()
		if hits.is_empty():_scrape()

func _reach(u:float):
	var up:=p.up_direction
	var eye:=p.global_position+up*1.22
	var frame:=p.actor.global_basis.inverse()
	var reach:float=float(c.stats[7])*(1.18 if axe else 1.)+float(move.get("reach",0.))
	var roll:=deg_to_rad(float(move.get("roll",0.)))
	var across:=cos(roll)
	var cone:=rad_to_deg(acos(clampf(c.stats[5],-1.,1.)))
	for n:Actor in p.get_tree().get_nodes_in_group("combatants"):
		if hits.has(n) or not n.is_visible_in_tree() or n.incapacitated():continue
		var d:Vector3=n.J.chest.global_position-eye
		var dist:=d.length()
		if dist>reach or absf(d.dot(up))>1.7:continue
		var l:=frame*d.normalized()
		var side:=rad_to_deg(atan2(-l.x,-l.z))
		var when:=.42
		if move.get("round",false):when=fposmod((side if across>0. else -side)+110.,360.)/360.
		elif move.get("thrust",false):
			if absf(side)>(20. if dist>1.2 else 38.):continue
		elif absf(across)>.35:
			if absf(side)>cone:continue
			when=(side*signf(across)/cone*.5+.5)*.85
		elif absf(side)>(26. if dist>1.3 else 50.):continue
		if u<when:continue
		if c.who(c.ray(eye,eye+d,[p.get_rid()]))!=n:continue
		_hit(n,d.normalized())

func _along()->Vector3:
	var roll:=deg_to_rad(float(move.get("roll",0.)))
	if move.get("thrust",false):return p.actor.global_basis*Vector3(0.,.1,-1.)
	return p.actor.global_basis*Vector3(-cos(roll),-sin(roll),0.)

func _hit(n:Actor,dir:Vector3):
	var first:=hits.is_empty()
	hits.append(n)
	var at:Vector3=n.J.chest.global_position-dir*.20+p.up_direction*c.rng.randf_range(-.10,.10)
	var behind:=(-n.global_basis.z).dot(dir)>.63
	var crit:bool=move.get("crit",false) or (c.weapon==C.KNIFE and behind)
	var n_:float=float(c.stats[1])*float(move.mul)
	if crit:n_/=1.85 if move.get("crit",false) and move.mul>=1.7 else 1.
	c.damage(n,n_,crit,at,dir)
	c.fx.slice(c.weapon,at,-dir,_along(),"body",1.+.5*float(move.stop>.09))
	c.voice.any("cut",3,-3. if move.stop>.05 else -7.,1. if c.weapon!=C.KNIFE else 1.25)
	if c.weapon==C.HAMMER:
		c.voice.say("slam_0",-6.,1.35)
		c.fx.slam(c.weapon,at,-dir,.8,1,"body")
	c.push_back(n,dir,.16+.5*float(move.stop))
	if axe and phials>0 and not move.get("discharge",false):
		phials-=1
		bursts.append({"at":at,"t":.13,"n":26.,"r":1.5,"size":1.})
	if first:
		freeze=move.stop
		c.shake(move.shake)
	match c.weapon:
		C.KATANA:
			if not move.get("spirit",false):gauge=minf(1.,gauge+.13)
		C.ECLIPSE:
			if not axe and first:phials=mini(5,phials+int(move.get("feed",1)))
		_:gauge=minf(1.,gauge+.1)

## Nothing alive in the way: a blade still marks the wall it runs into.
func _scrape():
	var up:=p.up_direction
	var eye:=p.global_position+up*1.18
	var fwd:=-p.actor.global_basis.z
	var h:Dictionary=c.ray(eye,eye+fwd*float(c.stats[7])*.82,[p.get_rid()])
	if move.get("ground",false):
		var g:=_floor(1.35)
		if g:
			c.fx.slice(c.weapon,g.position,g.normal,fwd,c.surface_of(g),1.3)
			if c.weapon!=C.GLAIVE:c.fx.slam(c.weapon,g.position,g.normal,1.0,1,c.surface_of(g))
			c.voice.at_any("slam",1,g.position,-8.,1.3)
			c.shake(.35)
	if h and c.who(h)==null:
		c.fx.slice(c.weapon,h.position,h.normal,_along(),c.surface_of(h),1.)
		c.voice.at_any("clang",2,h.position,-9.)
		c.shake(.18)

func _floor(ahead:float)->Dictionary:
	var up:=p.up_direction
	var fwd:=-p.actor.global_basis.z
	var at:=p.global_position+up*1.1
	var wall:Dictionary=c.ray(at,at+fwd*ahead,[p.get_rid()])
	var q:Vector3=at+fwd*(ahead if not wall or c.who(wall)!=null else maxf(.2,at.distance_to(wall.position)-.15))
	var skip:=[p.get_rid()]
	for n:Actor in p.get_tree().get_nodes_in_group("combatants"):
		if n.hit_body and n.global_position.distance_squared_to(p.global_position)<36.:skip.append(n.hit_body.get_rid())
	return c.ray(q,q-up*2.6,skip)

func _land(radius:float,lv:int):
	landed=true
	var g:=_floor(1.55)
	var at:Vector3=g.get("position",p.global_position-p.actor.global_basis.z*1.4)
	var n:Vector3=g.get("normal",p.up_direction)
	if g:
		c.fx.slam(c.weapon,at,n,radius,lv,c.surface_of(g))
	c.voice.say("slam_%d"%mini(2,lv-1),-1.)
	c.shake(move.shake)
	freeze=move.stop*.5
	c.area(at,radius,float(c.stats[1])*float(move.mul)/(1.85 if move.get("crit",false) else 1.),move.get("crit",false),.45,[],.55+.25*lv)

# ------------------------------------------------------------------ phials, crescents
func _discharge():
	var fwd:=-p.actor.global_basis.z
	var g:=_floor(1.5)
	var at:Vector3=g.get("position",p.global_position+fwd*1.5)
	c.fx.slam(c.weapon,at,g.get("normal",p.up_direction),1.8,2,c.surface_of(g))
	c.voice.say("slam_1",-2.)
	c.shake(1.)
	for i in phials:bursts.append({"at":at+fwd*(.5+1.15*i)+p.up_direction*.55,"t":.10+.085*i,"n":34.,"r":1.9,"size":1.25})
	phials=0

func _bursts(dt:float):
	for i in range(bursts.size()-1,-1,-1):
		var q:Dictionary=bursts[i]
		q.t-=dt
		if q.t>0.:continue
		bursts.remove_at(i)
		c.fx.phial(c.weapon,q.at,q.r*q.size)
		c.voice.at("phial",q.at,-2.,c.rng.randf_range(.92,1.1))
		c.shake(.4)
		c.area(q.at,q.r,q.n,false,.3,[],.5)

func _throw():
	var up:=p.up_direction
	var fwd:Vector3=c.focus.dir
	waves.append({"at":p.global_position+up*1.15+fwd*.9,"v":fwd*21.,"t":0.,"hit":[],"side":fwd.cross(up).normalized()})
	c.voice.say("dash",-5.,1.2)

func _waves(dt:float):
	for i in range(waves.size()-1,-1,-1):
		var q:Dictionary=waves[i]
		q.t+=dt
		var a:Vector3=q.at
		var b:Vector3=a+q.v*dt
		var h:Dictionary=c.ray(a,b,[p.get_rid()])
		c.fx.crescent(c.weapon,b,q.v.normalized(),q.side,q.t)
		for n:Actor in p.get_tree().get_nodes_in_group("combatants"):
			if q.hit.has(n) or not n.is_visible_in_tree() or n.incapacitated():continue
			var at:Vector3=n.J.chest.global_position
			if Geometry3D.get_closest_point_to_segment(at,a,b).distance_to(at)>1.05:continue
			q.hit.append(n)
			c.damage(n,34.,false,at,q.v.normalized())
			c.fx.slice(c.weapon,at,-q.v.normalized(),q.side,"body",1.1)
			c.voice.any("cut",3,-6.,1.2)
			c.push_back(n,q.v.normalized(),.25)
		if h and c.who(h)==null:
			c.fx.slice(c.weapon,h.position,h.normal,q.side,c.surface_of(h),1.2)
			c.voice.at_any("clang",2,h.position,-8.,1.3)
			waves.remove_at(i)
			continue
		q.at=b
		if q.t>.78:waves.remove_at(i)

## Called when something is about to hurt the player. Returns the share of the damage that gets through.
func defend(facing:float)->float:
	if facing<.30:return 1.
	if guard_t<.20 and c.weapon in [C.KATANA,C.KNIFE]:
		gauge=minf(1.,gauge+.35)
		parry=.9
		c.fx.parry(c.weapon,_guard_point())
		c.voice.say("parry",-2.)
		c.shake(.5)
		freeze=.08
		return 0.
	if c.weapon==C.ECLIPSE and not axe:
		phials=mini(5,phials+1)
		c.fx.shield_hit(_guard_point(),false)
		c.voice.any("clang",2,-5.)
		return .16
	c.fx.strike(c.weapon,_guard_point(),-p.actor.global_basis.z,"shield")
	c.voice.any("clang",2,-7.)
	return {C.KATANA:.24,C.GLAIVE:.30}.get(c.weapon,.51)

func _guard_point()->Vector3:return p.global_position+p.up_direction*1.25-p.actor.global_basis.z*.55

# ------------------------------------------------------------------ poses
static func _curve(keys:Array,at:float)->Array:
	var i:=1
	while i<keys.size()-1 and at>keys[i][0]:i+=1
	var a:Array=keys[i-1]
	var b:Array=keys[i]
	var u:=clampf((at-a[0])/maxf(.001,b[0]-a[0]),0.,1.)
	# Wind up softly, snap through, then let the weight carry on.
	var span:=absf(b[1]-a[1])
	if span>100.:u=pow(u,1.35)*(2.-pow(u,1.35)) if u<1. else 1.
	elif i==1:u=1.-pow(1.-u,2.2)
	else:u=1.-pow(1.-u,2.6)
	return [lerpf(a[1],b[1],u),lerpf(a[2],b[2],u),lerpf(a[3],b[3],u)]

func _swing(at:float)->Array:
	if move.get("thrust",false):
		var back:=Rig.ease_(at/move.hit[0])*(1.-Rig.ease_((at-move.hit[0])/.10))
		var out:=Rig.ease_((at-move.hit[0]+.04)/.13)*(1.-Rig.ease_((at-.62)/.38)*.8)
		var g:=Vector3(.19,1.12,-.28).lerp(Vector3(.26,1.12,.02),back).lerp(Vector3(.03,1.22,-.60),out)
		return [frame_of([g,Vector3(-.10+.05*back,.06,-1.),Vector3(-.75,-.66,0.)]),{"twist":-34.*back+46.*out,"lean":8.+14.*out,"crouch":.10*out,"stance":26.*out}]
	var q:=_curve(move.keys,at)
	var roll:=deg_to_rad(move.roll)
	var side:=Vector3(-cos(roll),-sin(roll),0.)
	var th:=deg_to_rad(q[0])
	var lead:=th+deg_to_rad(q[1])
	var f:=-Z
	var u:=f*cos(th)+side*sin(th)
	var d:=f*cos(lead)+side*sin(lead)
	var e:=side*cos(lead)-f*sin(lead)
	var across:=cos(roll)
	var down:=sin(roll)
	var twist:float=clampf(q[0],-150.,150.)*.36*across
	var g:Vector3=HUB+u*float(q[2])
	# Stay inside what the right arm can reach from a turned shoulder.
	var sh:=Basis(Y,deg_to_rad(twist))*Vector3(.165,1.40,0.)
	if g.distance_to(sh)>.50:g=sh+(g-sh).normalized()*.50
	var low:float=move.get("crouch",.05)*smoothstep(move.hit[0]-.05,move.hit[1],at)*(1.-Rig.ease_((at-.74)/.26))
	g.y-=low*.8
	var out_:={"twist":twist,"lean":6.+clampf(q[0],-120.,90.)*.17*down+4.*absf(across),"roll":-across*8.*sin(th),"crouch":low,"stance":18.*smoothstep(move.hit[0]-.16,move.hit[1],at)*(1.-Rig.ease_((at-.72)/.28))}
	if move.has("spin"):out_["spin"]=TAU*move.spin*signf(across)*Rig.ease_((at-move.hit[0]+.10)/(move.hit[1]-move.hit[0]+.14))
	return [frame_of([g,d,e]),out_]

func _rest_arm(k:float)->Transform3D:
	# A wrist frame: fingers along +X, back of the hand along +Y.
	var worn:bool=c.weapon==C.ECLIPSE and not axe
	var o:=Vector3(-.20,1.04,-.24) if not worn else Vector3(-.12,1.08,-.34)
	var f:=Vector3(.30,.40,-.86) if not worn else Vector3(.80,.30,-.52)
	var b:=Vector3(-.86,.45,-.10) if not worn else Vector3(-.42,-.10,-.90)
	o=o.lerp(Vector3(-.34,.98,.02),k)
	var x:=f.normalized()
	var y:=(b-x*x.dot(b)).normalized()
	return Transform3D(Basis(x,y,x.cross(y)),o)

## Work out this frame's pose and give the ribbon its samples.
func show(dt:float,guard:bool):
	var view=c.visuals.body
	var pivot:=p.actor.body.global_position
	var step:=Vector3.ZERO
	if c.weapon==C.GLAIVE and pivot.distance_squared_to(sample_origin)<1.:
		# Distribute the lunge over the same subframes as the pole's rotation.
		step=p.actor.body.global_basis.inverse()*(pivot-sample_origin)
	sample_origin=pivot
	var s:Rig.State=c.state
	var set_:Dictionary=STAND[key()]
	var goal_two:=float(set_.two)
	var run:=clampf((p.velocity.slide(p.up_direction).length()-p.jog*.8)/2.,0.,1.)
	if busy():
		var span:float=move.t
		var before:=sampled
		sampled=t
		var q:=_swing(t)
		var w:=Rig.ease_(t*span/.10)
		pose=from.interpolate_with(q[0],w)
		body=q[1]
		if charge>0.:
			var j:=.004*(1.+level)*sin(charge*60.)
			pose.origin+=Vector3(j,-j,0.)
			body["crouch"]=.08*minf(1.,charge*3.)
		arm=arm.interpolate_with(_rest_arm(clampf(absf(float(body.twist))/60.,0.,1.) if not move.has("morph") else 0.),1.-exp(-dt*14.))
		if move.has("morph"):
			var m:Array=move.morph
			var u:=clampf((t-m[0])/(m[1]-m[0]),0.,1.)
			morph=u if m[2]>.5 else 1.-u
		# Sample the elapsed animation interval, including the tick that enters
		# hit stop. Holding a charge or a freeze must not emit another arc.
		var lo:float=move.hit[0]-.10
		var hi:float=move.hit[1]+.10
		if t>before and t>lo and before<hi:
			var r=view.rig
			var a:Vector3=r.mark("base").lerp(r.mark("tip"),.16)
			var b:Vector3=r.mark("tip")
			if c.weapon==C.HAMMER:
				a=Vector3(.62,.10,0.)
				b=Vector3(.98,.05,0.)
			elif axe:
				a=Vector3(.58,.02,0.)
				b=r.mark("axe_tip")
			elif c.weapon==C.GLAIVE:a=Vector3(.62,.113,0.)
			var thrust:bool=move.get("thrust",false)
			var strong:bool=move.get("spirit",false) or move.stop>=.095 or axe
			var start:=maxf(lo,before)
			var end:=minf(t,hi)
			var sweep_steps:=78. if move.has("spin") else 50.
			if c.weapon==C.GLAIVE:sweep_steps*=1.32
			var n:=maxi(1,ceili(sweep_steps*(end-start)/(hi-lo)))
			for i in range(0 if before<=lo else 1,n+1):
				var u:=lerpf(start,end,float(i)/n)
				var phase:=(u-lo)/(hi-lo)
				var weight:=smoothstep(.0,.28,phase)*(1.-smoothstep(.68,1.,phase))
				var step_pose:=_swing(u)
				var f:=from.interpolate_with(step_pose[0],Rig.ease_(u*span/.10))
				var spin:=float(step_pose[1].get("spin",0.))-p.actor.body.rotation.y
				f=Transform3D(Basis(Y,spin),Vector3.ZERO)*f
				var subframe:=clampf((u-before)/(t-before),0.,1.)
				f.origin-=step*(1.-subframe)
				var time:float=view.clock+dt*subframe
				view.sweep(f,a,b,time,weight*(1.42 if strong else 1.),stroke,phase,thrust)
	else:
		var goal:=frame_of(set_.idle).interpolate_with(frame_of(set_.run),run)
		var breath:=sin(view.clock*1.9)*.008
		goal.origin.y+=breath
		if guard:
			goal=frame_of(set_.guard)
			if c.weapon==C.GLAIVE:
				# The staff turns in front of the body and throws shots aside.
				wheel+=dt*17.
				var g:=Vector3(.04,1.18,-.44)
				goal=frame_of([g,Vector3(cos(wheel),sin(wheel),-.10),Vector3(-sin(wheel),cos(wheel),0.)])
				pose=goal
		pose=pose.interpolate_with(goal,1.-exp(-dt*(20. if guard else 11.)))
		var rest:=_rest_arm(run*.8)
		if guard and c.weapon==C.ECLIPSE and not axe:
			rest.origin=Vector3(.02,1.20,-.42)
			rest.basis=Basis(Vector3(.96,.10,.26).normalized(),Vector3(.26,-.10,-.96).normalized(),Vector3.UP).orthonormalized()
		arm=arm.interpolate_with(rest,1.-exp(-dt*13.))
		body={"twist":lerpf(-14. if set_.two else -8.,0.,run),"lean":4.+8.*run,"crouch":.05*float(guard)+.03*(1.-run),"stance":(8.+8.*float(guard))*(1.-run)}
		morph=move_toward(morph,float(axe),dt*3.)
	two=move_toward(two,1. if goal_two>.5 and not (move.has("morph") and t<.5) else 0.,dt*7.)
	if c.weapon==C.ECLIPSE and axe:body["slide"]=-.30*Rig.ease_((morph-.36)/.34)
	s.morph=morph
	s.phials=phials
	s.gauge=phials*.2 if c.weapon==C.ECLIPSE else (float(level)/3.+.12*float(charge>0.) if c.weapon==C.HAMMER else (1. if c.weapon==C.GLAIVE and tired<=0. else gauge))
	if c.weapon==C.KNIFE:s.gauge=1.-tired/1.1
	s.angle+=dt*(5. if tired<=0. else 22.) if c.weapon==C.GLAIVE else 0.
	view.show_blade(dt,s,pose,two>.5,arm,body)
	view.draw_ribbon()
