extends SceneTree
## --headless --path game -s res://tests/brumere_footing_check.gd
## Compare the actual grate centres to the per-instance drainage plan.
const Batch:=preload("res://worlds/brumere/batch.gd")
const Streets:=preload("res://worlds/brumere/streets.gd")
const Foundation:=preload("res://worlds/brumere/foundation.gd")
var errors:=0
var shoes:=0
var recesses:=0
var omitted:=0

func check(ok:bool,label:String)->void:
	if ok:return
	errors+=1
	if errors<14:printerr("FAIL ",label)

func _initialize()->void:
	var palette:=Batch.make_palette()
	var streets:=Streets.new()
	for city in 5:
		for cell:Vector2i in [Vector2i(1,1),Vector2i(-1,1),Vector2i(1,2),Vector2i(-1,2),
				Vector2i(0,2),Vector2i(3,0),Vector2i(-5,0),Vector2i(-2,6),Vector2i(7,4)]:
			var b:=Batch.new(palette)
			streets.build(b,city,cell,0)
			var tag:=str([city,cell])
			var drains:=PackedVector2Array()
			var data:PackedFloat32Array=b.buffers.get("shoe/footings",PackedFloat32Array())
			for i in range(0,data.size(),20):
				var pos:=Vector2(data[i+3],data[i+11])
				var facing:=Vector2(data[i+2],data[i+10])
				var grate:=pos+facing*Foundation.CHANNEL.z
				check(absf(data[i+7]+Foundation.CHANNEL.y-.12)<.0001,tag+" drain height")
				check(absf(grate.x)<33.69 and absf(grate.y)<33.69,tag+" pavement")
				check(cell.y!=0 or absf(grate.y)>18.31,tag+" rail clearance")
				for q in drains:check(q.distance_to(grate)>.49,tag+" grates overlap")
				drains.append(grate)
				shoes+=1
			for slab in b.root.get_children():
				if not slab is MultiMeshInstance3D or slab.material_override!=palette.flags:continue
				for i in 4:
					var opt=slab.get_instance_shader_parameter("outlets_%d"%i)
					if not opt is Vector4 or opt==Vector4.ZERO:continue
					var lot:Vector4=slab.get_instance_shader_parameter("lot_%d"%i)
					var shift:=Vector2(opt.x,opt.y)*.5
					if shift!=Vector2.ZERO:recesses+=1
					for corner in 4:
						if (int(opt.z)&(1<<corner))==0:
							omitted+=1
							continue
						var signs:=Vector2(1. if corner&1 else -1.,1. if corner&2 else -1.)
						var q:=Vector2(lot.x,lot.y)+shift+signs*(Vector2(lot.z,lot.w)+shift.abs())
						q+=signs*.244+signs.normalized()*.258
						var found:=false
						for j in drains.size():
							if drains[j].distance_to(q)<.001:
								found=true
								drains.remove_at(j)
								break
						check(found,tag+" stray wet mark")
			check(drains.is_empty(),tag+" missing wet marks")
			b.root.free()
	check(shoes>150 and recesses>0 and omitted>0,"missing coverage")
	print("FOOTINGS 45 blocks / ",shoes," drains, ",recesses," setbacks, ",omitted," omitted corners, ",errors," failures")
	quit(int(errors>0))
