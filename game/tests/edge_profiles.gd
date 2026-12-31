extends SceneTree
## Headless inspection of production meshes. The preview uses no game
## materials so the geometry can be checked independently from normal maps.
const Forge=preload("res://scripts/relay_forge.gd")
const Roof=preload("res://worlds/jing/roof_tiles.gd")
const Bench=preload("res://scripts/relay_bench.gd")
const Vesper=preload("res://scripts/vesper/corner_trim.gd")
const Brume=preload("res://worlds/brumere/bay_relief.gd")
const Jing=preload("res://worlds/jing/architecture.gd")
var samples:={}
var errors:=0

func record(label:String,points:PackedVector3Array,idx:PackedInt32Array,scale:=Vector3.ONE):
	var xyz:=PackedFloat32Array()
	for v in points:
		var p:=v*scale
		xyz.append_array(PackedFloat32Array([p.x,p.y,p.z]))
	var invalid:=0
	for j in range(0,idx.size(),3):
		var a:=points[idx[j]]
		var cross:=(points[idx[j+1]]-a).cross(points[idx[j+2]]-a)
		if cross.length_squared()<1.e-16 or not cross.is_finite():invalid+=1
	errors+=invalid
	samples[label]=[Array(xyz),Array(idx)]
	print(label," triangles ",idx.size()/3," invalid ",invalid)

func _initialize() -> void:
	var roof:=Jing.new()
	roof._palette.resize(Jing.EAVES+1)
	Roof.hem(roof,Vector3(-.51,4.2,0.),Vector3(.51,4.2,0.),
			Vector3(-.51,4.46,-1.),Vector3(.51,4.46,-1.),.55,true)
	record("eaves",roof._pos,roof._index)
	var boards:=Forge.new()
	for i in 5:
		Bench._plank(boards,Vector3(0.,.514,-.694+i*.119),Basis.IDENTITY,i,
				.612 if i==0 else (-.612 if i==3 else 0.))
	record("bench",boards._pos,boards._idx)
	var stock:=Forge.new()
	stock.board(Vector3(.0,.006,.202),Vector3(1.14,.076,.428),Basis.IDENTITY,.008)
	record("sill",stock._pos,stock._idx,Vector3(1.98,1.63,1.))
	var concrete:=Vesper.mesh().surface_get_arrays(0)
	record("tower",concrete[Mesh.ARRAY_VERTEX],concrete[Mesh.ARRAY_INDEX],Vector3(.47,1.,.47))
	var block:=Brume._die(Brume.CORNER).surface_get_arrays(0)
	record("masonry",block[Mesh.ARRAY_VERTEX],block[Mesh.ARRAY_INDEX])
	var path:=ProjectSettings.globalize_path("res://../qa/evidence/edge_craft/")
	DirAccess.make_dir_recursive_absolute(path)
	var file:=FileAccess.open(path+"profiles.js",FileAccess.WRITE)
	if file:
		file.store_string("const profiles="+JSON.stringify(samples)+";\n")
		file.close()
	else:errors+=1
	print("EDGE PROFILES failures ",errors)
	quit(int(errors>0))
