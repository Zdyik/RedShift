extends SceneTree
## Run after bake_ding.gd when the relief changes. Build and simplify once
## offline so no village pays for procedural assembly during streaming.
func _initialize():
	var f:=preload("res://scripts/relay_forge.gd").new()
	preload("res://worlds/jing/brazier.gd").new().build(f)
	var mesh:=f.mesh()
	var err:=ResourceSaver.save(mesh,"res://worlds/jing/materials/brazier.res",ResourceSaver.FLAG_COMPRESS)
	print("FIRE VESSEL bake ",error_string(err))
	quit(int(err!=OK))
