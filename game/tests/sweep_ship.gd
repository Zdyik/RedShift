extends RefCounted
## Supplement for the docked chapter survey. All lenses use the object's
## own axes. Never switch flight mode, fire engines or invoke a room action.

# The walkable bridge and cabin lenses correspond to ch01_stills and
# ch01_surfaces. Close views use the populated stations in kestrel_living.
const DECKS := [
	["bridge",Vector3(1.55,5.67,-29.45),Vector3(0,5.36,-34),70.],
	["bridge_entry",Vector3(1.1,5.64,-26.4),Vector3(-.2,5.2,-34.),68.],
	["pilot_seat",Vector3(.6,5.47,-33.1),Vector3(0,5.22,-31),39.],
	["bridge_reverse",Vector3(-1.13,5.72,-32.6),Vector3(.06,5.6,-26.4),65.],
	["corridor",Vector3(0.,5.66,14.),Vector3(0.,5.52,-2.),69.],
	["upper_return",Vector3(.31,5.61,-22.4),Vector3(0.,5.51,-1.9),64.],
	["companionway",Vector3(0.,5.49,13.58),Vector3(.46,5.35,16.78),65.],
	["release",Vector3(.36,5.69,7.84),Vector3(1.102,5.79,8.005),39.],
	["hatch",Vector3(-.67,5.59,7.78),Vector3(1.083,5.66,9.17),64.],
	["nav",Vector3(-2.09,5.69,-14.79),Vector3(-3.6,5.1,-20.6),64.],
	["nav_chart",Vector3(-2.25,5.78,-17.54),Vector3(-3.24,4.98,-18.51),54.],
	["nav_rack",Vector3(-2.53,5.53,-21.37),Vector3(-4.77,5.1,-23.42),54.],
	["captain",Vector3(2.2,5.64,-16.4),Vector3(4.6,5.,-22.),68.],
	["captain_desk",Vector3(3.53,5.48,-17.16),Vector3(4.75,4.94,-16.12),51.],
	["captain_books",Vector3(2.22,5.4,-14.96),Vector3(2.75,5.03,-13.24),56.],
	["captain_bed",Vector3(2.25,5.26,-20.32),Vector3(4.49,4.6,-21.56),55.],
	["mess",Vector3(-2.3,5.64,-2.4),Vector3(-4.2,5.,-8.2),65.],
	["mess_table",Vector3(-2.56,5.43,-3.98),Vector3(-3.33,4.82,-5.06),53.],
	["mess_shelf",Vector3(-3.7,5.72,-4.51),Vector3(-5.05,5.56,-5.27),47.],
	["galley",Vector3(-2.42,5.59,.34),Vector3(-4.89,5.16,-.62),61.],
	["galley_service",Vector3(-3.78,5.42,-.09),Vector3(-4.99,5.05,-.88),49.],
	["galley_pantry",Vector3(-2.36,5.64,-8.18),Vector3(-3.32,5.52,-12.88),61.],
	["bunks",Vector3(2.,5.64,.4),Vector3(4.5,5.,-4.),66.],
	["berth",Vector3(2.36,5.14,-1.18),Vector3(4.61,4.91,-1.),49.],
	["berth_luggage",Vector3(2.24,5.73,-4.38),Vector3(4.86,5.65,-5.6),56.],
	["lockers",Vector3(2.83,5.46,-8.46),Vector3(4.91,5.19,-9.63),58.],
	["medbay",Vector3(-2.2,5.64,13.2),Vector3(-4.4,5.,7.4),68.],
	["med_scanner",Vector3(-2.18,5.59,10.48),Vector3(-3.6,5.53,8.3),65.],
	["med_cabinet",Vector3(-2.34,5.66,5.91),Vector3(-4.85,5.42,5.),56.],
	["med_cases",Vector3(-3.26,4.97,10.37),Vector3(-4.8,4.42,11.08),52.],
	["armory",Vector3(2.17,5.69,13.91),Vector3(4.46,5.13,7.18),68.],
	["armory_rack",Vector3(2.48,5.46,10.2),Vector3(4.95,5.29,9.1),57.],
	["armory_bench",Vector3(2.16,5.56,8.27),Vector3(2.91,4.95,6.89),48.],
	["hold",Vector3(-1.5,1.68,23),Vector3(0,1.98,7),66.],
	["stairs",Vector3(1.63,1.52,22.56),Vector3(3.82,2.08,19.2),65.],
	["freight",Vector3(1.9,1.64,21.),Vector3(-3.9,.9,27.4),65.],
	["hold_crates",Vector3(-1.55,1.56,24.7),Vector3(-3.86,1.1,26.55),54.],
	["hold_supplies",Vector3(-1.48,1.55,20.73),Vector3(-4.24,1.42,19.5),61.],
	["hold_ramp",Vector3(.45,1.66,24.1),Vector3(0.,.72,34.2),66.],
	["engine",Vector3(-2.5,1.64,12.3),Vector3(1.7,1.4,4.2),68.],
	["core",Vector3(-1.51,1.69,10.37),Vector3(.04,1.62,8.),62.],
	["engine_console",Vector3(2.5,1.64,11.4),Vector3(4.4,1.1,8.3),62.],
	["engine_tools",Vector3(2.37,.83,8.49),Vector3(3.66,.18,8.84),53.],
	["engine_repair",Vector3(-2.08,1.65,3.12),Vector3(-2.77,1.22,.45),61.]
]

