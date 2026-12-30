extends SceneTree
## Run with godot --headless --path game --script res://tests/kestrel_frame.gd
## Use the same imported geometry and actuator clock as Chapter 1.
const Arc = preload("res://scripts/kestrel_arc.gd")
var ship := Vessel.new()
var failures := PackedStringArray()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok and not failures.has(why): failures.append(why)

# Empty volumes in the ship's frame, including the underside of the
# sloping boarding ramp. Check faces as well as vertices: the largest
# offending polygon on a closed liner can span the entire passage.
const ROOMS := {
	"foredeck": AABB(Vector3(-4.98,3.69,-40.55),Vector3(9.96,4.25,5.55)),
	"helm": AABB(Vector3(-6.10,3.69,-35.),Vector3(12.2,4.43,5.)),
	"bridge": AABB(Vector3(-7.51,3.69,-30.),Vector3(15.02,4.48,4.99)),
	"crew": AABB(Vector3(-5.32,3.5,-25.02),Vector3(10.64,3.94,41.3)),
	"engineering": AABB(Vector3(-5.64,-.3,-.1),Vector3(11.28,4.1,16.32)),
	"stairs": AABB(Vector3(-5.24,-.3,16.13),Vector3(10.48,7.75,6.42)),
	"hold": AABB(Vector3(-5.24,-.29,22.54),Vector3(10.48,7.74,9.75)),
	"hatch": AABB(Vector3(-3.22,-4.9,21.98),Vector3(6.44,6.31,10.12)),
	"ramp": AABB(Vector3(-2.67,-6.6,32.1),Vector3(5.34,5.68,6.))
}

func separated(a: Vector3,b: Vector3,c: Vector3,half: Vector3,axis: Vector3) -> bool:
	var extent := half.dot(axis.abs())
	var x := a.dot(axis)
	var y := b.dot(axis)
	var z := c.dot(axis)
	return minf(x,minf(y,z))>extent or maxf(x,maxf(y,z)) < -extent

func crosses(a: Vector3,b: Vector3,c: Vector3,box: AABB) -> bool:
	var mid := box.get_center()
	var half := box.size*.5
	a -= mid
	b -= mid
	c -= mid
	if separated(a,b,c,half,(b-a).cross(c-a)): return false
	for edge: Vector3 in [b-a,c-b,a-c]:
		for axis: Vector3 in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
			if separated(a,b,c,half,edge.cross(axis)): return false
	return true

