extends Node3D
## One combat state per personal inventory. The on-foot body may change
## between the dock, the ship interior and the outbound story sequence.
const C=preload("res://scripts/cargo_list.gd")
const Visuals=preload("res://scripts/combat_visuals.gd")
const VitalsHUD=preload("res://scripts/combat_panel.gd")
const Patrol=preload("res://scripts/relay_patrol.gd")
var bag
var p:PlayerTP
var visuals:=Visuals.new()
var panel:=VitalsHUD.new()
var patrol:=Patrol.new()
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
var first:=false
var in_sight:=false
var spread:=0.
var shock:=0.
var wounds:=0.
var recovery:=0.
var invulnerable:=0.
var source:=Vector3.ZERO
var combo:=0
var chain:=0.
var swing:=0.
var swung:=false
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
var recoil:=Vector2.ZERO
var guard:=false
var rng:=RandomNumberGenerator.new()

func setup(inventory):
	bag=inventory
	name="Combat"
	process_priority=5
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
	first=false
	_cancel()
	visuals.change_weapon()

func _cancel():
	loading=0.
	queued_press=false
	trigger_held=Input.is_action_pressed("fire")
	burst=0
	swing=0.
	chain=0.
	spread=0.
	in_sight=false
	guard=false
	recoil=Vector2.ZERO
	if is_instance_valid(p):
		p.first_person=0.
		p.optic=0.
		p.recoil_view=Vector2.ZERO
		p.armed=false
		p.actor.weapon_pose=0
		p.actor.guarding=false

func equip(id:int)->String:
	if not bag.stock.has(id):return "Not in pack"
	if bag.enabled.has(id):
		unfit(id)
		return "Stowed "+C.title(id)
	if C.ARMS.has(id):
		if bag.hand>=0:bag.hold(-1)
		holster()
		weapon=id
		bag.fade=0.
		stats=C.ARMS[id]
		cooldown=.19
		visuals.change_weapon()
	else:
		var key:String=C.ARMOR[id][0]
		if slots.has(key):bag.enabled.erase(slots[key])
		slots[key]=id
		_armor()
	bag.enabled[id]=true
	bag.game.sfx.play("equip",-7.,.88)
	return "Equipped "+C.title(id)

func _walk_weapon(step:int):
	var start:=weapon-C.PISTOL if weapon>=0 else (-1 if step>0 else 0)
	for i in range(1,9):
		var id:=C.PISTOL+posmod(start+i*step,8)
		if bag.stock.has(id):
			if id!=weapon:equip(id)
			return

