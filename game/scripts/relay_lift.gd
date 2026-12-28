extends Node3D
## The seven ports are staggered on the wheel. One curved, distance-sampled
## track connects them. The passenger stays in the same level cabin and camera.
const Forge = preload("res://scripts/relay_forge.gd")
const Fittings = preload("res://scripts/relay_platform_kit.gd")
const Works = preload("res://scripts/relay_works.gd")
const L=preload("res://scripts/relay_levels.gd")
const IDS:=L.IDS
const TITLES:=L.TITLES
const DECK:=L.DECK
const INSIDE := 1 << 16
const STEEL := Color("667989")
const INK := Color("14212c")
const CERAMIC := Color("bccbd2")
const ICE := Color("70deff")
const BRASS := Color("cf8441")
const AMBER := Color("ffab50")
var shore
var stops: Array[Vector3]=[]
var distances: Array[float]=[]
var cabins: Array[Node3D]=[]
var rail := Curve3D.new()
var shaft := Node3D.new()
var from := 0
var dest := 0
var car:Node3D
var phase := "idle"
var time := 0.
var board_time := 0.
var duration := 0.
var travelled := 0.
var board_pos := Vector3.ZERO
var start_yaw := 0.
var end_yaw := 0.
var cache := {}
var panel:Control
var gate:Node3D
var sides:Node3D
var barrier:Node3D
var cabin_light:OmniLight3D
var drive:AudioStreamPlayer
var next_pass := 0.
var call_buttons: Array[Dictionary]=[]

func build(owner_):
	shore=owner_
	name="RingExpress"
	rail.bake_interval=.35
	stops.assign([shore._lift_pt("conc"),shore._lift_pt("gal")+Vector3.BACK*.32,
		shore._lift_pt("trade")+Vector3(0,RingCity.PAVING,1.93),shore._lift_pt("home")+Vector3(0,.08,.86)])
	for i in range(4,IDS.size()):stops.append(stops[3]+L.shift(i))
	for i in IDS.size():
		var p:=stops[i]
		var d:=(stops[mini(IDS.size()-1,i+1)]-stops[maxi(0,i-1)]).normalized()
		rail.add_point(p,-d*p.distance_to(stops[maxi(0,i-1)])*.28,d*p.distance_to(stops[mini(IDS.size()-1,i+1)])*.28)
	for p in stops: distances.append(rail.get_closest_offset(p))
	distances[0]=0.
	distances[-1]=rail.get_baked_length()
	_build_cars()
	add_child(shaft)
	shaft.visible=false
	_build_shaft()
	var layer:=CanvasLayer.new()
	layer.layer=9
	add_child(layer)
	panel=Control.new()
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.visible=false
	panel.draw.connect(_display)
	drive=AudioStreamPlayer.new()
	drive.bus=Sfx.FX
	drive.stream=shore.game.sfx.stream("servo")
	add_child(drive)

func call_point(id:String) -> Vector3:
	return stops[IDS.find(id)]+Vector3.BACK*1.58

func update_calls(local:Vector3):
	# Reject prompts through the side of a car or a wall, including during a jump.
	for i in call_buttons.size():
		var d:=local-stops[i]
		call_buttons[i].on=absf(d.x)<2.18 and absf(d.y)<.48 and d.z> -2.3

func nearest(world:Vector3) -> String:
	var local:=to_local(world)
	var best:=0
	for i in IDS.size():
		if local.distance_squared_to(stops[i])<local.distance_squared_to(stops[best]): best=i
	return IDS[best]

