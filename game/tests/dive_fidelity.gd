extends "res://tests/brumere_fidelity.gd"
## --fixed-fps 60 --resolution 1600x900 -s res://tests/dive_fidelity.gd -- after [bench]
## A mostly sky-facing ray bundle and a mostly terrain-facing one.
const PLACES := {
	"window":[Vector3(6.05,-.63,33.09),Vector3(4.11,2.86,31.2),71.],
	"stone":[Vector3(12.84,-.57,21.29),Vector3(15.16,-1.24,19.1),63.]
}

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var tag := args[0] if not args.is_empty() else "preview"
	var bench := "bench" in args
	output_dir="res://../qa/liquids7/dive/"+tag+"/"
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far=4500.
	lens.near=.05
	root.add_child(lens)
	await start_fixture(8)
	if not world or world.arriving:
		quit(1)
		return
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.walker.visible=false
	world.overlay.visible=false
	var local: Vector2 = Atlas.PIER-world.offset
	var centre:=Vector3(local.x,0.,local.y)
	lens.current=true
	var lake: MeshInstance3D=world.ground.lake
	var medium: MeshInstance3D=lake.get_node("WaterColumn")
	var current: ShaderMaterial=medium.material_override
	var old_skin: ShaderMaterial
	var old_volume: ShaderMaterial
	if "paired" in args:
		old_skin=old_pass(lake.mesh.material,"dive_surface")
		old_volume=old_pass(current,"dive_medium")
		if not old_skin or not old_volume:
			printerr("Missing archived optics or shader error")
			quit(1)
			return
	for label: String in PLACES:
		var shot: Array=PLACES[label]
		lens.position=centre+shot[0]
		lens.look_at(centre+shot[1])
		lens.fov=shot[2]
		world.ground.lake.show()
		var dir:=ProjectSettings.globalize_path(output_dir+label+"/")
		DirAccess.make_dir_recursive_absolute(dir)
		# Streaming can finish a tick earlier or later depending on the
		# host. Keep TIME aligned to the saved 60 Hz reference frames.
		if bench:
			for i in 84: await RenderingServer.frame_post_draw
		else:
			var target:=131 if label=="window" else 491
			if Engine.get_frames_drawn()>target:
				printerr("Missed reference frame ",target)
				quit(1)
				return
			while Engine.get_frames_drawn()<target: await RenderingServer.frame_post_draw
		if old_skin:
			var scale:=Engine.time_scale
			var mode: Node.ProcessMode=world.process_mode
			Engine.time_scale=0.
			world.process_mode=Node.PROCESS_MODE_DISABLED
			copy_parameters(lake.mesh.material,old_skin)
			copy_parameters(current,old_volume)
			for prev in [true,false,false,true,false,true,true,false]:
				lake.material_override=old_skin if prev else null
				medium.material_override=old_volume if prev else current
				for i in 30: await RenderingServer.frame_post_draw
				await measure(label,"original" if prev else "updated")
			lake.material_override=null
			medium.material_override=current
			world.process_mode=mode
			Engine.time_scale=scale
		elif bench:
			await measure(label,"full")
			world.ground.lake.hide()
			for i in 36: await RenderingServer.frame_post_draw
			await measure(label,"no_surface")
		else:
			for i in 120:
				await RenderingServer.frame_post_draw
				if tag=="preview" and i%30!=0: continue
				var img:=root.get_texture().get_image()
				if img.get_size()!=Vector2i(1600,900) or img.save_jpg(dir+str(i)+".jpg",.97)!=OK:
					printerr("FAIL ",label," frame ",i)
					quit(1)
					return
			print(label," last capture frame ",Engine.get_frames_drawn())
			for i in 156: await RenderingServer.frame_post_draw
	world.queue_free()
	for i in 9: await process_frame
	quit()

# Keep the current light, terrain and front face for both variants.
# Only the three water-column shader includes differ between A and B.
func old_pass(mat: ShaderMaterial,part: String) -> ShaderMaterial:
	var path:="res://../qa/liquids7/source/shaders/"
	var original:=FileAccess.get_file_as_string(path+part+".gdshaderinc")
	if original.is_empty(): return null
	original=original.replace('#include "res://shaders/dive_optics.gdshaderinc"',FileAccess.get_file_as_string(path+"dive_optics.gdshaderinc"))
	var code:=mat.shader.code
	for line in code.split("\n"):
		if line.begins_with('#include "') and not line.contains("res://"):
			code=code.replace(line,line.replace('#include "','#include "res://worlds/brumere/'))
	var old:=ShaderMaterial.new()
	old.shader=Shader.new()
	var directive:='#include "res://shaders/'+part+'.gdshaderinc"'
	if not code.contains(directive): return null
	old.shader.code=code.replace(directive,original)
	old.render_priority=mat.render_priority
	if old.shader.get_shader_uniform_list().is_empty(): return null
	return old

func copy_parameters(mat: ShaderMaterial,old: ShaderMaterial) -> void:
	for info in old.shader.get_shader_uniform_list():
		var value: Variant=mat.get_shader_parameter(info.name)
		if value!=null: old.set_shader_parameter(info.name,value)
