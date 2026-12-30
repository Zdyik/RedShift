extends Node3D
## One combat state per personal inventory. The on-foot body may change
## between the dock, the ship interior and the outbound story sequence.
const C=preload("res://scripts/cargo_list.gd")
const D=preload("res://scripts/arsenal_data.gd")
const Rig=preload("res://scripts/arsenal_rig.gd")
const Visuals=preload("res://scripts/combat_visuals.gd")
const VitalsHUD=preload("res://scripts/combat_panel.gd")
const Patrol=preload("res://scripts/relay_patrol.gd")
const Blade=preload("res://scripts/arsenal_melee.gd")
const Voice=preload("res://scripts/arsenal_voice.gd")
const Effects=preload("res://scripts/arsenal_fx.gd")
const Fragile=preload("res://scripts/cargo_fragile.gd")
const SHELL:=.235           # seconds to thumb one shell into the tube
const LEAD:=.30
var bag
var p:PlayerTP
var fx:=Effects.new()
var voice:=Voice.new()
var blade:=Blade.new()
var visuals:=Visuals.new()
var panel:=VitalsHUD.new()
var patrol:=Patrol.new()
var state:=Rig.State.new()  # what the weapon in hand is doing, shared by both views
var hp:=100.
var tail:=100.
var shield:=0.
var capacity:=0.
var defense:=0
var slots:={}
var weapon:=-1
var clip:={}
var reserve:={}
var stats:Array=[]
var burst:=0
var cooldown:=0.
var loading:=0.
var span:=1.
var first:=true
var in_sight:=false
var spread:=0.
var shock:=0.
var wounds:=0.
var recovery:=0.
var invulnerable:=0.
var source:=Vector3.ZERO
var hit_time:=0.
var critical:=false
var finished:=false
var hit_points:=0
var tags:Array[Actor]=[]
var watch:=0.
var scare_cooldown:=0.
var target:Actor
var fired:=0
var active:=false
var wait_release:=false
var trigger_held:=false
var queued_press:=false
var focus:={}
var tick_time:=0.
var guard:=false
var rng:=RandomNumberGenerator.new()
# recoil: the pattern climbs while firing and lets go afterwards, the punch is one shot's jolt
var climb:=Vector2.ZERO
var punch:=Vector2.ZERO
var punch_v:=Vector2.ZERO
var streak:=0.
var aim_was:=Vector2.ZERO
var trauma:=0.
# feedback of the current frame
var tally:={}
var pops:=[]
var ward_t:=0.
var kills:=0
var kill_t:=0.
var kill_age:=9.
var feed:=[]
var later:=[]
# special actions
var heat:=0.
var vent:=0.
var ramp:=0.
var beam_t:=0.
var beam_on:=false
var beam_end:=Vector3.INF
var trio:=[]
var arc_path:=[]
var due:=[]
var seated:=true
var last_on_key:={}
var ring:={"open":false,"at":Vector2.ZERO,"pick":-1,"t":0.}

func setup(inventory):
	bag=inventory
	name="Combat"
	process_priority=5
	add_child(voice)
	voice.setup(self)
	add_child(fx)
	fx.setup(self)
	blade.c=self
	add_child(visuals)
	visuals.setup(self)
	var layer:=CanvasLayer.new()
	layer.layer=9
	add_child(layer)
	layer.add_child(panel)
	panel.bind(self)
	add_child(patrol)
	patrol.c=self
	restock(false)

func restock(announce:=true):
	for id in C.ARMS:
		clip[id]=C.ARMS[id][2]
		reserve[id]=clip[id]*5
	loading=0.
	state.reload=-1.
	if announce:bag.notify("Armory    /    All magazines replenished")

func replace_item(id:int)->String:
	if bag.stock.has(id):return "Already carried"
	if not bag.vendor:return "Visit a trade counter"
	if not bag.can_fit(id):return "Pack is full"
	if not bag.sh._pay(C.price(id)):return "Insufficient credits"
	bag.stock[id]=1
	return "Purchased "+C.title(id)

func restore(n:float):
	hp=minf(100.,hp+n)
	tail=maxf(tail,hp)
	bag.game.sfx.play("heal",-9.)

func summary()->String:
	return "HP %03d     DEF %02d%%     SHIELD %02d"%[int(hp),defense,int(capacity)]

func details(id:int)->String:
	if C.ARMOR.has(id):
		var part:Array=C.ARMOR[id]
		return "%s     /     +%d%% DEF     /     +%d SHIELD"%[part[0].to_upper(),part[1],part[2]]
	var spec:Array=C.ARMS[id]
	var count:="14 × 8" if id==C.SHOTGUN else str(spec[1])
	if spec[2]==0:return "%s    /    %s DMG    /    %.1f M    /    %.2f S"%[spec[0],count,spec[7],spec[3]]
	return "%s   /   %s DMG   /   %d + %d RDS   /   %.2f S RELOAD"%[spec[0],count,clip[id],reserve[id],spec[4]]

func _armor():
	var old:=capacity
	capacity=0.
	defense=0
	for id in slots.values():
		capacity+=C.ARMOR[id][2]
		defense+=C.ARMOR[id][1]
	shield=minf(capacity,shield+maxf(0.,capacity-old) if wounds<=0. else shield)
	visuals.suit()

func unfit(id:int):
	if C.ARMS.has(id):
		if weapon==id:holster()
	elif C.ARMOR.has(id):
		var key:String=C.ARMOR[id][0]
		if slots.get(key)==id:
			slots.erase(key)
			bag.enabled.erase(id)
			_armor()

func holster():
	if weapon>=0:bag.enabled.erase(weapon)
	weapon=-1
	stats=[]
	_cancel()
	blade.reset()
	visuals.change_weapon()

