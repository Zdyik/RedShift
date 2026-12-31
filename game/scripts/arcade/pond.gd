extends "res://scripts/arcade/challenge.gd"
const NAMES:=["Sun bream","Inkfin","Ribbon koi","Glass perch","Crown carp","Twin-tail"]
const SCALES:=[Color("ffb34c"),Color("99a1ed"),Color("ff7364"),Color("a6edee"),Color("daca6f"),Color("f596d9")]
var cast:=0
var hook:=Vector2(800,292)
var fish:=[]
var caught:=-1
var tension:=.27
var progress:=0.
var stress:=0.
var pull:=false
var age:=0.
var attempts:=3
var push:=0.
var tug:=0.
var splash_time:=-2.
var splash_x:=0.
func setup():
	help=["Follow a fish with the mouse or A / D. Click or press F to drop the lure.",
		"A fish must cross the moving hook. You have three casts.",
		"Once it bites, hold F or the mouse to pull. Release to ease the strain.",
		"Keep the needle in mint. Stay in the red too long and the fish escapes.",
		"Catch and release all six species to complete Pip's field notes."]
	for i in 6:
		var dir:float=1. if i%2==0 else -1.
		fish.append({"x":rng.randf_range(330.,1250.),"y":322.+i*55.,"v":dir*(51.+i*11.),"z":.79+i*.045})
	guide()
func guide():
	if caught<0:
		keys="Mouse / A D  Move lure      F / click  Drop"
		goal="Lead the fish a little. The hook takes a moment to sink. You have %d casts left."%attempts
		status="FIELD NOTES   %d / 6    •    CASTS   %d"%[ui.fish.size(),attempts]
	else:
		keys="Hold F / mouse  Reel      Release  Ease tension"
		goal="Keep the needle in mint while the fish pulls. Fill the catch meter before the line breaks."
		status=NAMES[caught].to_upper()+"    •    %02d%%"%int(progress*100.)
func hover(p:Vector2):
	if cast==0 and FIELD.has_point(p):hook.x=clampf(p.x,258.,1342.)
func click(p:Vector2):
	hover(p)
	press(KEY_F)
func press(k:int):
	if confirm(k) and cast==0:
		splash_time=time
		splash_x=hook.x
		cast=1
		remaining=0.
func where(i:int)->Vector2:
	var f:Dictionary=fish[i]
	return Vector2(f.x,f.y+sin(time*1.8+i)*11.)
func tick(dt:float):
	for i in fish.size():
		var f:Dictionary=fish[i]
		f.x+=dt*f.v
		if f.x>1330. or f.x<270.:
			f.v=-f.v
			f.x=clampf(f.x,270.,1330.)
	if cast==0:
		hook.x=clampf(hook.x+axis().x*dt*535.,258.,1342.)
	elif cast==1:
		hook.y+=dt*316.
		for i in fish.size():
			if hook.distance_to(where(i))<36.:
				caught=i
				cast=2
				burst(hook,TEAL)
				ui.s.game.sfx.play("select",-5.)
				say("A bite! Pull now, then ease off before the needle hits red.",1.3)
				break
		if hook.y>652. and cast==1:
			attempts-=1
			if not attempts:end(false,0,"Three empty casts")
			else:
				hook.y=292.
				cast=0
				say("Try dropping just ahead of the next fish.")
		guide()
	elif cast==2:
		age+=dt
		pull=down(KEY_F) or down(KEY_SPACE) or down(-1)
		tug=sin(age*3.3+caught)+.44*sin(age*6.)
		tension=clampf(tension+dt*((.52 if pull else -.41)+tug*(.095+.012*caught)),0.,1.)
		if tension>=.32 and tension<=.77:progress+=dt*(.23-caught*.012)
		var risky:=tension>.92 or tension<.075
		stress=clampf(stress+(dt if risky else -dt*1.5),0.,1.25)
		hook=Vector2(800.+sin(age*3.)*(97.-70.*progress),535.-123.*progress+tug*18.)
		if stress>=1.24 or age>=27.:
			end(false,0,"It got away   /   "+NAMES[caught])
		elif progress>=1.:
			progress=1.
			ui.fish[caught]=ui.fish.get(caught,0)+1
			var size_cm:=rng.randi_range(18,28)+caught*6
			end(true,500+size_cm*12-int(age*6.),NAMES[caught]+"    /    %d cm    /    Released"%size_cm)
		guide()

