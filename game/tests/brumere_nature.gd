extends "res://tests/brumere_views.gd"
## Outdoor review. All heights at eye level follow the same two terrain triangles
## as the walking surface, including cuts alongside the line.
var args := OS.get_cmdline_user_args()
var failures := 0
var station := Vector2.ZERO

func run() -> void:
	if not RenderingServer.get_rendering_device():
		quit(1)
		return
	var folder := "before" if "baseline" in args else "after"
	for tier in ["low","medium"]:
		if "quality="+tier in args: folder = tier
	if "verify" in args: folder = "verification"
	output_dir = ARCHIVE+"nature/"+folder+"/"
	if "coast_review" in args: output_dir="res://../qa/evidence/maps/coast/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.near = .041
	root.add_child(lens)
	if "coast_review" in args:
		await _shore_views()
		quit(1 if failures else 0)
		return
	await site(7)
	if "verify" in args: check_highlands()
	var route: PackedVector2Array = world.atlas.routes[3]
	var forward := (route[(route.size()>>1)+1]-station).normalized()
	var side := Vector2(-forward.y,forward.x)
	await look("cutting",side*5.,1.64,forward+side*.19,-.11)
	await look("verge",side*6.3,1.36,forward+side*.48,-.49)
	await look("needle",side*24.+forward*4.,1.59,side+forward*.62,.06)
	await look("wood",side*51.+forward*19.,1.62,forward-side*.25,-.12)
	await look("floor",side*51.+forward*19.,.83,forward-side*.25,-.8)
	await look("ridge",side*66.,37.,side,-.21)
	await look("basin",-side*90.,53.,-side,-.19)
	await look("summit",side*6.,164.,Vector2(1,-1),-.38)
	if "walk" in args: await walk(side,forward)
	if "short" not in args:
		await look("cliff",side*111.+forward*13.,21.,side,.112)
		await look("pass",side*69.-forward*66.,3.1,side-forward*.93,.12)
		await site(6)
		await look("signal",Vector2(-8.,2.),1.65,Vector2(1.,-.07),-.07)
		await look("hedge",Vector2(-13.,15.),1.56,Vector2(-1,.34),-.22)
		await look("copse",Vector2(-29.,64.),1.64,Vector2(.88,.44),-.11)
		await look("bank",Vector2(-26.,64.),.61,Vector2(1.,-.55),-.47)
		await look("heath",Vector2(-67.,38.),3.8,Vector2(-.81,-.7),-.12)
		await inspect("roots",world.ground.outcrops.mesh("roots",0,0),Vector2(1.16,1.67),1.14,-.42)
		await inspect("scree",world.ground.outcrops.mesh("chips",1,0),Vector2(.46,.44),1.2,-1.73)
		await inspect("boulder",world.ground.outcrops.mesh("stone",0,0),Vector2(2.4,2.9),1.53,-.23)
		await inspect("deadwood",world.ground.outcrops.mesh("log",0,0),Vector2(1.3,1.82),1.22,-.48)
		await inspect("pine",world.ground.flora.mesh("pine",0,0),Vector2(3.,9.),1.65,.52)
		await _shore_views()
		await site(5)
		await look("gorge",Vector2(0.,5.),64.,Vector2(.54,-1.),-.49)
		await look("reservoir",Vector2(86.,-72.),7.,Vector2(-.71,-1.),-.12)
		await look("bridge",Vector2(-98.,81.),14.,Vector2(.28,-1.),.18)
	print("BRUMERE NATURE ",failures," failures")
	quit(1 if failures else 0)

func _shore_views() -> void:
	await site(8)
	await look("shore",Vector2(54.,-4.),1.61,Vector2(.87,.4),-.18)
	await look("willows",Vector2(-73.,-49.),1.66,Vector2(-.66,.48),-.03)
	await look("reedbed",Vector2(-52.,29.),1.36,Vector2(-.9,.22),-.24)

