extends SceneTree
## One display pixel per millimetre at 1080p. Each rack has equal wire and gap widths.
## The two lower rows move in vertex() only. There is no CPU transform animation.
const Sun = preload("res://worlds/jing/daylight.gd")
const WIDTHS := [1,2,3,4,6,10]
const D := 1.65
var errors := 0
var stage := Node3D.new()
var probe := preload("micro_probe.gd").new()

func _initialize():
	main.call_deferred()

func rack(y:float,moving:bool):
	var vertices:=PackedVector3Array()
	for i in WIDTHS.size():
		var width:float=WIDTHS[i]*.001
		var centre:float=(i-2.5)*.25
		for j in range(-floori(.05/width),floori(.05/width)+1):
			var x:=centre+(j*2-.5)*width
			var p:=Vector3(x,y-.061,.27)
			var u:=Vector3.RIGHT*width
			var v:=Vector3.UP*.122
			vertices.append_array([p,p+v,p+v+u,p,p+v+u,p+u])
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var bars:=MeshInstance3D.new()
	bars.mesh=mesh
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""shader_type spatial;
render_mode cull_disabled;
uniform float sway;
void vertex(){VERTEX.x+=sway*sin(TIME*4.0);}
void fragment(){ALBEDO=vec3(.08,.12,.09);ROUGHNESS=.78;}"""
	m.set_shader_parameter("sway",.027 if moving else 0.)
	bars.material_override=m
	stage.add_child(bars)

func main():
	if not RenderingServer.get_rendering_device():
		printerr("Forward+ required")
		quit(1)
		return
	root.add_child(stage)
	var cam:=Camera3D.new()
	cam.near=.06
	cam.far=5100.
	cam.fov=rad_to_deg(2.*atan(.54/D))
	cam.position.z=D
	stage.add_child(cam)
	var day:=Sun.new()
	day.photo=true
	stage.add_child(day)
	day.set_process(false)
	var e:=Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color.WHITE
	e.ambient_light_energy=.13
	e.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	day.environment=e
	day.sun.look_at(Vector3(0.,-.75,-1.))
	day.sun.light_color=Color.WHITE
	day.sun.light_energy=2.8
	var wall:=MeshInstance3D.new()
	var panel:=QuadMesh.new()
	panel.size=Vector2(2.4,1.3)
	var matte:=StandardMaterial3D.new()
	matte.albedo_color=Color(.88,.88,.88)
	matte.roughness=1.
	panel.material=matte
	wall.mesh=panel
	stage.add_child(wall)
	rack(.31,false)
	rack(-.08,true)
	var args:=OS.get_cmdline_user_args()
	var tag:="after"
	if "maskoff" in args or "instant" in args or "baseline" in args:
		day.compositor=null
		tag="maskoff"
		if "instant" in args or "baseline" in args:
			root.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
			tag="instant"
		if "baseline" in args:
			tag="before"
			root.use_taa=true
			root.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
			day.sun.light_angular_distance=.51
			day.sun.shadow_blur=1.
			day.sun.shadow_bias=.017
			day.sun.shadow_normal_bias=.32
			day.sun.directional_shadow_split_1=.034
			day.sun.directional_shadow_split_2=.121
			day.sun.directional_shadow_split_3=.37
	if "pan" in args: tag+="_pan"
	var dir:=ProjectSettings.globalize_path("res://../qa/evidence/micro/"+tag+"/")
	DirAccess.make_dir_recursive_absolute(dir)
	if not day.compositor: day.compositor=Compositor.new()
	var fx:=day.compositor.compositor_effects
	fx.append(probe)
	day.compositor.compositor_effects=fx
	print("First split ",day.sun.directional_shadow_split_1*day.sun.directional_shadow_max_distance," m angle ",day.sun.light_angular_distance," blur ",day.sun.shadow_blur," scaler ",root.scaling_3d_mode)
	for i in 24: await RenderingServer.frame_post_draw
	var readings:=[]
	for i in 36:
		if "pan" in args: cam.position.x=.000375*i
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		if img.get_size()!=Vector2i(1920,1080):
			printerr("Run at 1920x1080")
			quit(1)
			return
		if i==11: img.save_png(dir+"rack.png")
		var static_row:=[]
		var moving_row:=[]
		for x in range(160,1760):
			static_row.append(img.get_pixel(x,432).r8)
			moving_row.append(img.get_pixel(x,822).r8)
		readings.append([static_row,moving_row])
	var file:=FileAccess.open(dir+"series.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(readings))
	file.close()
	if "pan" not in args and (probe.measured<1. or probe.measured>2.5 or probe.ground>.01):
		printerr("FAIL velocity readback")
		errors+=1
	if tag=="after" and not (probe.response>.25 and probe.response<.99):
		printerr("FAIL missing or saturated reactive mask")
		errors+=1
	stage.queue_free()
	await process_frame
	await process_frame
	quit(errors)