func swimmer(p:Vector2,i:int,scale:float,dir:float,lit:bool):
	var c:Color=SCALES[i]
	var x:=Vector2.RIGHT*dir*scale
	var y:=Vector2.DOWN*scale
	var tail:=p-x*32.+y*sin(time*7.+i)*6.
	if lit:glow(p,65.*scale,c)
	poly([tail,tail-x*21.-y*15.,tail-x*18.+y*16.,p-x*18.],c.darkened(.21))
	if i==5:poly([tail,tail-x*7.-y*26.,tail+x*10.-y*9.,p-x*18.],c)
	poly([p-x*22.,p-x*13.-y*24.,p+x*18.],c.darkened(.3))
	poly([p-x*35.,p-x*14.-y*13.,p+x*14.-y*13.,p+x*36.,p+x*10.+y*14.,p-x*12.+y*12.],c)
	poly([p-x*32.,p+x*31.+y*2.,p+x*9.+y*14.,p-x*12.+y*11.],Color(PAPER,.42))
	poly([p+x*5.,p-x*15.+y*17.,p-x*8.],c.darkened(.26))
	for j in 3:dot(p+x*(6-j*9)-y*6.,2.3*scale,Color(INK,.4))
	dot(p+x*18.-y*3.,4.3*scale,PAPER)
	dot(p+x*19.-y*3.,2.7*scale,INK)

func waterline(x:float)->float:
	var surface:=263.+sin(x*.021+time)*2.5+sin(x*.047-time*1.68)
	var t:=time-splash_time
	if t<1.15:
		var d:=absf(x-splash_x)-t*166.
		surface+=7.*cos(d*.158)*exp(-d*d*.0017)*(1.-t/1.15)
	return surface

func paint():
	Ui.vgrad(ui,FIELD,Color("298079"),Color("081a2b"))
	for i in 7:
		var x:=390.+i*160.+sin(time*.47+i)*20.
		poly([Vector2(x,205),Vector2(x+27,205),Vector2(x-74,632),Vector2(x-190,632)],Color(TEAL,.056))
	for i in 46:
		var x:=212.+i*26.
		var h:=18.+32.*sin(i*7.)+22.
		poly([Vector2(x-11,679),Vector2(x+sin(time+i)*16.,679-h),Vector2(x+10,679)],Color("0b3540"))
		ring(Vector2(x,653.-fposmod(29.*time+i*91.,383.)),2.+i%4,Color(PAPER,.23),1.)
	var surface:=PackedVector2Array()
	for i in 151:
		var x:=197.+i*8.
		surface.append(Vector2(x,waterline(x)))
	ui.draw_polyline(surface,Color(PAPER,.69),2.,true)
	var dt:=time-splash_time
	if dt<.55:
		for i in 8:
			var speed:=114.+32.*sin(i*4.)
			var rise:=dt*(speed-298.*dt)
			if rise>0.:
				dot(Vector2(splash_x+(i-3.5)*dt*44.,263.-rise),1.5+i%3,Color(PAPER,.72))
	for i in 6:
		if i!=caught:swimmer(where(i),i,fish[i].z,signf(fish[i].v),cast==0 and absf(fish[i].x-hook.x)<52.)
	if caught<0:
		for i in 6:
			var x:=216.+i*198.
			dot(Vector2(x,233),6.,SCALES[i] if ui.fish.has(i) else INK)
			txt(x+16.,239,NAMES[i],16,PAPER if ui.fish.has(i) else Color("bfe4df"))
		var float_y:=waterline(hook.x)
		line(Vector2(hook.x,float_y),hook,accent,2.)
		line(hook,Vector2(hook.x,657),Color(accent,.26),1.5)
		dot(Vector2(hook.x,float_y),7.,CORAL)
		ring(hook,7.,GOLD,3.)
		glow(hook,28.,GOLD)
	else:
		line(Vector2(800,263),hook,CORAL if stress>.45 else PAPER,2.)
		swimmer(hook,caught,1.68,1.,true)
		Ui.soft(ui,Rect2(392,274,816,94),Color("0a2330f1"),12,12,8,9)
		txt(421,312,"TENSION",17,PAPER)
		box(548,294,603,20,Color("86434b"))
		box(548+603*.32,294,603*.45,20,TEAL)
		box(545+603*tension,284,6,40,PAPER)
		txt(421,349,"CATCH",17,PAPER)
		box(548,336,603,9,Color("334655"))
		box(548,336,603*progress,9,GOLD)
		if stress>.22:cue("EASE OFF" if tension>.8 else "REEL IN")
