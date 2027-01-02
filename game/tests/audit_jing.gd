extends SceneTree
## Forward+ stills via the live photo scene. One world and one camera throughout.
## --path game --resolution 1280x720 --fixed-fps 30 --disable-vsync --script res://tests/audit_jing.gd
## Optional -- only=pass_sword,river_canal,capital_monsoon
const Atlas = preload("res://worlds/jing/atlas.gd")
const SKY_DECK := preload("res://worlds/jing/taixu_heights.gd").DECK.y
const WORLD = preload("res://worlds/jing/jinglan_photo.tscn")
const OUTPUT := "res://../qa/evidence/sweep/jing/"
const KEYS := [Atlas.CITIES[0],Atlas.CITIES[1],Atlas.CITIES[2],Vector2i(-11,-5),Atlas.PADDY,Atlas.TREE_SITE]
const VILLAGE := ["inn","temple","farm","homes","academy","market"]
# Registered views from jinglan_photo, jing_trim, jinglan_views, maps_jing,
# botany_jing, jing_dive and jinglan_splash_views, plus the atlas landings
# and playable decks of precipice.gd. The final optional true uses the
# rendered ground elevation instead of the settlement's vertical datum.
const ROUTE := [
	["capital_gate",0,Vector3(0,1.65,512),Vector3(0,10,468),56.,0],
	["capital_tiled_eave",0,Vector3(12.8,10.78,477.4),Vector3(7,10.1,473.76),46.,0],
	["capital_canopy",0,Vector3(8.74,1.24,526),Vector3(15,2.8,540),52.,0],
	["capital_grove",0,Vector3(12.9,1.46,527.3),Vector3(16.8,2.0,531.6),58.,0],
	["capital_fern",0,Vector3(13.4,.67,535.2),Vector3(14.2,.35,537.3),49.,0],
	["capital_street",0,Vector3(-5,1.75,409),Vector3(-12,4.3,382),57.,0],
	["capital_gutter",0,Vector3(-4.83,.85,409.7),Vector3(-5.78,.067,407.6),57.,0],
	["capital_shop",0,Vector3(-12.96,1.48,389.13),Vector3(-16.72,2.13,390),58.,0],
	["capital_knocker",0,Vector3(-14.67,1.74,390.43),Vector3(-16.72,1.76,390),42.,0],
	["capital_threshold",0,Vector3(-14.66,1.05,389.03),Vector3(-16.68,.57,390),48.,0],
	["capital_lantern",0,Vector3(-13.21,3.63,392.12),Vector3(-16.13,3.24,391.77),54.,1],
	["capital_storefront",0,Vector3(-10.34,1.39,407.05),Vector3(-12.32,1.28,404.38),52.,2],
	["capital_market",0,Vector3(1,2.25,405),Vector3(-6,4.3,378),64.,2],
	["capital_eaves",0,Vector3(-12.44,1.64,391.68),Vector3(-17.67,4.67,393.35),61.,0],
	["capital_joinery",0,Vector3(-9,5,389),Vector3(-17,4.1,390),53.,0],
	["capital_rail",0,Vector3(-13.67,5.81,395.56),Vector3(-17.5,5.68,390.42),47.,0],
	["capital_gallery",0,Vector3(-1,8,409),Vector3(-17,5.5,378),39.,0],
	["capital_pagoda",0,Vector3(38.7,24.03,456.13),Vector3(29.2,23.48,450.5),42.,0],
	["capital_house",0,Vector3(12.85,2.56,347.27),Vector3(17.98,2.28,346.27),49.,0],
	["capital_gable",0,Vector3(17.21,2.11,352.77),Vector3(21.66,2.26,349.72),45.,0],
	["capital_court",0,Vector3(-12.96,1.73,162.97),Vector3(-17.6,2.19,161.53),41.,0],
	["capital_entry_night",0,Vector3(-11.1,3.19,388.81),Vector3(-17.5,3.43,390.04),57.,2],
	["capital_tower",0,Vector3(-173,SKY_DECK+32,411),Vector3(-105,SKY_DECK+27,294),55.,0],
	["capital_mist",0,Vector3(-133,SKY_DECK+25,415),Vector3(-100,SKY_DECK+28,294),57.,3],
	["capital_spring",0,Vector3(-115,SKY_DECK+3.15,323),Vector3(-124.4,SKY_DECK+0.2,325.46),54.,0],
	["capital_brook",0,Vector3(-133,SKY_DECK+5,337),Vector3(-125,SKY_DECK,326),48.,0],
	["capital_wing",0,Vector3(-43,SKY_DECK+1.4,317),Vector3(-53,SKY_DECK+1.1,318),62.,0],
	["capital_isle",0,Vector3(-110,SKY_DECK+1.53,323.8),Vector3(-103,SKY_DECK+1.2,326.35),58.,0],
	["capital_shrine_landing",0,Vector3(-112,SKY_DECK+1.68,327),Vector3(-112,SKY_DECK+3.1,306),64,0],
	["capital_shrine_falls",0,Vector3(-189,SKY_DECK-44,427),Vector3(-136,SKY_DECK-43,341),54,0],
	["capital_shrine_rapids",0,Vector3(-130.3,SKY_DECK+2.8,333.9),Vector3(-125.6,SKY_DECK+0.4,327.8),43,0],
	["capital_ward",0,Vector3(159,45,220),Vector3(118,5,152),63,0],
	["capital_lane",0,Vector3(118,2.1,183),Vector3(118,8,148),72,0],
	["capital_center",0,Vector3(1,2.6,29),Vector3(18,7,12),64,0],
	["capital_center_aerial",0,Vector3(-51,76,62),Vector3(0,3,0),59,0],
	["capital_steps",0,Vector3(122,1.12,174),Vector3(118,1.4,164),57.,0],
	["capital_landing",0,Vector3(120.65,.93,171.96),Vector3(119.23,.71,169.45),52.,0],
	["capital_censer",0,Vector3(122.11,4.32,166.38),Vector3(126,4.45,162.5),54.,0],
	["capital_plaza_pond",0,Vector3(65,2.4,173),Vector3(56,1.5,158),62,0],
	["capital_dusk",0,Vector3(51,30,566),Vector3(-68,43,348),60.,1],
	["capital_bridge",0,Vector3(43,10,703),Vector3(-8,4,644),67,0],
	["capital_riverbed",0,Vector3(-48.72,-7.15,694.38),Vector3(-43.47,-9.08,695.19),62,0],
	["capital_meadow",0,Vector3(-75,1.41,808),Vector3(-62,1.09,822),60.,0,true],
	["capital_blade",0,Vector3(-75,.36,808),Vector3(-74.2,.18,808.94),46.,0,true],
	["capital_wetland",0,Vector3(97,1.48,820),Vector3(110,1.24,800),57.,0,true],
	["capital_edge",0,Vector3(124,.51,831),Vector3(122.77,.35,831.2),52.,0,true],
	["capital_hardwood",0,Vector3(-42.23,2.31,806.98),Vector3(-49.83,5.66,805.87),61.,0,true],
	["capital_spire",0,Vector3(-16.46,1.92,783.22),Vector3(-20.77,6.38,793.68),64.,0,true],
	["capital_road",0,Vector3(.51,1.58,820),Vector3(.25,1.02,844),60.,0,true],
	["capital_verge",0,Vector3(2.1,.72,854.),Vector3(5.62,.17,856.81),54.,0,true],
	["capital_wild",0,Vector3(128,1.6,837),Vector3(136,1.2,833),64.,0,true],
	["capital_banks",0,Vector3(131,1.22,839),Vector3(124,1.48,830),61.,0,true],
	["capital_thicket",0,Vector3(37,1.63,918),Vector3(44,1.3,910),62.,0,true],
	["capital_windfall",0,Vector3(46.55,.43,905.88),Vector3(47.39,.144,905.8),56.,0,true],
	["capital_forest",0,Vector3(47.9,1.54,924.7),Vector3(41.,3.5,903.6),66.,0,true],
	["capital_trunks",0,Vector3(17.9,1.4,554.),Vector3(24.,3.1,535.),63.,0,true],
	["capital_crown",0,Vector3(39,1.52,920.1),Vector3(44.12,10.8,916.28),65.,0,true],
	["capital_shelter",0,Vector3(40.4,.66,917.3),Vector3(44.,.44,916.24),58.,0,true],
	["capital_canes",0,Vector3(49.8,3.35,911.3),Vector3(45.25,6.9,909.15),54.,0],
	["capital_valley",0,Vector3(40.1,13.,942.),Vector3(58.,7.2,888.),61.,0,true],
	["capital_flowers",0,Vector3(40.8,1.42,920.4),Vector3(42.2,.21,917.6),52.,0,true],
	["capital_leaves",0,Vector3(39.1,.64,920.93),Vector3(38.01,.28,920.8),48.,0,true],
	["capital_shade",0,Vector3(36,.41,903.35),Vector3(37,.25,904.3),49.,0,true],
	["capital_ridgeview",0,Vector3(103,61.,964.),Vector3(94.,20.,1113.),45.,0,true],
	["capital_monsoon",0,Vector3(31,1.63,901),Vector3(43,3.3,907),63,0,true],
	["capital_fig",0,Vector3(37,1.68,902.1),Vector3(43,1.6,907),62,0,true],
	["paddy_rice",4,Vector3(259,93,265),Vector3(46,0,58),58.,0],
	["paddy_course",4,Vector3(259,93,265),Vector3(46,0,58),18.,0],
	["paddy_harvest",4,Vector3(155,26,184),Vector3(133,20.5,159),59.,0],
	["paddy_terrace",4,Vector3(166,8.9,211),Vector3(133,-2.6,159),61,0,true],
	["paddy_village",4,Vector3(-53,23,86),Vector3(0,1,0),60,0],
	["vows_pink",5,Vector3(-163,19.2,168),Vector3(-134,17.,138),48.,0],
	["vows_gatewalk",5,Vector3(-105,3.4,138),Vector3(-130,2.17,132),59.,0],
	["vows_clearing",5,Vector3(-142,.74,144),Vector3(-139,.57,139),55.,0],
	["vows_branch",5,Vector3(-155,15.1,152),Vector3(-138,16.8,139),36.,0],
	["vows_wish",5,Vector3(-141,2.3,151),Vector3(-134,5.9,138),66.,0],
	["vows_vows",5,Vector3(-141,2.3,151),Vector3(-134,5.9,138),61.,2],
	["vows_village",5,Vector3(-53,23,86),Vector3(0,1,0),60,0],
	["river_watergate",1,Vector3(0,2,508),Vector3(0,10,468),55.,1],
	["river_ward",1,Vector3(159,45,220),Vector3(118,5,152),63,0],
	["river_lane",1,Vector3(118,2.1,183),Vector3(118,3,148),72,0],
	["river_center",1,Vector3(1,2.6,29),Vector3(18,7,12),64,0],
	["river_center_aerial",1,Vector3(-51,76,62),Vector3(0,3,0),59,0],
	["river_canal",1,Vector3(118,3.6,159),Vector3(148,1.4,162),57,0],
	["river_canal_stalls",1,Vector3(131,1.82,172),Vector3(150,2.1,177),63,0],
	["river_quay",1,Vector3(92,1.1,650),Vector3(126,3,609),60.,0],
	["river_wharf",1,Vector3(92,1.8,617),Vector3(133,3.1,613),59.,0],
	["river_harbour",1,Vector3(92,1.8,617),Vector3(133,3.1,613),57.,1],
	["river_entrance",1,Vector3(80.5,1.81,614.60),Vector3(79.55,2.06,607.1),63.,0],
	["river_teahouse",1,Vector3(76.8,1.57,612.94),Vector3(77.26,1.15,611.3),42.,0],
	["river_teahall",1,Vector3(79.68,1.76,607.7),Vector3(77.38,1.57,603.81),62.,0],
	["river_tea_table",1,Vector3(76.85,1.65,605.54),Vector3(76.46,1.12,604.76),53.,0],
	["river_stamps",1,Vector3(77.29,1.783,605.13),Vector3(77.15,1.084,604.64),47.,0],
	["river_tea_slips",1,Vector3(76.52,1.83,602.38),Vector3(76.49,1.75,601.56),37.,0],
	["river_tea_inside",1,Vector3(78.70,1.76,606.34),Vector3(76.36,1.36,603.93),59.,2],
	["river_tea_lamp",1,Vector3(76.95,1.285,605.45),Vector3(76.57,1.09,604.69),38.,2],
	["river_tea_late",1,Vector3(76.8,1.57,612.94),Vector3(77.26,1.15,611.3),42.,2],
	["river_fish",1,Vector3(95.49,1.63,613.84),Vector3(94.3,1.17,612.25),44.,0],
	["river_porcelain",1,Vector3(109.6,1.53,612.2),Vector3(110.2,1.17,610.36),45.,0],
	["river_bulk",1,Vector3(171.09,2.13,612.71),Vector3(171.25,1.19,611.27),43.,0],
	["river_planks",1,Vector3(122.25,1.18,611.26),Vector3(122.,.17,609.31),53.,0],
	["river_drygoods",1,Vector3(138.12,1.48,612.49),Vector3(138.82,1.15,610.98),43.,0],
	["river_pennant",1,Vector3(132.38,4.43,579.18),Vector3(134.,4.16,573.),45.,0],
	["river_awning",1,Vector3(151.,1.7,568.3),Vector3(151.,1.64,573.),42.,0],
	["river_boat",1,Vector3(102.76,-1.78,642.),Vector3(106.94,-3.49,640.2),49.,2],
	["river_mooring",1,Vector3(101.1,-1.77,646.84),Vector3(106.4,-3.,643.51),54.,0],
	["river_moon",1,Vector3(107.,-2.23,653.),Vector3(119.,-2.,634.),54.,2],
	["river_bridge",1,Vector3(3.65,5.76,671.),Vector3(5.07,5.46,668.),45.,2],
	["river_river",1,Vector3(30,1.5,694),Vector3(-13,5.8,640),54.,0],
	["river_pier",1,Vector3(15,-2.58,671),Vector3(5,-3.46,667),55.,0],
	["river_sundown",1,Vector3(27,-1.86,667),Vector3(-3,-1.01,641),58.,1],
	["river_underwater",1,Vector3(28.8,-7.22,634.3),Vector3(26.05,-3.59,633.25),73,0],
	["river_bridge_span",1,Vector3(43,10,703),Vector3(-8,4,644),67,0],
	["river_canal_overlook",1,Vector3(-203,78,762),Vector3(47,0,533),57,0],
	["pass_bordergate",2,Vector3(0,2,508),Vector3(0,10,468),55.,0],
	["pass_citadel",2,Vector3(-375,173,722),Vector3(-105,30,230),60,0],
	["pass_ward",2,Vector3(159,45,220),Vector3(118,5,152),63,0],
	["pass_lane",2,Vector3(118,2.1,183),Vector3(118,3,148),72,0],
	["pass_center",2,Vector3(1,2.6,29),Vector3(18,7,12),64,0],
	["pass_center_aerial",2,Vector3(-51,76,62),Vector3(0,3,0),59,0],
	["pass_training",2,Vector3(150,1.9,165),Vector3(148,1.4,148),61,0],
	["pass_drums",2,Vector3(124,2.1,158),Vector3(128,2,154),59,0],
	["pass_cliff",2,Vector3(592,150,493),Vector3(724,115,226),56.,0],
	["pass_needle",2,Vector3(691,84,332),Vector3(625,83,282),57.,0],
	["pass_ravine",2,Vector3(714,72,377),Vector3(650,64,369),53.,0],
	["pass_terrace",2,Vector3(681,45,386),Vector3(643,48,371),56.,0],
	["pass_fang",2,Vector3(659,101,302),Vector3(608,86,281),60.,0],
	["pass_joint",2,Vector3(647,83,285),Vector3(622,81,287),63.,0],
	["pass_scree",2,Vector3(647,1.64,487),Vector3(685,13,412),59.,0,true],
	["pass_landing",2,Vector3(714,73.85,441),Vector3(714,79,337),66,0],
	["pass_span",2,Vector3(714,84,419),Vector3(714,73,345),65,0],
	["pass_ring",2,Vector3(750,133,233),Vector3(741,125,222),53.,0],
	["pass_chains",2,Vector3(727,148,195),Vector3(714,136,227),61,0],
	["pass_sword",2,Vector3(714,86.2,275),Vector3(714,110,227),68,0],
	["pass_sword_high",2,Vector3(686,136,313),Vector3(714,137,227),64,0],
	["pass_east_bridge",2,Vector3(748,86.1,264),Vector3(803,112,264),60,0],
	["pass_peak_hall",2,Vector3(807,132,171),Vector3(819,134,159),65,0],
	["upland_hills",3,Vector3(-310,154,334),Vector3(0,0,-60),63.,0],
	["upland_moraine",3,Vector3(64,172,-673),Vector3(187,61,-607),63.,0],
	["upland_scarp",3,Vector3(149,93,-611),Vector3(179,62,-587),67.,0],
	["upland_ridge",3,Vector3(-217,1.78,203),Vector3(-195,6.1,164),62.,0,true],
	["upland_path",3,Vector3(-121,1.59,54),Vector3(-109,1.8,48),62.,0,true],
	["upland_village",3,Vector3(-53,23,86),Vector3(0,1,0),60,0],
]
var world
var lens := Camera3D.new()
var centre := Vector2.INF
var folder := ""
var failures := 0
var captures := 0
var site_ids := KEYS.duplicate()

