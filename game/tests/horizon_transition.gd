extends "res://tests/planet_excursion.gd"
## Keep route captures used by earlier reviews intact.
func _snap(label:String)->void:
	if DisplayServer.get_name()=="headless":return
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	print("OPTICS ",label," AA ",root.scaling_3d_mode," scale ",root.scaling_3d_scale," TAA ",root.use_taa," lod ",root.mesh_lod_threshold)
	var folder:="transition_revised" if "refine" in OS.get_cmdline_user_args() else "transition"
	var dir:=ProjectSettings.globalize_path("res://../qa/evidence/horizon/"+folder+"/")
	DirAccess.make_dir_recursive_absolute(dir)
	_check(root.get_texture().get_image().save_png(dir+label+".png")==OK,"save "+label)
