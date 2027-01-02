extends SceneTree
## Controlled captures. Use -- photo tour for the additional viewpoints.
## Historical comparisons keep the same camera, weather and streaming centre.
const Atlas = preload("res://worlds/jing/atlas.gd")
const SKY_DECK := preload("res://worlds/jing/taixu_heights.gd").DECK.y
const DIR := "res://../qa/evidence/jing_photo/"
const SHOTS := [
	["quay",1,Vector3(92,1.1,650),Vector3(126,3,609),60.,0],
	["wharf",1,Vector3(92,1.8,617),Vector3(133,3.1,613),59.,0],
	["river",1,Vector3(30,1.5,694),Vector3(-13,5.8,640),54.,0],
	["gate",0,Vector3(0,1.65,512),Vector3(0,10,468),56.,0],
	["street",0,Vector3(-5,1.75,409),Vector3(-12,4.3,382),57.,0],
	["tower",0,Vector3(-173,SKY_DECK+32,411),Vector3(-105,SKY_DECK+27,294),55.,0],
	["dusk",0,Vector3(51,30,566),Vector3(-68,43,348),60.,1],
	["night",0,Vector3(1,2.25,405),Vector3(-6,4.3,378),64.,2],
	["mist",0,Vector3(-133,SKY_DECK+25,415),Vector3(-100,SKY_DECK+28,294),57.,3],
	["cliff",2,Vector3(592,150,493),Vector3(724,115,226),56.,0],
	["hills",3,Vector3(-310,154,334),Vector3(0,0,-60),63.,0],
	["rice",4,Vector3(259,93,265),Vector3(46,0,58),58.,0],
]
const SITES = [Atlas.CITIES[0],Atlas.CITIES[1],Atlas.CITIES[2],Vector2i(-11,-5),Atlas.PADDY,Atlas.TREE_SITE]
const DETAILS := [
	["porcelain",1,Vector3(109.6,1.53,612.2),Vector3(110.2,1.17,610.36),45.,0],
	["teahouse",1,Vector3(76.8,1.57,612.94),Vector3(77.26,1.15,611.3),42.,0],
	["fish",1,Vector3(95.49,1.63,613.84),Vector3(94.3,1.17,612.25),44.,0],
	["tea_late",1,Vector3(76.8,1.57,612.94),Vector3(77.26,1.15,611.3),42.,2],
	["mooring",1,Vector3(101.1,-1.77,646.84),Vector3(106.4,-3.,643.51),54.,0],
	["tiled_eave",0,Vector3(12.8,10.78,477.4),Vector3(7,10.1,473.76),46.,0],
	["shop",0,Vector3(-12.96,1.48,389.13),Vector3(-16.72,2.13,390),58.,0],
	["storefront",0,Vector3(-10.34,1.39,407.05),Vector3(-12.32,1.28,404.38),52.,2],
	["wish",5,Vector3(-141,2.3,151),Vector3(-134,5.9,138),66.,0],
	["bordergate",2,Vector3(0,2,508),Vector3(0,10,468),55.,0],
	["canopy",0,Vector3(8.74,1.24,526),Vector3(15,2.8,540),52.,0],
	["watergate",1,Vector3(0,2,508),Vector3(0,10,468),55.,1],
	["boulder",0,Vector3(9.64,1.08,837.14),Vector3(11.38,.61,834.36),53.,0],
	["stump",0,Vector3(4.23,1.04,883.72),Vector3(3.54,.18,882.12),46.,0],
	["track",0,Vector3(0,1.22,820),Vector3(4.95,.9,850),62.,0],
	["roots",0,Vector3(43.75,1.62,918.03),Vector3(44.12,.69,916.26),50.,0],
	["boat",1,Vector3(102.76,-1.78,642.),Vector3(106.94,-3.49,640.2),49.,0],
	["steps",0,Vector3(122,1.12,174),Vector3(118,1.4,164),57.,0],
]
const TOUR := [
	["entrance",1,Vector3(80.5,1.81,614.60),Vector3(79.55,2.06,607.1),63.,0],
	["teahall",1,Vector3(79.68,1.76,607.7),Vector3(77.38,1.57,603.81),62.,0],
	["tea_inside",1,Vector3(78.70,1.76,606.34),Vector3(76.36,1.36,603.93),59.,2],
	["spring",0,Vector3(-115,SKY_DECK+3.15,323),Vector3(-124.4,SKY_DECK+0.2,325.46),54.,0],
	["brook",0,Vector3(-133,SKY_DECK+5,337),Vector3(-125,SKY_DECK,326),48.,0],
	["harvest",4,Vector3(155,26,184),Vector3(133,20.5,159),59.,0],
	["grove",0,Vector3(12.9,1.46,527.3),Vector3(16.8,2.0,531.6),58.,0],
	["fern",0,Vector3(13.4,.67,535.2),Vector3(14.2,.35,537.3),49.,0],
	["gutter",0,Vector3(-4.83,.85,409.7),Vector3(-5.78,.067,407.6),57.,0],
	["needle",2,Vector3(691,84,332),Vector3(625,83,282),57.,0],
	["ravine",2,Vector3(714,72,377),Vector3(650,64,369),53.,0],
	["wake",1,Vector3(49,1.3,670),Vector3(36,-3,656),52.,0],
]
const CRAFT := [
	["knocker",0,Vector3(-14.67,1.74,390.43),Vector3(-16.72,1.76,390),42.,0],
	["threshold",0,Vector3(-14.66,1.05,389.03),Vector3(-16.68,.57,390),48.,0],
	["lantern",0,Vector3(-13.21,3.63,392.12),Vector3(-16.13,3.24,391.77),54.,1],
	["tea_table",1,Vector3(76.85,1.65,605.54),Vector3(76.46,1.12,604.76),53.,0],
	["kiln",1,Vector3(109.86,1.45,611.57),Vector3(110.19,1.12,610.34),39.,0],
	["landing",0,Vector3(120.65,.93,171.96),Vector3(119.23,.71,169.45),52.,0],
	["censer",0,Vector3(122.11,4.32,166.38),Vector3(126,4.45,162.5),54.,0],
	["planks",1,Vector3(122.25,1.18,611.26),Vector3(122.,.17,609.31),53.,0],
]
# Supplementary closeups do not enter the historical 50-camera audit.
const ARTISAN := [
	["tea_sign",1,Vector3(156.92,2.,576.53),Vector3(157.66,1.97,574.),42.,0],
	["wharf_sign",1,Vector3(83.17,2.11,614.47),Vector3(84.21,2.05,611.87),46.,0],
	["tea_slips",1,Vector3(76.52,1.83,602.38),Vector3(76.49,1.75,601.56),37.,0],
	["stamps",1,Vector3(77.29,1.783,605.13),Vector3(77.15,1.084,604.64),47.,0],
	["bulk",1,Vector3(171.09,2.13,612.71),Vector3(171.25,1.19,611.27),43.,0],
	["pennant",1,Vector3(132.38,4.43,579.18),Vector3(134.,4.16,573.),45.,0],
	["awning",1,Vector3(151.,1.7,568.3),Vector3(151.,1.64,573.),42.,0],
	["kite_wing",0,Vector3(-11,15,484),Vector3(-11,16,478),48.,0],
	["kite_mask",0,Vector3(13,18,487),Vector3(13,19,482),48.,0],
]
# The nature suite writes to its own directory. Leave the craft and
# street captures used by the historical audit untouched.
const NATURE_DIR := "res://../qa/evidence/jing_nature/"
const OUTDOORS := ["canopy","grove","fern","track","stump","roots","boulder","wish",
	"tower","spring","brook","hills","mist","cliff","needle","ravine","rice","harvest",
	"gate","wharf","night"]