# Select actual instances, including their placement and the occluding
# vegetation around them. No props are staged or snapped to the camera.
func inspect(label: String, prototype: Mesh, offset: Vector2, height: float, pitch: float) -> void:
	var best := INF
	var found := Vector2.ZERO
	for key: Vector3i in world.ground.tiles:
		if key.z!=96: continue
		var base := Vector2(key.x,key.y)-station
		if (base+Vector2(48,48)).length()>170.: continue
		for draw in world.ground.tiles[key].get_children():
			if not draw is MultiMeshInstance3D or draw.multimesh.mesh!=prototype: continue
			for i in draw.multimesh.instance_count:
				var t: Transform3D = draw.multimesh.get_instance_transform(i)
				var p := base+Vector2(t.origin.x,t.origin.z)
				var d := p.length()
				if label=="deadwood": d -= 31.*t.basis.x.length()
				if d<best:
					found = p
					best = d
	if is_inf(best):
		push_error("No specimen found for "+label)
		failures += 1
		return
	await look(label,found+offset,height,-offset,pitch)

func site(id: int) -> void:
	await start_fixture(id)
	world.walker.process_mode = Node.PROCESS_MODE_DISABLED
	world.walker.visible = false
	world.overlay.visible = false
	station = world.atlas.stops[id]
	lens.current = true
	lens.fov = 62.

func place(delta: Vector2, height: float, dir: Vector2, pitch: float) -> void:
	var pos := station+delta
	var uv := (pos/4.).posmod(1.)
	var p := (pos/4.).floor()*4.
	var h: float
	var a: float = world.atlas.sample(p+Vector2(4,0)).x
	var b: float = world.atlas.sample(p+Vector2(0,4)).x
	if uv.x+uv.y<=1.:
		h = world.atlas.sample(p).x*(1.-uv.x-uv.y)+uv.x*a+uv.y*b
	else:
		h = world.atlas.sample(p+Vector2(4,4)).x*(uv.x+uv.y-1.)+(1.-uv.y)*a+(1.-uv.x)*b
	var local: Vector2 = pos-world.offset
	lens.position = Vector3(local.x,maxf(0.,h)+height,local.y)
	var d := dir.normalized()
	lens.look_at(lens.position+Vector3(d.x,pitch,d.y))

func look(label: String, delta: Vector2, height: float, dir: Vector2, pitch: float) -> void:
	place(delta,height,dir,pitch)
	await grab(label)
	print("Eye ",station+delta," h ",lens.position.y," sight ",dir," pitch ",pitch)

func walk(side: Vector2, forward: Vector2) -> void:
	for i in 28:
		place(side*6.5,1.62,forward+.27*side,-.11)
		await RenderingServer.frame_post_draw
	var times := PackedFloat64Array()
	var prior := Time.get_ticks_usec()
	for i in 360:
		var s := i/359.
		place(side*(6.5+sin(s*PI)*1.5)+forward*17.*s,1.62,forward+(.27+s*.44)*side,-.11)
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now-prior)*.001)
		prior = now
	times.sort()
	print("Verge frame ms median ",times[180]," p95 ",times[342]," peak ",times[-1])
	if root.get_camera_3d()!=lens: failures += 1

# The rail index is deliberately bounded. A threshold beyond that bound
# can silently turn the entire relief pass off while leaving routes valid.
func check_highlands() -> void:
	var altered := 0
	var protected := 0
	var survey: Atlas = world.atlas
	for j in range(-32,33):
		for i in range(-32,33):
			var p := station+Vector2(i,j)*24.
			var point := survey.sample(p)
			if point.y>=184. and absf(point.x-survey.relief(p,0.))>2.: altered += 1
			if point.y<2.:
				protected += 1
				if point.x>survey.grade(p.y)+.01:
					failures += 1
					push_error("Track intrusion "+str(p))
	if altered<12 or protected==0:
		failures += 1
		push_error("Expected distinct highland and rail samples")
	print("Highland samples altered ",altered," protected ",protected)
