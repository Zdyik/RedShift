extends RefCounted
## Line 3: two beams down the middle of the trade canyon, one each way, and the stations on them.
## A train is worked out from the clock: it pulls away, runs, brakes and stands with its doors open, so the
## boards on the platform can count down to it honestly. Relay passenger boards car two.
const Forge = preload("res://scripts/relay_forge.gd")
const Fittings = preload("res://scripts/relay_platform_kit.gd")
const TrainShell = preload("res://scripts/relay_train_shell.gd")
const Carriage = preload("res://scripts/relay_carriage.gd")
const Finish = preload("res://scripts/relay_finish.gd")
const Works = preload("res://scripts/relay_works.gd")
const Crowd = preload("res://scripts/relay_crowd.gd")
const District = preload("res://scripts/relay_district.gd")
const M_DEG := 66.25                      # metres of track to a degree
const HALF_LINE := 40.0*M_DEG             # trains appear and vanish this far out, past the haze
const STOPS := [-392.,44.,430.]           # metres from the lift: Garden Gate, Kessari Cross, Foundry
const NAMES := ["Garden Gate","Kessari Cross","Foundry"]
const V_MAX := 33.
const PULL := 1.5                         # m/s2, both ways: standing passengers keep their soup
const DWELL := 13.
const TRACK := 3.5                        # each beam's distance from the middle
const DECK := 12.75                       # platform height above the paving
const CAR := 17.6
const HALF := 38.                         # half a platform's length
const SERVICE := 7                        # trainsets per direction
const DOOR := CAR*.5-(CAR-.3)*.24         # second car, rear set of doors
var root: Node3D
var arch
var trains := []                          # [cars, material, way, offset]
var glazing := {}                         # matched glass finish per train, sharing its door phase
var legs := []                            # [start time, from, to, how long, starts here, stops there, top speed]
var round_time := 0.
var boards := []                          # [Label3D, way, stop index]
var sill_light := []                      # one receiver per stop and direction
var _berth:=PackedVector2Array()
var shown := -1

func build(architecture, canyon: Node3D, loading = null):
	arch = architecture
	root = Node3D.new()
	root.name = "Line3"
	canyon.add_child(root)
	_timetable()
	_beams()
	await _stations(loading)
	await _trains(loading)

# ------------------------------------------------------------------ the timetable
func _timetable():
	# One way through, as a list of runs and stands.
	var t := 0.
	var last := -HALF_LINE
	for i in STOPS.size()+1:
		var to: float = STOPS[i] if i<STOPS.size() else HALF_LINE
		var long := to-last
		var starts := i>0
		var stops := i<STOPS.size()
		var ends := float(starts)+float(stops)
		# Two stations close together: the train never gets to full speed between them.
		var v := minf(V_MAX,sqrt(2.*PULL*long/ends))
		var time := (long-v*v/(2.*PULL)*ends)/v+v/PULL*ends
		legs.append([t,last,to,time,starts,stops,v])
		t += time
		if stops:
			legs.append([t,to,to,DWELL,false,false,0.])
			t += DWELL
		last = to
	round_time = t

## Where a train is u seconds into its trip, and how far its doors are open.
func where(u: float) -> Vector2:
	for l in legs:
		if u<l[0]+l[3]:
			var s: float = u-l[0]
			if l[1]==l[2]: return Vector2(l[1],smoothstep(.8,2.2,s)*(1.-smoothstep(DWELL-3.4,DWELL-2.,s)))
			var v: float = l[6]
			var ramp := v/PULL
			var x: float = l[1]
			if l[4]:
				if s<ramp: return Vector2(x+.5*PULL*s*s,0)
				x += .5*v*ramp
				s -= ramp
			var left: float = l[0]+l[3]-u
			if l[5] and left<ramp: return Vector2(l[2]-.5*PULL*left*left,0)
			return Vector2(x+v*s,0)
	return Vector2(HALF_LINE,0)

func next_at(way: int, stop: int, t: float) -> float:
	# Seconds until a train stands at this stop.
	var k := stop if way>0 else STOPS.size()-1-stop
	var due: float = legs[k*2+1][0] if way>0 else _mirror_due(stop)
	var best := 1e9
	for tr in trains:
		if tr[2]!=way: continue
		best = minf(best,fposmod(due-(t+tr[3]),round_time))
	return best

func _mirror_due(stop: int) -> float:
	# The other direction runs the same timetable backwards.
	return round_time-legs[stop*2+1][0]-DWELL

func _place(way: int, u: float) -> Vector2:
	if way>0: return where(u)
	return where(round_time-u)

