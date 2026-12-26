extends RefCounted
## Line 3: two beams down the middle of the trade canyon, one each way, and the stations on them.
## A train is worked out from the clock: it pulls away, runs, brakes and stands with its doors open, so the
## boards on the platform can count down to it honestly. Relay passenger boards car two.
const Forge = preload("res://scripts/relay_forge.gd")
const Works = preload("res://scripts/relay_works.gd")
const Crowd = preload("res://scripts/relay_crowd.gd")
const District = preload("res://scripts/relay_district.gd")
const Town = preload("res://scripts/town.gd")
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
var trains := []                          # [cars, material, way, offset, how far the doors stand open]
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

static func _riders(lead: int) -> ArrayMesh:
	# Who is aboard. The car round them is art/town/line.py: lead 1 has the nose, -1 the tail, 0 neither.
	# Travel is +x and the doors are on -z.
	var f := Forge.new()
	var hx := CAR*.5-.15
	var a := -hx+(2.6 if lead<0 else 0.)
	var b := hx-(2.6 if lead>0 else 0.)
	var long := b-a
	var rng := RandomNumberGenerator.new()
	rng.seed = 90+lead
	for i in 7:
		var x := a+1.1+i*(long-2.2)/6.
		if absf(x+long*.24)>1.85:
			if rng.randf()<.66: Crowd.still(f,Vector3(x,.0,1.05),0.,rng.randi()%3,Color.from_hsv(rng.randf(),.35,rng.randf_range(.25,.5)),1)
			if rng.randf()<.45: Crowd.still(f,Vector3(x+.5,.02,rng.randf_range(-.5,.2)),rng.randf()*TAU,rng.randi()%4,Color.from_hsv(rng.randf(),.35,rng.randf_range(.25,.5)))
	return f.mesh()

func _trains():
	var riders := {1:_riders(1),0:_riders(0),-1:_riders(-1)}
	var kinds := {1:"car_lead",0:"car_mid",-1:"car_tail"}
	var lamps := []
	for x in [-6.,-2.,2.,6.]: lamps.append([Vector3(x,2.5,0),5.,Color(1.,.86,.66),2.2])
	for ti in SERVICE*2:
		var mat := District.art_mat(lamps,{"wear":.15,"grime":.35})
		var cars := []
		for c in 4:
			var lead := 1 if c==0 else (-1 if c==3 else 0)
			var mi := Town.stand(root,kinds[lead],Transform3D.IDENTITY,1500.)
			mi.name = "Train%dCar%d" % [ti,c]
			var who := MeshInstance3D.new()
			who.name = "Riders"
			who.mesh = riders[lead]
			who.material_override = mat
			who.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			who.visibility_range_end = 220.
			mi.add_child(who)
			for side in ["_l","_r"]: Town.stand(mi,kinds[lead]+side,Transform3D.IDENTITY,420.).name = "Leaf"+side
			cars.append(mi)
		trains.append([cars,mat,1 if ti<SERVICE else -1,round_time*(float(ti%SERVICE)/SERVICE+(.18 if ti>=SERVICE else 0.))+legs[3][0]-6.,-1.])

# ------------------------------------------------------------------ the stations
func _waiting() -> ArrayMesh:
	# Who is on the platform. The platform, its roof, stair and lift frame are art/town/line.py. The other side is
	# the same thing turned round. x along the platform, z 0 at the platform edge, the street side toward -z.
	var f := Forge.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	var k := 0
	for x in [-31.9,-12.4,5.1,6.3,24.6]:            # on the benches
		Crowd.still(f,Vector3(x,DECK+.02,-3.40),PI,k%3,Color.from_hsv(rng.randf(),.35,.40),1)
		k += 1
	for i in 13:
		var x := rng.randf_range(-33.,33.)
		if absf(x-DOOR)<2.4:continue
		Crowd.still(f,Vector3(x,DECK,rng.randf_range(-2.2,-.95)),PI+rng.randf_range(-.7,.7),i%4,Color.from_hsv(rng.randf(),.35,rng.randf_range(.25,.5)))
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
			Town.stand(root,"platform_a" if s>0. else "platform_b",f,900.)
			Town.stand(root,["name_garden","name_cross","name_foundry"][i],f,620.)
			_solid(f)
			_board(f,i,1 if s>0. else -1)
			for x in [-22.,22.]: _lamp(f*Vector3(x,DECK+3.6,-1.4),Color(1.,.88,.70),13.)
			_lamp(f*Vector3(0,7.6,-3.),Color(.62,.84,1.),17.)
	var waiting := _waiting()
	for s in 2: Forge.many(root,["WaitingA","WaitingB"][s],waiting,District.art_mat(lamps,{"lamp_soft":.03,"wear":.25}),at[s],[],260.)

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
	arch.block(Vector3(-3.63,DECK+1.,-3.39),Vector3(2.2,2.,.75))
	for x in [-22.1,14.9,33.4]: arch.block(Vector3(x,DECK+.46,-3.63),Vector3(1.1,.92,.42))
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
			l.transform = f*Transform3D(Basis(Vector3.UP,PI*.5+face),Vector3(x+(.105 if face==0. else -.105),DECK+2.74,-1.9))
			root.add_child(l)
			boards.append([l,way,stop])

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
			if tr[4]!=now.y:                       # the leaves run into pockets either side of the doorway
				tr[0][c].get_node("Leaf_l").position.x = -.80*now.y
				tr[0][c].get_node("Leaf_r").position.x = .80*now.y
		tr[4] = now.y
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
