extends SceneTree
## Rectilinear camera views into the licensed forest light probe. Same
## AgX curve as the game. No meshes, fog or game lights in these frames.
func _initialize() -> void:
	render.call_deferred()

func render() -> void:
	var folder:=ProjectSettings.globalize_path("res://../qa/evidence/canopy/reference/")
	DirAccess.make_dir_recursive_absolute(folder)
	var e:=Environment.new()
	e.background_mode=Environment.BG_SKY
	e.sky=Sky.new()
	var sky:=PanoramaSkyMaterial.new()
	sky.panorama=preload("res://worlds/jing/materials/monsoon/rainforest_trail_2k.hdr")
	e.sky.sky_material=sky
	e.tonemap_mode=Environment.TONE_MAPPER_AGX
	e.tonemap_exposure=1.
	e.tonemap_white=7.5
	var camera:=Camera3D.new()
	camera.environment=e
	camera.fov=60.
	root.add_child(camera)
	camera.current=true
	for i in 6:
		camera.rotation_degrees=Vector3([0.,0.,0.,0.,-28.,37.][i],i*90.,0.)
		for j in 5: await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_jpg(folder+"trail%d.jpg"%i,.97)!=OK:
			quit(1)
			return
	quit()
