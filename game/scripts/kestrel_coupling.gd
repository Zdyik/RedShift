extends MeshInstance3D
## A closed circuit needs the two tip pairs seated and the lift bus powered.
var charge := 0.0
var material := ShaderMaterial.new()

func _init():
	name = "CollarField"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	material.shader = preload("res://shaders/kestrel_coupling.gdshader")
	material_override = material
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 161:
		var u := float(i)/160.0
		var x := cos(TAU*u)
		var y := sin(TAU*u)
		strip.set_uv(Vector2(u,0))
		strip.add_vertex(Vector3(16.4*x,5.45+10.35*y,13.5+6.5*y))
		strip.set_uv(Vector2(u,1))
		strip.add_vertex(Vector3(12.35*x,5.31+9.87*y,21.98+4.31*y))
	mesh = strip.commit()

func tick(delta: float, seated: bool, power: float) -> float:
	if not seated or power <= .01:
		visible = false
		charge = 0.0
		return 0.0
	visible = true
	charge = minf(1.,charge + delta*2.55)
	var strength := smoothstep(0.,.22,charge)*power
	material.set_shader_parameter("strength",strength)
	material.set_shader_parameter("charge",charge)
	return strength