func _initialize() -> void:
	_run.call_deferred()

# Every ordinary settlement is one of six layouts. Pick one representative
# of each, nearest the last camera, while reserving fixed visits for the three
# geographic styles, the terraced fields and the sacred tree.
func _villages(rows: Array) -> void:
	var last: Vector2 = world.atlas.sites[KEYS[3]].pos
	for variant in VILLAGE.size():
		var best := INF
		var chosen := Vector2i.ZERO
		for key: Vector2i in world.atlas.sites:
			var site: Dictionary = world.atlas.sites[key]
			if site.city>=0 or site.variant!=variant or key in site_ids: continue
			var distance := last.distance_squared_to(site.pos)
			if distance<best:
				best = distance
				chosen = key
		if best==INF:
			push_error("No village for variant "+str(variant))
			failures += 1
			continue
		var id := site_ids.size()
		site_ids.append(chosen)
		last = world.atlas.sites[chosen].pos
		if variant==2: rows.append(["village_farm_beds",id,Vector3(-22,2.2,39),Vector3(-29,1,28),69.,0])
		rows.append(["village_"+VILLAGE[variant]+"_roof",id,Vector3(-53,23,86),Vector3(0,1,0),60.,0])
		rows.append(["village_"+VILLAGE[variant]+"_walk",id,Vector3(.25,1.73,43),Vector3(2,3,-4),66.,0])

