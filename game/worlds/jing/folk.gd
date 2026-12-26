extends Node3D
## A town keeps cheap route records. Only residents in the player's immediate
## neighbourhood own a skeleton. Recentring the map never changes identities.
const Tailor = preload("folk_tailor.gd")
const Human = preload("folk_actor.gd")
const Bridge = preload("bridge.gd")
const WALKERS := ["traveler","farmer","swordsman","cultivator","merchant","traveler"]
const NAMES := {
	"master":["岑照尘","陆枕霞","许抱朴"],
	"merchant":["顾行舟","裴掌柜","王千帆"],
	"healer":["苏辛夷","沈青黛","梁素问"],
	"tea":["温娘","洛小满","阿茗"],
	"angler":["江翁","何蓑衣","徐老六"],
	"guard":["卫嵘","齐野","韩朔"],
	"farmer":["周伯","林麦生","吴九"],
	"musician":["白筝","叶听雨","宋晚笛"],
	"child":["阿桃","团团","小满"],
	"cultivator":["林栖月","桑衔玉","虞微雪"],
	"swordsman":["薛无定","阮小川","谢秋水"],
	"traveler":["江远","秦小岚","贺迟"]
}
const LINES := {
	"master":["风过山口，先动的是衣角，还是你的心？","望着远处的山尖，慢慢吐气，莫急着拔剑。"],
	"merchant":["山道远，备些干粮总是好的。","这批货才过了关，有几样你或许用得上。"],
	"healer":["你从山里来？坐下让我看看脉。","这篓药草沾着晨露，正好入药。"],
	"tea":["盏子还热，坐下尝一盏新茶吧。","水是今晨挑的，刚好二沸。"],
	"angler":["浮子轻轻点头时别急，等它沉稳了再提。","鱼都躲在桥下的阴凉里，莫惊了它们。"],
	"guard":["进城顺着长街走，过了牌坊便有铺子。","驿道上常有快马，过街时当心些。"],
	"farmer":["刚从田里回来，趁日头好，得把谷子晒透。","你闻，那边竹林里的笋都冒头了。"],
	"musician":["风穿过竹孔，我只管替它换一换指法。","我沿江一路采曲，过一座桥就多学一支。"],
	"child":["你瞧，燕子飞过屋脊啦！线可不能松。","等风再大一些，我要把纸鸢放到云上去！"],
	"cultivator":["御剑时别低头，目光落在你想去的地方。","山雾起来前，云上能望见三座城。"],
	"swordsman":["剑鞘上的划痕？是过关时山石留下的。","我在关城演武场练剑，你也来试试？"],
	"traveler":["我打算在前头驿站歇一夜，明早再赶路。","见到岔路就看看山河志，别错过了沿途的小镇。"]
}
var world: Node3D
var speaking_id := ""
var _tailor := Tailor.new()
var _site_key := Vector2i(999,999)
var _site: Dictionary
var _routes: Array[Dictionary] = []
var _live := {}
var _time := 0.
var _refresh := 0.
var _last := Vector2.INF

func set_photo() -> void:
	_tailor.material.set_shader_parameter("photo",true)
	_tailor.material.set_shader_parameter("cloth",load("res://assets/surfaces/rough_linen_diff_1k.jpg"))

func setup(source: Node3D) -> void:
	world = source

func hero() -> Node3D:
	var player := Human.new()
	player.name = "CloudRobe"
	player.fit(_tailor,"hero",0,0.)
	player.pose("idle",0.,0.)
	return player

func nearest(limit: float = 4.0) -> Dictionary:
	if not world or world.arriving or not world.walker: return {}
	_sync()
	var result := {}
	var distance := limit*limit
	for record: Dictionary in _live.values():
		var person: Node3D = record.person
		var d: float = world.walker.global_position.distance_squared_to(person.global_position)
		if d > distance: continue
		distance = d
		result = {"name":record.name, "role":record.role, "id":record.id,
				"pos":person.global_position, "line":record.line}
	return result

