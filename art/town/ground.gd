extends SceneTree
## Lists what stands in the street for ground.py. godot --headless --path game --script ../art/town/ground.gd -- test=relay ch=1 list=<file>
func _initialize(): run.call_deferred()
func run():
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var out := []
	for e in load("res://scripts/town.gd").stood:
		var f: Transform3D = e[1]
		var phi := atan2(f.origin.x, 3760. - f.origin.y)
		var side := Vector3(cos(phi), sin(phi), 0.)
		out.append([e[0], phi * 3810., f.origin.z, atan2(f.basis.z.dot(side), f.basis.z.z), 3810. - Vector2(f.origin.x, 3760. - f.origin.y).length()])
	FileAccess.open(game.targs.list, FileAccess.WRITE).store_string(JSON.stringify(out))
	print("listed ", out.size())
	OS.kill(OS.get_process_id())
