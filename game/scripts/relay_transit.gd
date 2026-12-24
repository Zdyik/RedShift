extends RefCounted
## Line 3: two beams down the middle of the trade canyon, one each way, and the stations on them.
## A train is worked out from the clock: it pulls away, runs, brakes and stands with its doors open, so the
## boards on the platform can count down to it honestly. Relay passenger boards car two.
const Forge = preload("res://scripts/relay_forge.gd")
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
var legs := []                            # [start time, from, to, how long, starts here, stops there, top speed]
var round_time := 0.
var boards := []                          # [Label3D, way, stop index]
var shown := -1

func build(architecture, canyon: Node3D):
	arch = architecture
	root = Node3D.new()
	root.name = "Line3"
	canyon.add_child(root)
	_timetable()
	_beams()
	_stations()
	_trains()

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
		mi.material_override = Mats.sm("relay_shell",{"belt":Vector2(0,0),"rails":Vector2(.25,.75),"plate":12.,"flow":240.*-s,"drive":.7,"rail":.04,"carry":1.5,"haze":1.,"energy":Color(.10,.62,1.) if s<0. else Color(1.,.46,.12)})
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

static func _car_mesh(lead: int) -> ArrayMesh:
	# lead: 1 has the nose, -1 the tail, 0 neither. Travel is +x and the doors are on -z.
	# Sill, posts and roof are separate, so you look in at the people through real openings.
	var f := Forge.new()
	var hx := CAR*.5-.15
	var white := Color(.66,.70,.74)
	var a := -hx+(2.6 if lead<0 else 0.)
	var b := hx-(2.6 if lead>0 else 0.)
	var mid := (a+b)*.5
	var long := b-a
	f.paint(white,.28,.35)
	f.box(Vector3(mid,-.45,0),Vector3(long,.55,2.7))
	for s in [-1.,1.]:
		f.box(Vector3(mid,-.08,s*1.47),Vector3(long,.62,.14),Basis(Vector3.RIGHT,s*.10))
		f.box(Vector3(mid,2.62,s*1.36),Vector3(long,.50,.14),Basis(Vector3.RIGHT,-s*.42))
	f.box(Vector3(mid,2.86,0),Vector3(long,.14,2.5))
	f.paint(Color(.20,.22,.25),.45,.5)
	f.box(Vector3(mid,-.90,0),Vector3(long*.92,.5,1.9))
	f.box(Vector3(mid,3.02,0),Vector3(long*.6,.22,1.5))
	f.paint(Color(.30,.31,.33),.55,.1)
	f.box(Vector3(mid,-.02,0),Vector3(long,.06,2.8))
	# ceiling light and grab rails
	f.paint(Color(1.,.90,.74),.3,0.,2.6,Forge.LAMP)
	for s in [-1.,1.]: f.box(Vector3(mid,2.72,s*.62),Vector3(long-.6,.05,.10))
	f.paint(Color(.80,.60,.20),.3,.7)
	for s in [-1.,1.]: f.rod(Vector3(a+.3,2.15,s*.72),Vector3(b-.3,2.15,s*.72),.018,.018,5,false)
	# posts, with doors in two places on the platform side
	var doors := [mid-long*.24,mid+long*.24]
	f.paint(Color(.14,.16,.19),.3,.4)
	var n := int(long/1.45)
	for i in n+1:
		var x := a+long*i/n
		if lead!=0 or absf(x-doors[0])>.66:
			f.box(Vector3(x,1.34,1.46),Vector3(.10,2.3,.10))
		if absf(x-doors[0])<1.0 or absf(x-doors[1])<1.0: continue
		f.box(Vector3(x,1.34,-1.46),Vector3(.10,2.3,.10))
	for d in doors:
		f.paint(Color(.95,.70,.16),.4,.2)
		for s in [-1.,1.]: f.box(Vector3(d+s*.98,1.2,-1.47),Vector3(.10,2.4,.12))
		for s in [-1.,1.]:
			f.pivot = Vector2(s*.80,0)
			f.paint(Color(.50,.54,.58),.25,.6,0.,Forge.DOOR)
			f.box(Vector3(d+s*.46,.42,-1.52),Vector3(.90,.86,.05))
			f.box(Vector3(d+s*.46,2.28,-1.52),Vector3(.90,.18,.05))
			for q in [-.41,.41]: f.box(Vector3(d+s*.46+q,1.4,-1.52),Vector3(.08,1.6,.05))
			f.pivot = Vector2.INF
	# benches and whoever got one
	f.paint(Color(.10,.30,.42),.65)
	for s in [-1.,1.]:
		if s>0.: f.box(Vector3(mid,.45,1.12),Vector3(long-1.2,.12,.48))
		else: f.box(Vector3(mid,.45,-1.12),Vector3(long*.26,.12,.48))
	var rng := RandomNumberGenerator.new()
	rng.seed = 90+lead
	for i in 7:
		var x := a+1.1+i*(long-2.2)/6.
		if absf(x+long*.24)>1.85:
			if rng.randf()<.66: Crowd.still(f,Vector3(x,.0,1.05),0.,rng.randi()%3,Color.from_hsv(rng.randf(),.35,rng.randf_range(.25,.5)),1)
			if rng.randf()<.45: Crowd.still(f,Vector3(x+.5,.02,rng.randf_range(-.5,.2)),rng.randf()*TAU,rng.randi()%4,Color.from_hsv(rng.randf(),.35,rng.randf_range(.25,.5)))
	# running colours: a line of light that chases the way the train goes
	f.paint(Color(.20,.80,1.),.3,0.,2.6,Forge.CHASE)
	for s in [-1.,1.]: f.box(Vector3(mid,-.42,s*1.40),Vector3(long,.06,.03))
	if lead!=0:
		var x0 := b if lead>0 else a
		f.paint(white,.24,.4)
		f.at = Transform3D(Basis(Vector3(0,0,-1),PI*.5*lead)*Basis.from_scale(Vector3(1.95,1.,1.44)),Vector3(x0,1.03,0))
		f.turned(Vector3.ZERO,[Vector2(1.,0),Vector2(.985,.7),Vector2(.90,1.5),Vector2(.70,2.2),Vector2(.40,2.6),Vector2(0,2.72)],26)
		f.paint(Color(.02,.03,.05),.07,.3)
		f.at = Transform3D(Basis(Vector3(0,0,-1),PI*.5*lead)*Basis.from_scale(Vector3(1.30,1.,1.22)),Vector3(x0+lead*.12,1.50,0))
		f.turned(Vector3.ZERO,[Vector2(1.,.55),Vector2(.95,1.4),Vector2(.76,2.05),Vector2(.42,2.5),Vector2(0,2.66)],22)
		f.at = Transform3D.IDENTITY
		f.paint(Color(.94,.97,1.) if lead>0 else Color(1.,.12,.06),.3,0.,9. if lead>0 else 5.,Forge.LAMP)
		for s in [-1.,1.]: f.ball(Vector3(x0+lead*2.12,.42,s*.72),Vector3(.16,.09,.30),10,6)
	return f.mesh()

