extends RefCounted
## The Brumere engine has a fixed frame. Its four driving axles carry a
## shared coupling rod. The crosshead translates along the cylinder bore.
const PORT := Transform3D(Basis.FLIP_X,Vector3.ZERO)
const AXLE := Vector3(14.14,4.58,-33.)
const CRANK := 2.57
const LENGTH := 9.3
var phase := 0.
var parts := {}
var transforms: Array[Transform3D] = []

func install(ship, meshes: Dictionary) -> void:
	var keys := ["Wheel","Wheel","Wheel","Wheel","Link","Piston"]
	for i in keys.size():
		var key: String = keys[i]
		var pair := []
		for side in 2:
			var piece: MeshInstance3D=ship._outer(ship.model,meshes[ship.spec.name+key],key+str(i)+str(side),"body")
			piece.layers=2
			pair.append(piece)
		parts[i]=pair
		transforms.append(Transform3D.IDENTITY)
	step(0.,0.)

func _place(slot: int,t: Transform3D) -> void:
	transforms[slot]=t
	parts[slot][0].transform=t
	parts[slot][1].transform=PORT*t

func step(power: float, delta: float) -> void:
	phase=fposmod(phase+delta*power*4.2,TAU)
	var spin:=Basis(Vector3.RIGHT,phase)
	for j in 4:
		_place(j,Transform3D(spin,AXLE+Vector3.BACK*10.*j))
	var crank:=AXLE+spin*Vector3.UP*CRANK
	_place(4,Transform3D(Basis.IDENTITY,crank))
	var slope:=asin((AXLE.y-crank.y)/LENGTH)
	_place(5,Transform3D(Basis(Vector3.RIGHT,slope),crank))
