extends SceneTree
## godot --headless --path game -s res://tests/jing_litter.gd
const Litter := preload("res://worlds/jing/trees/rain_litter.gd")
var failures := 0

func _check(valid: bool,why: String) -> void:
	if valid: return
	failures += 1
	if failures<8: printerr("FAIL ",why)

func _initialize() -> void:
	var builder := Litter.new()
	for style in 3:
		var previous := 5500
		for tier in 3:
			var m := builder.mesh(style,tier)
			_check(m!=null and m==builder.mesh(style,tier),"cache identity")
			_check(m.get_surface_count()==1 and m.surface_get_material(0) is ShaderMaterial,"missing material")
			var a := m.surface_get_arrays(0)
			var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in p.size():
				_check(p[i].is_finite() and n[i].is_normalized(),"invalid vertex")
				_check(uv[i].x>=0. and uv[i].x<=1. and uv[i].y>=0. and uv[i].y<=1.,"outside atlas")
			for i in range(0,ix.size(),3):
				var root_point := p[ix[i]]
				_check((p[ix[i+1]]-root_point).cross(p[ix[i+2]]-root_point).length_squared()>1.e-19,"collapsed face")
			var count := int(ix.size()/3.)
			var bb := m.get_aabb()
			_check(bb.position.y<0. and bb.end.y>.1 and bb.end.y<1.18,"height range")
			_check(count>0 and count<previous,"tier cost")
			previous = count
			print("Colony ",style," tier ",tier," triangles ",count," bounds ",bb)
	print("Rain litter checks ",failures," failures")
	quit(1 if failures else 0)
