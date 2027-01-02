extends "res://tests/brumere_drive_film.gd"
## Real-time pressure. Hold each of two views for a full pressure cycle,
## with stills at the observed extrema. No exposure or relighting in post.
const Gas:=preload("res://worlds/brumere/gas_pool.gd")
var errors:=0

func study(label:String,eye:Vector3,aim:Vector3,source:Vector3,angle:float,duration:int)->void:
	var site:Vector2=Atlas.CITIES[0]
	var pos:Vector2=site-world.offset
	var base:=Vector3(pos.x,world.atlas.grade(site.y),pos.y)
	var burner:Gas.Burner
	var nearest:=.09
	for candidate:Gas.Burner in get_nodes_in_group(Gas.GROUP):
		var gap:=candidate.global_position.distance_to(base+source)
		if gap<nearest:
			burner=candidate
			nearest=gap
	if not burner:
		push_error("Missing gas fitting "+label)
		errors+=1
		return
	lens.current=true
	lens.fov=angle
	lens.position=base+eye
	lens.look_at(base+aim)
	var peak:=0.
	var trough:=2.
	var clear:Image
	var faint:Image
	var stats:=FileAccess.open(ARCHIVE+"gaslight/"+label+".csv",FileAccess.WRITE)
	stats.store_line("frame,seconds,glass,fill,shadow")
	for j in range(-14,duration*30):
		await RenderingServer.frame_post_draw
		if j<0:continue
		var fill:=burner.light_energy/burner.nominal
		var pool:=burner.shade.light_energy/burner.down if burner.shade else fill
		var sleeve:float=1.+world.gas.supply[burner.line]
		if absf(fill-sleeve)>.0002 or absf(pool-fill)>.0002:errors+=1
		stats.store_line("%d,%.5f,%.6f,%.6f,%.6f"%[frames,world.gas.clock,sleeve,fill,pool])
		var capture:=root.get_texture().get_image()
		if fill>peak:
			clear=capture
			peak=fill
		if fill<trough:
			faint=capture
			trough=fill
		stream.store_buffer(capture.save_jpg_to_buffer(.967))
		frames+=1
	stats.close()
	for sub in ["bright","dim"]:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ARCHIVE+"gaslight/"+sub))
	if clear.save_png(ProjectSettings.globalize_path(ARCHIVE+"gaslight/bright/"+label+".png"))!=OK:errors+=1
	if faint.save_png(ProjectSettings.globalize_path(ARCHIVE+"gaslight/dim/"+label+".png"))!=OK:errors+=1
	print(label," line ",burner.line," min ",trough," max ",peak," at ",frames)

func run()->void:
	output_dir=ARCHIVE+"gaslight/profile/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	stream=FileAccess.open(output_dir+"rushes.mjpeg",FileAccess.WRITE)
	if not stream:
		quit(1)
		return
	lens.near=.035
	lens.far=4500.
	root.add_child(lens)
	await start_fixture(0)
	await shot(4,Vector3(-49.3,1.68,151),Vector3(-49.05,1.67,148.62),Vector3(-46.47,2.36,146),Vector3(-46.81,2.72,146.78),54.)
	await study("mantle",Vector3(-44.41,3.24,149.8),Vector3(-46.14,3.32,147.69),Vector3(-46.091,3.357,147.69),45.,9)
	await study("tracery",Vector3(-49.3,1.54,150.1),Vector3(-47.64,.17,146.96),Vector3(-46.091,3.357,147.69),54.,9)
	await shot(4,Vector3(44.55,.68,164),Vector3(44.83,.64,160.8),Vector3(45.79,.01,159),Vector3(45.37,.26,157.65),54.)
	await study("alley",Vector3(53,1.63,79.5),Vector3(56.24,2.09,81.87),Vector3(56.7255,2.78,81.56),53.,10)
	stream.close()
	print("Recorded ",frames," frames ",errors," failures")
	world.queue_free()
	for j in 3:await process_frame
	quit(int(errors>0 or frames!=1080))
