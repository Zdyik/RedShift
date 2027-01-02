extends SceneTree
## godot --headless --path game --fixed-fps 60 -s res://tests/jing_orders.gd [-- photo]
## The same controls, summit roots, collision and streaming as the live world.
const Atlas = preload("res://worlds/jing/atlas.gd")
const Peaks = preload("res://worlds/jing/peak_sites.gd")
const SHORTCUTS := [KEY_U, KEY_I, KEY_O]
const U := Vector3.UP
const X := Vector3.RIGHT
const TOP := Vector3(0,0,39.4)
const FOOT := Vector3(0,-15,98.6)
var world
var errors := 0
var samples := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(ok: bool, why: String) -> void:
	if ok: return
	errors+=1
	if errors<=12: printerr("FAIL ",why)

func _key(code: Key) -> void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func _click(p: Vector2, button:=MOUSE_BUTTON_LEFT) -> void:
	var e:=InputEventMouseButton.new()
	e.position=p
	e.button_index=button
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func _navigation() -> void:
	var player:PlayerTP=world.walker
	var origin:Vector2=world.at()
	var overlay=world.overlay
	for i in SHORTCUTS.size():
		var dest:=Peaks.mark(world.atlas,i)
		_key(KEY_M)
		await process_frame
		_expect(overlay.show_map,"map hidden")
		_key(SHORTCUTS[i])
		_expect(overlay.marker==dest and overlay.marker_name==Peaks.NAMES[i],"keyboard marker %d"%i)
		_expect(not overlay.show_map,"map remained open")
		_key(SHORTCUTS[i])
		_expect(not overlay.marker.is_finite(),"marker did not clear %d"%i)
		_key(KEY_M)
		await process_frame
		_expect(overlay._peak_slots.size()==3,"sidebar gates")
		if overlay._peak_slots.size()==3:
			_click(overlay._peak_slots[i].get_center())
			_expect(not overlay.show_map and overlay.marker==dest,"sidebar selection %d"%i)
			_key(KEY_M)
			await process_frame
			_click(overlay._project(dest),MOUSE_BUTTON_WHEEL_UP)
			_expect(overlay.zoom==2.,"map zoom")
			_click(overlay._project(dest))
			_expect(not overlay.marker.is_finite() and not overlay.show_map,"gate click %d"%i)
			_key(KEY_M)
			_click(overlay._project(dest),MOUSE_BUTTON_WHEEL_DOWN)
		if overlay.show_map: _key(KEY_M)
		_expect(world.walker==player and world.at().distance_to(origin)<.01 and
			not world.arriving and not overlay.loading,"waypoint teleported or loaded %d"%i)

func _settle() -> void:
	world._advance(15000000)
	for j in 42: await physics_frame
	_expect(not world.arriving and not world.overlay.loading,"arrival timeout")
	_expect(world.walker.is_on_floor(),"no floor at %s"%world.at())

func _ray(a: Vector3,b: Vector3) -> Dictionary:
	samples+=1
	var query:=PhysicsRayQueryParameters3D.create(a,b,1,[world.walker.get_rid()])
	return world.get_world_3d().direct_space_state.intersect_ray(query)

func _walkway(peak: Node3D) -> void:
	var ground:=peak.get_node("Landings")
	for point:Vector3 in [Peaks.FORECOURT,Vector3(0,-15,111),Vector3(0,-15,99),
			Vector3(0,0,39),Vector3(0,0,26),Vector3(0,0,17)]:
		var p:=peak.to_global(point)
		var hit:=_ray(p+U,p-U)
		_expect(hit and hit.collider==ground and absf(hit.position.y-p.y)<.025,"courtyard at %s"%point)
	# The collision ramp follows the centreline of the 84 stone or timber
	# treads. At each end a fraction of a step overlaps the level terrace.
	for j in 84:
		var at:=TOP.lerp(FOOT,(j+.5)/84.)
		for x:float in [-2.,0.,2.]:
			var p:=peak.to_global(at+X*x)
			var hit:=_ray(p+U,p-U)
			_expect(hit and hit.collider==ground and absf(hit.position.y-p.y)<.18 and
				hit.normal.y>.94,"stair %d at %.1f in %s"%[j,x,peak.name])
		if j in [13,43,72]:
			var from:=peak.to_global(at+U*.64)
			for sign_x:float in [-1.,1.]:
				var rail:=_ray(from,from+X*sign_x*4.)
				_expect(rail and rail.collider==ground and absf(rail.position.x-from.x)>2.7,"rail %d"%j)

