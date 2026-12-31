extends MultiMeshInstance3D
## A single draw for the drops thrown by boots in the two ring waterways.
## Ballistic trajectories are in the same gravity frame as the collision slab.
const CAPACITY := 88
var _drops: Array[Vector4] = []
var _velocity: Array[Vector3] = []
var _up: Array[Vector3] = []
var _times := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	var bead := SphereMesh.new()
	bead.radius = 1.
	bead.height = 2.
	bead.radial_segments = 6
	bead.rings = 3
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(.68,.83,.86)
	glass.roughness = .064
	glass.metallic = .23
	glass.clearcoat_enabled = true
	glass.clearcoat = 1.
	bead.material = glass
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = bead
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rng.seed = 118
	hide()

func launch(p: Vector3, up: Vector3, axis: Vector2, pace: float, flow: Vector2) -> void:
	var side := Vector3(up.y,-up.x,0.)
	var forward := side*axis.x+Vector3.BACK*axis.y
	var current := side*flow.x+Vector3.BACK*flow.y
	for i in mini(14+int(pace*28),CAPACITY-_drops.size()):
		var angle := _rng.randf()*TAU
		var radial := side*cos(angle)+Vector3.BACK*sin(angle)
		var v := radial*_rng.randf_range(.31,1.33)+forward*.56
		v += up*_rng.randf_range(.6,2.12)
		v = v*(.52+.48*pace)+current*.63
		var r := _rng.randf_range(.0031,.0101)
		_drops.append(Vector4(p.x,p.y,p.z,r))
		_velocity.append(v)
		_up.append(up)
		_times.append(0.)

func advance(dt: float) -> void:
	if _drops.is_empty(): return
	var count := 0
	for i in range(_drops.size()-1,-1,-1):
		var up := _up[i]
		var a := _drops[i]
		var speed := _velocity[i]
		var time := _times[i]
		time += dt
		var delta := (speed-up*4.905*time)*time
		if delta.dot(up)<0.:
			_drops.remove_at(i)
			_velocity.remove_at(i)
			_up.remove_at(i)
			_times.remove_at(i)
			continue
		_times[i] = time
		var v := speed-up*9.81*time
		var radius := a.w*(.67+.33*smoothstep(.0,.042,delta.dot(up)))
		var basis := Basis(Quaternion(Vector3.UP,v.normalized())).scaled_local(Vector3(1.,1.+.55*v.length(),1.)*radius)
		multimesh.set_instance_transform(count,Transform3D(basis,Vector3(a.x,a.y,a.z)+delta))
		count += 1
	multimesh.visible_instance_count = count
	visible = count>0

func reset() -> void:
	_drops.clear()
	_velocity.clear()
	_up.clear()
	_times.clear()
	multimesh.visible_instance_count = 0
	hide()