func handle(e:InputEvent)->bool:
	if recovery>0.:return false
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT and weapon>=0:
			queued_press=true
			return false
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_walk_weapon(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
			return true
	if not e is InputEventKey or not e.pressed or e.echo:return false
	if e.keycode>=KEY_1 and e.keycode<=KEY_8:
		var id:int=C.PISTOL+e.keycode-KEY_1
		if id!=weapon:bag.notify(equip(id),.83)
		return true
	match e.keycode:
		KEY_H,KEY_0:holster()
		KEY_V:
			if not gun():return false
			first=not first
		KEY_R:
			if not gun():return false
			reload()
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

func gun()->bool:return weapon>=C.PISTOL and weapon<=C.BURST

func resupply():
	if reserve[weapon]>=stats[2]*5:bag.notify("Reserve full")
	elif bag.stock.has(C.CELL):
		bag.remove(C.CELL)
		reserve[weapon]=mini(stats[2]*5,reserve[weapon]+stats[2]*3)
		bag.notify("Flux cell    /    Ammo reserve replenished")
		if clip[weapon]==0:reload()
	else:bag.notify("Need a flux cell or visit the ship armory")

func reload():
	if not gun() or loading>0. or burst>0 or clip[weapon]==stats[2]:return
	if reserve[weapon]<=0:
		bag.notify("B   Use flux cell    /    Empty reserve")
		return
	loading=stats[4]
	bag.game.sfx.play("reload",-5.,1.22 if weapon==C.PISTOL else .94)

func ray(a:Vector3,b:Vector3,ignore:Array)->Dictionary:
	var exclude:Array[RID]=[]
	exclude.assign(ignore)
	var query:=PhysicsRayQueryParameters3D.create(a,b,1,exclude)
	query.hit_from_inside=true
	return p.get_world_3d().direct_space_state.intersect_ray(query)

func who(hit:Dictionary)->Actor:
	var body=hit.get("collider")
	if body and body.get_parent() is Actor:return body.get_parent()
	return null

func _center(distance:float)->Dictionary:
	var eye:=p.cam.global_position
	var forward:=-p.cam.global_basis.z
	var origin:=p.global_position+p.up_direction*1.39+p.cam.global_basis.x*.159
	var goal:=eye+forward*(distance+eye.distance_to(origin))
	var hit:=ray(eye,goal,[p.get_rid()])
	if hit:goal=hit.position
	var dir:=origin.direction_to(goal)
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

func harm(amount:float,attacker:Vector3):
	if not active or recovery>0. or invulnerable>0.:return
	var facing:=(-p.cam.global_basis.z).dot(p.global_position.direction_to(attacker))
	var damage:=amount*(1.-defense*.01)
	if guard and facing>.38:damage*=.24 if weapon==C.KATANA else .51
	var absorb:=minf(shield,damage)
	shield-=absorb
	tail=maxf(hp,tail)
	hp=maxf(0.,hp-damage+absorb)
	wounds=6.
	source=attacker
	shock=.76
	p.actor.stagger=.105 if absorb<=0. else .04
	bag.game.sfx.play("hurt",-9.)
	if hp<=0.:
		holster()
		p.control=false
		p.actor.down_time=2.8
		p.velocity=Vector3.ZERO
		recovery=2.8
		patrol.clear()

func _damage(a:Actor,n:float,crit:bool):
	if a.incapacitated():return
	var dealt:=n*(1.85 if crit else 1.)
	var absorb:=minf(a.shield,dealt)
	a.shield-=absorb
	a.trailing=maxf(a.trailing,a.health)
	var loss:=minf(a.health,dealt-absorb)
	a.health-=loss
	a.exposed=7.
	a.stagger=.18
	hit_points+=roundi(loss+absorb)
	critical=critical or crit
	hit_time=.33
	if a.health<=0.:
		a.down_time=18.
		a.hit_body.collision_layer=0
		finished=true
	if not tags.has(a):tags.push_front(a)
	if not a.guard_unit:
		patrol.raise_alarm(a)
		if scare_cooldown<=0.:
			scare_cooldown=.9
			var at:Vector3=a.J.chest.global_position
			for witness:Actor in get_tree().get_nodes_in_group("combatants"):
				if witness==a or witness.guard_unit or witness.incapacitated():continue
				if not witness.is_visible_in_tree() or witness.global_position.distance_squared_to(at)>9.*9.:continue
				var h:=ray(at,witness.J.chest.global_position,[a.hit_body.get_rid()])
				if who(h)==witness:witness.duck_time=2.4
	else:patrol.alarm=15.

func _strike():
	hit_points=0
	critical=false
	finished=false
	var eye:=p.global_position+p.up_direction*1.22
	var look:=(-p.cam.global_basis.z).slide(p.up_direction).normalized()
	var reach:float=stats[7]
	var nearest:=INF
	var picked:Actor
	for a:Actor in get_tree().get_nodes_in_group("combatants"):
		if not a.is_visible_in_tree() or a.incapacitated():continue
		var d:Vector3=a.J.chest.global_position-eye
		if d.length()>reach or d.normalized().dot(look)<stats[5]:continue
		var hit:=ray(eye,eye+d,[p.get_rid()])
		if who(hit)!=a:continue
		if weapon==C.KNIFE:
			if d.length_squared()<nearest:
				picked=a
				nearest=d.length_squared()
		else:_damage(a,stats[1],combo==3)
	if picked:
		var behind:=(-picked.global_basis.z).dot(look)>.63
		_damage(picked,stats[1],behind or combo==3)
	if hit_points>0:bag.game.sfx.play("impact",-3.,.94)
	else:
		var wall:=ray(eye,eye+look*reach,[p.get_rid()])
		if wall:visuals.impact(wall,false)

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
	if in_sight:bloom*=.64 if pellets>1 else (.04 if weapon==C.MARKSMAN else .22)
	clip[weapon]-=1
	fired+=1
	hit_points=0
	critical=false
	finished=false
	for j in pellets:
		var ring:=sqrt(rng.randf())*bloom
		var offset:=Vector2.from_angle(rng.randf()*TAU)*ring
		var direction:Vector3=(focus.dir+cam.x*offset.x+cam.y*offset.y).normalized()
		var end:Vector3=base+direction*float(stats[7])
		var hit:=blocked if blocked else ray(base,end,[p.get_rid()])
		var a:=who(hit)
		if hit:
			end=hit.position
			if a and not a.incapacitated():
				var height:float=(end-a.J.neck.global_position).dot(a.global_basis.y)
				var falloff:=1.-.38*smoothstep(.52,1.,base.distance_to(end)/float(stats[7]))
				_damage(a,stats[1]*falloff,height>-.018)
			else:
				var body=hit.collider
				if body and body.is_in_group("city_vehicle"):
					body.hull.strike(13.+float(stats[1])*.29)
			if j<3:visuals.impact(hit,a!=null)
		if j<4:visuals.tracer(base if blocked else origin,end,false)
	visuals.flash()
	var kind:int=weapon-C.PISTOL
	bag.game.sfx.play(["pistol","rifle","energy","shotgun","rail","rifle"][kind],-5. if pellets==1 else -1.,[1.,.96,1.21,1.,.91,1.12][kind])
	var kick:float=stats[6]*(.82 if in_sight else 1.)
	recoil+=Vector2(rng.randf_range(-.44,.44),1.)*deg_to_rad(kick)
	p.pitch=minf(p.pitch+kick*.23,40.)
	spread=minf(1.,spread+.25)
	cooldown=.072 if burst>0 else float(stats[3])

func _attack(dt:float):
	cooldown=maxf(0.,cooldown-dt)
	chain=maxf(0.,chain-dt)
	spread=maxf(0.,spread-dt*1.34)
	var held:=Input.is_action_pressed("fire") and not wait_release
	var press:bool=(queued_press or (held and not trigger_held)) and not wait_release
	trigger_held=held
	queued_press=false
	if not gun():
		if swing<=0. and (held or press) and not guard and cooldown<=0.:
			combo=combo%3+1 if chain>0. else 1
			swing=stats[3]
			cooldown=swing
			chain=swing+.66
			swung=false
			bag.game.sfx.play("blade",-6.,1. if weapon==C.KATANA else 1.48)
		if swing>0.:
			swing=maxf(0.,swing-dt)
			if not swung and swing<stats[3]*.58:
				swung=true
				_strike()
		return
	if loading>0.:
		loading=maxf(0.,loading-dt)
		if loading<=0.:
			var count:=mini(reserve[weapon],stats[2]-clip[weapon])
			clip[weapon]+=count
			reserve[weapon]-=count
		return
	if cooldown<=0. and (burst>0 or press or (held and stats[0]=="AUTO")):
		if clip[weapon]<=0:
			burst=0
			if reserve[weapon]>0:reload()
			elif press:bag.notify("Empty    /    B   Use flux cell")
			return
		if burst>0:burst-=1
		elif weapon==C.BURST:burst=mini(2,clip[weapon]-1)
		_shoot()

func _process(dt:float):
	tick_time+=dt
	scare_cooldown=maxf(0.,scare_cooldown-dt)
	if not is_instance_valid(p) or p!=bag.p:
		p=bag.p
		patrol.clear()
		visuals.rebind()
	if not is_instance_valid(p):
		panel.hide()
		return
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
	if shock<.48:tail=move_toward(tail,hp,85.*dt)
	if wounds<=0.:
		shield=minf(capacity,shield+dt*(21. if bag.enabled.has(C.MESH) else 14.))
		hp=minf(100.,hp+dt*3.)
	hit_time=maxf(0.,hit_time-dt)
	recoil=recoil.lerp(Vector2.ZERO,1.-exp(-11.*dt))
	p.armed=weapon>=0
	in_sight=gun() and Input.is_action_pressed("aim") and loading<=0.
	guard=weapon>=C.KATANA and Input.is_action_pressed("aim") and swing<=0.
	p.zoom_fov=19. if weapon==C.MARKSMAN else 43.
	p.optic=move_toward(p.optic,float(in_sight),dt*6.2)
	p.first_person=move_toward(p.first_person,float(gun() and (in_sight or first)),dt*7.7)
	p.recoil_view=recoil
	focus=_center(float(stats[7]) if gun() else 28.)
	var aimed:=who(ray(focus.from,focus.at,[p.get_rid()]))
	if target!=aimed:
		target=aimed
		watch=0.
	watch-=dt
	if watch<=0.:
		_watch()
		watch=.107
	if weapon>=0 and bag.delay<=0.:_attack(dt)
	p.actor.weapon_pose=1 if gun() else (2 if weapon>=0 else 0)
	p.actor.kick=clampf(recoil.y*41.,0.,1.)
	p.actor.sight_pitch=p.pitch
	p.actor.reload_phase=1.-loading/float(stats[4]) if gun() and loading>0. else 0.
	p.actor.slash=1.-swing/float(stats[3]) if swing>0. else 0.
	p.actor.swing_side=-1. if combo==2 else 1.
	p.actor.guarding=guard
	visuals.update_pose(dt)
	patrol.tick(dt)