# Inventory all generated settlements. Select a distant instance of every
# style / village / landscape combination, in addition to the near route.
func _atlas_views(rows:Array) -> void:
	var atlas_log:=FileAccess.open(folder.path_join("../jing_sites.tsv").simplify_path(),FileAccess.WRITE)
	var samples:={}
	for key:Vector2i in world.atlas.sites:
		var s:Dictionary=world.atlas.sites[key]
		var kind:String="city" if s.city>=0 else VILLAGE[s.variant]
		var code:="atlas_%d_%s_%s"%[s.style,kind,"rice" if s.rice else ("tree" if s.sacred else "plain")]
		atlas_log.store_line("%d\t%d\t%s\t%s"%[key.x,key.y,s.title,code])
		if s.city>=0:continue
		if not samples.has(code) or key.length_squared()>samples[code].length_squared():samples[code]=key
	atlas_log.close()
	for code:String in samples:
		var index:=site_ids.size()
		site_ids.append(samples[code])
		rows.append([code,index,Vector3(-36.,15.,74.),Vector3(3.,2.,-6.),70.,0])
	print("JING ATLAS ",world.atlas.sites.size()," sites, ",samples.size()," village types")

func _run() -> void:
	seed(9127)
	var started := Time.get_ticks_msec()
	folder = ProjectSettings.globalize_path(OUTPUT.replace("/sweep/","/ad/") if "ad" in OS.get_cmdline_user_args() else OUTPUT)
	if "bc" in OS.get_cmdline_user_args():folder=ProjectSettings.globalize_path("res://../qa/evidence/bc/jing/")
	var eg:="eg" in OS.get_cmdline_user_args()
	if eg:
		var phase:="before/" if "before" in OS.get_cmdline_user_args() else ""
		folder=ProjectSettings.globalize_path("res://../qa/evidence/eg/"+phase+"jing/")
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		push_error("Cannot create "+folder)
		quit(1)
		return
	root.add_child(lens)
	lens.far = 5100.
	lens.near = .055
	world = WORLD.instantiate()
	world.headless = true
	world.photo = true
	root.add_child(world)
	world.set_process_input(false)
	world.set_process(false)
	world.set_physics_process(false)
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.walker.hide()
	world.overlay.hide()
	lens.current = true
	var shots := ROUTE.duplicate()
	if "bc" in OS.get_cmdline_user_args():
		for source:Array in ROUTE:
			if source[0] in ["capital_isle","capital_entry_night","capital_house","capital_gable"]:
				var alternate:=source.duplicate()
				if source[0]=="capital_gable":
					alternate[0]+="_side"
					alternate[2]+=Vector3.RIGHT
				else:
					alternate[5]=2 if source[5]==0 else 0
					alternate[0]+="_alternate"
				shots.append(alternate)
	_villages(shots)
	_atlas_views(shots)
	var only := PackedStringArray()
	if eg:
		only=PackedStringArray(["capital_gallery","capital_market"])
		for i in 4:
			var z:=390.-i*15.
			var tag:="street_%d"%(i+1)
			shots.append([tag,0,Vector3(-4.18,2.32,z+6.15),Vector3(-11.46,1.73,z-.42),67.,0])
			only.append(tag)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="): only = arg.trim_prefix("only=").split(",")
	var seen := {}
	for row: Array in shots:
		var key: String = row[0]
		if not only.is_empty() and key not in only: continue
		if OS.get_cmdline_user_args().has("extend") and not key.begins_with("atlas_") and key not in ["pass_ring","upland_moraine"]:continue
		if seen.has(key):
			push_error("Duplicate camera "+key)
			failures += 1
			continue
		seen[key] = true
		await _shoot(row)
	for key in only:
		if not seen.has(key):
			push_error("Unknown camera "+key)
			failures += 1
	world.queue_free()
	lens.queue_free()
	for i in 6: await process_frame
	print("JING SWEEP ",captures,"/",seen.size()," failures ",failures," time_s ",(Time.get_ticks_msec()-started)*.001)
	quit(1 if failures>0 or captures==0 else 0)

