extends SceneTree
## Verify silhouettes, geometric close-ups, understory contact and wrapped
## distant shadows without requiring a display server or a player.
const Atlas = preload("res://worlds/brumere/atlas.gd")
const Ground = preload("res://worlds/brumere/terrain.gd")
var failures := 0

func _check(ok:bool, message:String) -> void:
	if not ok:
		failures+=1
		push_error(message)

func _initialize() -> void:
	var land:=Ground.new()
	for species:String in ["pine","maple","willow"]:
		for style in 3:
			var counts:=[]
			for lod in 3:
				var tree:ArrayMesh=land.flora.mesh(species,style,lod)
				var arrays:=tree.surface_get_arrays(0)
				var tags:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
				var scan:=0
				var fine:=0
				for tag in tags:
					if tag.x>10.5: fine+=1
					elif tag.x>7.5: scan+=1
				var label:=tree.resource_name
				if species=="pine" and lod==0:
					# A branch-wide spray reads as a board when viewed from
					# below. Check every base triangle, including secondary tips.
					var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
					var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
					var widest:=0.
					var shoots:=0
					for start in range(0,indices.size(),3):
						var tag:=tags[indices[start]].x
						if tag!=4. and tag!=8.:continue
						if tag==4.:shoots+=1
						for j in 3:
							var a:=verts[indices[start+j]]
							var b:=verts[indices[start+(j+1)%3]]
							widest=maxf(widest,a.distance_to(b))
					_check(widest<=1.,label+" oversized foliage triangle")
					_check(shoots>=3000,label+" missing individual shoots")
				var faces:=tree.surface_get_array_index_len(0)/3
				_check(scan>=144,label+" lacks scanned sprays")
				_check((lod==0 and fine>600) or (lod>0 and fine==0),label+" fine leaf stream")
				if lod>0: _check(faces<counts.back(),label+" LOD did not reduce")
				counts.append(faces)
			print(species,style," triangles ",counts)
	var atlas:=Atlas.new()
	var points:=PackedVector3Array()
	for z in 25:
		for x in 25:
			points.append(Vector3(4*x,10.+.16*x+.28*z,4*z))
	var patches:={}
	var corner:=atlas.stops[7]+Vector2(0,120)
	land._grove(patches,atlas,corner,points,Vector2(36,42),1.5,1.1,0,.39)
	_check(patches.has("litter") and patches.has("bracken"),"missing understory")
	for plant in patches.values():
		for group in plant.values():
			for pose:Transform3D in group:
				var p:=pose.origin
				_check(absf(p.y+.012-(10.+p.x*.04+p.z*.07))<.0001,"floating understory")
	var cover:=Ground.Cover.new()
	var key:=Vector3i(-96,-96,96)
	var stand:={}
	land._add(stand,"pine",0,Transform3D(Basis.IDENTITY,Vector3(95,3,95)))
	cover.record(key,stand)
	cover.publish()
	_check(cover.field.get_pixel(0,0).a>.45,"crown seam")
	cover.retire(key)
	cover.publish()
	_check(cover.field.get_pixel(0,0).a==0.,"stale crown")
	land.lake.free()
	land.surf.free()
	land.free()
	print("BRUMERE FORESTS ",failures," failures")
	quit(failures)