func _cancel():
	loading=0.
	state.reload=-1.
	state.charge=0.
	state.look=-1.
	seated=true
	queued_press=false
	trigger_held=Input.is_action_pressed("fire")
	burst=0
	spread=0.
	in_sight=false
	guard=false
	climb=Vector2.ZERO
	punch=Vector2.ZERO
	punch_v=Vector2.ZERO
	trauma=0.
	streak=0.
	ramp=0.
	beam_on=false
	arc_path.clear()
	later.clear()
	ring.open=false
	voice.quiet()
	if blade.busy() or guard:
		var keep:=[blade.gauge,blade.phials,blade.axe,blade.morph]
		blade.reset()
		blade.gauge=keep[0]
		blade.phials=keep[1]
		blade.axe=keep[2]
		blade.morph=keep[3]
	if is_instance_valid(p):
		p.first_person=0.
		p.optic=0.
		p.recoil_view=Vector2.ZERO
		p.shake=Vector3.ZERO
		p.fov_kick=0.
		p.shove=Vector3.ZERO
		p.step_back=0.
		p.armed=false
		p.cam.near=.05
		p.actor.weapon_pose=0
		p.actor.guarding=false
		p.actor.body.rotation.y=0.

func equip(id:int)->String:
	if not bag.stock.has(id):return "Not in pack"
	if bag.enabled.has(id):
		unfit(id)
		return "Stowed "+C.title(id)
	if C.ARMS.has(id):
		if bag.hand>=0:bag.hold(-1)
		var view:=p.first_person if is_instance_valid(p) else 0.
		holster()
		weapon=id
		bag.fade=0.
		stats=C.ARMS[id]
		state=Rig.State.new()
		state.id=id
		state.most=maxi(1,stats[2])
		state.ammo=clip[id]
		state.drawn=0.
		heat=0.
		vent=0.
		wait_release=Input.is_action_pressed("fire")
		last_on_key[C.slot(id)]=id
		cooldown=(.26+.13*float(D.SPEC[id].weight)) if gun() else .16
		if is_instance_valid(p) and gun() and first:p.first_person=view
		visuals.change_weapon()
		voice.say(("draw_heavy" if D.SPEC[id].weight>=1.2 else "draw_light") if gun() else "draw_blade",-6. if gun() else -8.,1. if gun() or id!=C.KNIFE else 1.3)
		blade.p=p
		if not gun():blade.draw_weapon()
	else:
		var key:String=C.ARMOR[id][0]
		if slots.has(key):bag.enabled.erase(slots[key])
		slots[key]=id
		_armor()
		bag.game.sfx.play("equip",-7.,.88)
	bag.enabled[id]=true
	return "Equipped "+C.title(id)

func _walk_weapon(step:int):
	var start:=C.RACK.find(weapon) if weapon>=0 else (-1 if step>0 else 0)
	for i in range(1,C.RACK.size()+1):
		var id:int=C.RACK[posmod(start+i*step,C.RACK.size())]
		if bag.stock.has(id):
			if id!=weapon:equip(id)
			return

## A number key draws the weapon last used on it. Pressing it again swaps to the other one.
func _slot(n:int):
	var list:Array=C.KEYS[n].filter(func(id):return bag.stock.has(id))
	if list.is_empty():
		bag.notify("Empty slot    /    "+str(n+1),.83)
		return
	var id:int=last_on_key.get(n+1,list[0])
	if not list.has(id):id=list[0]
	if id==weapon:id=list[(list.find(weapon)+1)%list.size()]
	if id!=weapon:bag.notify(equip(id),.83)

