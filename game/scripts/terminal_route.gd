extends RefCounted
## The HUD owns the active destination, including any pin from the directory.
## This keeps the terminal and the floor lights on the same leg of the journey.
const Levels = preload("res://scripts/relay_levels.gd")
# Walkable centreline in Kestrel coordinates. Detour round the seat and use
# the starboard stair, then clear the berth before crossing to the commander.
const AISLE = [
	Vector3(0,3.70,-33), Vector3(0,3.70,-31), Vector3(1.15,3.70,-29.8),
	Vector3(1.15,3.70,-26.9), Vector3(0,3.70,-25.95), Vector3(0,3.70,16.68),
	Vector3(3.8,3.70,16.68), Vector3(3.8,-.30,22.15), Vector3(3.8,-.30,22.64),
	Vector3(2,-.55,22.64), Vector3(0,-.55,22.64), Vector3(0,-6.70,35.45),
	Vector3(0,-6.70,58), Vector3(-22,-6.70,58)
]
var tracked := false
var trail: MeshInstance3D
var cooldown := 0.0

func _nearest(p: Vector3) -> float:
	var best := INF
	var found := 0.0
	for i in AISLE.size()-1:
		var a: Vector3 = AISLE[i]
		var b: Vector3 = AISLE[i+1]
		var q := Geometry3D.get_closest_point_to_segment(p,a,b)
		if q.distance_squared_to(p) < best:
			best = q.distance_squared_to(p)
			found = i + a.distance_to(q) / a.distance_to(b)
	return found

func _point(t: float) -> Vector3:
	var i := mini(floori(t),AISLE.size()-2)
	return AISLE[i].lerp(AISLE[i+1],t-i)

func _aisle(from: Vector3, to: Vector3, archive: bool) -> PackedVector3Array:
	var a := _nearest(from)
	var b := _nearest(to)
	var points := PackedVector3Array([from])
	if not archive or from.x > -1.3:
		if from.distance_to(_point(a)) > .52: points.append(_point(a))
		var dir := 1 if a < b else -1
		var i := floori(a)+1 if dir > 0 else ceili(a)-1
		while i*dir < b*dir:
			points.append(AISLE[i])
			i += dir
		points.append(_point(b))
	if archive and to.x < -.8:
		points.append(Vector3(-1.30,3.70,-18.92))
		if to.x < -2.: points.append(Vector3(-2.55,3.70,-18.5))
	return points

func snapshot(bag) -> Dictionary:
	var hud = bag.game.hud
	var index: int = hud.active_index()
	var here: Vector3 = bag.p.global_position
	var v: Vector3 = bag.vessel.to_local(here)
	var ex = bag.sh.explore
	var pin: bool = ex != null and is_same(hud.marker, ex.pin) and not ex.target.is_empty()
	var valid: bool = hud.marker is Dictionary and hud.marker.has("pos")
	var dst: Vector3 = hud.marker.pos if valid else here
	var goal: Vector3 = bag.vessel.to_local(dst)
	var title := Loc.t(hud.obj_title)
	var action: String = hud._obj_text(index) if index >= 0 else "No active objective"
	var label: String = hud.marker.get("label","") if valid else ""
	var archive: bool = bag.ch.outbound != null
	var at_ship_height := v.y> -8. and v.y<12.
	var onboard := at_ship_height and absf(v.x)<8. and v.z<36.5 and v.z> -39.
	var bay := onboard or (at_ship_height and v.z<63. and v.z>=34. and absf(v.x)<27.)
	var place := "Flight deck" if v.z < -24. else ("Main deck" if v.z < 16. else "Cargo hold")
	if v.z >= 22.: place = "Cargo ramp" if v.z < 36. else "Hangar"
	var address := "Kestrel" if archive else "Bay 03"
	var floor_pos: Vector3 = bag.station.to_local(here)
	var level: int = ex.floor_id(floor_pos) if ex != null else Levels.nearest(floor_pos.y)
	var path := PackedVector3Array()
	if pin:
		title = "Station directory"
		action = ex.target.title
	elif valid and bay:
		if label == Loc.t("c1_ramp"):
			action = "Exit via the cargo ramp"
			path = _aisle(v,goal,false)
		elif label == Loc.t("c1_helm") or label == Loc.t("spk_hale"):
			path = _aisle(v,goal,false)
		elif archive and label == "Archives":
			path = _aisle(v,goal,true)
	if not bay:
		place = Levels.TITLES[level].capitalize()
		address = Levels.label(level)
	var ship := not path.is_empty() or (onboard and not valid)
	if valid and path.is_empty(): path = PackedVector3Array([v,goal])
	return {"valid":valid, "title":title, "action":action, "address":address, "place":place,
		"label":label, "path":path, "pos":v, "goal":goal, "distance":here.distance_to(dst),
		"ship":ship,"exit_ship":not ship and onboard and not archive,
		"show_deck":ship and onboard and label!=Loc.t("spk_hale"),
		"level":level, "floor_pos":floor_pos, "floor_dst":bag.station.to_local(dst)}