func _add(role: String, p: Vector2, yaw: float, action := "idle", way := Vector2.ZERO,
		stand := "", fixed := false, elevation := .049) -> void:
	var index := _routes.size()
	var id := "%d/%d/%d" % [_site_key.x,_site_key.y,index]
	var n := posmod(hash(id),3)
	var variation := 0 if fixed else n
	var bridge: bool = _site.city in [0,1] and absf(p.x)<6.5 and p.y >= 592. and p.y <= 720.
	var ground: float = world.atlas.site_y(_site)
	_routes.append({"id":id, "role":role, "name":NAMES[role][variation],
			"line":LINES[role][hash(id)%2], "start":p, "way":way, "yaw":yaw, "action":action,
			"variant":variation, "stand":stand, "y":ground + (0. if bridge else elevation), "bridge":bridge,
			"phase":float(posmod(hash(id),1039))*.011, "speed":1.05 + n*.19,
			"person":null, "rest":0., "debt":0., "moving":way.length_squared()>.01})

func _town() -> void:
	_add("master",Vector2(2.45,509.9),2.28,"idle",Vector2.ZERO,"",true)
	_add("merchant",Vector2(-6.15,502),-PI*.5,"work",Vector2.ZERO,"stall",true)
	_add("healer",Vector2(6.25,496.5),PI*.5,"work",Vector2.ZERO,"stall",true)
	_add("tea",Vector2(-6.2,488),-PI*.5,"serve",Vector2.ZERO,"",true)
	_add("musician",Vector2(6.2,484),PI*.51,"flute")
	_add("child",Vector2(-4.6,521),.18,"kite")
	_add("swordsman",Vector2(5.6,525),1.71,"idle")
	if _site.city in [0,1]:
		_add("angler",Vector2(3.48,656),-PI*.5,"fish",Vector2.ZERO,"",true)
		_add("angler",Vector2(-4.85,639),PI*.5,"fish")
		_add("musician",Vector2(-4.3,670),-PI*.5,"flute")
		for j in 9:
			var lane := -1.8 if j%2 == 0 else 1.8
			var length := 6 if j == 4 else 20
			_add(WALKERS[j%6],Vector2(lane,662 if j == 5 else 595+j*12),0.,"walk",Vector2(0,length))
		_add("tea",Vector2(5.1,578),PI*.5,"serve")
	for side in 4:
		var a := side*PI*.5
		var along := Vector2(sin(a),cos(a))
		var across := Vector2(cos(a),-sin(a))
		for s: int in [-1,1]:
			_add("guard",along*473.9+across*(3.88*s),a+PI+s*.28)
			_add("guard",along*462+across*(4.17*s),a)
			for j in 15:
				var role: String = WALKERS[(side+j+s+1)%6]
				var lane := s * (1.48 + ((side+j)%3)*.83)
				if side == 0 and j == 14: lane = 4.27*s
				_add(role,along*(32+j*33)+across*lane,a,"walk",along*(24+s*3))
			for j in 10:
				var z := 45 + 30*j + (15 if j > 4 else 0)
				if z in [135,270,375]: continue
				var stationary: String = ["tea","merchant","healer","musician"][(j+side)%4]
				_add(stationary,along*z+across*(9.63*s),a+PI*.5*s,_task(stationary))
			# Walk the side alleys rather than crossing courtyards or walls.
			for road in 6:
				for block in 5:
					if road == 1 and block == 1 and side == 0: continue
					var x := 36+82*road
					var z := 53+82*block
					var here := across*(x+s*1.08)+along*z
					var dir := along
					if s < 0:
						here = across*z+along*(x-1.2)
						dir = across
					_add(WALKERS[(side+road+block+s+1)%6],here,a,"walk",dir*49)
		_add("traveler",along*535+across*2.41,a,"walk",along*19.)
		_add("cultivator",along*18+across*7,a,"meditate")
		_add("child",along*16-across*8,a,"kite")
	for s: int in [-1,1]:
		var base := Vector2(118,159)
		match int(_site.city):
			0:
				_add("guard",base+Vector2(4*s,26),PI)
				_add("master",base+Vector2(14*s,12),PI)
				_add("cultivator",base+Vector2(3*s,13),0.,"meditate")
			1:
				_add("angler",base+Vector2(19*s,9.9),0.,"fish")
				for j in 4:
					_add("merchant",base+Vector2(s*(15+14.8*j),15.9),0.,"work")
					_add("tea",base+Vector2(s*(15+14.8*j),-15.8),PI,"serve")
			2:
				_add("guard",base+Vector2(3.6*s,24),PI)
				_add("swordsman",base+Vector2(5*s,8),s*PI*.5,"cast")
				_add("master",base+Vector2(8*s,17),0.)
	if _site.city == 1: _harbour()
	if _site.city == 0: _monastery()

