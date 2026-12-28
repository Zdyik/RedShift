extends SceneTree
## Run with the regular renderer, which retains MultiMesh transforms and colours.
## godot --path game --script res://tests/ch01_detail_grid.gd
const Grid = preload("res://scripts/relay_detail_grid.gd")
const Forge = preload("res://scripts/relay_forge.gd")
var failures := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok:
		failures += 1
		printerr("FAIL ", message)

func run():
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.current = true
	var district := Node3D.new()
	district.transform = Transform3D(Basis(Vector3.UP, .38), Vector3(900, 150, -35))
	root.add_child(district)
	var reference := Node3D.new()
	reference.hide()
	district.add_child(reference)
	var streamed := Node3D.new()
	district.add_child(streamed)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(13, 4, 3)
	var mat := StandardMaterial3D.new()
	var poses := []
	var colors := []
	for i in range(-45, 46):
		var basis := Basis(Vector3.UP, i * .73).scaled(Vector3(1.5, 1, 2))
		poses.append(Transform3D(basis, Vector3(18*i, i%3, 4*i)))
		colors.append(Color(.5 + i * .01, .25, 1., .7))
	Forge.many(reference, "Shops", mesh, mat, poses, colors, 116., true, .25, 64.)
	Grid.many(streamed, "Shops", mesh, mat, poses, colors, 116., true, .25, 64.)
	var grid := streamed.get_node("StreetDetailGrid")
	for x in [-840, -783, -764, -749, -724, -91, 0, 23, 41, 120, 808, 41, -91, 5000]:
		camera.global_position = district.to_global(Vector3(x, 2, x*.22))
		# Cover a change of deck and a teleport between camera samples.
		if x == 808:
			streamed.hide()
			await process_frame
			streamed.show()
		await RenderingServer.frame_post_draw
		var batches := {}
		for item: MultiMeshInstance3D in grid.find_children("*", "MultiMeshInstance3D", true, false):
			var mm := item.multimesh
			var key := mm.get_instance_transform(0).origin
			check(not batches.has(key), "duplicate batch")
			batches[key] = item
		if x == 5000: check(batches.is_empty(), "far batches still resident")
		for item: MultiMeshInstance3D in reference.get_children():
			var center := item.to_global(item.get_aabb().get_center())
			if center.distance_to(camera.global_position) > 116. * 1.08: continue
			var mm := item.multimesh
			var key := mm.get_instance_transform(0).origin
			check(batches.has(key), "missing visible batch at %s" % key)
			if not batches.has(key): continue
			var copy: MultiMeshInstance3D = batches[key]
			check(copy.material_override == mat and copy.multimesh.mesh == mesh, "mesh or material")
			check(copy.cast_shadow == item.cast_shadow and copy.lod_bias == item.lod_bias, "shadow or LOD")
			check(copy.visibility_range_end == item.visibility_range_end and copy.visibility_range_end_margin == item.visibility_range_end_margin, "range")
			check(copy.extra_cull_margin == item.extra_cull_margin, "margin")
			check(copy.multimesh.buffer == mm.buffer, "instance transforms, order or colours")
	district.free()
	camera.free()
	print("DETAIL GRID OK" if not failures else "DETAIL GRID FAIL")
	quit(1 if failures else 0)
