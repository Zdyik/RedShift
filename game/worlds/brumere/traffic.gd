extends Node3D
## Two opposing services. Recycle a consist only after it leaves the local
## viewing window, keeping wheel and carriage transforms on the surveyed route.
const Atlas = preload("atlas.gd")
const Express = preload("express.gd")
var atlas: Atlas
var origin := Vector2.ZERO
var fleet: Array[Express] = []
var lines := [0,0]
var chainage := [0.,0.]
var pace := [0.,0.]
var probe := Vector2.INF
var closest := Vector3.ZERO

func setup(colours: Dictionary, audio: AudioStream) -> void:
	for i in 2:
		var train := Express.new()
		train.setup(colours,i)
		fleet.append(train)
		add_child(train)
		if audio: _rumble(train,audio)

func _rumble(train: Express, audio: AudioStream) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.stream = audio.duplicate()
	sound.bus = Sfx.AMBIENCE
	sound.unit_size = 5.
	sound.max_distance = 119.
	sound.volume_db = -6.
	sound.pitch_scale = .72
	sound.stream.loop = true
	train.cars[0].add_child(sound)
	sound.play()

func reset(p: Vector2) -> void:
	probe = p
	closest = atlas.closest(p)
	var near := closest
	for i in 2:
		lines[i] = int(near.x)
		chainage[i] = near.y + (-47. if i==0 else 570.)
		pace[i] = 7. if near.z<100. else 18.
		fleet[i].visible = near.z<950.

func _frame(line: int, s: float, direction: float) -> Transform3D:
	var mid := atlas.point(line,s)
	var delta := atlas.point(line,s+2.)-atlas.point(line,s-2.)
	var tangent := Vector3(delta.x,atlas.grade(mid.y+delta.y*.5)-atlas.grade(mid.y-delta.y*.5),delta.y).normalized()*direction
	var frame := Basis.looking_at(tangent,Vector3.UP)
	var at := Vector3(mid.x-origin.x,atlas.grade(mid.y)+.24,mid.y-origin.y)
	return Transform3D(frame,at+frame.x*2.4)

func advance(p: Vector2, dt: float) -> void:
	if probe.distance_squared_to(p)>24.*24.:
		probe = p
		closest = atlas.closest(p)
	for i in 2:
		var train := fleet[i]
		var dir := 1. if i==0 else -1.
		var route: int = lines[i]
		var s: float = chainage[i]
		var engine := atlas.point(route,s)
		if engine.distance_to(p)>1040. or not train.visible:
			train.visible = closest.z<790.
			if not train.visible: continue
			route = int(closest.x)
			s = closest.y-sqrt(910.*910.-closest.z*closest.z)*dir
			lines[i] = route
		var range_to_city := engine.distance_to(Atlas.CITIES[atlas.nearest(engine)])
		pace[i] = move_toward(pace[i],lerpf(7.,19.,smoothstep(65.,320.,range_to_city)),dt*1.9)
		s += pace[i]*dt*dir
		chainage[i] = s
		train.pose(func(back: float): return _frame(route,s-dir*back,dir),s*dir)
