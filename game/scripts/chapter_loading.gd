extends Control
## Covers chapter startup until the opening view has rendered. Staging uses
## the normal game loop so input, window events and the mixer keep running.
signal staging_finished

const ART := preload("res://assets/ui/ch01.jpg")
const Cache = preload("res://scripts/chapter_cache.gd")
const Kits = preload("res://scripts/crew_kit.gd")
const SHADERS := [
	"ch01_orbit", "planet_atmo", "ship", "hull", "glass_oneway", "kestrel_finish",
	"relay_shell", "relay_port", "relay_arc", "relay_radiator", "relay_windows",
	"relay_fleet", "relay_prop", "relay_deck", "relay_glazing", "relay_matte",
	"relay_clad", "interior", "relay_joinery", "relay_cycleway", "lcd", "screen", "canopy_glass", "plume", "flight_projection",
	"solid", "lamp", "display", "mfd_globe"
]
const RESOURCES := [
	"res://assets/models/station_ring.glb",
	"res://assets/models/vessel.glb",
	"res://assets/models/kestrel_refit.glb",
	"res://assets/models/kestrel_frame.glb",
	"res://assets/models/vessel_masks.png",
	"res://assets/models/vessel_int_masks.png",
]
var held: Array[Resource] = []
var cache := Cache.new()
var quality := 2
var samples_submitted := 0
var warm_label := false
var prepared := false
var target := 0.0
var progress := 0.0
var phase := "LOADING CHAPTER"
var started := 0
var previous := 0
var presented := false
var lod_jobs := {}
var staging_camera: Camera3D

func schedule_lods(source: ImporterMesh, instance: MeshInstance3D, slot: String) -> void:
	# Only simplify the private CPU mesh on a worker. The scene tree, GPU
	# upload and all materials stay on the main thread.
	var id := WorkerThreadPool.add_task(source.generate_lods.bind(55.0, -1.0, []))
	lod_jobs[id] = [source, instance, slot]

func _finish_lods() -> void:
	for id in lod_jobs.keys():
		if not WorkerThreadPool.is_task_completed(id): continue
		WorkerThreadPool.wait_for_task_completion(id)
		var job: Array = lod_jobs[id]
		job[1].mesh = job[0].get_mesh()
		cache.meshes.save(job[2], job[1].mesh)
		lod_jobs.erase(id)
		# Spread uploads out too when several decks finish together.
		break

func _exit_tree() -> void:
	for id in lod_jobs:
		WorkerThreadPool.wait_for_task_completion(id)
	lod_jobs.clear()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	_prepare()

func _prepare() -> void:
	# Let the menu present first. Retain the loaded resources so the normal
	# load() calls in the builders reuse them via Godot's resource cache.
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	cache.configure(Kits.MODELS)
	await _stage(RESOURCES + Kits.MODELS)
	prepared = true
	staging_finished.emit()

func _stage(models: Array) -> void:
	cache.select_preset(quality)
	warm_label = not cache.shader_hit
	phase = "COMPILING SHADERS" if warm_label else "LOADING CHAPTER"
	var pending: Array[String] = []
	# Forward+ queues pipeline preparation as material-bearing surfaces
	# enter the world. No camera sees these samples, so an early draw
	# cannot force the driver to finish a cold pipeline synchronously.
	var samples: Node3D
	if warm_label:
		samples = Node3D.new()
		add_child(samples)
	var count := maxi(models.size(), SHADERS.size() if samples else 0)
	for i in count:
		await get_tree().process_frame
		while visible and not presented: await get_tree().process_frame
		# Stagger uploads as well as compilation. Dispatching every GLB
		# together can stall the first frame on an immediate click.
		if i < models.size() and ResourceLoader.load_threaded_request(models[i]) == OK:
			pending.append(models[i])
		target = maxf(target, 0.08 * (i + 1) / count)
		if not samples or i >= SHADERS.size(): continue
		var mat := ShaderMaterial.new()
		mat.shader = Mats.shader("res://shaders/%s.gdshader" % SHADERS[i])
		var mesh := BoxMesh.new()
		mesh.material = mat
		var sample := MeshInstance3D.new()
		sample.mesh = mesh
		sample.layers = 0
		sample.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		samples.add_child(sample)
		samples_submitted += 1
	for path in pending:
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		var res := ResourceLoader.load_threaded_get(path)
		if res: held.append(res)
	if samples: samples.queue_free()

