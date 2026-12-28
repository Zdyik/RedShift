extends SceneTree
## Offline orthographic scan of the same refitted meshes and wing poses as the flight model.
## Run with Godot --path game --script <absolute path to tools/kestrel_scan.gd> on a GPU.
const TILE := 384
const STEPS := 8

func _initialize() -> void:
	_capture.call_deferred()

func _capture() -> void:
	Ui.init()
	var vp := SubViewport.new()
	vp.size = Vector2i(TILE, TILE)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 144.
	eye.position = Vector3(0., 200., -3.)
	eye.rotation.x = -PI * .5
	eye.cull_mask = 7
	vp.add_child(eye)
	var ship := Vessel.new()
	await ship.build(null, false)
	ship.process_mode = Node.PROCESS_MODE_DISABLED
	ship.set_mode("flight", true)
	var scan := ShaderMaterial.new()
	scan.shader = Shader.new()
	scan.shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_back;
varying vec3 model_point;
void vertex() { model_point = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
	float grazing = 1.0 - abs(NORMAL.z);
	float edge = length(fwidth(NORMAL)) * 0.24;
	float grooves = smoothstep(0.78, 0.99, cos(1.9 * model_point.y));
	float val = 0.008 + 0.08 * grazing + 0.31 * pow(grazing, 3.0) + edge * 0.46;
	ALBEDO = vec3(val + grooves * 0.021);
	ALPHA = 0.54;
}
"""
	var sources := {}
	for n in ship.find_children("*", "MeshInstance3D", true, false):
		if n.is_in_group("engine_glow") or not n.mesh:
			n.visible = false
			continue
		sources[n] = n.material_override
		n.material_override = scan
	for group in ["MultiMeshInstance3D","GPUParticles3D","Light3D","Label3D"]:
		for n in ship.find_children("*", group, true, false):
			n.visible = false
	vp.add_child(ship)
	var sheet := Image.create(TILE * 4, TILE * 2, false, Image.FORMAT_L8)
	for i in STEPS:
		for wing in ship.wings:
			wing.pose(float(i) / (STEPS - 1))
		await process_frame
		await RenderingServer.frame_post_draw
		var plate := vp.get_texture().get_image()
		plate.convert(Image.FORMAT_L8)
		sheet.blit_rect(plate, Rect2i(0, 0, TILE, TILE), Vector2i(i % 4, i / 4) * TILE)
	var result := sheet.save_png(ProjectSettings.globalize_path("res://assets/ui/kestrel_scan.png"))
	# Restore the original instance parameters before the wing skins are freed.
	for n in sources: n.material_override = sources[n]
	ship.hide()
	for i in 3: await process_frame
	ship.queue_free()
	for i in 5: await process_frame
	vp.queue_free()
	for i in 5: await process_frame
	if result != OK: push_error(error_string(result))
	quit(result)
