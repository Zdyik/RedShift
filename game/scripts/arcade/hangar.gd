extends "res://scripts/arcade/challenge.gd"
## Fenn's visor projects training drones into the live hangar, at varying depths.
const Forge=preload("res://scripts/relay_forge.gd")
const Works=preload("res://scripts/relay_works.gd")
var cam:Camera3D
var rig:Node3D
var aim:=Vector2(800,425)
var flying:=false
var timer:=21.
var wave:=0
var waiting:=0.
var hits:=0
var misses:=0
var combo:=0
var total:=0
var bots:=[]
var anim:=0.
func setup():
	real_world=true
	goal="Scan all twelve amber drones. Blue couriers and empty shots cost two seconds."
	keys="F  Start      Mouse / WASD  Aim      Click / F  Scan"
	help=["This is a visor exercise. Scan the amber diamonds, leave the blue circles.",
		"Clear three amber drones to call the next formation.",
		"You have 21 seconds for four formations. Each miss costs two seconds.",
		"Clean streaks and time remaining add to your score."]
	rig=Node3D.new()
	ui.crew.add_child(rig)
	cam=Camera3D.new()
	rig.add_child(cam)
	cam.position=Vector3(-56,-201.5,521)
	cam.look_at(ui.crew.to_global(Vector3(-36,-199,483)),ui.crew.global_basis.y)
	cam.fov=56.
	cam.current=true
	var material:=Works.lit([])
	for i in 6:
		var unit:=Node3D.new()
		rig.add_child(unit)
		for col in [ICE,GOLD]:
			var f:=Forge.new()
			f.paint(Color("122135"),.34,.72)
			f.ball(Vector3.ZERO,Vector3(.48,.37,.32))
			f.paint(Color("cddbe2"),.33,.56)
			for side in [-1.,1.]:
				f.rod(Vector3(.31*side,0,0),Vector3(.86*side,0,0),.08)
				f.ring(Vector3(.89*side,0,0),Vector3.UP,.33,.053,20)
				f.rod(Vector3(.89*side,-.16,0),Vector3(.89*side,.16,0),.11)
			f.paint(col,.24,.3,2.9)
			f.ring(Vector3(0,0,.27),Vector3.BACK,.23,.046,24)
			f.ball(Vector3(0,0,.3),Vector3.ONE*.114)
			for side in [-1.,1.]:
				f.ring(Vector3(.89*side,0,0),Vector3.UP,.252,.023,20)
			f.place(unit,"Amber" if col==GOLD else "Courier",material)
		bots.append({"node":unit,"hot":false,"p":Vector2.ZERO,"done":false})
	_formation()
	_place()

func cleanup():
	if is_instance_valid(cam):ui.s.ch.pl.cam.current=true
	if is_instance_valid(rig):
		rig.hide()
		rig.queue_free()
func _formation():
	wave+=1
	for col in 3:
		var high:=rng.randi_range(0,1)
		for row in 2:
			var b:Dictionary=bots[col+row*3]
			b.done=false
			b.hot=row==high
			b.node.show()
			b.node.get_child(0).visible=not b.hot
			b.node.get_child(1).visible=b.hot
			b.phase=rng.randf_range(0.,TAU)
			b.depth=rng.randf_range(7.,14.)

func _place():
	for i in 6:
		var b:Dictionary=bots[i]
		var a:=anim*(1.+wave*.27)+float(b.phase)
		b.p=Vector2(417.+(i%3)*382.+sin(a)*113.,330.+(i/3)*211.+cos(a*1.21)*56.)
		var z:=float(b.depth)+sin(a*.73)*1.45
		var unit:Node3D=b.node
		unit.global_position=cam.project_position(ui._offset()+b.p*ui._scale(),z)
		unit.global_basis=cam.global_basis*Basis(Vector3.BACK,sin(a)*.33)*Basis(Vector3.RIGHT,-.22)
		unit.scale=Vector3.ONE*(clampf(.047*z,.345,.58)*900.*ui._scale()/maxf(1.,ui.size.y))
	_status()

func _status():
	status="TAGGED   %02d / 12      %04.1f s"%[hits,timer]

func tick(dt:float):
	if flying:
		var dir:=axis().normalized()
		aim=(aim+dir*811.*dt).clamp(Vector2(235,240),Vector2(1365,653))
		anim+=dt
		if waiting>0.:
			waiting=maxf(0.,waiting-dt)
			if waiting==0.:_formation()
		else:
			timer=maxf(0.,timer-dt)
			if timer<=0.:end(false,total,"Time up    /    %d tagged"%hits)
	_place()
func hover(p:Vector2):aim=p
func click(p:Vector2):
	aim=p
	press(KEY_F)
func press(k:int):
	if not confirm(k) or waiting>0.:return
	if not flying:
		flying=true
		return
	for b in bots:
		if b.done or aim.distance_to(b.p)>64.:continue
		if not b.hot:break
		combo+=1
		hits+=1
		_status()
		total+=100+combo*5
		b.done=true
		b.node.hide()
		burst(b.p,GOLD,25)
		ui.s.game.sfx.play("select",-6.)
		say("Clean scan    /    %d in a row"%combo,.72)
		if hits==12:end(true,total+int(timer*27.),"All twelve tagged   /   "+("1 miss" if misses==1 else "%d misses"%misses))
		elif hits%3==0:waiting=.52
		return
	misses+=1
	combo=0
	timer=maxf(0.,timer-2.)
	_status()
	say("Miss    /    −2 seconds. Look for amber diamonds.",1.2)
	if timer<=0.:end(false,total,"Time up    /    %d tagged"%hits)

func paint():
	for b in bots:
		if b.done:continue
		var p:Vector2=b.p
		if b.hot:
			for j in 4:
				var a:=Vector2.from_angle(j*TAU/4.)*63.
				var d:=a.orthogonal()
				for dir in [-1.,1.]:
					line(p+a,p+a*.63+d*.37*dir,INK,6.)
					line(p+a,p+a*.63+d*.37*dir,GOLD,3.)
		else:
			ring(p,51.,INK,4.)
			ring(p,51.,ICE,2.5)
	if not flying:
		box(648,408,304,52,Color("06121def"))
		mid(800,443,"F    /    START SCAN",23,accent)
	elif FIELD.has_point(aim):
		ring(aim,12.,INK,4.)
		ring(aim,12.,PAPER,2.)
		for i in 4:
			var d:=Vector2.from_angle(i*PI*.5)
			line(aim+d*16.,aim+d*27.,PAPER,2.)
