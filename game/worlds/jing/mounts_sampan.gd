extends "sampan.gd"
## Keep the river ferry's fittings. Untie its hawsers and separate the
## sweep from the hull so it can pivot over the stern gunwale.
const HANDLE := Vector3(-.46,1.04,-2.16)
const TIP := Vector3(2.13,-.25,-4.42)
const PIVOT := Vector3(1.0,.34,-3.43)

func _init() -> void:
	_moving = true
	photo = true

func _beam(a: Vector3,b: Vector3,w: float,h: float,kind: int) -> void:
	if kind == ROPE and absf(b.z)>3.84: return
	if a == HANDLE or b == TIP: return
	super(a,b,w,h,kind)

func paddle() -> Mesh:
	var f := preload("res://scripts/relay_forge.gd").new()
	var handle := HANDLE-PIVOT
	var tip := TIP-PIVOT
	if photo:
		Outfit.sweep(f,handle,tip)
		return Outfit.finish(f)
	var blade := handle.lerp(tip,.73)
	f.paint(Color("ba8650"))
	f.rod(handle,blade,.046,.036)
	f.paint(Color("765037"))
	f.rod(handle,handle.lerp(tip,.133),.054)
	var d := (tip-blade).normalized()
	var q := d.cross(Vector3.UP).normalized()
	f.bevel((tip+blade)*.5,Vector3(.216,.05,tip.distance_to(blade)),Basis(q,d.cross(q),d),.019)
	var m: ArrayMesh = f.mesh()
	var mat := ShaderMaterial.new()
	mat.shader = preload("mounts_finish.gdshader")
	m.surface_set_material(0,mat)
	return m
