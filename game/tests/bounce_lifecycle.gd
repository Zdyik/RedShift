extends SceneTree
## Small Forward+ check. Run with -- quality=high, -- quality=medium or -- bounce=off.
const Bounce=preload("res://scripts/surface_bounce.gd")
var faults:=0

func _initialize()->void:
	run.call_deferred()

func check(value:bool,subject:String)->void:
	if value:return
	faults+=1
	printerr("FAIL ",subject)

func run()->void:
	var flags:=OS.get_cmdline_user_args()
	var active:=RenderingServer.get_rendering_device()!=null and RenderingServer.get_current_rendering_method()=="forward_plus" and "quality=high" in flags and "bounce=off" not in flags
	var world:=Node3D.new()
	var env:=Environment.new()
	var sun:=DirectionalLight3D.new()
	root.add_child(world)
	world.add_child(sun)
	var bounce:=Bounce.new()
	bounce.watch(world,env,sun,true,true)
	check(bounce.enabled()==active and not env.sdfgi_enabled,"quality and loading gate")
	var outside:=MeshInstance3D.new()
	var leaf:=MeshInstance3D.new()
	var wall:=MeshInstance3D.new()
	var district:=Node3D.new()
	wall.add_to_group(Bounce.SOURCE)
	root.add_child(outside)
	district.add_child(leaf)
	district.add_child(wall)
	world.add_child(district)
	check(outside.gi_mode==GeometryInstance3D.GI_MODE_STATIC,"separate world")
	check(wall.gi_mode==GeometryInstance3D.GI_MODE_STATIC,"tagged surface in streamed group")
	check(leaf.gi_mode==(GeometryInstance3D.GI_MODE_DISABLED if active else GeometryInstance3D.GI_MODE_STATIC),"untagged geometry")
	bounce.settled()
	check(env.sdfgi_enabled==active,"arrived")
	if active:
		check(env.sdfgi_use_occlusion and is_equal_approx(env.sdfgi_bounce_feedback,.34),"feedback")
		check(is_equal_approx(env.sdfgi_max_distance,128.),"world grid")
	else:
		check(is_equal_approx(sun.light_indirect_energy,1.),"preserve original sunlight")
	bounce.suspend()
	check(not env.sdfgi_enabled,"clear caches for travel")
	bounce.settled()
	check(env.sdfgi_enabled==active,"second arrival")
	bounce.close()
	var extra:=MeshInstance3D.new()
	world.add_child(extra)
	check(extra.gi_mode==GeometryInstance3D.GI_MODE_STATIC and not bounce.enabled(),"release tree listener")
	world.free()
	outside.free()
	print("BOUNCE lifecycle ",flags," active ",active," failures ",faults)
	quit(faults)