func _trains():
	var meshes := {1:_car_mesh(1),0:_car_mesh(0),-1:_car_mesh(-1)}
	var lamps := []
	for x in [-6.,-2.,2.,6.]: lamps.append([Vector3(x,2.5,0),5.,Color(1.,.86,.66),2.2])
	for ti in SERVICE*2:
		var mat := District.art_mat(lamps,{"wear":.15,"grime":.35})
		var cars := []
		for c in 4:
			var mi := MeshInstance3D.new()
			mi.name = "Train%dCar%d" % [ti,c]
			mi.mesh = meshes[1 if c==0 else (-1 if c==3 else 0)]
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 1500.
			root.add_child(mi)
			cars.append(mi)
		trains.append([cars,mat,1 if ti<SERVICE else -1,round_time*(float(ti%SERVICE)/SERVICE+(.18 if ti>=SERVICE else 0.))+legs[3][0]-6.])

# ------------------------------------------------------------------ the stations
func _half(side: int) -> ArrayMesh:
	# One platform, its canopy and its stair. The other side is the same thing turned round.
	# x along the platform, z 0 at the platform edge, the street side toward -z.
	var f := Forge.new()
	var wide := 4.4
	var steel := Color(.30,.34,.38)
	f.paint(Color(.34,.36,.38),.38,.1)
	f.box(Vector3(0,DECK-.25,-wide*.5),Vector3(HALF*2.,.5,wide))
	f.paint(Color(.20,.22,.24),.5,.4)
	f.box(Vector3(0,DECK-.75,-wide*.5),Vector3(HALF*2.,.55,1.2))
	# the edge you stand behind, and the light under your toes
	f.paint(Color(.86,.62,.14),.6)
	f.box(Vector3(0,DECK+.004,-.55),Vector3(HALF*2.,.012,.16))
	f.paint(Color(.30,.85,1.),.3,0.,2.4,Forge.LAMP)
	f.box(Vector3(0,DECK-.02,-.03),Vector3(HALF*2.,.05,.05))
	# legs down to the street
	f.paint(steel,.42,.5)
	for i in 5:
		var x := -HALF+3.+i*(HALF*2.-6.)/4.
		f.pipe([Vector3(x,0,-wide+.7),Vector3(x,7.5,-wide+.7),Vector3(x,DECK-.6,-wide*.5)],.26,10)
		f.rod(Vector3(x,0,-wide+.7),Vector3(x,.5,-wide+.7),.55,.36,14)
	# canopy: a wing on seven ribs, glazed, with the lamp line at its root
	for i in 9:
		var x := -HALF+2.+i*(HALF*2.-4.)/8.
		f.paint(steel,.42,.5)
		f.pipe([Vector3(x,DECK,-wide+.35),Vector3(x,DECK+2.8,-wide+.30),Vector3(x,DECK+4.4,-wide+1.3),Vector3(x,DECK+5.1,-wide*.25),Vector3(x,DECK+5.0,.6)],.11,8)
	for i in 8:
		var x := -HALF+2.+(i+.5)*(HALF*2.-4.)/8.
		var w := (HALF*2.-4.)/8.-.24
		f.paint(Color(.10,.17,.22),.10,.3)
		f.box(Vector3(x,DECK+4.72,-wide+2.2),Vector3(w,.05,2.1),Basis(Vector3.RIGHT,.34))
		f.box(Vector3(x,DECK+5.14,-.35),Vector3(w,.05,1.9),Basis(Vector3.RIGHT,-.05))
		f.paint(Color(1.,.90,.74),.3,0.,3.2,Forge.LAMP)
		f.box(Vector3(x,DECK+4.86,-wide*.38),Vector3(w,.05,.12))
		# back screens: map, notices, a picture of somewhere with weather
		var cell: int = [side,District.MAP,District.OXYGEN,District.CROSS,District.RINSE,District.MAP,District.COLA,District.GAP][i]
		District.sign_(f,cell,Vector3(x,DECK+1.85,-wide+.42),Vector2(3.4,1.7),Basis.IDENTITY,1.15)
		District.sign_(f,District.CROSS if i%2==0 else District.OUTBOUND,Vector3(x,DECK+1.85,-wide+.16),Vector2(3.4,1.7),Basis(Vector3.UP,PI),1.0)
	f.paint(steel,.42,.5)
	Works.railing(f,Vector3(-HALF+3.4,DECK,-wide+.15),Vector3(HALF,DECK,-wide+.15),1.1,3.)
	for x in [HALF-.05]: Works.railing(f,Vector3(x,DECK,-wide+.15),Vector3(x,DECK,-1.2),1.1,1.5)
	# name over the street, big enough to steer by
	District.sign_(f,District.CROSS,Vector3(-HALF+13.,DECK-2.6,-wide-.2),Vector2(7.2,3.6),Basis(Vector3.UP,PI),1.5)
	f.paint(steel,.42,.5)
	for x in [-HALF+10.4,-HALF+15.6]: f.rod(Vector3(x,DECK-.4,-wide+.1),Vector3(x,DECK-1.,-wide-.1),.05,.05,6)
	# benches, and people who have just missed one
	f.paint(Color(.42,.29,.18),.5)
	for x in [-24.,-8.,8.,24.]:
		f.box(Vector3(x,DECK+.46,-wide+1.1),Vector3(3.,.08,.46))
		for s in [-1.2,1.2]: f.box(Vector3(x+s,DECK+.23,-wide+1.1),Vector3(.08,.44,.4))
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	for i in 5: Crowd.still(f,Vector3(-24.7+i*12.3-(i%2)*4.,DECK+.02,-wide+1.02),PI,i%3,Color.from_hsv(rng.randf(),.35,.40),1)
	for i in 13:
		var x := rng.randf_range(-33.,33.)
		if absf(x-DOOR)<2.4:continue
		Crowd.still(f,Vector3(x,DECK,rng.randf_range(-2.2,-.95)),PI+rng.randf_range(-.7,.7),i%4,Color.from_hsv(rng.randf(),.35,rng.randf_range(.25,.5)))
	# the stair, at the -x end: a flight, a landing, a flight
	var run := 22.
	var steps := 64
	for i in steps:
		var u := (i+.5)/steps
		f.paint(Color(.30,.32,.34),.5,.2)
		f.box(Vector3(-HALF-run+run*u,DECK*u-.10,-wide*.5-.55),Vector3(run/steps+.02,.20,3.))
		if i%4==0:
			f.paint(Color(.30,.85,1.),.3,0.,2.2,Forge.LAMP)
			f.box(Vector3(-HALF-run+run*(u-.5/steps),DECK*u-.02,-wide*.5-.55),Vector3(.03,.04,2.8))
	f.paint(Color(.24,.27,.30),.45,.4)
	for s in [-1.55,1.55]:
		f.box(Vector3(-HALF-run*.5,DECK*.5-.32,-wide*.5-.55+s),Vector3(Vector2(run,DECK).length()+.2,.6,.12),Basis(Vector3(0,0,1),atan2(DECK,run)))
		for h in [.55,1.05]: f.rod(Vector3(-HALF-run,h,-wide*.5-.55+s),Vector3(-HALF,DECK+h,-wide*.5-.55+s),.03,.03,6,false)
		for i in 12: f.rod(Vector3(-HALF-run+run*i/11.,DECK*i/11.,-wide*.5-.55+s),Vector3(-HALF-run+run*i/11.,DECK*i/11.+1.05,-wide*.5-.55+s),.025,.025,5,false)
	f.paint(steel,.42,.5)
	f.pipe([Vector3(-HALF-9.,0,-wide*.5-.55),Vector3(-HALF-9.,6.9,-wide*.5-.55)],.24,10)
	District.sign_(f,side,Vector3(-HALF-run+.4,3.0,-wide*.5-2.6),Vector2(2.6,1.3),Basis(Vector3.UP,-PI*.5),1.5)
	f.paint(steel,.42,.5)
	f.rod(Vector3(-HALF-run+.5,0,-wide*.5-2.6),Vector3(-HALF-run+.5,3.6,-wide*.5-2.6),.06,.06,8)
	# the lift for everyone who is not taking the stairs: the car and controls live in relay_passenger
	f.paint(steel,.42,.5)
	for q in [[-1.1,-1.1],[1.1,-1.1],[-1.1,1.1],[1.1,1.1]]: f.rod(Vector3(HALF+1.6+q[0],0,-wide*.5+q[1]),Vector3(HALF+1.6+q[0],DECK+3.6,-wide*.5+q[1]),.07,.07,6)
	for y in [3.4,6.8,10.2,DECK+3.5]:
		for t in 4: f.box(Vector3(HALF+1.6,y,-wide*.5)+Basis(Vector3.UP,t*PI*.5)*Vector3(0,0,1.1),Vector3(2.2,.10,.08),Basis(Vector3.UP,t*PI*.5))
	return f.mesh()

