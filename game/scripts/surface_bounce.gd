extends RefCounted
## High-detail outdoor diffuse transport. Only stable, opaque, metre-scale
## surfaces may enter the signed distance field. Other objects still receive
## light, including indirect light from sources outside the current frame.
const SOURCE := &"surface_bounce_source"
const Task = preload("res://scripts/task_lighting.gd")
var _world:Node
var _environment:Environment

static func configure(env:Environment)->void:
	env.sdfgi_cascades=4
	# All four grids divide a 512 m floating-origin translation evenly.
	# That keeps the same probe phase after a large world rebase.
	env.sdfgi_min_cell_size=.125
	env.sdfgi_y_scale=Environment.SDFGI_Y_SCALE_75_PERCENT
	env.sdfgi_read_sky_light=true
	env.sdfgi_use_occlusion=true
	env.sdfgi_energy=1.
	env.sdfgi_bounce_feedback=.34
	env.sdfgi_normal_bias=1.1
	env.sdfgi_probe_bias=1.1

static func high_quality()->bool:
	var args:=OS.get_cmdline_user_args()
	if "bounce=off" in args:return false
	if "quality=low" in args or "quality=medium" in args or "q=1" in args or "q=0" in args:return false
	if "quality=high" in args or "q=2" in args:return true
	var config:=ConfigFile.new()
	return config.load("user://settings.cfg")!=OK or config.get_value("s","quality",2)>=2

func watch(world:Node,env:Environment,sun:DirectionalLight3D,high:bool,overcast:bool)->void:
	if not high or not RenderingServer.get_rendering_device() or RenderingServer.get_current_rendering_method()!="forward_plus":return
	if not high_quality():return
	_world=world
	_environment=env
	configure(env)
	if overcast:
		# SDFGI samples the HDR sky directly instead of the old blue ambient
		# fill. Match its diffuse level without scaling the visible sky or
		# applying the same gain to the sun a second time.
		env.sdfgi_energy=2.85
		sun.light_indirect_energy=.32
	world.get_tree().node_added.connect(_classify)

func _classify(node:Node)->void:
	if node is GeometryInstance3D and _world.is_ancestor_of(node):
		if not node.is_in_group(SOURCE):
			node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	elif node is Light3D and not node is DirectionalLight3D and _world.is_ancestor_of(node):
		# Only fixed lamps can be baked. Keep the active counter lights
		# dynamic: their existing task shaders handle fine local contact.
		if node.is_in_group(SOURCE):
			node.light_bake_mode=Light3D.BAKE_STATIC
			node.light_indirect_energy=.65
		elif node is Task.Fixture and not node.cabin:
			node.light_bake_mode=Light3D.BAKE_DYNAMIC
			node.light_indirect_energy=.48
		else:node.light_bake_mode=Light3D.BAKE_DISABLED

func enabled()->bool:
	return _environment!=null

func suspend()->void:
	if _environment:_environment.sdfgi_enabled=false

func settled()->void:
	if _environment:_environment.sdfgi_enabled=true

func close()->void:
	if _world:
		_world.get_tree().node_added.disconnect(_classify)
	_world=null
	_environment=null
