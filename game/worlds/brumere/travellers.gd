extends Node3D
## A few scale figures for the approaches. Each scene slot accepts a rig in
## metres, soles at the origin, facing -Z, with optional Walk and Idle clips.
const Forge = preload("res://scripts/relay_forge.gd")
const Crowd = preload("res://scripts/relay_crowd.gd")
const COATS = ["413d37","293238","3a2824","252d2b","403442"]
var walkers: Array[Node3D] = []
var elapsed := 0.

func populate(city: int, models: Array[PackedScene]) -> void:
	name = "Travellers"
	elapsed = city*7.34
	for i in COATS.size():
		var moving := i<2
		var p := Node3D.new()
		add_child(p)
		var model := models[i%models.size()] if not models.is_empty() else null
		if model:
			var body := model.instantiate()
			p.add_child(body)
			var anim: AnimationPlayer
			var clips := body.find_children("*","AnimationPlayer",true,false)
			if not clips.is_empty(): anim = clips.front()
			var clip := "Walk" if moving else "Idle"
			if anim and anim.has_animation(clip): anim.play(clip)
		else:
			var f := Forge.new()
			Crowd.person(f,i%2,Color(COATS[(city+i)%5]),Forge.PLAIN,moving)
			f.paint(Color("211f1d"),.83)
			f.turned(Vector3(0.,1.72,0.),[Vector2(.16,0.),Vector2(.155,.012),
				Vector2(.11,.014),Vector2(.105,.104+.036*(i%2)),Vector2(.001,.11+.036*(i%2))],16)
			var mat := ShaderMaterial.new()
			mat.shader = preload("traveller.gdshader")
			mat.set_shader_parameter("stride",i+.1)
			f.place(p,"StandIn",mat,64.,true)
			p.scale = Vector3.ONE*(.91+.026*i)
		var patch := PlaneMesh.new()
		patch.size = Vector2(.87,1.19)
		var contact := ShaderMaterial.new()
		contact.shader = preload("occlusion.gdshader")
		var shade := MeshInstance3D.new()
		shade.mesh = patch
		shade.material_override = contact
		shade.position.y = .004
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(shade)
		if moving:
			walkers.append(p)
		else:
			p.position = [Vector3(-20.61,.12,60.65),Vector3(16.53,.12,81.09),Vector3(17.27,.12,81.41)][i-2]
			p.rotation.y = [.81,-1.98,1.19][i-2]
	_process(0.)

func _process(delta: float) -> void:
	elapsed += delta
	# Two rounded tracks inside the clear promenade. No crossing the tracks,
	# kiosk queue rails, central spawn point or forecourt machinery.
	for i in walkers.size():
		var d := 1. if i==0 else -1.
		var s := fposmod(elapsed*(1.23+.12*i)+8.+i*32.,64.+TAU)
		var a := clampf(s-32.,0.,PI)+clampf(s-64.-PI,0.,PI)
		var z := 49.+minf(32.,s)-clampf(s-32.-PI,0.,32.)+sin(a)
		walkers[i].position = Vector3(d*(3.18+cos(a)),.12,z)
		walkers[i].rotation.y = PI-d*a