func _stations():
	var lamps := []
	for x in [-30.,-10.,10.,30.]: lamps.append([Vector3(x,DECK+4.3,-1.8),16.,Color(1.,.88,.70),2.6])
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
			for x in [-22.,22.]: _lamp(f*Vector3(x,DECK+3.6,-1.4),Color(1.,.88,.70),13.)
			_lamp(f*Vector3(0,7.6,-3.),Color(.62,.84,1.),17.)
	for s in 2: Forge.many(root,["PlatformsA","PlatformsB"][s],_half([District.SIDE_A,District.SIDE_B][s]),District.art_mat(lamps,{"lamp_soft":.03,"wear":.25}),at[s],[],900.)

func _lamp(at: Vector3, tint: Color, reach: float):
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = tint
	l.light_energy = 1.8
	l.light_volumetric_fog_energy = .15
	l.omni_range = reach
	l.omni_attenuation = 1.1
	l.light_specular = .10
	l.light_cull_mask = RingCity.MASK
	l.distance_fade_enabled = true
	l.distance_fade_begin = 70.
	l.distance_fade_length = 25.
	root.add_child(l)

func _solid(f: Transform3D):
	arch.frame = f
	arch.block(Vector3(0,DECK-.5,-2.2),Vector3(HALF*2.,1.,4.4))
	arch.block(Vector3(HALF*.045,DECK+1.2,-4.3),Vector3(HALF*2.-3.6,2.4,.2))
	arch.block(Vector3(HALF+.1,DECK+1.2,-2.2),Vector3(.3,2.4,4.4))
	arch.block(Vector3(0,DECK+1.2,.35),Vector3(HALF*2.,2.6,.3))        # nobody walks off the edge
	for i in 5: arch.block(Vector3(-HALF+3.+i*(HALF*2.-6.)/4.,3.5,-3.7),Vector3(.7,7.,.7))
	arch.block(Vector3(HALF+1.6,2.5,-2.2),Vector3(2.4,5.,2.4))
	var run := 22.
	var turn := Basis(Vector3(0,0,1),atan2(DECK,run))
	var keep: Transform3D = arch.frame
	var long := Vector2(run,DECK).length()
	arch.frame = keep*Transform3D(turn,Vector3(-HALF-run*.5,DECK*.5,-2.75))
	arch.block(Vector3(0,-.25,0),Vector3(long+.4,.5,3.))
	for s in [-1.6,1.6]: arch.block(Vector3(0,.6,s),Vector3(long,1.3,.12))
	arch.frame = Transform3D.IDENTITY

