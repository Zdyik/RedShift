extends SceneTree
## Exercise the same lookup and descriptor layout used by grove_light.gdshaderinc.
const Grove = preload("res://scripts/grove_light.gd")
const EMPTY := Color(0.,0.,0.,0.)
var failures := 0

func check(ok: bool, label: String) -> void:
	if ok: return
	printerr("FAIL ", label)
	failures += 1

func slots(grove: Grove, at: Vector2) -> Color:
	var cell := Vector2i((at + Vector2.ONE * .5).floor())
	return grove.table.get_pixel(cell.x & 255, cell.y & 255)

func delta(grove: Grove, at: Vector2, id: float) -> Vector2:
	var index := int(id) - 1
	if index < 0 or index >= grove.count: return Vector2.INF
	var crown := grove.table.get_pixel(2 * (index % 128), 256 + index / 128)
	return (Vector2(crown.r, crown.b) - at + Vector2.ONE * 128.).posmod(256.) - Vector2.ONE * 128.

func _initialize() -> void:
	var grove := Grove.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(6.,10.,6.)
	mesh.material = ShaderMaterial.new()
	var a := Vector2(-1.25,-2.75)
	var b := Vector2(1.75,1.25)
	var corner := Vector2(-16.,-16.)
	grove.focus(a)
	grove.record(0,corner,"maple",[Transform3D(Basis.IDENTITY,Vector3(14.75,0.,13.25))],mesh)
	grove.publish()
	check(grove.count == 1 and grove.pairs == 0 and slots(grove,a) == EMPTY,"isolated stem")
	grove.record(1,Vector2.ZERO,"maple",[Transform3D(Basis.IDENTITY,Vector3(b.x,0.,b.y))],mesh)
	grove.publish()
	var ids := slots(grove,a)
	check(grove.pairs == 2 and ids.g == 0.,"cross-tile pair without self hits")
	check(delta(grove,a,ids.r) == b-a and delta(grove,b,slots(grove,b).r) == a-b,"signed seam")
	var shifted := a + Vector2(512.,-512.)
	check(slots(grove,shifted) == ids and delta(grove,shifted,ids.r) == b-a,"origin shift")
	grove.retire(1)
	grove.publish()
	check(grove.pairs == 0 and slots(grove,a) == EMPTY and slots(grove,b) == EMPTY,"stale pair")
	grove.retire(0)

	# A farther, broad crown wins over the nearest sapling. Insert it last.
	var poses := [Transform3D.IDENTITY]
	poses.append(Transform3D(Basis.from_scale(Vector3(.3,1.,.3)),Vector3(1.,0.,1.5)))
	for x in [8.,3.,5.,2.,6.,4.]:
		var width := 3. if x == 4. else 1.
		poses.append(Transform3D(Basis.from_scale(Vector3(width,1.,width)),Vector3(x,0.,0.)))
	grove.record(2,Vector2.ZERO,"maple",poses,mesh)
	grove.publish()
	ids = slots(grove,Vector2.ZERO)
	var expected := [4.,2.,3.,5.]
	for i in 4:
		check(delta(grove,Vector2.ZERO,ids[i]) == Vector2(expected[i],0.),"rank %d" % i)
	grove.focus(Vector2(512.,0.))
	grove.publish()
	check(grove.count == 0 and slots(grove,Vector2.ZERO) == EMPTY,"streaming out")
	grove.focus(Vector2.ZERO)
	grove.publish()
	check(slots(grove,Vector2.ZERO) == ids,"streaming back")
	grove.retire(2)

	# Guard-band trees fill two descriptor rows without becoming receivers.
	# Exercise IDs above 255 and require a hard distance cutoff for large trees.
	var ring := []
	for i in 256:
		var at := Vector2.from_angle(i * TAU / 256.) * 96.
		ring.append(Transform3D(Basis.IDENTITY,Vector3(at.x,0.,at.y)))
	grove.record(3,Vector2.ZERO,"maple",ring,mesh)
	grove.record(4,Vector2.ZERO,"maple",[
		Transform3D.IDENTITY,
		Transform3D(Basis.IDENTITY,Vector3(3.,0.,0.)),
		Transform3D(Basis.from_scale(Vector3(4.,1.,4.)),Vector3(27.,0.,0.)),
	],mesh)
	grove.publish()
	ids = slots(grove,Vector2.ZERO)
	check(grove.pairs == 2 and ids.g == 0.,"reach limit and guard band")
	check(ids.r > 255. and delta(grove,Vector2.ZERO,ids.r) == Vector2(3.,0.),"descriptor row stride")
	print("Grove visibility checks ",failures," failures")
	quit(1 if failures else 0)
