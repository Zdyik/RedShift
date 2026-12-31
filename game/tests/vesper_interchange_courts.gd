extends SceneTree
## Check both plazas in local block space, including outer seating.
const Squares=preload("res://scripts/vesper/squares.gd")
const Trunk=preload("res://scripts/vesper/motor_trunk.gd")
const Batch=preload("res://scripts/vesper/batch.gd")

func _initialize():
	var squares:=Squares.new()
	var failures:=0
	for cell:Vector2i in [Vector2i(1,0),Vector2i(0,1)]:
		var style:=Squares.Plan.flyover(cell)
		var path:Trunk=Trunk.path(style)
		for lod in 3:
			var batch:=Batch.new({"shell":StandardMaterial3D.new(),"glow":StandardMaterial3D.new(),
				"cube":BoxMesh.new(),"shapes":{}})
			squares.build(batch,cell,0,lod)
			var instances:=0
			var margin:=INF
			for buffer:PackedFloat32Array in batch.buffers.values():
				for i in range(0,buffer.size(),16):
					instances+=1
					var at:=Vector2(buffer[i+3],buffer[i+11])
					var half:=Vector2.ZERO
					for j in 3:
						half+=Vector2(buffer[i+j],buffer[i+j+8]).abs()*.5
					var edge:=(at-Vector2.ONE*Squares.Plan.MID).abs()+half
					if maxf(edge.x,edge.y)>78.:failures+=1
					for u:float in [.23,.41,.59,.77]:
						var p:=path.sample(u*path.length)
						var gap:=((at-Vector2(p.x,p.z)).abs()-half).max(Vector2.ZERO)
						margin=minf(margin,gap.length())
			if margin<2.:failures+=1
			var aisle:=INF
			if batch.body:
				for id in batch.body.get_shape_owners():
					var loc:=batch.body.shape_owner_get_transform(id).origin-Squares.Plan.CENTRE
					var shape:=batch.body.shape_owner_get_shape(id,0) as BoxShape3D
					var size:=shape.size*.5
					aisle=minf(aisle,minf(absf(loc.x)-size.x,absf(loc.z)-size.z))
					if absf(absf(loc.x)-absf(loc.z))-size.x-size.z<3.:failures+=1
			if aisle<6.:failures+=1
			print(style," lod=",lod," solids=",instances," support margin=",margin," axial half-width=",aisle)
			batch.root.free()
	print("Plaza clearance violations ",failures)
	quit(1 if failures>0 else 0)
