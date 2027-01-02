extends "res://tests/jing_rapids.gd"
## --resolution 1600x900 --disable-vsync --fixed-fps 60 -s res://tests/jing_fidelity.gd
## -- before river wake brook [bench]    (also supports after, check, base)
## -- after river wake brook pair        (paired runs against QA snapshots)
## -- after river wake brook suite       (paired + separate moving bench)
## Recreate the scene and drive path for the hidden control. Hide only the
## water mesh. Spray, riverbed, boat, simulation and island scenery stay live.
const TAKES := [
	["river", Vector3(38.9,-2.32,646), Vector3(12.,-5.9,641), 44.],
	["wake", Vector3(85,-4,656), Vector3.ZERO, 48.],
	["brook", Vector3(-130.3,SKY_DECK+2.8,333.9), Vector3.ZERO, 48.]]

# Optional same-process ABBA. Retain the exact half-way camera, loaded
# meshes and simulation state, including the moving ferry's wave field.
# Swap only shader resources. All versions use the same shared includes.
func _paired(shot: String, surface: Node3D) -> void:
	var path := "res://../qa/liquids7/jing/original/"
	var materials: Array[ShaderMaterial] = [world.ground.surface,world.ground.water.mesh.material,world.realm.mist]
	var current: Array[Shader] = []
	var old: Array[Shader] = []
	for mat in materials:
		var saved := Shader.new()
		var src := FileAccess.get_file_as_string(path+mat.shader.resource_path.get_file())
		src=src.replace('#include "spring_domain.gdshaderinc"','#include "res://worlds/jing/spring_domain.gdshaderinc"')
		src=src.replace('#include "res://worlds/jing/river_surface.gdshaderinc"',FileAccess.get_file_as_string(path+"river_surface.gdshaderinc"))
		assert(not src.is_empty())
		saved.code=src
		old.append(saved)
		current.append(mat.shader)
	var stats := [[],[],[],[]]
	for n in 4:
		var order := [0,1,3,2] if n%2==0 else [2,3,1,0]
		for key: int in order:
			surface.visible=key<2
			for j in materials.size():
				materials[j].shader=old[j] if key%2==0 else current[j]
			for i in (21 if n==0 else 8): await RenderingServer.frame_post_draw
			assert(materials[0].get_shader_parameter("stones_arm"))
			assert(materials[2].get_shader_parameter("reach_map"))
			if key%2==1: assert(materials[1].get_shader_parameter("ripple_frames"))
			var block := PackedFloat64Array()
			for i in 30:
				await RenderingServer.frame_post_draw
				block.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			stats[key].append_array(Array(block))
	for key in 4:
		var a: Array=stats[key]
		a.sort()
		print("%s %s %s GPU %.3f/%.3f ms p50/p90"%[shot,"A" if key%2==0 else "B","full" if key<2 else "hidden",a[60],a[108]])