const WALKS := [
	["road",0,Vector3(.51,1.58,820),Vector3(.25,1.02,844),60.,0],
	["verge",0,Vector3(2.1,.72,854.),Vector3(5.62,.17,856.81),54.,0],
	["thicket",0,Vector3(37,1.63,918),Vector3(44,1.3,910),62.,0],
	["amber",0,Vector3(37,1.63,918),Vector3(44,1.3,910),62.,1],
	["dew",0,Vector3(37,1.63,918),Vector3(44,1.3,910),62.,3],
	["wild",0,Vector3(128,1.6,837),Vector3(136,1.2,833),64.,0],
	["meadow",0,Vector3(-75,1.41,808),Vector3(-62,1.09,822),60.,0],
	["scree",2,Vector3(647,1.64,487),Vector3(685,13,412),59.,0],
	["path",3,Vector3(-121,1.59,54),Vector3(-109,1.8,48),62.,0],
	["ridge",3,Vector3(-217,1.78,203),Vector3(-195,6.1,164),62.,0],
]
# Isolate the contact checks from both earlier photo suites. The floor
# convention differs between the atlas-based and on-foot cameras.
const CONTACT_DIR := "res://../qa/evidence/jing_contact/"
const SEATS := ["grove","fern","roots","boulder","wish","stump","porcelain","fish",
	"teahouse","tea_table","stamps","bulk","kiln","planks","mooring","landing",
	"threshold","steps","censer","gutter","knocker","shop","street","wharf","gate",
	"storefront","tea_inside","spring","hills","tiled_eave","night","boat"]
