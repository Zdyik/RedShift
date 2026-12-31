extends "sampan.gd"
## Keep the river ferry's fittings. Untie its hawsers and separate the
## sweep from the hull so it can pivot over the stern gunwale.
const HANDLE := Outfit.HANDLE
const TIP := Outfit.TIP
const PIVOT := Outfit.PIVOT

static func sway(age: float) -> Basis:
	return Basis(Vector3.RIGHT,sin(age*1.6)*.017)*Basis(Vector3.BACK,sin(age*1.26)*.022)

static func heave(age: float) -> float:
	return sin(age*2.15)*.047

func _init() -> void:
	_moving = true
	photo = true

func _beam(a: Vector3,b: Vector3,w: float,h: float,kind: int) -> void:
	if kind == ROPE and absf(b.z)>3.84: return
	super(a,b,w,h,kind)

func paddle() -> Mesh:
	var f := preload("res://scripts/relay_forge.gd").new()
	var handle := HANDLE-PIVOT
	var tip := TIP-PIVOT
	if photo:
		Outfit.sweep(f,handle,tip)
		return Outfit.finish(f)
	var blade := handle.lerp(tip,Outfit.BLADE_START)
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
