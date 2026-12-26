extends SceneTree
## Frame-time benchmark for Chapter 1. Thirteen stretches of play, each flown or walked at the pace a player would,
## with traffic, crowds, trains and weather running. Run it on the machine you care about:
##   godot --path . --resolution 1920x1080 --script res://tests/ch01_bench.gd -- test=relay ch=1 q=2
## report=run_name writes a separate CSV under qa/evidence/perf01.
## Options after the double dash: q=0..2 preset, secs=8 length of each stretch, only=lift,noodles to pick some,
## add=1 to add to the results file instead of starting it again. Flights are measured undocked and everything
## on foot with docked=1, as in the game: Run_Benchmark.bat does one after the other.
## Or double-click Run_Benchmark.bat in the folder above. Results are printed and saved to ch01_bench.csv.
const RUNS := [
	# name, where it starts, docked, camera from, camera to, look from, look to, field of view
	["orbit","Pilot's first sight of the wheel",Vector3(0,700,7440),Vector3(60,560,6500),Vector3(0,-140,861),Vector3(0,-60,861),60],
	["road","Crossing the traffic lanes",Vector3(-1650,1100,1900),Vector3(-1150,760,1950),Vector3(-2600,1450,1250),Vector3(-1900,900,1000),60],
	["approach","Final approach to Bay 3",Vector3(18,-130,2150),Vector3(18,-138,1250),Vector3(0,-60,861),Vector3(0,-130,861),52],
	["lock","Through the pressure lock",Vector3(18,-140,840),Vector3(18,-140,690),Vector3(10,-144,640),Vector3(40,-170,420),70],
	["hangar","Round the parked Kestrel",Vector3(6,-180,353),Vector3(30,-196,452),Vector3(88,-193,406),Vector3(88,-194,400),58],
	["berth","From the ramp past the freight",Vector3(90,-203.4,453),Vector3(104,-203.4,445),Vector3(99,-204,441),Vector3(118,-203,425),58],
	["wall","Along the hangar wall",Vector3(138,-203.4,384),Vector3(138,-203.4,404),Vector3(149,-203.5,396),Vector3(149,-203.5,418),58],
	["engine","Round the Kestrel's reactor",Vector3(86.1,-196.64,422),Vector3(85.1,-196.64,415),Vector3(89.5,-197,415),Vector3(90,-197,417),66],
	["mess","Into the mess",Vector3(86.1,-192.68,407.4),Vector3(85.9,-192.68,404),Vector3(83.6,-193.3,402),Vector3(83.6,-193.3,399),66],
	["lift","Out of the market lift",Vector3(1.6,-48.1,338),Vector3(-22,-48,392),Vector3(-48,-44.5,405),Vector3(-60,-44,400),62],
	["noodles","Down the row to Cloudworks",Vector3(-30,-48,384.6),Vector3(-92,-47,386.5),Vector3(-60,-45,392),Vector3(-130,-30,440),66],
	["platform","Line 3 from the platform",Vector3(8,-35.4,422.4),Vector3(60,-35,422.4),Vector3(70,-35.8,426),Vector3(120,-34,426),66],
	["park","From the lift to the stream",Vector3(2,192,369),Vector3(50,192.4,448),Vector3(60,195,440),Vector3(120,192,470),68]]
var game
var ch
var rows := []
const CSV_COLUMNS := "stretch,where,avg_fps,low_1pct_fps,avg_ms,worst_ms,gpu_ms,cpu_render_ms,process_ms,draws,triangles,p95_ms,p99_ms,avg_draws,avg_triangles,frames"

func _initialize(): run.call_deferred()

