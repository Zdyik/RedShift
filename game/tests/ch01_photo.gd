extends "res://tests/ch01_craft.gd"
## Use the close-up tour unchanged, then walk onto wet and dry surfaces.
## --fixed-fps 60 --script res://tests/ch01_photo.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 capture_set=photo_before
func tour():
	root.content_scale_size=Vector2i(1600,960)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	await super.tour()
	for plot in blocks.plots:
		if plot.deck!=3 or plot.z!=882. or plot.x<=0. or plot.x>=40.:continue
		await visit(plot,Vector3(1.,0.,17.))
		var view:Transform3D=plot.frame
		await shoot("highstreet",view*Vector3(-4.,1.79,29.),view*Vector3(-43.,7.11,2.),69.)
		break
	for v in [
		["street",Vector3(2,-48.1,371),Vector3(-46,-31,461),76.],
		["eave",Vector3(-6.,-48.49,376.3),Vector3(-10.,-48.25,381.2),61.],
		["laneway",Vector3(-31.,-48.34,391.),Vector3(-35.64,-47.8,399.42),67.],
		["night_row",Vector3(-4.,-48.12,432.),Vector3(-7.,-46.24,447.),61.],
		["kerb",Vector3(-4.,-48.72,432.),Vector3(-6.,-49.93,434.2),62.],
		["park",Vector3(4,191.8,373),Vector3(52,202,444),75.],
		["cycle",Vector3(36.3,191.28,857.6),Vector3(38.46,190.64,860.18),57.],
		["hall",Vector3(4,-203.25,187),Vector3(-2,-200,152),68.]]:
		var ground:float=-49.9 if v[1].y<0. else 190.
		if v[0]=="hall":ground=-205.
		await place_on(st,Vector3(v[1].x,ground,v[1].z))
		await shoot(v[0],v[1],v[2],v[3])
	# Do readbacks only after the timed views. Validate actual Vulkan uploads.
	for id in 13:
		var kit=blocks._suite(3,id)
		var surface:ShaderMaterial=kit.finish_mesh.surface_get_material(0)
		var data:Texture3D=surface.get_shader_parameter("suite_field")
		var atlas:Texture2D=surface.get_shader_parameter("skyline_map")
		var valid:bool=data!=null and kit.material.get_shader_parameter("suite_field")==data and surface.get_shader_parameter("use_suite_field") and kit.material.get_shader_parameter("use_suite_field")
		if valid:
			var slices:=data.get_data()
			valid=slices.size()==60 and slices[0].get_size()==Vector2i(76,40)
			if valid and id==2:
				var under:=slices[38].get_pixel(32,2)
				var above:=slices[38].get_pixel(32,13)
				print("SALON under ",under," above ",above)
				check(under.a+.12<above.a and above.r>0. and above.b>0.,"Table interrupts ceiling light")
		check(valid,"Room lighting "+str(id))
		check(surface.get_shader_parameter("room_capture") and atlas!=null and atlas.get_size()==Vector2(768,512) and atlas.get_image().has_mipmaps(),"Room reflections "+str(id))
