extends "res://tests/ch01_bench.gd"
## Identical lenses and camera poses for review. The benchmark uses the existing
## flight paths and wall clock, with image readback disabled during measurements.
func run():
	seed(77601)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	game.hud.visible=false
	var args:Dictionary=game.targs
	var dir:=ProjectSettings.globalize_path("res://../qa/evidence/clarity/" if args.has("clarity") else "res://../qa/evidence/lighting/")
	DirAccess.make_dir_recursive_absolute(dir)
	var tag:String=str(args.get("tag","review")).validate_filename()
	var dock:=args.has("docked")
	var bench:=args.has("measure")
	var only:=str(args.get("only","")).split(",",false)
	var route:Node3D=ch.station
	var cam:Camera3D=ch.ext_cam
	var views:={}
	var faults:=0
	print("LENS ",RenderingServer.get_video_adapter_name()," ",root.size," q=",game.quality," ",tag)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	# UPDATE_ONCE returns to UPDATE_DISABLED as soon as the frame is
	# presented. Track actual draws since the last cull, including wake-up.
	var drawn := {}
	if not bench and not args.has("live"):
		for vp in ch.pit.find_children("*", "SubViewport", true, false):
			var display := vp.get_child(0) as Mfd
			display.draw.connect(func(): drawn[display.kind] = true)
	await create_timer(1.55).timeout
	if dock:
		views={
			"bridge":[Vector3(1.55,5.67,-29.45),Vector3(0,5.36,-34),70.,ch.vessel],
			"cabin":[Vector3(0,5.66,14),Vector3(0,5.52,-2),69.,ch.vessel],
			"pad":[Vector3(6,-180,353),Vector3(88,-193,406),48],
			"hangar":[Vector3(60,-203.2,466),Vector3(55,-190,319),64],
			"wall":[Vector3(138,-203.4,393),Vector3(149,-203.5,405.9),58],
			"hall":[Vector3(4,-203.25,187),Vector3(-2,-200,152),68],
			"pub":[Vector3(-31,-203.3,159),Vector3(-60,-202,162),73],
			"gallery":[Vector3(19,-153.35,201.75),Vector3(-24,-151.7,202),63],
			"reef":[Vector3(-2.82,1.68,-2.51),Vector3(.64,1.92,-10.52),67,ch.station.interiors.wing.rooms[2]],
			"clinic":[Vector3(-2.82,1.68,-2.51),Vector3(.64,1.52,-10.52),67,ch.station.interiors.wing.rooms[3]],
			"street":[Vector3(2,-48.1,371),Vector3(-46,-31,461),76],
			"tea":[Vector3(-19,-48.12,359.2),Vector3(-20,-47,371),67],
			"tracks":[Vector3(8,-35.4,422.4),Vector3(70,-35.8,426),66],
			"park":[Vector3(4,191.8,373),Vector3(52,202,444),75],
			"pond":[Vector3(-21,191.75,442),Vector3(-47,191.8,467),62],
			"walk":[Vector3(12.,191.76,430.),Vector3(155,197,430),60],
			"creek":[Vector3(-28,190.98,442),Vector3(-38,190.14,444),62],
			"ivo":[Vector3(-23.54,-153.38,195.95),Vector3(-24,-153.63,194.4),46],
			"captain":[Vector3(.6,5.47,-33.1),Vector3(0,5.22,-31),39.,ch.vessel],
			"checkpoint":[Vector3(-5,-203.31,205),Vector3(0,-203,189),64.],
			"lounge":[Vector3(-34,-203.42,150.1),Vector3(-46,-203.81,145.7),54.],
			"hold":[Vector3(-1.5,1.68,23),Vector3(0,1.98,7),66.,ch.vessel],
			"bridge_return":[Vector3(1.55,5.67,-29.45),Vector3(0,5.36,-34),70.,ch.vessel]}
		print("BRIDGE ",ch.vessel.spawn_bridge," RAMP ",ch.vessel.spawn_ramp," PILOT ",ch.vessel.pilot_local)
	else:
		views={"cockpit":[],
			"orbit":[Vector3(-4800,1380,10300),Vector3(0,3760,430),51],
			"rim":[Vector3(-1480,390,3030),Vector3(135,140,810),44],
			"gate":[Vector3(13,-136,1210),Vector3(0,-125,860),47],
			"tunnel":[Vector3(12,-136,796),Vector3(0,-141,630),66]}
	if args.has("live"):
		# A separate number for normal play with the HUD and live displays.
		# Leave the external-camera routes unchanged for comparison.
		game.hud.visible=true
		await create_timer(2.).timeout
		var active:Camera3D=ch.pl.cam if dock else ch.cam
		var label:="disembark" if dock else "piloting"
		if not active.current or not ch.pit.visible:faults+=1
		var times:=[]
		var start:=Time.get_ticks_usec()
		var prev:=start
		if dock:Input.action_press("f")
		while prev-start<3500000:
			await RenderingServer.frame_post_draw
			var stamp:=Time.get_ticks_usec()
			times.append((stamp-prev)/1000.)
			prev=stamp
		if dock:Input.action_release("f")
		times.sort()
		var slow:=times.slice(times.size()-maxi(1,times.size()/100))
		var tail:=0.
		for ms in slow:tail+=ms
		print("LIVE ",label," frames ",times.size()," avg FPS ",1e6*times.size()/(prev-start)," low ",1000.*slow.size()/tail," worst ms ",times.back())
		if not active.current or not ch.pit.visible:faults+=1
		if root.get_texture().get_image().save_jpg(dir+tag+"_"+label+".jpg",.97)!=OK:faults+=1
	elif bench:
		if not dock:
			ch.throttle = 0.
			ch.spd = 0.
		for i in RUNS.size():
			var r:Array=RUNS[i]
			if (i>=4)!=dock or (not only.is_empty() and not r[0] in only):continue
			cam.current=true
			cam.attributes=null
			cam.near=.25
			cam.fov=r[6]
			await _fly(cam,r,0.,1.65,false)
			if not cam.current: return
			await _fly(cam,r,0.,float(args.get("secs",3.)),true)
			if not cam.current: return
		# Optional repeat after streaming the other routes. Keep the first
		# pass in the CSV and give this warm measurement a separate key.
		if dock and args.has("repeat_hangar"):
			for path in RUNS:
				if path[0]!="hangar":continue
				var revisit:Array=path.duplicate()
				revisit[0]="hangar_return"
				cam.fov=revisit[6]
				await _fly(cam,revisit,0.,1.65,false)
				await _fly(cam,revisit,0.,float(args.get("secs",3.)),true)
		var f:=FileAccess.open(dir+tag+("_foot" if dock else "_flight")+".csv",FileAccess.WRITE)
		f.store_line(CSV_COLUMNS)
		for row in rows:f.store_csv_line(PackedStringArray(row))
		f.close()
	else:
		for id in views:
			if not only.is_empty() and not id in only:continue
			var v:Array=views[id]
			if not v.is_empty():
				cam.current=true
				cam.attributes=null
				cam.near=.09
				cam.fov=v[2]
				var anchor:Node3D=v[3] if v.size()>3 else route
				if id in ["clinic","reef","ivo"]:
					ch.pl.global_position=anchor.to_global(Vector3(0,0,-4.1) if id!="ivo" else Vector3(-24,0,198))
				elif dock:ch.pl.global_position=ch.vessel.to_global(ch.vessel.spawn_bridge)
				cam.global_position=anchor.to_global(v[0]) if anchor else v[0]
				cam.look_at(anchor.to_global(v[1]) if anchor else v[1],Vector3.UP)
				ch.shots.name=id
			var fog_frames:=0
			for j in 48:
				await RenderingServer.frame_post_draw
				if ch.env.fog_enabled or (ch.env.volumetric_fog_enabled and ch.env.volumetric_fog_density>0.):
					fog_frames+=1
			if fog_frames:
				printerr("Unexpected global fog in ",id," for ",fog_frames," frames")
				faults+=1
			if args.has("clarity"):
				print("GRADE ",id," fog_frames=",fog_frames," contrast=",snappedf(ch.env.adjustment_contrast,.001)," saturation=",snappedf(ch.env.adjustment_saturation,.001))
			# Crossing the cull boundary must recover all five live instruments.
			var want_dash:bool=id in ["bridge","bridge_return","cockpit"]
			if want_dash or id in ["hall","park","gallery"]:
				if ch.pit.visible!=want_dash or ch.pit.panels.size()!=5:faults+=1
				for panel in ch.pit.panels:
					var display := panel.get_child(0) as Mfd
					if display.refresh != want_dash: faults += 1
					if want_dash:
						if not drawn.has(display.kind): faults += 1
					else:
						if panel.render_target_update_mode != SubViewport.UPDATE_DISABLED: faults += 1
						drawn.erase(display.kind)
			if id in ["hall","hangar","gallery","street","pub","tea","park","walk"]:
				if ch.sun_light.visible or ch.station.city.terrace.visible!=(id in ["park","walk"]):faults+=1
			if id=="hangar" and game.quality>=2:
				if not root.use_taa or not ch.bay or not ch.bay.effect or ch.bay.effect._failed or ch.bay.camera!=cam:faults+=1
			if id in ["wall","pad"] and game.quality >= 2 and ch.bay.mirror:
				var drawing:bool = ch.bay.mirror.render_target_update_mode == SubViewport.UPDATE_ALWAYS
				if drawing != (id == "pad") or drawing != (ch.bay.effect.planar != null) or ch.bay.camera != cam:faults+=1
			if id in ["street","park","bridge_return","pad"]:
				var street:bool = id in ["street","park"]
				if ch.station.on_street != street or ch.station.hangar.visible == street or ch.vessel.visible == street:faults+=1
			if faults:printerr("LIGHT CHECK ",id," cumulative failures ",faults)
			if root.get_texture().get_image().save_jpg(dir+tag+"_"+id+".jpg",.97)!=OK:quit(1);return
			print("SHOT ",id," ",ch.mood.settled," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," sun=",ch.sun_light.light_energy)
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	game.queue_free()
	for i in 10:await process_frame
	print("LIGHT OK" if faults==0 else "LIGHT FAIL")
	quit(0 if faults==0 else 1)