func _harbour() -> void:
	# A shopkeeper beside each display, not directly inside the wares.
	var front := [63,79,96,112,140,156,173,189]
	var jobs := ["merchant","tea","farmer","merchant","traveler","merchant","farmer","angler"]
	for i in front.size():
		var role: String = jobs[i]
		_add(role,Vector2(front[i]+.2,610.3+i%3),PI+.39,_task(role),Vector2.ZERO,"",false,.18)
	# Keep the inner market lane and outer loading lane separate. Leave the
	# spawn at x=126 clear and retain the ends of all four stairways.
	for i in 6:
		_add(WALKERS[i], Vector2(57+i*23,614.54),0.,"walk",Vector2(17,0),"",false,.18)
		_add(WALKERS[5-i],Vector2(59+i*23,616.92),0.,"walk",Vector2(17,0),"",false,.18)
	for x: int in [66,102,150,186]:
		var side := 1. if x in [66,150] else -1.
		_add("angler",Vector2(x-3.74*side,648.91),PI,"fish",Vector2.ZERO,"",false,-3.12)
		_add("farmer",Vector2(x+1.24*side,642.04),side*-.34,"work",Vector2.ZERO,"",false,-3.12)
	_add("musician",Vector2(130.55,620.72),1.48,"flute",Vector2.ZERO,"",false,.18)
	_add("tea",Vector2(121.25,613.11),-2.39,"serve",Vector2.ZERO,"",false,.18)

func _monastery() -> void:
	var shrine: Vector3 = world.realm.SHRINE
	var c := Vector2(shrine.x,shrine.z)
	for s: int in [-1,1]:
		_add("cultivator", c+Vector2(s*4.82,-2.3),s*1.84,"meditate",Vector2.ZERO,"",false,shrine.y)
		_add("master",c+Vector2(15*s,1),PI,"meditate",Vector2.ZERO,"",false,shrine.y+.08)
		_add("swordsman",c+Vector2(68*s,7),s*.21,"meditate",Vector2.ZERO,"",false,shrine.y)
		_add("cultivator",c+Vector2(6*s,14),s*.62,"meditate",Vector2.ZERO,"",false,shrine.y)

func _task(role: String) -> String:
	match role:
		"musician": return "flute"
		"tea": return "serve"
		"child": return "kite"
		"cultivator": return "meditate"
		"farmer","healer","merchant": return "work"
	return "idle"

func _village() -> void:
	var main: String = ["tea","master","farmer","healer","cultivator","merchant"][_site.variant]
	_add(main,Vector2(2.9,47.5),PI*.71,_task(main))
	_add("child",Vector2(-3.1,32),.2,"kite")
	_add("merchant",Vector2(-3.7,17.7),-PI*.5,"work",Vector2.ZERO,"stall")
	_add("musician",Vector2(3,8),PI*.5,"flute")
	_add("healer",Vector2(4,-17),PI*.5,"work",Vector2.ZERO,"stall")
	_add("farmer",Vector2(-9,-3.5),PI,"work")
	_add("tea",Vector2(14,3.2),0.,"serve")
	for i in 4:
		_add(WALKERS[i],Vector2((1 if i%2 else -1)*1.34,-52+25*i),0.,"walk",Vector2(0,23))
		_add(WALKERS[i+2],Vector2(-53+25*i,1.66),0.,"walk",Vector2(22,0))

