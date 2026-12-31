extends RefCounted
## One shared GPU resource for the river, rapids, lake and harbour.
## Reading the texture from the material keeps it resident only while used.
static func bind(material: ShaderMaterial) -> void:
	if RenderingServer.get_rendering_device():
		material.set_shader_parameter(&"ripple_frames",load("res://assets/water/ripple_spectrum.res"))
