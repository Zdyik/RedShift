extends "res://tests/surface_travel.gd"
## godot --headless --path game --script res://tests/arrival_guidance.gd
## Inject a delayed port reply into a real Kestrel flight. Step the same
## controls, collision solver and approach computer at different frame rates.
func _run() -> void:
	if Routes.launch(self,0,1)!=OK or not await _wait_for_scene(Routes.ORBIT):
		quit(1)
		return
	var f=current_scene
	f.set_process(false)
	f._breakout()
	var start:Transform3D=f.ship.global_transform
	var sight:Basis=f.beacon.global_basis
	for hz in [20,30,60,120]:
		var dt:=1./float(hz)
		for past in [false,true]:
			f.phase=f.Phase.APPROACH
			f.waiting=true
			f.elapsed=.0
			f.approach_requested=false
			f.ship.global_transform=start
			if past:
				f.ship.global_position=f.gate+sight*Vector3(360.,170.,-950.)
				f.ship.global_basis=sight
			f.momentum=-f.ship.global_basis.z*520.
			f.speed=520.
			f.throttle=.8
			f.cam.make_current()
			f._measure()
			_key(KEY_F)
			f.tick(dt,Vector2.ZERO)
			_check(f.approach_requested and f.phase==f.Phase.APPROACH,"early request accepted")
			_key(KEY_V)
			var ready_at:=-1.
			for step in hz*25:
				var before:Vector3=f.ship.global_position
				var speed:float=f.speed
				f.tick(dt,Vector2.ZERO)
				if not _check(f.phase==f.Phase.APPROACH and f.approach_requested,"pending clearance retained"):break
				if not _check(before.distance_to(f.ship.global_position)<dt*551. and absf(speed-f.speed)<=dt*186.,"bounded travel and braking"):break
				if not _check(f.strike<=0. and f.ship.global_transform.is_finite(),"clears the gate hardware"):break
				if f.capture_ok and ready_at<0.:ready_at=f.elapsed
			_check(f.chase.current and f.capture_ok and f.speed<1. and absf(f.distance-680.)<2.,"safe hold short of the gate")
			f.waiting=false
			f.tick(dt,Vector2.ZERO)
			_check(f.phase==f.Phase.DESCENT,"port reply releases hold without another key")
			print("DOCK ",hz," Hz  past=",past,"  safe at %.2f s  hold %.1f m"%[ready_at,f.distance])
	# The flight above ran in a single engine frame. Let the mixer release
	# the active channels before tearing down its scene.
	for channel in f.sfx.get_children():
		if channel is AudioStreamPlayer:
			channel.stop()
			channel.stream=null
	unload_current_scene()
	# The dummy mixer runs on wall time even under --fixed-fps.
	for i in 15:
		OS.delay_msec(20)
		await process_frame
	print("ARRIVAL GUIDANCE ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
