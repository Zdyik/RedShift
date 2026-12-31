extends "res://tests/ch01_surfaces.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_emitters.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 capture_set=led_pre

func tour():
	root.content_scale_size=Vector2i(1600,960)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_capture_dir()))
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	for v in [
		["flight",Vector3(.013,.014,.032),Vector3(.03,-.415,-.89),69.],
		["keys",Vector3(.296,-.426,-.621),Vector3(.345,-.604,-.727),39.],
		["pod",Vector3(-.526,-.183,-.286),Vector3(-.85,-.471,-.676),44.]]:
		await shoot(v[0],st.to_local(ch.pit.to_global(v[1])),st.to_local(ch.pit.to_global(v[2])),v[3])
	for v in [
		["service",Vector3(.13,5.55,1.62),Vector3(.966,5.736,2.493),50.],
		["cargo",Vector3(-1.5,1.68,20.4),Vector3(.6,3.1,14.4),63.]]:
		await shoot(v[0],st.to_local(ch.vessel.to_global(v[1])),st.to_local(ch.vessel.to_global(v[2])),v[3])
	for v in [
		["arch",Vector3(1.67,-203.21,201.36),Vector3(.02,-202.58,196.07),58.],
		["aperture",Vector3(1.3,-202.284,198.0),Vector3(.76,-200.88,196.61),43.],
		["customs",Vector3(24.32,-203.27,197.06),Vector3(24.,-203.44,195.2),39.],
		["ceiling",Vector3(7.84,-203.08,181.01),Vector3(10.,-181.52,173.),61.],
		["listings",Vector3(31.4,-203.3,125.03),Vector3(30.,-201.57,118.4),53.],
		["marquee",Vector3(-19.1,-203.32,165.7),Vector3(-27.6,-196.9,162.),48.],
		["footrail",Vector3(-54.48,-204.42,156.49),Vector3(-55.24,-204.69,155.61),43.],
		["dispatch",Vector3(16.53,-153.27,207.27),Vector3(16.,-153.55,204.5),47.],
		["table",Vector3(-29.1,-152.81,200.03),Vector3(-30.,-153.944,197.),53.],
		["promenade",Vector3(-19.,-48.12,359.2),Vector3(-20.,-47.,371.),61.]]:
		var floor_y:float=-205. if v[1].y< -180. else (-155. if v[1].y< -130. else -49.9)
		await place_on(st,Vector3(v[1].x,floor_y,v[1].z))
		await shoot(v[0],v[1],v[2],v[3])
