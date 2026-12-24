extends "res://tests/player_tp.gd"
## Intrusions can start *inside* a sphere cast. Use moving test fixtures.
func run() -> void:
	for action in ["l","r","f","b","sprint","jump","down"]:
		if not InputMap.has_action(action): InputMap.add_action(action)
	root.add_child(game)
	box(Vector3(0,-.10,0),Vector3(25,.2,20))
	pl=PlayerTP.make(game)
	root.add_child(pl)
	await spawn(0)
	var lip:=box(Vector3(0,1.52,1.20),Vector3(6,2,.04))
	# The new collider is registered immediately, before the next slide.
	pl._place_camera(pl.global_position,Basis.IDENTITY,.5)
	check(pl.cam.position.z<1.18,"no lens crossing from overlapping cast origin")
	lip.queue_free()
	await physics_frame
	await spawn(5.)
	var wall:=box(Vector3(5.,1.,0.),Vector3(4.,2.,.12))
	Input.action_press("f")
	for i in 75:await physics_frame
	Input.action_release("f")
	check(absf(pl.position.z-.38)<.015,"holding against a flat wall stays put")
	wall.queue_free()
	await spawn(-5.)
	Input.action_press("f")
	for i in 27:await physics_frame
	Input.action_release("f")
	for i in 12:await physics_frame
	var start:=pl.position
	# Opposing panels leave less than the capsule diameter, with a clear retreat.
	for side in [-1.,1.]:
		box(start+Vector3(.315*side,1.,0),Vector3(.17,2.,.75))
	for i in 65:await physics_frame
	check(pl.position.z>start.z+.375 and not pl.test_move(pl.global_transform,Vector3.UP*.02,null,.001,true) and pl.position.z<1.2 and absf(pl.position.x+5)<.03 and pl.is_on_floor(),"recover to clear ground behind squeeze")
	Input.action_press("b")
	for i in 20:await physics_frame
	Input.action_release("b")
	check(pl.position.z>start.z+1.65,"steering after rescue")
	# Drop off an open edge, outside the playable volume. A fall must
	# recover to the same side, with a fresh camera and no residual speed.
	await spawn(10.)
	pl.minimum_y=-2.
	Input.action_press("r")
	for i in 45:await physics_frame
	Input.action_release("r")
	for i in 60:await physics_frame
	check(pl.position.x>10. and pl.position.x<12.5 and pl.is_on_floor() and pl.velocity.length()<.1,"recover from void on last supported floor")
	print("SAFETY OK" if failures==0 else "SAFETY FAIL")
	quit(1 if failures else 0)
