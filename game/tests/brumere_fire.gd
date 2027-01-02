extends SceneTree
## godot --headless --path game -s res://tests/brumere_fire.gd
const Batch = preload("res://worlds/brumere/batch.gd")
const Burner = preload("res://worlds/brumere/burner_light.gd")
const Goods = preload("res://worlds/brumere/goods.gd")
const Beacon = preload("res://worlds/brumere/beacon.gd")
const Mill = preload("res://worlds/brumere/mill_drive.gd")
const Express = preload("res://worlds/brumere/express.gd")
const Air = preload("res://scripts/air_cycle.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	printerr("FAIL ",message)

func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	var palette := Batch.make_palette()
	var stage := Batch.new(palette)
	stage.shift = Vector3(151.,0.,-93.)
	Goods.hurricane(stage,Vector3(3.,1.,.2))
	Beacon.new()._manifest(stage,Vector3.ZERO,Vector3.RIGHT)
	var mill := Mill.new()
	mill._firebox(stage,Vector3(0.,38.,-12.),0)
	mill.free()
	var lamp := stage.root.get_node("HurricaneLamp") as Burner
	var kiln := stage.root.get_node("FurnaceLight") as Burner
	check(is_equal_approx(lamp._phase,stage.buffers["chimney_bell/chimney_bell"][18]*TAU),"lamp stream phase")
	check(is_equal_approx(kiln._phase,stage.buffers["pipe/kiln"][18]*TAU),"mill stream phase")
	check(not kiln.shadow_enabled and kiln.distance_fade_enabled,"limited light cost")
	var train := Express.new()
	train.setup(palette,0)
	var vents := 0
	var lanterns := 0
	for node in train.find_children("*","MultiMeshInstance3D",true,false):
		if node.material_override == palette.ashpan: vents += node.multimesh.instance_count
		if node.material_override == palette.oil_globe: lanterns += node.multimesh.instance_count
	check(vents==2 and lanterns==2,"only locomotive ash pans and inspection wicks")
	check(palette.ashpan.get_shader_parameter("ashpan") and not palette.kiln.get_shader_parameter("ashpan"),"different fuel beds")
	check(palette.chimney_bell.get_shader_parameter("imported_bell") and not palette.oil_globe.get_shader_parameter("imported_bell"),"glass scale")
	for key in ["kiln","ashpan","oil_globe","chimney_bell"]:
		var mat: ShaderMaterial = palette[key]
		var uniforms := mat.shader.get_shader_uniform_list()
		check(uniforms.any(func(u): return u.name=="heat_refraction" and u.type==TYPE_FLOAT),"thermal ray control "+key)
		check(not "hint_screen_texture" in mat.shader.code,"refraction must stay inside the fitting "+key)
	var clock := Air.install(root,Environment.new(),Air.Climate.BRUMERE) as Air
	var spill := stage.root.get_node("TaskKey").get_child(0) as Burner.Spill
	check(is_equal_approx(spill.phase,lamp._phase),"wick and shadowed task lighting share phase")
	var fires := 0
	for light in [lamp,kiln]+train.find_children("*","OmniLight3D",true,false):
		if not light is Burner: continue
		fires += 1
		var lo := INF
		var hi := -INF
		for i in 120:
			clock.seek(float(i)/60.)
			light._process(0.)
			if light == lamp:
				spill._process(0.)
				check(is_equal_approx(spill.fixture.watts/spill.power,lamp.light_energy/lamp._power),"wick and spill energy")
			lo = minf(lo,light.light_energy)
			hi = maxf(hi,light.light_energy)
		check(hi-lo>.028*light._power and lo>.78*light._power and hi<1.22*light._power,"stationary light "+str(light.name))
	check(fires==6,"marking and traffic lights stay constant")
	clock.free()
	stage.finish().free()
	train.free()
	print("BRUMERE FIRE checks complete, failures=",failures)
	quit(1 if failures else 0)