const JOINTS := [
	["tea_low",1,Vector3(76.95,1.285,605.45),Vector3(76.57,1.09,604.69),38.,0],
	["tea_lamp",1,Vector3(76.95,1.285,605.45),Vector3(76.57,1.09,604.69),38.,2],
	["sill",0,Vector3(-15.19,.65,389.48),Vector3(-16.69,.18,390.13),38.,0],
	["stone_step",0,Vector3(120.5,.53,170.55),Vector3(119.08,.34,169.29),49.,0],
	["tree_base",0,Vector3(43.73,1.04,917.88),Vector3(44.21,.47,916.37),42.,0],
	["rock_base",0,Vector3(10.05,.61,837.32),Vector3(11.27,.26,834.75),37.,0],
]
const FOREST_DIR := "res://../qa/evidence/jing_forest/"
const FOREST := ["thicket","amber","dew","wild","road","meadow","path","ridge","scree","grove","roots",
	"boulder","fern","canopy","stump","hills","cliff","needle","ravine","tower","brook","gate","rice"]
const WOODLAND := [
	["crown",0,Vector3(39,1.52,920.1),Vector3(44.12,10.8,916.28),65.,0],
	["shelter",0,Vector3(40.4,.66,917.3),Vector3(44.,.44,916.24),58.,0],
	["forest",0,Vector3(47.9,1.54,924.7),Vector3(41.,3.5,903.6),66.,0],
	["trunks",0,Vector3(17.9,1.4,554.),Vector3(24.,3.1,535.),63.,0],
	["banks",0,Vector3(131,1.22,839),Vector3(124,1.48,830),61.,0],
	["overlook",0,Vector3(49.,9.,904.),Vector3(52,6.2,926),62.,0],
]
const ESCARPMENT := [
	["joint",2,Vector3(647,83,285),Vector3(622,81,287),63.,0],
	["fang",2,Vector3(659,101,302),Vector3(608,86,281),60.,0],
	["terrace",2,Vector3(681,45,386),Vector3(643,48,371),56.,0],
]
# Supplemental macro and slope checks. They have no pre-forest pairs.
const MICRO := [
	["windfall",0,Vector3(46.55,.43,905.88),Vector3(47.39,.144,905.8),56.,0],
	["nurse",0,Vector3(14.82,.71,938.02),Vector3(13.8,.174,938.87),58.,0],
	["shelf",0,Vector3(32.71,.35,888.08),Vector3(33.42,.13,888.36),44.,0],
	["logbank",0,Vector3(14.27,.46,938.43),Vector3(13.7,.193,938.83),43.,0],
	["bole",0,Vector3(45.8,1.34,916.95),Vector3(44.24,1.22,916.35),42.,0],
	["moraine",3,Vector3(169,56,-608),Vector3(187,61,-607),63.,0],
	["scarp",3,Vector3(149,93,-611),Vector3(179,62,-587),67.,0],
]
# Long-lens tests keep a single pine centred while the camera crosses
# the original 110 m and 317 m district rings.
const DISTANCE := [
	["pine25",0,Vector3(44,11.2,941.2),Vector3(44.23,6.1,916.2),36.,0],
	["pine150",0,Vector3(44,41.2,1066.2),Vector3(44.23,6.1,916.2),9.,0],
	["pine380",0,Vector3(44,107.2,1296.2),Vector3(44.23,6.1,916.2),4.3,0],
	["hillside",3,Vector3(-310,154,334),Vector3(-193,27,175),34.,0],
	["timberline",3,Vector3(-310,154,334),Vector3(0,0,-60),20.,0],
	["course",4,Vector3(259,93,265),Vector3(46,0,58),18.,0],
	["split",2,Vector3(647,83,285),Vector3(622,81,287),23.,0],
]
var nature_folder := ""
var contact_folder := ""
# -- photo emitters before   /   -- photo emitters after   /   -- photo emitters fine
# City-relative positions, exposure periods and order are shared by both runs.
const EMITTER_VIEWS := [
	["paper_day",0,Vector3(-13.21,3.63,392.12),Vector3(-16.13,3.24,391.77),43.,0],
	["paper",0,Vector3(-13.21,3.63,392.12),Vector3(-16.13,3.24,391.77),43.,2],
	["windows",0,Vector3(-10.34,1.39,407.05),Vector3(-12.32,1.28,404.38),52.,2],
	["market",0,Vector3(1,2.25,405),Vector3(-6,4.3,378),64.,2],
	["gallery",0,Vector3(12.8,10.78,477.4),Vector3(7,10.1,473.76),46.,2],
	["tea",1,Vector3(78.70,1.76,606.34),Vector3(76.36,1.36,603.93),59.,2],
	["counter",1,Vector3(76.8,1.57,612.94),Vector3(77.26,1.15,611.3),42.,2],
	["bridge",1,Vector3(3.65,5.76,671.),Vector3(5.07,5.46,668.),45.,2],
	["boat",1,Vector3(102.76,-1.78,642.),Vector3(106.94,-3.49,640.2),49.,2],
	["harbour",1,Vector3(92,1.8,617),Vector3(133,3.1,613),57.,1],
	["vows",5,Vector3(-141,2.3,151),Vector3(-134,5.9,138),61.,2],
]
var world
var camera := Camera3D.new()
var faults := 0
var timing := false
var zones := false
const ZONE_DIR := "res://../qa/evidence/jing_audit/zones/"

