extends SceneTree
## Check repeatable verge placement, sign clearances and lamp offsets.
const Flower=preload("res://scripts/vesper/bridge_roses.gd")
const Bridge=preload("res://scripts/vesper/motor_bridge.gd")
const Plan=Flower.Plan
const Link=Flower.Link
var errors:=0
var total:=0
func expect(ok:bool,what:String):
	if not ok:
		if errors<6:printerr(what)
		errors+=1

func verify(roses:Flower):
	var ids:={}
	for patch in roses._patches.values():
		for slot in patch:
			expect(not ids.has(slot),"duplicate near cluster")
			ids[slot]=true
	expect(ids.size()==roses._panels.size() and ids.size()==roses._varieties.size(),"unpaired trays")
	for p in roses._panels:
		expect(p.is_finite() and p.basis.determinant()>.72 and p.basis.determinant()<1.11,"reversed tray")
		expect(p.basis.y.y>.98 and absf(p.basis.z.y)<.002,"incorrect grade")
	total+=ids.size()

func _initialize():
	var root_node:=Node3D.new()
	for gate:Vector2i in Plan.STOPS:
		var address:=gate+Vector2i.ONE
		var rows:=Flower.new(address)
		var variant:=Link.variant(address)
		rows.express(root_node,true,true,variant)
		verify(rows)
		var copy:=Flower.new(address)
		copy.express(root_node,true,true,variant)
		expect(rows._panels==copy._panels and rows._varieties==copy._varieties,"changed after reload")
		for style in 3:
			var low:=Flower.new(address)
			low.arterial(root_node,Transform3D.IDENTITY,style,Bridge._knot)
			expect(low._poles.size()==6,"missing lanterns")
			for pose in low._panels:
				var p:=pose.origin
				expect(absf(absf(p.z)-Bridge.HALF_WIDTH)<.001 and absf(Bridge._knot(p.x)-p.y)<.001,"tray moved off the bridge")
				expect(p.x<117.,"gantry overlap")
				for lamp in low._poles:
					expect(lamp.origin.distance_to(p)>1.21,"lamp in soil")
			verify(low)
	for access in [17,18]:
		var row:=Flower.new(Vector2i(-3,1))
		row.express(root_node,false,true,-1,access)
		verify(row)
		for pose in row._panels:
			if pose.origin.z<0.:continue
			var end_gap:=pose.origin.x if access==18 else 192.-pose.origin.x
			expect(end_gap>=26.,"planter inside collector fork")
	for style in 5:
		var row:=Flower.new(Vector2i.ONE)
		var path:Link=Link.path(style)
		row._curve(path)
		verify(row)
		expect(row._panels.size()>20,"missing ramp")
		for pose in row._panels:
			var nearest:=INF
			for i in range(1,path.points.size()):
				var foot:=Geometry3D.get_closest_point_to_segment(pose.origin,path.points[i-1],path.points[i])
				nearest=minf(nearest,foot.distance_to(pose.origin))
			expect(absf(nearest-Link.LIP)<.019,"ramp offset")
	for mesh:ArrayMesh in [Flower._coarse,Flower._detail,Flower._lamp]:
		var data:=mesh.surface_get_arrays(0)
		for p:Vector3 in data[Mesh.ARRAY_VERTEX]:
			expect(p.is_finite() and p.z> -1.99,"nonfinite or over lane")
		print("Mesh triangles ",mesh.surface_get_array_index_len(0)/3)
	print("Trays ",total," issues ",errors)
	root_node.free()
	quit(1 if errors else 0)
