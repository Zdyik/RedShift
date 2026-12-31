extends SceneTree
## A real lowland lake at the edge of a 4 m terrain triangle. Use the normal
## capsule, control input and jumping code at a fixed spawn with a test lens.
## --resolution 1600x900 --fixed-fps 30 -s res://tests/lake_contact.gd -- [before] [movie]
const RIM := Vector2(3600.,2476.)
var world
var lens := Camera3D.new()
var output := "res://../qa/liquids3/lake/"
var args := OS.get_cmdline_user_args()
var samples := PackedFloat32Array()

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	output += "before/" if "before" in args else "after/"
	if "quality=low" in args: output = "res://../qa/liquids3/lake/low/"
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	world = preload("res://worlds/brumere/brumere.tscn").instantiate()
	world.headless = true
	world.stop = 8
	var rim := RIM
	if "gorge" in args:
		rim = Vector2(world.atlas.VIADUCT+535.*sin(.00094*537.)+98.*sin(.0031*537.),537.)
		output = "res://../qa/liquids3/gorge/"
	world.atlas.stops[8] = rim-Vector2(0.,4.)
	root.add_child(world)
	while world.arriving: world._stream(60000)
	var actor:PlayerTP = world.walker
	world.overlay.visible = false
	actor.first_person = 0.
	lens.far = 4500.
	lens.near = .04
	root.add_child(lens)
	lens.current = true
	var base:Vector2 = rim-world.offset
	var shore := Vector3(base.x,0.,base.y)
	lens.fov = 51.
	lens.position = shore + Vector3(1.,.46,3.92)
	lens.look_at(shore+Vector3(-2.,0.,1.15))
	if "gorge" in args:
		lens.position = shore+Vector3(2.,.82,6.)
		lens.look_at(shore+Vector3(-2.,.23,5.))
	for i in 24: await RenderingServer.frame_post_draw
	print("start ",world.at()," floor ",actor.is_on_floor()," y ",actor.position.y)
	for i in 120:
		await frame("shore",i)
	report("shore")
	lens.fov = 49. if "gorge" in args else 44.
	Input.action_press("f")
	for i in 120:
		if i==9: Input.action_press("jump")
		if i==25: Input.action_release("jump")
		if i==49: Input.action_press("sprint")
		if i==78:
			Input.action_release("sprint")
			Input.action_release("f")
		var focus:=actor.position
		focus.y = maxf(.32,actor.position.y*.83+.47)
		lens.position = focus + Vector3(2.45,.67,1.63)
		if "gorge" in args:
			focus.y=maxf(.51,actor.position.y+.79)
			lens.position=focus+Vector3(3.26,1.14,1.66)
		lens.look_at(focus + Vector3(0.,0.,.05))
		await frame("entry",i)
		if i%10==0: print(i," m ",actor.position-shore," velocity ",actor.velocity," actor ",actor.actor.visible)
	report("entry")
	var valid:=actor.position.z>shore.z+6. and actor.position.y<-.6
	if world.sky.quality>0 and "before" not in args:
		if world.entry.visible or not world.entry._events.is_empty():
			printerr("Stale spray after stop")
			valid = false
	world.queue_free()
	for i in 10: await process_frame
	quit(0 if valid else 1)

func frame(label:String, i:int) -> void:
	await RenderingServer.frame_post_draw
	samples.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	if "bench" in args: return
	if "movie" not in args and i%10!=0: return
	var dir:=ProjectSettings.globalize_path(output+label+"/")
	if i==0: DirAccess.make_dir_recursive_absolute(dir)
	if root.get_texture().get_image().save_jpg(dir+str(i)+".jpg",.95)!=OK: quit(1)

func report(label:String) -> void:
	samples.sort()
	if "bench" in args: print(label," GPU median/p90 ms ",snappedf(samples[60],.01)," / ",snappedf(samples[108],.01))
	samples.clear()