func start(source:String,to:String) -> void:
	var p:PlayerTP=shore.ch.pl
	if not p or shore.lift_busy or source==to or source not in IDS or to not in IDS: return
	from=IDS.find(source)
	dest=IDS.find(to)
	board_pos=to_local(p.global_position)
	if board_pos.distance_to(call_point(source))>3.65: return
	car=cabins[from]
	gate=car.get_node("Gate")
	sides=car.get_node("Shutters")
	barrier=car.get_node("Guard")
	cabin_light=car.get_node("CabinLight")
	time=0.
	travelled=0.
	board_time=maxf(.84,board_pos.distance_to(stops[from])*.40)
	duration=3.15+absf(distances[dest]-distances[from])/62.
	shore.lift_busy=true
	shore.ch.busy=true
	if dest>=2:
		shore.cy.blocks.prepare_landing(stops[dest])
		shore.traffic.models.prepare()
	cache={"hud":shore.hud.mode,"control":p.control,"distance":p.cam_dist,"mask":p.collision_mask,"camera":p.cam.cull_mask,"layers":[]}
	for mesh in p.actor.find_children("*","GeometryInstance3D",true,false):
		cache.layers.append([mesh,mesh.layers])
	shore.hud.mode="cine"
	shore.hud.prompt_txt=""
	shore.hud.hint_t=0.
	panel.visible=true
	p.velocity=Vector3.ZERO
	p.control=false
	p.mantle_t=-1.
	p.passenger=self
	start_yaw=deg_to_rad(p.yaw)
	end_yaw=global_basis.get_euler().y+PI
	phase="board"
	_sound("select",.9)
	shore.game.take_mouse()

func _sound(id:String,speed:float):
	shore.game.sfx.play(id,-8.,speed)

func _phase(next:String):
	time=0.
	phase=next

func _screens(amount:float):
	var closed:=clampf(amount,.001,1.)
	sides.scale.y=closed if phase=="run" else 1.
	gate.scale.y=closed
	gate.visible=amount>.001
	sides.visible=gate.visible or phase!="run"
	# A telescopic sill guards the panorama once the entrance is sealed.
	var u:=1.
	if phase=="seal": u=smoothstep(.48,1.23,time)
	elif phase=="open": u=1.-smoothstep(.03,.76,time)
	barrier.visible=u>.001
	barrier.scale.y=maxf(.001,u)

func _isolate(p:PlayerTP,enable:bool):
	# Both sets of doors are shut here. The enclosed guideway has its own
	# visibility layer so the station's solid deck shells cannot cut through it.
	shaft.visible=enable
	for other in cabins:
		if other!=car: other.visible=not enable and other!=cabins[dest]
	# While the camera only sees the guideway, stream the destination
	# instead of every storey crossed by the express.
	if enable:p.cam.set_meta(&"lift_arrival",to_global(stops[dest]))
	elif p.cam.has_meta(&"lift_arrival"):p.cam.remove_meta(&"lift_arrival")
	p.cam.cull_mask=INSIDE if enable else cache.camera
	p.collision_mask=0 if enable else cache.mask
	for pair in cache.layers:
		if is_instance_valid(pair[0]): pair[0].layers=pair[1]|INSIDE if enable else pair[1]