# ------------------------------------------------------------------ the line
func _beams():
	const X := preload("res://scripts/relay_exterior.gd")
	for s in [-1.,1.]:
		var tube := PackedVector2Array()
		for k in 17:
			var a := TAU*k/16.+PI*.5
			tube.append(Vector2(RingCity.TF-(10.95+.80*sin(a)),430.+s*TRACK+.95*cos(a)))
		var mi := MeshInstance3D.new()
		mi.name = "BeamOut" if s<0. else "BeamIn"
		mi.mesh = X.sweep(tube,Vector2(1,0),deg_to_rad(-39.75),deg_to_rad(39.75),212)
		mi.material_override = Mats.sm("relay_shell",{"passenger_guides":true,"belt":Vector2(0,0),"rails":Vector2(.25,.75),"plate":12.,"flow":240.*-s,"drive":.7,"rail":.04,"carry":1.5,"haze":1.,"energy":Color(.10,.62,1.) if s<0. else Color(1.,.46,.12)})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	# A crosshead on every support, with the bearings the beams ride on.
	var f := Forge.new()
	f.paint(Color(.30,.34,.38),.42,.5)
	f.box(Vector3(0,9.75,0),Vector3(1.5,.7,TRACK*2.+2.2))
	f.box(Vector3(0,9.25,0),Vector3(1.1,.6,TRACK*1.3))
	f.paint(Color(.16,.18,.20),.5,.5)
	for s in [-1.,1.]: f.box(Vector3(0,10.2,s*TRACK),Vector3(1.1,.3,1.5))
	f.paint(Color(1.,.62,.28),.3,0.,5.,Forge.LAMP)
	for s in [-1.,1.]: f.box(Vector3(0,9.4,s*(TRACK+1.05)),Vector3(.7,.10,.10))
	var at := []
	for j in range(-26,27): at.append(RingCity.Tf(j*1.5,RingCity.TF,430))
	Forge.many(root,"Crossheads",f.mesh(),District.art_mat([]),at,[],1500.)

static func _car_mesh(lead: int, panes: Forge = null, loading = null, shade:Forge = null) -> ArrayMesh:
	# The station, seats, door leaves and rider share the old local frame.
	var f := Forge.new(loading,"train_body_optics_%d"%lead)
	var hx := CAR*.5-.15
	var a := -hx+(2.6 if lead<0 else 0.)
	var b := hx-(2.6 if lead>0 else 0.)
	var mid := (a+b)*.5
	var long := b-a
	var doors := [mid-long*.24,mid+long*.24]
	if panes==null:panes=Forge.new()
	panes.paint(Color.BLACK)
	if not f.is_cached() or not panes.is_cached():
		TrainShell.new().build(f,panes,a,b,doors,lead)
		Carriage.fit(f,a,b,doors,lead)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90+lead
	for i in 7:
		var x := a+1.1+i*(long-2.2)/6.
		if absf(x+long*.24)>1.85:
			if rng.randf()<.66:
				var seat:=Vector3(x,.012,1.05)
				Crowd.still(f,seat,0.,rng.randi()%3,Color.from_hsv(rng.randf(),.35,rng.randf_range(.25,.5)),1)
				if shade:Fittings.passenger_contact(shade,seat,0.,true)
			if rng.randf()<.45:
				var pos:=Vector3(x+.5,.012,rng.randf_range(-.5,.2))
				var yaw:=rng.randf()*TAU
				Crowd.still(f,pos,yaw,rng.randi()%4,Color.from_hsv(rng.randf(),.35,rng.randf_range(.25,.5)))
				if shade:Fittings.passenger_contact(shade,pos,yaw,false)
	return f.mesh()

