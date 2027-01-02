extends "res://tests/jinglan_photo.gd"
## Keep the actual camera, sky and geometry for both supported map variants.
const TYPE_SHOTS := [
	["pier",1,Vector3(83.17,2.11,614.47),Vector3(84.21,2.05,611.87),46.,0],
	["edge",1,Vector3(85.16,2.32,612.48),Vector3(84.21,2.28,611.92),43.,0],
	["reverse",1,Vector3(85.48,2.48,610.22),Vector3(84.21,2.04,611.83),53.,0],
	["tablet",1,Vector3(-8.35,1.63,518.33),Vector3(-9.5,1.43,516.22),52.,0],
	["tablet_side",1,Vector3(-8.63,1.61,516.77),Vector3(-9.42,1.51,516.25),46.,0],
	["tea",1,Vector3(79.78,2.83,611.99),Vector3(79.42,3.5,609.20),42.,0],
	["tea_in",1,Vector3(76.51,2.77,603.42),Vector3(76.14,3.16,601.39),39.,0],
	["slips",1,Vector3(76.52,1.83,602.38),Vector3(76.49,1.75,601.56),37.,0],
	["stall",1,Vector3(156.92,2.,576.53),Vector3(157.66,1.97,574.),42.,0],
	["shop",0,Vector3(-14.18,2.73,389.43),Vector3(-16.57,3.4,390),43.,0],
	["shop_dusk",0,Vector3(-14.18,2.73,389.43),Vector3(-16.57,3.4,390),43.,1],
	["gate",0,Vector3(1.6,6.1,478.10),Vector3(0,6.87,473.77),39.,0],
	["temple",0,Vector3(-118.34,SKY_DECK+1.86,315.14),Vector3(-117,SKY_DECK+1.38,313.22),49.,0],
	["village",3,Vector3(-9.43,1.83,64.57),Vector3(-8,1.4,62.22),48.,0],
	["mountain",2,Vector3(-10.63,1.81,518.67),Vector3(-9.5,1.43,516.22),52.,1],
]

func _check_tablets() -> void:
	const Book = preload("res://worlds/jing/materials/lettering/tablet.gd")
	const Masks = preload("res://worlds/jing/materials/lettering/marks.res")
	var book := Book.new()
	var atlas := Atlas.new()
	if Masks.get_size()!=Book.GRID*Book.CELL or not Masks.has_mipmaps():
		printerr("Invalid tablet mask resource")
		faults += 1
		return
	var titles := [Book.TEMPLE,Book.SACRED]
	for entry in atlas.sites.values():
		titles.append(entry.title)
	for word: String in titles:
		var slots := book.indices(word)
		for j in word.length():
			if book.alphabet[int(slots[j])]!=word[j]:
				printerr("Invalid tablet index for ",word)
				faults += 1
	for i in book.alphabet.length():
		var origin := Vector2i(i%Book.GRID.x,i/Book.GRID.x)*Book.CELL
		var covered := 0
		for y in range(0,Book.CELL,4):
			for x in range(0,Book.CELL,4):
				if Masks.get_pixelv(origin+Vector2i(x,y)).r>.5: covered += 1
		if covered<27 or covered>2600:
			printerr("Invalid stroke coverage in tile ",i)
			faults += 1
	print("Monuments ",titles.size()," | glyphs ",book.alphabet.length())

func run() -> void:
	var args := OS.get_cmdline_user_args()
	_check_tablets()
	if "check" in args:
		camera.free()
		print("JING TYPE ",faults," failures")
		quit(faults)
		return
	var series := "lettering/final" if "lettering" in args else "type"
	contact_folder = "res://../qa/evidence/"+series+"/jing/"+("before/" if "baseline" in args else "after/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(contact_folder))
	root.add_child(camera)
	camera.far = 5100.
	camera.near = .056
	for mode in ["photo","base"]:
		if mode=="photo":
			world = preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
		else:
			world = preload("res://worlds/jing/jinglan.tscn").instantiate()
		world.headless = true
		world.photo = mode=="photo"
		root.add_child(world)
		world.set_process_input(false)
		world.set_physics_process(false)
		world.walker.hide()
		world.walker.process_mode = Node.PROCESS_MODE_DISABLED
		world.overlay.hide()
		world.set_process(false)
		camera.current = true
		if mode=="photo" and "lettering" in args and ("all" in args or "courier" in args):
			# Read the actual boarding fix before the first district rebase.
			var port=world.get_node("SurfacePort")
			port.hide()
			var site:Dictionary=world.atlas.sites[SITES[0]]
			var origin:=Vector3(site.pos.x,world.atlas.site_y(site),site.pos.y)
			var board:=Transform3D(port.beacon.basis,port.anchor-origin)
			var focus:=board*Vector3(.58,1.33,0)
			await shoot(mode,["courier",0,board*Vector3(1.41,1.53,2.08),focus,45.,0])
			await shoot(mode,["courier_back",0,board*Vector3(1.34,1.43,-1.96),focus,47.,0])
		for row in TYPE_SHOTS:
			if mode=="base" and not row[0] in ["pier","reverse","tablet","gate"]: continue
			var shot: Array = row.duplicate()
			if mode=="base": shot[0] += "_base"
			if not ("all" in args or shot[0] in args): continue
			await shoot(mode,shot)
		world.queue_free()
		await process_frame
		await process_frame
	print("JING TYPE ",faults," failures")
	quit(faults)
