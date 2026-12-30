extends SceneTree
## Headless regression for all Vesper districts, including skyline-only lots.
const Arbor = preload("res://scripts/vesper/rain_arbor.gd")
const Bed = preload("res://scripts/vesper/rain_bed.gd")
var failed := false

func check(ok:bool,what:String) -> void:
	if not ok:
		failed = true
		push_error(what)

func _initialize() -> void:
	var poses := []
	for i in 3: poses.append(Transform3D(Basis.IDENTITY,Vector3(i*12.,0.,0.)))
	for district in 6:
		var plot := Node3D.new()
		Arbor.stand(plot,district,poses,123)
		check(plot.get_child_count()==9,"Three ages and three LODs")
		for age in 3:
			var bound: AABB
			var limit := 0.
			for lod in 3:
				var tree := plot.get_child(age*3+lod) as MultiMeshInstance3D
				if lod==0: bound = tree.custom_aabb
				check(tree.custom_aabb==bound and tree.visibility_range_begin==limit,"LOD gap")
				limit = tree.visibility_range_end
				check(tree.multimesh.instance_count==1,"Missing age variant")
				check(tree.multimesh.mesh.surface_get_array_index_len(0)>900,"Oversimplified canopy")
			check(limit>=342.,"Civic tree disappeared early")
		plot.free()
		plot = Node3D.new()
		Arbor.stand(plot,district,poses,123,true,true)
		check(plot.get_child_count()==3,"Outer lot drew extra tiers")
		for tree: MultiMeshInstance3D in plot.get_children():
			check(tree.visibility_range_begin==0. and tree.visibility_range_end>=684.,"Outer lot reach")
		plot.free()
		var counts := {}
		var wet := 0
		for bed: ArrayMesh in Bed.new().make(district):
			var data := bed.surface_get_arrays(0)
			for t: Vector2 in data[Mesh.ARRAY_TEX_UV2]:
				var tag := roundi(t.x)
				counts[tag] = counts.get(tag,0)+1
				if tag==Bed.SOIL and t.y>.2: wet+=1
		for key in [Bed.SOIL,Bed.STONE,Bed.FERN,Bed.LEAF,Bed.LITTER]:
			check(counts.get(key,0)>100,"Layer %d missing in district %d" % [key,district])
		check(wet>5,"No water collecting in furrows")
	if not failed: print("VESPER BIOMES PASS | 6 districts, 18 tree groups, 3 tiers, 12 bed meshes")
	quit(1 if failed else 0)