# Registered local views from ch01_hull_skin and ch01_orbital_flypast.
# The vessel remains on its pad with the landing gear deployed.
const HULL := [
	["bow",Vector3(16,13,-47),Vector3(0,5,-34),42.],
	["forequarter",Vector3(-43,17,-72),Vector3(0,4,0),57.],
	["wing",Vector3(24,29,-4),Vector3(12,5,12),42.],
	["dorsal",Vector3(17,27,32),Vector3(1,7,20),46.],
	["exhaust",Vector3(24,17,67),Vector3(0,6.5,50),44.],
	["nozzle",Vector3(14,12,58),Vector3(6.2,7.6,51),41.],
	["undercarriage",Vector3(8.6,-4.74,-25),Vector3(2.7,-2.7,-20.),57.],
	["ramp",Vector3(0.,-4.76,53.),Vector3(0.,.63,34.),61.]
]
const EXTERIOR := [
	["relay",Vector3(-4800,1380,10300),Vector3(0,3760,430),51.],
	["rim",Vector3(-1480,390,3030),Vector3(135,140,810),44.],
	["truss",Vector3(-830,298,2710),Vector3(142,160,810),44.],
	["approach",Vector3(-205,-77,1490),Vector3(5,-55,865),45.],
	["collar",Vector3(45,-92,1005),Vector3(101,-80,890),49.],
	["clamps",Vector3(80,-135,976),Vector3(115,-113,893),49.],
	["gate",Vector3(13,-136,1210),Vector3(0,-125,860),47.],
	["tunnel",Vector3(12,-136,796),Vector3(0,-141,630),66.]
]
const ANNEX := [
	["D0_canopy",5.7,"pods",Vector3(3.84,1.83,-6.13),Vector3(.34,1.76,-10.17),53.,
		"beds",Vector3(-5.12,1.76,-5.78),Vector3(-7.38,1.19,-4.15),53.],
	["D0_dry_dock",5.36,"pipit",Vector3(5.16,2.5,-6.73),Vector3(0,2.4,-10.34),56.,
		"press",Vector3(-3.86,3.,-7.92),Vector3(-5.46,2.5,-10.34),61.],
	["D1_aqua",7.43,"reef",Vector3(-3.18,2.03,-9.08),Vector3(-1.13,2.81,-13.48),48.,
		"table",Vector3(4.77,2.19,-3.57),Vector3(6.72,1.59,-4.33),46.],
	["D1_vitals",5.78,"scanner",Vector3(3.54,1.86,-7.81),Vector3(.04,1.81,-10.83),59.,
		"clinic",Vector3(-4.47,1.71,-5.55),Vector3(-7.41,1.16,-7.03),58.],
	["D1_dynamo",6.54,"turbine",Vector3(-2.81,2.33,-8.27),Vector3(0,4.06,-13.06),64.,
		"buses",Vector3(-5.27,2.15,-3.14),Vector3(-.12,1.62,-6.54),65.],
	["D1_parallax",5.67,"projection",Vector3(-3.72,2.55,-6.57),Vector3(0,4.39,-10.87),59.,
		"survey",Vector3(4.29,2.15,-6.91),Vector3(6.65,1.54,-10.87),55.]
]

static func _views(ctx,frame: Node3D,group: String,rows: Array) -> void:
	for row: Array in rows:
		await ctx.sweep_view(group+row[0],frame,row[1],row[2],row[3])

static func survey(ctx) -> void:
	var ship: Node3D = ctx.ch.vessel
	var station: Node3D = ctx.st
	# The ship's room visibility follows the current camera. The station
	# annexes instead depend on the player's proximity and door sensors.
	await ctx.place_on(ship,Vector3(0.,4.02,14.6))
	await _views(ctx,ship,"ship_",DECKS)
	if ctx.game.targs.has("bc"):
		await ctx.sweep_view("ship_med_labels",ship,Vector3(-3.88,5.76,5.03),Vector3(-5.,5.8,5.),49.)
		for side in [-1,1]:
			await ctx.sweep_view("ship_med_side"+str(side),ship,Vector3(-2.34,5.66,5.91+side*1.12),Vector3(-4.85,5.42,5.),56.)
	await _views(ctx,ship,"orbit_hull_",HULL)
	await _views(ctx,station,"orbit_",EXTERIOR)
	for i in ANNEX.size():
		var room: Node3D = ctx.st.interiors.wing.rooms[i]
		var row: Array = ANNEX[i]
		var prefix: String = row[0]+"_"
		var z: float = -row[1]
		await ctx.place_on(room,Vector3(0.,0.,3.12))
		await ctx.sweep_view(prefix+"entry",room,Vector3(1.18,1.73,6.38),Vector3(0.,2.48,-.32),65.)
		await ctx.place_on(room,Vector3(0.,0.,-3.03))
		await ctx.sweep_view(prefix+"interior",room,Vector3(-2.82,1.73,-2.51),Vector3(.64,3.17,-10.52),67.)
		await ctx.sweep_view(prefix+"control",room,Vector3(.57,1.72,z+1.79),Vector3(0.,1.55,z+.1),54.)
		for j in [2,6]:
			await ctx.sweep_view(prefix+row[j],room,row[j+1],row[j+2],row[j+3])
		if ctx.game.targs.has("eg") and not ctx.game.targs.has("before") and (ctx.selection.is_empty() or prefix+"active" in ctx.selection):
			var w=ctx.st.interiors.wing
			match i:
				0:w._water()
				1:w._paint()
				2:w._feed()
				3:w._scan()
				4:w._tune(1)
				5:w._next_planet()
			for frame in 67:await RenderingServer.frame_post_draw
			await ctx.sweep_view(prefix+"active",room,Vector3(.57,1.72,z+1.79),Vector3(0.,1.55,z+.1),54.)