func run():
	seed(77601)
	var started := Time.get_ticks_usec()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch = game.chapter
	print("LOAD chapter ms ", (Time.get_ticks_usec()-started)/1000.)
	game.hud.visible = false
	# The delayed disembark spawns the crew and takes the camera. Let it finish
	# before the first route so we never time a player's spawn screen as the bay.
	if game.targs.has("docked"):
		while not ch.on_foot: await process_frame
	else:
		# The scripted camera flies independently of the ship. Keep the latter
		# outside the capture lane so autopilot cannot cut to a landing shot.
		ch.throttle = 0.
		ch.spd = 0.
	var cam: Camera3D = ch.ext_cam
	var secs := float(game.targs.get("secs","8"))
	var only := str(game.targs.get("only","")).split(",",false)
	var id := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(id,true)
	print("BENCH  ",RenderingServer.get_video_adapter_name(),"  ",root.size.x,"x",root.size.y,"  preset ",["Low","Medium","High"][clampi(game.quality,0,2)],"  ",Engine.get_version_info().string)
	print("%-10s %8s %8s %8s %8s %8s %8s %8s %7s %9s" % ["stretch","avg fps","1% low","avg ms","worst","gpu ms","cpu ms","process","draws","triangles"])
	for r in RUNS:
		if not only.is_empty() and not r[0] in only: continue
		cam.current = true
		cam.attributes = null
		cam.near = .25
		cam.fov = r[6]
		await _fly(cam,r,0.,1.2,false)                    # settle: shader builds, TAA history, district light
		if not cam.current: return
		await _fly(cam,r,1.2,secs,true)
		if not cam.current: return
	var out := CSV_COLUMNS+"\n"
	var holds := true
	for r in rows:
		out += ",".join(r.map(func(v): return str(v)))+"\n"
		if r[3]<60.: holds = false
	var where := ProjectSettings.globalize_path("res://").path_join("../ch01_bench.csv")
	if game.targs.has("report"):
		var dir := ProjectSettings.globalize_path("res://../qa/evidence/perf01/")
		DirAccess.make_dir_recursive_absolute(dir)
		where = dir.path_join(str(game.targs.report).validate_filename()+".csv")
	var more: bool = game.targs.has("add") and FileAccess.file_exists(where)
	var f := FileAccess.open(where,FileAccess.READ_WRITE if more else FileAccess.WRITE)
	if f:
		f.seek_end()
		if more: f.store_string(out.get_slice("\n",1)+"\n" if rows.size()==1 else out.substr(out.find("\n")+1))
		else: f.store_string("# %s, %dx%d, preset %d, video memory %d MB\n" % [RenderingServer.get_video_adapter_name(),root.size.x,root.size.y,game.quality,int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.)]+out)
		f.close()
		print("saved ",where.simplify_path())
	print("BENCH ","holds 60 fps in every stretch, 1% lows included" if holds else "drops under 60 fps somewhere: see the 1% low column")
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer: player.stop()
	game.queue_free()
	for i in 6: await process_frame
	quit()

func _fly(cam: Camera3D, r: Array, from: float, secs: float, keep: bool):
	var id := root.get_viewport_rid()
	var ms := []
	var gpu := 0.
	var cpu := 0.
	var script := 0.
	var draws := 0
	var tris := 0
	var sum_draws := 0
	var sum_tris := 0
	var t := 0.
	var last := Time.get_ticks_usec()
	while t<secs:
		var u := clampf(t/secs,0.,1.) if keep else 0.
		cam.global_position = ch.station.to_global(r[2].lerp(r[3],u))
		cam.look_at(ch.station.to_global(r[4].lerp(r[5],u)),ch.station.global_basis.y)
		await RenderingServer.frame_post_draw
		if not cam.current:
			push_error("Camera changed during benchmark: "+str(r[0]))
			quit(1)
			return
		var now := Time.get_ticks_usec()
		var dt := (now-last)/1000.
		last = now
		t += dt/1000.
		if not keep: continue
		ms.append(dt)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(id)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(id)+RenderingServer.get_frame_setup_time_cpu()
		script += Performance.get_monitor(Performance.TIME_PROCESS)*1000.
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var pc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		sum_draws += dc
		sum_tris += pc
		draws = maxi(draws,dc)
		tris = maxi(tris,pc)
	if not keep or ms.is_empty(): return
	var n := ms.size()
	var total := 0.
	for m in ms: total += m
	ms.sort()
	# 1% low: the average of the slowest hundredth, the figure reviewers use
	var tail := ms.slice(maxi(0,n-maxi(1,n/100)))
	var slow := 0.
	for m in tail: slow += m
	slow /= tail.size()
	var row := [r[0],r[1],snappedf(1000.*n/total,.1),snappedf(1000./slow,.1),snappedf(total/n,.01),snappedf(ms[-1],.01),snappedf(gpu/n,.01),snappedf(cpu/n,.01),snappedf(script/n,.01),draws,tris]
	row.append_array([snappedf(ms[ceili(n*.95)-1],.01),snappedf(ms[ceili(n*.99)-1],.01),roundi(float(sum_draws)/n),roundi(float(sum_tris)/n),n])
	rows.append(row)
	print("%-10s %8.1f %8.1f %8.2f %8.2f %8.2f %8.2f %8.2f %7d %9d" % [row[0],row[2],row[3],row[4],row[5],row[6],row[7],row[8],draws,tris])
