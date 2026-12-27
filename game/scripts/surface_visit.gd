extends Node
## Lives beside the current surface, only for an excursion begun from a
## running chapter. The suspended scene owns its own state and is never
## serialized. No chapter bodies, input handlers or GI run on a planet.
const SLOT := "SurfaceVisit"
var chapter_scene: Node
var previous_camera: Camera3D

func depart(game: Node, landing: PackedScene) -> Error:
	var tree := get_tree()
	chapter_scene = game
	previous_camera = tree.root.get_camera_3d()
	tree.current_scene = null
	tree.root.remove_child(game)
	tree.paused = false
	var result := tree.change_scene_to_packed(landing)
	if result != OK:
		_restore()
	return result

func resume_chapter() -> void:
	var tree := get_tree()
	var surface := tree.current_scene
	tree.current_scene = null
	tree.root.remove_child(surface)
	surface.queue_free()
	_restore()
	# Leave the chapter paused until Resume. The returning click or R key
	# cannot be mistaken for a shot or reload.
	var game = tree.current_scene
	game._pause_menu()

func _restore() -> void:
	var tree := get_tree()
	tree.paused = true
	tree.root.add_child(chapter_scene)
	tree.current_scene = chapter_scene
	if is_instance_valid(previous_camera): previous_camera.make_current()
	chapter_scene.take_mouse()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	chapter_scene = null
	queue_free()

func _exit_tree() -> void:
	# Quit while exploring a surface. A detached Node is not reference-counted.
	if is_instance_valid(chapter_scene) and not chapter_scene.is_inside_tree():
		chapter_scene.free()
