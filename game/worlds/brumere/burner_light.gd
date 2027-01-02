extends OmniLight3D
## A wick and a coal bed have very different draughts. The room light and
## the material use the same phase, including across streaming and stops.
const AirCycle = preload("res://scripts/air_cycle.gd")
const Tasks = preload("res://scripts/task_lighting.gd")

var _phase: float
var _power: float
var _coal: bool
var _seconds := 0.

# The ledger and trolley have a task light with its own shadow budget.
# Modulate the requested power only. Visibility and fading stay with Tasks.
class Spill extends Node:
	var phase: float
	var fixture: Tasks.Fixture
	var power: float
	var seconds := 0.

	static func clock(fallback: float) -> float:
		var cycle := instance_from_id(AirCycle.owner_id) as AirCycle if AirCycle.owner_id else null
		return cycle.elapsed if cycle else fallback

	static func gain(time: float, angle: float, coal: bool) -> float:
		var t := time * (.72 if coal else 1.)
		# Keep in step with burner_pulse in burner.gdshaderinc.
		var pulse := .51*sin(6.4*t+angle)+.31*sin(12.61*t+3.*angle)+.18*sin(21.79*t-angle)
		return 1.+pulse*(.21 if coal else .085)

	func _process(dt: float) -> void:
		seconds = clock(seconds+dt)
		fixture.watts = power*gain(seconds,phase,false)

static func sync_spill(fixture: Tasks.Fixture, centre: Vector3) -> void:
	var spill := Spill.new()
	spill.phase = phase_for(centre)
	spill.fixture = fixture
	spill.power = fixture.watts
	fixture.add_child(spill)

static func glass(palette: Dictionary, imported := false) -> String:
	var key := "chimney_bell" if imported else "oil_globe"
	if not palette.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("hurricane.gdshader")
		mat.set_shader_parameter("imported_bell",imported)
		for scan in ["deposits","scratches","touch"]:
			mat.set_shader_parameter(scan,palette.surface.get_shader_parameter(scan))
		palette[key] = mat
	return key

static func grate(palette: Dictionary, ashpan := false) -> String:
	var key := "ashpan" if ashpan else "kiln"
	if not palette.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("coal_fire.gdshader")
		mat.set_shader_parameter("ashpan",ashpan)
		palette[key] = mat
	return key

static func phase_for(centre: Vector3) -> float:
	# Match Batch.part's custom-data seed, before its floating-origin shift.
	return TAU * float(hash(centre) & 65535) / 65536.

func _init(centre: Vector3, power: float, coal := false) -> void:
	_phase = phase_for(centre)
	_power = power
	_coal = coal
	light_energy = power

func _process(dt: float) -> void:
	_seconds = Spill.clock(_seconds+dt)
	light_energy = _power*Spill.gain(_seconds,_phase,_coal)