func advance(delta:float,p:PlayerTP):
	time+=delta
	var pos:=stops[from]
	var walking:=false
	var old:=p.global_position
	var dt:=maxf(.0001,delta)
	match phase:
		"board":
			var u:=smoothstep(0.,board_time,time)
			pos=board_pos.lerp(stops[from],u)
			p.cam_dist=lerpf(cache.distance,1.98,u)
			walking=true
			if time>=board_time:
				start_yaw=deg_to_rad(p.yaw)
				_phase("seal")
				_sound("servo",1.26)
		"seal":
			var u:=smoothstep(0.,1.24,time)
			p.yaw=rad_to_deg(lerp_angle(start_yaw,end_yaw,u))
			p.pitch=lerpf(p.pitch,-4.,1.-exp(-delta*5.))
			p._facing=end_yaw
			_screens(smoothstep(.1,1.04,time))
			if time>1.28:
				_isolate(p,true)
				_sound("lock",1.28)
				next_pass=.5
				_phase("run")
		"run":
			var t:=clampf(time/duration,0.,1.)
			# Finite acceleration and braking at both ends, constant middle speed.
			var ramp:=.23
			if t<ramp: travelled=t*t/(2.*ramp*(1.-ramp))
			elif t>1.-ramp: travelled=1.-(1.-t)*(1.-t)/(2.*ramp*(1.-ramp))
			else: travelled=(t-ramp*.5)/(1.-ramp)
			var distance:=lerpf(distances[from],distances[dest],travelled)
			pos=rail.sample_baked(distance,true)
			car.position=pos
			_screens(1.-smoothstep(.04,.82,minf(time,duration-time)))
			# Let shaft lamps pass across the cabin without strobing at cruise.
			var moving:=smoothstep(0.,.19,minf(t,1.-t))
			var pool:=1.55+moving*(.105*cos(distance*.112)-.08)
			cabin_light.light_energy=lerpf(cabin_light.light_energy,pool,1.-exp(-delta*8.))
			if not drive.playing and time<duration-.48:
				drive.volume_db=-17.
				drive.pitch_scale=.61+.21*sin(t*PI)
				drive.play()
			if time>next_pass and time<duration-1.:
				shore.game.sfx.play("hiss",-23.,1.52)
				next_pass+=2.7
			if time>=duration:
				drive.stop()
				_sound("select",1.35)
				cabin_light.light_energy=1.55
				pos=stops[dest]
				car.position=pos
				cabins[dest].visible=false
				_isolate(p,false)
				start_yaw=deg_to_rad(p.yaw)
				var look:=Vector3.BACK
				if dest==2: look=Vector3(-19.2,0,31.)
				elif dest>=3: look=Vector3(.5,0,1.)
				end_yaw=global_basis.get_euler().y+atan2(-look.x,-look.z)
				_phase("open")
		"open":
			pos=stops[dest]
			_screens(1.-smoothstep(.07,.96,time))
			p.yaw=rad_to_deg(lerp_angle(start_yaw,end_yaw,smoothstep(0.,1.,time)))
			p.pitch=lerpf(p.pitch,-5.,1.-exp(-delta*6.))
			if time>=1.: _phase("exit")
		"exit":
			var u:=smoothstep(0.,1.32,time)
			pos=stops[dest]+Vector3.BACK*(u*3.48)
			p.cam_dist=lerpf(1.98,cache.distance,u)
			walking=true
	p.global_position=to_global(pos)
	if walking: p._animate_walk(dt,p.global_position-old)
	else:
		p.actor.speed=0.
		p.actor.state="idle"
	panel.queue_redraw()
	if phase=="exit" and time>=1.32: _release(p)

func _release(p:PlayerTP):
	# The arriving capsule stays at its destination. The empty berth is
	# replenished out of sight by the identical car from the return track.
	var spare:=cabins[dest]
	spare.position=stops[from]
	spare.visible=true
	cabins[dest]=car
	cabins[from]=spare
	p.passenger=null
	p.control=cache.control
	p.cam_dist=cache.distance
	p._facing=p.actor.rotation.y
	p.velocity=Vector3.ZERO
	p._reset_after_warp()
	shore.ch.busy=false
	shore.hud.mode=cache.hud
	cache.clear()
	shore.lift_busy=false
	phase="idle"
	panel.visible=false
	shore.game.take_mouse()

func _display():
	if phase=="idle": return
	var scale_ui:=minf(panel.size.x/1600.,panel.size.y/900.)
	panel.draw_set_transform(Vector2((panel.size.x-1600.*scale_ui)*.5,0),0,Vector2.ONE*scale_ui)
	var box:=Rect2(484,38,632,94)
	Ui.soft(panel,box,Color("04111dee"),18.,18.,6.,6.)
	Ui.text(panel,Vector2(514,72),"RING EXPRESS    /    "+DECK[from]+"    >    "+DECK[dest],16,Ui.DATA,Ui.mono)
	Ui.text(panel,Vector2(514,108),TITLES[dest],27,Ui.TXT,Ui.head)
	var left:float=absf(distances[dest]-distances[from])*(1.-travelled)
	var status:="BOARDING" if phase=="board" else "SECURING"
	if phase=="run": status="%03d m"%ceili(left)
	if phase in ["open","exit"]: status="ARRIVED"
	Ui.text(panel,Vector2(900,104),status,20,Ui.ACC,Ui.mono,HORIZONTAL_ALIGNMENT_RIGHT,177.)
	panel.draw_rect(Rect2(514,119,566,3),Color(Ui.DATA,.22))
	panel.draw_rect(Rect2(514,119,566*travelled,3),Ui.DATA)

