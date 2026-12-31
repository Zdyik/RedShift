extends Node3D
## Finite-range static decoration. Architectural surfaces may specify an
## optical reach in metres per pixel. Ordinary props keep Forge's ranges.
## Physics, animated nodes and room proxies stay resident.
const Forge = preload("res://scripts/relay_forge.gd")
const Horizon = preload("res://scripts/city_horizon.gd")
const STEP := 24.0
const TILE := 128.0

class Page:
	var bounds: AABB
	var batches: Array = []
	var node: Node3D
	var built := 0
	var reach := 0.

# Share one upload allowance across all visible grids during a closed
# lift ride. Ordinary cameras still complete their exact set immediately.
static var _frame := -1
static var _remaining := 0
var _pages := {}
var _last_eye := Vector3.INF
var _feature:=0.
var _minimum:=0.
var _reach:=0.
var _mounted_material:ShaderMaterial

func _extend(batch:GeometryInstance3D,radius:float=-1.):
	if _feature<=0.:return
	if _mounted_material:
		# The GPU retires each attached detail at its own origin. Force
		# Godot's whole-batch cull outside the last affected origin, even
		# on approach when the visibility margin moves the cut inwards.
		if radius>=0.:batch.set_meta(&"mount_radius",radius)
		batch.visibility_range_end=_reach*1.025+batch.get_meta(&"mount_radius")
		batch.visibility_range_end_margin=_reach*.02
	else:
		batch.visibility_range_end=_reach
		batch.visibility_range_end_margin=_reach*.08
	batch.lod_bias=1.

static func many(parent: Node3D, title: String, mesh: Mesh, material: Material, spots: Array,
		custom: Array, distance: float, shadows := false, margin := 0., cell := 0., feature:=0., mounted:=false,
		group: StringName = &"") -> void:
	if spots.is_empty(): return
	assert(distance > 0.)
	var label:="StreetDetailGrid" if feature<=0. else title+"Projection"
	var grid := parent.get_node_or_null(label)
	if not grid:
		grid = new()
		grid.name = label
		grid._feature=feature
		# One material per optical group. An instance uniform on the shared
		# cladding shader would allocate slots for every prop in the station.
		if mounted:
			grid._mounted_material=material.duplicate()
			grid._mounted_material.set_shader_parameter(&"mount_inverse_range",1./distance)
		grid._minimum=distance
		grid._reach=distance
		# Sample the final camera, including lift, vehicle and player movement.
		grid.process_priority = 100
		parent.add_child(grid)
	if mounted:material=grid._mounted_material
	var blocks := Forge.partition(spots, distance, cell)
	var build := Forge.batch.bind(title, mesh, material, spots, custom, distance, shadows, margin, blocks.size()==1,group)
	var box := mesh.get_aabb()
	for key in blocks:
		var indices: Array = blocks[key]
		var bounds: AABB = spots[indices[0]] * box
		for i in range(1, indices.size()):
			bounds = bounds.merge(spots[indices[i]] * box)
		var radius:=0.
		if mounted:
			for i in indices:radius=maxf(radius,bounds.get_center().distance_squared_to(spots[i].origin))
			radius=sqrt(radius)
		grid._register(bounds.get_center(), distance, build, key, indices,radius)

func _register(center: Vector3, distance: float, build: Callable, key: Vector3i, indices: Array,radius:float=0.):
	# Short-range grass has many more cells than a city block.
	var span := TILE * .25 if distance <= 64. else TILE
	var tile := Vector3i(floori(center.x/span), ceili(distance/64.), floori(center.z/span))
	# Godot measures from the aggregate AABB centre. Include the complete
	# visibility margin plus one movement step in every direction.
	var box := AABB(center, Vector3.ZERO).grow(distance * 1.08 + STEP + 1. + radius)
	var page: Page = _pages.get(tile)
	if not page:
		page = Page.new()
		page.bounds = box
		_pages[tile] = page
	else:
		page.bounds = page.bounds.merge(box)
	page.batches.append([build, key, indices,radius])
	# Deferred billboard batches can arrive after the first camera sample.
	if page.node and page.built == page.batches.size()-1:
		_extend(build.call(page.node, key, indices),radius)
		page.built += 1
	else:
		_last_eye = Vector3.INF

func _process(_delta: float):
	if not is_visible_in_tree(): return
	var camera := get_viewport().get_camera_3d()
	if not camera: return
	var hidden := camera.has_meta(&"lift_arrival")
	var eye := to_local(camera.get_meta(&"lift_arrival",camera.global_position))
	if _feature>0.:
		var reach:=clampf(_feature*Horizon.focal(camera),_minimum,maxf(_minimum,minf(camera.far+TILE,2520.)))
		if absf(reach-_reach)>maxf(.5,_reach*(.004 if _mounted_material else .015)):
			_reach=reach
			if _mounted_material:_mounted_material.set_shader_parameter(&"mount_inverse_range",1./reach)
			_last_eye=Vector3.INF
	if eye.distance_squared_to(_last_eye) < STEP * STEP: return
	if hidden:
		if _frame != Engine.get_process_frames():
			_frame = Engine.get_process_frames()
			_remaining = 1500
		if _remaining <= 0: return
	var started := Time.get_ticks_usec()
	var added:=(_reach-_minimum)*1.08
	for page: Page in _pages.values():
		var bounds:=page.bounds.grow(added)
		if page.node:
			# Retain the previous strip across short reversals.
			if not bounds.grow(TILE * .5).has_point(eye):
				page.node.free()
				page.node = null
				page.built = 0
			else:
				# A closed lift can split one resize across several frames.
				if _feature>0. and page.reach!=_reach:
					for batch in page.node.get_children():_extend(batch)
					page.reach=_reach
				if page.built == page.batches.size():continue
		elif bounds.has_point(eye):
			page.node = Node3D.new()
			page.reach=_reach
			add_child(page.node)
		else:
			continue
		while page.node and page.built < page.batches.size():
			var item: Array = page.batches[page.built]
			_extend(item[0].call(page.node, item[1], item[2]),item[3])
			page.built += 1
			if hidden and Time.get_ticks_usec()-started >= _remaining: break
		if hidden and Time.get_ticks_usec()-started >= _remaining:
			_remaining = 0
			_last_eye = Vector3.INF
			return
	if hidden: _remaining -= Time.get_ticks_usec()-started
	_last_eye = eye