func _shoot(row: Array, folder: String, args: PackedStringArray, hidden: bool) -> void:
	var shot: String = row[0]
	var boat := shot=="wake"
	var spring := shot=="brook"
	var bench := "bench" in args
	var dir := folder+shot+"/"
	if not bench: DirAccess.make_dir_recursive_absolute(dir)
	world = preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
	if "base" in args: world.photo=false
	world.headless = true
	root.add_child(world)
	world.sfx.streams["jing_splash"] = null
	world.set_process_input(false)
	world.set_physics_process(false)
	world.set_process(false)
	world.active_site = SITES[0 if spring else 1]
	var site: Dictionary = world.atlas.sites[world.active_site]
	var eye: Vector3 = row[1]
	var p: Vector2 = site.pos + Vector2(eye.x,eye.z)
	world.arriving = true
	world._rebase(p)
	var delta: Vector2 = site.pos-world.offset
	var anchor := Vector3(delta.x,world.atlas.site_y(site),delta.y)
	world.walker.position = anchor+eye
	world.walker.yaw = 90.
	world._plan(p)
	world._advance(30000000)
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.walker.hide()
	world.overlay.hide()
	world.overhead = false
	camera.current = true
	camera.fov = row[3]
	await physics_frame
	var surface: Node3D = world.ground.water
	var location := Transform3D.IDENTITY
	if boat:
		world.mounts.toggle("boat")
		if world.mounts.mode!="boat":
			printerr("FAIL launch")
			faults += 1
			return
		world.hero.show()
		for i in 151: _sail(0.,1.)
		track_boat(0)
	elif spring:
		var nearest := 6.
		for obj: Node3D in world.find_children("MountainSpring*","Node3D",true,false):
			var d := obj.global_position.distance_to(anchor+Vector3(-125.6,SKY_DECK+0.4,327.8))
			if d>=nearest: continue
			location=obj.global_transform
			surface=obj.get_child(0)
			nearest=d
		if nearest==6.:
			printerr("FAIL spring")
			faults += 1
			return
		camera.position=location*Vector3(.01,.65,.92)
		camera.look_at(location*Vector3(.75,.15,-2.69))
	else:
		camera.position = anchor+eye
		camera.look_at(anchor+row[2])
		world.ground.centre_water(p)
	surface.visible = not hidden
	camera.reset_physics_interpolation()
	for i in 54: await RenderingServer.frame_post_draw
	var gpu := PackedFloat64Array()
	var wall := PackedFloat64Array()
	var start := Time.get_ticks_usec()
	for frame in (1 if "check" in args else 120):
		var t:=smoothstep(0.,1.,frame/119.)
		if boat:
			_sail(.21*sin(frame*.056),1.)
			track_boat(frame)
		elif spring:
			var shift := Vector3(.66,.46,.37)*t
			camera.position=location*(Vector3(.01,.65,.92)+shift)
			camera.look_at(location*(Vector3(.75,.15,-2.69)+shift*.49))
		else:
			camera.position = anchor+eye+Vector3(-2.,.25,1.52)*t
			camera.look_at(anchor+row[2])
		await RenderingServer.frame_post_draw
		if "pair" in args:
			if frame==60:
				await _paired(shot,surface)
				return
			continue
		var end := Time.get_ticks_usec()
		wall.append((end-start)*.001)
		start=end
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		if world.arriving or not camera.current or surface.visible==hidden or (boat and absf(world.mounts._drive)<11.):
			printerr("FAIL ",shot," ",frame)
			faults += 1
			break
		if bench or ("scout" in args and frame not in [0,60,119]): continue
		var img := root.get_texture().get_image()
		if img.get_size()!=Vector2i(1600,900) or img.save_jpg(dir+str(frame)+".jpg",.96)!=OK:
			printerr("FAIL ",shot," ",frame)
			faults += 1
			break
	if bench and gpu.size()==120:
		gpu.sort()
		wall.sort()
		print("%s %s GPU %.3f/%.3f ms wall %.3f/%.3f ms (p50/p90) draws %d"%[
			shot,"hidden" if hidden else "full",gpu[60],gpu[108],wall[60],wall[108],
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	else: print(shot," ",gpu.size()," speed ",world.mounts._drive," tick ",Engine.get_frames_drawn())

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var revision := "before" if "before" in args else "after"
	if "check" in args or "scout" in args: revision += "_check"
	if "base" in args: revision += "_base"
	var folder := ProjectSettings.globalize_path("res://../qa/liquids7/jing/"+revision+"/")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	root.add_child(camera)
	camera.far = 5100.
	camera.near = .036
	for row in TAKES:
		if row[0] not in args: continue
		if "suite" in args:
			await _shoot(row,folder,PackedStringArray(["pair"]),false)
			world.queue_free()
			for i in 6: await process_frame
			if "bench" not in args: args.append("bench")
		for hidden in ([false,true] if "bench" in args else [false]):
			await _shoot(row,folder,args,hidden)
			world.queue_free()
			for i in 6: await process_frame
	quit(faults)