func _build_cars():
	var f:=Forge.new()
	f.paint(INK,.31,.54)
	f.box(Vector3(0,-.105,0),Vector3(5.4,.25,5.4))
	f.box(Vector3(0,4.19,0),Vector3(5.41,.34,5.4))
	for i in 4:
		f.at=Transform3D(Basis(Vector3.UP,i*PI*.5),Vector3.ZERO)
		f.paint(STEEL,.31,.64)
		f.bevel(Vector3(2.48,2.,2.48),Vector3(.39,4.,.39),Basis(Vector3.UP,PI*.25),.029)
		f.bevel(Vector3(0,3.79,2.54),Vector3(5.,.48,.29),Basis.IDENTITY,.026)
		for y in [.226,3.643]:
			f.paint(INK,.43,.35)
			f.bevel(Vector3(2.48,y,2.48),Vector3(.415,.16,.415),Basis(Vector3.UP,PI*.25),.016)
			f.paint(BRASS,.35,.72)
			f.box(Vector3(2.48,y-.031,2.48),Vector3(.419,.021,.419),Basis(Vector3.UP,PI*.25))
		f.paint(ICE,.27,.14,2.)
		f.box(Vector3(2.31,2.06,2.31),Vector3(.034,3.31,.034))
		f.box(Vector3(0,3.62,2.37),Vector3(3.2,.042,.05))
		f.paint(INK,.26,.4)
		for j in 22:
			var vent:=Vector3((j-10.5)*.19,3.88,2.387)
			f.box(vent,Vector3(.13,.12,.035))
			f.paint(STEEL,.45,.54)
			for k in 3:
				f.box(vent+Vector3(0,(k-1)*.034,-.018),Vector3(.121,.011,.024),Basis(Vector3.RIGHT,.35))
			f.paint(INK,.26,.4)
		if i==0:
			for side:float in [-1.,1.]:
				var face:=Basis(Vector3.UP,-side*PI*.25)
				var origin:=Vector3(2.48*side,1.268,2.48)
				# Both calls are part of the casing mesh, with the
				# original walk-in width, interaction and camera unchanged.
				Fittings.calls(f,origin+face.z*.21,face,ICE)
			for j in 5:
				f.paint(STEEL if j%2 else INK,.46,.49)
				f.box(Vector3(0,.023,2.411+j*.052),Vector3(4.315,.012,.044))
			continue
		f.paint(BRASS,.29,.63)
		f.rod(Vector3(-2.5,1.,2.31),Vector3(2.5,1.,2.31),.038)
		for x in [-2.,-1.,0.,1.,2.]:
			f.paint(BRASS,.29,.63)
			f.rod(Vector3(x,.04,2.48),Vector3(x,1.,2.32),.035)
			Fittings.rail_clamp(f,Vector3(x,1.,2.31),Vector3.RIGHT)
			f.paint(STEEL,.34,.67)
			f.rod(Vector3(x,.335,2.43),Vector3(x,.452,2.411),.082,.048,9)
		f.paint(INK,.31,.49)
		f.box(Vector3(0,.21,2.58),Vector3(5.2,.36,.22))
		for j in 4:
			f.paint(STEEL,.44,.41)
			f.bevel(Vector3((j-1.5)*1.125,.214,2.46),Vector3(1.104,.269,.038),Basis.IDENTITY,.007)
			f.paint(INK,.57,.19)
			for k in 5:
				f.panel(Vector3((j-1.5)*1.125,.134+.041*k,2.439),Vector2(.774,.019),Basis(Vector3.UP,PI))
	f.at=Transform3D.IDENTITY
	for y in [.03,4.01]:
		f.paint(BRASS,.33,.56)
		f.ring(Vector3.UP*y,Vector3.UP,2.31,.041,72)
		f.paint(ICE,.3,.14,1.65)
		f.ring(Vector3.UP*y,Vector3.UP,2.14,.015,72)
		f.ring(Vector3.UP*y,Vector3.UP,1.42,.011,72)
		for j in 48:
			var basis_:=Basis(Vector3.UP,j*TAU/48.)
			f.box(basis_*Vector3(2.,y,0),Vector3(.16 if j%4==0 else .06,.012,.02),basis_)
	f.paint(CERAMIC,.38,.27)
	f.rod(Vector3(0,3.96,0),Vector3(0,4.01,0),1.39,-1.,56)
	for k in 24:
		var turn:=Basis(Vector3.UP,TAU*k/24.)
		f.paint(STEEL,.42,.57)
		f.box(turn*Vector3(.966,3.956,0),Vector3(.226,.014,.043),turn)
		f.paint(INK,.54,.17)
		f.box(turn*Vector3(.966,3.948,0),Vector3(.186,.012,.026),turn)
		f.paint(BRASS,.38,.64)
		f.rod(turn*Vector3(1.283,3.96,0),turn*Vector3(1.283,3.941,0),.027,-1.,8)
	f.paint(ICE,.25,.1,2.3)
	f.ring(Vector3.UP*3.95,Vector3.UP,1.17,.044,64)
	var shell:=f.mesh()
	var mat:=Works.lit([[Vector3(0,3.4,0),6.,ICE,1.3]])
	var shutter:=Forge.new()
	shutter.paint(INK,.38,.55)
	shutter.box(Vector3(0,-2.,0),Vector3(5.5,4.1,.09))
	for j in 10:
		var centre:=Vector3(0,-.2-.4*j,0)
		shutter.paint(STEEL,.29,.64)
		shutter.bevel(centre,Vector3(5.35,.37,.115),Basis.IDENTITY,.017)
		shutter.paint(INK,.44,.32)
		shutter.box(centre+Vector3(0,-.107,-.058),Vector3(4.85,.029,.011))
		for s in [-1.,1.]:
			var hinge:=centre+Vector3(s*2.046,0,-.064)
			shutter.paint(INK,.43,.42)
			shutter.bevel(hinge,Vector3(.123,.303,.035),Basis.IDENTITY,.006)
			for sign_y in [-1.,1.]:
				var pin:=hinge+Vector3(0,.093*sign_y,-.017)
				shutter.paint(Fittings.ALLOY,.34,.71)
				shutter.rod(pin,pin-Vector3.BACK*.017,.024,-1.,6)
			shutter.paint(AMBER,.21,.35,1.3 if j%2==0 else .22)
			shutter.box(Vector3(s*1.89,-.2-.4*j,-.061),Vector3(.2,.028,.015))
	var blade:=shutter.mesh()
	var safety:=Forge.new()
	safety.paint(BRASS,.29,.6)
	safety.rod(Vector3(-2.38,1.,0),Vector3(2.38,1.,0),.043)
	for x in [-2.,-1.,0.,1.,2.]:
		safety.paint(BRASS,.29,.6)
		safety.rod(Vector3(x,0,.1),Vector3(x,1.,0),.035)
		Fittings.rail_clamp(safety,Vector3(x,1.,0),Vector3.RIGHT)
	safety.paint(INK,.33,.54)
	safety.box(Vector3(0,.149,.1),Vector3(5.,.297,.105))
	safety.paint(ICE,.26,.15,1.2)
	safety.box(Vector3(0,.22,.03),Vector3(4.72,.032,.026))
	var rail_mesh:=safety.mesh()
	for i in IDS.size():
		# The moving car is isolated. Each stop retains its own walk-in shell.
		var shell_body:=Kit.collision_body(self,stops[i])
		Kit.box_part(shell_body,Vector3(0,4.19,0),Vector3(5.41,.34,5.4))
		Kit.box_part(shell_body,Vector3(0,-.105,0),Vector3(5.4,.25,5.4))
		var n:=Node3D.new()
		n.name="Express_"+DECK[i]
		n.position=stops[i]
		add_child(n)
		cabins.append(n)
		Kit.mi(n,shell,mat).layers=INSIDE
		var guard:=Kit.mi(n,rail_mesh,mat,Vector3(0,0,2.31))
		guard.name="Guard"
		guard.layers=INSIDE
		guard.visible=false
		var light:=Kit.omni(n,Vector3(0,3.52,0),Color(.66,.85,1.),1.55,5.8)
		light.name="CabinLight"
		light.layers|=INSIDE
		light.light_cull_mask=INSIDE|1|Actor.CHAR_LAYER
		light.light_volumetric_fog_energy=.08
		var fill:=Kit.omni(n,Vector3(.5,2.4,-1.9),Color(.85,.92,1.),2.45,4.5)
		fill.layers=INSIDE
		fill.light_cull_mask=Actor.CHAR_LAYER
		fill.light_volumetric_fog_energy=0.
		var front:=Node3D.new()
		front.name="Gate"
		n.add_child(front)
		var walls:=Node3D.new()
		walls.name="Shutters"
		n.add_child(walls)
		front.visible=false
		front.position.y=4.04
		walls.position.y=4.04
		for j in 4:
			var rot:=Basis(Vector3.UP,j*PI*.5)
			Kit.mi(front if j==0 else walls,blade,mat,rot*Vector3(0,0,2.61),Vector3(0,j*90.,0)).layers=INSIDE
			Kit.box_part(shell_body,rot*Vector3(2.48,2.,2.48),Vector3(.39,4.,.39),rot*Basis(Vector3.UP,PI*.25))
			Kit.box_part(shell_body,rot*Vector3(0,3.79,2.54),Vector3(5.,.48,.29),rot)
			if j>0:
				Kit.box_part(shell_body,rot*Vector3(0,2.,2.61),Vector3(5.32,4.1,.16),rot)
				Kit.rail_part(shell_body,rot*Vector3(-2.5,1.,2.31),rot*Vector3(2.5,1.,2.31),.045)
		var sign_:=Kit.label(n,"RING EXPRESS    /    07 STOPS",Vector3(0,3.86,2.71),46,ICE,1.3,Vector3.ZERO,Ui.head_wide)
		sign_.layers=INSIDE
		Kit.label(self,DECK[i]+"    /    "+TITLES[i],stops[i]+Vector3(0,2.41,-2.54),68,ICE,1.4,Vector3.ZERO,Ui.head)

