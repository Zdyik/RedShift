extends "res://tests/jing_orders.gd"
## The three high valleys have separate sidebar hitboxes. Marking a
## waypoint must never move the walker, replace their camera or stream.
func _run()->void:
	world=preload("res://worlds/jing/jinglan.tscn").instantiate()
	world.photo="photo" in OS.get_cmdline_user_args()
	world.headless=true
	root.add_child(world)
	await _settle()
	await _navigation()
	var overlay=world.overlay
	var player:PlayerTP=world.walker
	var origin:Vector2=world.at()
	for i in 3:
		var offset:Vector3=Peaks.THRONES[i]+Peaks.VALES[i]+Vector3(0,0,15)
		var expected:Vector2=world.atlas.sites[Atlas.CITIES[i]].pos+Vector2(offset.x,offset.z)
		var key:Key=[KEY_Z,KEY_X,KEY_L][i]
		_key(KEY_M)
		await process_frame
		_expect(overlay._peak_slots.size()==3 and overlay._vale_slots.size()==3,"Independent slot counts")
		_key(key)
		_expect(overlay.marker==expected and overlay.marker_name==Peaks.VALE_NAMES[i],"Shortcut destination")
		_expect(not overlay.show_map and overlay.note.contains(str([429,335,445][i])),"Height above city")
		_key(key)
		_expect(not overlay.marker.is_finite(),"Shortcut toggle")
		if overlay._vale_slots.size()==3:
			_key(KEY_M)
			await process_frame
			var box:Rect2=overlay._vale_slots[i]
			for other in overlay._peak_slots+overlay.slots:_expect(not box.intersects(other),"Unobstructed entry")
			_click(box.get_center())
			_expect(not overlay.show_map and overlay.marker==expected,"Sidebar location")
			_key(KEY_M)
			await process_frame
			_click(box.get_center())
			_expect(not overlay.show_map and not overlay.marker.is_finite(),"Sidebar toggle")
		_expect(world.walker==player and world.at().distance_to(origin)<.01 and not world.arriving,"No travel on selection")
	print("VALE WAYPOINTS ",errors," failures")
	quit(int(errors!=0))
