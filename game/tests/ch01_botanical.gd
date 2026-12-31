extends SceneTree
## godot --headless --path game --script res://tests/ch01_botanical.gd
const Park=preload("res://scripts/relay_garden.gd")
const Nursery=preload("res://scripts/relay_nursery.gd")
var faults:=0

func check(ok:bool,label:String)->void:
	if ok:return
	if faults<12:printerr("FAIL ",label)
	faults+=1

func verify_mesh(m:ArrayMesh,expected:int)->void:
	var a:=m.surface_get_arrays(0)
	var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var chart:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var payload:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var count:=0
	for i in p.size():
		if floori(payload[i].x*.5)==expected:count+=1
		check(p[i].is_finite() and n[i].is_normalized(),"invalid vertex or normal")
		check(chart[i].x>=0. and chart[i].x<=1. and chart[i].y>=0. and chart[i].y<=1.,"invalid crop")
	check(count>0,"missing botanical feature %d"%expected)

func _initialize()->void:
	review.call_deferred()

func review()->void:
	check(Nursery.stock(0,.0,463.,3.)==Nursery.WILLOW,"dry tree on water edge")
	check(Nursery.stock(1,192.,377.,61.)==Nursery.GINKGO,"dry grove")
	check(Nursery.habitat(1.,.9,.58)==Nursery.SHORE,"wet edge")
	check(Nursery.habitat(6.,.45,.62)==Nursery.SHADE,"understory")
	check(Nursery.habitat(21.,.05,.42)==Nursery.SUN,"meadow")
	check(Nursery.habitat(21.,.05,.69)==Nursery.TUSSOCK,"hairgrass")
	for kind in [Nursery.WILLOW,Nursery.GINKGO]:
		for seed_value in [1,2]:
			var original:=Park.tree(kind-Nursery.WILLOW,seed_value)
			var tree:=Park.tree(kind,seed_value)
			check(tree[2]==original[2] and tree[3]==original[3],"modified trunk collider")
			verify_mesh(tree[1],Nursery.LEAF if kind==Nursery.WILLOW else Nursery.FAN)
			print("Tree ",kind,"/",seed_value," triangles ",tree[1].surface_get_array_index_len(0)/3)
	for kind in range(Nursery.SUN,Nursery.DANDELION+1):
		var plant:=Nursery.new()
		var batch:=plant.bed(kind)
		var feature:=Nursery.GRAMINOID
		if kind in [Nursery.TUSSOCK,Nursery.SHORE]:feature=Nursery.HUSK
		if kind in [Nursery.SUN,Nursery.SHADE,Nursery.CANAL,Nursery.DANDELION]:feature=Nursery.LEAF
		verify_mesh(batch,feature)
		for lod in [plant.full,plant.medium,plant.coarse]:
			check(lod.size()>0 and lod.size()%3==0,"empty growth LOD")
			for i in lod:check(i>=0 and i<plant.pos.size(),"bad growth LOD")
		check(plant.full.size()>plant.medium.size(),"costly medium LOD")
		var other:=Nursery.new()
		other.bed(kind)
		check(other.pos==plant.pos,"changing flora on reload")
	for deck in range(4,7):
		for path in [false,true]:
			var fringe:=Nursery.new().border(deck,path)
			verify_mesh(fringe,Nursery.GRAMINOID)
			check(fringe.get_aabb().position.y<=0. and fringe.get_aabb().end.y>.31,"floating promenade strip")
	verify_mesh(Park.tuft(35,.87,.54,.272,3),0)
	var garden:=Park.new()
	garden.arch={"supports":StaticBody3D.new()}
	garden.root=Node3D.new()
	var field:=Mats.sm("relay_meadow")
	garden._trees(field)
	await garden._grass(field)
	for prefix in ["Oak","Birch","Willow","Ginkgo","Clover","HairGrass","CreekSedges","ShadeHosta","VergeDandelions"]:
		var total:=0
		# Adjacent z cells can receive generated names. Count every draw
		# using the plant's prototype mesh, including those anonymous cells.
		var prototypes:={}
		for item:MultiMeshInstance3D in garden.root.find_children(prefix+"*","MultiMeshInstance3D",false,false):
			if String(item.name).contains("Leaves"):continue
			prototypes[item.multimesh.mesh]=true
		for container:MultiMeshInstance3D in garden.root.find_children("*","MultiMeshInstance3D",false,false):
			if prototypes.has(container.multimesh.mesh):total+=container.multimesh.instance_count
		print(prefix," ",total)
		check(total>0,"no live "+prefix+" instances")
	garden.arch.supports.free()
	garden.root.free()
	print("Station ecology checks ",faults," failures")
	quit(1 if faults else 0)