func _build_shaft():
	var f:=Forge.new()
	var axis:=Vector3.BACK
	# Fixed structural sections. Adjacent modules overlap behind the ribs on bends.
	for j in 12:
		var a:=TAU*j/12.
		f.at=Transform3D(Basis(axis,a),Vector3.ZERO)
		f.paint(INK,.44,.43)
		f.box(Vector3(0,8.,0),Vector3(4.46,.42,11.8))
		f.paint(STEEL,.3,.61)
		f.box(Vector3(0,7.68,0),Vector3(4.09,.3,1.12))
		f.box(Vector3(0,7.66,-3.1),Vector3(3.64,.29,3.88))
		f.paint(INK,.44,.52)
		for k in 9:
			f.box(Vector3(-.95,7.5,-1.68-.31*k),Vector3(1.32,.13,.15))
		f.paint(BRASS,.28,.65)
		f.rod(Vector3(1.66,7.33,-5.5),Vector3(1.66,7.33,5.5),.11)
		f.paint(ICE if j%3!=1 else AMBER,.26,.18,1.46)
		f.box(Vector3(0,7.49,0),Vector3(2.8,.05,.105))
		f.box(Vector3(1.43,7.38,-2.97),Vector3(.033,.12,2.8))
		f.paint(Color("2a4058"),.27,.35,.63,Forge.WINDOWS)
		f.box(Vector3(0,7.71,2.82),Vector3(3.66,.23,3.64))
	f.at=Transform3D.IDENTITY
	f.paint(INK,.27,.72)
	f.ring(Vector3.ZERO,axis,6.95,.2,48,8)
	f.paint(ICE,.28,.17,1.9)
	f.ring(axis*.15,axis,6.89,.057,48,6)
	var spots:=[]
	var length:=rail.get_baked_length()
	for j in range(-9,ceili(length/9.)+10):
		var d:=j*9.
		var z:=(rail.sample_baked(clampf(d+1.,1.,length))-rail.sample_baked(clampf(d-1.,0.,length-1.))).normalized()
		var c:=rail.sample_baked(clampf(d,0.,length))+Vector3.UP*2.+z*(d-clampf(d,0.,length))
		spots.append(Transform3D(Basis(Vector3.RIGHT,z.cross(Vector3.RIGHT),z),c))
	Forge.many(shaft,"Guideway",f.mesh(),Works.lit([[Vector3.ZERO,12.,ICE,2.7]],{"air":.23}),spots,[],120.)
	for i in IDS.size():
		for side in [-1.,1.]:
			var tag:=Kit.label(shaft,DECK[i],stops[i]+Vector3(side*6.28,2.3,0),580,AMBER,2.,Vector3(0,-90.*side,0),Ui.head_wide)
			tag.visibility_range_end=45.
	for mi in shaft.find_children("*","GeometryInstance3D",true,false): mi.layers=INSIDE
