extends "res://tests/entry_volume.gd"
## Replay the exact camera, impulse and input timeline from round 13.
func review_folder() -> String:
	return "liquids14"

func _wade(base:Vector3) -> void:
	_trace_first.call_deferred(base)
	await super._wade(base)

func _trace_first(base:Vector3) -> void:
	for i in 260:
		await RenderingServer.frame_post_draw
		if not world.entry._events.is_empty():
			var e=world.entry._events[0]
			print("Entry at ",world.walker.position-base," depth plane ",e.bed," lift ",e.lift)
			if world.walker.position.y>0. or e.bed.z<=0. or e.bed.x<=.02:
				printerr("FAIL first strike on a dry or unmeasured bank")
				quit(1)
			return
