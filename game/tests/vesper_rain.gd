extends SceneTree
## godot --headless --path game --script res://tests/vesper_rain.gd
const Water = preload("res://scripts/vesper/surface_water.gd")
const Weather = preload("res://scripts/vesper/weather.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
var failed := false

func _check(ok: bool, label: String) -> void:
	if ok: print("PASS ",label)
	else:
		failed=true
		printerr("FAIL ",label)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var low := Water.new()
	low.setup(null,0)
	low.update(1.)
	_check(low.clock==0. and not low.gutter and low.gutter_depth.is_empty(),"Low preset skips channel simulation")
	var weather := Weather.new()
	root.add_child(weather)
	weather._rain_blocks(Vector2i.ZERO,Vector2i.ZERO)
	var material := weather.rain.material_override as ShaderMaterial
	var rebound:=weather.rebound
	_check(not rebound.shader.get_shader_uniform_list().is_empty(),"Macro rain shader compiles")
	var field:MultiMesh=weather.rain.get_child(0).multimesh
	_check(field.instance_count==81,"Macro grid extends past the full fade distance")
	var layers:={}
	for point:Vector3 in field.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		layers[int(point.z)]=true
	_check(layers.size()==11 and layers.has(3),"Rain includes the falling sphere and ten impact parts")
	var roofs: PackedInt32Array = material.get_shader_parameter("roofs")
	_check(roofs.size()==9 and roofs[4]==0 and (roofs[1]&63)==32+(hash(Vector2i.UP)&15),"Street and adjacent court have independent cover")
	var stop: Vector2i = Plan.STOPS[2]
	weather._rain_blocks(stop,stop)
	var shifted: PackedInt32Array = material.get_shader_parameter("roofs")
	_check((shifted[1]&63)==32+(hash(stop+Vector2i.UP)&15),"Warp updates awning handedness even at unchanged render coordinates")
	_check((shifted[1]>>6)==Plan.district(stop+Vector2i.UP),"Warp selects the matching collector roof profile")
	weather._rain_blocks(Vector2i(Plan.LIMIT-1,0),Vector2i(Plan.LIMIT-1,0))
	var boundary: PackedInt32Array = material.get_shader_parameter("roofs")
	_check(rebound.get_shader_parameter("roofs")==boundary and rebound.get_shader_parameter("origin_m")==Vector2(Plan.LIMIT-1,0)*Plan.BLOCK,"Falling rain and its rebound share cover and origin")
	_check(boundary[5]==-1,"No pavement splash beyond the seawall")
	var ocean := weather.water.material_override as ShaderMaterial
	var patch := weather.water.mesh as PlaneMesh
	_check(is_equal_approx(float(Plan.BLOCK)*(patch.subdivide_width+1)/patch.size.x,14.),"Ocean lattice moves by whole cells")
	_check(ocean.get_shader_parameter("origin_m")==Vector2(Plan.LIMIT-1,0)*Plan.BLOCK,"Foam anchored to the coast after rebasing")
	weather.free()
	var street := preload("res://scripts/vesper/streetscape.gd").new()
	var deck := street.deck
	var mock := {"street":street}
	for shader: Shader in [deck.shader,material.shader,ocean.shader,preload("res://shaders/vesper/rain_bed.gdshader")]:
		_check(not shader.get_shader_uniform_list().is_empty(),"Uniforms in "+shader.resource_path)
	for shader: Shader in [preload("res://shaders/relay_floor.gdshader"),preload("res://shaders/relay_mirror.gdshader")]:
		_check(not shader.get_shader_uniform_list().is_empty(),"Rain field consumer "+shader.resource_path)
	# Trigger shader validation on the transparent interior glass too.
	preload("res://shaders/vesper/window_rain.gdshader").get_shader_uniform_list()
	var a := Water.new()
	var b := Water.new()
	a.setup(mock,1)
	b.setup(mock,1)
	_check(deck.get_shader_parameter("gutter_field")==b.gutter,"Live channel bound to street")
	for i in 192:
		a.update(Water.TICK)
		for j in 4: b.update(Water.TICK*.25)
	_check(a.gutter_depth==b.gutter_depth,"Drainage independent of frame rate")
	_check(a.travel==b.travel and a.sediment==b.sediment,"Integrated travel and suspended silt independent of frame rate")
	var physical := true
	for i in a.sediment.size():
		physical=physical and a.sediment[i]>=0. and a.sediment[i]<=a.gutter_depth[i]
	for i in Water.STREAMS:
		physical=physical and a.travel[i]>1. and a.speed[i]>0. and a.speed[i]<=.125/Water.TICK
	_check(physical,"Silt remains bounded and every drain has a downstream velocity")
	print("FLOW metres in 8 seconds ",a.travel)
	var distance: PackedFloat32Array = deck.get_shader_parameter("stream_distance")
	b.update(.25*Water.TICK)
	var subframe: PackedFloat32Array = deck.get_shader_parameter("stream_distance")
	_check(subframe[0]>distance[0] and b.travel==a.travel,"Advect visible froth smoothly between simulation ticks")
	var bounded := true
	for value in a.gutter_depth: bounded=bounded and is_finite(value) and value>=0. and value<=1.
	_check(bounded and a.gutter_depth[47]<a.gutter_depth[37],"Open slot drains the retained film")
	# A single overflow changes one profile and propagates downstream
	# over several ticks. Compare against the steady-rain control.
	a._collect(0,1.)
	b._collect(0,0.)
	_check(a.gutter_depth[0]>b.gutter_depth[0] and a.gutter_depth[1]==b.gutter_depth[1],"Local intake")
	for i in 48:
		a._collect(0,0.)
		b._collect(0,0.)
	_check(a.gutter_depth[6]>b.gutter_depth[6] and a.gutter_depth[Water.CELLS]==b.gutter_depth[Water.CELLS],"Downstream transport without leaks across rows")
	_check(a.sediment[6]>b.sediment[6] and a.sediment[Water.CELLS]==b.sediment[Water.CELLS],"The injected silt follows the water downstream")
	# Equal surface wetness can mean damp asphalt or water still
	# draining from a cloudburst. Do not infer discharge from gloss.
	var clearing:=Water.new()
	clearing.setup(mock,1,Vector4.ZERO)
	clearing.update(Water.TICK,0.,.92,Vector4.ZERO)
	_check(clearing.gutter_depth[20]==0. and clearing.speed[0]==0.,"No phantom stream on a damp landing")
	clearing.stamp(Vector3(3.,0.,18.),Vector2.RIGHT,0,0.)
	var damp_print:=clearing.directions[0].z
	for i in 48: clearing.update(Water.TICK,0.,.92,Vector4(.61,.57,.1,.74))
	clearing.stamp(Vector3(3.,0.,18.),Vector2.RIGHT,1,0.)
	var flooded:=clearing.gutter_depth[20]
	_check(flooded>0. and clearing.directions[1].z>damp_print,"Residual runoff feeds grates and wets soles after rain stops")
	for i in 96: clearing.update(Water.TICK,0.,.92,Vector4.ZERO)
	_check(clearing.gutter_depth[20]<flooded,"Gutter recedes even while pores remain wet")
	quit(int(failed))
