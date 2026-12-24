extends "res://scripts/arcade/challenge.gd"
const HOME:=Vector2(800,442)
const LEFT:=288.
const RIGHT:=1312.
const TOP:=232.
const BOTTOM:=652.
const GOAL:=102.
const R:=16.
const BAT:=34.
var mallet:=[Vector2(465,442),Vector2(1135,442)]
var target:=Vector2(465,442)
var puck:=HOME
var v:=Vector2.ZERO
var score:=[0,0]
var serving:=true
var pause:=0.
var cooldown:=0.
var boost:=0.
var trail:=[]
var aim_delay:=0.
var rival_target:=Vector2(1150,442)
var stall:=0.
var pinned:=0.
var last_contact:=HOME
var release:=[0.,0.]

func setup():
	keys="Mouse / WASD  Move mint paddle      F / click  Serve or power shot"
	goal="First to three. Defend the mint goal on the left. Bank a shot past Cass on the right."
	help=["Score three times through the opening on the right. Protect your own goal.",
		"Use the mouse or WASD to move the mint paddle in the left half.",
		"Serve with F or click. Strike slightly off-centre to change the angle.",
		"Press F just before contact for a power shot. The ring shows the cooldown."]
	reset(0.)

func reset(wait:float):
	mallet=[Vector2(465,442),Vector2(1135,442)]
	target=mallet[0]
	rival_target=mallet[1]
	puck=Vector2(653,442)
	v=Vector2.ZERO
	serving=true
	pause=wait
	cooldown=0.
	boost=0.
	stall=0.
	pinned=0.
	last_contact=puck
	release=[0.,0.]
	trail.clear()
	status="YOU    %d       /       CASS    %d"%score
func hover(p:Vector2):
	if FIELD.has_point(p):target=p.clamp(Vector2(LEFT+BAT,TOP+BAT),Vector2(800.-BAT,BOTTOM-BAT))
func click(p:Vector2):
	hover(p)
	press(KEY_F)
func press(k:int):
	if pause>0. or not confirm(k):return
	if serving:
		serving=false
		v=Vector2(-338.,rng.randf_range(-128.,128.))
	elif cooldown<=0.:
		boost=.38
		cooldown=1.85
		burst(mallet[0],TEAL,9)

func _goal(i:int):
	score[i]+=1
	reset(1.15)
	if score[i]==3:end(i==0,score[0]*400-score[1]*100,"%d   –   %d      /      %s"%[score[0],score[1],"Your table" if i==0 else "Cass wins"])
	else:
		say(["Cass    /    Fast hands, Captain. I barely saw that.","Cass    /    Left your near post open!"][i],1.85)
		burst(Vector2(RIGHT if i==0 else LEFT,442),TEAL if i==0 else CORAL,26)

func tick(dt:float):
	if pause>0.:
		pause=maxf(0.,pause-dt)
		return
	var dir:=axis().normalized()
	if dir!=Vector2.ZERO:hover(mallet[0]+dir*dt*623.)
	var steps:=ceili(dt*180.)
	for step in steps:
		_physics(dt/steps)
		if pause>0.:return
	trail.push_front(puck)
	if trail.size()>13:trail.pop_back()

