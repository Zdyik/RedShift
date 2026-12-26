extends Node3D
## Pool the existing character rigs. Sidewalk paths belong to block addresses,
## so moving the render origin never slides a pedestrian across the street.
const Plan = preload("res://scripts/vesper/plan.gd")
const COATS := ["373d59","ef6926","9d1f3f","426878","294842","e2bd68","193143","9ca4aa"]
const SILK := ["ff6331","72ffff","ef3e80","6d74e3","ffbc4c","68d4ae"]
const WALKERS := 22
const PER_BLOCK := 48
const LANE := Plan.BLOCK-22.
const RANGE := 64.
var elapsed := 0.
var actors: Array[Actor] = []
var paths := {}
var free_slots: Array[int] = []
var contact := ShaderMaterial.new()
var feet: MeshInstance3D
var indoor_y := -1.
var player: PlayerTP
var canopy := ArrayMesh.new()

func _ready() -> void:
	contact.shader = preload("res://shaders/vesper/contact.gdshader")
	feet = _shade(self)
	_canopy_mesh()
	process_priority = 3

func _shade(parent: Node3D) -> MeshInstance3D:
	var patch := PlaneMesh.new()
	patch.size = Vector2(1.46,1.18)
	return Kit.mi(parent,patch,contact,Vector3(0.,.012,0.),Vector3.ZERO,Vector3.ONE,false)

func _canopy_mesh() -> void:
	var g := SurfaceTool.new()
	g.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in 10:
		for ring in 4:
			for corner: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var t := (ring+corner.y)*.25
				var a := TAU*(side+corner.x)/10.
				var r := .58*t
				g.set_uv(Vector2(corner.x,t))
				g.add_vertex(Vector3(cos(a)*r,.84-.23*t*t,sin(a)*r))
	g.generate_normals()
	canopy = g.commit()

func populate() -> void:
	var rod := Mats.std(Color("748991"),.29,.7)
	for i in WALKERS:
		var person := Actor.make("Commuter%02d" % i, {
			"resident":true, "female":i%3 == 0, "backpack":i%4 == 1,
			"height":1.61+.04*(i%8), "top":Color(COATS[i%8]), "pants":Color("242731"),
			"skin":Color(["e6b095","a8755a","7a4833","bc906e"][i%4]),
			"hair":["bun","short","short","ponytail"][i%4],
			"hair_col":Color(["383035","171718","5f3e24","8a877c","35263a"][i%5])})
		person.phase = i*1.43
		person.state = "walk"
		person.visible = false
		person.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(person)
		actors.append(person)
		free_slots.append(i)
		_shade(person)
		if i%3 == 1: continue
		var umbrella := Node3D.new()
		person.prop_r.add_child(umbrella)
		umbrella.name = "Umbrella"
		var nylon := ShaderMaterial.new()
		nylon.shader = preload("res://shaders/vesper/canopy.gdshader")
		nylon.set_shader_parameter("tint",Color(SILK[(i*5)%6]))
		Kit.mi(umbrella,canopy,nylon)
		Kit.cyl(umbrella,.012,.99,rod,Vector3(0.,.395,0.),Vector3.ZERO,8)
		Kit.cyl(umbrella,.025,.20,rod,Vector3.ZERO,Vector3.ZERO,8)

func _process(_dt: float) -> void:
	# Hold the handle after the normal arm swing has been evaluated.
	for slot: int in paths.values():
		if slot%3 == 1: continue
		var a := actors[slot]
		a.J.sh_r.rotation_degrees = Vector3(21.,0.,4.)
		a.J.el_r.rotation_degrees = Vector3(92.,0.,0.)
		a.prop_r.get_node("Umbrella").global_basis = a.global_basis * Basis.from_euler(Vector3(.25,0.,.21))
	if player:
		var p := player.position
		var curb := minf(absf(fposmod(p.x+Plan.MID,Plan.BLOCK)-Plan.MID),absf(fposmod(p.z+Plan.MID,Plan.BLOCK)-Plan.MID))
		var ground := .12 if curb >= 8. else 0.
		if indoor_y >= 0.: ground = indoor_y
		feet.position = Vector3(p.x,ground+(.037 if indoor_y >= 0. else .008),p.z)
		feet.transparency = clampf((p.y-ground)*.55,0.,1.)

func follow(where: Vector3, origin: Vector2i, dt: float) -> void:
	elapsed = fmod(elapsed+dt,LANE*4.*10.)
	var center := Plan.cell_at(where,origin)
	var live := {}
	for x in range(-1,2):
		for z in range(-1,2):
			var c := center+Vector2i(x,z)
			if not Plan.valid(c): continue
			var base := Plan.offset(c-origin)+Plan.CENTRE+Vector3.UP*.12
			if base.distance_squared_to(where) > 195.*195.: continue
			for i in PER_BLOCK:
				var key := Vector3i(c.x,c.y,i)
				var direction := 1. if i%2 == 0 else -1.
				var speed := 1.3 if direction > 0. else 1.5
				var t := fposmod((hash(key)%900)*.01+i*LANE*4./PER_BLOCK+elapsed*speed*direction,LANE*4.)
				var side := floori(t/LANE)
				var axes := Basis(Vector3.UP,PI*.5*side)
				var at := base+axes*Vector3(fmod(t,LANE)-LANE*.5,0.,LANE*.5+.68*direction)
				if where.distance_squared_to(at) > RANGE*RANGE: continue
				if not paths.has(key):
					if free_slots.is_empty(): continue
					paths[key] = free_slots.pop_back()
				var actor := actors[paths[key]]
				live[key] = true
				actor.visible = true
				actor.process_mode = Node.PROCESS_MODE_INHERIT
				actor.speed = speed
				actor.position = at
				actor.rotation.y = PI*.5*(side-direction)
	for key: Vector3i in paths.keys():
		if live.has(key): continue
		var slot: int = paths[key]
		paths.erase(key)
		actors[slot].visible = false
		actors[slot].process_mode = Node.PROCESS_MODE_DISABLED
		free_slots.append(slot)
