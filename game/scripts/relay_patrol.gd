extends Node3D
## Local response team. Spawn only on a clear, walkable part of this deck.
const Arsenal=preload("res://scripts/arsenal_data.gd")
const Body=preload("res://scripts/arsenal_body.gd")
var c
var alarm:=0.
var call_in:=0.
var squad:=[]
var issued:=0

func clear():
	for unit in squad:
		unit.a.hit_body.collision_layer=0
		unit.a.queue_free()
	squad.clear()
	alarm=0.
	issued=0
	call_in=0.

func raise_alarm(victim:Actor):
	if alarm<=0.:
		call_in=1.18
		issued=0
		c.bag.game.sfx.play("lock",-10.,.75)
	alarm=15.
	victim.exposed=7.

func _floor(pt:Vector3,up:Vector3,skip:Array[RID])->Vector3:
	var h:Dictionary=c.ray(pt+up*.58,pt-up*1.16,skip)
	if not h or h.normal.dot(up)<.89 or not h.collider is StaticBody3D:return Vector3.INF
	return h.position+up*.026

func _dispatch():
	var p:PlayerTP=c.p
	var up:=p.up_direction
	var fwd:=(-p.cam.global_basis.z).slide(up).normalized()
	for turn in [.77,-.79,1.6,-1.68,2.58,-2.4,.04]:
		var dir:=fwd.rotated(up,turn*(1. if issued==0 else -1.))
		for distance in [13.4,8.1,5.1]:
			var pt:=_floor(p.global_position+dir*distance,up,[p.get_rid()])
			if not pt.is_finite():continue
			if c.ray(p.global_position+up*1.4,pt+up*1.32,[p.get_rid()]):continue
			var shape:=CapsuleShape3D.new()
			shape.radius=.39
			shape.height=1.9
			var q:=PhysicsShapeQueryParameters3D.new()
			q.shape=shape
			q.collision_mask=1
			q.transform=Transform3D(p.global_basis,pt+up*.96)
			if not p.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():continue
			var a:=Actor.make("TransitGuard"+str(issued),{"armor":true,"resident":true,"top":Color("2b4352"),"pants":Color("1c2c3a"),"armor_col":Color("3e555f"),"armor_accent":Color("e98243"),"helmet":true})
			add_child(a)
			a.global_position=pt
			a.look_at(p.global_position,up)
			a.add_collider(.298)
			a.guard_unit=true
			a.weapon_pose=1
			var gun:=Kit.mi(a,Arsenal.mesh(c.C.RIFLE),Arsenal.material(c.C.RIFLE))
			gun.layers=int(p.get_meta("lyr",17))
			squad.append({"a":a,"gun":gun,"wind":1.4+issued*.67,"dir":-1. if issued else 1.,"clear":false})
			issued+=1
			return

## Level the rifle from the guard's own shoulder and close both hands on it.
func _shoulder(unit:Dictionary,goal:Vector3):
	var a:Actor=unit.a
	var up:=a.global_basis.y
	var b:=a.global_basis
	var chest:Vector3=a.J.chest.global_position
	var ready:=1. if unit["clear"] and a.stagger<=0. else 0.
	unit["up"]=move_toward(unit.get("up",0.),ready,get_process_delta_time()*3.)
	var k:=smoothstep(0.,1.,float(unit.up))
	var grip:=chest+up*lerpf(-.06,.12,k)+b.x*.125-b.z*(.16-.05*a.kick)
	var low:=(-b.z*.74-b.x*.52-up*.34).normalized()
	var dir:=low.slerp(grip.direction_to(goal),k).normalized()
	var turn:=Basis.looking_at(dir,up)*Basis(Vector3.RIGHT,.06*a.kick)*Basis(Vector3.UP,PI*.5)
	unit.gun.global_transform=Transform3D(turn,grip-turn*Vector3(0.,.113,0.))
	Body.reach(a,"r",unit.gun.global_transform*Arsenal.grasp(Arsenal.RIGHT),(-up+b.z*.35+b.x*.7).normalized())
	Body.reach(a,"l",unit.gun.global_transform*Arsenal.grasp(Arsenal.SPEC[c.C.RIFLE].left),(-up+b.z*.2-b.x*.55).normalized())

func tick(dt:float):
	if alarm<=0.:return
	alarm-=dt
	if alarm<=0.:
		clear()
		return
	var p:PlayerTP=c.p
	var up:=p.up_direction
	call_in-=dt
	if issued<2 and call_in<=0. and alarm>7.:
		_dispatch()
		call_in=2.35
	for unit in squad:
		var a:Actor=unit.a
		if a.incapacitated():
			unit.gun.visible=false
			continue
		var d:=p.global_position-a.global_position
		var dist:=d.length()
		if dist>58. or absf(d.dot(up))>6.:
			a.hide()
			a.hit_body.collision_layer=0
			continue
		if not a.visible:
			a.show()
			a.hit_body.collision_layer=1
		var dir:=d.slide(up).normalized()
		if dir.length_squared()<.95:continue
		a.look_at(a.global_position+dir,up)
		var start:=a.global_position+up*1.38
		var goal:=p.global_position+up*1.22
		var hit:Dictionary=c.ray(start,goal,[a.hit_body.get_rid()])
		unit["clear"]=hit.get("collider")==p
		var step:=dir if dist>10.5 else dir.cross(up)*float(unit.dir)*.48
		if dist<3.6:step=-dir
		if dist<38. and a.stagger<=0.:
			var move:=step*1.54*dt
			var probe:=start+move.normalized()*.56
			var next:=_floor(a.global_position+move,up,[a.hit_body.get_rid()])
			if next.is_finite() and next.distance_to(a.global_position)<.22 and not c.ray(start,probe,[a.hit_body.get_rid()]) and not c.ray(start-up*.97,probe-up*.97,[a.hit_body.get_rid()]):
				a.global_position=next
				a.state="walk"
				a.speed=1.4
			else:
				a.state="idle"
				unit.dir*=-1.
		a.kick=maxf(0.,a.kick-dt*6.)
		_shoulder(unit,goal)
		if not unit["clear"] or a.stagger>0. or dist>31.:
			unit.wind=maxf(unit.wind,.68)
			continue
		unit.wind-=dt
		if unit.wind<=0.:
			unit.wind=1.53+c.rng.randf_range(0.,.53)
			a.kick=1.
			var from:Vector3=unit.gun.global_transform*Vector3(.562,.205,0)
			hit=c.ray(from,goal,[a.hit_body.get_rid()])
			c.fx.hostile(from,hit.get("position",goal))
			c.voice.at_any("rifle",3,from,-3.,.84)
			if hit.get("collider")==p:
				c.harm(16.,start)
				if c.recovery>0.:return
