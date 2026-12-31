extends "res://tests/ch01_bench.gd"
## -- test=light ch=1 q=2 docked=1 manual_dialog=1
const Check=preload("air_audit.gd")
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
	var poses:=[
		["park",Vector3(4,191.85,456),Vector3(-42,197,469),62.,true],
		["pond",Vector3(-21,191.75,442),Vector3(-47,191.8,467),62.,true],
		["street",Vector3(3,-48.1,371),Vector3(-5,-44,382),64.,false],
		["hangar",Vector3(6,-180,353),Vector3(90,-148,406),66.,false]]
	var flag:=preload("res://scripts/relay_quarters.gd").frame(3,0.,853.).translated_local(Vector3(-10.,0.,8.48))
	poses.append(["flag",flag*Vector3(3.1,3.3,2.15),flag*Vector3(0.,3.75,.699),47.,true])
	var line:=preload("res://scripts/relay_quarters.gd").frame(3,0.,853.).translated_local(Vector3(-36.,0.,0.))
	poses.append(["lantern",line*Vector3(4.4,5.2,3.2),line*Vector3(0,6.06,1.41),47.,true])
	for layer:CanvasLayer in ch.find_children("*","CanvasLayer",true,false):
		if layer.get_viewport()==root:layer.hide()
	game.hud.hide()
	for row in poses:
		var args:=OS.get_cmdline_user_args()
		if "pick" in args and not row[0] in args:continue
		cam.current=true
		cam.attributes=null
		cam.near=.09
		cam.fov=row[3]
		ch.pl.global_position=ch.vessel.to_global(ch.vessel.spawn_bridge)
		cam.global_position=route.to_global(row[1])
		cam.look_at(route.to_global(row[2]),Vector3.UP)
		ch.shots.name=row[0]
		failures+=await Check.capture(root,cam,"station_"+row[0],row[4] and not "still" in args)
	game.queue_free()
	for i in 8:await process_frame
	print("STATION AIR ",failures," failures")
	quit(int(failures>0))