func _physics(dt:float):
	cooldown=maxf(0.,cooldown-dt)
	boost=maxf(0.,boost-dt)
	aim_delay-=dt
	if aim_delay<=0.:
		aim_delay=.123
		var hunt:=puck.x>826. and v.x<140.
		var y:=puck.y+v.y*.08+sin(time*4.6)*24.
		rival_target=Vector2(clampf(puck.x+19.,847.,1264.) if hunt else 1170.,clampf(y,TOP+BAT,BOTTOM-BAT))
	for i in 2:
		var old:Vector2=mallet[i]
		var to:Vector2=target if i==0 else rival_target
		var speed_limit:=853. if i==0 else 362.
		if release[i]>0.:
			release[i]-=dt
			to=Vector2(old.x,442.)
			speed_limit=883.
		mallet[i]=old.move_toward(to,speed_limit*dt)
		if serving:continue
		var d:Vector2=puck-mallet[i]
		if d.length()>=R+BAT:continue
		var n:=d.normalized() if d.length()>.01 else Vector2.RIGHT
		var speed:Vector2=(mallet[i]-old)/dt
		var hit:=(speed-v).dot(n)
		puck=mallet[i]+n*(R+BAT+.1)
		if hit<=0.:continue
		v+=n*(hit*1.73)
		if v.dot(n)<255.:v+=n*(255.-v.dot(n))
		if i==0 and boost>0.:
			v=(n+Vector2.RIGHT*.32).normalized()*1140.
			boost=0.
		v=v.limit_length(1140. if i==0 else 785.)
		burst(puck,TEAL if i==0 else CORAL,7)
		ui.s.game.sfx.play("blip",-14.)
	if serving:return
	puck+=v*dt
	v*=exp(-.12*dt)
	if puck.y<TOP+R or puck.y>BOTTOM-R:
		puck.y=clampf(puck.y,TOP+R,BOTTOM-R)
		v.y=absf(v.y) if puck.y<TOP+R+1. else -absf(v.y)
	if puck.x<LEFT+R or puck.x>RIGHT-R:
		if absf(puck.y-442.)<GOAL-R:
			_goal(1 if puck.x<LEFT+R else 0)
			return
		puck.x=clampf(puck.x,LEFT+R,RIGHT-R)
		v.x=absf(v.x) if puck.x<800. else -absf(v.x)
	# Pinning the puck against a cushion produces high contact velocities
	# but no displacement. Lift paddle pressure, then roll it along the rail.
	if puck.distance_squared_to(last_contact)>16.*16.:
		last_contact=puck
		pinned=0.
	else:pinned+=dt
	if pinned>.22 and absf(puck.y-442.)>GOAL:
		var side:=0 if puck.x<800. else 1
		release[side]=.28
		v=Vector2(446. if side==0 else -446.,22. if puck.y<442. else -22.)
		pinned=0.
		burst(puck,GOLD,10)
	stall=stall+dt if absf(v.x)<60. else 0.
	if stall>1.7:
		v=Vector2(273. if puck.x<800. else -273.,rng.randf_range(-124.,124.))
		stall=0.

func paint():
	Ui.hgrad(ui,FIELD,Color("0c303e"),Color("361e34"))
	for i in 33:
		for j in 13:dot(Vector2(304+i*31,256+j*31),1.35,Color(PAPER,.18))
	for y in [TOP,BOTTOM]:
		line(Vector2(LEFT,y),Vector2(RIGHT,y),Color(PAPER,.53),3.)
	for j in 14:line(Vector2(800,TOP+30*j),Vector2(800,TOP+30*j+16),Color(PAPER,.33),2.)
	ring(HOME,92.,Color(PAPER,.3))
	ring(HOME,71.,Color(PAPER,.18))
	for i in 2:
		var x:=LEFT if i==0 else RIGHT
		var c:=TEAL if i==0 else CORAL
		var center:=Vector2(x,442)
		var a:float=0. if i==0 else PI
		ui.draw_arc(center,157.,a-PI*.5,a+PI*.5,50,Color(c,.45),2.,true)
		for side in [-1.,1.]:
			line(center+Vector2(0,side*GOAL),center+Vector2(0,side*210),c,7.)
			dot(center+Vector2(0,side*GOAL),8.,PAPER)
		for j in 3:
			var p:=Vector2(x+(-57 if i==0 else 57),388+j*54)
			ring(p,13.,c)
			if j<score[i]:dot(p,10.,c)
		var m:Vector2=mallet[i]
		glow(m,73.,c)
		dot(m,BAT,c)
		dot(m,BAT-6.,INK)
		dot(m,18.,c.darkened(.32))
		ring(m,18.,c)
		if i==0:ui.draw_arc(m,42.,-PI*.5,TAU*(1.-cooldown/1.85)-PI*.5,50,GOLD if boost>0. else PAPER,3.,true)
	for j in trail.size():dot(trail[j],R*(1.-j/14.),Color(GOLD,.13))
	glow(puck,48.,GOLD)
	dot(puck,R,GOLD)
	dot(puck,10.,PAPER)
	if serving:cue("F    /    SERVE" if pause<=0. else "GOAL")
