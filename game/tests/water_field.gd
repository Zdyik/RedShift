extends SceneTree
## Actual GPU readback, including fractional impacts and scrolling. Run with
## --resolution 320x180 --fixed-fps 60 --script res://tests/water_field.gd
const Field = preload("res://scripts/water_field.gd")
var field := Field.new()
var material := ShaderMaterial.new()
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if ok: print("PASS ",label)
	else:
		failed = true
		printerr("FAIL ",label)

func _read() -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var tex: Texture2DRD = material.get_shader_parameter("wake_map")
	return tex.get_image()

func _energy(image: Image) -> float:
	var sum := 0.
	for x in Field.SIDE:
		for y in Field.SIDE:
			var c := image.get_pixel(x,y)
			sum += c.g*c.g+c.b*c.b
	return sum

func _pair(left: float,right: float,flow := Vector2.ZERO) -> Image:
	field.clear()
	field.flow = flow
	field.move_to(Vector2.ZERO)
	field.impact(Vector2(-.5,0.),.36,left)
	field.impact(Vector2(.5,0.),.36,right)
	field.tick(Field.STEP)
	for n in 15: field.tick(4.*Field.STEP)
	return await _read()

func _run() -> void:
	var shader := Shader.new()
	shader.code = 'shader_type spatial;\n#include "res://shaders/water_field.gdshaderinc"\nvoid fragment(){ ALBEDO=vec3(wake_height(UV)); }'
	material.shader = shader
	field.bind(material,.0625)
	var pos := Vector2(124.,23888.)
	field.move_to(pos)
	field.impact(pos,.36,-.04)
	field.tick(Field.STEP*.5)
	if not RenderingServer.get_rendering_device():
		field.tick(Field.STEP)
		_check(field._domain==Vector4.ZERO,"Headless fallback")
		field.release()
		quit(int(failed))
		return
	_check(field._domain==Vector4.ZERO,"Fixed timestep")
	field.tick(Field.STEP*.5)
	var initial := await _read()
	_check(initial!=null and initial.get_width()==Field.SIDE,"RD image")
	if initial:
		_check(initial.get_pixel(128,128).r<-.03 and initial.get_pixel(131,128).r>0.,"Signed depression and raised lip")
		_check(absf(initial.get_pixel(129,128).g)>.05,"Normals respond on the first frame")
		field.move_to(pos+Vector2(2.,-1.))
		field.tick(Field.STEP)
		var shifted := await _read()
		_check(shifted.get_pixel(96,144).r<-.012 and absf(shifted.get_pixel(128,128).r)<.00001,"Scrolled in world space")
		for i in 16: field.tick(4.*Field.STEP)
		var wave := await _read()
		var peak := 0.
		for i in range(106,117): peak = maxf(peak,absf(wave.get_pixel(i,144).g))
		_check(peak>.002,"Wave reaches second annulus, slope "+str(peak))
		for i in 47: field.tick(4.*Field.STEP)
		var tail := await _read()
		var ratio := _energy(tail)/maxf(_energy(wave),.000001)
		_check(ratio<.35,"Damping, remaining integrated squared slope "+str(ratio))
		field.move_to(Vector2.ZERO)
		_check(field._domain==Vector4.ZERO,"Warp clears old patch")
		field.impact(Vector2.ZERO,.3,.04)
		field.tick(Field.STEP)
		var reset := await _read()
		_check(reset.get_pixel(128,128).r>.02 and reset.get_pixel(96,144).r==0.,"No stale data on restart")
		field.tick(5.)
		_check(field._domain==Vector4.ZERO,"Idle shutdown")
		var diver := PlayerTP.new()
		diver.actor = Actor.new()
		diver.add_child(diver.actor)
		diver.velocity = Vector3.DOWN*8.
		field.walk(Field.STEP,pos,diver,false,.046)
		field.walk(Field.STEP,pos,diver,true,.046)
		var entry := await _read()
		_check(not diver.is_on_floor() and entry.get_pixel(128,128).r<-.03,"Entry before touching the bottom")
		field.walk(Field.STEP,pos,diver,true,.046)
		_check(field._remaining<Field.REST-Field.STEP,"No extra hit while submerged")
		diver.free()
		var left := await _pair(-.04,0.)
		var pair := await _pair(-.04,-.04)
		var opposite := await _pair(-.04,.04)
		var drift := await _pair(-.04,-.04,Vector2(.375,-.1875))
		var sum := 0.
		var single := 0.
		var cancel := 0.
		var error := 0.
		for y in range(105,151):
			# The centreline passes between columns 127 and 128.
			single += absf(left.get_pixel(127,y).r+left.get_pixel(128,y).r)
			sum += absf(pair.get_pixel(127,y).r+pair.get_pixel(128,y).r)
			cancel += absf(opposite.get_pixel(127,y).r+opposite.get_pixel(128,y).r)
			for x in range(100,156):
				error = maxf(error,absf(pair.get_pixel(x,y).r-drift.get_pixel(x+6,y-3).r))
		_check(single>.005 and absf(sum/single-2.)<.05,"Constructive centreline ratio "+str(sum/single))
		_check(cancel<single*.01,"Destructive centreline residual "+str(cancel/single))
		_check(error<.00015,"Fractional current transports the entire wave packet, max error "+str(error))
	field.release()
	for i in 5: await process_frame
	quit(int(failed))