func _trains(loading = null):
	var meshes := {}
	var windows := {}
	var feet := {}
	var touch:=Mats.sm("relay_room_contact")
	for lead:int in [1,0,-1]:
		if loading: await loading.step()
		var panel := Forge.new(loading,"train_glass_optics_%d"%lead)
		var shade:=Forge.new()
		meshes[lead]=_car_mesh(lead,panel,loading,shade)
		if not shade.empty():feet[lead]=shade.mesh()
		windows[lead]=panel.mesh()
	var lamps := []
	for x in [-6.,-2.,2.,6.]: lamps.append([Vector3(x,2.5,0),5.,Color(1.,.84,.62),1.55])
	var guides:=[[Vector3(-7.5,2.56,0),Vector3(7.5,2.56,0),.091,1.52,Color("ffedd4"),1.66]]
	for side:float in [-1.,1.]:
		for pair in [[2.5,.963,.036,.83,1.78],[-.221,1.552,.031,.48,1.51]]:
			guides.append([Vector3(-7.45,pair[0],side*pair[1]),Vector3(7.45,pair[0],side*pair[1]),pair[2],pair[3],Color("97e8ff"),pair[4]])
	for ti in SERVICE*2:
		var mat := Mats.tubes(District.art_mat(lamps,{"wear":.24,"grime":.39,"train_lot":float(ti)}),guides)
		var glass := Finish.material("relay_train_glass",2,{"rain_film":preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg")})
		glazing[mat]=glass
		var cars := []
		for c in 4:
			var mi := MeshInstance3D.new()
			mi.name = "Train%dCar%d" % [ti,c]
			mi.layers |= RingCity.StreetLights.MIRROR
			var lead:=1 if c==0 else (-1 if c==3 else 0)
			mi.mesh = meshes[lead]
			mi.lod_bias=.62
			var pane:=MeshInstance3D.new()
			pane.name="LaminatedGlass"
			pane.mesh=windows[lead]
			pane.material_override=glass
			pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pane.visibility_range_end=115.
			mi.add_child(pane)
			if feet.has(lead):
				var patch:=MeshInstance3D.new()
				patch.name="SoleContacts"
				patch.mesh=feet[lead]
				patch.material_override=touch
				patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				patch.visibility_range_end=24.
				mi.add_child(patch)
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 1500.
			root.add_child(mi)
			cars.append(mi)
		trains.append([cars,mat,1 if ti<SERVICE else -1,round_time*(float(ti%SERVICE)/SERVICE+(.18 if ti>=SERVICE else 0.))+legs[3][0]-6.])

# ------------------------------------------------------------------ the stations
# Recessed route guide against the rear wall. Share the onboard map
# atlas for the station terminal's screen above its scanner and feed slot.
static func _line_guide(f:Forge,p:Vector3):
	var keep:=f.at
	f.at=keep*Transform3D(Basis.IDENTITY,p)
	var z:=Vector3.BACK
	var blue:=Color("7cdfee")
	f.paint(Fittings.FRAME,.39,.22)
	f.bevel(Vector3(0,.074,0),Vector3(1.08,.143,.61),Basis.IDENTITY,.028)
	f.bevel(Vector3(0,1.046,0),Vector3(.982,1.866,.483),Basis.IDENTITY,.053)
	for s:float in [-1.,1.]:
		f.paint(Fittings.STEEL,.38,.51)
		f.bevel(Vector3(.504*s,1.066,.031),Vector3(.052,1.792,.448),Basis.IDENTITY,.009)
		f.paint(Fittings.COPPER,.29,.69)
		f.box(Vector3(.49*s,1.54,.257),Vector3(.016,.743,.012))
	f.paint(Fittings.STEEL,.38,.51)
	f.bevel(Vector3(0,1.929,.265),Vector3(1.036,.069,.246),Basis.IDENTITY,.012)
	f.paint(blue,.33,.09,1.14)
	f.box(Vector3(0,1.891,.339),Vector3(.927,.008,.042))
	District.sign_(f,District.MAP,Vector3(0,1.55,.263),Vector2(.808,.404),Basis.IDENTITY,1.04)
	f.paint(Fittings.STEEL,.37,.54)
	f.bevel(Vector3(0,1.047,.242),Vector3(.924,.302,.141),Basis(Vector3.RIGHT,-.23),.018)
	var console:=Transform3D(Basis(Vector3.RIGHT,-.23),Vector3(0,1.047,.32))
	f.paint(Fittings.FRAME,.36,.23)
	f.bevel(console*Vector3(-.198,0,0),Vector3(.438,.198,.022),console.basis,.004)
	preload("res://scripts/prop_print.gd").display(f,9,console*Vector3(-.198,0,.013),.395,.164,console.basis)
	for i in 3:
		for j in 3:
			var key:=console*Vector3(.097+i*.054,(j-1)*.052,.015)
			f.paint(Fittings.FRAME,.47,.23)
			f.bevel(key,Vector3(.045,.042,.026),console.basis,.004)
			f.paint(blue,.32,.08,.77)
			f.panel(key+console.basis.z*.014,Vector2(.015,.005),console.basis)
	var scan:=console*Vector3(.337,0,.002)
	f.paint(Fittings.FRAME,.35,.31)
	f.rod(scan,scan+console.basis.z*.022,.091,.084,16)
	f.paint(blue,.34,.15,1.15)
	for i in 3:f.ring(scan+console.basis.z*.024,console.basis.z,.024+i*.017,.003,12,4,-1.,1.)
	f.paint(Fittings.STEEL,.36,.46)
	f.bevel(Vector3(0,.562,.244),Vector3(.912,.576,.035),Basis.IDENTITY,.006)
	f.paint(Fittings.FRAME,.49,.18)
	f.bevel(Vector3(0,.72,.266),Vector3(.537,.11,.058),Basis.IDENTITY,.009)
	f.paint(Fittings.COPPER,.32,.69)
	f.box(Vector3(0,.679,.286),Vector3(.502,.016,.097))
	f.paint(blue,.38,.13,.88)
	f.box(Vector3(0,.733,.297),Vector3(.463,.013,.011))
	f.paint(Fittings.FRAME,.46,.14)
	for i in 6:f.panel(Vector3(0,.343+i*.039,.264),Vector2(.778,.018))
	for i in 4:
		var pin:=Vector3(.408 if i%2 else -.408,.3 if i<2 else .803,.262)
		f.paint(Fittings.ALLOY,.29,.71)
		f.rod(pin,pin+z*.007,.013,-1.,8)
	f.at=keep

func _half(side: int, loading = null, shade:Forge = null) -> ArrayMesh:
	# One platform, its canopy and its stair. The other side is the same thing turned round.
	# x along the platform, z 0 at the platform edge, the street side toward -z.
	var f := Forge.new(loading,"platform_optics_%d"%side)
	if not shade:shade=Forge.new()
	_platform_contacts(shade,null if f.is_cached() else f)
	if f.is_cached():return f.mesh()
	var wide := 4.4
	var steel := Color(.30,.34,.38)
	f.paint(Color(.34,.36,.38),.38,.1)
	f.pivot=Vector2(1000.,973.)
	f.box(Vector3(0,DECK-.25,-wide*.5),Vector3(HALF*2.,.5,wide))
	f.pivot=Vector2.INF
	f.paint(Color(.20,.22,.24),.5,.4)
	f.box(Vector3(0,DECK-.75,-wide*.5),Vector3(HALF*2.,.55,1.2))
	# Ribbed soffit with recessed lighting over the concourse, clear of
	# the guideway on the far side of the platform.
	for i in 17:
		var x := -HALF+3.+i*(HALF*2.-6.)/16.
		f.paint(steel,.38,.6)
		f.box(Vector3(x,DECK-.65,-wide*.5),Vector3(.24,.33,wide-.34))
		if i%4==0: continue
		f.paint(District.DARK,.4,.48)
		f.box(Vector3(x,DECK-.83,-wide+.81),Vector3(2.5,.19,.59))
		f.paint(Color(1.,.67,.34),.32,0.,2.36)
		f.box(Vector3(x,DECK-.908,-wide+.61),Vector3(2.24,.104,.26))
	# the edge you stand behind, and the light under your toes
	f.paint(Color(.86,.62,.14),.6)
	f.pivot=Vector2(1000.,974.)
	f.box(Vector3(0,DECK+.004,-.55),Vector3(HALF*2.,.012,.16))
	f.pivot=Vector2.INF
	# Raised traction inserts are in the pedestrian zone, clear of the
	# train doors. Expansion joints break the length of the platform.
	var flat:=Basis(Vector3.RIGHT,-PI*.5)
	for i in 38:
		var seam:=-HALF+2.*i
		f.paint(Fittings.FRAME,.54,.19)
		f.panel(Vector3(seam,DECK+.008,-2.407),Vector2(.019,3.48),flat)
		f.panel(Vector3(seam+.997,DECK+.009,-.309),Vector2(1.979,.185),flat)
		f.paint(Fittings.STEEL,.39,.47)
		for j in 11:
			var at:=Vector3(seam+.098+j*.18,DECK+.012,-.309)
			f.box(at,Vector3(.119,.014,.131))
		f.paint(Fittings.ALLOY,.38,.69)
		for z in [-.73,-3.4]:f.panel(Vector3(seam+.06,DECK+.011,z),Vector2(.03,.061),flat)
		# Twin drainage slits, removable grilles and individual lamp lenses.
		var edge:=Vector3(seam+1.,DECK+.006,-.121)
		f.paint(Fittings.FRAME,.51,.3)
		f.panel(edge,Vector2(1.986,.132),flat)
		for k:float in [-1.,1.]:
			f.paint(Fittings.ALLOY,.4,.61)
			f.panel(edge+Vector3(0,.002,k*.053),Vector2(1.942,.019),flat)
			f.paint(Fittings.STEEL,.48,.42)
			f.panel(edge+Vector3(k*.913,.002,0),Vector2(.103,.089),flat)
		f.paint(Fittings.FRAME,.49,.36)
		f.box(Vector3(seam+1.,DECK-.017,-.03),Vector3(1.966,.048,.062))
		for k:float in [-.478,.478]:
			f.paint(Color("81dfff"),.36,.08,1.87,Forge.LAMP)
			f.panel(Vector3(seam+1.+k,DECK+.008,-.03),Vector2(.915,.041),flat)
	# legs down to the street
	f.paint(steel,.42,.5)
	for i in 5:
		var x := -HALF+3.+i*(HALF*2.-6.)/4.
		f.pipe([Vector3(x,0,-wide+.7),Vector3(x,7.5,-wide+.7),Vector3(x,DECK-.6,-wide*.5)],.26,10)
		f.rod(Vector3(x,0,-wide+.7),Vector3(x,.5,-wide+.7),.55,.36,14)
		for s in [-1.,1.]:
			f.rod(Vector3(x,8.55,-wide+1.02),Vector3(x+s*2.73,DECK-.47,-wide+.9),.21,.15,8,false)
	# canopy: a wing on seven ribs, glazed, with the lamp line at its root
	for i in 9:
		var x := -HALF+2.+i*(HALF*2.-4.)/8.
		f.paint(steel,.42,.5)
		f.pipe([Vector3(x,DECK,-wide+.35),Vector3(x,DECK+2.8,-wide+.30),Vector3(x,DECK+4.4,-wide+1.3),Vector3(x,DECK+5.1,-wide*.25),Vector3(x,DECK+5.0,.6)],.11,8)
	for i in 8:
		var x := -HALF+2.+(i+.5)*(HALF*2.-4.)/8.
		var w := (HALF*2.-4.)/8.-.24
		f.paint(Color(.10,.17,.22),.10,.3)
		f.pivot=Vector2(w*.5,975.)
		f.box(Vector3(x,DECK+4.72,-wide+2.2),Vector3(w,.05,2.1),Basis(Vector3.RIGHT,.34))
		f.box(Vector3(x,DECK+5.14,-.35),Vector3(w,.05,1.9),Basis(Vector3.RIGHT,-.05))
		f.pivot=Vector2.INF
		# Folded glazing bars at the joints between canopy panes.
		f.paint(Fittings.STEEL,.36,.52)
		for k in 5:
			var rib:=x+(k*.25-.5)*(w-.072)
			f.box(Vector3(rib,DECK+4.72,-wide+2.2),Vector3(.062,.087,2.1),Basis(Vector3.RIGHT,.34))
			f.box(Vector3(rib,DECK+5.14,-.35),Vector3(.062,.087,1.9),Basis(Vector3.RIGHT,-.05))
		Fittings.canopy(f,Vector3(x,DECK+4.83,-wide*.38),w)
		# back screens: map, notices, a picture of somewhere with weather
		var cell: int = [side,District.MAP,District.OXYGEN,District.CROSS,District.RINSE,District.MAP,District.COLA,District.GAP][i]
		Fittings.sign_mount(f,Vector3(x,DECK,-wide+.29))
		Fittings.lightbox(f,cell,Vector3(x,DECK+1.85,-wide+.42),Vector2(3.4,1.7),Basis.IDENTITY,1.15)
		# Keep alternating stop names. Each reverse face between them now
		# has a different photograph, with a second set across the tracks.
		var ads:=[District.OUTBOUND,District.RACER,District.SEEDS,District.CLOTH] if side==District.SIDE_A else [District.FRUIT,District.NOODLE,District.OXYGEN,District.COLA]
		var reverse:int=District.CROSS if i%2==0 else ads[i>>1]
		Fittings.lightbox(f,reverse,Vector3(x,DECK+1.85,-wide+.16),Vector2(3.4,1.7),Basis(Vector3.UP,PI),1.0)
	f.paint(steel,.42,.5)
	Works.railing(f,Vector3(-HALF+3.4,DECK,-wide+.15),Vector3(HALF,DECK,-wide+.15),1.1,3.)
	Fittings.shoes(f,Vector3(-HALF+3.4,DECK,-wide+.15),Vector3(HALF,DECK,-wide+.15),1.1,3.)
	f.paint(steel,.42,.5)
	for x in [HALF-.05]: Works.railing(f,Vector3(x,DECK,-wide+.15),Vector3(x,DECK,-1.2),1.1,1.5)
	# name over the street, big enough to steer by
	Fittings.lightbox(f,District.CROSS,Vector3(-HALF+13.,DECK-2.6,-wide-.2),Vector2(7.2,3.6),Basis(Vector3.UP,PI),1.5)
	f.paint(steel,.42,.5)
	for x in [-HALF+10.4,-HALF+15.6]: f.rod(Vector3(x,DECK-.4,-wide+.1),Vector3(x,DECK-1.,-wide-.1),.05,.05,6)
	# benches, and people who have just missed one
	for x in [-24.,-16.4,-8.,0.,8.,24.]:
		Fittings.bench(f,Vector3(x,DECK,-wide+1.1),3.,.46,.5,true)
	for x in [-28.,28.]:_line_guide(f,Vector3(x,DECK,-3.622))
	# the stair, at the -x end: a flight, a landing, a flight
	var run := 22.
	var steps := 64
	for i in steps:
		var u := (i+.5)/steps
		f.paint(Color(.30,.32,.34),.5,.2)
		f.box(Vector3(-HALF-run+run*u,DECK*u-.10,-wide*.5-.55),Vector3(run/steps+.02,.20,3.))
		var toe:=Vector3(-HALF-run+run*(u-.5/steps),DECK*u,-wide*.5-.55)
		f.paint(Fittings.FRAME,.67,.08)
		for j in 3:f.panel(toe+Vector3(.066+j*.066,.004,0),Vector2(.023,2.876),flat)
		f.paint(Fittings.COPPER,.41,.53)
		f.box(toe+Vector3(.008,.003,0),Vector3(.033,.013,2.973))
		if i%4==0:
			f.paint(Color(.30,.85,1.),.3,0.,2.2,Forge.LAMP)
			f.box(Vector3(-HALF-run+run*(u-.5/steps),DECK*u-.02,-wide*.5-.55),Vector3(.03,.04,2.8))
	f.paint(Color(.24,.27,.30),.45,.4)
	for s in [-1.55,1.55]:
		Fittings.shoes(f,Vector3(-HALF-run,0,-wide*.5-.55+s),Vector3(-HALF,DECK,-wide*.5-.55+s),1.05,2.29)
		f.paint(Color(.24,.27,.30),.45,.4)
		f.box(Vector3(-HALF-run*.5,DECK*.5-.32,-wide*.5-.55+s),Vector3(Vector2(run,DECK).length()+.2,.6,.12),Basis(Vector3(0,0,1),atan2(DECK,run)))
		for h in [.55,1.05]: f.rod(Vector3(-HALF-run,h,-wide*.5-.55+s),Vector3(-HALF,DECK+h,-wide*.5-.55+s),.03,.03,6,false)
		for i in 12: f.rod(Vector3(-HALF-run+run*i/11.,DECK*i/11.,-wide*.5-.55+s),Vector3(-HALF-run+run*i/11.,DECK*i/11.+1.05,-wide*.5-.55+s),.025,.025,5,false)
	f.paint(steel,.42,.5)
	f.pipe([Vector3(-HALF-9.,0,-wide*.5-.55),Vector3(-HALF-9.,6.9,-wide*.5-.55)],.24,10)
	Fittings.lightbox(f,side,Vector3(-HALF-run+.4,3.0,-wide*.5-2.6),Vector2(2.6,1.3),Basis(Vector3.UP,-PI*.5),1.5)
	f.paint(steel,.42,.5)
	f.rod(Vector3(-HALF-run+.5,0,-wide*.5-2.6),Vector3(-HALF-run+.5,3.6,-wide*.5-2.6),.06,.06,8)
	# the lift for everyone who is not taking the stairs: the car and controls live in relay_passenger
	f.paint(steel,.42,.5)
	for q in [[-1.1,-1.1],[1.1,-1.1],[-1.1,1.1],[1.1,1.1]]: f.rod(Vector3(HALF+1.6+q[0],0,-wide*.5+q[1]),Vector3(HALF+1.6+q[0],DECK+3.6,-wide*.5+q[1]),.07,.07,6)
	for y in [3.4,6.8,10.2,DECK+3.5]:
		for t in 4: f.box(Vector3(HALF+1.6,y,-wide*.5)+Basis(Vector3.UP,t*PI*.5)*Vector3(0,0,1.1),Vector3(2.2,.10,.08),Basis(Vector3.UP,t*PI*.5))
	return f.mesh()

static func _platform_contacts(shade:Forge,f:Forge):
	# The baked crowd and the contact pass consume the same seed, including
	# on a cache hit when only the receiver pass needs to be recreated.
	var rng:=RandomNumberGenerator.new()
	rng.seed=303
	for i in 5:
		var seated:=Vector3(-24.7+i*12.3-(i%2)*4.,DECK+.003,-3.38)
		var cloth:=Color.from_hsv(rng.randf(),.35,.40)
		if f:Crowd.still(f,seated,PI,i%3,cloth,1)
		Fittings.passenger_contact(shade,seated,PI,true)
	for i in 13:
		var x:=rng.randf_range(-33.,33.)
		if absf(x-DOOR)<2.4:continue
		var p:=Vector3(x,DECK+.003,rng.randf_range(-2.2,-.95))
		var yaw:=PI+rng.randf_range(-.7,.7)
		var cloth:=Color.from_hsv(rng.randf(),.35,rng.randf_range(.25,.5))
		if f:Crowd.still(f,p,yaw,i%4,cloth)
		Fittings.passenger_contact(shade,p,yaw,false)
	for x in [-24.,-16.4,-8.,0.,8.,24.]:
		var base:=Vector3(x,DECK+.003,-3.3)
		shade.support_patch(base,Vector2(2.83,.47),Fittings.FLOOR,.38,.33,.46,Fittings.FRAME)
		for dx:float in [-1.23,1.23]:
			shade.support_patch(base+Vector3.RIGHT*dx,Vector2(.195,.426),Fittings.FLOOR,.088,.77,.18,Fittings.FRAME)
	for x in [-28.,28.]:
		shade.support_patch(Vector3(x,DECK+.004,-3.622),Vector2(1.079,.605),Fittings.FLOOR,.271,.68,.12,Fittings.FRAME)
	for i in 8:
		for dx:float in [-1.19,1.19]:
			shade.support_patch(Vector3(-31.5+i*9.+dx,DECK+.003,-4.11),Vector2(.24,.23),Fittings.FLOOR,.133,.68,.25,Fittings.FRAME)

func _stations(loading = null):
	var lamps := []
	for x in [-31.5,-13.5,13.5,31.5]: lamps.append([Vector3(x,DECK+4.73,-1.67),14.,Color(1.,.83,.61),1.91])
	lamps.append([Vector3(-HALF-11.,9.5,-2.7),15.,Color(.6,.85,1.),2.2])
	lamps.append([Vector3(-HALF-19.,4.,-2.7),9.,Color(.6,.85,1.),2.])
	lamps.append([Vector3(-20.,6.,-9.),18.,Color(.55,.82,1.),1.6])
	lamps.append([Vector3(20.,6.,-9.),18.,Color(1.,.62,.35),1.6])
	var at := [[],[]]
	for i in STOPS.size():
		for s in [1.,-1.]:
			var f := District.street(STOPS[i],430.,0. if s>0. else PI)*Transform3D(Basis.IDENTITY,Vector3(0,0,-TRACK-1.62))
			at[0 if s>0. else 1].append(f)
			_solid(f)
			_board(f,i,1 if s>0. else -1)
			var fixtures = root.get_parent().get_parent().lamps
			# The rim and the underside serve separate levels.
			for x in [-30.,-18.,-6.,6.,18.,30.]:
				fixtures.mount(2, f, Vector3(x,DECK+4.62,-1.64), Vector3(x+.89,DECK,-2.71),
					Color("ffdfbc"), 7.44, 8.3, 55., .127, .065)
			for rib: int in [2, 6, 10, 14]:
				var x := -HALF+3.+rib*(HALF*2.-6.)/16.
				fixtures.mount(2, f, Vector3(x,DECK-1.01,-3.79),Vector3(x+1.8,.1,-6.6),
					Color("ffca91"), 20.2, 20., 51., .254, .163)
	var contact:=Mats.sm("relay_room_contact")
	for s in 2:
		if loading: await loading.step()
		var shade:=Forge.new()
		var platform := _half([District.SIDE_A,District.SIDE_B][s],loading,shade)
		Forge.many(root,"DeckContacts",shade.mesh(),contact,at[s],[],61.)
		for i in STOPS.size():
			# Stations were already separate spatial batches. Share geometry
			# but give each platform its own train offset and door aperture.
			var mat:=District.art_mat(lamps,{"lamp_soft":.035,"wear":.32,"train_lot":100.+s})
			Mats.tubes(mat,[
				[Vector3(-36.,DECK+4.75,-1.67),Vector3(36.,DECK+4.75,-1.67),.073,1.74,Color("ffedd4"),2.17],
				[Vector3(-38.,DECK+.047,-.03),Vector3(38.,DECK+.047,-.03),.023,.55,Color("70dfff"),2.81],
				[Vector3(-28.5,DECK-3.67,-4.73),Vector3(-21.5,DECK-3.67,-4.73),.054,1.06,Color("85daff"),.74]])
			sill_light.append([mat,1 if s==0 else -1,STOPS[i],Vector2(128.,0.)])
			Forge.many(root,["PlatformsA","PlatformsB"][s]+str(i),platform,mat,[at[s][i]],[],900.,true,0.,93.,&"street_reflector")
	_berth.resize(sill_light.size())

func _solid(f: Transform3D):
	arch.frame = f
	arch.block(Vector3(0,DECK-.5,-2.2),Vector3(HALF*2.,1.,4.4),"metal")
	arch.block(Vector3(HALF*.045,DECK+1.2,-4.3),Vector3(HALF*2.-3.6,2.4,.2),"metal")
	arch.block(Vector3(HALF+.1,DECK+1.2,-2.2),Vector3(.3,2.4,4.4),"metal")
	arch.block(Vector3(0,DECK+1.2,.35),Vector3(HALF*2.,2.6,.3),"metal")        # nobody walks off the edge
	for i in 5: arch.block(Vector3(-HALF+3.+i*(HALF*2.-6.)/4.,3.5,-3.7),Vector3(.7,7.,.7),"metal")
	arch.block(Vector3(HALF+1.6,2.5,-2.2),Vector3(2.4,5.,2.4),"metal")
	var run := 22.
	var turn := Basis(Vector3(0,0,1),atan2(DECK,run))
	var keep: Transform3D = arch.frame
	var long := Vector2(run,DECK).length()
	arch.frame = keep*Transform3D(turn,Vector3(-HALF-run*.5,DECK*.5,-2.75))
	arch.block(Vector3(0,-.25,0),Vector3(long+.4,.5,3.),"metal")
	for s in [-1.6,1.6]: arch.block(Vector3(0,.6,s),Vector3(long,1.3,.12),"metal")
	arch.frame = Transform3D.IDENTITY

func _board(f: Transform3D, stop: int, way: int):
	for x in [-14.,14.]:
		for face in [0.,PI]:
			var l := Label3D.new()
			l.font = Kit.Type.DATA
			l.font_size = 96
			l.pixel_size = .00268
			l.outline_size = 0
			l.modulate = Color("ffbb58")
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.line_spacing = -4
			l.visibility_range_end = 60.
			l.transform = f*Transform3D(Basis(Vector3.UP,PI*.5+face),Vector3(x+(.063 if face==0. else -.063),DECK+3.55,-1.9))
			Kit.Type.apply(l,"led")
			root.add_child(l)
			boards.append([l,way,stop])
	var g := Forge.new()
	for x in [-14.,14.]:
		var mid:=Vector3(x,DECK+3.55,-1.9)
		g.paint(Color(.03,.035,.04),.4,.4)
		g.bevel(mid,Vector3(.12,1.0,2.9),Basis.IDENTITY,.024)
		for side:float in [-1.,1.]:
			g.paint(Fittings.STEEL,.39,.63)
			g.bevel(mid+Vector3(0,.501*side,0),Vector3(.157,.055,2.925),Basis.IDENTITY,.01)
			g.bevel(mid+Vector3(0,0,1.45*side),Vector3(.157,1.014,.057),Basis.IDENTITY,.01)
			g.paint(Fittings.COPPER,.36,.71)
			g.rod(mid+Vector3(0,.509,1.1*side),mid+Vector3(0,.607,1.1*side),.086,.056,12)
			g.paint(Color("83dfee"),.33,.08,.87)
			g.box(mid+Vector3(0,-.534,side*.932),Vector3(.057,.012,.742))
		g.paint(Color(.3,.33,.36),.45,.5)
		for z in [-1.1,1.1]: g.rod(Vector3(x,DECK+4.,-1.9+z),Vector3(x,DECK+4.9,-1.9+z),.03,.03,6)
	var mi := g.place(root,"BoardCases",District.art_mat([]),160.)
	mi.transform = f

# ------------------------------------------------------------------ per frame
func tick(t: float):
	_berth.fill(Vector2(128.,0.))
	for tr in trains:
		var way: int = tr[2]
		var now := _place(way,fposmod(t+tr[3],round_time))
		for i in sill_light.size():
			var slot:Array=sill_light[i]
			if way!=slot[1]:continue
			var dx:float=way*(now.x-slot[2])
			if absf(dx)<absf(_berth[i].x):_berth[i]=Vector2(dx,now.y)
		tr[1].set_shader_parameter("door",now.y)
		glazing[tr[1]].set_shader_parameter("door",now.y)
		for c in 4:
			var x := now.x+way*(1.5-c)*CAR
			var f := RingCity.Tf(x/M_DEG,RingCity.TF-RingCity.PAVING-DECK,430.-way*TRACK)
			if way<0: f.basis = f.basis*Basis(Vector3.UP,PI)
			tr[0][c].transform = f
	for i in sill_light.size():
		if sill_light[i][3]!=_berth[i]:
			sill_light[i][3]=_berth[i]
			sill_light[i][0].set_shader_parameter("berth",_berth[i])
	var beat := int(t)
	if beat==shown: return
	shown = beat
	for b in boards:
		var s := next_at(b[1],b[2],t)
		var standing := false
		for tr in trains:
			if tr[2]==b[1] and _place(b[1],fposmod(t+tr[3],round_time)).y>.01 and absf(_place(b[1],fposmod(t+tr[3],round_time)).x-STOPS[b[2]])<1.: standing = true
		var way_name := "SPINWARD" if b[1]>0 else "ANTISPIN"
		Kit.Type.update(b[0],"LINE 3  %s\n%s" % [way_name,"boarding now" if standing else "next train  %d:%02d" % [int(s)/60,int(s)%60]])
