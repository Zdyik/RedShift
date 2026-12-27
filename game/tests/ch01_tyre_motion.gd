extends "res://tests/ch01_tires.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_tyre_motion.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1
## Follow the same front wheel through four trajectories. Each arrives
## at the same position, heading and axle phase for the captured frame.
var motion_case := ""
var frame_index := 0
var stationary := Vector4.ZERO

func _capture_dir() -> String:
	return "res://../qa/evidence/live/tires/"

func _track_wheel():
	var remaining := maxf(0.,(53-frame_index)/60.)
	frame_index += 1
	var braking := motion_case=="braking"
	var yaw_rate := .97 if motion_case=="outside" else (-.97 if motion_case=="inside" else 0.)
	var speed := 0. if motion_case=="rest" else (4.8 if braking else 8.4)
	var distance := speed*remaining
	if braking:
		distance += 4.*remaining*remaining
		speed += 8.*remaining
	var angle := yaw_rate*remaining
	var offset := Vector3.BACK*distance
	if yaw_rate!=0.:
		offset = Vector3(cos(angle)-1.,0.,sin(angle))*speed/yaw_rate
	subject.mode = "manual"
	subject.clearance = .957
	subject.run = 11.
	var finish: Transform3D = ch.shore.traffic._lane_pose(subject)
	subject.transform = finish*Transform3D(Basis(Vector3.UP,-angle),offset)
	subject.run -= distance
	subject.velocity = -subject.basis.z*speed
	subject.ground(.957)
	subject.light(0.,braking,false,1./60.,yaw_rate)
	var cam: Camera3D = ch.ext_cam
	cam.global_position = subject.to_global(eye)
	cam.look_at(subject.to_global(sight),subject.global_basis.y)

func _check_load(label: String):
	var load_now := _measured()
	var pose: Vector4 = subject.chassis.get_instance_shader_parameter("wheel_pose")
	print("TYRES ",label," mm=",load_now*1000.," pose=",pose)
	check(absf(subject.run-11.)<.001 and absf(_mean(load_now)-.0235)<.00005,"POSE "+label)
	match label:
		"rest":
			stationary = load_now
			check(is_equal_approx(load_now.x,load_now.y) and pose.y==0.,"REST")
		"braking":
			check(load_now.x>stationary.x+.004 and load_now.z<stationary.z-.004 and pose.z<0.,"DIVE")
		"outside":
			check(load_now.y>load_now.x+.01 and load_now.w>load_now.z+.01 and pose.w<0. and pose.y>.2,"OUTSIDE")
		"inside":
			check(load_now.x>load_now.y+.01 and load_now.z>load_now.w+.01 and pose.w>0. and pose.y<-.2,"INSIDE")
			_response_checks()

func _corner(rate: int) -> Vector4:
	# Combined steering and deceleration at different simulation rates.
	subject.basis = Basis.IDENTITY
	subject.velocity = -subject.basis.z*11.
	subject.light(0.,false,false)
	var dt := 1./rate
	for i in rate:
		var t := (i+1)*dt
		subject.basis = Basis(Vector3.UP,.75*t)
		subject.velocity = -subject.basis.z*(11.-5.*t)
		subject.light(t,true,false,dt,.75)
	return _measured()

func _response_checks():
	var fast := _corner(120)
	var slow := _corner(12)
	print("TYRES mixed 120/12 Hz mm=",fast*1000.," ",slow*1000.)
	check(fast.distance_to(slow)<.0015 and slow.y>slow.x and slow.x>slow.z and slow.w>slow.z,"LOW FPS")
	var turning := subject.wheel_angle
	subject.light(0.,false,false,1./60.)
	check(subject.wheel_angle>0. and subject.wheel_angle<turning and _measured().distance_to(stationary)>.002,"RETURN START")
	for i in 60: subject.light(0.,false,false,1./60.)
	check(_measured().is_equal_approx(stationary) and subject.wheel_angle==0.,"RETURN END")
	subject.ground(1.08)
	subject.light(0.,true,false,1./60.,.71)
	check(_measured().is_zero_approx() and subject.contact.modulate.a<.2,"AIRBORNE")
	subject.ground(.957)
	for i in 3: subject.light(0.,false,false,1./60.)
	var impact := _mean(_measured())-_mean(stationary)
	check(impact>.002 and impact<.007 and absf(subject.lid.position.y+.957-.901+_mean(_measured())-.03)<.0001,"LANDING")
	for i in 60: subject.light(0.,false,false,1./60.)
	check(_measured().is_equal_approx(stationary),"REBOUND")
	subject.velocity = subject.basis.z*9.
	subject.light(0.,false,false)
	for i in 20:
		subject.velocity = subject.basis.z*(9.-(i+1)*.14)
		subject.light(0.,true,false,1./60.)
	check(_measured().z>stationary.z+.004 and _measured().x<stationary.x-.004,"REVERSE BRAKE")
	subject.velocity = Vector3.ZERO
	for i in 24: subject.light(0.,true,false,1./12.,.9)
	check(_measured().is_equal_approx(stationary),"STATIONARY STEERING")

func tour():
	await _prepare_road()
	for label in ["rest","braking","outside","inside"]:
		motion_case = label
		frame_index = 0
		await _view(label,8,Vector3(1.91,-.64,-2.13),Vector3(.98,-.65,-1.36),40.)
	p.cam.make_current()
	game.hud.visible = true
	print("TYRE MOTION DONE")
