extends SceneTree
## godot --path game --headless --resolution 1600x900 -s res://tests/brumere_horizon.gd
const Districts=preload("res://worlds/brumere/districts.gd")
const Atlas=preload("res://worlds/brumere/atlas.gd")
const Batch=preload("res://worlds/brumere/batch.gd")
const Belfry=preload("res://worlds/brumere/belfry.gd")
const Iron=preload("res://worlds/brumere/rook_iron.gd")
var errors:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
	if not ok:
		printerr("FAIL ",label)
		errors+=1

func count(b:Batch,label:String)->int:
	return b.buffers.get(label,PackedFloat32Array()).size()/20

func ribs()->void:
	var mesh:=Iron.new().distance_rib()
	var source:=mesh.surface_get_arrays(0)
	var v:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=source[Mesh.ARRAY_NORMAL]
	var levels:Array=mesh.get("_surfaces")[0].lods
	check(levels.size()==6,"three reduced index streams")
	var sets:=[source[Mesh.ARRAY_INDEX]]
	for i in range(1,levels.size(),2):
		var bytes:PackedByteArray=levels[i]
		var stream:=PackedInt32Array()
		for j in range(0,bytes.size(),2):stream.append(bytes.decode_u16(j))
		sets.append(stream)
	var expected:=[1920,1152,768,384]
	for stream:PackedInt32Array in sets:
		var minimum:=Vector3.INF
		var maximum:=-Vector3.INF
		var bad:=0
		for i in range(0,stream.size(),3):
			var a:=v[stream[i]]
			var b:=v[stream[i+1]]
			var c:=v[stream[i+2]]
			if (c-a).cross(b-a).dot(n[stream[i]])<=0.:bad+=1
			minimum=minimum.min(a).min(b).min(c)
			maximum=maximum.max(a).max(b).max(c)
		var triangles:int=expected.pop_front()
		check(stream.size()==triangles*3 and bad==0,"rib winding or count")
		check(minimum.x < -8. and maximum.x>8. and maximum.z-minimum.z>.71,"haunches and flange width")
		check((maximum-minimum).is_equal_approx(mesh.get_aabb().size),"preserve spring and apex")
		print("RIB ",triangles," tris, ",bad," inverted, extent ",maximum-minimum)

func run()->void:
	ribs()
	var d:=Districts.new()
	d.atlas=Atlas.new()
	root.add_child(d)
	for level in 4:
		var b:=Batch.new(d.palette)
		b.collision=level==0
		d.line._bridge(b,Vector3(0,46,0),Basis.IDENTITY,16.,46.,level,1316,Vector2(-11456.,0.))
		check(count(b,"rook_bow" if level==0 else "distance_rib")==2,"continuous arch at tier "+str(level))
		check((b.body!=null)==(level==0),"rail physics")
		b.root.free()
		var station:=Batch.new(d.palette)
		d.terminal.b=station
		d.terminal.roof=Color.WHITE
		d.terminal.lod=level
		d.terminal._belfry()
		check(count(station,"tower_roof/tower_slate")==3,"consistent turret profiles")
		check(count(station,"weather_tip")==7 and count(station,"oxeye")==12,"finials and louvres")
		check(count(station,"dial/opal")==4 and count(station,"hours")==4,"clock face retention")
		check(station.details.size()==3,"three gated slates")
		station.root.free()
	d.terminal.b=null
	var cam:=Camera3D.new()
	cam.far=4500.
	root.add_child(cam)
	cam.current=true
	cam.position=Vector3(0,68,85.)
	cam.look_at(Vector3(0,68,-1040))
	cam.fov=65.
	d.plan(Vector2(0,85.))
	var far:=Vector4i(Districts.CITY,0,0,-13)
	var near:=Vector4i(Districts.CITY,0,1,1)
	var bridge:=Vector4i(Districts.RAIL,0,1888,0)
	check(d.wanted.has(bridge),"track beyond two kilometres")
	check(d.wanted[far][0]==3 and d.wanted[near][0]==0,"normal lens")
	d.project(cam)
	var gate:=Batch.new(d.palette)
	Belfry.courses(gate,Vector3(0,63,-222),15.,11.,Color.WHITE)
	var reveal:=gate.details[0].root.get_child(0) as Belfry.SlateGate
	root.add_child(gate.finish())
	reveal._process(0.)
	check(not reveal.group.visible,"wide exposure")
	cam.fov=8.
	d.project(cam)
	reveal._process(0.)
	check(reveal.group.visible,"zoom exposure")
	check(d.wanted[far][0]==1 and d.wanted[near][0]==0,"zoom on fixed walker")
	var boosted:=0
	for job:Array in d.wanted.values():
		if job[0]<job[3]:
			check(job[0]>=1,"zoom cannot activate physics")
			boosted+=1
	print("ZOOM ",boosted," of ",d.wanted.size()," cells, ",reveal.course_pixels," px/course")
	d.rebase(Vector2(512.,0.))
	cam.position.x-=512.
	d.project(cam)
	check(d.wanted[far][0]==1,"floating origin")
	cam.rotate_y(PI)
	d.project(cam)
	check(d.wanted[far][0]==3,"off axis release")
	cam.rotate_y(PI)
	cam.fov=65.
	d.project(cam)
	check(d.wanted[far][0]==3,"wide lens release")
	d.free()
	gate.root.free()
	cam.free()
	print("BRUMERE HORIZON ",errors," failures")
	quit(1 if errors else 0)
