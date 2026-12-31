extends SceneTree
## Exercise the same polygons and kinematics as the rendered drives.
const Drive = preload("res://worlds/brumere/mill_drive.gd")
const Casting = preload("res://worlds/brumere/mill_casting.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	if failures<=8: printerr(message)

func _initialize() -> void:
	for fine in [true,false]:
		for i in 2:
			var pair: Vector2i = Drive.TABLE[i]
			test_pitch(pair,fine)
			for n: int in [pair.x,pair.y]:
				test_mesh(n,fine,i==1)
			for s: float in [-1.,1.]:
				var line: float = (Drive.OFFSETS[i]*Vector2(s,1.)).angle()
				for k in 360:
					var a := TAU*k/360.
					var b := Drive.follower_phase(pair,line,a)
					var sum := (line-a)*pair.x+(line+PI-b)*pair.y
					check(absf(wrapf(sum,0.,TAU)-PI)<.00001,"phase")
					var db := Drive.follower_phase(pair,line,a+.01)-b
					check(absf(.01*pair.x+db*pair.y)<.000001,"ratio")
		test_mesh(0,fine,false)
	for k in 720:
		var p := Drive.pin(TAU*k/720.)
		var foot := p+Vector3.DOWN.rotated(Vector3.BACK,asin(-p.x/Drive.LINK))*Drive.LINK
		check(absf(foot.x)<.00001 and absf(foot.y-Drive.joint_y(p))<.00001,"conrod")
		check(foot.y-.204 > -4.54 and foot.y+.204 < -1.78,"guide end")
	test_rebuild()
	print("DRIVES 2 trains x 2 tiers, 720 crank steps, failures ",failures)
	quit(int(failures>0))

# Restrict the segments to those which could enter the other addendum
# circle. Unit length here is the module, independent of screen resolution.
func window(profile: PackedVector2Array, r: float, a: float, mirror: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var side := -1. if mirror else 1.
	var u := profile[-1].rotated(a)*r-Vector2.RIGHT*r*side
	for p in profile:
		var v := p.rotated(a)*r-Vector2.RIGHT*r*side
		if maxf(u.x*side,v.x*side)>-1.1:
			out.append(u)
			out.append(v)
		u = v
	return out

func test_pitch(pair: Vector2i, fine: bool) -> void:
	var large := Casting.outline(pair.x,fine)
	var small := Casting.outline(pair.y,fine)
	var lo := INF
	var hi := 0.
	var clashes := 0
	# Rotational symmetry repeats the contact after exactly one pitch.
	for k in 64:
		var a := TAU*k/(64.*pair.x)
		var lhs := window(large,pair.x*.5,a,false)
		var rhs := window(small,pair.y*.5,Drive.follower_phase(pair,0.,a),true)
		var gap := INF
		for i in range(0,lhs.size(),2):
			var u := lhs[i]
			var v := lhs[i+1]
			for j in range(0,rhs.size(),2):
				var x := rhs[j]
				var y := rhs[j+1]
				if minf(u.y,v.y)>maxf(x.y,y.y)+.2 or minf(x.y,y.y)>maxf(u.y,v.y)+.2: continue
				if Geometry2D.segment_intersects_segment(u,v,x,y)!=null: clashes += 1
				gap = minf(gap,u.distance_to(Geometry2D.get_closest_point_to_segment(u,x,y)))
				gap = minf(gap,x.distance_to(Geometry2D.get_closest_point_to_segment(x,u,v)))
		lo = minf(lo,gap)
		hi = maxf(hi,gap)
	print("mesh ",pair," near ",fine," crossings ",clashes," spacing/module ",lo," .. ",hi)
	check(clashes==0 and lo>.001 and hi<.11,"tooth clearance")

func test_mesh(n: int, fine: bool, heavy: bool) -> void:
	var c := Casting.new()
	var mesh := c.wheel(n,fine,heavy)
	check(mesh.get_surface_count()==1,"draw surfaces")
	var bad := 0
	for i in range(0,c.indices.size(),3):
		var a := c.indices[i]
		var b := c.indices[i+1]
		var d := c.indices[i+2]
		var normal := (c.vertices[b]-c.vertices[a]).cross(c.vertices[d]-c.vertices[a])
		if not normal.is_finite() or normal.dot(c.normals[a])>=0.: bad += 1
	check(bad==0,"bad triangles %d for n=%d fine=%s"%[bad,n,fine])

func test_rebuild() -> void:
	var palette := Drive.Batch.make_palette()
	var center := Vector3(0,11.96,24.07)
	var near := Drive.Batch.new(palette)
	var original := Drive.new()
	original.train(near,center,0)
	var piston := Drive.new()
	piston.engine(near,Vector3(16,25.4,-16.77),0,1.)
	for tick in 720:
		palette.timetable_seconds = TAU*tick/(720.*piston.speed)
		piston._process(0.)
		var foot := piston.rod.transform*(Vector3.DOWN*Drive.LINK)
		check(foot.distance_to(piston.slide.position+Vector3.BACK*.331)<.00001,"misaligned slide")
	var far := Drive.Batch.new(palette)
	far.shift = Vector3(1024,0,-2048)
	palette.timetable_seconds = 86613.672
	original._process(0.)
	var rebuilt := Drive.new()
	rebuilt.train(far,center,2)
	check(rebuilt.position==center+far.shift,"sector offset")
	check(original.wheel.basis.is_equal_approx(rebuilt.wheel.basis),"primary rebuilt out of phase")
	for i in 2:
		check(original.followers[i].basis.is_equal_approx(rebuilt.followers[i].basis),"follower rebuilt out of phase")
	near.root.free()
	far.root.free()
