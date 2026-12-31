extends Node3D
## Aircraft persist independently of the streamed buildings. A block replacement
## or a floating-origin shift must not restart the orbit or the engine loop.
const Route = preload("res://scripts/vesper/airways.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const AUDIO := [preload("res://audio/vesper_rotor.wav"),preload("res://audio/vesper_airship.wav")]
var zeppelins := preload("res://scripts/vesper/aerostat.gd").new()
var helicopters := preload("res://scripts/vesper/rotorcraft.gd").new()
var flights: Dictionary[Vector3i,Flight] = {}
var focus := Vector2i.MAX
var elapsed := 0.
var sound := false
var quality := 2
var warm_step := 0

# Mesh construction is shared by the whole fleet. Bake one kit per frame
# behind the arrival panel, including the close-up models at distant starts.
func warm_next() -> void:
	if warm_step>=4: return
	var maker := helicopters.build if warm_step%2==0 else zeppelins.build
	var preview: Node3D = maker.call(0,warm_step<2)
	preview.free()
	warm_step+=1

class Flight extends Node3D:
	var route: Route
	var model: Node3D
	var distant := false
	var engine: AudioStreamPlayer3D
	var previous := -1.

	func listen(distance: float, dt: float, indoor: bool) -> void:
		var velocity := (distance-previous)/maxf(.001,dt) if previous>=0. else 0.
		previous = distance
		var ship := route.axis == Route.SHIP
		var range_m := 410. if ship else 535.
		if distance >= range_m:
			if engine and engine.playing: engine.stop()
			return
		if not engine:
			engine = AudioStreamPlayer3D.new()
			engine.bus = Sfx.AMBIENCE
			engine.stream = AUDIO[int(ship)]
			engine.max_distance = range_m
			engine.unit_size = 87.
			engine.max_db = -5.
			add_child(engine)
		# Distance difference is invariant under rebasing. Discard jumps
		# when the player switches to the overhead map or takes a lift.
		if absf(velocity)>65.: velocity = 0.
		var gain := (-10. if ship else -4.) - (15. if indoor else 0.)
		var follow := 1.-exp(-7.*dt) if engine.playing else 1.
		engine.volume_db = lerpf(engine.volume_db,gain,follow)
		engine.pitch_scale = lerpf(engine.pitch_scale,343./(343.+velocity),follow)
		engine.attenuation_filter_cutoff_hz = 650. if indoor else 4700.
		if not engine.playing: engine.play(fposmod(route.phase,12.))

func _keep(key: Vector3i, next: Dictionary[Vector3i,Flight], gate := -1) -> void:
	if flights.has(key):
		next[key] = flights[key]
		return
	var f := Flight.new()
	f.route = Route.circuit(Vector2i(key.y,key.z),gate) if key.x==Route.SHIP else Route.corridor(key.x,key.y)
	f.name = "Flight_%d_%d_%d" % [key.x,key.y,key.z]
	add_child(f)
	next[key] = f

func _schedule(cell: Vector2i) -> void:
	focus = cell
	var next: Dictionary[Vector3i,Flight] = {}
	for axis in [Route.EW,Route.NS]:
		var center := cell.y if axis==Route.EW else cell.x
		for line in range(center-7,center+9):
			if Route.lane(axis,line): _keep(Vector3i(axis,line,0),next)
	for i in Plan.STOPS.size():
		var plaza: Vector2i = Plan.STOPS[i]+Vector2i.UP
		if (plaza-cell).length_squared()<=81:
			_keep(Vector3i(Route.SHIP,plaza.x,plaza.y),next,i)
	for x in range(cell.x-8,cell.x+9):
		if not Plan.express_x(x): continue
		for z in range(cell.y-8,cell.y+9):
			if not Plan.express_z(z): continue
			var hub := Vector2i(x,z)
			# Give the district flagship a clear patch of sky.
			if (hub-Vector2i(Plan.STOPS[Plan.district(hub)])).length_squared()<=9: continue
			_keep(Vector3i(Route.SHIP,x,z),next)
	for key in flights:
		if not next.has(key): flights[key].queue_free()
	flights = next

func _show(f: Flight, distance: float) -> void:
	var ship := f.route.axis==Route.SHIP
	var boundary := (476. if ship else 270.) * (.65 if quality==0 else 1.)
	var far := distance>boundary + (20. if f.model and not f.distant else 0.)
	if f.model and f.distant==far: return
	if f.model:
		f.model.hide()
		f.model.queue_free()
	f.distant = far
	f.model = zeppelins.build(f.route.variant,far) if ship else helicopters.build(f.route.variant,far)
	f.add_child(f.model)
	for part: GeometryInstance3D in f.model.find_children("*","GeometryInstance3D",true,false):
		part.visibility_range_end = Route.REACH
		part.visibility_range_end_margin = 238.
		part.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

func update_view(eye: Vector3, origin: Vector2i, dt: float, indoor: bool) -> void:
	var cell := Plan.cell_at(eye,origin)
	if cell!=focus: _schedule(cell)
	elapsed += dt
	for key in flights:
		var f := flights[key]
		var pose := f.route.pose(elapsed,origin,eye)
		var distance := pose.origin.distance_to(eye)
		f.visible = distance < Route.REACH + 48.
		if f.visible:
			f.transform = pose
			_show(f,distance)
		if sound: f.listen(distance,dt,indoor)
