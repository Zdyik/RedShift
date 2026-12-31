extends SceneTree
## godot --headless --path game -s res://tests/vesper_botanical.gd
const Arbor = preload("res://scripts/vesper/rain_arbor.gd")
const Bed = preload("res://scripts/vesper/rain_bed.gd")
const Trees = preload("res://scripts/vesper/rain_cultivars.gd")
const Architecture = preload("res://scripts/vesper/architecture.gd")
var failures := 0

func verify(ok:bool,message:String) -> void:
	if ok:return
	if failures<12: printerr("FAIL ",message)
	failures+=1

func inspect(mesh:ArrayMesh) -> Dictionary:
	var arrays := mesh.surface_get_arrays(0)
	var n:PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var p:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var data:PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var idx:PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var counts := {}
	for i in p.size():
		var tag := roundi(data[i].x)
		counts[tag]=counts.get(tag,0)+1
		verify(n[i].is_normalized() and p[i].is_finite(),"Invalid frame")
		verify(data[i].y>=0. and data[i].y<=1.01,"Invalid wind weight")
	for i in idx:verify(i>=0 and i<p.size(),"Index outside mesh")
	return counts

func _trees() -> void:
	var names := {}
	for district in 6:
		var local := {}
		for age in 3:
			var key := Arbor.stock(district,age,false,112)
			local[key]=true
			names[key]=true
		verify(local.size()>=2,"Single-species district %d"%district)
	verify(names.size()>=6,"Lost species")
	for kind in ["windmill","ginkgo"]:
		var forms := {}
		for age in 3:
			var totals := []
			var first:AABB
			for tier in 3:
				var mesh := Arbor.nursery.mesh(kind,age,tier)
				var modes := inspect(mesh)
				var box := mesh.get_aabb()
				var count := mesh.surface_get_array_index_len(0)/3
				verify(mesh==Arbor.nursery.mesh(kind,age,tier),"Tree cache")
				if tier==0:
					first=box
					forms[box.size]=true
					var tag := Trees.PALM if kind=="windmill" else Trees.GINKGO
					verify(modes.get(tag,0)>9000,"Sparse crown")
				else:
					verify(absf(first.end.y-box.end.y)<1.,"Leader moved")
					verify(count<totals.back(),"LOD complexity")
				verify(box.position.y<0. and box.size.y>5.,"Floating or missing trunk")
				verify(count>=300 and count<55000,"Tree budget")
				totals.append(count)
			print(kind," ",age," triangle counts ",totals)
		verify(forms.size()==3,"Cloned crown")

func _habitat() -> void:
	var profiles := {}
	for district in 6:
		var bed := Bed.new()
		var pair := bed.make(district)
		var tags := inspect(pair[0])
		var turf := inspect(pair[1])
		for tag in [Bed.SWEET_FLAG,Bed.FOUNTAIN,Bed.SPIKE,Bed.PINNA]:
			verify(tags.get(tag,0)>180,"Missing growth form")
		verify(turf.get(Bed.SEDGE,0)>9000 and turf.get(Bed.SCALLOP,0)>850,"Sparse short grass")
		var shallow := 0
		var raised := 0
		var arrays:Array = pair[0].surface_get_arrays(0)
		var p:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var kinds:PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		for i in kinds.size():
			if kinds[i].y>.001: continue
			var tag := roundi(kinds[i].x)
			if tag!=Bed.FOUNTAIN and tag!=Bed.SWEET_FLAG:continue
			var delta := absf(p[i].z-.64*sin(2.4*p[i].x+.67))
			verify(p[i].y-Bed._surface(p[i].x,p[i].z)<.015,"Detached clump")
			if tag==Bed.SWEET_FLAG:
				verify(delta<.192,"Sweet flag away from swale")
				shallow+=1
			else:
				verify(delta>.38,"Dry tuft in wet channel")
				raised+=1
		profiles[Vector2i(shallow,raised)]=true
		print("Rain bed ",district," wet/dry roots ",shallow,"/",raised," triangles ",
			pair[0].surface_get_array_index_len(0)/3," + ",pair[1].surface_get_array_index_len(0)/3)
	verify(profiles.size()>=3,"District planting stock")
	var roof := Architecture._cuttings()
	var canopy := inspect(roof)
	for key in [Bed.FERN,Bed.SEDGE,Bed.LEAF,Bed.FOUNTAIN,Bed.SPIKE,Bed.PINNA,Bed.SCALLOP]:
		verify(canopy.has(key),"Empty roof layer")
	print("Roof triangles ",roof.surface_get_array_index_len(0)/3)

func _initialize() -> void:
	_trees()
	_habitat()
	print("Vesper planting checks ",failures," failures")
	quit(1 if failures else 0)