func _board(f: Transform3D, stop: int, way: int):
	for x in [-14.,14.]:
		for face in [0.,PI]:
			var l := Label3D.new()
			l.font = load("res://assets/fonts/mono_500.woff2")
			l.font_size = 64
			l.pixel_size = .0036
			l.outline_size = 0
			l.modulate = Color(1.,.72,.30)*1.5
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.line_spacing = -4
			l.visibility_range_end = 60.
			l.transform = f*Transform3D(Basis(Vector3.UP,PI*.5+face),Vector3(x+(.075 if face==0. else -.075),DECK+3.55,-1.9))
			root.add_child(l)
			boards.append([l,way,stop])
	var g := Forge.new()
	for x in [-14.,14.]:
		g.paint(Color(.03,.035,.04),.4,.4)
		g.box(Vector3(x,DECK+3.55,-1.9),Vector3(.12,1.0,2.9))
		g.paint(Color(.3,.33,.36),.45,.5)
		for z in [-1.1,1.1]: g.rod(Vector3(x,DECK+4.,-1.9+z),Vector3(x,DECK+4.9,-1.9+z),.03,.03,6)
	var mi := g.place(root,"BoardCases",District.art_mat([]),160.)
	mi.transform = f

# ------------------------------------------------------------------ per frame
func tick(t: float):
	for tr in trains:
		var way: int = tr[2]
		var now := _place(way,fposmod(t+tr[3],round_time))
		tr[1].set_shader_parameter("door",now.y)
		for c in 4:
			var x := now.x+way*(1.5-c)*CAR
			var f := RingCity.Tf(x/M_DEG,RingCity.TF-RingCity.PAVING-DECK,430.-way*TRACK)
			if way<0: f.basis = f.basis*Basis(Vector3.UP,PI)
			tr[0][c].transform = f
	var beat := int(t)
	if beat==shown: return
	shown = beat
	for b in boards:
		var s := next_at(b[1],b[2],t)
		var standing := false
		for tr in trains:
			if tr[2]==b[1] and _place(b[1],fposmod(t+tr[3],round_time)).y>.01 and absf(_place(b[1],fposmod(t+tr[3],round_time)).x-STOPS[b[2]])<1.: standing = true
		var way_name := "SPINWARD" if b[1]>0 else "ANTISPIN"
		b[0].text = "LINE 3  %s\n%s" % [way_name,"boarding now" if standing else "next train  %d:%02d" % [int(s)/60,int(s)%60]]