func _sync() -> void:
	var p: Vector2 = world.at()
	var key: Vector2i = world.atlas.cell(p)
	if key != _site_key:
		for r: Dictionary in _live.values(): _remove(r)
		_site_key = key
		_site = world.atlas.sites[key]
		_routes.clear()
		if _site.city >= 0: _town()
		else: _village()
		_refresh = 0.
	if _refresh > 0. and _last.distance_squared_to(p) < 9.: return
	_refresh = .38
	_last = p
	var local: Vector2 = p - _site.pos
	for r in _routes:
		var d2 := local.distance_squared_to(_where(r))
		if r.person:
			if d2 > 120.*120. and r.id != speaking_id: _remove(r)
		elif d2 < 108.*108.:
			_spawn(r)

func _remove(r: Dictionary) -> void:
	r.person.queue_free()
	r.person = null
	_live.erase(r.id)

func _where(r: Dictionary) -> Vector2:
	if not r.moving: return r.start
	var travel: float = (_time-r.rest+r.phase*3.1)*r.speed/r.way.length()
	return r.start + r.way*pingpong(travel,1.)

func _spawn(r: Dictionary) -> void:
	var actor := Human.new()
	actor.fit(_tailor,r.role,r.variant,r.phase)
	actor.name = "Inhabitant%d" % _live.size()
	var height := .673 if r.role == "child" else (1.+.045*sin(r.phase))
	actor.scale = Vector3.ONE * height
	actor.rotation.y = r.yaw
	add_child(actor)
	r.person = actor
	_live[r.id] = r
	if r.stand != "":
		var cart := MeshInstance3D.new()
		cart.mesh = _tailor.prop(r.stand)
		cart.position = Vector3(0,0,-.84)
		actor.add_child(cart)
	_update(r,0.,true)

func _update(r: Dictionary, dt: float, spawn := false) -> void:
	var actor: Human = r.person
	var talking: bool = r.id == speaking_id
	if talking: r.rest += dt
	var local := _where(r)
	var v: Vector2 = local + _site.pos - world.offset
	var y: float = r.y
	if r.bridge: y = r.y + Bridge.rise(local.y-656.)
	actor.position = Vector3(v.x,y,v.y)
	var to_player: Vector3 = world.walker.position - actor.position
	var d := to_player.length()
	var yaw: float = r.yaw
	var act: String = r.action
	var speed := 0.
	if talking:
		act = "talk"
		if r.stand == "": yaw = atan2(-to_player.x,-to_player.z)
	elif r.moving:
		var u: float = fposmod((_time-r.rest+r.phase*3.1)*r.speed/r.way.length(),2.)
		var forward: Vector2 = r.way if u < 1 else -r.way
		yaw = atan2(-forward.x,-forward.y)
		speed = r.speed
	elif d < 4.7 and r.stand == "" and act == "idle":
		yaw = atan2(-to_player.x,-to_player.z)
	actor.rotation.y = yaw if spawn else lerp_angle(actor.rotation.y,yaw,1.-exp(-9.*dt))
	r.debt += dt
	if spawn or d < 21. or r.debt > (.059 if d < 51. else .119):
		actor.pose(act,speed,r.debt)
		r.debt = 0.

func _process(dt: float) -> void:
	if not world or not world.walker or world.arriving or world.overlay.show_map or world.free_pointer: return
	_time += dt
	_refresh -= dt
	_sync()
	for r: Dictionary in _live.values(): _update(r,dt)