func begin(selected: int) -> void:
	quality = selected
	if cache.preset != quality:
		warm_label = false
		phase = "LOADING CHAPTER"
	started = Time.get_ticks_msec()
	show()
	# Always present feedback before entering any procedural builder, even
	# when the player spent enough time on the title to warm everything.
	await RenderingServer.frame_post_draw
	presented = true
	await get_tree().process_frame
	while not prepared:
		await get_tree().process_frame
	# Settings can change while the player browses the title menu.
	if cache.preset != selected: await _stage([])
	previous = Time.get_ticks_msec()
	# Keep the renderer active as meshes join the world so it can prepare
	# surfaces in small batches. No half-built geometry is drawn.
	staging_camera = Camera3D.new()
	staging_camera.cull_mask = 0
	staging_camera.far = 1.0
	staging_camera.environment = Environment.new()
	staging_camera.environment.background_mode = Environment.BG_COLOR
	add_child(staging_camera)
	staging_camera.make_current()
	await step(0.10)

func step(fraction := 0.0, caption := "") -> void:
	var now := Time.get_ticks_msec()
	if not caption.is_empty(): phase = caption
	target = maxf(target, fraction)
	if now - previous >= 12:
		await get_tree().process_frame
		previous = Time.get_ticks_msec()

func reveal(ch: Chapter) -> void:
	while not lod_jobs.is_empty():
		await get_tree().process_frame
	staging_camera.queue_free()
	phase = "PREPARING FLIGHT" if cache.shader_hit else "COMPILING SHADERS"
	target = 0.96
	# Compile the exact camera, mesh, compositor and shadow combinations
	# behind an opaque cover before the opening clock or flight input runs.
	var opening_camera := get_viewport().get_camera_3d()
	if not cache.shader_hit and ch.cam and ch.cam != opening_camera and opening_camera:
		ch.cam.make_current()
		await get_tree().process_frame
		opening_camera.make_current()
	target = 0.99
	await get_tree().process_frame
	await get_tree().process_frame
	cache.complete()
	phase = "FLIGHT READY"
	target = 1.0
	progress = 1.0
	await get_tree().process_frame

func _process(delta: float) -> void:
	if not visible: return
	if not lod_jobs.is_empty(): _finish_lods()
	# Milestones are estimates. Glide a little between them, never go back,
	# and reserve 100% for the final rendered frame.
	var goal := minf(target + 0.025, 0.99)
	var rate := 4.5 if progress < target - 0.01 else 0.42
	progress = maxf(progress, lerpf(progress, goal, 1.0 - exp(-rate * delta)))
	queue_redraw()

func _draw() -> void:
	var seconds := (Time.get_ticks_msec() - started) * 0.001
	var k := minf(size.y / 1080.0, size.x / 1152.0)
	var fit := maxf(size.x / ART.get_width(), size.y / ART.get_height())
	var span := ART.get_size() * fit * (1.05 - 0.045 * exp(-seconds * 0.045))
	draw_texture_rect(ART, Rect2((size - span) * 0.5, span), false)
	Ui.vgrad(self, Rect2(Vector2.ZERO, size), Color(Ui.BG, 0.05), Color(Ui.BG, 0.42))
	Ui.vgrad(self, Rect2(0, size.y * 0.46, size.x, size.y * 0.54), Color(Ui.BG, 0), Color(Ui.BG, 1))
	var margin := 116.0 * k
	var bar := Vector2(margin, size.y - 126.0 * k)
	var w := size.x - 2.0 * margin
	Ui.text(self, bar - Vector2(0, 129) * k, "CHAPTER  01    /    HIGH COUNCIL RELAY", 18 * k, Ui.ACC_HI, Ui.head_wide)
	Ui.text(self, bar - Vector2(2, 52) * k, Loc.t("c1_name").to_upper(), 68 * k, Ui.TXT, Ui.title)
	draw_rect(Rect2(bar, Vector2(w, 4 * k)), Color(Ui.TXT2, 0.32))
	draw_rect(Rect2(bar, Vector2(w * progress, 4 * k)), Ui.ACC)
	var dot := bar + Vector2(w * progress, 2 * k)
	draw_circle(dot, (7.0 + 2.0 * sin(seconds * 4.0)) * k, Color(Ui.ACC, 0.24))
	draw_circle(dot, 3.5 * k, Ui.ACC_HI)
	var foot := bar + Vector2(0, 44 * k)
	# Only show the compilation caption for a real warmup. No extra delay.
	var caption := "COMPILING SHADERS" if warm_label and seconds < 1.5 and progress < 1.0 else phase
	Ui.text(self, foot, caption, 19 * k, Ui.TXT, Ui.head_wide)
	Ui.text(self, foot, "%d%%" % floori(progress * 100.0), 20 * k, Ui.TXT, Ui.mono, HORIZONTAL_ALIGNMENT_RIGHT, w)
