extends "res://scripts/arcade/challenge.gd"
var pos:=Vector2(342,351)
var v:=Vector2(68,0)
var gate:=Vector2(788,362)
var pad:=Vector2(1210,620)
var hills:=PackedVector2Array()
var fuel:=100.
var running:=false
var scanned:=false
var jets:=false
var brake:=false
var gravity:=79.
var age:=0.
func setup():
	keys="F  Launch     W  Thrust     A / D  Strafe     S  Brake sideways"
	goal="Collect the beacon and land on the mint pad. Get both speed readouts into the green."
	help=["Launch with F. Your craft drifts even when the engines are off.",
		"Tap W against gravity. A and D add lateral speed. Hold S to cancel drift.",
		"Fly through the amber ring. Set down with both feet inside the pad.",
		"Touch down below 85 vertical and 75 sideways. Jets share one fuel tank."]
	gate.y=rng.randf_range(335.,415.)
	pad.x=rng.randf_range(1100.,1240.)
	gravity=rng.randf_range(70.,91.)
	for i in 63:
		var x:=180.+i*20.
		var y:=rng.randf_range(543.,593.)+22.*sin(i*.4)
		if absf(x-pad.x)<144.:y=628.
		hills.append(Vector2(x,y))
	_display()
func _display():
	status="FUEL    %03d%%       G   %.2f"%[ceili(fuel),gravity/80.]
func press(k:int):
	if confirm(k):running=true
func click(_p:Vector2):running=true
func tick(dt:float):
	if not running:return
	var count:=ceili(dt*120.)
	for i in count:
		_step(dt/count)
		if ui.result:return
	_display()
func _step(dt:float):
	age+=dt
	var lateral:=axis().x
	jets=(down(KEY_W) or down(KEY_UP) or down(-1)) and fuel>0.
	brake=(down(KEY_S) or down(KEY_DOWN)) and fuel>0.
	v.y+=gravity*dt
	if jets:v.y-=237.*dt
	if brake:v.x=move_toward(v.x,0.,222.*dt)
	elif fuel>0.:v.x=clampf(v.x+lateral*142.*dt,-240.,240.)
	fuel=maxf(0.,fuel-(float(jets)*8.2+absf(lateral)*2.5+float(brake)*2.8)*dt)
	pos+=v*dt
	if pos.x<207. or pos.x>1393. or pos.y<226.:
		end(false,0,"Outside the flight corridor")
		return
	if not scanned and pos.distance_to(gate)<88.:
		scanned=true
		burst(gate,GOLD,28)
		say("Beacon logged. Brake early for the pad.")
		ui.s.game.sfx.play("select")
	var at:=absf(pos.x-pad.x)
	var index:=clampi(int((pos.x-180.)/20.),0,61)
	var ground:=lerpf(hills[index].y,hills[index+1].y,(pos.x-hills[index].x)/20.)
	if pos.y+23.<(pad.y if at<132. else ground):return
	var speed_ok:=absf(v.x)<=75. and absf(v.y)<=85.
	var success:=at<=84. and scanned and speed_ok
	var message:="Touchdown    /    %.1f s    /    %d%% fuel"%[age,int(fuel)]
	if at>84.:message="Missed the landing pad"
	elif not scanned:message="Missed the survey beacon"
	elif not speed_ok:message="Hard landing    /    %d lateral    %d vertical"%[absf(v.x),absf(v.y)]
	end(success,int(fuel*10.+maxf(0.,360.-v.length()*2.5)) if success else int(scanned)*100,message)

func _ship():
	var t:=clampf(v.x*.0015,-.24,.24)
	var p:=pos
	var b:=Vector2.RIGHT.rotated(t)
	var u:=Vector2.UP.rotated(t)
	if jets:
		glow(p-u*19,42.,GOLD)
		poly([p-b*7,p+b*7,p-u*(32.+sin(time*48.)*6.)],GOLD)
		poly([p-b*4,p+b*4,p-u*25.],PAPER)
	for d in [-1.,1.]:
		line(p+b*10.*d,p+b*21.*d-u*21.,PAPER,3.)
		line(p+b*15.*d-u*21.,p+b*27.*d-u*21.,GOLD,4.)
		if brake or (axis().x*d<0. and fuel>0.):
			poly([p+b*18.*d+u*4,p+b*18.*d-u*5,p+b*36.*d],ICE)
	poly([p-b*24.-u*8.,p-b*13.+u*13.,p+u*19.,p+b*13.+u*13.,p+b*24.-u*8.],PAPER)
	poly([p-b*11.+u*3.,p+u*14.,p+b*11.+u*3.],Color("25476a"))
	line(p-b*20.-u*6.,p+b*20.-u*6.,GOLD,5.)
func paint():
	Ui.vgrad(ui,FIELD,Color("0f1735"),Color("ad7473"))
	stars(FIELD,176)
	dot(Vector2(1002,363),111.,Color("fad4aa"))
	dot(Vector2(974,347),88.,Color("dc9188"))
	for j in 3:
		var path:=PackedVector2Array([FIELD.end,Vector2(180,679)])
		for i in 63:
			var y:=488.+37.*j+27.*sin(i*.48+j)+11.*cos(i*.77)+15.*sin(i*3.4)
			path.append(Vector2(180.+i*20,y))
		ui.draw_colored_polygon(path,[Color("835d75"),Color("604769"),Color("383451")][j])
	var land:=PackedVector2Array([FIELD.end,Vector2(180,679)])
	land.append_array(hills)
	ui.draw_colored_polygon(land,Color("191f38"))
	ui.draw_polyline(hills,Color("cc9590"),2.,true)
	if not scanned:
		glow(gate,110.,GOLD)
		for i in 8:
			var a:=time*.4+TAU*i/8.
			ui.draw_arc(gate,88.,a,a+.56,18,GOLD,3.,true)
		badge(gate,11.,GOLD)
	for j in 2:
		var x:=pad.x-110.+220*j
		line(Vector2(x,620),Vector2(x,570),PAPER,2.)
		glow(Vector2(x,570),22.,TEAL)
		dot(Vector2(x,570),5.,TEAL)
	box(pad.x-111,620,222,13,TEAL)
	for j in 15:line(Vector2(pad.x-108+j*15,632),Vector2(pad.x-102+j*15,621),INK,6.)
	mid(pad.x,659,"PAD   03",18,TEAL,Ui.mono)
	txt(211,251,"SIDE    %03d / 75"%absf(v.x),20,TEAL if absf(v.x)<=75 else CORAL)
	txt(211,282,("RISE    " if v.y<0. else "FALL    ")+"%03d / 85"%absf(v.y),20,TEAL if absf(v.y)<=85 else CORAL)
	right(1381,248,"BEACON   LOCKED" if scanned else "BEACON   OPEN",18,TEAL if scanned else GOLD)
	if running:line(pos,(pos+v*.35).clamp(FIELD.position,FIELD.end),Color(PAPER,.52))
	_ship()
	if not running:cue("F    /    LAUNCH")
