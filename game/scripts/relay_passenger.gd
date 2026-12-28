extends Node3D
## Line 3 follows the ring clock. Only board a specific open door and release
## at the adjacent stop, before a train can continue into the scenery.
const T=preload("res://scripts/relay_transit.gd")
const D=preload("res://scripts/relay_district.gd")
const F=preload("res://scripts/relay_forge.gd")
const Fittings=preload("res://scripts/relay_platform_kit.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
var shore
var service:T
var points:={}
var waiting:=""
var ride:={}
var saved:={}
var board:=Control.new()

func build(s, loading):
	shore=s
	service=s.cy.transit
	var overlay:=CanvasLayer.new()
	overlay.layer=9
	add_child(overlay)
	overlay.add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter=Control.MOUSE_FILTER_IGNORE
	board.hide()
	board.draw.connect(_draw)
	for index in 3:
		for way in [1,-1]:
			if loading: await loading.step()
			_platform(index,way)

func _platform(index:int,way:int):
	var frame:=D.street(T.STOPS[index],430.,0. if way>0 else PI, T.DECK)
	var destination:=index+way
	var side:=1 if way>0 else 2
	var sign_text:="%02d    /    %s"%[side,T.NAMES[destination].to_upper()] if destination in range(3) else "ARRIVALS   /   EXIT"
	var n:=Node3D.new()
	shore.stage_branch(n)
	shore.cy.canyon.add_child(n)
	n.transform=frame
	var pt:=Vector3(T.DOOR,0,-7.03)
	var g:=F.new()
	g.paint(Color("102134"),.38,.52)
	g.bevel(pt+Vector3(0,3.63,-1.86),Vector3(7.6,1.17,.18),Basis.IDENTITY,.034)
	for s:float in [-1.,1.]:
		var edge:=pt+Vector3(s*3.813,3.63,-1.86)
		g.paint(Fittings.STEEL,.34,.71)
		g.bevel(edge,Vector3(.106,1.195,.217),Basis.IDENTITY,.018)
		var rod:=edge-X*s*.506
		g.rod(rod+Y*.566,rod+Y*1.02,.041,-1.,9,false)
		g.paint(Fittings.COPPER,.34,.64)
		g.rod(rod+Y*.578,rod+Y*.658,.09,.06,10)
	var c:=Color("50ffda") if way>0 else Color("ffbf61")
	g.paint(c,.3,.28,1.8)
	g.box(pt+Vector3(0,2.78,-1.80),Vector3(7.6,.035,.17))
	for i in 2:
		var yaw:=180. if i else 0.
		var l:=Kit.label(n,sign_text,pt+Vector3(0,3.08,-1.72-i*.17),66,c,1.3,Vector3(0,yaw,0),Ui.head)
		l.pixel_size=.0054
		l.visibility_range_end=80.
		# The entrance and the return route are on opposite sides of the tracks.
		l=Kit.label(n,sign_text,Vector3(-48, -3.,-7.9),80,c,1.31,Vector3(0,yaw,0),Ui.head)
		l.pixel_size=.009
		l.visibility_range_end=120.
	if destination in range(3):
		var id:=str(index)+":"+str(way)
		var at:=frame*pt
		points[id]={"from":index,"way":way,"to":destination,"at":at}
		g.paint(Fittings.FRAME,.46,.28)
		g.rod(pt+Y*.008,pt+Y*.018,1.461,-1.,64)
		g.paint(Fittings.STEEL,.58,.36)
		g.rod(pt+Y*.018,pt+Y*.021,1.179,-1.,64)
		for j in 48:
			var turn:=Basis(Y,j*TAU/48.)
			g.paint(c if j%4==0 else Fittings.ALLOY,.34,.42,.72 if j%4==0 else 0.)
			g.box(pt+turn*Vector3(0,.02,1.325),Vector3(.031 if j%4==0 else .017,.011,.126),turn)
		g.paint(c,.3,.28,1.49)
		g.ring(pt+Y*.026,Y,1.21,.018,64,5)
		g.ring(pt+Y*.026,Y,1.43,.012,64,5)
		shore.ch.add_use(to_global(at+Y*.94),func():return _prompt(id),func():_request(id),3.18)
		for i in 3:
			lift_mark(g,pt+Vector3(0,.018,-.4+i*.38))
	_shaft(n,index,way,c,g)
	g.place(n,"Boarding",D.art_mat([]),145.)

# The outer end of every platform has a small through-car. Both
# landings belong to the same shaft, even across a seam in the ring.
var lifts:={}
func _shaft(n:Node3D,index:int,way:int,c:Color,landing:F):
	var id:=str(index)+":"+str(way)
	var x:=T.HALF+1.6
	var z:=-T.TRACK-1.62-2.2
	var frame:=n.transform.translated_local(Vector3(x,-T.DECK,z))
	var ground:=D.street(T.STOPS[index]+way*(x+3.1),430.+way*z).origin
	var at:Vector3=frame.affine_inverse()*ground
	var street:=Vector3(3.1,maxf(0.,at.y)+.04,0)
	var deck:=Vector3(-3.45,T.DECK+.035,0)
	var g:=F.new()
	g.paint(Color("283845"),.32,.6)
	g.box(Vector3(0,-.1,0),Vector3(1.98,.19,1.98))
	g.box(Vector3(0,2.65,0),Vector3(1.98,.17,1.98))
	for j in 9:
		g.paint(Fittings.FRAME,.68,.16)
		g.box(Vector3((j-4)*.176,-.003,0),Vector3(.167,.012,1.685))
		g.paint(Fittings.STEEL,.45,.56)
		g.box(Vector3((j-4)*.157,2.559,0),Vector3(.142,.023,.949))
	for side:float in [-1.,1.]:
		g.paint(Color("9ba6aa"),.29,.47)
		g.box(Vector3(0,.28,.91*side),Vector3(1.93,.56,.08))
		g.rod(Vector3(-.94,1.04,.89*side),Vector3(.94,1.04,.89*side),.046)
		for sx:float in [-1.,1.]:
			g.paint(Fittings.ALLOY,.34,.63)
			g.rod(Vector3(.91*sx,0,.91*side),Vector3(.91*sx,2.6,.91*side),.066)
			var joint:=Vector3(.774*sx,1.04,.89*side)
			Fittings.rail_clamp(g,joint,X)
			g.paint(Fittings.COPPER,.33,.67)
			g.rod(joint,joint-Y*.51,.019,.029,8,false)
			g.paint(Fittings.FRAME,.43,.35)
			g.rod(Vector3(.91*sx,0,.91*side),Vector3(.91*sx,.183,.91*side),.095,.078,9)
		g.paint(Fittings.FRAME,.49,.27)
		for j in 7:
			g.box(Vector3((j-3)*.22,.282,.866*side),Vector3(.026,.436,.016))
		g.paint(Fittings.ALLOY,.4,.71)
		for j in 4:
			g.box(Vector3((.816+j*.042)*side,.001,0),Vector3(.024,.011,1.64))
		g.paint(c,.28,.12,1.83)
		g.box(Vector3(0,2.54,.73*side),Vector3(1.84,.054,.15))
		g.box(Vector3(0,.58,.91*side),Vector3(1.86,.038,.11))
	var car:=g.place(n,"LocalLift",D.art_mat([]),194.)
	var data:={"from":index,"way":way,"frame":frame,"street":frame*street,"deck":frame*deck,"bottom":street.y,"cabin":car}
	lifts[id]=data
	car.position=Vector3(x,-T.DECK+street.y,z)
	for up in [true,false]:
		var outward:=1. if up else -1.
		var origin:=Vector3(x+outward*1.1,street.y-T.DECK if up else 0.,z)
		var face:=Basis(Y,outward*PI*.5)
		var stem:=origin+Z*outward*1.1
		landing.paint(Fittings.STEEL,.36,.61)
		landing.bevel(stem+Y*1.32,Vector3(.257,2.64,.181),face,.025)
		Fittings.calls(landing,stem+Y*1.264+face.z*.109,face,c,1 if up else -1)
		landing.paint(Fittings.FRAME,.43,.39)
		var sign_pos:=origin+Y*(3.36 if up else 3.09)
		landing.bevel(sign_pos-face.z*.041,Vector3(3.69,.508,.143),face,.024)
		landing.paint(c,.32,.21,1.37)
		landing.box(sign_pos-Y*.244,Vector3(3.51,.024,.105),face)
		var label:String="PLATFORM   /   "+T.NAMES[index].to_upper() if up else "EXIT    /    STREET"
		var sign_:=Kit.label(n,label,Vector3(x+(1.14 if up else -1.14),-T.DECK+3.36+street.y if up else 3.09,z),84,c,1.33,Vector3(0,90. if up else -90.,0),Ui.head)
		sign_.pixel_size=.0033
		sign_.visibility_range_end=52.
		var point:Vector3=data.street if up else data.deck
		var use:=func():return "Lift to platform" if up else "Lift to street"
		shore.ch.add_use(to_global(point+Y*1.1),use,func():_local_lift(id,up),2.21)

func _local_lift(id:String,up:bool):
	var p:PlayerTP=shore.ch.pl
	if not p.is_on_floor() or not p.control or p.passenger:return
	ride=lifts[id].duplicate()
	ride.up=up
	ride.y0=ride.bottom if up else T.DECK
	ride.y1=T.DECK if up else ride.bottom
	ride.parked=ride.cabin.position.y+T.DECK
	ride.wait=1.92 if absf(ride.y0-ride.parked)>1. else 0.
	_capture(p)

func _vertical(dt:float,p:PlayerTP):
	ride.time+=dt
	var t:float=ride.time-ride.wait
	var call:=smoothstep(-1.92,0.,t)
	ride.progress=smoothstep(1.24,4.26,t)
	var y:=lerpf(lerpf(ride.parked,ride.y0,call),ride.y1,ride.progress)
	var car:Node3D=ride.cabin
	car.position.y=y-T.DECK
	var source:=to_global(ride.street if ride.up else ride.deck)
	var end:=to_global(ride.deck if ride.up else ride.street)
	var begin:Vector3=ride.start
	p.global_position=begin.lerp(source,smoothstep(0.,.42,t)).lerp(car.global_position,smoothstep(.42,1.24,t)).lerp(end,smoothstep(4.26,5.34,t))
	var k:=smoothstep(0.,.56,t)*(1.-smoothstep(5.06,5.68,t))
	p.cam_dist=lerpf(saved.distance,0.,k)
	p.shoulder=lerpf(saved.shoulder,0.,k)
	var heading:float=global_basis.get_euler().y+PI*.5*ride.way*(1. if ride.up else -1.)
	if t<.75:p.yaw=rad_to_deg(lerp_angle(saved.yaw,heading,smoothstep(0.,.75,t)))
	board.queue_redraw()
	if t>=5.68:_restore(p,"Line 3   /   "+T.NAMES[ride.from]+("   ·   Platform" if ride.up else "   ·   Street"))

func lift_mark(g:F,v:Vector3):
	for s in [-1.,1.]:g.rod(v+Vector3(s*.5,0,-.24),v,.026)

func _train(point:Dictionary)->Array:
	# Keep two seconds clear before door closure for the boarding animation.
	for tr in service.trains:
		if tr[2]!=point.way:continue
		var u:=fposmod(shore.cy.t+tr[3],service.round_time)
		var pos:=service._place(tr[2],u)
		if pos.y>.94 and absf(pos.x-T.STOPS[point.from])<.1 and service._place(tr[2],u+1.85).y>.93:return tr
	return []

func _until(id:String)->int:
	var info:Dictionary=points[id]
	var next:=service.next_at(info.way,info.from,shore.cy.t)
	# On the reverse service the doors take longer to open. Keep the
	# countdown on this train until the first safe boarding frame.
	var opening:=2.1 if info.way>0 else 3.21
	var headway:=service.round_time/T.SERVICE
	if next>headway-opening:next-=headway
	return maxi(0,ceili(next+opening))

func _prompt(id:String)->String:
	var info:Dictionary=points[id]
	var next:String=T.NAMES[info.to]
	if waiting==id:return "Cancel boarding  /  "+next+"  ·  %d s"%_until(id)
	if not _train(info).is_empty():return "Board Line 3  /  "+next
	return "Wait for "+next+"  ·  %d s"%_until(id)

func _request(id:String):
	waiting="" if waiting==id else id
	if waiting!="":shore.hud.show_hint("LINE 3    Stay by the ring to board. Walk away to cancel.",3.)
	else:shore.hud.hint_t=0.

func tick(p:PlayerTP,lp:Vector3):
	if waiting=="":return
	var point:Dictionary=points[waiting]
	if lp.distance_to(point.at)>3.16 or not p.control or shore.ch.busy or shore.hud.dialogue_active():
		waiting=""
		shore.hud.hint_t=0.
		return
	var tr:=_train(point)
	if tr.is_empty() or not p.is_on_floor():return
	waiting=""
	ride=point.duplicate()
	ride.train=tr
	_capture(p)

func _capture(p:PlayerTP):
	shore.game.sfx.play("door",-9.)
	waiting=""
	ride.time=0.
	ride.exit=-1.
	ride.start=p.global_position
	ride.progress=0.
	saved={"distance":p.cam_dist,"shoulder":p.shoulder,"mask":p.collision_mask,"mode":shore.hud.mode,"yaw":deg_to_rad(p.yaw)}
	shore.ch.busy=true
	shore.hud.mode="cine"
	shore.hud.prompt_txt=""
	shore.hud.hint_t=0.
	board.show()
	p.passenger=self
	p.control=false
	p.mantle_t=-1.
	p.velocity=Vector3.ZERO
	p.collision_mask=0
	p.actor.state="idle"
	p.actor.speed=0.
	shore.game.take_mouse()

func advance(dt:float,p:PlayerTP):
	if ride.has("cabin"):
		_vertical(dt,p)
		return
	var tr:Array=ride.train
	var way:int=ride.way
	var dest:float=T.STOPS[ride.to]
	var u:=fposmod(shore.cy.t+tr[3],service.round_time)
	var pos:=service._place(way,u)
	var car:MeshInstance3D=tr[0][1]
	var inside:=car.to_global(Vector3(T.DOOR-T.CAR*.5,0,.02))
	ride.time+=dt
	ride.progress=clampf(inverse_lerp(T.STOPS[ride.from],dest,pos.x),0.,1.)
	var blend:=smoothstep(0.,.73,ride.time)
	var next_plat:=D.street(dest,430.,0. if way>0 else PI,T.DECK)
	var out:=to_global(next_plat*Vector3(T.DOOR,.04,-7.13))
	if ride.exit<0. and absf(pos.x-dest)<.12 and pos.y>.95:ride.exit=0.
	if ride.exit>=0.:
		ride.exit+=dt
		p.global_position=inside.lerp(out,smoothstep(0.,1.37,ride.exit))
		blend=1.-smoothstep(.94,1.72,ride.exit)
	elif ride.time<1.63:
		var aligned:=to_global(ride.at+Y*.034)
		var start:Vector3=ride.start
		p.global_position=start.lerp(aligned,smoothstep(0.,.61,ride.time)).lerp(inside,smoothstep(.61,1.63,ride.time))
		var yaw:=global_basis.get_euler().y+(PI if way>0 else 0.)
		p.yaw=rad_to_deg(lerp_angle(saved.yaw,yaw,smoothstep(0.,.84,ride.time)))
	else:p.global_position=inside
	p.cam_dist=lerpf(saved.distance,0.,blend)
	p.shoulder=lerpf(saved.shoulder,0.,blend)
	board.queue_redraw()
	if ride.exit>=1.72:_restore(p,T.NAMES[ride.to]+"   /   Stairs and lift at opposite ends. Return trains across the street.")

func _restore(p:PlayerTP,message:String):
	shore.game.sfx.play("select",-8.)
	p.passenger=null
	p.control=true
	p.collision_mask=saved.mask
	p.cam_dist=saved.distance
	p.shoulder=saved.shoulder
	p._reset_after_warp()
	shore.ch.busy=false
	shore.hud.mode=saved.mode
	shore.hud.show_hint(message,5.)
	shore.game.take_mouse()
	board.hide()
	ride.clear()
	saved.clear()

func _draw():
	if ride.is_empty():return
	var k:=minf(board.size.x/1600.,board.size.y/900.)
	board.draw_set_transform(Vector2((board.size.x-1600.*k)*.5,0),0,Vector2.ONE*k)
	Ui.soft(board,Rect2(514,40,572,88),Color("061422ec"),18.,18.,7.,7.)
	Ui.text(board,Vector2(542,72),"LINE   03     /     "+T.NAMES[ride.from].to_upper(),16,Ui.DATA,Ui.mono)
	var dest:String
	var distance:float
	if ride.has("cabin"):
		dest="CALLING LIFT" if ride.time<ride.wait else ("PLATFORM" if ride.up else "STREET")
		distance=T.DECK
	else:
		dest=T.NAMES[ride.to].to_upper()
		distance=absf(T.STOPS[ride.to]-T.STOPS[ride.from])
	Ui.text(board,Vector2(542,106),dest,26,Ui.TXT,Ui.head)
	var left:=distance*(1.-float(ride.progress))
	Ui.text(board,Vector2(860,103),"%03d m"%ceili(left) if left>.5 else "ARRIVING",19,Ui.ACC,Ui.mono,HORIZONTAL_ALIGNMENT_RIGHT,192.)
	board.draw_rect(Rect2(542,117,510,3),Color(Ui.DATA,.24))
	board.draw_rect(Rect2(542,117,510*ride.progress,3),Ui.DATA)