func _zone_camera() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ZONE_DIR))
	var quad := QuadMesh.new()
	quad.size = Vector2(2.,2.)
	var mat := ShaderMaterial.new()
	mat.shader = preload("jinglan_zones.gdshader")
	mat.render_priority = 127
	quad.material = mat
	var debug := MeshInstance3D.new()
	debug.mesh = quad
	debug.position.z = -1.
	debug.extra_cull_margin = 100.
	debug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(debug)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.add_child(camera)
	camera.far = 5100.
	camera.near = .08
	var args := OS.get_cmdline_user_args()
	zones = "zones" in args
	if zones: _zone_camera()
	var requested := PackedStringArray()
	for arg in args:
		if arg.begins_with("only="): requested = arg.trim_prefix("only=").split(",")
	timing = "timing" in args
	if timing: RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	for mode in ["base","light","photo"]:
		if ("tour" in args or "craft" in args or "all_views" in args or zones) and mode!="photo": continue
		if not args.is_empty() and not mode in args: continue
		if mode == "photo":
			world = preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
		else:
			world = preload("res://worlds/jing/jinglan.tscn").instantiate()
		world.headless = true
		world.photo = mode=="photo"
		world.light_test = mode=="light"
		root.add_child(world)
		world.set_process_input(false)
		world.set_physics_process(false)
		world.walker.hide()
		world.walker.process_mode = Node.PROCESS_MODE_DISABLED
		world.overlay.hide()
		world.set_process(false)
		camera.current = true
		var views := CRAFT if "craft" in args else (TOUR if "tour" in args else (DETAILS if "details" in args else SHOTS))
		if "all_views" in args: views = SHOTS + DETAILS + TOUR + CRAFT
		if "river_audit" in args:
			contact_folder = "res://../qa/liquids2/jing/"+("before/" if "before" in args else "after/")
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(contact_folder))
			RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
			views = [
				["pier",1,Vector3(15,-2.58,671),Vector3(5,-3.46,667),55.,0],
				["river",1,Vector3(30,1.5,694),Vector3(-13,5.8,640),54.,0],
				["sundown",1,Vector3(27,-1.86,667),Vector3(-3,-1.01,641),58.,1],
				["moon",1,Vector3(107.,-2.23,653.),Vector3(119.,-2.,634.),54.,2],
				["wake",1,Vector3(42.,-.35,667),Vector3(34.,-3.37,656),43.,0],
				["brook",0,Vector3(-133,SKY_DECK+5,337),Vector3(-125,SKY_DECK,326),48.,0],
			]
		if "liquids" in args:
			contact_folder = "res://../qa/liquids/"+("before/" if "before" in args else "after/")
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(contact_folder))
			views = SHOTS + DETAILS + TOUR + CRAFT + JOINTS
		if "patina" in args:
			contact_folder = "res://../qa/patina/jing/"
			if "all_views" in args:
				views = views + ARTISAN + [
					["drygoods",1,Vector3(138.12,1.48,612.49),Vector3(138.82,1.15,610.98),43.,0]]
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(contact_folder))
		if "artisan" in args: views = ARTISAN
		if "nature" in args:
			nature_folder = NATURE_DIR+("before/" if "baseline" in args else "after/")
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(nature_folder))
			views = WALKS.duplicate()
			for selected in SHOTS+DETAILS+TOUR:
				if selected[0] in OUTDOORS: views.append(selected)
		if "forest" in args:
			nature_folder = FOREST_DIR+("before/" if "baseline" in args else "after/")
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(nature_folder))
			views = WOODLAND + ESCARPMENT
			for selected in WALKS+DETAILS+TOUR+SHOTS:
				if selected[0] in FOREST: views.append(selected)
		if "distance" in args:
			nature_folder = FOREST_DIR+("early/" if "initial" in args else "after/")
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(nature_folder))
			views = DISTANCE.duplicate()
		if "macro" in args:
			nature_folder = FOREST_DIR+"macro/"
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(nature_folder))
			views = MICRO.duplicate()
		if "contact" in args:
			contact_folder = CONTACT_DIR+("before/" if "baseline" in args else "after/")
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(contact_folder))
			views = JOINTS.duplicate()
			for selected in SHOTS+DETAILS+TOUR+CRAFT+ARTISAN:
				if selected[0] in SEATS: views.append(selected)
		if "emitters" in args:
			var pass_name := "fine" if "fine" in args else ("before" if "before" in args else "after")
			contact_folder = "res://../qa/emitters/jing_"+pass_name+"/"
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(contact_folder))
			views = EMITTER_VIEWS.duplicate()
		for request in views:
			if not requested.is_empty() and request[0] not in requested: continue
			if "quick" in args and not request[0] in ["quay","street","gate","tower","hills"]: continue
			await shoot(mode,request)
		world.queue_free()
		await process_frame
		await process_frame
	quit(faults)

