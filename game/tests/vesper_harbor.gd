extends SceneTree
## godot --headless --path game --script res://tests/vesper_harbor.gd
const Plan = preload("res://scripts/vesper/plan.gd")
const Weather = preload("res://scripts/vesper/weather.gd")
var failed := false

func _check(ok:bool,label:String) -> void:
	if ok: print("PASS ",label)
	else:
		failed=true
		printerr("FAIL ",label)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var edge := Vector2i(Plan.LIMIT-1,2)
	var eye := Vector3(197.,-1.,42.)
	for quality in 3:
		var ocean := Weather.new()
		ocean.quality=quality
		root.add_child(ocean)
		ocean._follow_breakers(eye,Vector2i.ZERO,false)
		_check(ocean.breakers.is_empty(),"No offshore batches inland at preset "+str(quality))
		ocean._follow_breakers(eye,edge,false)
		if quality==0:
			_check(ocean.breakers.is_empty(),"Low preset has waves without spray batches")
			ocean.free()
			continue
		_check(ocean.breakers.size()==1,"One emitting wall beside the harbour")
		var strip := ocean.breakers[0]
		var sheet := strip.get_child(0) as MultiMeshInstance3D
		var drops := strip.get_child(1) as MultiMeshInstance3D
		var columns := int(sheet.material_override.get_shader_parameter("columns"))
		var beads := int(drops.material_override.get_shader_parameter("beads"))
		_check(sheet.multimesh.instance_count==2*columns and drops.multimesh.instance_count==beads*columns,"Sheet and spray counts agree with the shader")
		_check(sheet.material_override.get_shader_parameter("wall_axis")==Vector2.RIGHT,"Breakers point offshore")
		_check(strip.position.x==192. and strip.position.y==-3.,"Foam begins at the seaward face")
		var previous := strip.position
		var shift := Vector2i(-2,1)
		ocean._follow_breakers(eye-Plan.offset(shift),edge+shift,false)
		_check(strip.position+Plan.offset(shift)==previous,"Emitter grid retains its world position after a rebase")
		ocean._follow_breakers(Vector3(1.,0.,4.),Vector2i(-Plan.LIMIT,-Plan.LIMIT),false)
		_check(ocean.breakers.size()==2 and ocean.breakers[1].visible,"Two active sides at a corner")
		_check(sheet.material_override.get_shader_parameter("wall_axis")==Vector2.LEFT,"Reused batch turns towards the western shore")
		ocean._follow_breakers(eye,edge,false)
		_check(strip.visible and not ocean.breakers[1].visible,"Corner spray retires on a straight wall")
		ocean._follow_breakers(eye,edge,true)
		_check(not strip.visible,"Interior stops offshore rendering")
		ocean._follow_breakers(eye,Vector2i.ZERO,false)
		_check(not strip.visible and ocean.breakers.size()==2,"Returning inland retires both batches")
		ocean.free()
	quit(int(failed))