func clear_of_rooms(part: MeshInstance3D, moving := false) -> void:
	var pose := part.global_transform
	var bounds := pose*part.mesh.get_aabb()
	for key in ROOMS:
		var box: AABB = ROOMS[key]
		if not bounds.intersects(box): continue
		if moving:
			check(false,String(part.name)+" too close to "+key)
			continue
		for i in part.mesh.get_surface_count():
			var surface := part.mesh.surface_get_arrays(i)
			var points: PackedVector3Array = pose * (surface[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var ix: PackedInt32Array = surface[Mesh.ARRAY_INDEX]
			for j in range(0,ix.size(),3):
				var a := points[ix[j]]
				var b := points[ix[j+1]]
				var c := points[ix[j+2]]
				if not AABB(a,Vector3.ZERO).expand(b).expand(c).intersects(box): continue
				if crosses(a,b,c,box):
					check(false,String(part.name)+" in "+key)
					return

func verify_pose(wing: Arc, travel: float, legs: float) -> void:
	wing.pose(travel,legs)
	check(absf(wing.pod.basis.determinant()-1.)<.0001,"nacelle must remain rigid")
	check(wing.latched==(travel==1.),"lock position")
	for i in 2:
		var d := float(i*2-1)
		var a := wing.barrels[i].transform
		var b := wing.rods[i].transform
		var pin := wing.cradle.position+Arc.ROD_END+Vector3.UP*Arc.ROD_OFFSET*d
		check(a.origin.distance_to(Arc.ROOT+Vector3.UP*Arc.ROD_OFFSET*d)<.001,"barrel anchor")
		check(b.origin.distance_to(pin)<.001,"rod anchor")
		check(a.basis.z.dot((pin-a.origin).normalized())>.9999,"barrel axis")
		check(a.basis.z.dot(b.basis.z)>.9999,"rod axis")
		check(a.origin.distance_to(pin)<wing.barrels[i].mesh.get_aabb().end.z-
				wing.rods[i].mesh.get_aabb().position.z-.15,"telescoping rod disengaged")
		var bell := wing.bells[i]
		var expected := wing.pod.to_global(Arc.ELBOW+Vector3.RIGHT*d*Arc.SPACING)
		check(bell.global_position.distance_to(expected)<.001,"detached bell pivot")
		var axis := bell.global_basis.z
		check(bell.global_basis.determinant()>.999,"mirrored plume")
		if travel<=0.: check(axis.dot(Vector3.BACK)>.9999,"cruise or combat thrust")
		if travel>=Arc.SEATED: check(axis.dot(Vector3.DOWN)>.9999,"vertical thrust")
	var rack := wing.elevator.position - Arc.RACK_BASE
	check(rack.length() <= Arc.RACK_RISE+.001 and rack.y>=0.,"rack stroke")
	if travel>=0.: check(rack.is_zero_approx(),"deployed rack in cruise or lift")
	if travel<=-1.:
		check(absf(rack.y-Arc.RACK_RISE)<.001,"equipment rack not extended")
		check(wing.hardpoint.global_basis.z.dot(Vector3.BACK)>.9999,"misaligned equipment rail")
	var yoke := wing.yoke.transform
	var link := wing.tongue.transform
	check(yoke.basis.z.dot((link.origin-yoke.origin).normalized())>.9999,"yoke axis")
	check(yoke.origin.distance_to(link.origin)<wing.yoke.get_aabb().end.z-
			wing.tongue.get_aabb().position.z-.25,"open load path")
	for part in [wing.pod,wing.elevator,wing.hardpoint,wing.cradle,wing.yoke,wing.tongue,wing.barrels[0],wing.barrels[1],
			wing.rods[0],wing.rods[1],wing.dogs[0],wing.dogs[1],wing.bells[0],wing.bells[1]]:
		clear_of_rooms(part,true)

func verify_bow() -> void:
	var rig := ship.bow
	var distances := PackedFloat32Array()
	for n in 241:
		var amount := 1.-absf(n-120.)/120.
		rig.apply(amount)
		var slide:Transform3D = rig.pose[0]
		var link:Transform3D = rig.pose[1]
		var outer:Transform3D = rig.pose[2]
		var base := rig.PALM if rig.grapple else rig.SHOULDER
		check((slide*base).distance_to(link*base)<.001,"detached crosshead")
		var joint := rig.UPPER if rig.grapple else rig.ELBOW
		check((link*joint).distance_to(outer*joint)<.001,"free upper arm")
		if rig.grapple: check((link*rig.LOWER).distance_to(rig.pose[3]*rig.LOWER)<.001,"free lower arm")
		for i in rig.pairs.size():
			var pair: Array = rig.pairs[i]
			for part:MeshInstance3D in pair:
				clear_of_rooms(part,true)
				check(absf(absf(part.global_basis.determinant())-1.)<.0001,"distorted forearm")
			var tip:Vector3 = pair[0].mesh.get_aabb().end
			check(pair[1].to_global(tip).distance_to(Basis.FLIP_X*pair[0].to_global(tip))<.001,"asymmetric bow")
		var witness:=Vector3(22.57,15.46,-34.55) if rig.grapple else Vector3(13.26,1.82,-51.)
		distances.append((outer*witness).distance_to(witness))
		if n>120: check(absf(distances[n]-distances[240-n])<.001,"retraction drift")
	check(distances[120]>(35. if rig.grapple else 8.),"short arm stroke")
	print("BOW ",ship.spec.name," fingertip travel ",distances[120])
	ship.set_mode("combat",true)
	check(rig.stroke==1.,"forearm remains stowed")
	ship.port_clearance=true
	ship.set_mode("flight")
	for frame in 180: ship._process(1./60.)
	check(rig.stroke==0.,"arms still open in transit")

func verify_fixed() -> void:
	var hull:=ship.outer_parts[0]
	check(hull.visible and hull.transform.is_equal_approx(Transform3D.IDENTITY),"misaligned fixed hull")
	for p in ship.stock_skin: check(not p.is_visible_in_tree(),"stock skin visible: "+str(p.name))
	for e in ship.engine_nodes: check(not e.is_visible_in_tree(),"exposed stock nozzle")
	ship.set_mode("combat",true)
	check(ship.sweep_goal==0. and ship.sweep_travel==0.,"fixed hull accepted combat")
	var rig:=ship.running_gear
	if not rig:
		check(ship.outer_parts.size()==1,"unexpected accessory")
		return
	for n in 241:
		rig.step(1.,.033)
		for j in rig.parts:
			var pair: Array = rig.parts[j]
			for part in pair:
				check(absf(absf(part.global_basis.determinant())-1.)<.0001,"distorted running gear")
				clear_of_rooms(part,true)
			check(pair[1].transform.is_equal_approx(rig.PORT*pair[0].transform),"asymmetric wheels")
		var end := rig.transforms[5]*Vector3(2.74,0,-rig.LENGTH)
		check(absf(end.y-rig.AXLE.y)<.001 and absf(end.x-16.88)<.001,"crosshead off guide")
		for j in 4:
			var pin := rig.transforms[j]*(Vector3.UP*rig.CRANK)
			check(pin.distance_to(rig.transforms[4]*(Vector3.BACK*10.*j))<.001,"loose crank")
	print("NIGHTBELL 241 crank samples")

func verify_fleet(index: int) -> void:
	ship.port_clearance = false
	ship.set_mode("flight",true)
	ship.fit_ship(index)
	var label := Vessel.Fleet.title(index)
	var error_start := failures.size()
	if ship.fixed_hull: verify_fixed()
	for part in ship.outer_parts:
		clear_of_rooms(part)
	ship.port_clearance = true
	for n in (0 if ship.fixed_hull else 121):
		ship._fold_array(2.8/120.)
		for wing in ship.wings:
			verify_pose(wing,-n/120.,0.)
			verify_pose(wing,n/120.,0.)
			verify_pose(wing,1.,n/120.)
		if ship.aperture:
			var y := ship.aperture.global_position.y
			var normal := ship.aperture.global_basis.z
			var depth := absf(normal.y)
			var bottom := y-16.43*normal.cross(Vector3.UP).length()-3.01*depth
			check(bottom>13.08,"sensor swept into roof")
			check(ship.yoke.to_global(Vessel.Fleet.ARRAY_HINGE).distance_to(Vessel.Fleet.ARRAY_HINGE)<.001,"array detached")
	if ship.aperture: check(ship.array_fold>.999,"portal interlock")
	if ship.bow:
		ship.port_clearance=false
		verify_bow()
	var bounds := AABB()
	for mode in ["flight","docked"]:
		ship.set_mode(mode,true)
		for part in ship.outer_parts:
			for i in part.mesh.get_surface_count():
				var vertices: PackedVector3Array = part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				for vertex in vertices:
					bounds = bounds.expand(part.global_transform*vertex)
		if mode == "flight":
			check(bounds.end.y<Station.TUN_HY-2.2 and bounds.position.y> -Station.TUN_HY+2.2,"portal height")
			check(maxf(absf(bounds.position.x),bounds.end.x)+20.<Station.TUN_HX-2.2,"outbound lane width")
	check(maxf(absf(bounds.position.x),bounds.end.x)<Station.LONG_BERTH.x*.5,"exceeds width")
	check(maxf(absf(bounds.position.z),bounds.end.z)<Station.LONG_BERTH.z*.5,"exceeds length")
	check(bounds.position.y + Vessel.GEAR_HEIGHT > .25,"pod meets deck")
	print(label," added geometry bounds dock and lane ",bounds)
	for i in range(error_start,failures.size()): failures[i] = label+" "+failures[i]

func run() -> void:
	await ship.build(null,false)
	root.add_child(ship)
	ship.set_process(false)
	ship.set_mode("flight",true)
	check(ship.wings.size()==2 and ship.engine_nodes.size()==6,"drive count")
	check(ship.model.find_children("IRIS_*","MeshInstance3D",true,false).size()==36,"iris leaves")
	for i in 6:
		var drive := ship.engine_nodes[i]
		var bell := drive.get_parent()
		var ring: MeshInstance3D = drive.get_meta("race")
		check(bell.find_children("IRIS_*","MeshInstance3D",true,false).size()==6,"unbound iris")
		check(bell.is_ancestor_of(ring) and ring.global_position.distance_to(drive.global_position)<.3,"floating race")
		check(drive.global_basis.z.dot(Vector3.BACK)>.999,"engine orientation")
	for part in ["Backbone","Monocoque","Nozzle0","Nozzle1"]:
		clear_of_rooms(ship.model.find_child(part,true,false))
	for n in 121:
		for wing in ship.wings:
			verify_pose(wing,-n/120.,0.)
			verify_pose(wing,n/120.,0.)
			verify_pose(wing,1.,n/120.)
			verify_pose(wing,1.-n/120.,0.)
	ship.set_mode("landed",true)
	ship.set_engines(false)
	# Measure actual vertices, not the corners of rotated bounding boxes.
	var low := 0.
	var extents := Vector3.ZERO
	var parts: Array = [ship.model.find_child("Monocoque",true,false),ship.model.find_child("Backbone",true,false)]
	for wing in ship.wings:
		parts.append_array([wing.pod,wing.cradle,wing.yoke,wing.tongue,wing.elevator,wing.hardpoint])
		parts.append_array(wing.barrels+wing.rods+wing.dogs)
	for drive in ship.engine_nodes:
		parts.append(drive.get_parent())
		parts.append(drive.get_meta("race"))
	parts.append_array(ship.model.find_children("IRIS_*","MeshInstance3D",true,false))
	for part: MeshInstance3D in parts:
		var transform := part.global_transform
		for i in part.mesh.get_surface_count():
			var vertices: PackedVector3Array = part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for v in vertices:
				var p := transform*v
				low=minf(low,p.y)
				extents=extents.max(p.abs())
	check(extents.x<Station.LONG_BERTH.x*.5 and extents.z<Station.LONG_BERTH.z*.5,"outside long berth")
	ship.touchdown()
	var clearance := 10.
	for i in 240:
		ship._process(1./120.)
		clearance=minf(clearance,Vessel.GEAR_HEIGHT-ship.sink+low)
	check(clearance>.25,"belly hits deck during compression")
	ship.liftoff()
	ship.set_engines(true)
	ship.set_mode("flight",true)
	ship.set_mode("combat")
	for i in 43: ship._process(1./60.)
	var mid := ship.sweep_travel
	ship.set_mode("flight")
	ship._process(1./60.)
	check(ship.sweep_travel>mid and ship.sweep_travel-mid<.011,"reversal jumps")
	ship.set_mode("combat")
	for i in 110: ship._process(1./60.)
	check(ship.sweep_travel == -1. and ship.agility == 1. and not ship.busy(),"combat not locked")
	for drive in ship.engine_nodes:
		check(drive.get_meta("lit") and drive.global_basis.z.dot(Vector3.BACK)>.9999,"combat relight")
	ship.set_mode("hover")
	var neutral := false
	for i in 290:
		ship._process(1./60.)
		if ship.sweep_travel == 0.: neutral = true
		if ship.sweep_travel < 0.: check(ship.ch.vtol==0.,"lift before neutral")
		if ship.sweep_travel > 0.: check(neutral,"skipped neutral")
		check(ship.sweep_travel==1. or ship.stabilization==0.,"power before latch")
	check(ship.stabilization>.98,"no power after latch")
	ship.lift_trim = .86
	ship._process(1./60.)
	var port: float = ship.engine_nodes[2].get_meta("plume").get_shader_parameter("throttle")
	var starboard: float = ship.engine_nodes[4].get_meta("plume").get_shader_parameter("throttle")
	check(starboard>port and absf(port+starboard-.9)<.001,"incorrect thrust balance")
	for i in 6:
		check(bool(ship.engine_nodes[i].get_meta("lit"))==(i>=2),"hover firing order")
	ship.set_mode("flight")
	ship._process(1./60.)
	check(ship.stabilization==0.,"live on release")
	ship.lift_trim = 0.
	for i in 150: ship._process(1./60.)
	for drive in ship.engine_nodes:
		check(drive.get_meta("lit") and drive.global_basis.z.dot(Vector3.BACK)>.9999,"cruise relight")
	ship.roll_jets(.95)
	for wing in ship.wings:
		for jet in wing.jets:
			var vertical := jet.global_basis.z.dot(Vector3.UP)*wing.side
			check(jet.visible==(vertical<-.99),"roll jet direction")
	print("KESTREL 121 travel samples per phase. Clearance=",clearance,
			" closed extent=",extents," remaining width=",Station.LONG_BERTH.x-2.*extents.x)
	for i in range(1,Vessel.Fleet.SHIPS.size()): verify_fleet(i)
	ship.fit_ship(0)
	for p in ship.stock_skin: check(p.visible,"stock part missing after exchange")
	check(ship.outer_parts.is_empty() and not ship.aperture,"previous hull retained")
	for message in failures: push_error(message)
	quit(1 if failures.size() else 0)
