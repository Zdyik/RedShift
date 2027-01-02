extends "res://tests/jing_peaks.gd"
## Stills are taken from the live continuous atlas. Reuse the summit cameras
## to avoid framing changes, plus new sky and through-cloud sightlines.
const EXISTING:="city roof up horizon quay river cliff moon dusk spire distance pine summits long sword_sun sword_light sword_approach sword_court sword_valley sword_night herb_side herb_sun herb_valley herb_court garden herb_night stars_view stars_court stars_night stars_light stars_mounts"
const NEW:=[
	["arch",0,Vector3(-46,43,624),Vector3(213,198,373),60.,0],
	["over",0,Vector3(-33,112,571),Vector3(-380,395,433),63.,0],
	["sun",0,Vector3(-139,71,526),Vector3(185,242,604),65.,0],
	["water",0,Vector3(-113,2.6,656),Vector3(39,11,667),56.,0],
	["west",0,Vector3(102,45,666),Vector3(-142,132,414),58.,1],
	["riversun",1,Vector3(192,11,683),Vector3(148,34,502),62.,1],
	["blush",0,Vector3(-62,126,644),Vector3(219,224,361),56.,3],
	["halo",0,Vector3(-74,362,346),Vector3(-111,374,293),72.,1],
	["veil",0,Vector3(-7,290,473),Vector3(-92,355,302),60.,0],
	["heart",0,Vector3(-147,284,394),Vector3(-115,360,302),61.,0],
	["foothold",0,Vector3(-188,254,379),Vector3(-143,339,298),55.,1],
	["window",0,Vector3(-89,349,353),Vector3(-111,365,300),61.,0],
	["falls",0,Vector3(-156,345,373),Vector3(-110,350,303),56.,1],
	["stream",0,Vector3(-76,331,361),Vector3(-102,335,314),54.,0],
	["cradle",0,Vector3(-35,387,430),Vector3(-111,369,277),52.,0],
	["dawn",0,Vector3(-35,387,430),Vector3(-111,369,277),52.,3],
	["abyss",0,Vector3(-170,530,486),Vector3(-111,298,253),58.,0],
	["silk",0,Vector3(-180,475,438),Vector3(-112,334,255),54.,1],
	["dawnwalk",0,Vector3(-107,348.3,323),Vector3(-44,359,282),61.,3],
	["swordpass",2,Vector3(687,102,302),Vector3(714,122,228),65.,0],
	["jian",2,Vector3(705,127,326),Vector3(714,141,227),53.,2],
	["heavens",3,Vector3(-46,141,300),Vector3(324,590,-491),64.,2],
	["needle",0,Vector3(-811,386.2,-728),Vector3(-811,402,-776),58.,0],
	["aroma",1,Vector3(795,266.2,-733),Vector3(787,268.1,-741),52.,0],
	["bow",0,Vector3(-76,331,361),Vector3(-94,322,335),42.,0],
	["midnight",2,Vector3(-529,407.42,-699),Vector3(-515,407,-755),49.,2],
	["orrery",2,Vector3(-518,399.1,-727),Vector3(-515,409,-748),65.,2],
]
func plates()->Array:
	var result:=NEW.duplicate()
	for row in locations():
		if row[0] in EXISTING.split(" "):result.append(row)
	return result

func run()->void:
	_stage()
	var args:=OS.get_cmdline_user_args()
	var benchmark:="bench" in args
	var folder:="before" if "before" in args else ("after" if world.photo else "base")
	var d:=ProjectSettings.globalize_path("res://../qa/evidence/jing_azure/"+folder+"/")
	DirAccess.make_dir_recursive_absolute(d)
	var saved:=0
	for row in plates():
		if "pick" in args and row[0] not in args:continue
		if "new" in args and row not in NEW:continue
		var prev:=faults
		await shoot(folder,row)
		if prev!=faults:continue
		if benchmark:
			var times:=PackedFloat64Array()
			for i in 150:
				await RenderingServer.frame_post_draw
				times.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			times.sort()
			print("GPU 150 frames ",row[0]," median/p90/p99 ms ",snappedf(times[74],.01)," / ",snappedf(times[134],.01)," / ",snappedf(times[148],.01))
			if not camera.current or times[74]<=0.:faults+=1
			saved+=1
			continue
		for i in 10:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(d+row[0]+".png")!=OK:faults+=1
		saved+=1
	world.queue_free()
	for i in 28:await process_frame
	print("AZURE ",saved,(" measured, " if benchmark else " captured, "),faults," failures")
	quit(int(faults>0 or saved==0))
