extends Node

signal finished(scene: PackedScene)
var worker := Thread.new()
var watch_close := false
var closing := false

static func _read(path: String) -> PackedScene:
	return load(path) as PackedScene

func start(path: String) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tree := get_tree()
	watch_close = tree.auto_accept_quit
	if watch_close:
		tree.auto_accept_quit = false
		tree.root.close_requested.connect(_close)
	if worker.start(_read.bind(path)) != OK:
		_finish(_read(path))

func _close() -> void:
	closing = true

func _process(_delta: float) -> void:
	if worker.is_alive(): return
	_finish(worker.wait_to_finish() as PackedScene)

func _finish(scene: PackedScene) -> void:
	set_process(false)
	var tree := get_tree()
	if watch_close:
		tree.root.close_requested.disconnect(_close)
		tree.auto_accept_quit = true
	queue_free()
	if closing: tree.quit()
	else: finished.emit(scene)
