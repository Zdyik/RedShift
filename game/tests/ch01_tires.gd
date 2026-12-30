extends "res://tests/ch01_surfaces.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_tires.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 tag=before
## Use production car meshes and the actual lane frame on the ring.
## A deterministic fixture controls only distance travelled and the lens.
const TestCar = preload("res://scripts/traffic_car.gd")
var subject: TestCar
var sight: Vector3
var eye: Vector3

func _capture_dir() -> String:
	var tag := "before" if "tag=before" in OS.get_cmdline_user_args() else "after"
	if "tag=live" in OS.get_cmdline_user_args():return "res://../qa/evidence/live/wheels/"
	return "res://../qa/evidence/response/tires_"+tag+"/"

func _track_wheel():
	var roads = ch.shore.traffic
	subject.run += subject.speed/60.
	subject.transform = roads._lane_pose(subject)
	subject.velocity = -subject.basis.z*subject.speed
	subject.light(0.,false,false,1./60.)
	var cam: Camera3D = ch.ext_cam
	cam.global_position = subject.to_global(eye)
	cam.look_at(subject.to_global(sight),subject.global_basis.y)

func _view(label: String, kind: int, start: Vector3, target: Vector3, fov: float, speed := 0.):
	var roads = ch.shore.traffic
	subject = TestCar.new()
	roads.add_child(subject)
	subject.init(roads.models,kind,3,18+kind)
	subject.collision_layer = 0
	subject.collision_mask = 0
	subject.mode = "route"
	subject.clearance = .926
	subject.lane = {"z":628.95}
	subject.run = 11.-speed*.90
	subject.speed = speed
	eye = start
	sight = target
	var cam: Camera3D = ch.ext_cam
	cam.attributes = null
	cam.near = .028
	cam.fov = fov
	cam.make_current()
	_track_wheel()
	process_frame.connect(_track_wheel)
	await snap(label)
	process_frame.disconnect(_track_wheel)
	check(cam.current and subject.visible and not subject.air,"TIRE "+label)
	if "tag=before" not in OS.get_cmdline_user_args():
		_check_load(label)
	subject.free()

func _measured() -> Vector4:
	return subject.chassis.get_instance_shader_parameter("tyre_load")

func _mean(wheels: Vector4) -> float:
	return wheels.dot(Vector4.ONE)*.25

func _check_load(label: String):
	var loaded := _measured()
	var road := subject.lid.position.y + subject.clearance - .901 + _mean(loaded)
	check(loaded.x > .01 and loaded.z > .01 and absf(road-.03) < .0001,"CONTACT "+label)
	subject.velocity = -subject.basis.z*9.
	subject.light(0.,false,false)
	for i in 15:
		subject.velocity = -subject.basis.z*(9.-(i+1)*.14)
		subject.light(0.,true,false,1./60.)
	var braking := _measured()
	check(braking.x > loaded.x and braking.z < loaded.z and is_equal_approx(_mean(loaded),_mean(braking)),"BRAKE "+label)
	subject.clearance += .08
	subject.light(0.,false,false,1./60.)
	var lifted := _measured()
	check(lifted.is_zero_approx() and subject.contact.modulate.a < .2,"LIFT "+label)
	subject.clearance -= .08
	for i in 60: subject.light(0.,false,false,1./60.)
	var settled := _measured()
	check(settled.is_equal_approx(loaded) and subject.contact.modulate.a > .9,"SETTLE "+label)

func _prepare_road():
	root.content_scale_size = Vector2i(1600,960)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_capture_dir()))
	ch.shore.cargo.hud.modulate.a = 0.
	p.actor.hide()
	await place_on(st,Q.frame(3,4.,640.).origin)
	var roads = ch.shore.traffic
	check(roads.deck==3,"Street level")
	for car in roads.traffic:
		if not car.air: car.lid.hide()
	game.hud.visible = false

func tour():
	await _prepare_road()
	await _view("sedan",4,Vector3(2.13,-.603,-1.29),Vector3(.985,-.534,-1.362),50.)
	await _view("van",5,Vector3(1.73,-.677,1.98),Vector3(.983,-.746,1.382),38.)
	await _view("cross",8,Vector3(1.71,-.76,-2.31),Vector3(.98,-.74,-1.36),36.)
	await _view("roll",9,Vector3(2.33,-.45,-2.24),Vector3(.95,-.525,-1.362),47.,8.4)
	p.cam.make_current()
	game.hud.visible = true
	print("TIRE REVIEW DONE")