func hide() -> void:
	if is_instance_valid(trail): trail.hide()
	cooldown = 0.

func tick(bag, free: bool, dt: float) -> void:
	if not free or not bag.game.hud.marker:
		hide()
		return
	cooldown -= dt
	if cooldown > 0.: return
	cooldown = .1
	var plan := snapshot(bag)
	if not plan.valid or plan.distance < 1.75:
		hide()
		return
	var points: PackedVector3Array = plan.path
	if plan.exit_ship:
		# A station bearing can point aft through the sealed hull. Keep the
		# ground lights on the only walkable exit until we reach the apron.
		_draw_path(bag,_aisle(plan.pos,bag.vessel.spawn_ramp,false),Vector3.UP)
	elif not plan.ship:
		# Only show a short bearing on station decks. The directory, lifts
		# and local gravity define the next waypoint, not a straight walkway.
		var axis: Vector3 = bag.vessel.global_basis.inverse() * bag.p.global_basis.y
		var d := (points[1]-points[0]).slide(axis).limit_length(2.55)
		points[1] = points[0]+d
		_draw_path(bag,points,axis)
	else:
		_draw_path(bag,points,Vector3.UP)

# The model's nominal deck and the actual collision floor can differ by
# several centimetres. Sample just the visible portion along local gravity.
func _surface(bag, p: Vector3, up: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(bag.vessel.to_global(p+up*.61),
		bag.vessel.to_global(p-up*.59),1,[bag.p.get_rid()])
	var hit: Dictionary = bag.p.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and hit.normal.dot(bag.p.global_basis.y)>.58:
		return bag.vessel.to_local(hit.position)+up*.067
	return p+up*.087

func _draw_path(bag, points: PackedVector3Array, up: Vector3) -> void:
	if not is_instance_valid(trail):
		trail = MeshInstance3D.new()
		trail.name = "TerminalGuidance"
		trail.mesh = ImmediateMesh.new()
		trail.material_override = Mats.sm("terminal_trail")
		trail.layers = 5
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bag.vessel.add_child(trail)
	var mesh: ImmediateMesh = trail.mesh
	mesh.clear_surfaces()
	var floor_points := PackedVector3Array([_surface(bag,points[0],up)])
	var remaining := 13.
	for i in points.size()-1:
		var a := points[i]
		var b := a.move_toward(points[i+1],remaining)
		var count := ceili(a.distance_to(b)/1.22)
		for j in count:
			floor_points.append(_surface(bag,a.lerp(b,float(j+1)/count),up))
		remaining -= a.distance_to(b)
		if remaining < .01: break
	var travelled := 0.
	for i in floor_points.size()-1:
		var a := floor_points[i]
		var b := floor_points[i+1]
		var side := (b-a).cross(up).normalized()*.15
		if side.is_zero_approx() or a.distance_to(b)<.025: continue
		if travelled == 0.: mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		var end := travelled+a.distance_to(b)
		for uv in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
			mesh.surface_set_uv(Vector2(uv.x,lerpf(travelled,end,uv.y)))
			mesh.surface_add_vertex(a.lerp(b,uv.y)+side*(uv.x*2.-1.))
		travelled = end
		if travelled >= 12.99: break
	trail.visible = travelled > 0.
	if trail.visible: mesh.surface_end()