func _cross(peak: Node3D) -> void:
	var local:=peak.to_local(world.walker.global_position)
	Input.action_press("f")
	Input.action_press("sprint")
	for j in 17*Engine.physics_ticks_per_second:
		await physics_frame
		local=peak.to_local(world.walker.global_position)
		if local.z<24. or local.y< -17.: break
	Input.action_release("f")
	Input.action_release("sprint")
	for j in 12: await physics_frame
	local=peak.to_local(world.walker.global_position)
	_expect(local.z<25. and absf(local.x)<2.8 and absf(local.y)<.1 and
		world.walker.is_on_floor(),"cannot reach upper court %s at %s"%[peak.name,local])
	print(peak.name," upper court ",local)

func _exercise(i: int) -> void:
	var city:Vector2i=Atlas.CITIES[i]
	var anchor:Dictionary=world.atlas.sites[city]
	var base:float=world.atlas.site_y(anchor)
	var throne:Vector3=Peaks.THRONES[i]
	var aim:=Peaks.mark(world.atlas,i)
	var source:Vector2=world.offset
	var old:WeakRef=weakref(world.orders.active.values()[0]) if world.orders.active.size() else null
	world.visit(city,false,false,11+i)
	await _settle()
	_expect(source!=world.offset,"view retained old origin %d"%i)
	if i>0 and old: _expect(not old.get_ref(),"old site still live at %d"%i)
	_expect(world.orders.active.size()==1 and world.orders.active.has(i),"active order %d"%i)
	if not world.orders.active.has(i): return
	var peak:Node3D=world.orders.active[i]
	var diff:Vector2=anchor.pos-world.offset
	var expected:=throne+Vector3(diff.x,base,diff.y)
	_expect(peak.global_position.distance_to(expected)<.003,"summit origin %d"%i)
	_expect(world.at().distance_to(aim)<.02 and absf(world.walker.position.y-expected.y+15.)<.08,"arrival %d"%i)
	_expect(world._landmark()==Peaks.NAMES[i],"summit title %d"%i)
	_walkway(peak)
	# Rebase a single live complex by one grid interval while preserving
	# the player's atlas position. Its physics must follow its visual root.
	source=world.offset
	var shift:=Vector2(512. if world.walker.position.x>=0 else -512.,0.)
	world._rebase(source+shift)
	world.walker.shift_origin(Vector3(-shift.x,0.,0.))
	for j in 4: await physics_frame
	_expect(world.orders.active.get(i)==peak and world.offset==source+shift,"site replaced on rebase")
	_expect(world.at().distance_to(aim)<.02 and peak.global_position.distance_to(expected-X*shift.x)<.003,
		"rebase drift %d"%i)
	_walkway(peak)
	_key(KEY_N)
	_expect(peak.get_node("Lanterns").get_child_count()>0 and peak.get_node("Lanterns").get_child(0).visible,"dusk light")
	for j in 3: _key(KEY_N)
	_expect(not peak.get_node("Lanterns").get_child(0).visible,"noon light")
	await _cross(peak)

func _run() -> void:
	world=preload("res://worlds/jing/jinglan.tscn").instantiate()
	world.photo="photo" in OS.get_cmdline_user_args()
	world.headless=true
	root.add_child(world)
	await _settle()
	await _navigation()
	for i in 3: await _exercise(i)
	world.visit(Vector2i(5,-5))
	await _settle()
	_expect(world.orders.active.is_empty() and world.orders.get_child_count()==0,"unloaded peaks")
	print("JING ORDERS photo=",world.photo," rays=",samples," failures=",errors)
	quit(int(errors!=0))
