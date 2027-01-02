extends SceneTree
## Test the normally rendered screen sample on a calibration wall.
## No instrumentation in the production shader. Forward+, fixed fps 30.
const Fire=preload("res://scripts/hearth_fire.gd")
var errors:=0
var cam:=Camera3D.new()
var panel:=MeshInstance3D.new()

func _initialize():
	run.call_deferred()

func check(ok:bool,message:String):
	if ok:return
	errors+=1
	push_error(message)

func frame(n:int)->Image:
	for i in n:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func run():
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	root.use_taa=false
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	root.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
	root.scaling_3d_scale=1.
	root.add_child(cam)
	cam.current=true
	var grid:=QuadMesh.new()
	grid.size=Vector2(120,100)
	var mat:=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
render_mode unshaded, fog_disabled;
void fragment(){
	vec2 ramp=.13+.72*fract(SCREEN_UV*VIEWPORT_SIZE/64.);
	ALBEDO=vec3(pow(ramp,vec2(2.2)),.17);
}"""
	mat.shader=shader
	grid.material=mat
	panel.mesh=grid
	root.add_child(panel)
	var w:=root.size.x
	var h:=root.size.y
	var shape:=Vector3(.872,.618,.238)
	var near_shift:=0.
	var old:="baseline" in OS.get_cmdline_user_args()
	var holder:=Node3D.new()
	root.add_child(holder)
	for key:String in ["oven","grill","court","distance"]:
		var oven:=key=="oven"
		var grill:=key=="grill"
		cam.position=Vector3(0,.264,1.635) if oven else (Vector3(0,.265,1.51) if grill else Vector3(0,.69,2.25))
		cam.fov=40. if oven else 46.
		panel.position.z=-.133 if oven else (-8. if grill else (-.69 if key=="court" else -10.))
		var bed:=Vector3(2.61,.61,.91) if grill else Vector3.ZERO
		var size:=shape if oven else (Vector3(.125,.244,.273) if grill else Vector3(.94,.92,.94))
		var p:=Vector3(.439,0,.06) if grill else Vector3.ZERO
		var fire=Fire.attach(holder,p,size,24.65 if oven else (71.42 if grill else 764.3),oven or grill,bed)
		fire.set_process(false)
		fire.get_node("LuminousGas").hide()
		if fire.has_node("Firebrands"):fire.get_node("Firebrands").hide()
		fire.lamp.hide()
		var gas:Node3D=fire.get_node("HotAir")
		gas.hide()
		var cold:=await frame(20)
		gas.show()
		# Use the same rays within the upper heat plume each frame.
		var left:=cam.unproject_position(Vector3(-.33 if oven else -.29,.57 if oven else (.52 if grill else 1.26),0))
		var right:=cam.unproject_position(Vector3(.33 if oven else .29,.365 if oven else (.20 if grill else .62),0))
		var movements:=PackedFloat32Array()
		var run_y:=PackedFloat32Array()
		var envelope:=PackedFloat32Array()
		var prior:PackedVector2Array
		for i in 16:
			fire._process(.033333333)
			var hot:=await frame(2)
			var values:=PackedVector2Array()
			for y in range(maxi(8,int(left.y)),mini(int(right.y),h-8),3):
				if y%64<15 or y%64>48:continue
				for x in range(maxi(8,int(left.x)),mini(int(right.x),w-8),3):
					if x%64<15 or x%64>48:continue
					# Local slope from the actual unheated, tonemapped render.
					var dr:=cold.get_pixel(x+6,y).r-cold.get_pixel(x-6,y).r
					var dg:=cold.get_pixel(x,y+6).g-cold.get_pixel(x,y-6).g
					if dr<.04 or dg<.04:continue
					var diff:=hot.get_pixel(x,y)-cold.get_pixel(x,y)
					var delta:=Vector2(diff.r/dr,diff.g/dg)*12.
					envelope.append(delta.length())
					run_y.append(absf(delta.y))
					if not prior.is_empty():movements.append((delta-prior[values.size()]).length())
					values.append(delta)
			prior=values
		fire.free()
		if envelope.size()<300:
			check(false,"No visible calibration wall")
			continue
		envelope.sort()
		run_y.sort()
		movements.sort()
		var p50:=envelope[envelope.size()/2]
		var p95:=envelope[int(envelope.size()*.95)]
		var peak:=envelope[-1]
		var motion:=movements[int(movements.size()*.95)]
		print("WARP ",key," median %.2f p95 %.2f vertical95 %.2f peak %.2f motion95 %.2f pixels n=%d"%[p50,p95,run_y[int(run_y.size()*.95)],peak,motion,envelope.size()])
		if not old:
			var scale:=float(h)/720.
			check(p95>1.5*scale and motion>.36*scale,key+" weak optical motion")
			check(peak<10.*scale and motion<6.5*scale,key+" excessive distortion")
			if oven or grill:check(p50>1.4*scale and run_y[int(run_y.size()*.95)]>2.3*scale,key+" upper heat missing")
			if key=="court":near_shift=p95
			if key=="distance":check(p95>near_shift*1.06,"missing background separation")
	print("REFRACTION ",errors," failures")
	quit(int(errors>0))
