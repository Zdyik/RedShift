extends Node3D
## Only for static decoration with a finite visibility range. Keep exactly the
## same MultiMesh partitions, instance order, materials, LOD and fade settings
## as Forge.many. Physics, animated nodes and room proxies stay resident.
const Forge = preload("res://scripts/relay_forge.gd")
const STEP := 24.0
const TILE := 128.0

class Page:
	var bounds: AABB
	var batches: Array = []
	var node: Node3D
	var built := 0

# Share one upload allowance across all visible grids during a closed
# lift ride. Ordinary cameras still complete their exact set immediately.
static var _frame := -1
static var _remaining := 0
var _pages := {}
var _last_eye := Vector3.INF

static func many(parent: Node3D, title: String, mesh: Mesh, material: Material, spots: Array,
		custom: Array, distance: float, shadows := false, margin := 0., cell := 0., group: StringName = &"") -> void:
	if spots.is_empty(): return
	assert(distance > 0.)
	var grid := parent.get_node_or_null("StreetDetailGrid")
	if not grid:
		grid = new()
		grid.name = "StreetDetailGrid"
		# Sample the final camera, including lift, vehicle and player movement.
		grid.process_priority = 100
		parent.add_child(grid)
	var blocks := Forge.partition(spots, distance, cell)
	var build := Forge.batch.bind(title, mesh, material, spots, custom, distance, shadows, margin, blocks.size()==1,group)
	var box := mesh.get_aabb()
	for key in blocks:
		var indices: Array = blocks[key]
		var bounds: AABB = spots[indices[0]] * box
		for i in range(1, indices.size()):
			bounds = bounds.merge(spots[indices[i]] * box)
		grid._register(bounds.get_center(), distance, build, key, indices)

func _register(center: Vector3, distance: float, build: Callable, key: Vector3i, indices: Array):
	# Short-range grass has many more cells than a city block.
	var span := TILE * .25 if distance <= 64. else TILE
	var tile := Vector3i(floori(center.x/span), ceili(distance/64.), floori(center.z/span))
	# Godot measures from the aggregate AABB centre. Include the complete
	# visibility margin plus one movement step in every direction.
	var box := AABB(center, Vector3.ZERO).grow(distance * 1.08 + STEP + 1.)
	var page: Page = _pages.get(tile)
	if not page:
		page = Page.new()
		page.bounds = box
		_pages[tile] = page
	else:
		page.bounds = page.bounds.merge(box)
	page.batches.append([build, key, indices])
	# Deferred billboard batches can arrive after the first camera sample.
	if page.node and page.built == page.batches.size()-1:
		build.call(page.node, key, indices)
		page.built += 1
	else:
		_last_eye = Vector3.INF

func _process(_delta: float):
	if not is_visible_in_tree(): return
	var camera := get_viewport().get_camera_3d()
	if not camera: return
	var hidden := camera.has_meta(&"lift_arrival")
	var eye := to_local(camera.get_meta(&"lift_arrival",camera.global_position))
	if eye.distance_squared_to(_last_eye) < STEP * STEP: return
	if hidden:
		if _frame != Engine.get_process_frames():
			_frame = Engine.get_process_frames()
			_remaining = 1500
		if _remaining <= 0: return
	var started := Time.get_ticks_usec()
	for page: Page in _pages.values():
		if page.node:
			# Retain the previous strip across short reversals.
			if not page.bounds.grow(TILE * .5).has_point(eye):
				page.node.free()
				page.node = null
				page.built = 0
			elif page.built == page.batches.size():
				continue
		elif page.bounds.has_point(eye):
			page.node = Node3D.new()
			add_child(page.node)
		else:
			continue
		while page.node and page.built < page.batches.size():
			var item: Array = page.batches[page.built]
			item[0].call(page.node, item[1], item[2])
			page.built += 1
			if hidden and Time.get_ticks_usec()-started >= _remaining: break
		if hidden and Time.get_ticks_usec()-started >= _remaining:
			_remaining = 0
			_last_eye = Vector3.INF
			return
	if hidden: _remaining -= Time.get_ticks_usec()-started
	_last_eye = eye
