extends "res://tests/vesper_optics.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync -s res://tests/vesper_dive.gd -- review before|after|preview|bench
## The playable promenade ends at the parapet. Use a travelling camera
## on its seaward side, with the same live city and weather as the game.
const SHOTS := {
	"enter":[Vector3(197.35,-.84,15.85),Vector3(191.9,-2.71,8.52),
		Vector3(195.16,-5.17,11.86),Vector3(191.92,-5.41,5.7),59.],
	"bed":[Vector3(196.59,-5.47,14.09),Vector3(193.7,-8.21,10.68),
		Vector3(195.36,-5.67,11.58),Vector3(193.94,-8.12,7.41),61.],
	"up":[Vector3(198.08,-5.98,4.47),Vector3(193.03,2.5,-.3),
		Vector3(196.04,-5.22,3.72),Vector3(194.11,2.84,-.39),66.]
}
const START := 180
var lens:=Camera3D.new()
var failed:=false

func _check(ok: bool, why: String) -> void:
	if ok:print("PASS ",why)
	else:
		failed=true
		printerr("FAIL ",why)

func _verify() -> void:
	# Clip-plane wetness interpolates the (0,1) to (1,0) diagonal of
	# Godot's Y-facing PlaneMesh. A topology change needs a matching fix.
	var grid:=PlaneMesh.new()
	grid.size=Vector2(4.,4.)
	grid.subdivide_depth=3
	grid.subdivide_width=3
	var arrays:=grid.get_mesh_arrays()
	var a:Vector3=arrays[Mesh.ARRAY_VERTEX][arrays[Mesh.ARRAY_INDEX][1]]
	var b:Vector3=arrays[Mesh.ARRAY_VERTEX][arrays[Mesh.ARRAY_INDEX][2]]
	_check((a.x-b.x)*(a.z-b.z)<0.,"Ocean cell diagonal")
	root.add_child(lens)
	lens.current=true
	var edge:=Vector2i(Plan.LIMIT-1,4)
	for level in [0,1,2]:
		var weather:=preload("res://scripts/vesper/weather.gd").new()
		weather.quality=level
		root.add_child(weather)
		lens.position=Vector3(189.,1.5,3.)
		weather.follow(lens.position,lens,edge,.033,false)
		var column:=weather.water.get_node("WaterColumn") as MeshInstance3D
		column.call("_prepare")
		_check(not column.visible and not weather.harbour_bed,"Dry promenade at quality "+str(level))
		lens.position=Vector3(197.,-5.5,3.)
		weather.follow(Vector3(189.,0.,3.),lens,edge,.033,false)
		column.call("_prepare")
		_check(column.visible and weather.harbour_bed.visible and not weather.rain.visible,"Immersion follows the current camera")
		_check(weather.harbour_bed.get_child_count()==3,"Submerged shelf, rubble and quay lights")
		_check(not weather.breakers.any(func(n):return n.visible),"Retire airborne sea spray")
		var guide:=weather.quay_lights.banks[0]
		var lamp_pos:=guide.global_position
		var shift:=Vector2i(-3,1)
		lens.position-=Plan.offset(shift)
		weather.follow(Vector3(189.,0.,3.)-Plan.offset(shift),lens,edge+shift,.033,false)
		var bed:=weather.harbour_bed.get_child(0) as MeshInstance3D
		_check(bed.material_override.get_shader_parameter("origin_m")==Vector2(edge+shift)*Plan.BLOCK,"Bed follows the rebased origin")
		_check(guide.global_position.is_equal_approx(lamp_pos-Plan.offset(shift)),"Quay lighting stays on its own piling after rebase")
		lens.position=Vector3(1.,1.,1.)
		weather.follow(lens.position,lens,Vector2i.ZERO,.033,false)
		_check(not weather.harbour_bed.visible and not weather.water.visible,"Retire harbour geometry inland")
		weather.free()
	lens.free()
	quit(int(failed))

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	if "verify" in args:
		_verify()
		return
	if args.size()!=2 or args[0]!="review" or args[1] not in ["before","after","preview","bench"]:
		lens.free()
		quit(2)
		return
	slot=args[1]
	output=ProjectSettings.globalize_path("res://../qa/liquids6/vesper/"+slot+"/")
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	city.arrive(Vector2i(Plan.LIMIT-1,4))
	await _settle()
	_key(KEY_H)
	_look(Vector3(189.2,.01,12.),90.,-18.)
	await _settle()
	city.add_child(lens)
	lens.far=1500.
	lens.near=.032
	lens.current=true
	print("SLOT ",slot," origin ",city.origin," player ",p.position," sea ",city.weather.water.visible," ready ",Engine.get_frames_drawn())
	if not city.weather.water.visible or Engine.get_frames_drawn()>=START:
		printerr("FAIL Vesper harbour was not ready on time")
		failed=true
	else:
		while Engine.get_frames_drawn()<START: await RenderingServer.frame_post_draw
		for id: String in SHOTS:
			await _shot(id,SHOTS[id])
			if failed: break
	city.queue_free()
	for i in 12: await process_frame
	quit(int(failed))

func _shot(id:String,row:Array) -> void:
	var dir:=output+id+"/"
	if slot!="bench" and DirAccess.make_dir_recursive_absolute(dir)!=OK:
		failed=true
		return
	lens.fov=row[4]
	lens.look_at_from_position(row[0],row[1])
	lens.reset_physics_interpolation()
	for i in 18: await RenderingServer.frame_post_draw
	var times:=PackedFloat32Array()
	for i in 90:
		var t:=smoothstep(0.,1.,i/89.)
		lens.look_at_from_position(row[0].lerp(row[2],t),row[1].lerp(row[3],t))
		await RenderingServer.frame_post_draw
		times.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		if slot=="bench" or (slot=="preview" and i%8!=0 and i!=89): continue
		var img:=root.get_texture().get_image()
		if not lens.current or img.get_size()!=Vector2i(1600,900) or img.save_jpg(dir+str(i)+".jpg",.96)!=OK:
			printerr("FAIL ",id," frame ",i)
			failed=true
			return
	times.sort()
	print("SHOT ",id," end frame ",Engine.get_frames_drawn()," GPU ms p50 ",snappedf(times[45],.01)," p95 ",snappedf(times[85],.01))
