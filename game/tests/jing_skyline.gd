extends SceneTree
## --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/jing_skyline.gd -- photo tag=before
const Atlas = preload("res://worlds/jing/atlas.gd")
const SKY_DECK := preload("res://worlds/jing/taixu_heights.gd").DECK.y
const Audit = preload("res://tests/skyline_audit.gd")
const VIEWS := [
	["gate", Vector3(0,1.65,512), Vector3(0,10,468), 56., 0, false],
	["pagodas", Vector3(42,38,642), Vector3(0,23,468), 35., 0, true],
	["tower", Vector3(-173,SKY_DECK+32,411), Vector3(-105,SKY_DECK+27,294), 55., 0, true],
	["district", Vector3(-173,123,411), Vector3(93,17,149), 26., 0, true],
	["dusk", Vector3(51,30,566), Vector3(-68,43,348), 60., 1, false],
]

func _initialize():
	run.call_deferred()

func run():
	seed(9127)
	var lens:=Camera3D.new()
	root.add_child(lens)
	lens.far=5100.
	lens.near=.08
	var world=preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
	world.headless=true
	world.photo=true
	root.add_child(world)
	world.set_process_input(false)
	world.set_physics_process(false)
	world.set_process(false)
	world.walker.hide()
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.overlay.hide()
	lens.current=true
	var site:Dictionary=world.atlas.sites[Atlas.CITIES[0]]
	var town := "town" in OS.get_cmdline_user_args()
	var shots := VIEWS.duplicate()
	if "horizon" in OS.get_cmdline_user_args():
		shots.append_array([
			["optic",Vector3(32,46,754),Vector3(28,27,446),10.,0,true],
			["bridge",Vector3(-189,46,807),Vector3(0,5,700),15.,0,true]])
	if town:
		shots.append_array([
			["street",Vector3(-5,1.75,409),Vector3(-12,4.3,382),57.,0,false],
			["joinery",Vector3(-9,5,389),Vector3(-17,4.1,390),53.,0,false],
			["gallery",Vector3(-1,8,409),Vector3(-17,5.5,378),39.,0,true],
			["quarter",Vector3(47,40,488),Vector3(-25,7,369),23.,0,true],
			["lanterns",Vector3(1,2.25,405),Vector3(-6,4.3,378),64.,2,false],
		])
	if "boundary" in OS.get_cmdline_user_args():
		# Same telephoto sight line, move only the streaming origin two
		# metres across the 317 m boundary of the south-east pagoda.
		shots = [
			["lod316",Vector3(32,46,732),Vector3(28,27,446),13.,0,false,1],
			["lod318",Vector3(32,46,734),Vector3(28,27,446),13.,0,false,2]
		]
	var slide:="slide" in OS.get_cmdline_user_args()
	if slide: shots=[["window",Vector3(-11.8,2.25,386.33),Vector3(-17,2.32,386.33),43.,0,false]]
	for row in shots:
		var eye:Vector3=row[1]
		var p:Vector2=site.pos+Vector2(eye.x,eye.z)
		world.active_site=Atlas.CITIES[0]
		world.arriving=true
		world._rebase(p)
		var shift:Vector2=site.pos-world.offset
		var origin:=Vector3(shift.x,world.atlas.site_y(site),shift.y)
		world.walker.position=origin+eye
		if "horizon" in OS.get_cmdline_user_args():
			lens.position=origin+eye
			lens.look_at(origin+row[2])
			lens.fov=row[3]
			lens.current=true
		world._plan(p)
		world._advance(30000000)
		world.walker.process_mode=Node.PROCESS_MODE_DISABLED
		world.overlay.hide()
		if world.daylight.period!=row[4]:
			world.daylight.set_period(row[4])
			world.mist.set_period(row[4])
			world.district.set_period(row[4])
			world.realm.light_changed()
		if row.size()>6:
			var block := Vector2i((site.pos+Vector2(28,446))/64.)
			var lod:int = world.district.active[block].get_meta("lod")
			print("STREAM ",row[0]," ",block," LOD ",lod)
			if lod!=row[6]:
				quit(1)
				return
			eye.z=733.
		lens.position=origin+eye
		lens.look_at(origin+row[2])
		lens.reset_physics_interpolation()
		lens.fov=row[3]
		lens.current=true
		if world.arriving or lens.position.y-world.ground.height(p)<lens.near:
			printerr("Invalid Jinglan camera ",row[0])
			quit(1)
			return
		if slide: await Audit.slide(root,lens,"jing",origin+row[2],Vector3.BACK*2.65)
		else: await Audit.take(root,lens,"town_jing" if town else "jing",row[0],row[5])
	world.queue_free()
	for i in 6: await process_frame
	quit()
