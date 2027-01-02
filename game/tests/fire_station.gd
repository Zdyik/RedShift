extends "res://tests/ch01_bench.gd"
## -- test=light ch=1 q=2 docked=1 manual_dialog=1
const Check=preload("fire_frames.gd")
func run():
	seed(77601)
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	game.hud.visible=false
	var route:Node3D=ch.station
	var cam:Camera3D=ch.ext_cam
	var failures:=0
	await create_timer(1.55).timeout
	var cafe:=route.find_child("CafeMeridian",true,false) as Node3D
	var cook:=ch.shore.find_child("Charcoal",true,false) as Node3D
	for layer:CanvasLayer in ch.find_children("*","CanvasLayer",true,false):
		if layer.get_viewport()==root:layer.hide()
	game.hud.hide()
	var flags:=OS.get_cmdline_user_args()
	if "refraction" in flags and "before" in flags:
		# Replay the previous archived heat shader and its original volumes.
		var src:=ProjectSettings.globalize_path("res://../qa/evidence/refraction/source/hearth_heat.gdshader")
		var previous:=Shader.new()
		previous.code=FileAccess.get_file_as_string(src)
		if previous.code.is_empty():
			quit(1)
			return
		for hot:MeshInstance3D in get_nodes_in_group("hearth_heat"):
			var hearth=hot.get_parent()
			var size:=Vector3(2.61,.61,.91) if hearth.grill else Vector3(.872,.618,.238)
			var dims:=size*Vector3(1.62,1.14,1.62)
			hot.mesh.size=dims
			hot.position.y=dims.y*.5
			if not hearth.grill:hot.position.z=0.
			hot.material_override.shader=previous
			hot.material_override.set_shader_parameter("bounds",dims)
			hot.material_override.set_shader_parameter("span",size)
	for row in [
		["oven",cafe,Vector3(4.68,1.50,-1.77),Vector3(4.6,1.42,-3.36),40.],
		["brick",cafe,Vector3(4.92,1.60,-2.37),Vector3(4.58,1.735,-3.51),23.],
		["bake",cafe,Vector3(5.16,1.38,-2.29),Vector3(4.59,1.385,-3.37),34.],
		["grill",cook,Vector3(1.04,1.73,1.27),Vector3(.3,1.256,.025),38.],
		["embers",cook,Vector3(-.42,1.49,1.51),Vector3(-.53,1.525,0),25.],
		["coals",cook,Vector3(0,1.66,2.11),Vector3(0,1.24,.0),43.]]:
		var args:=OS.get_cmdline_user_args()
		if row[0] in ["brick","embers"] and "refraction" not in args:continue
		if "pick" in args and row[0] not in args:continue
		var anchor:Node3D=row[1]
		if not anchor:
			printerr("FAIL missing ",row[0])
			failures+=1
			continue
		cam.current=true
		cam.attributes=null
		cam.near=.04
		cam.fov=row[4]
		ch.pl.global_position=ch.vessel.to_global(ch.vessel.spawn_bridge)
		cam.global_position=anchor.to_global(row[2])
		cam.look_at(anchor.to_global(row[3]),anchor.global_basis.y)
		ch.shots.name=row[0]
		failures+=await Check.shot(root,row[0],row[0] in ["oven","grill"])
	game.queue_free()
	for i in 8:await process_frame
	print("STATION FIRE ",failures," failures")
	quit(int(failures>0))
