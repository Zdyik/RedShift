extends SceneTree
## --headless --path game -s res://tests/town_facades.gd
## Real meshes and Batch buffers, no synthetic substitute for either LOD.
const Architecture = preload("res://worlds/jing/architecture.gd")
const Streets = preload("res://worlds/brumere/streets.gd")
const Batch = preload("res://worlds/brumere/batch.gd")
const BayRelief = preload("res://worlds/brumere/bay_relief.gd")
const Casements = preload("res://worlds/jing/casements.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func plates(material: ShaderMaterial, key: String, count := 4, width := 1024) -> void:
	var array := material.get_shader_parameter(key) as TextureLayered
	check(array!=null,key+" missing")
	if array:
		check(array.get_width()==width and array.get_height()==width and array.get_layers()==count,key+" size")
		check(array.has_mipmaps(),key+" mip chain")

func check_bays() -> void:
	for edition in 4:
		var mesh:=BayRelief._die(edition)
		var a:=mesh.surface_get_arrays(0)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var tags:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
		var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		check(v.size()==tags.size() and indices.size()%3==0,"bay buffers")
		var tagged:={}
		var reach:=.0
		var sill:=.0
		var rail:=.0
		for i in v.size():
			var part:=roundi(tags[i].x)
			tagged[part]=true
			check(v[i].is_finite(),"non-finite frame")
			if part==0: reach=maxf(reach,v[i].z)
			if part==2 and v[i].y<.8: sill=maxf(sill,v[i].z)
			if part==5: rail=maxf(rail,v[i].z)
		for part in 4: check(tagged.has(part),"missing jamb, wall, sill or sash")
		check(reach>.14 and sill>reach and mesh.get_aabb().position.z<0.,"flat or detached bay")
		check(tagged.has(4)==(edition==1) and tagged.has(5)==(edition==1),"misplaced ironwork")
		for part in range(8,12): check(tagged.has(part)==(edition==1),"misplaced window box")
		if edition==1:
			check(reach>.34 and rail>reach+.18 and sill>rail,"crest/handrail overhang")
		check(tagged.has(6)==(edition==0) and tagged.has(7)==(edition==0),"misplaced shutters")
		for k in range(0,indices.size(),3):
			var p:=v[indices[k]]
			var cross:=(v[indices[k+1]]-p).cross(v[indices[k+2]]-p)
			if cross.length_squared()<1.e-16:
				check(false,"degenerate triangle, edition "+str(edition))
				break
	print("BRUMERE BAYS 4 profiles, ",failures," failures")

func check_casements() -> void:
	var mesh:=Casements.prototype()
	var arrays:=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var parts:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var idx:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var limits:={}
	for i in points.size():
		var id:=roundi(parts[i].x)
		var p:=points[i]
		check(p.is_finite(),"bad window insert")
		var bounds:AABB=limits.get(id,AABB(p,Vector3.ZERO))
		limits[id]=bounds.expand(p)
	for id in range(1,14): check(limits.has(id),"missing shutter or rail "+str(id))
	for id in range(20,29): check(limits.has(id),"missing object "+str(id))
	for id in [20,21,24]:
		var bounds:AABB=limits[id]
		check(absf(bounds.position.y)<.008 and bounds.size.z>.15,"floating or flat window stock")
	check(limits[4].end.z>.39 and limits[22].end.y>.48,"sill depth or foliage")
	check(limits[27].end.y<limits[20].end.y,"vase opening")
	check(idx.size()%3==0 and idx.size()<19500,"shared bay triangle budget")
	for i in range(0,idx.size(),3):
		var a:=points[idx[i]]
		if (points[idx[i+1]]-a).cross(points[idx[i+2]]-a).length_squared()<1.e-17:
			check(false,"collapsed window triangle "+str(parts[idx[i]].x))
			break
	print("JING CASEMENTS ",idx.size()/3," triangles, ",failures," failures")

func check_placements(mesh:Mesh,signature:Array,lod:int,fire_wall:bool) -> void:
	var actual:Array=mesh.get_meta(&"jing_windows",[])
	if lod>0 or signature.is_empty():
		check(actual.is_empty(),"unexpected distant windows")
		return
	var n:=0
	for i in range(0,signature.size(),4):
		var side:=(i/4)%4
		if side%2 and fire_wall:continue
		var tag:Vector2=signature[i][0]
		var count:=roundi(absf(tag.x))
		var a:Vector3=signature[i][1]
		var run:Vector3=signature[i+1][1]-a
		var up:Vector3=signature[i+3][1]-a
		for col in count:
			if tag.x<0. and col==count/2:continue
			var centre:=a+run*(col+.5)/count+up*.31
			if n>=actual.size():
				check(false,"missing casement "+mesh.resource_name)
				return
			var pose:Transform3D=actual[n][0]
			var code:Color=actual[n][1]
			check(pose.origin.distance_to(centre)<.002,"misaligned sill "+mesh.resource_name)
			check(int(code.a)%256==side*64+roundi(-tag.y-1.)*8+col,"wrong opening address")
			check(absf(float(int(code.b)/4096)*.001-run.length()/count*.71)<.001,"window width")
			check(absf(float(int(code.b)%4096)*.001-up.length()*.47)<.001,"window height")
			n+=1
	check(n==actual.size(),"duplicate casement or blocked door")

func check_corner(label:String,mesh:ArrayMesh) -> void:
	check(mesh.get_surface_count()==1,label+" extra draw surface")
	var data:=mesh.surface_get_arrays(0)
	var pts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var idx:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var tags:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	check(idx.size()<=960*3 and idx.size()%3==0,label+" corner cost")
	var bounds:=mesh.get_aabb()
	check(absf(bounds.position.y)<.0001 and absf(bounds.end.y-4.)<.0001,label+" floor alignment")
	check(bounds.position.x<0. and bounds.end.z>0. and bounds.position.z<0. and bounds.end.x>0.,label+" missing return")
	for first in range(0,idx.size(),3):
		var a:=idx[first]
		var b:=idx[first+1]
		var c:=idx[first+2]
		var face:=(pts[b]-pts[a]).cross(pts[c]-pts[a])
		if not face.is_finite() or face.length_squared()<1.e-16:
			check(false,label+" degenerate corner face "+str(first/3))
			break
		check(tags[a].x==tags[b].x and tags[a].x==tags[c].x,label+" mixed corner parts")
	print(label," corner triangles ",idx.size()/3)

func _initialize() -> void:
	check_corner("Brumere",BayRelief._die(BayRelief.CORNER))
	check_corner("Vesper",preload("res://scripts/vesper/corner_trim.gd").mesh())
	check_casements()
	check_bays()
	var walls := Architecture.new()
	var fronts := Streets.new()
	for material: ShaderMaterial in [walls._material,fronts._fronts]:
		plates(material,"town_fronts")
		plates(material,"town_relief")
		plates(material,"town_rooms",4,512)
	plates(walls._material,"town_masonry",3)
	var floors := {"house":1,"shop":2,"hall":2,"pagoda":7,"tower":1,"gate":2,"pavilion":0,"arch":0,"wall":0}
	var examples := 0
	for photo in [false,true]:
		walls.set_photo(photo)
		for kind: String in floors:
			for style in (9 if kind in ["house","shop"] and photo else 3):
				var first := []
				for lod in 3:
					var mesh := walls.mesh(kind,style,lod)
					var data := mesh.surface_get_arrays(0)
					var signature := []
					if data[Mesh.ARRAY_TEX_UV2]!=null:
						var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
						for i in range(0,tags.size(),4):
							if tags[i].y>=0.: continue
							var code := roundi(data[Mesh.ARRAY_COLOR][i].a*255.)%32
							if code==6: continue # dressed gate piers
							check(code==4 and absf(tags[i].x)>=2.,"unexpected wall tag")
							for j in range(i,i+4):
								check(tags[i]==tags[j],"non-uniform pitch")
								signature.append([tags[j],data[Mesh.ARRAY_VERTEX][j],data[Mesh.ARRAY_TEX_UV][j]])
					check(signature.size()==int(floors[kind])*16,"face count "+mesh.resource_name)
					check_placements(mesh,signature,lod,kind in ["house","shop"] and style==1)
					if lod==0: first=signature
					else: check(signature==first,"sliding windows "+mesh.resource_name)
					examples += 1
	var palette := Batch.make_palette()
	var houses := 0
	for city in 5:
		for cell in [Vector2i(1,1),Vector2i(-2,0),Vector2i(-1,-3)]:
			var first := []
			for lod in 4:
				var batch := Batch.new(palette)
				batch.collision = lod==0
				fronts.build(batch,city,cell,lod)
				var stream: PackedFloat32Array = batch.buffers["box/facade"]
				var buildings := []
				for i in range(0,stream.size(),20):
					var code := roundi(stream[i+15]*256.)
					if code>=128 or (code&8)!=0: continue
					buildings.append(stream.slice(i,i+20))
				check(not buildings.is_empty(),"missing houses")
				if lod==0:
					first=buildings
					houses += buildings.size()
					var bays:=batch.root.get_node_or_null("BayRelief") as BayRelief
					check(bays!=null and bays._sides.size()==4*buildings.size(),"uncovered house")
				else: check(buildings==first,"changed house transform, palette or lot between LODs")
				batch.root.free()
	print("TOWN FACADES ",examples," Jing meshes, ",houses," Brumere houses, ",failures," failures")
	quit(1 if failures else 0)
