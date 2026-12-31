extends RefCounted
## Warm light on posts, eaves, hands and decks lives separately from the
## visible paper. Keep the existing shadowed key lights and limit the soft
## fill to a small number of nearby shades. Positions follow the parent
## through turns, streaming, sailing and origin changes.
const GROUP := &"jing_paper_lights"
const LIMIT := 16
const SEATS := &"jing_shades"
const Tasks = preload("res://scripts/task_lighting.gd")

class Seat extends RefCounted:
	var host: Node3D
	var position: Vector3
	var size: float
	var rank := 0.
	var level := 0.
	var blend := 0.
	var light: OmniLight3D
	var key: Tasks.Fixture

static func add(host: Node3D,position: Vector3,radius: float) -> void:
	if not host.has_meta(GROUP):
		host.set_meta(GROUP,[])
		host.add_to_group(GROUP)
	var seat := Seat.new()
	seat.host = host
	seat.position = position
	seat.size = radius
	var seats: Array = host.get_meta(GROUP)
	seats.append(seat)

static func submit(parent:Node3D, mesh:Mesh, poses:Array) -> void:
	if not mesh.has_meta(SEATS): return
	var lamps: PackedVector4Array = mesh.get_meta(SEATS)
	for pose: Transform3D in poses:
		for lamp in lamps:
			add(parent,pose*Vector3(lamp.x,lamp.y,lamp.z),lamp.w*pose.basis.y.length())

var active: Array[Seat] = []
var last_eye := Vector3.INF
var previous := -1
var delay := .0

func _select(world: Node3D, cam: Camera3D, energy: float) -> void:
	for seat in active: seat.level = 0.
	if energy<=0.: return
	var eye := cam.global_position
	var back := cam.global_basis.z
	var choices: Array[Seat] = []
	for host: Node3D in world.get_tree().get_nodes_in_group(GROUP):
		if not host.is_visible_in_tree() or not world.is_ancestor_of(host): continue
		var seats: Array = host.get_meta(GROUP)
		var frame := host.global_transform
		for seat: Seat in seats:
			var offset := frame*seat.position-eye
			if offset.length_squared()>24.*24.: continue
			var dist := offset.length()
			seat.rank = (dist+.87*maxf(0.,offset.dot(back)-2.))*(.83 if seat.light else 1.)
			choices.append(seat)
	choices.sort_custom(func(a:Seat,b:Seat)->bool: return a.rank<b.rank)
	for i in mini(choices.size(),LIMIT):
		var seat := choices[i]
		seat.level = energy
		if not seat.light and not active.has(seat): active.append(seat)

func tick(world: Node3D, cam: Camera3D, dt: float, period: int) -> void:
	var cut := previous!=period or last_eye.distance_squared_to(cam.global_position)>25.
	previous = period
	last_eye = cam.global_position
	delay -= dt
	if delay<=.0 or cut:
		delay = .139
		_select(world,cam,[.0,.73,1.,.18][period])
	var count := 0
	for i in range(active.size()-1,-1,-1):
		var seat := active[i]
		if not is_instance_valid(seat.host):
			active.remove_at(i)
			continue
		seat.blend = seat.level if cut else move_toward(seat.blend,seat.level,dt*6.)
		if seat.blend==0. and seat.level==0.:
			if seat.light:
				seat.light.visible = false
				seat.light.queue_free()
				seat.light = null
				seat.key.visible = false
				seat.key.queue_free()
				seat.key = null
			active.remove_at(i)
		elif seat.light:
			count += 1
	for seat in active:
		if not seat.light:
			if count>=LIMIT: continue
			var light := OmniLight3D.new()
			light.name = "ShadeSpill"
			light.position = seat.position
			light.light_color = Color("ff9548").lerp(Color("ffb96b"),.45+.29*sin(seat.position.x*2.8))
			light.omni_range = 1.46+seat.size*5.67
			light.omni_attenuation = 1.47
			light.light_specular = .18
			light.light_volumetric_fog_energy = .16
			light.distance_fade_enabled = true
			light.distance_fade_begin = 11.
			light.distance_fade_length = 11.
			seat.host.add_child(light)
			seat.light = light
			# Lens below the fringe. Inside the brass fitting the key
			# clips on the tassel or is completely blocked by the shade.
			# The shared atlas caps nearby keys (shops included) at four.
			var source := seat.position+Vector3(.09,-2.13,.06)*seat.size
			var target := seat.position+Vector3.DOWN*clampf(seat.size*7.32,1.4,3.24)
			seat.key = Tasks.mount(seat.host,null,source,target,light.light_color,
					0.,light.omni_range*1.32,68.,seat.size*.42,Color.BLACK,1.23)
			seat.key.light_specular = .112
			count += 1
		var watts := seat.blend*clampf(13.2*seat.size*seat.size,.42,3.4)
		seat.key.watts = watts*.84
		seat.light.light_energy = watts*(.86-.19*seat.key.blend)