func handle(e:InputEvent)->bool:
	if recovery>0.:return false
	if ring.open and e is InputEventMouseMotion:
		ring.at=(ring.at+e.relative).limit_length(120.)
		return true
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_MIDDLE:
		if e.pressed:
			ring.open=true
			ring.at=Vector2.ZERO
			ring.pick=-1
			ring.t=0.
		elif ring.open:
			ring.open=false
			if ring.pick>=0 and ring.pick!=weapon and bag.stock.has(ring.pick):bag.notify(equip(ring.pick),.83)
		return true
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT and weapon>=0 and not ring.open:
			queued_press=true
			return false
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_walk_weapon(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
			return true
	if not e is InputEventKey or not e.pressed or e.echo:return false
	if e.keycode>=KEY_1 and e.keycode<=KEY_9:
		_slot(e.keycode-KEY_1)
		return true
	match e.keycode:
		KEY_H,KEY_0:holster()
		KEY_V:
			if not gun():return false
			first=not first
		KEY_R:
			if weapon<0:return false
			if gun():reload()
			elif not guard:blade.technique()
		KEY_Y:
			if not gun() or loading>0. or in_sight:return false
			state.look=0.
			voice.say("cloth",-10.)
		KEY_T:
			if hp>=100.:bag.notify("Health full")
			else:
				for id in [C.TONIC,C.GEL,C.MEAL,C.TIN,C.TEA,C.FRUIT,C.BOTTLE]+range(C.COFFEE,C.NUTS+1):
					if bag.stock.has(id):
						bag.notify(C.title(id)+"    /    "+bag.activate(id))
						return true
				bag.notify("No provisions in pack")
		KEY_B:
			if not gun():return false
			resupply()
		_:return false
	return true

func gun()->bool:return weapon>=0 and D.gun(weapon)

func resupply():
	if reserve[weapon]>=stats[2]*5:bag.notify("Reserve full")
	elif bag.stock.has(C.CELL):
		bag.remove(C.CELL)
		reserve[weapon]=mini(stats[2]*5,reserve[weapon]+stats[2]*3)
		bag.notify("Flux cell    /    Ammo reserve replenished")
		if clip[weapon]==0:reload()
	else:bag.notify("Need a flux cell or visit the ship armory")

# ------------------------------------------------------------------ reloading
func reload():
	if not gun() or loading>0. or burst>0 or clip[weapon]>=stats[2]:return
	if reserve[weapon]<=0:
		bag.notify("B   Use flux cell    /    Empty reserve")
		return
	state.reload=0.
	state.look=-1.
	state.from_empty=clip[weapon]==0
	state.took=0.
	state.charge=0.
	seated=false
	streak=0.
	ramp=0.
	beam_on=false
	if D.SPEC[weapon].style=="shells":
		state.shells=mini(stats[2]-clip[weapon],reserve[weapon])
		span=LEAD+SHELL*state.shells+_shell_tail()
		due=[]
		voice.say("cloth",-9.)
	else:
		state.shells=0
		span=stats[4]
		due=visuals.events()
	loading=span

func _shell_tail()->float:return .52 if state.from_empty else .30

func _load(dt:float,press:bool):
	var before:=span-loading
	loading=maxf(0.,loading-dt)
	var now:=span-loading
	if state.shells>0:
		# One shell at a time. Pulling the trigger closes the action on whatever is in the tube.
		var tail_t:=_shell_tail()
		state.took=maxf(0.,now-LEAD)
		var last:=int(maxf(0.,before-LEAD)/SHELL+.24)
		var count:=mini(state.shells,int(state.took/SHELL+.24))
		if count>last and last<state.shells:
			clip[weapon]+=1
			reserve[weapon]-=1
			state.ammo=clip[weapon]
			voice.say("shell_in",-5.,1.+.035*clip[weapon])
		var end:=LEAD+SHELL*state.shells
		if now<end:state.reload=now/LEAD*.12 if now<LEAD else .12+.68*(now-LEAD)/(SHELL*state.shells)
		else:
			var was:=state.reload
			state.reload=.80+.20*clampf((now-end)/tail_t,0.,1.)
			if state.from_empty:
				if was<.90 and state.reload>=.90:voice.say("pump_back",-4.)
				if was<.945 and state.reload>=.945:voice.say("pump_home",-3.)
		if press and clip[weapon]>0 and now<end-.02 and now>LEAD:
			state.shells=maxi(1,count)
			state.took=SHELL*state.shells
			span=LEAD+SHELL*state.shells+tail_t
			loading=minf(loading,tail_t*(.86 if state.from_empty else .45))
	else:
		state.reload=now/span
		while due and state.reload>=due[0][0]:
			var what:String=due.pop_front()[1]
			voice.say(what,-3. if what!="cloth" else -9.,1.18 if weapon in [C.PISTOL,C.SMG] else (.88 if D.SPEC[weapon].weight>=1.4 else 1.))
			visuals.reload_event(what)
		if not seated and state.reload>=.62:
			seated=true
			var count:=mini(reserve[weapon],stats[2]-clip[weapon])
			clip[weapon]+=count
			reserve[weapon]-=count
			state.ammo=clip[weapon]
			heat=0.
	if loading<=0. or (seated and press and state.reload>.88):
		loading=0.
		state.reload=-1.
		state.shells=0

# ------------------------------------------------------------------ looking
func ray(a:Vector3,b:Vector3,ignore:Array)->Dictionary:
	var exclude:Array[RID]=[]
	exclude.assign(ignore)
	var query:=PhysicsRayQueryParameters3D.create(a,b,Fragile.TRACE_MASK,exclude)
	query.collide_with_areas=true
	query.hit_from_inside=true
	return p.get_world_3d().direct_space_state.intersect_ray(query)

func who(hit:Dictionary)->Actor:
	var body=hit.get("collider")
	if is_instance_valid(body) and body.get_parent() is Actor:return body.get_parent()
	return null

## What a surface is made of, for its sparks, dust and sound.
func surface_of(hit:Dictionary)->String:
	if not hit:return "stone"
	if who(hit)!=null:return "body"
	# A single curved deck has one physics body and many different materials.
	# Resolve the owner of the struck shape before its prop or deck default.
	var target := hit.get("collider") as Node
	if target is CollisionObject3D and hit.get("shape",-1) >= 0:
		var owner_id:int = target.shape_find_owner(hit.shape)
		var part:Object = target.shape_owner_get_owner(owner_id)
		if part and part.has_meta(&"impact_surface"):
			return part.get_meta(&"impact_surface")
	while target:
		if target.has_meta(&"impact_surface"):return target.get_meta(&"impact_surface")
		if target.is_in_group("city_vehicle") or target is Vessel:return "metal"
		if target is RingCity:return "stone"
		if target is Station:return "metal"
		target = target.get_parent()
	# Planet terrain uses the active ground surface when no shape overrides it.
	if p.surface in ["metal","stone","green","sand","snow"]:
		if Vector3(hit.normal).dot(p.up_direction) > .7 or p.surface == "metal": return p.surface
	return "stone"

func _center(distance:float)->Dictionary:
	var eye:=p.cam.global_position
	var forward:=-p.cam.global_basis.z
	var origin:=p.global_position+p.up_direction*1.39+p.cam.global_basis.x*.159
	origin=origin.lerp(eye,smoothstep(.72,1.,p.first_person))
	var goal:=eye+forward*(distance+eye.distance_to(origin))
	var hit:=ray(eye,goal,[p.get_rid()])
	if hit:goal=hit.position
	var dir:=origin.direction_to(goal) if origin.distance_to(goal)>.02 else forward
	if dir.dot(forward)<.06:dir=forward
	return {"from":origin,"dir":dir,"at":origin+dir*distance}

func _watch():
	tags.clear()
	if not active:return
	for a:Actor in get_tree().get_nodes_in_group("combatants"):
		if not a.is_visible_in_tree() or a.is_queued_for_deletion():continue
		var dist:=p.global_position.distance_squared_to(a.global_position)
		if dist>100.*100. or (a!=target and a.exposed<=0. and dist>(19.*19. if weapon>=0 else 5.*5.) and not a.guard_unit):continue
		var at:Vector3=a.J.chest.global_position
		if not p.cam.is_position_in_frustum(at):continue
		var hit:=ray(p.cam.global_position,at,[p.get_rid()])
		if hit and who(hit)!=a:continue
		tags.append(a)
		if tags.size()>=9:break

# ------------------------------------------------------------------ being hurt
func harm(amount:float,attacker:Vector3):
	if not active or recovery>0. or invulnerable>0.:return
	var facing:=(-p.cam.global_basis.z).dot(p.global_position.direction_to(attacker))
	var damage_:=amount*(1.-defense*.01)
	if guard:damage_*=blade.defend(facing)
	if damage_<=0.:return
	var absorb:=minf(shield,damage_)
	shield-=absorb
	tail=maxf(hp,tail)
	hp=maxf(0.,hp-damage_+absorb)
	wounds=6.
	source=attacker
	shock=.76
	shake(.35 if absorb>0. else .6)
	p.actor.stagger=.105 if absorb<=0. else .04
	bag.game.sfx.play("hurt",-9.)
	if absorb>0.:voice.any("ward",3,-9.)
	if hp<=0.:
		holster()
		p.control=false
		p.actor.down_time=2.8
		p.velocity=Vector3.ZERO
		recovery=2.8
		patrol.clear()

# ------------------------------------------------------------------ hurting
func _damage(a:Actor,n:float,crit:bool):damage(a,n,crit)

func damage(a:Actor,n:float,crit:bool,at:=Vector3.INF,dir:=Vector3.ZERO,source_id:=weapon,edge:=Vector3.ZERO):
	if a.incapacitated():return
	var dealt:=n*(1.85 if crit else 1.)
	var absorb:=minf(a.shield,dealt)
	var had:=a.shield
	a.shield-=absorb
	a.trailing=maxf(a.trailing,a.health)
	var loss:=minf(a.health,dealt-absorb)
	a.health-=loss
	a.exposed=7.
	a.stagger=.18
	if not at.is_finite():at=a.J.chest.global_position
	var down:=a.health<=0.
	if not tally.has("hit"):
		hit_points=0
		critical=false
		finished=false
	hit_points+=roundi(loss+absorb)
	critical=critical or crit
	hit_time=.33
	tally["hit"]=true
	if source_id!=C.BEAM:tally["solid"]=true
	if crit:tally["crit"]=true
	if absorb>0. and loss<=0.:tally["ward"]=true
	if had>0. and absorb>0.:
		var broken:=a.shield<=0.
		if broken:tally["broke"]=true
		fx.shield_hit(at,broken)
	_pop(a,roundi(loss+absorb),crit,absorb>loss,down,at,source_id)
	if source_id>=0:
		fx.touch(a,source_id,at,absorb>0.,down,loss>0.)
		var force:=clampf(.18+dealt*.013,.22,1.18)
		if source_id==C.BEAM:force*=.46
		if absorb>=dealt:force*=.65 if had>0. and a.shield<=0. else .28
		a.react_to_hit(at,dir if not dir.is_zero_approx() else p.global_position.direction_to(at),edge,force,crit)
	if down:
		a.down_time=18.
		a.hit_body.collision_layer=0
		finished=true
		tally["down"]=true
		_down(a,crit,source_id)
	if not tags.has(a):tags.push_front(a)
	if not a.guard_unit:
		patrol.raise_alarm(a)
		if scare_cooldown<=0.:
			scare_cooldown=.9
			var from:Vector3=a.J.chest.global_position
			for witness:Actor in get_tree().get_nodes_in_group("combatants"):
				if witness==a or witness.guard_unit or witness.incapacitated():continue
				if not witness.is_visible_in_tree() or witness.global_position.distance_squared_to(from)>9.*9.:continue
				var h:=ray(from,witness.J.chest.global_position,[a.hit_body.get_rid()])
				if who(h)==witness:witness.duck_time=2.4
	else:patrol.alarm=15.

## Count a burst once per target. Keep shield and health totals separate.
func _pop(a:Actor,n:int,crit:bool,ward:bool,down:bool,at:Vector3,source_id:int):
	if n<=0:return
	var automatic:=source_id in [C.SMG,C.LMG,C.RIFLE,C.BURST]
	var burst_pop:Dictionary={}
	for q in pops:
		if q.a!=a or q.id!=source_id or q.down:continue
		if q.t<(.045 if source_id!=C.BEAM else .5) or q.last==tick_time:
			q.n+=n
			q.crit=q.crit or crit
			q.down=down
			q.bump=1.
			q.ward=q.ward and ward
			if source_id==C.BEAM:q.t=minf(q.t,.12)
			return
		if automatic and q.ward==ward and tick_time-q.last<.165:burst_pop=q
	# Keep the shot's random sample even when it joins a previous number.
	var toss:=rng.randf_range(-1.,1.)
	var origin:=at+p.up_direction*.12
	if not burst_pop.is_empty():
		burst_pop.n+=n
		burst_pop.crit=burst_pop.crit or crit
		burst_pop.down=down
		burst_pop.last=tick_time
		burst_pop.at=burst_pop.at.lerp(origin,.36)
		burst_pop.t=minf(burst_pop.t,.18)
		burst_pop.bump=1. if down else .48
		return
	if automatic:toss=-1. if ward else 1.
	pops.append({"a":a,"id":source_id,"n":n,"crit":crit,"ward":ward,"down":down,"at":origin,"t":0.,"last":tick_time,"x":toss,"bump":1.})
	if pops.size()>14:pops.pop_front()

func _down(a:Actor,crit:bool,source_id:int):
	kills=kills+1 if kill_t>0. else 1
	kill_t=5.
	kill_age=0.
	feed.append([panel.name_of(a),source_id,crit,0.])
	if feed.size()>4:feed.pop_front()
	if source_id>=0:fx.finish(source_id,a.J.chest.global_position,a.global_position,p.up_direction)
	if in_sight or not gun():shake(.22)

## One sound for the frame, whatever landed in it.
func _report():
	if tally.is_empty():return
	if tally.has("down"):voice.say("down_%d"%mini(4,kills-1),-3.)
	elif tally.has("crit"):voice.say("crit",-5.,rng.randf_range(.98,1.03))
	if tally.has("broke"):
		voice.say("ward_break",-4.)
		ward_t=.45
	elif tally.has("ward"):voice.any("ward",3,-7.)
	elif not tally.has("down") and not tally.has("crit"):
		if not tally.has("solid"):
			if fired%2==0:voice.say("tick",-15.,.9+.5*ramp)
		else:
			voice.any("body",3,-6.)
			voice.say("tick",-12.)
	tally.clear()

## Shove somebody without fighting whatever is steering them.
func push_back(a:Actor,dir:Vector3,amount:float):
	if not is_instance_valid(a.body):return
	var away:=(a.global_basis.inverse()*dir.slide(p.up_direction).normalized())*amount
	if a.shove and a.shove.is_valid():a.shove.kill()
	var tw:=a.body.create_tween()
	a.shove=tw
	tw.tween_property(a.body,"position",away,.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(a.body,"position",Vector3.ZERO,.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func area(at:Vector3,radius:float,n:float,crit:=false,falloff:=.5,skip:=[],push:=.3,source_id:=weapon):
	var up:=p.up_direction
	for a:Actor in get_tree().get_nodes_in_group("combatants"):
		if skip.has(a) or not a.is_visible_in_tree() or a.incapacitated():continue
		var to:Vector3=a.J.chest.global_position
		var d:=minf(at.distance_to(to),at.distance_to(a.global_position))
		if d>radius:continue
		var h:=ray(at+up*.35,to,[p.get_rid()])
		if h and who(h)==null:continue
		var dir:=(to-at).normalized()
		damage(a,n*(1.-falloff*d/radius),crit,to-dir*.18,dir,source_id)
		push_back(a,dir,push*(1.-.5*d/radius))

func shake(n:float):trauma=minf(1.7,maxf(trauma,0.)+n)

# ------------------------------------------------------------------ discharge
## Everything that happens in the hands when a round leaves, whatever kind of round it is.
func _discharge(i:int):
	clip[weapon]=maxi(0,clip[weapon]-1)
	fired+=1
	state.ammo=clip[weapon]
	state.fired+=1
	state.shot=0.
	state.trigger=1.
	state.look=-1.
	visuals.fire(i)
	voice.shot(weapon,i,-3. if weapon!=C.LMG else -5.)
	var s:Dictionary=D.SPEC[weapon]
	streak+=1.
	var c_:Array=s.climb
	var settled:=.28 if streak>c_[2] else 1.
	var calm:=.72 if in_sight else 1.
	climb+=Vector2(c_[0]*(sin(streak*.71+1.1)*1.15+rng.randf_range(-.45,.45)),c_[1]*settled)*calm
	punch_v+=Vector2(rng.randf_range(-.35,.35),1.)*float(stats[6])*(15. if streak<2. else 9.)*calm
	shake(s.kick[3]*.55*calm)
	spread=minf(1.,spread+(.25 if stats[3]>.09 else .12))
	match s.style:
		"shells":later.append([.30,func():visuals.eject(weapon)])
		"mag","pistol","drum":
			if s.case:
				if weapon==C.MARKSMAN:later.append([.47,func():visuals.eject(weapon)])
				else:visuals.eject(weapon)
	match weapon:
		C.SHOTGUN:
			later.append([.17,func():voice.say("pump_back",-7.)])
			later.append([.38,func():voice.say("pump_home",-6.)])
		C.MARKSMAN:later.append([.18,func():voice.say("bolt",-7.)])
		C.REVOLVER,C.LAUNCHER:later.append([.12,func():voice.say("ratchet",-9.,1. if weapon==C.REVOLVER else .7)])

func _shoot():
	var cam:=p.cam.global_basis
	var base:Vector3=focus.from
	var origin:=visuals.muzzle()
	# A shoulder camera may see around a column. Intersect the physical
	# path from the chest to the muzzle before tracing the sight line.
	var blocked:=ray(base,origin,[p.get_rid()])
	var pellets:=8 if weapon==C.SHOTGUN else 1
	var bloom:float=(stats[5]+spread*.014)*(1.+minf(p.velocity.length(),7.)*.084)
	if bag.enabled.has(C.STABILIZER):bloom*=.8
	if in_sight:bloom*=.64 if pellets>1 else (.04 if weapon in [C.MARKSMAN,C.RAIL] else .22)
	if weapon==C.LMG:bloom*=lerpf(1.7,.7,state.spin)
	var i:int=(2-burst) if weapon==C.BURST else state.fired
	if weapon==C.BURST and burst==2:trio.clear()
	_discharge(i)
	var struck:={}
	for j in pellets:
		var circle:=sqrt(rng.randf())*bloom
		var offset:=Vector2.from_angle(rng.randf()*TAU)*circle
		var direction:Vector3=(focus.dir+cam.x*offset.x+cam.y*offset.y).normalized()
		var end:Vector3=base+direction*float(stats[7])
		var hit:=blocked if blocked else ray(base,end,[p.get_rid()])
		if weapon==C.RAIL:
			_pierce(base,direction,origin,blocked)
			break
		var a:=who(hit)
		if hit:
			end=hit.position
			if a and not a.incapacitated():
				var height:float=(end-a.hit_neck()).dot(a.global_basis.y)
				var falloff:=1.-.38*smoothstep(.52,1.,base.distance_to(end)/float(stats[7]))
				var warded:=a.shield>0.
				damage(a,stats[1]*falloff,height>-.018,end,direction)
				struck[a]=struck.get(a,0)+1
				if height>-.018 and struck[a]==1:fx.crit(weapon,end)
				if j<4:fx.strike(weapon,end,-direction,"shield" if warded else "body",i if pellets==1 else j)
			elif not bag.fragile.impact(hit,direction,weapon):
				var body=hit.collider
				if body and body.is_in_group("city_vehicle"):
					body.hull.strike(13.+float(stats[1])*.29)
				var what:=surface_of(hit)
				fx.strike(weapon,end,hit.normal,what,i if pellets==1 else j)
				if j<2:voice.surface(what,end,-9. if pellets>1 or weapon in [C.LMG,C.SMG] else -6.)
		if j<8:fx.trace(weapon,base if blocked else origin,end,i)
		if weapon==C.BURST:trio.append(a if a and not blocked else null)
	for a in struck:
		if weapon==C.SHOTGUN:push_back(a,focus.dir,.05*struck[a])
		elif weapon in [C.REVOLVER,C.MARKSMAN]:push_back(a,focus.dir,.16)
	if weapon==C.BURST and burst==0 and trio.size()==3 and trio[0]!=null and trio[0]==trio[1] and trio[1]==trio[2]:
		var a:Actor=trio[0]
		if not a.incapacitated():
			var at:Vector3=a.J.chest.global_position-focus.dir*.2
			damage(a,18.,false,at,focus.dir)
			fx.strike(weapon,at,-focus.dir,"body",2,1.5)
			voice.say("crit",-9.,1.33)
	cooldown=.072 if burst>0 else float(stats[3])
	if weapon==C.LMG:cooldown=lerpf(.11,stats[3],clampf((state.spin-.5)*2.,0.,1.))

## The rail slug stops only at the station itself.
func _pierce(base:Vector3,dir:Vector3,origin:Vector3,blocked:Dictionary):
	var skip:=[p.get_rid()]
	var from:=base
	var end:=base+dir*float(stats[7])
	var hit:=blocked
	for k in 8:
		if not blocked:hit=ray(from,base+dir*float(stats[7]),skip)
		if not hit:break
		end=hit.position
		var a:=who(hit)
		if a==null or blocked:
			if bag.fragile.impact(hit,dir):break
			fx.strike(weapon,end,hit.normal,surface_of(hit),0,1.2)
			voice.surface(surface_of(hit),end,-3.)
			if hit.collider and hit.collider.is_in_group("city_vehicle"):hit.collider.hull.strike(70.)
			break
		if not a.incapacitated():
			damage(a,stats[1],(end-a.hit_neck()).dot(a.global_basis.y)>-.018,end,dir)
			fx.strike(weapon,end,-dir,"body",0,.8)
			push_back(a,dir,.45)
		skip.append(a.hit_body.get_rid())
		from=end
		end=base+dir*float(stats[7])
	fx.trace(weapon,origin if not blocked else base,end,0)

func _arc():
	var base:Vector3=focus.from
	var reach:float=stats[7]
	var hit:=ray(base,base+focus.dir*reach,[p.get_rid()])
	var a:=who(hit)
	var shattered:bool=hit and bag.fragile.impact(hit,focus.dir)
	if a and a.incapacitated():a=null
	if a==null and not shattered:
		# Lightning is not picky: anyone close to the line will do.
		var best:=.992
		for n:Actor in get_tree().get_nodes_in_group("combatants"):
			if not n.is_visible_in_tree() or n.incapacitated():continue
			var d:Vector3=n.J.chest.global_position-base
			if d.length()>reach or d.normalized().dot(focus.dir)<best:continue
			if who(ray(base,n.J.chest.global_position,[p.get_rid()]))!=n:continue
			best=d.normalized().dot(focus.dir)
			a=n
	_discharge(state.fired)
	var pts:=[visuals.muzzle()]
	if a==null:
		pts.append(hit.get("position",base+focus.dir*reach*.55))
		if hit and not shattered:
			fx.strike(weapon,hit.position,hit.normal,surface_of(hit),0)
			voice.at_any("zap",2,hit.position,-6.)
	else:
		var seen:=[]
		var power:float=stats[1]
		while a and seen.size()<4:
			seen.append(a)
			var at:Vector3=a.J.chest.global_position
			var prev:Vector3=pts[-1]
			pts.append(at)
			damage(a,power,false,at,prev.direction_to(at))
			fx.strike(weapon,at,at.direction_to(prev),"body",0)
			push_back(a,prev.direction_to(at),.10)
			voice.at_any("zap",2,at,-5.,1.+.12*seen.size())
			power*=.78
			a=null
			var near:=6.5
			for n:Actor in get_tree().get_nodes_in_group("combatants"):
				if seen.has(n) or not n.is_visible_in_tree() or n.incapacitated():continue
				var to:Vector3=n.J.chest.global_position
				if to.distance_to(at)>=near:continue
				var skip:=[p.get_rid()]
				for q in seen:if q.hit_body:skip.append(q.hit_body.get_rid())
				var h:=ray(at,to,skip)
				if h and who(h)!=n:continue
				near=to.distance_to(at)
				a=n
	fx.bolt(weapon,pts)
	cooldown=stats[3]

func _lob_speed()->Vector3:return focus.dir*31.+p.up_direction*1.9

func _lob():
	var at:=visuals.muzzle()
	var blocked:=ray(focus.from,at,[p.get_rid()])
	_discharge(state.fired)
	var id:=weapon
	if blocked:_burst_at(id,blocked.position,blocked.normal,blocked)
	else:fx.lob(id,at,_lob_speed(),func(pos,n,hit):_burst_at(id,pos,n,hit))
	cooldown=stats[3]

func _burst_at(id:int,at:Vector3,n:Vector3,hit:Dictionary):
	if not is_instance_valid(p):return
	var radius:=3.4
	bag.fragile.blast(at,n,hit,radius)
	fx.boom(id,at,n,radius,surface_of(hit) if hit else "metal")
	voice.at("boom_%d"%(rng.randi()%2),at,3.)
	var d:=p.global_position.distance_to(at)
	shake(clampf(1.5-d*.07,.15,1.3))
	if hit and is_instance_valid(hit.collider) and hit.collider.is_in_group("city_vehicle"):hit.collider.hull.strike(60.)
	var was:=weapon
	area(at+n*.25,radius,C.ARMS[id][1],false,.62,[],.55,id)
	if d<radius and was==weapon:harm(26.*(1.-d/radius)+4.,at)

## The Helion does not fire rounds, it draws a line and leans on it.
func _beam(dt:float,held:bool):
	vent=maxf(0.,vent-dt)
	var on:bool=held and vent<=0. and clip[weapon]>0 and cooldown<=0.
	if on and not beam_on:
		voice.say("beam_loop",-60.)
		state.look=-1.
	beam_on=on
	state.open=move_toward(state.open,1. if vent>0. else heat*.35,dt*5.)
	state.heat=heat
	if not on:
		ramp=move_toward(ramp,0.,dt*3.)
		heat=maxf(0.,heat-dt*(.42 if vent<=0. else .75))
		state.charge=ramp
		voice.hum("beam_loop",0.)
		if held and clip[weapon]<=0 and loading<=0.:reload()
		return
	var base:Vector3=focus.from
	var end:Vector3=base+focus.dir*float(stats[7])
	var hit:=ray(base,end,[p.get_rid()])
	var a:=who(hit)
	if hit:end=hit.position
	ramp=move_toward(ramp,1. if a and not a.incapacitated() else .22,dt*(.62 if a else 1.6))
	state.charge=ramp
	state.shot=.04
	state.trigger=1.
	voice.hum("beam_loop",.72+.2*ramp,.86+.42*ramp)
	beam_end=end
	heat=minf(1.,heat+dt*.25)
	beam_t+=dt
	while beam_t>=float(stats[3]):
		beam_t-=float(stats[3])
		if clip[weapon]<=0:break
		clip[weapon]-=1
		fired+=1
		state.fired+=1
		state.ammo=clip[weapon]
		visuals.fire(state.fired)
		if state.fired%5==0:shake(.10+.10*ramp)
		if a and not a.incapacitated():
			var height:float=(end-a.hit_neck()).dot(a.global_basis.y)
			damage(a,stats[1]*(1.+1.5*ramp),height>-.018,end,focus.dir)
			fx.strike(weapon,end,-focus.dir,"body",state.fired,.8+ramp)
		elif hit and not bag.fragile.impact(hit,focus.dir):
			fx.strike(weapon,end,hit.normal,surface_of(hit),state.fired,.7+ramp*.5)
			if state.fired%7==0:voice.surface(surface_of(hit),end,-16.)
	if heat>=1.:
		vent=1.5
		voice.say("vent",-3.)
		visuals.vent()

func _attack(dt:float):
	cooldown=maxf(0.,cooldown-dt)
	spread=maxf(0.,spread-dt*1.34)
	var held:bool=Input.is_action_pressed("fire") and not wait_release and not ring.open
	var press:bool=(queued_press or (held and not trigger_held)) and not wait_release
	trigger_held=held
	queued_press=false
	if not gun():
		blade.tick(dt,held,press,guard)
		return
	state.trigger=move_toward(state.trigger,1. if held and loading<=0. else 0.,dt*9.)
	if weapon==C.LMG:
		var want:bool=(held or in_sight) and loading<=0.
		state.spin=move_toward(state.spin,1. if want else 0.,dt/(.55 if want else 1.1))
		state.angle=fmod(state.angle+state.spin*dt*44.,TAU)
		voice.hum("spin_loop",state.spin*.55,.45+.75*state.spin)
	elif weapon in [C.ARC,C.BURST]:
		state.angle=fmod(state.angle+dt*(2.2+16.*exp(-state.shot*3.)) if weapon==C.ARC else 0.,TAU)
	if loading>0.:
		_load(dt,press)
		if weapon==C.BEAM:_beam(dt,false)
		return
	match weapon:
		C.BEAM:
			_beam(dt,held)
			return
		C.RAIL:
			_rail(dt,held,press)
			return
	if cooldown<=0. and (burst>0 or press or (held and stats[0] in ["AUTO","ROTARY","CHAIN"])):
		if clip[weapon]<=0:
			burst=0
			_dry(press)
			return
		if weapon==C.LMG and state.spin<.5:return
		if burst>0:burst-=1
		elif weapon==C.BURST:burst=mini(2,clip[weapon]-1)
		match weapon:
			C.ARC:_arc()
			C.LAUNCHER:_lob()
			_:_shoot()

func _dry(press:bool):
	if press:voice.say("dry",-5.)
	if reserve[weapon]>0:reload()
	elif press:bag.notify("Empty    /    B   Use flux cell")

func _rail(dt:float,held:bool,press:bool):
	if clip[weapon]<=0:
		if held or press:_dry(press)
		return
	if held and cooldown<=0.:
		if state.charge<=0.:voice.say("rail_up",-4.)
		state.charge=minf(1.,state.charge+dt/.62)
		state.look=-1.
		voice.hum("charge_loop",.35*state.charge,.7+.9*state.charge)
		if state.charge>=1.:
			state.charge=0.
			voice.hum("charge_loop",0.)
			_shoot()
			shake(.6)
			wait_release=true
	elif state.charge>0.:
		if state.charge>.25:voice.say("spin_down",-10.,1.4)
		state.charge=0.
		voice.hum("charge_loop",0.)

# ------------------------------------------------------------------ the view
func _recoil(dt:float):
	# Pulling the mouse against the climb pays the climb back instead of dragging the aim under the target.
	var now:=Vector2(p.yaw,p.pitch)
	var moved:=Vector2(wrapf(now.x-aim_was.x,-180.,180.),now.y-aim_was.y)
	if moved.y<0. and climb.y>0.:
		var back:=minf(-moved.y,climb.y)*.85
		climb.y-=back
		p.pitch+=back
	if moved.x*climb.x<0.:
		var back:=minf(absf(moved.x),absf(climb.x))*.6
		climb.x-=signf(climb.x)*back
		p.yaw-=signf(moved.x)*back
	aim_was=Vector2(p.yaw,p.pitch)
	if state.shot>maxf(.11,(float(stats[3]) if gun() else 0.)*1.35):
		climb=climb.lerp(Vector2.ZERO,1.-exp(-6.5*dt))
		streak=maxf(0.,streak-dt*22.)
	var n:=maxi(1,ceili(dt/.006))
	for i in n:
		punch_v+=(-punch*430.-punch_v*30.)*dt/n
		punch+=punch_v*dt/n
	var total:=climb+punch
	p.recoil_view=Vector2(deg_to_rad(-total.x),deg_to_rad(total.y))
	trauma=maxf(0.,trauma-dt*(2.4+trauma*1.6))
	var q:=trauma*trauma
	var t:=tick_time*31.
	p.shake=Vector3(sin(t)*.8+sin(t*1.7+1.)*.5,sin(t*1.13+2.)*.8+sin(t*2.1)*.4,sin(t*.83+4.)*1.5)*deg_to_rad(q*.75)
	p.fov_kick=trauma*(2.4 if gun() else 3.4)

## The inventory outlives the walk camera. Keep the first-person rig and
## its muzzle and smoke pools together until the outbound bridge has a player.
func leave_player():
	active=false
	wait_release=true
	_cancel()
	visuals.suspend()
	visuals.view.attach(null)
	visuals.body.attach(null)
	patrol.clear()
	fx.clear()
	p=null
	blade.p=null
	panel.hide()

func _process(dt:float):
	tick_time+=dt
	scare_cooldown=maxf(0.,scare_cooldown-dt)
	if not is_instance_valid(bag.p) or bag.p.is_queued_for_deletion():
		panel.hide()
		return
	if not is_instance_valid(p) or p!=bag.p:
		p=bag.p
		blade.p=p
		patrol.clear()
		fx.clear()
		visuals.rebind()
	if recovery>0.:
		recovery=maxf(0.,recovery-dt)
		if recovery<=0.:
			hp=100.
			tail=100.
			shield=capacity
			invulnerable=4.
			wounds=0.
			p.control=true
			p.actor.down_time=0.
			bag.notify("Emergency recovery    /    4 s safety window")
	active=bag.awake() and not bag.game.ui_mouse and p.cam.current and bag.menu==null
	if active and bag.sh.residents and (bag.sh.residents.racing() or not bag.sh.cy.districts.active.is_empty()):active=false
	panel.visible=(active or recovery>0.) and bag.game.hud.visible
	panel.queue_redraw()
	if not active:
		wait_release=true
		queued_press=false
		trigger_held=false
		_cancel()
		visuals.suspend()
		if p.passenger:patrol.clear()
		return
	if not Input.is_action_pressed("fire"):wait_release=false
	invulnerable=maxf(0.,invulnerable-dt)
	shock=maxf(0.,shock-dt)
	wounds=maxf(0.,wounds-dt)
	ward_t=maxf(0.,ward_t-dt)
	kill_t=maxf(0.,kill_t-dt)
	kill_age+=dt
	if shock<.48:tail=move_toward(tail,hp,85.*dt)
	if wounds<=0.:
		shield=minf(capacity,shield+dt*(21. if bag.enabled.has(C.MESH) else 14.))
		hp=minf(100.,hp+dt*3.)
	hit_time=maxf(0.,hit_time-dt)
	for i in range(pops.size()-1,-1,-1):
		pops[i].t+=dt
		pops[i].bump=maxf(0.,pops[i].bump-dt*7.)
		if pops[i].t>.95:pops.remove_at(i)
	for i in range(feed.size()-1,-1,-1):
		feed[i][3]+=dt
		if feed[i][3]>4.5:feed.remove_at(i)
	for i in range(later.size()-1,-1,-1):
		later[i][0]-=dt
		if later[i][0]<=0.:
			var job:Array=later[i]
			later.remove_at(i)
			job[1].call()
	state.shot+=dt
	state.drawn+=dt
	if state.look>=0.:
		state.look+=dt/3.6
		if state.look>=1.:state.look=-1.
	p.armed=weapon>=0
	var aim:bool=Input.is_action_pressed("aim") and not ring.open
	in_sight=gun() and aim and loading<=0. and state.drawn>.12
	if in_sight:state.look=-1.
	guard=C.melee(weapon) and aim and not blade.busy() and not blade.axe
	if C.melee(weapon) and aim and blade.axe and not blade.busy():blade.technique()
	p.zoom_fov=D.SPEC[weapon].zoom if gun() else 58.
	p.optic=move_toward(p.optic,float(in_sight),dt*(6.4-1.6*(float(D.SPEC[weapon].weight)-1.) if gun() else 6.2))
	p.first_person=move_toward(p.first_person,float(gun() and (in_sight or first)),dt*7.7)
	p.step_back=lerpf(p.step_back,.45 if C.melee(weapon) else 0.,1.-exp(-dt*4.))
	p.cam.near=.02 if p.first_person>.5 and gun() else .05
	if visuals.close():visuals.view.prepare(state,p.optic,in_sight)
	_recoil(dt)
	focus=_center(float(stats[7]) if gun() else 28.)
	var aimed:=who(ray(focus.from,focus.at,[p.get_rid()]))
	if target!=aimed:
		target=aimed
		watch=0.
	watch-=dt
	if watch<=0.:
		_watch()
		watch=.107
	if ring.open:_ring(dt)
	beam_end=Vector3.INF
	if weapon>=0 and bag.delay<=0.:_attack(dt)
	if weapon<0:trauma=minf(trauma,.4)
	_preview()
	p.actor.weapon_pose=1 if gun() else (2 if weapon>=0 else 0)
	p.actor.kick=exp(-state.shot*12.) if gun() else 0.
	p.actor.sight_pitch=p.pitch
	p.actor.reload_phase=maxf(0.,state.reload)
	p.actor.slash=0.
	p.actor.guarding=guard
	visuals.update_pose(dt)
	if beam_end.is_finite():fx.ray(C.BEAM,visuals.muzzle(),beam_end,ramp)
	patrol.tick(dt)
	_report()

func _ring(dt:float):
	ring.t=minf(1.,ring.t+dt*7.)
	if ring.at.length()>26.:
		var n:=C.RACK.size()
		ring.pick=C.RACK[posmod(roundi((ring.at.angle()+PI*.5)/TAU*n),n)]

## Where a lobbed charge would come down.
func _preview():
	arc_path.clear()
	if weapon!=C.LAUNCHER or not in_sight or loading>0.:return
	var at:=visuals.muzzle()
	var v:=_lob_speed()
	var step:=.045
	for i in 56:
		v-=p.up_direction*9.8*step
		var next:=at+v*step
		var h:=ray(at,next,[p.get_rid()])
		arc_path.append(h.position if h else next)
		if h:break
		at=next
