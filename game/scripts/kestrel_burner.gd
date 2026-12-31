extends RefCounted
## One normalized bell insert shared across the six main engines. The
## folding iris is at z=54.72, just downstream of the last cooling lip.
const Forge=preload("res://scripts/relay_forge.gd")
const Z:=Vector3.BACK
const TURN:=Basis(Vector3.RIGHT,PI*.5)
static var _insert:ArrayMesh
static var _bearing:ArrayMesh

# The original iris motor in vessel.glb is a solid brass cog extending
# across the exhaust path. Keep its 60-degree stroke on a hollow race.
static func fit_bearing(motor:MeshInstance3D):
	var radius:=motor.mesh.get_aabb().size.x*.39
	if not _bearing:
		var f:=Forge.new()
		f.paint(Color("493527"),.46,.74)
		f.ring(Vector3.ZERO,Z,1.081,.054,48,6)
		f.paint(Color("865933"),.356,.68)
		for i in 36:
			var frame:=Basis(Z,TAU*i/36.)
			f.bevel(frame.x*1.083,Vector3(.172,.082,.135),frame,.009)
		_bearing=f.mesh()
	motor.mesh=_bearing
	motor.material_override=Mats.sm("relay_prop",{"wear":.21,"grime":.32})
	motor.scale=Vector3(radius,radius,1.)

static func mesh()->ArrayMesh:
	if _insert:return _insert
	var f:=Forge.new()
	# Recessed injector plate, throat, expansion bell, shingled shields.
	f.rod(-Z*.447,-Z*.415,.426,.426,48)
	f.turned(Vector3.ZERO,[Vector2(.393,-.422),Vector2(.407,-.306),Vector2(.48,-.25),
		Vector2(.511,-.247),Vector2(.524,-.26),Vector2(.612,-.267),Vector2(.804,-.119),
		Vector2(.871,-.114),Vector2(.923,-.047),Vector2(.955,-.03),Vector2(.987,.013),
		Vector2(1.055,.015)],64,TURN,true)
	for band:Vector2 in [Vector2(.45,-.263),Vector2(.566,-.26),Vector2(.80,-.122),
			Vector2(.892,-.074),Vector2(.955,-.023),Vector2(1.013,.008)]:
		f.ring(Z*band.y,Z,band.x,.013,48,6)
	for j in 24:
		var frame:=Basis(Z,TAU*j/24.)
		f.at=Transform3D(frame,Vector3.ZERO)
		f.box(Vector3(0,.901,-.062),Vector3(.029,.033,.157),Basis(Vector3.RIGHT,-.765))
		f.rod(Vector3(0,1.016,.009),Vector3(0,1.016,.032),.021,.017,6)
		f.rod(Vector3(0,.583,-.26),Vector3(0,.781,-.125),.011,.016,6)
	_insert=f.mesh()
	return _insert