func _shoot(row: Array) -> void:
	var name_: String = row[0]
	var site_key: Vector2i = site_ids[row[1]]
	var site: Dictionary = world.atlas.sites[site_key]
	var eye: Vector3 = row[2]
	var target: Vector3 = row[3]
	var at: Vector2 = site.pos+Vector2(eye.x,eye.z)
	# Keep adjacent close-ups inside the same high-detail cell neighbourhood.
	# A full streaming pass is needed after any larger move or site change.
	var stream: bool = world.active_site!=site_key or centre.distance_to(at)>24.
	if stream:
		world.active_site = site_key
		world.arriving = true
		world._rebase(at)
	var delta: Vector2 = site.pos-world.offset
	var origin := Vector3(delta.x,world.atlas.site_y(site),delta.y)
	world.walker.position = origin+eye
	if stream:
		world._plan(at)
		world._advance(30000000)
		world.walker.process_mode = Node.PROCESS_MODE_DISABLED
		world.overlay.hide()
		if world.arriving:
			failures += 1
			push_error("Streaming timeout at "+name_)
			centre = Vector2.INF
			return
		centre = at
	var bed: float = world.ground.height(at)
	if row.size()>6 and row[6]:
		origin.y = bed
	if origin.y+eye.y<bed+.08:
		var lift := bed+1.62-(origin.y+eye.y)
		print("SWEEP lifted ",name_," by ",lift)
		origin.y += lift
	world.walker.position = origin+eye
	world.ground.centre_water(at)
	if world.daylight.period!=row[5]:
		world.daylight.set_period(row[5])
		world.mist.set_period(row[5])
		world.district.set_period(row[5])
		world.realm.light_changed()
	lens.fov = row[4]
	lens.look_at_from_position(origin+eye,origin+target)
	lens.current = true
	lens.reset_physics_interpolation()
	for i in (13 if stream else 9): await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if root.get_camera_3d()!=lens or img==null or img.is_empty() or img.save_jpg(folder+name_+".jpg",.95)!=OK:
		failures += 1
		push_error("Capture failed at "+name_)
	else:
		captures += 1
		print("SWEEP ",captures," ",name_," site ",site_key," ",site.title," eye ",eye," period ",row[5]," size ",img.get_size())
	await process_frame
