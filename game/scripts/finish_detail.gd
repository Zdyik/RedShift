extends RefCounted
## One linear scan array per process, loaded only with a supported renderer.
## Weak references let the photo tests switch the finish on live instances
## without retaining a district, map or material across scene changes.
static var tracked: Array[WeakRef] = []
static var enabled := true

static func bind(mat:ShaderMaterial)->void:
	if not RenderingServer.get_rendering_device():return
	var args:=OS.get_cmdline_user_args()
	if "quality=low" in args or "quality=medium" in args or "finish=off" in args:return
	mat.set_shader_parameter(&"finish_scans",load("res://shaders/finish_detail.res"))
	mat.set_shader_parameter(&"finish_detail",enabled)
	if "compare_finish" in args:
		tracked.append(weakref(mat))

static func set_enabled(on:bool)->void:
	enabled=on
	for ref in tracked:
		var mat:=ref.get_ref() as ShaderMaterial
		if mat:mat.set_shader_parameter(&"finish_detail",on)
