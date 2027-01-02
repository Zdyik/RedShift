extends SceneTree
## --headless -s res://tests/jing_rider_sword.gd
const Effects = preload("res://worlds/jing/mounts_fx.gd")
var failures := 0

func _check(ok: bool, what: String) -> void:
	if ok: return
	failures += 1
	push_error(what)

func _init() -> void:
	var fx := Effects.new()
	var sfx := Sfx.new()
	fx.setup(sfx)
	var mesh := fx._sword.mesh
	_check(mesh.get_surface_count() == 1, "Sword must be one surface")
	var data := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var degenerate := 0
	var inverted := 0
	var guard_coverage := PackedInt32Array([0,0,0,0,0,0])
	# Three vertical sightlines through each wing. They should intersect
	# bronze, the open slot, then bronze again on both sides of the blade.
	for i in range(0,idx.size(),3):
		var a := idx[i]
		var b := idx[i+1]
		var c := idx[i+2]
		var n := (points[c]-points[a]).cross(points[b]-points[a])
		if not n.is_finite() or n.length_squared() < 1.e-17:
			degenerate += 1
		elif n.dot(normals[a]+normals[b]+normals[c]) <= 0.:
			inverted += 1
		if maxf(absf(points[a].x),maxf(absf(points[b].x),absf(points[c].x))) < .345:
			continue
		for j in 6:
			var p := Vector3(-.345 if j < 3 else .345,0.,.878+.072*(j%3))
			if Geometry3D.segment_intersects_triangle(p+Vector3.UP,p+Vector3.DOWN,
					points[a],points[b],points[c]) != null:
				guard_coverage[j] += 1
	for j in 6:
		_check((guard_coverage[j] == 0) == (j%3 == 1), "Blocked or missing guard casting")
	_check(degenerate == 0, "Invalid triangles %d" % degenerate)
	_check(inverted == 0, "Inside-out triangles %d" % inverted)
	_check(points.has(Vector3(0,0,-2.49)), "Missing point")
	_check(mesh.get_aabb().size.z < 4.6 and mesh.get_aabb().size.x < 1.3,"Mount bounds")
	fx.flight(Transform3D.IDENTITY,0.,0.,.016)
	_check(fx._sword.visible and not fx._drift.visible, "No wake at rest")
	for fps: int in [30,60,120,240]:
		fx.reset()
		for i in fps:
			var frame := Transform3D(Basis(Vector3.UP,.01*i),Vector3.FORWARD*22.*i/fps)
			fx.flight(frame,22.,float(i)/fps,1./fps)
		_check(fx._drift.visible and fx._ribbon.get_surface_count()==2, "Missing twin wakes")
		var span := fx._trail[0].origin.distance_to(fx._trail[-1].origin)
		_check(span > 5.7 and span < 7., "Wake span at %d fps was %f" % [fps,span])
		var rebase := Transform3D(Basis.IDENTITY,Vector3(512.,0.,-22.))
		fx.flight(rebase,22.,1.,1./fps)
		_check(fx._trail[-1].origin.distance_to(rebase.origin)<7.5, "Broken wake on rebase")
		fx.flight(Transform3D.IDENTITY,22.,1.02,.02)
		_check(not fx._drift.visible, "Wake across teleport")
	fx.reset()
	_check(not fx._sword.visible and not fx._drift.visible and fx._trail.is_empty(), "Reset failed")
	print("Rider jian: %d triangles, %d check failures." % [idx.size()/3,failures])
	fx.free()
	sfx.free()
	quit(int(failures>0))
