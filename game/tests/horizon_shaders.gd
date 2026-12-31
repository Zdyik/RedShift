extends SceneTree
const MATERIALS:=[
	"res://shaders/vesper/motor_ribs.gdshader",
	"res://shaders/relay_curtain.gdshader",
	"res://shaders/relay_rainscreen.gdshader",
	"res://shaders/relay_city.gdshader",
	"res://shaders/vesper/tower.gdshader",
	"res://shaders/vesper/tower_crown.gdshader",
	"res://shaders/vesper/motor_bridge.gdshader",
	"res://worlds/brumere/facade.gdshader",
	"res://worlds/brumere/patina.gdshader",
	"res://worlds/brumere/permanent_way.gdshader",
	"res://worlds/brumere/terminal_glass.gdshader",
	"res://worlds/jing/architecture.gdshader",
	"res://worlds/jing/bridge.gdshader",
]
const Contact=preload("res://scripts/contact_horizon.gd")
func _initialize()->void:
	call_deferred("test")

func test()->void:
	var bad:=0
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	for path in MATERIALS:
		var shader:=load(path) as Shader
		if not shader or not shader.get_shader_uniform_list().any(func(item):return item.name=="finish_scans"):
			bad+=1
			printerr("FAIL missing scan array ",path)
	var scene:=Node3D.new()
	root.add_child(scene)
	var eye:=Camera3D.new()
	scene.add_child(eye)
	eye.near=.08
	eye.far=4500.
	eye.fov=9.
	var light:=DirectionalLight3D.new()
	scene.add_child(light)
	light.rotation_degrees=Vector3(-44,43,0)
	light.shadow_enabled=true
	light.directional_shadow_max_distance=12.
	var pass_=Contact.new()
	eye.compositor=Compositor.new()
	eye.compositor.compositor_effects=[pass_]
	var boxes:Array[MeshInstance3D]=[]
	for i in 12:
		var block:=MeshInstance3D.new()
		var mesh:=BoxMesh.new()
		mesh.size=Vector3(360.,220.,.2) if i==0 else Vector3(.54,41.,.025)
		block.mesh=mesh
		block.position=Vector3.ZERO if i==0 else Vector3((i-6)*4.,0.,.68)
		scene.add_child(block)
		boxes.append(block)
	for distance in [45.,275.,560.,930.]:
		eye.position.z=distance
		# A raised batten about three depth samples in front of the wall.
		for i in range(1,boxes.size()):boxes[i].position.z=.1+.00094*distance
		var frames:Array[Image]=[]
		for gain in [0.,.26,.26]:
			pass_.sync(light,gain)
			for i in 7:await RenderingServer.frame_post_draw
			frames.append(root.get_texture().get_image())
		var changed:=0
		var drift:=0
		var brightened:=0
		for y in range(0,frames[0].get_height(),2):
			for x in range(0,frames[0].get_width(),2):
				var a:=frames[0].get_pixel(x,y).r8
				var b:=frames[1].get_pixel(x,y).r8
				var c:=frames[2].get_pixel(x,y).r8
				if a-b>=2:changed+=1
				if b>a+1:brightened+=1
				if absi(b-c)>=2:drift+=1
		print("CONTACT z=",distance," changed=",changed," drift=",drift," lifted=",brightened)
		if brightened or drift or pass_.failed or (changed<16 if distance<800 else changed!=0):bad+=1
	scene.queue_free()
	for i in 6:await process_frame
	print("HORIZON SHADERS ",MATERIALS.size()," materials, ",bad," failures")
	quit(1 if bad else 0)
