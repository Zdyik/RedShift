extends "res://tests/water_field.gd"
## Read signed GPU displacement in metres. Requires Forward+.
## --resolution 320x180 --fixed-fps 30 -s res://tests/water_packets.gd
func _run() -> void:
	if not RenderingServer.get_rendering_device():
		quit(2)
		return
	var shader:=Shader.new()
	shader.code='shader_type spatial;\n#include "res://shaders/water_field.gdshaderinc"\nuniform int packet_count; uniform vec4 packets[6];\nvoid fragment(){ ALBEDO=vec3(wake_height(UV)+float(packet_count)*packets[0].x); }'
	material.shader=shader
	field.bind(material,.065)
	field.bind_packets(material)
	var film:=await _pair(-.04,.0)
	_check(field._packets.is_empty(),"Thin-film response unchanged")
	field.open_water=true
	var single:=await _pair(-.04,.0)
	var left:=field._packets[0]
	var pair:=await _pair(-.04,-.04)
	var opposite:=await _pair(-.04,.04)
	var sum:=0.
	var residual:=0.
	var reference:=0.
	var total:=0.
	var volume:=0.
	var outside_old:=0.
	var outside_new:=0.
	var peak:=.0
	for y in Field.SIDE:
		var a:=single.get_pixel(127,y).r+single.get_pixel(128,y).r
		reference+=absf(a)
		sum+=absf(pair.get_pixel(127,y).r+pair.get_pixel(128,y).r)
		residual+=absf(opposite.get_pixel(127,y).r+opposite.get_pixel(128,y).r)
		for x in Field.SIDE:
			var h:=single.get_pixel(x,y).r
			var d:=Vector2((x-127.5)*.065+.5,(y-127.5)*.065).length()
			total+=h
			volume+=absf(h)
			peak=maxf(peak,absf(h))
			if d>.67:
				outside_new+=h*h
				outside_old+=pow(film.get_pixel(x,y).r,2.)
	print("1 s outside 67 cm, sum of h^2 ",outside_old," -> ",outside_new," peak ",peak)
	_check(reference>.001 and absf(sum/reference-2.)<.02,"In-phase ratio "+str(sum/reference))
	_check(residual/reference<.002,"Opposite waves cancel, residual "+str(residual/reference))
	_check(absf(total)/volume<.001,"Impulse has negligible net volume "+str(absf(total)/volume))
	_check(outside_new>outside_old and peak<.04,"Wider travel without growing peaks")
	var v:=Vector2(1.13,-.66)
	await _pair(-.04,.0,v)
	var pos:=field._packets[0]
	_check(Vector2(pos.x-left.x,pos.y-left.y).distance_to(v)<.0001,"One second of advection in world metres")
	_check(absf(pos.z-1.)<.0001,"First tick injects, remaining ticks age the packet")
	for i in 18: field.tick(6.*Field.STEP)
	_check(field._packets.is_empty(),"Spent wavelets retired")
	for i in 40:
		field.impact(Vector2(.005*i,.0),.33,-.038)
		field.tick(Field.STEP)
	_check(field._packets.size()==Field.PACKETS,"Bounded active packet count")
	field.clear()
	_check(field._packets.is_empty() and field._pending.is_empty(),"Clear removes all optical state")
	field.move_to(Vector2.ZERO)
	field.impact(Vector2.ZERO,.24,-.013)
	_check(field._pending.is_empty(),"Weak pressure alone cannot trigger a tip return")
	field.impact(Vector2.ZERO,.24,-.013,true)
	field.tick(Field.STEP)
	_check(field._packets.size()==1 and field._packets[0].w>2.,"Small returning clump carries its optical tag")
	field.clear()
	field.release()
	for i in 5: await process_frame
	quit(int(failed))
