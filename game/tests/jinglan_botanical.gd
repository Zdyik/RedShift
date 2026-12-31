extends "jinglan_understory.gd"
## Validate the cached foreground specimens, the living ground layer and
## the real scatter decisions used by the three highest district levels.
const Stands = preload("res://worlds/jing/trees/native_stands.gd")
const Flora = preload("res://worlds/jing/flora.gd")
const Wild = preload("res://worlds/jing/wilds.gd")
const HABITS := [Plants.NETTLE,Plants.DANDELION,Plants.OATS,Plants.HAIRGRASS]

func _models() -> void:
	var builder := Flora.new()
	var reference := Flora.new()
	builder.set_photo(true)
	reference.set_photo(true)
	reference.bake=true
	var forms := {}
	for species in Stands.TYPES:
		for age in 3:
			var sizes := []
			for level in 3:
				var tree := builder.mesh(species,age,level)
				var mesh := tree.surface_get_arrays(0)
				var p: PackedVector3Array = mesh[Mesh.ARRAY_VERTEX]
				var ids: PackedInt32Array = mesh[Mesh.ARRAY_INDEX]
				sizes.append(ids.size()/3)
				_check(tree.get_aabb().size.y>4. and tree.surface_get_material(0)!=null,"empty species")
				for idx in ids:
					if idx<0 or idx>=p.size():
						_check(false,"tree index")
						break
				for point in p:
					if not point.is_finite():
						_check(false,"invalid position")
						break
				if level==0:
					_check(tree.resource_path==Stands.path(species,age),"missing bake")
					var source := reference.mesh(species,age,0).surface_get_arrays(0)
					for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_INDEX,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
						_check(source[channel]==mesh[channel],"stale stream "+str(channel))
					forms[hash(p)]=true
			print(species," ",age," triangles ",sizes)
			_check(sizes[0]>sizes[1] and sizes[1]>sizes[2] and sizes[2]>200,"distant detail")
	_check(forms.size()==9,"duplicate tree")
	_check(Stands.choose("pine",Vector2.ZERO,3.,Vector2.ZERO,.3,.03)=="dawn_redwood","damp bench")
	_check(Stands.choose("pine",Vector2.ZERO,44.,Vector2.ZERO,.3,.03)=="hackberry","sheltered foothill")
	_check(Stands.choose("pine",Vector2.ZERO,210.,Vector2(.4,.2),.1,.03)=="juniper","high ground")
	_check(Wild.ground_flora(10.,1.32,.1,.3,.4)==-1,"bare cliff")
	_check(Wild.ground_flora(180.,.21,.1,.3,.4)==Plants.OATS,"high meadow")

func _run() -> void:
	_models()
	atlas.photo=true
	land.setup(atlas)
	root.add_child(land)
	district.atlas=atlas
	district.ground=land
	root.add_child(district)
	var count := {}
	for y in range(11,16):
		for x in range(-2,4):
			land._build(Vector3i(x*64,y*64,64))
	for y in range(12,15):
		for x in range(-1,3):
			var key := Vector2i(x,y)
			var start := Vector2(key*64)
			var trees := {}
			district._scatter(key,start,0,trees,null)
			for family in trees.values():
				if family[0] not in Stands.TYPES: continue
				for tr: Transform3D in family[2]:
					var p:=start+Vector2(tr.origin.x,tr.origin.z)
					_report(count,family[0],p,tr.basis.y.length())
			var tile:= Node3D.new()
			survey.source={}
			survey.populate(key,start,0,tile,atlas,land,trees)
			for kind in HABITS:
				if not survey.source.has(kind): continue
				for t: Transform3D in survey.source[kind][0]:
					var p:=start+Vector2(t.origin.x,t.origin.z)
					_check(absf(land.height(p)-t.origin.y-.019)<.002,"detached plant")
					_check(atlas.road_distance(p)>=4.45,"obstructed road")
					_report(count,kind,p,t.basis.y.length())
			tile.free()
	for kind in HABITS: _check(count.get(kind,0)>0,"missing herb "+str(kind))
	# The valley sample excludes the wind-pruned mountain habitat.
	var exposed := {}
	for tile_y in range(15,34):
		var trees := {}
		var key := Vector2i(-7,tile_y)
		var start := Vector2(key*64)
		district._scatter(key,start,0,trees,null)
		for family in trees.values():
			if family[0]!="juniper": continue
			for tr: Transform3D in family[2]:
				_report(exposed,"juniper",start+Vector2(tr.origin.x,tr.origin.z),tr.basis.y.length())
		if exposed.get("juniper",0)>5: break
	_check(exposed.get("juniper",0)>0,"no wind-pruned trees on mountain")
	for kind in ["dawn_redwood","hackberry"]: _check(count.has(kind),"absent from valley "+kind)
	print("Twelve habitat samples ",count)
	district.free()
	land.free()
	print("Botanical checks ",errors," failures")
	quit(1 if errors>0 else 0)

func _report(count: Dictionary,kind: Variant,p: Vector2,size: float) -> void:
	count[kind]=count.get(kind,0)+1
	if count[kind]<5 or (count[kind]<70 and size>1.25):
		print("Plant ",kind," ",p," size ",snappedf(size,.01)," y ",snappedf(land.height(p),.01))