func shoot(mode: String, row: Array) -> void:
	var site: Dictionary = world.atlas.sites[SITES[row[1]]]
	var eye: Vector3 = row[2]
	var focus: Vector3 = row[3]
	var p: Vector2 = site.pos + Vector2(eye.x,eye.z)
	world.active_site = SITES[row[1]]
	world.arriving = true
	world._rebase(p)
	var delta: Vector2 = site.pos-world.offset
	var anchor := Vector3(delta.x,world.atlas.site_y(site),delta.y)
	world.walker.position = anchor+eye
	world._plan(p)
	world._advance(30000000)
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.overlay.hide()
	if not nature_folder.is_empty() and row[0] not in OUTDOORS and row not in ESCARPMENT and row not in DISTANCE and not (row in MICRO and row[1]==3):
		var shift: float = world.ground.height(p)-anchor.y
		eye.y += shift
		focus.y += shift
		world.walker.position = anchor+eye
	if row[0]=="wake":
		# A repeatable two-second launch, using the gameplay hull and drive.
		world.walker.position = anchor+Vector3(43,-4,656)
		world.walker.yaw = 90.
		await physics_frame
		world.mounts.toggle("boat")
		if world.mounts.mode!="boat":
			printerr("FAIL wake could not board")
			faults += 1
			return
		for i in 120:
			world.mounts._sail(1./60.,0.,1.,true)
			world.mounts._age += 1./60.
		world.mounts.display(0.)
		world.hero.global_transform = world.mounts.rider
		world.hero.pose("boat",world.mounts._drive,1./60.)
		world.hero.show()
		if world.mounts._drive<5.:
			printerr("FAIL wake drive speed ",world.mounts._drive)
			faults += 1
	camera.position = anchor + eye
	camera.look_at(anchor + focus)
	camera.reset_physics_interpolation()
	camera.fov = row[4]
	camera.current = true
	var clearance: float = camera.position.y-world.ground.height(p)
	if clearance < camera.near:
		printerr("FAIL ",row[0]," under terrain by ",-clearance," m")
		faults += 1
		return
	if world.daylight.period != row[5]:
		world.daylight.set_period(row[5])
		world.mist.set_period(row[5])
		world.district.set_period(row[5])
		world.realm.light_changed()
	for i in 17: await RenderingServer.frame_post_draw
	if row[0] in ["kite_wing","kite_mask"]:
		# Follow a street kite at its actual simulated position. Stop the
		# clock for this capture only. The texture and geometry are live.
		var dragon: bool = row[0]=="kite_mask"
		var kite: MeshInstance3D = world.skylife._kites[1 if dragon else 0][0]
		world.skylife.set_process(false)
		var target := kite.global_position - Vector3.UP*(.23 if dragon else .09)
		eye = target + Vector3(.14,-.63,2.12 if dragon else 1.98) - anchor
		camera.position = anchor + eye
		camera.look_at(target)
		camera.reset_physics_interpolation()
		for i in 12: await RenderingServer.frame_post_draw
		world.skylife.set_process(true)
	var id: String = row[0]+"_"+mode
	if not camera.current or not camera.position.is_equal_approx(anchor+eye) or world.arriving:
		printerr("FAIL ",id," camera or streaming did not settle")
		faults += 1
		return
	if timing:
		var frames := PackedFloat64Array()
		for i in 31:
			await RenderingServer.frame_post_draw
			if not camera.current:
				printerr("FAIL ",id," camera changed during timing")
				faults += 1
				return
			frames.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		frames.sort()
		print(id," gpu_ms ",snappedf(frames[15],.01))
		return
	var file: String = ZONE_DIR+row[0]+".png" if zones else DIR+id+".png"
	if not contact_folder.is_empty(): file = contact_folder+row[0]+".png"
	if "liquids" in OS.get_cmdline_user_args() or "river_audit" in OS.get_cmdline_user_args(): file = contact_folder+id+".png"
	if not nature_folder.is_empty(): file = nature_folder+row[0]+".png"
	var err := root.get_texture().get_image().save_png(ProjectSettings.globalize_path(file))
	var audit := "river_audit" in OS.get_cmdline_user_args()
	if audit:
		print(id," GPU ms ",RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	if (audit and id in ["pier_photo","brook_photo"]) or (id=="brook_photo" and "movie" in OS.get_cmdline_user_args()):
		var clip := ProjectSettings.globalize_path(contact_folder+row[0]+"/" if audit else "res://../qa/liquids/motion/falls/")
		DirAccess.make_dir_recursive_absolute(clip)
		for frame in 90:
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_jpg(clip+str(frame)+".jpg",.93)!=OK:
				faults += 1
				break
	if row[0]=="wake":
		world.mounts.reset()
		world.hero.hide()
	if err: faults += 1
	print(id," ",error_string(err)," draws ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		" tris ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
