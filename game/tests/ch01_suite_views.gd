extends "res://tests/ch01_districts.gd"
## Offline room reflections. --resolution 256x256 --fixed-fps 60 --script res://tests/ch01_suite_views.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 bake=1
func tour():
	var size:=256
	if not game.targs.has("bake"):
		check(false,"bake=1 required")
		return
	root.content_scale_size=Vector2i(size,size)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	await RenderingServer.frame_post_draw
	print("ATLAS ",root.size," buffer ",root.get_texture().get_size())
	if root.get_texture().get_size()!=Vector2(size,size):
		check(false,"Expected square viewport")
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	root.canvas_cull_mask=0
	game.hud.hide()
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	# Avoid vignettes at cubemap seams, and any recursive feedback.
	for child in ch.get_children():
		if child is CanvasLayer and child.layer==4:child.hide()
	var cam:Camera3D=ch.ext_cam
	cam.attributes=null
	cam.near=.063
	cam.fov=90.
	var axes:=[Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN]
	var captured:={}
	for deck in [3,2,4,5,6]:
		var d:Dictionary=street.landmarks[deck]
		var plate=blocks._plate(d,0)
		for j in plate.rooms.size():
			var kind:int=blocks._suite_kind(d,0,j)
			if captured.has(kind):continue
			var t:Transform3D=plate.rooms[j][0]
			await visit(d,t*Vector3(0,0,2.1))
			game.hud.visible=false
			p.actor.hide()
			# Don't trap a cup or its shadow in the reflection after pickup.
			for group in ch.shore.cargo.groups.values():
				if not is_instance_valid(group.node):continue
				for prop in group.node.get_children():
					if prop is MultiMeshInstance3D and (String(prop.name).begins_with("Loose_") or prop.material_override==ch.shore.cargo.contact_mat):
						prop.hide()
			var basis:Transform3D=st.global_transform*d.frame*t
			cam.make_current()
			cam.global_position=basis*Vector3(0,1.57,1.15)
			var atlas:=Image.create(size*3,size*2,false,Image.FORMAT_RGB8)
			for i in 6:
				var up:=Vector3.UP if i<4 else (Vector3.BACK if i==4 else Vector3.FORWARD)
				cam.global_basis=basis.basis*Basis.looking_at(axes[i],up)
				for k in (40 if i==0 else 14):await RenderingServer.frame_post_draw
				var face:=root.get_texture().get_image()
				face.convert(Image.FORMAT_RGB8)
				atlas.blit_rect(face,Rect2i(Vector2i.ZERO,face.get_size()),Vector2i(i%3,floori(i/3.))*size)
			var path:="res://assets/architecture/suite_view_%02d.jpg"%kind
			check(atlas.save_jpg(ProjectSettings.globalize_path(path),.96)==OK,"Suite "+str(kind))
			captured[kind]=true
			p.cam.make_current()
	check(captured.size()==13,"All suites have a reflection atlas")
